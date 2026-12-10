pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "date_utils.js" as DateUtils

Item {
    id: root

    required property var calState

    property var _queue: []
    property var _currentJob: null
    property var _notifiedKeys: ({})
    readonly property bool busy: runner.running

    // Preload cached events quietly at startup so background reminders fire even before opening the window
    Timer {
        id: bootLoadTimer
        interval: 4500
        repeat: false
        running: root.calState.desktopReminders && !root.calState.loadedOnce
        onTriggered: root.calState.ensureLoaded()
    }

    // Gentle periodic background sync every 15 minutes
    Timer {
        id: autoSyncTimer
        interval: 15 * 60 * 1000
        repeat: true
        running: root.calState.loadedOnce && root.calState.totalCloudAccounts > 0
        onTriggered: {
            if (!root.busy) {
                root.enqueue("sync", Object.assign({ provider: "all" }, root.calState.rangeArgs()), "", null)
            }
        }
    }

    SystemClock {
        id: reminderClock
        enabled: root.calState.desktopReminders
        precision: SystemClock.Minutes
        onDateChanged: root._checkReminders(reminderClock.date)
    }

    function sendNotification(title: string, body: string, urgent: bool): void {
        const iconPath = Plugins.path("inircalendar", "icon.svg")
        Quickshell.execDetached([
            "notify-send",
            "-a", "iNiRCalendar",
            "-i", iconPath,
            "-u", urgent ? "critical" : "normal",
            String(title || "iNiRCalendar"),
            String(body || "")
        ])
    }

    function sendTestNotification(): void {
        root.sendNotification(
            "iNiRCalendar",
            Translation.tr("Desktop notifications are active for upcoming events and tasks"),
            false
        )
        root.calState.showToast(Translation.tr("Test notification sent"), false)
    }

    function _markNotified(key: string): bool {
        if (root._notifiedKeys[key]) return false
        const next = Object.assign({}, root._notifiedKeys)
        next[key] = true
        root._notifiedKeys = next
        return true
    }

    function _checkReminders(nowDt: var): void {
        if (!nowDt || !root.calState.desktopReminders) return
        const nowMs = nowDt.getTime()
        const today = DateUtils.dateKey(nowDt)

        // 1. Upcoming timed events (Local, Google, Microsoft, CalDAV, ICS)
        const list = root.calState.rawEvents ?? []
        for (let i = 0; i < list.length; i++) {
            const ev = list[i]
            if (!ev || ev.allDay) continue
            const rem = Number(ev.reminderMinutes || 0)
            if (rem <= 0) continue
            if (String(ev.start || "").substring(0, 10) !== today) continue
            const sDt = DateUtils.parseDateTime(ev.start)
            if (!sDt) continue
            const diffMin = Math.round((sDt.getTime() - nowMs) / 60000)
            const key = "ev:" + String(ev.id) + "@" + today
            if (diffMin >= 0 && diffMin <= rem && root._markNotified(key)) {
                const when = diffMin === 0 ? Translation.tr("Starting now") : Translation.tr("In %1 min").arg(diffMin)
                const loc = String(ev.location || "").trim()
                const timeStr = DateUtils.formatTime(ev.start, root.calState.use24Hour)
                const body = (timeStr ? (timeStr + " · ") : "") + when + (loc.length > 0 ? (" · " + loc) : "")
                root.sendNotification(String(ev.title || Translation.tr("(No title)")), body, diffMin === 0)
            }
        }

        // 2. Tasks due today (timed alerts + once-a-day all-day digest)
        const tasks = root.calState.tasks ?? []
        const allDayDueTitles = []
        for (let j = 0; j < tasks.length; j++) {
            const tk = tasks[j]
            if (!tk || tk.completed) continue
            if (String(tk.dueDate || "") !== today) continue
            const dTime = String(tk.dueTime || "").trim()
            if (dTime.length >= 4) {
                const tDt = DateUtils.parseDateTime(today + "T" + dTime + ":00")
                if (!tDt) continue
                const diffMin = Math.round((tDt.getTime() - nowMs) / 60000)
                const tKey = "tk:" + String(tk.id) + "@" + today
                if (diffMin >= 0 && diffMin <= 15 && root._markNotified(tKey)) {
                    const when = diffMin === 0 ? Translation.tr("Task due now") : Translation.tr("Task due in %1 min").arg(diffMin)
                    root.sendNotification(String(tk.title || Translation.tr("Task")), dTime + " · " + when, diffMin === 0 || tk.priority === "high")
                }
            } else {
                allDayDueTitles.push(String(tk.title || Translation.tr("(No title)")))
            }
        }

        if (allDayDueTitles.length > 0 && root._markNotified("tk_digest@" + today)) {
            const head = allDayDueTitles.length === 1
                ? Translation.tr("1 task due today")
                : Translation.tr("%1 tasks due today").arg(allDayDueTitles.length)
            root.sendNotification(head, allDayDueTitles.slice(0, 3).join(" · "), false)
        }
    }

    function enqueue(cmd: string, payload: var, label: string, onSuccess: var): void {
        // Deduplicate queued idempotent read/sync commands to avoid subprocess pile-up.
        let q = root._queue
        if (cmd === "load" || cmd === "sync") {
            q = q.filter(j => j.cmd !== cmd)
        }
        root._queue = q.concat([{
            cmd: cmd,
            payload: payload || ({}),
            label: label || "",
            onSuccess: onSuccess || null
        }])
        root._drain()
    }

    function _drain(): void {
        if (runner.running || root._queue.length === 0) return
        const next = root._queue[0]
        root._queue = root._queue.slice(1)
        root._currentJob = next
        if (next.cmd === "sync" || next.cmd === "google_connect" || next.cmd === "ms_connect" || next.cmd === "goa_signin") {
            root.calState.syncing = true
        } else if (next.cmd === "load") {
            root.calState.loading = true
        } else {
            root.calState.busyAction = true
        }
        runner.command = ["python3", "-B", root.calState.backendScript, next.cmd, JSON.stringify(next.payload)]
        runner.running = true
    }

    Process {
        id: runner
        running: false
        stdout: StdioCollector {
            id: outCol
        }
        stderr: StdioCollector {
            id: errCol
        }
        onExited: (code, status) => {
            const job = root._currentJob
            root._currentJob = null
            root.calState.loading = false
            root.calState.syncing = false
            root.calState.busyAction = false

            if (code !== 0) {
                const errText = String(errCol.text || "").trim() || Translation.tr("Calendar backend command failed")
                root.calState.showToast(errText, true)
                root._drain()
                return
            }

            let parsed = null
            try {
                parsed = JSON.parse(String(outCol.text || "{}"))
            } catch (e) {
                root.calState.showToast(Translation.tr("Invalid response from calendar backend"), true)
                root._drain()
                return
            }

            if (parsed && parsed.calendars !== undefined) {
                root.calState.applySnapshot(parsed)
                if (root.calState.desktopReminders) root._checkReminders(new Date())
            }
            if (parsed && parsed.syncErrors && parsed.syncErrors.length > 0) {
                root.calState.showToast(parsed.syncErrors[0], true)
            } else if (job && job.label) {
                root.calState.showToast(job.label, false)
            }
            if (job && job.onSuccess) {
                job.onSuccess(parsed)
            }
            root._drain()
        }
    }
}

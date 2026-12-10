pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import "date_utils.js" as DateUtils

Singleton {
    id: root

    // Window & shell state
    property bool open: false
    property alias windowed: adapter.windowed
    property alias pinned: adapter.pinned
    property alias activeView: adapter.activeView
    property alias sidebarVisible: adapter.sidebarVisible
    property alias weekStartsMonday: adapter.weekStartsMonday
    property alias use24Hour: adapter.use24Hour
    property alias showShellSync: adapter.showShellSync
    property alias showTasksInCalendar: adapter.showTasksInCalendar
    property alias desktopReminders: adapter.desktopReminders
    property alias hideEmails: adapter.hideEmails
    property alias panelPosition: adapter.panelPosition

    // Selected date & cursor (YYYY-MM-DD)
    readonly property var uiLocale: Qt.locale(Translation.languageCode && Translation.languageCode.length > 0 ? Translation.languageCode : "")
    property string selectedDateKey: DateUtils.dateKey(DateUtils.todayDate())
    readonly property var selectedDate: DateUtils.parseDateKey(root.selectedDateKey)
    readonly property int currentYear: root.selectedDate.getFullYear()
    readonly property int currentMonth: root.selectedDate.getMonth()
    readonly property string todayKey: DateUtils.dateKey(DateUtils.todayDate())

    // Search & sheets
    property string searchQuery: ""
    property bool editorOpen: false
    property var editingEvent: null
    property bool previewOpen: false
    property var previewEvent: null
    property bool contextOpen: false
    property var contextEvent: null
    property real contextX: 0
    property real contextY: 0
    property bool accountsOpen: false
    property bool quickAddOpen: false
    property bool dayPopoverOpen: false
    property string dayPopoverKey: ""

    // Backend state
    property bool loadedOnce: false
    property bool loading: false
    property bool syncing: false
    property bool busyAction: false
    property string toastMessage: ""
    property bool toastIsError: false
    property var lastUndo: null
    property int todayJumpTick: 0
    property var presetColors: []
    property var calendars: []
    property var rawEvents: []
    property var taskLists: []
    property var tasks: []
    property var _notifiedKeys: ({})
    readonly property int pendingTaskCount: (root.tasks ?? []).filter(t => !t.completed).length
    property bool goaAvailable: false
    property var broker: ({ url: "", googleReady: false, microsoftReady: false })
    property var googleAccounts: []
    property var microsoftAccounts: []
    property var goaCaldavAccounts: []
    readonly property int totalCloudAccounts: (root.googleAccounts ?? []).length + (root.microsoftAccounts ?? []).length + (root.goaCaldavAccounts ?? []).length
    property var googleAccount: ({ connected: false, email: "", count: 0, clientId: "", hasClientSecret: false, lastSync: "", error: "" })
    property var microsoftAccount: ({ connected: false, email: "", count: 0, clientId: "", lastSync: "", error: "" })
    property double _lastAutoSyncMs: 0

    readonly property string backendScript: Plugins.path("inircalendar", "scripts/calendar_backend.py")

    // Merge visible plugin events + optional shell CalendarSync events (read-only)
    readonly property var allCalendars: {
        const list = (root.calendars ?? []).slice()
        if (root.showShellSync && CalendarSync.enabled && (CalendarSync.events ?? []).length > 0) {
            list.push({
                id: "shell_sync",
                name: Translation.tr("Shell CalendarSync"),
                color: Qt.color(CalendarStyle.accent).toString(),
                provider: "shell",
                writable: false,
                visible: true
            })
        }
        return list
    }

    readonly property var writableCalendars: (root.calendars ?? []).filter(c => Boolean(c.writable))

    readonly property var visibleEvents: {
        const visMap = {}
        const cals = root.calendars ?? []
        for (let i = 0; i < cals.length; i++) {
            visMap[cals[i].id] = cals[i].visible !== false
        }
        const out = []
        const raw = root.rawEvents ?? []
        for (let j = 0; j < raw.length; j++) {
            const ev = raw[j]
            if (visMap[ev.calendarId] !== false) out.push(ev)
        }
        if (root.showShellSync && CalendarSync.enabled) {
            const ext = CalendarSync.events ?? []
            for (let k = 0; k < ext.length; k++) {
                const se = ext[k]
                out.push({
                    id: "shell:" + String(se.uid || k),
                    masterId: String(se.uid || k),
                    uid: String(se.uid || k),
                    calendarId: "shell_sync",
                    calendarName: String(se.sourceName || Translation.tr("Shell CalendarSync")),
                    provider: "shell",
                    writable: false,
                    title: String(se.title || Translation.tr("(No title)")),
                    description: String(se.description || ""),
                    location: String(se.location || ""),
                    start: String(se.startDate || ""),
                    end: String(se.endDate || se.startDate || ""),
                    allDay: Boolean(se.allDay),
                    color: String(se.sourceColor || ""),
                    recurrence: String(se.recurrence || "none"),
                    recurrenceUntil: "",
                    reminderMinutes: 0
                })
            }
        }
        if (root.showTasksInCalendar) {
            const tList = root.tasks ?? []
            for (let m = 0; m < tList.length; m++) {
                const tk = tList[m]
                const due = String(tk.dueDate || "")
                if (due.length < 10) continue
                const dTime = String(tk.dueTime || "")
                const hasTime = dTime.length >= 4
                let endTime = dTime
                if (hasTime) {
                    const tp = dTime.split(":")
                    const hh = Math.min(23, (parseInt(tp[0], 10) || 9) + 1)
                    endTime = DateUtils.pad2(hh) + ":" + (tp[1] || "00")
                }
                out.push({
                    id: "task:" + String(tk.id || m),
                    masterId: String(tk.id || ""),
                    isTask: true,
                    taskObj: tk,
                    completed: Boolean(tk.completed),
                    priority: String(tk.priority || "normal"),
                    calendarId: String(tk.listId || "tlist_local"),
                    calendarName: String(tk.listName || Translation.tr("Tasks")),
                    provider: String(tk.provider || "local"),
                    writable: Boolean(tk.writable),
                    title: String(tk.title || Translation.tr("(No title)")),
                    description: String(tk.notes || ""),
                    location: "",
                    start: hasTime ? (due + "T" + dTime + ":00") : due,
                    end: hasTime ? (due + "T" + endTime + ":00") : due,
                    allDay: !hasTime,
                    color: String(tk.color || ""),
                    recurrence: "none",
                    recurrenceUntil: "",
                    reminderMinutes: 0
                })
            }
        }
        return out
    }

    readonly property var filteredEvents: {
        const q = String(root.searchQuery || "").trim().toLowerCase()
        if (q.length === 0) return root.visibleEvents
        return root.visibleEvents.filter(ev => {
            return String(ev.title || "").toLowerCase().indexOf(q) !== -1
                || String(ev.location || "").toLowerCase().indexOf(q) !== -1
                || String(ev.description || "").toLowerCase().indexOf(q) !== -1
                || String(ev.calendarName || "").toLowerCase().indexOf(q) !== -1
        })
    }

    readonly property var eventsByDay: DateUtils.buildDateIndex(root.filteredEvents)

    function eventsForDay(key: string): var {
        return root.eventsByDay[key] ?? []
    }

    function rangeArgs(): var {
        const y = root.currentYear
        return {
            start: (y - 1) + "-10-01",
            end: (y + 1) + "-03-31"
        }
    }

    function ensureLoaded(): void {
        if (!root.loadedOnce) {
            root.loadedOnce = true
            actions.enqueue("load", root.rangeArgs(), "", snap => {
                root._maybeAutoSync(snap)
            })
        } else {
            root._maybeAutoSync(null)
        }
    }

    function _maybeAutoSync(snap: var): void {
        const nowMs = Date.now()
        if (nowMs - root._lastAutoSyncMs < 5 * 60 * 1000) return
        const gConn = snap ? Boolean(snap.google?.connected) : Boolean(root.googleAccount?.connected)
        const mConn = snap ? Boolean(snap.microsoft?.connected) : Boolean(root.microsoftAccount?.connected)
        const hasFeeds = snap
            ? (Number(snap.icsCount || 0) > 0 || Number(snap.caldavCount || 0) > 0 || (snap.goaCaldavAccounts ?? []).length > 0)
            : (root.totalCloudAccounts > 0 || (root.calendars ?? []).some(c => c.provider === "ics" || c.provider === "caldav" || c.provider === "owncloud" || c.provider === "webdav"))
        if (gConn || mConn || hasFeeds) {
            root._lastAutoSyncMs = nowMs
            actions.enqueue("sync", Object.assign({ provider: "all" }, root.rangeArgs()), "", null)
        }
    }

    onOpenChanged: {
        if (root.open) {
            root.ensureLoaded()
        }
    }

    onCurrentYearChanged: {
        if (root.open && root.loadedOnce) {
            actions.enqueue("load", root.rangeArgs(), "", null)
        }
    }

    function applySnapshot(snap: var): void {
        if (!snap) return
        if (snap.colors) root.presetColors = snap.colors
        if (snap.calendars) root.calendars = snap.calendars
        if (snap.events) root.rawEvents = snap.events
        if (snap.taskLists) root.taskLists = snap.taskLists
        if (snap.tasks) root.tasks = snap.tasks
        if (snap.goa) root.goaAvailable = Boolean(snap.goa.available)
        if (snap.broker) root.broker = snap.broker
        if (snap.googleAccounts) root.googleAccounts = snap.googleAccounts
        if (snap.microsoftAccounts) root.microsoftAccounts = snap.microsoftAccounts
        if (snap.goaCaldavAccounts) root.goaCaldavAccounts = snap.goaCaldavAccounts
        if (snap.google) root.googleAccount = snap.google
        if (snap.microsoft) root.microsoftAccount = snap.microsoft
    }

    function showToast(msg: string, isError: bool): void {
        root.toastMessage = msg
        root.toastIsError = isError
        toastTimer.restart()
    }

    Timer {
        id: toastTimer
        interval: root.lastUndo ? 6200 : 4200
        repeat: false
        onTriggered: root.toastMessage = ""
    }

    // Navigation
    function goToday(): void { root.selectedDateKey = DateUtils.dateKey(DateUtils.todayDate()); root.todayJumpTick += 1 }
    function selectDate(key: string): void { root.selectedDateKey = key }
    function setView(viewName: string): void { if (["year", "month", "week", "day", "agenda", "tasks"].indexOf(viewName) !== -1) root.activeView = viewName }

    function stepPeriod(delta: int): void {
        const cur = root.selectedDate
        const next = root.activeView === "year" ? new Date(cur.getFullYear() + delta, cur.getMonth(), 1)
            : (root.activeView === "week" ? DateUtils.addDays(cur, delta * 7)
            : (root.activeView === "day" ? DateUtils.addDays(cur, delta) : DateUtils.addMonths(cur, delta)))
        root.selectedDateKey = DateUtils.dateKey(next)
    }

    function openNewTask(dueDateKey: string): void {
        const dKey = (dueDateKey && dueDateKey.length >= 10) ? dueDateKey : root.selectedDateKey
        const defList = (root.taskLists ?? []).length > 0 ? root.taskLists[0] : null
        root.editingEvent = {
            id: "",
            masterId: "",
            remoteTaskId: "",
            isTask: true,
            listId: defList ? defList.id : "tlist_local",
            calendarId: root.writableCalendars.length > 0 ? root.writableCalendars[0].id : "local_personal",
            provider: defList ? String(defList.provider || "local") : "local",
            writable: true,
            title: "",
            description: "",
            location: "",
            color: defList ? String(defList.color || "") : "",
            allDay: true,
            startDate: dKey,
            startTime: "09:00",
            endDate: dKey,
            endTime: "10:00",
            recurrence: "none",
            recurrenceUntil: "",
            reminderMinutes: 15,
            priority: "normal",
            completed: false
        }
        root.dayPopoverOpen = false
        root.accountsOpen = false
        root.editorOpen = true
    }

    function openEditTask(tk: var): void {
        if (!tk) return
        root.editingEvent = {
            id: String(tk.id || ""),
            masterId: String(tk.id || ""),
            remoteTaskId: String(tk.remoteTaskId || ""),
            isTask: true,
            listId: String(tk.listId || "tlist_local"),
            calendarId: root.writableCalendars.length > 0 ? root.writableCalendars[0].id : "local_personal",
            provider: String(tk.provider || "local"),
            writable: tk.writable !== false,
            title: String(tk.title || ""),
            description: String(tk.notes || ""),
            location: "",
            color: String(tk.color || ""),
            allDay: !tk.dueTime || String(tk.dueTime).length === 0,
            startDate: String(tk.dueDate || root.selectedDateKey),
            startTime: String(tk.dueTime || "09:00"),
            endDate: String(tk.dueDate || root.selectedDateKey),
            endTime: String(tk.dueTime || "10:00"),
            recurrence: "none",
            recurrenceUntil: "",
            reminderMinutes: 0,
            priority: String(tk.priority || "normal"),
            completed: Boolean(tk.completed)
        }
        root.dayPopoverOpen = false
        root.accountsOpen = false
        root.editorOpen = true
    }

    // Sheets & Modals
    function openNewEvent(dateKeyStr: string, startHour: int): void {
        const key = (dateKeyStr && dateKeyStr.length >= 10) ? dateKeyStr : root.selectedDateKey
        const hr = startHour >= 0 && startHour <= 23 ? startHour : 9
        const endHr = Math.min(23, hr + 1)
        root.openNewEventRange(key, DateUtils.pad2(hr) + ":00", key, DateUtils.pad2(endHr) + ":00", false)
    }

    function openNewEventRange(startDateKey: string, startTimeStr: string, endDateKey: string, endTimeStr: string, isAllDay: bool): void {
        const sKey = (startDateKey && startDateKey.length >= 10) ? startDateKey : root.selectedDateKey
        const eKey = (endDateKey && endDateKey.length >= 10) ? endDateKey : sKey
        const defCal = root.writableCalendars.length > 0 ? root.writableCalendars[0] : null
        const defId = defCal ? defCal.id : "local_personal"
        const defProvider = defCal ? String(defCal.provider || "local") : "local"
        root.editingEvent = {
            id: "",
            masterId: "",
            remoteEventId: "",
            calendarId: defId,
            provider: defProvider,
            writable: true,
            title: "",
            description: "",
            location: "",
            allDay: isAllDay,
            startDate: sKey,
            startTime: startTimeStr && startTimeStr.length >= 4 ? startTimeStr : "09:00",
            endDate: eKey,
            endTime: endTimeStr && endTimeStr.length >= 4 ? endTimeStr : "10:00",
            recurrence: "none",
            recurrenceUntil: "",
            reminderMinutes: 15
        }
        root.dayPopoverOpen = false
        root.accountsOpen = false
        root.editorOpen = true
    }

    function openEditEvent(ev: var): void {
        if (!ev) return
        if (ev.isTask && ev.taskObj) {
            root.openEditTask(ev.taskObj)
            return
        }
        const sDate = String(ev.start || root.selectedDateKey).substring(0, 10)
        const eRaw = String(ev.end || ev.start || sDate)
        let eDate = eRaw.substring(0, 10)
        if (ev.allDay && eDate > sDate) {
            eDate = DateUtils.dateKey(DateUtils.addDays(DateUtils.parseDateKey(eDate), -1))
        }
        root.editingEvent = {
            id: String(ev.id || ""),
            masterId: String(ev.masterId || ev.id || ""),
            remoteEventId: String(ev.remoteEventId || ""),
            uid: String(ev.uid || ""),
            calendarId: String(ev.calendarId || "local_personal"),
            calendarName: String(ev.calendarName || ""),
            provider: String(ev.provider || "local"),
            writable: Boolean(ev.writable),
            title: String(ev.title || ""),
            description: String(ev.description || ""),
            location: String(ev.location || ""),
            color: String(ev.color || ""),
            allDay: Boolean(ev.allDay),
            startDate: sDate,
            startTime: ev.allDay ? "09:00" : DateUtils.formatIsoTimePart(ev.start),
            endDate: eDate,
            endTime: ev.allDay ? "10:00" : DateUtils.formatIsoTimePart(ev.end),
            recurrence: String(ev.recurrence || "none"),
            recurrenceUntil: String(ev.recurrenceUntil || ""),
            reminderMinutes: Number(ev.reminderMinutes || 0),
            attendees: ev.attendees ?? [],
            originTimeZone: String(ev.originTimeZone || "")
        }
        root.dayPopoverOpen = false
        root.previewOpen = false
        root.contextOpen = false
        root.accountsOpen = false
        root.editorOpen = true
    }

    function openEventPreview(ev: var): void {
        if (!ev) return
        root.contextOpen = false
        root.previewEvent = ev
        root.previewOpen = true
    }

    function openContextMenu(ev: var, gx: real, gy: real): void {
        if (!ev) return
        root.contextEvent = ev
        root.contextX = gx
        root.contextY = gy
        root.contextOpen = true
    }

    function openDayPopover(key: string): void {
        root.selectedDateKey = key
        root.dayPopoverKey = key
        root.dayPopoverOpen = true
    }

    function copyText(txt: string): void {
        if (!txt) return
        Quickshell.execDetached(["wl-copy", "--", txt])
        root.showToast(Translation.tr("Copied to clipboard"), false)
    }

    function copyDayAgenda(dayKey: string): void {
        const k = (dayKey && dayKey.length >= 10) ? dayKey : root.selectedDateKey
        const evs = root.eventsByDay[k] ?? []
        const tks = (root.tasks ?? []).filter(t => String(t.dueDate || "") === k)
        const txt = DateUtils.formatDayAgendaText(k, evs, tks, root.use24Hour, root.uiLocale)
        Quickshell.execDetached(["wl-copy", "--", txt])
        root.showToast(Translation.tr("Day agenda copied"), false)
    }

    function performUndo(): void {
        const u = root.lastUndo
        if (!u) return
        root.lastUndo = null
        if (u.type === "event") {
            actions.enqueue("event_save", Object.assign({ event: u.event }, root.rangeArgs()), Translation.tr("Action undone"), null)
        } else if (u.type === "task") {
            actions.enqueue("task_save", Object.assign({ task: u.task }, root.rangeArgs()), Translation.tr("Action undone"), null)
        }
    }

    function quickRecolorEvent(ev: var, hex: string): void {
        if (!ev || !ev.writable) return
        if (ev.isTask && ev.taskObj) root.saveTask(Object.assign({}, ev.taskObj, { color: hex }))
        else root.saveEvent(Object.assign({}, ev, { color: hex }))
    }

    function moveEvent(ev: var, newStartIso: string, newEndIso: string): void {
        if (!ev || !ev.writable) return
        if (ev.isTask && ev.taskObj) {
            root.lastUndo = { type: "task", task: Object.assign({}, ev.taskObj) }
            const dKey = String(newStartIso).substring(0, 10)
            const tPart = newStartIso.length >= 16 ? String(newStartIso).substring(11, 16) : ""
            root.saveTask(Object.assign({}, ev.taskObj, { dueDate: dKey, dueTime: tPart }))
            return
        }
        root.lastUndo = { type: "event", event: Object.assign({}, ev) }
        const updated = Object.assign({}, ev, { start: newStartIso, end: newEndIso })
        actions.enqueue("event_save", Object.assign({ event: updated }, root.rangeArgs()), Translation.tr("Event rescheduled"), null)
    }

    function moveEventToDay(ev: var, targetDayKey: string): void { const s = DateUtils.shiftEventToDay(ev, targetDayKey); if (s) root.moveEvent(ev, s.start, s.end) }

    function openQuickDraft(p: var): void {
        if (!p) { root.openNewEvent(root.selectedDateKey, 9); return }
        root.selectDate(p.dateKey)
        if (p.isTask) {
            const dl = (root.taskLists ?? []).length > 0 ? root.taskLists[0] : null
            root.editingEvent = { id: "", masterId: "", remoteTaskId: "", isTask: true, listId: dl ? dl.id : "tlist_local", calendarId: root.writableCalendars.length > 0 ? root.writableCalendars[0].id : "local_personal", provider: dl ? String(dl.provider || "local") : "local", writable: true, title: String(p.title || ""), description: "", location: "", color: dl ? String(dl.color || "") : "", allDay: Boolean(p.allDay), startDate: p.dateKey, startTime: p.startTime || "09:00", endDate: p.dateKey, endTime: p.endTime || "10:00", recurrence: "none", recurrenceUntil: "", reminderMinutes: 15, priority: "normal", completed: false }
        } else {
            const dc = root.writableCalendars.length > 0 ? root.writableCalendars[0] : null
            root.editingEvent = { id: "", masterId: "", remoteEventId: "", calendarId: dc ? dc.id : "local_personal", provider: dc ? String(dc.provider || "local") : "local", writable: true, title: String(p.title || ""), description: "", location: "", allDay: Boolean(p.allDay), startDate: p.dateKey, startTime: p.startTime || "09:00", endDate: p.dateKey, endTime: p.endTime || "10:00", recurrence: "none", recurrenceUntil: "", reminderMinutes: 15 }
        }
        root.dayPopoverOpen = false; root.previewOpen = false; root.contextOpen = false; root.accountsOpen = false; root.editorOpen = true
    }

    function sendTestNotification(): void { actions.sendTestNotification() }
    function displayEmail(email: string, fallback: string): string { return root.hideEmails || !email ? fallback : email }

    // Backend commands
    function refreshAll(): void {
        actions.enqueue("sync", Object.assign({ provider: "all" }, root.rangeArgs()), Translation.tr("Calendars synced"), null)
        if (root.showShellSync && CalendarSync.enabled) CalendarSync.forceRefreshAll()
    }

    function saveEvent(eventObj: var): void { actions.enqueue("event_save", Object.assign({ event: eventObj }, root.rangeArgs()), Translation.tr("Event saved"), () => { root.editorOpen = false }) }
    function deleteEvent(eventObj: var): void {
        root.lastUndo = { type: "event", event: Object.assign({}, eventObj, { id: "", masterId: "", remoteEventId: "" }) }
        actions.enqueue("event_delete", Object.assign({ calendarId: eventObj.calendarId, masterId: eventObj.masterId || eventObj.id, remoteEventId: eventObj.remoteEventId || "" }, root.rangeArgs()), Translation.tr("Event deleted"), () => { root.editorOpen = false })
    }

    function toggleCalendar(calId: string, visible: bool): void { actions.enqueue("cal_toggle", Object.assign({ id: calId, visible: visible }, root.rangeArgs()), "", null) }
    function toggleCalendars(calIds: var, visible: bool): void { actions.enqueue("cal_toggle", Object.assign({ ids: calIds, visible: visible }, root.rangeArgs()), "", null) }

    function saveLocalCalendar(id: string, name: string, color: string): void { actions.enqueue("cal_save", Object.assign({ id: id, name: name, color: color, visible: true }, root.rangeArgs()), Translation.tr("Calendar saved"), null) }
    function deleteLocalCalendar(id: string): void { actions.enqueue("cal_delete", Object.assign({ id: id }, root.rangeArgs()), Translation.tr("Calendar removed"), null) }
    function addIcsFeed(name: string, url: string, color: string): void { actions.enqueue("ics_add", Object.assign({ name: name, url: url, color: color }, root.rangeArgs()), Translation.tr("ICS feed added"), null) }
    function removeIcsFeed(id: string): void { actions.enqueue("ics_remove", Object.assign({ id: id }, root.rangeArgs()), Translation.tr("ICS feed removed"), null) }
    function importIcsFile(path: string, calendarId: string): void { actions.enqueue("ics_import", Object.assign({ path: path, calendarId: calendarId }, root.rangeArgs()), Translation.tr("ICS imported"), null) }
    function exportIcsFile(path: string, calendarId: string): void { actions.enqueue("ics_export", { path: path, calendarId: calendarId }, Translation.tr("ICS exported"), null) }

    function saveBrokerUrl(url: string): void {
        const msg = url.trim().length > 0 ? Translation.tr("OAuth Broker connected") : Translation.tr("OAuth Broker cleared")
        actions.enqueue("broker_save", Object.assign({ url: url.trim() }, root.rangeArgs()), msg, null)
    }

    function saveGoogleCredentials(clientId: string, clientSecret: string): void { actions.enqueue("google_save_creds", Object.assign({ clientId: clientId, clientSecret: clientSecret }, root.rangeArgs()), Translation.tr("Google credentials saved"), null) }
    function connectGoogle(clientId: string, clientSecret: string): void { root.showToast(Translation.tr("Opening browser for Google sign-in..."), false); actions.enqueue("google_connect", Object.assign({ clientId: clientId, clientSecret: clientSecret }, root.rangeArgs()), Translation.tr("Google Calendar connected"), null) }
    function disconnectGoogle(): void { root.disconnectGoogleAccount("", "") }
    function disconnectGoogleAccount(accountId: string, accountPath: string): void { actions.enqueue("google_disconnect", Object.assign({ accountId: accountId, accountPath: accountPath }, root.rangeArgs()), Translation.tr("Google account removed"), null) }
    function saveMicrosoftCredentials(clientId: string): void { actions.enqueue("ms_save_creds", Object.assign({ clientId: clientId }, root.rangeArgs()), Translation.tr("Microsoft Client ID saved"), null) }
    function connectMicrosoft(clientId: string): void { root.showToast(Translation.tr("Opening browser for Microsoft sign-in..."), false); actions.enqueue("ms_connect", Object.assign({ clientId: clientId }, root.rangeArgs()), Translation.tr("Microsoft Calendar connected"), null) }
    function disconnectMicrosoft(): void { root.disconnectMicrosoftAccount("", "") }
    function disconnectMicrosoftAccount(accountId: string, accountPath: string): void { actions.enqueue("ms_disconnect", Object.assign({ accountId: accountId, accountPath: accountPath }, root.rangeArgs()), Translation.tr("Microsoft account removed"), null) }

    function signInWithSystem(provider: string): void {
        const msg = provider === "google"
            ? Translation.tr("Opening Google sign-in...")
            : (provider === "microsoft"
                ? Translation.tr("Opening Microsoft sign-in...")
                : (provider === "owncloud"
                    ? Translation.tr("Opening Nextcloud sign-in...")
                    : Translation.tr("Opening WebDAV / CalDAV sign-in...")))
        const okMsg = provider === "google"
            ? Translation.tr("Google Calendar & Tasks connected")
            : (provider === "microsoft"
                ? Translation.tr("Microsoft Outlook & To Do connected")
                : Translation.tr("Account connected"))
        root.showToast(msg, false)
        actions.enqueue("goa_signin", Object.assign({ provider: provider }, root.rangeArgs()), okMsg, null)
    }

    function addCaldavAccount(name: string, url: string, username: string, password: string, color: string): void { actions.enqueue("caldav_add", Object.assign({ name: name, url: url, username: username, password: password, color: color }, root.rangeArgs()), Translation.tr("CalDAV calendar connected"), null) }
    function removeCaldavAccount(id: string): void { actions.enqueue("caldav_remove", Object.assign({ id: id }, root.rangeArgs()), Translation.tr("CalDAV calendar removed"), null) }
    function duplicateEvent(ev: var): void { if (ev) root.saveEvent(Object.assign({}, ev, { id: "", masterId: "", remoteEventId: "", uid: "", title: String(ev.title || "") + " (" + Translation.tr("copy") + ")" })) }
    function saveTask(taskObj: var): void { actions.enqueue("task_save", Object.assign({ task: taskObj }, root.rangeArgs()), Translation.tr("Task saved"), () => { root.editorOpen = false }) }
    function toggleTask(tk: var): void { if (tk) actions.enqueue("task_toggle", Object.assign({ listId: tk.listId, id: tk.id, remoteTaskId: tk.remoteTaskId || "", completed: !tk.completed }, root.rangeArgs()), "", null) }
    function deleteTask(tk: var): void { if (!tk) return; root.lastUndo = { type: "task", task: Object.assign({}, tk, { id: "", remoteTaskId: "" }) }; actions.enqueue("task_delete", Object.assign({ listId: tk.listId, id: tk.id, remoteTaskId: tk.remoteTaskId || "" }, root.rangeArgs()), Translation.tr("Task deleted"), () => { root.editorOpen = false }) }
    function saveLocalTaskList(name: string, color: string): void { actions.enqueue("tasklist_save", Object.assign({ name: name, color: color }, root.rangeArgs()), Translation.tr("Task list created"), null) }
    function deleteLocalTaskList(id: string): void { actions.enqueue("tasklist_delete", Object.assign({ id: id }, root.rangeArgs()), Translation.tr("Task list removed"), null) }

    CalendarActions {
        id: actions
        calState: root
    }

    FileView {
        id: optionsFile
        path: Directories.pluginFile("inircalendar")
        watchChanges: true
        atomicWrites: false
        onFileChanged: optionsFile.reload()
        onAdapterUpdated: optionsFile.writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) optionsFile.writeAdapter() }
        JsonAdapter {
            id: adapter
            property bool windowed: true
            property bool pinned: false
            property string activeView: "month"
            property bool sidebarVisible: true
            property bool weekStartsMonday: true
            property bool use24Hour: true
            property bool showShellSync: true
            property bool showTasksInCalendar: true
            property bool desktopReminders: true
            property bool hideEmails: false
            property string panelPosition: "center"
        }
    }
}

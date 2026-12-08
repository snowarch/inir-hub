pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.common

// What the widget does with Bluetooth, behind every face that shows it: the order the devices come in (connected,
// then the one used last), a connect that tries again before it gives up, the sound that moves to a headset as it
// connects (with a way back), and a notice when a connected device runs low. Faces only read `devices` and call
// `toggle`. It lives while the widget is installed (widget.json "service"), so it works with no face on screen.
Singleton {
    id: root

    readonly property int attempts: 3
    // Searching for a device that does not answer takes the radio away from a headset already playing: three searches
    // in a row can break that headset's audio. While another headset plays, a connect searches once.
    function attemptsFor(device): int {
        const playing = root.paired.some(each => each !== device && each.connected && root.isAudio(each))
        return playing ? 1 : root.attempts
    }
    readonly property int attemptMs: 9000
    readonly property int retryGapMs: 1500

    // { address: { phase: "connecting" | "failed", attempt, since, fireAt } }, only while a connect it started runs.
    property var jobs: ({})
    // Addresses, most recent first, in the widget's own config: "the one you used last" survives a restart.
    readonly property var recent: {
        const value = CustomWidgets.getConfigValue("bt-devices", "recent", [])
        return Array.isArray(value) ? value.map(String) : []
    }

    readonly property var paired: (Bluetooth.defaultAdapter?.devices?.values ?? [])
        .filter(device => device && (device.paired || device.connected || device.trusted))
    readonly property var devices: root.paired.slice().sort((a, b) => {
        if (a.connected !== b.connected) return a.connected ? -1 : 1
        const ra = root.recent.indexOf(String(a.address)), rb = root.recent.indexOf(String(b.address))
        return (ra < 0 ? 999 : ra) - (rb < 0 ? 999 : rb)
    })
    // The connected device that makes sound: the one the faces lead with.
    readonly property var wornDevice: root.devices.find(device => device.connected && root.isAudio(device)) ?? null

    function isAudio(device): bool {
        return /audio|headset|headphone|speaker|earbud/i.test(String(device?.icon ?? ""))
    }
    function sinkOf(device) {
        const key = String(device?.address ?? "").replace(/:/g, "_")
        if (key.length === 0) return null
        return Pipewire.nodes.values.find(node => node && node.isSink && !node.isStream && String(node.name ?? "").includes(key)) ?? null
    }
    function soundHere(device): bool {
        const sink = root.sinkOf(device)
        return !!sink && Audio.rawSink === sink
    }
    function battery(device): int {
        return device?.batteryAvailable ? Math.round(device.battery * 100) : -1
    }
    function job(device) {
        return root.jobs[String(device?.address ?? "")] ?? null
    }
    // What a row says about its device, in words, only when there is something to say: a device at rest says nothing,
    // the first try says nothing about tries, and where the sound plays is said only when it is not where you expect.
    function status(device): string {
        const job = root.job(device)
        if (job?.phase === "connecting")
            return job.attempt > 1 ? Translation.tr("Connecting… try %1").arg(job.attempt) : Translation.tr("Connecting…")
        if (job?.phase === "failed") return Translation.tr("Couldn't connect")
        if (device?.connected) return Translation.tr("Connected")
        return ""
    }
    // A connected device with its own output while the sound plays somewhere else.
    function soundElsewhere(device): bool {
        return !!device?.connected && !!root.sinkOf(device) && !root.soundHere(device)
    }
    // An output in words: the laptop's own speakers by that name, the rest by the name PipeWire gives them.
    function sinkLabel(sink): string {
        const name = String(sink?.name ?? "")
        if (/^alsa_output/.test(name) && /speaker|analog/i.test(name)) return Translation.tr("the built-in speakers")
        return String(sink?.nickname || sink?.description || "")
    }
    readonly property string soundPlace: root.sinkLabel(Audio.rawSink)
    function useHere(device): void {
        const sink = root.sinkOf(device)
        if (!sink || Audio.rawSink === sink) return
        root.previousSink = Audio.rawSink
        Audio.setDefaultSink(sink)
    }
    function turnOn(): void {
        if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = true
    }

    // The headset you just disconnected, for a few seconds: the face keeps its place, dimmed, with a way back.
    property var dropped: null
    Timer { id: dropTimer; interval: 4000; onTriggered: root.dropped = null }
    // It stays in the header while it connects; a connect clears it, a failure gives it the usual few seconds. A click
    // that comes while the disconnect is still going waits for it to end, then connects.
    function reconnect(): void {
        const device = root.dropped
        dropTimer.stop()
        if (!device || !root.installed) { root.dropped = null; return }
        const now = Date.now()
        root.setJob(String(device.address), { phase: "connecting", attempt: 1, since: now + root.retryGapMs,
            fireAt: device.connected ? now + root.retryGapMs : 0 })
        if (!device.connected) device.connect()
    }
    function toggle(device): void {
        if (!device || !root.installed) return
        if (device.connected) {
            if (root.isAudio(device)) { root.dropped = device; dropTimer.restart() }
            device.disconnect()
            return
        }
        root.setJob(String(device.address), { phase: "connecting", attempt: 1, since: Date.now(), fireAt: 0 })
        device.connect()
    }
    function setJob(address: string, value): void {
        const next = Object.assign({}, root.jobs)
        if (value) next[address] = value
        else delete next[address]
        root.jobs = next
    }
    // Opens the system's own pairing tool, when it has one.
    function pairNew(): void {
        Quickshell.execDetached(["sh", "-c", "command -v blueman-manager >/dev/null && exec blueman-manager"])
    }

    // One clock walks every connect: a device that connected ends its job, one past its time gets another try or fails.
    Timer {
        interval: 500
        repeat: true
        running: root.installed && Object.keys(root.jobs).some(address => root.jobs[address].phase === "connecting")
        onTriggered: {
            const now = Date.now()
            for (const address of Object.keys(root.jobs)) {
                const job = root.jobs[address]
                if (job.phase !== "connecting") continue
                const device = root.paired.find(each => String(each.address) === address)
                if (!device) { root.setJob(address, null); continue }
                if (device.connected && job.fireAt === 0) continue
                if (job.fireAt > 0 && now >= job.fireAt) {
                    // A reconnect that came while the disconnect was still going: wait for it, but not for ever.
                    if (device.connected) {
                        if (now - job.since > root.attemptMs) { root.setJob(address, null); if (root.dropped === device) root.dropped = null }
                        else root.setJob(address, Object.assign({}, job, { fireAt: now + 500 }))
                        continue
                    }
                    root.setJob(address, Object.assign({}, job, { fireAt: 0 }))
                    device.connect()
                    continue
                }
                if (now - job.since < root.attemptMs) continue
                if (job.attempt >= root.attemptsFor(device)) {
                    root.setJob(address, { phase: "failed", attempt: job.attempt, since: now })
                    if (root.dropped === device) dropTimer.restart()
                    continue
                }
                root.setJob(address, { phase: "connecting", attempt: job.attempt + 1, since: now + root.retryGapMs, fireAt: now + root.retryGapMs })
            }
        }
    }

    // "Couldn't connect" is news for a while, not for ever: a failure clears itself after 20 seconds.
    readonly property int failShownMs: 20000
    Timer {
        interval: 2000
        repeat: true
        running: root.installed && Object.keys(root.jobs).some(address => root.jobs[address].phase === "failed")
        onTriggered: {
            const now = Date.now()
            for (const address of Object.keys(root.jobs))
                if (root.jobs[address].phase === "failed" && now - root.jobs[address].since > root.failShownMs) root.setJob(address, null)
        }
    }

    // ── Every connect, its own or one the device made by itself ──
    // The first seconds after the shell starts are devices it finds already connected: no sound moves for those.
    property bool warm: false
    Timer { interval: 6000; running: true; onTriggered: root.warm = true }
    Instantiator {
        model: root.installed ? Bluetooth.devices : []
        delegate: QtObject {
            required property BluetoothDevice modelData
            readonly property bool connected: modelData?.connected ?? false
            readonly property int level: modelData?.batteryAvailable ? Math.round(modelData.battery * 100) : -1
            onConnectedChanged: if (connected) root.connectedNow(modelData)
            onLevelChanged: root.checkBattery(modelData, level)
        }
    }
    function connectedNow(device): void {
        const address = String(device.address)
        root.setJob(address, null)
        if (root.dropped === device) { root.dropped = null; dropTimer.stop() }
        CustomWidgets.setConfigValue("bt-devices", "recent", [address].concat(root.recent.filter(each => each !== address)).slice(0, 12))
        if (root.warm && root.isAudio(device)) { sinkWait.device = device; sinkWait.tries = 0; sinkWait.restart() }
    }

    // The headset's output shows up in PipeWire a moment after Bluetooth says it connected.
    property var previousSink: null
    Timer {
        id: sinkWait
        property var device: null
        property int tries: 0
        interval: 500
        repeat: true
        onTriggered: {
            const sink = root.sinkOf(sinkWait.device)
            if (!sink) { if (++sinkWait.tries > 16) stop(); return }
            stop()
            if (Audio.rawSink === sink) return
            root.previousSink = Audio.rawSink
            const before = root.sinkLabel(root.previousSink)
            Audio.setDefaultSink(sink)
            root.notify(sinkWait.device, Translation.tr("Sound on %1").arg(String(sinkWait.device.name ?? "")),
                before.length > 0 ? Translation.tr("It was playing on %1").arg(before) : "", true)
        }
    }
    function undoSound(): void {
        if (root.previousSink) Audio.setDefaultSink(root.previousSink)
        root.previousSink = null
    }

    // A notice at 20 % and another at 10 %, once each until the device is charged past 25 %.
    property var warned: ({})
    function checkBattery(device, level: int): void {
        if (!device?.connected || level < 0) return
        const address = String(device.address)
        const last = root.warned[address] ?? 100
        const next = Object.assign({}, root.warned)
        if (level > 25) { delete next[address]; root.warned = next; return }
        const step = level <= 10 ? 10 : level <= 20 ? 20 : 100
        if (step >= last) return
        next[address] = step
        root.warned = next
        root.notify(device, Translation.tr("%1 has %2% left").arg(String(device.name ?? "")).arg(level),
            step === 20 ? Translation.tr("Charge it when you can. You'll get another notice at 10%.") : Translation.tr("Charge it now."), false)
    }

    // A real notification, so it looks and behaves like every other one; the sound one carries "Undo".
    function notify(device, title: string, body: string, undoable: bool): void {
        const icon = root.isAudio(device) ? "audio-headphones" : String(device?.icon || "bluetooth")
        const command = ["notify-send", "-a", "Bluetooth", "-i", icon]
        if (undoable) command.push("-w", "-A", "undo=" + Translation.tr("Undo"))
        command.push(title, body)
        if (!undoable) { Quickshell.execDetached(command); return }
        if (notice.running) notice.running = false
        notice.command = command
        notice.running = true
    }
    Process {
        id: notice
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() === "undo") root.undoSound()
        }
    }

    // Removed from the Hub, or replaced by a newer copy (an update loads the widget from a new folder, and with it a
    // new BtState): nothing is left to stop this one, so it stops itself, for good.
    readonly property string folder: String(Qt.resolvedUrl("."))
    // `installed` drops with `present` at once; the latch waits a turn, since `present` can be pulled while
    // `installed` is being read and a write from inside that read is a binding loop.
    readonly property bool present: !CustomWidgets.ready
        || CustomWidgets.widgets.some(w => w.id === "bt-devices" && String(w.qmlPath).indexOf(root.folder) === 0)
    property bool retired: false
    readonly property bool installed: !root.retired && root.present
    onPresentChanged: if (!root.present && !root.retired) retire.restart()
    Timer {
        id: retire
        interval: 0
        onTriggered: {
            if (root.present || root.retired) return
            root.retired = true
            root.jobs = ({})
            sinkWait.stop()
        }
    }

    /// The Bluetooth widget: connect or disconnect the device you used last, for a keybind.
    IpcHandler {
        target: "bt-devices"
        enabled: root.installed

        /// Connects the device used last, or disconnects it if it is connected. Returns what its row says after.
        function toggle(): string {
            const device = root.devices.find(each => String(each.address) === root.recent[0]) ?? root.devices[0]
            if (!device) return Translation.tr("No paired devices")
            root.toggle(device)
            return root.status(device)
        }
        /// Puts the sound back where it was before the last headset took it.
        function undo(): void { root.undoSound() }
    }
}

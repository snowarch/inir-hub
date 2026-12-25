import QtQuick
import qs.modules.common
import qs.services
import qs.modules.ansi.style

// One app: its icon written in cells, which clears into the real one under the pointer, or its name as a job of the
// terminal. One mark for each open window; the one in use is lit.
THand {
    id: root

    required property var app
    property bool named: false
    property int iconRows: 3
    readonly property var windows: root.app.toplevels ?? []
    readonly property int current: root.windows.findIndex(win => win?.activated === true)
    readonly property string title: AppSearch.lookupDesktopEntry(root.app.appId)?.name ?? root.app.appId
    readonly property int count: Math.min(4, root.windows.length)
    signal menuAsked()

    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    implicitWidth: root.named ? word.implicitWidth + Tui.cw * 2 : (Math.round(root.iconRows * Tui.ch / Tui.cw) + 2) * Tui.cw
    implicitHeight: root.named ? Tui.ch : (root.iconRows + 1) * Tui.ch

    function launch(): void { const entry = AppSearch.lookupDesktopEntry(root.app.appId); if (entry) AppSearch.launchEntry(entry) }
    // The next window of the app, or the app itself when it has none.
    function step(by: int): void {
        if (root.windows.length === 0) return
        root.windows[root.current < 0 ? 0 : (root.current + by + root.windows.length) % root.windows.length]?.activate()
    }
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) root.menuAsked()
        else if (mouse.button === Qt.MiddleButton || root.windows.length === 0) root.launch()
        else root.step(1)
    }
    onWheel: wheel => { if (wheel.angleDelta.y !== 0) root.step(wheel.angleDelta.y > 0 ? -1 : 1) }
    Accessible.role: Accessible.Button
    Accessible.name: root.title + (root.windows.length > 0 ? ", " + Translation.tr("%1 windows").arg(root.windows.length) : "")
    Accessible.onPressAction: root.windows.length > 0 ? root.step(1) : root.launch()

    Rectangle {
        anchors.fill: parent
        color: root.named && root.current >= 0 ? Tui.accent : root.pressed ? Tui.cursorRow : root.over ? Tui.hover : "transparent"
    }
    TText {
        id: word
        visible: root.named
        x: Tui.cw
        say: root.title + (root.windows.length > 1 ? ":" + root.windows.length : "")
        color: root.current >= 0 ? Tui.inkOnAccent : root.windows.length > 0 ? Tui.fg : Tui.dim
        elide: Text.ElideNone
    }
    TPicture {
        id: icon
        visible: !root.named && icon.ready
        x: Tui.cw
        height: root.iconRows * Tui.ch
        width: root.width - Tui.cw * 2
        source: root.named ? "" : AppSearch.getIconSource(root.app.appId, "application-x-executable")
        // Half blocks in every look: an icon this small needs whole cells to be told apart.
        kind: "halves"
        grain: 0.5
        see: true
        answers: false
        clear: root.over
    }
    Row {
        visible: !root.named
        x: Math.round((root.width - width) / 2)
        y: root.iconRows * Tui.ch + Math.round((Tui.ch - height) / 2)
        spacing: Math.round(Tui.cw / 2)
        Repeater {
            model: root.count
            Rectangle {
                required property int index
                readonly property bool lit: root.current >= 0 && (root.current === index || index === root.count - 1 && root.current > index)
                width: lit ? Tui.cw * 2 : Tui.cw
                height: Math.max(2, Math.round(Tui.ch / 6))
                color: lit ? Tui.accent : Tui.dim
            }
        }
    }
}

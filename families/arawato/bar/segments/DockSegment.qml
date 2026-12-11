pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.arawato.style
import qs.modules.arawato.state

RowLayout {
    id: root
    property string outputName: ""

    readonly property var dockItems: {
        const rawPins = Config.options?.dock?.pinnedApps ?? ["kitty", "firefox", "org.gnome.Nautilus", "spotify"]
        const pins = Array.from(rawPins).map(p => String(p ?? "").trim()).filter(p => p.length > 0)
        const wins = ArawatoState.windows
        const items = []
        const matchedWinIds = new Set()

        for (const pin of pins) {
            const pinLower = pin.toLowerCase().replace(/\.desktop$/, "")
            const win = wins.find(w => {
                const aid = String(w?.appId ?? "").toLowerCase()
                return aid.length > 0 && (aid === pinLower || aid.includes(pinLower) || pinLower.includes(aid))
            })
            if (win) matchedWinIds.add(win.id)
            const ident = AppSearch.appIdentity([pin, win?.appId ?? ""], "application-x-executable")
            items.push({
                key: "pin:" + pin,
                appId: pin,
                icon: ident.icon,
                running: !!win,
                focused: win?.focused ?? false,
                winObj: win ?? null,
                entry: ident.entry
            })
        }

        const seenExtra = new Set()
        for (const w of wins) {
            if (matchedWinIds.has(w.id)) continue
            const aid = String(w?.appId ?? "").trim()
            if (aid.length === 0 || seenExtra.has(aid.toLowerCase())) continue
            seenExtra.add(aid.toLowerCase())
            const ident = AppSearch.appIdentity([aid], "application-x-executable")
            items.push({
                key: "win:" + aid,
                appId: aid,
                icon: ident.icon,
                running: true,
                focused: w?.focused ?? false,
                winObj: w,
                entry: ident.entry
            })
        }
        return items
    }

    spacing: 5

    Repeater {
        model: root.dockItems
        delegate: Rectangle {
            id: dockSlot
            required property var modelData

            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            color: dockMa.containsMouse
                ? ArawatoStyle.graphiteHover
                : (modelData.focused ? ArawatoStyle.graphiteActive : "transparent")
            border.width: 1
            border.color: (modelData.focused || dockMa.containsMouse)
                ? ArawatoStyle.crimson
                : (modelData.running ? ArawatoStyle.dim : "transparent")

            Image {
                id: dockIcon
                anchors.centerIn: parent
                width: 15
                height: 15
                source: dockSlot.modelData.icon
                sourceSize.width: 30
                sourceSize.height: 30
                asynchronous: true
                visible: dockSlot.modelData.icon.length > 0 && status !== Image.Error
            }

            Text {
                visible: !dockIcon.visible
                anchors.centerIn: parent
                text: "[" + String(dockSlot.modelData.appId || "?").slice(0, 1).toUpperCase() + "]"
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }

            Rectangle {
                visible: dockSlot.modelData.running
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: dockSlot.modelData.focused ? 12 : 5
                height: 2
                color: ArawatoStyle.crimson
            }

            MouseArea {
                id: dockMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true
                    if (dockSlot.modelData.running && dockSlot.modelData.winObj) {
                        ArawatoState.focusWindow(dockSlot.modelData.winObj)
                        return
                    }
                    if (dockSlot.modelData.entry) {
                        AppSearch.launchEntry(dockSlot.modelData.entry)
                        return
                    }
                    Quickshell.execDetached([dockSlot.modelData.appId])
                }
            }
        }
    }
}

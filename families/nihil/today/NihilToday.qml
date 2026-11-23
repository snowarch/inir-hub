pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.nihil.style
import qs.modules.nihil.state

// The day, on the slab pulled from under the clock: the date and the month on one side with what comes next, what arrived
// on the other, newest first.
Item {
    id: root

    property var screen: null
    property bool open: false

    readonly property var notices: [...Notifications.list].sort((a, b) => b.time - a.time)
    readonly property real side: NihilStyle.s(28)


    Component.onCompleted: Notifications.ensureInitialized()

    TodayCalendar {
        id: calendar
        x: root.side
        y: root.side
        width: Math.min(NihilStyle.s(360), root.width * 0.42)
        height: root.height - root.side * 2
        live: root.open
    }

    Item {
        id: arrived
        x: calendar.x + calendar.width + NihilStyle.s(40)
        y: calendar.y
        width: root.width - x - root.side
        height: calendar.height

        NDisplay {
            id: heading
            width: parent.width - keys.width - NihilStyle.spacing
            height: NihilStyle.s(52)
            text: Translation.tr("Notifications")
            size: NihilStyle.s(34)
            font.weight: Font.ExtraLight
        }
        Row {
            id: keys
            anchors.right: parent.right
            anchors.verticalCenter: heading.verticalCenter
            spacing: NihilStyle.s(2)
            NButton {
                radius: width / 2
                tone: "transparent"
                icon: Notifications.silent ? "notifications_paused" : "bell"
                highlighted: Notifications.silent
                Accessible.name: Translation.tr("Do not disturb")
                onClicked: Notifications.toggleSilent()
            }
            NButton {
                visible: root.notices.length > 0
                radius: width / 2
                tone: "transparent"
                icon: "delete_sweep"
                Accessible.name: Translation.tr("Clear all")
                onClicked: Notifications.discardAllNotifications()
            }
        }

        ListView {
            id: list
            // Room round the notices for the ring that marks the one holding the keys.
            readonly property real room: NihilStyle.s(5)
            function go(at: int): void {
                if (at < 0 || at >= list.count) return
                list.positionViewAtIndex(at, ListView.Contain)
                list.itemAtIndex(at)?.forceActiveFocus()
            }
            // Delete draws the list anew: the keys stay at the same place in it.
            property int held: -1
            onModelChanged: if (list.held >= 0) Qt.callLater(() => {
                list.go(Math.min(list.held, list.count - 1))
                list.held = -1
            })
            x: -list.room
            y: heading.height + NihilStyle.s(16) - list.room
            width: parent.width + list.room * 2
            height: parent.height - y
            leftMargin: list.room
            rightMargin: list.room
            topMargin: list.room
            bottomMargin: list.room
            clip: true
            spacing: NihilStyle.s(9)
            boundsBehavior: Flickable.StopAtBounds
            model: root.notices
            delegate: TodayNotice {
                id: notice
                required property var modelData
                required property int index
                width: list.width - list.room * 2
                entry: notice.modelData
                Keys.onDeletePressed: { list.held = notice.index; notice.drop() }
                Keys.onUpPressed: list.go(notice.index - 1)
                Keys.onDownPressed: list.go(notice.index + 1)
                onActiveFocusChanged: if (notice.activeFocus) list.positionViewAtIndex(notice.index, ListView.Contain)
            }
        }

        NEmpty {
            anchors.centerIn: list
            visible: root.notices.length === 0
            icon: Notifications.silent ? "notifications_paused" : "notifications"
            title: Translation.tr("All caught up")
            note: Notifications.silent ? Translation.tr("Do not disturb is on") : Translation.tr("New notifications land here")
        }
    }
}

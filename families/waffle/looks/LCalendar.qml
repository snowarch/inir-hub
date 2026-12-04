pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.services

FocusScope {
    id: root

    readonly property var calendar: Config.options?.waffles?.calendar ?? ({})
    readonly property var locale: String(root.calendar.locale ?? "").length > 0 ? Qt.locale(root.calendar.locale) : Qt.locale()
    readonly property bool shortDays: root.calendar.force2CharDayOfWeek ?? true
    property date today: new Date()
    property date shown: new Date(root.today.getFullYear(), root.today.getMonth(), 1)
    property date selected: root.today
    readonly property int firstDay: root.locale.firstDayOfWeek % 7
    readonly property date start: {
        const first = new Date(root.shown.getFullYear(), root.shown.getMonth(), 1)
        const back = (first.getDay() - root.firstDay + 7) % 7
        return new Date(first.getFullYear(), first.getMonth(), 1 - back)
    }
    readonly property real cell: Lattice.s(40)
    signal picked(date day)

    function same(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
    }
    function turn(by: int): void { root.shown = new Date(root.shown.getFullYear(), root.shown.getMonth() + by, 1) }
    function select(day: date): void {
        root.selected = day
        if (day.getMonth() !== root.shown.getMonth() || day.getFullYear() !== root.shown.getFullYear())
            root.shown = new Date(day.getFullYear(), day.getMonth(), 1)
    }
    function shift(days: int): void {
        root.select(new Date(root.selected.getFullYear(), root.selected.getMonth(), root.selected.getDate() + days))
    }

    implicitWidth: root.cell * 7
    implicitHeight: head.height + Lattice.space3 + days.height + grid.height
    activeFocusOnTab: true
    Keys.onLeftPressed: root.shift(-1)
    Keys.onRightPressed: root.shift(1)
    Keys.onUpPressed: root.shift(-7)
    Keys.onDownPressed: root.shift(7)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_PageUp) root.select(new Date(root.selected.getFullYear(), root.selected.getMonth() - 1, Math.min(root.selected.getDate(), 28)))
        else if (event.key === Qt.Key_PageDown) root.select(new Date(root.selected.getFullYear(), root.selected.getMonth() + 1, Math.min(root.selected.getDate(), 28)))
        else if (event.key === Qt.Key_Home) root.select(root.today)
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.picked(root.selected)
        else return
        event.accepted = true
    }

    Item {
        id: head
        width: parent.width
        height: Lattice.controlHeight

        LText {
            anchors.left: parent.left
            anchors.leftMargin: Lattice.space3
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - Lattice.s(72) - Lattice.space3
            text: root.shown.toLocaleDateString(root.locale, "MMMM yyyy")
            kind: "bodyStrong"
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Lattice.space1
            LButton {
                kind: "subtle"
                icon: "caret-up"
                filledIcon: true
                iconSize: Lattice.s(12)
                activeFocusOnTab: false
                tip: Translation.tr("Previous month")
                onClicked: root.turn(-1)
            }
            LButton {
                kind: "subtle"
                icon: "caret-down"
                filledIcon: true
                iconSize: Lattice.s(12)
                activeFocusOnTab: false
                tip: Translation.tr("Next month")
                onClicked: root.turn(1)
            }
        }
    }

    Row {
        id: days
        anchors.top: head.bottom
        anchors.topMargin: Lattice.space3
        height: Lattice.s(32)
        Repeater {
            model: 7
            LText {
                required property int index
                width: root.cell
                height: days.height
                horizontalAlignment: Text.AlignHCenter
                readonly property string name: root.locale.dayName((root.firstDay + index) % 7, Locale.ShortFormat)
                text: root.shortDays ? name.slice(0, 2) : name
                kind: "caption"
                strong: true
                color: Lattice.textSecondary
            }
        }
    }

    Grid {
        id: grid
        anchors.top: days.bottom
        columns: 7

        Repeater {
            model: 42
            Item {
                id: day
                required property int index
                readonly property date date: new Date(root.start.getFullYear(), root.start.getMonth(), root.start.getDate() + day.index)
                readonly property bool inMonth: day.date.getMonth() === root.shown.getMonth()
                readonly property bool isToday: root.same(day.date, root.today)
                readonly property bool isSelected: root.same(day.date, root.selected)
                width: root.cell
                height: root.cell

                Rectangle {
                    anchors.centerIn: parent
                    width: root.cell - Lattice.space2
                    height: width
                    radius: width / 2
                    color: day.isToday ? (hand.held ? Lattice.accentPressed : hand.hovered ? Lattice.accentHover : Lattice.accent)
                        : hand.held ? Lattice.subtlePressed : hand.hovered ? Lattice.subtleHover : "transparent"
                    border.width: day.isSelected && !day.isToday ? 1 : 0
                    border.color: Lattice.accent

                    Rectangle {
                        anchors.centerIn: parent
                        visible: day.isToday && day.isSelected && root.activeFocus
                        width: parent.width - 4
                        height: width
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Lattice.onAccent
                    }
                }
                LText {
                    anchors.centerIn: parent
                    text: day.date.getDate()
                    tabular: true
                    strong: day.isToday
                    color: day.isToday ? Lattice.onAccent : day.inMonth ? Lattice.text : Lattice.textTertiary
                }
                LPointer {
                    id: hand
                    anchors.fill: parent
                    onClicked: { root.select(day.date); root.picked(day.date); root.forceActiveFocus() }
                }
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.turn(event.angleDelta.y > 0 ? -1 : 1)
    }
}

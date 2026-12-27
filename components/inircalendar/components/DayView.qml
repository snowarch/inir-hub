pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

ColumnLayout {
    id: root

    readonly property real d: CalendarStyle.density
    readonly property real hourHeight: Math.round(58 * root.d)
    readonly property real gutterWidth: Math.round(64 * root.d)
    readonly property string dayKey: CalendarState.selectedDateKey
    readonly property var dayEvents: CalendarState.eventsByDay[root.dayKey] ?? []
    readonly property var allDayEvents: root.dayEvents.filter(e => Boolean(e.allDay))
    readonly property var layoutEvents: DateUtils.layoutTimedEvents(root.dayEvents.filter(e => !e.allDay))
    readonly property bool isToday: root.dayKey === CalendarState.todayKey

    property bool dragging: false
    property int dragAnchorMin: 0
    property int dragCurMin: 0
    readonly property int selStartMin: Math.min(root.dragAnchorMin, root.dragCurMin)
    readonly property int selEndMin: Math.max(root.selStartMin + 15, Math.max(root.dragAnchorMin, root.dragCurMin))

    // Drag-to-move & resize state
    property var movingEvent: null
    property string moveMode: ""
    property int moveStartMin: 0
    property int moveDurMin: 60
    property int moveOffsetMin: 0
    property int origStartMin: 0
    property int origDurMin: 60
    property real pressSceneY: 0
    property bool moveActive: false

    function cancelMove(): void {
        root.movingEvent = null
        root.moveMode = ""
        root.moveActive = false
    }

    function commitMove(): void {
        const ev = root.movingEvent
        const wasActive = root.moveActive
        const sMin = root.moveStartMin
        const dur = root.moveDurMin
        const changed = sMin !== root.origStartMin || dur !== root.origDurMin
        root.cancelMove()
        if (!ev) return
        if (!wasActive) {
            CalendarState.openEventPreview(ev)
            return
        }
        if (changed) {
            const endMin = Math.min(23 * 60 + 55, sMin + dur)
            CalendarState.moveEvent(ev, root.dayKey + "T" + DateUtils.minsToHHMM(sMin) + ":00", root.dayKey + "T" + DateUtils.minsToHHMM(endMin) + ":00")
        }
    }

    function snapMinutes(py: real): int {
        const raw = Math.round(((py / root.hourHeight) * 60.0) / 15.0) * 15
        return Math.max(0, Math.min(24 * 60, raw))
    }

    function minsToHHMM(totalMin: int): string {
        const clamped = Math.max(0, Math.min(23 * 60 + 45, totalMin))
        return DateUtils.pad2(Math.floor(clamped / 60)) + ":" + DateUtils.pad2(clamped % 60)
    }

    SystemClock {
        id: clock
        enabled: CalendarState.open
        precision: SystemClock.Minutes
    }

    readonly property real nowMinutes: {
        const dt = clock.date
        return dt ? (dt.getHours() * 60 + dt.getMinutes()) : 0
    }

    spacing: Math.round(8 * root.d)

    CalPlate {
        visible: root.allDayEvents.length > 0
        Layout.fillWidth: true
        implicitHeight: allDayRow.implicitHeight + Math.round(14 * root.d)
        radius: CalendarStyle.radiusTile
        color: CalendarStyle.fill

        RowLayout {
            id: allDayRow
            anchors.fill: parent
            anchors.margins: Math.round(7 * root.d)
            spacing: Math.round(8 * root.d)

            StyledText {
                text: Translation.tr("All day")
                color: CalendarStyle.subtext
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeCaption
                font.weight: CalendarStyle.weight(Font.DemiBold)
            }

            Flow {
                Layout.fillWidth: true
                spacing: Math.round(6 * root.d)

                Repeater {
                    model: root.allDayEvents
                    delegate: MouseArea {
                        id: adPill
                        required property var modelData
                        readonly property color c: CalendarStyle.resolveEventColor(modelData.color)
                        implicitWidth: adText.implicitWidth + Math.round(16 * root.d)
                        implicitHeight: Math.round(24 * root.d)
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                const pt = adPill.mapToItem(null, mouse.x, mouse.y)
                                CalendarState.openContextMenu(modelData, pt.x, pt.y)
                            } else {
                                CalendarState.openEventPreview(modelData)
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: CalendarStyle.compactRadius(6)
                            color: adPill.c

                            StyledText {
                                id: adText
                                anchors.centerIn: parent
                                text: String(adPill.modelData.title || "")
                                color: CalendarStyle.eventInk(adPill.c)
                                font.family: CalendarStyle.fontMain
                                font.pixelSize: CalendarStyle.typeMeta
                                font.weight: CalendarStyle.weight(Font.Medium)
                            }
                        }
                    }
                }
            }
        }
    }

    Flickable {
        id: dayScroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: width
        contentHeight: root.hourHeight * 24
        boundsBehavior: Flickable.StopAtBounds

        function scrollToNow(): void {
            const target = Math.max(0, Math.round(((root.nowMinutes - 120) / 60.0) * root.hourHeight))
            const maxY = Math.max(0, contentHeight - height)
            dayScrollAnim.to = Math.min(maxY, target)
            dayScrollAnim.restart()
        }

        NumberAnimation {
            id: dayScrollAnim
            target: dayScroll
            property: "contentY"
            duration: CalendarStyle.motionEnabled ? 260 : 0
            easing.type: Easing.OutCubic
        }

        Connections {
            target: CalendarState
            function onTodayJumpTickChanged(): void { dayScroll.scrollToNow() }
        }

        Component.onCompleted: {
            const mins = root.nowMinutes > 0 ? root.nowMinutes : (8 * 60)
            contentY = Math.max(0, Math.round(((mins - 120) / 60.0) * root.hourHeight))
        }

        Item {
            id: dayCanvas
            width: dayScroll.width
            height: root.hourHeight * 24

            Repeater {
                model: 24
                delegate: Item {
                    required property int index
                    x: 0
                    y: index * root.hourHeight
                    width: parent.width
                    height: root.hourHeight

                    StyledText {
                        x: 0
                        y: -Math.round(7 * root.d)
                        width: root.gutterWidth - Math.round(10 * root.d)
                        horizontalAlignment: Text.AlignRight
                        text: index === 0 ? "" : DateUtils.formatHourLabel(index, CalendarState.use24Hour)
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontNumbers
                        font.pixelSize: CalendarStyle.typeMeta
                    }

                    Rectangle {
                        x: root.gutterWidth
                        y: 0
                        width: parent.width - root.gutterWidth
                        height: 1
                        color: CalendarStyle.hairline
                        opacity: 0.45
                    }

                    Rectangle {
                        x: root.gutterWidth
                        y: Math.round(root.hourHeight / 2)
                        width: parent.width - root.gutterWidth
                        height: 1
                        color: CalendarStyle.hairline
                        opacity: 0.18
                    }
                }
            }

            // Drag vertically to create an event with 15-min snap
            MouseArea {
                x: root.gutterWidth
                y: 0
                width: parent.width - root.gutterWidth
                height: parent.height
                preventStealing: true
                cursorShape: root.dragging ? Qt.SizeVerCursor : Qt.CrossCursor
                onPressed: mouse => {
                    const m = root.snapMinutes(mouse.y)
                    root.dragAnchorMin = m
                    root.dragCurMin = Math.min(24 * 60, m + 30)
                    root.dragging = true
                }
                onPositionChanged: mouse => {
                    if (!root.dragging) return
                    root.dragCurMin = root.snapMinutes(mouse.y)
                }
                onReleased: {
                    if (!root.dragging) return
                    const sMin = root.selStartMin
                    const rawDiff = Math.abs(root.dragCurMin - root.dragAnchorMin)
                    const eMin = rawDiff < 15 ? Math.min(23 * 60 + 45, sMin + 60) : Math.min(23 * 60 + 45, root.selEndMin)
                    root.dragging = false
                    CalendarState.openNewEventRange(
                        root.dayKey,
                        root.minsToHHMM(sMin),
                        root.dayKey,
                        root.minsToHHMM(eMin),
                        false
                    )
                }
                onCanceled: root.dragging = false
            }

            // Live drag ghost card
            Rectangle {
                visible: root.dragging
                z: 15
                x: root.gutterWidth + Math.round(8 * root.d)
                width: Math.max(Math.round(120 * root.d), parent.width - root.gutterWidth - Math.round(16 * root.d))
                y: Math.round((root.selStartMin / 60.0) * root.hourHeight)
                height: Math.max(Math.round(28 * root.d), Math.round(((root.selEndMin - root.selStartMin) / 60.0) * root.hourHeight))
                radius: CalendarStyle.radiusTile
                color: CalendarStyle.accentFill
                opacity: 0.88

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(12 * root.d)
                    anchors.rightMargin: Math.round(12 * root.d)
                    spacing: Math.round(8 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("(No title)")
                        color: CalendarStyle.inkOnAccentFill
                        font.family: CalendarStyle.fontTitle
                        font.pixelSize: CalendarStyle.typeLabel
                        font.weight: CalendarStyle.weight(Font.Bold)
                    }

                    StyledText {
                        text: root.minsToHHMM(root.selStartMin) + " – " + root.minsToHHMM(root.selEndMin)
                        color: CalendarStyle.inkOnAccentFill
                        font.family: CalendarStyle.fontNumbers
                        font.pixelSize: CalendarStyle.typeMeta
                    }
                }
            }

            Repeater {
                model: root.layoutEvents
                delegate: MouseArea {
                    id: card
                    required property var modelData
                    readonly property var ev: modelData.event
                    readonly property int startMin: modelData.startMin
                    readonly property int durMin: modelData.durMin
                    readonly property int colIdx: modelData.col
                    readonly property int colCnt: Math.max(1, modelData.colCount)
                    readonly property real usableW: Math.max(Math.round(120 * root.d), parent.width - root.gutterWidth - Math.round(16 * root.d))
                    readonly property real slotW: card.usableW / card.colCnt
                    readonly property color c: CalendarStyle.resolveEventColor(card.ev.color)
                    readonly property bool canDrag: Boolean(card.ev.writable) && !Boolean(card.ev.isTask)
                    readonly property bool beingMoved: root.moveActive && root.movingEvent && root.movingEvent.id === card.ev.id

                    x: Math.round(root.gutterWidth + Math.round(8 * root.d) + card.colIdx * card.slotW)
                    width: Math.max(Math.round(48 * root.d), Math.round(card.slotW - (card.colCnt > 1 ? Math.round(4 * root.d) : 0)))
                    y: Math.round((card.startMin / 60.0) * root.hourHeight)
                    height: Math.max(Math.round(32 * root.d), Math.round((card.durMin / 60.0) * root.hourHeight) - 3)
                    opacity: card.beingMoved ? 0.3 : 1.0
                    hoverEnabled: true
                    preventStealing: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: card.beingMoved ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                    onPressed: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            const pt = card.mapToItem(null, mouse.x, mouse.y)
                            CalendarState.openContextMenu(card.ev, pt.x, pt.y)
                            return
                        }
                        const sp = card.mapToItem(null, mouse.x, mouse.y)
                        root.pressSceneY = sp.y
                        root.movingEvent = card.ev
                        root.moveMode = card.canDrag ? "move" : ""
                        root.origStartMin = card.startMin
                        root.moveStartMin = card.startMin
                        root.origDurMin = card.durMin
                        root.moveDurMin = card.durMin
                        root.moveOffsetMin = root.snapMinutes(mouse.y)
                        root.moveActive = false
                    }
                    onPositionChanged: mouse => {
                        if (!root.movingEvent || root.moveMode !== "move") return
                        const sp = card.mapToItem(null, mouse.x, mouse.y)
                        if (!root.moveActive && Math.abs(sp.y - root.pressSceneY) < 6) return
                        root.moveActive = true
                        const cp = card.mapToItem(dayCanvas, mouse.x, mouse.y)
                        const rawStart = root.snapMinutes(cp.y) - root.moveOffsetMin
                        root.moveStartMin = Math.max(0, Math.min(24 * 60 - root.moveDurMin, rawStart))
                    }
                    onReleased: mouse => {
                        if (mouse.button === Qt.RightButton) return
                        root.commitMove()
                    }
                    onCanceled: root.cancelMove()

                    Rectangle {
                        anchors.fill: parent
                        radius: CalendarStyle.radiusTile
                        color: card.containsMouse ? CalendarStyle.tintFillHover(card.c) : CalendarStyle.tintFill(card.c)
                        border.width: 1
                        border.color: card.c

                        Behavior on color {
                            enabled: CalendarStyle.motionEnabled
                            ColorAnimation { duration: CalendarStyle.feedbackDuration }
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.round(4 * root.d)
                            radius: Math.round(2 * root.d)
                            color: card.c
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(12 * root.d)
                            anchors.rightMargin: Math.round(10 * root.d)
                            anchors.topMargin: Math.round(5 * root.d)
                            anchors.bottomMargin: Math.round(4 * root.d)
                            spacing: Math.round(2 * root.d)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(8 * root.d)

                                StyledText {
                                    Layout.fillWidth: true
                                    text: String(card.ev.title || "")
                                    color: CalendarStyle.text
                                    font.family: CalendarStyle.fontTitle
                                    font.pixelSize: CalendarStyle.typeLabel
                                    font.weight: CalendarStyle.weight(Font.DemiBold)
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    text: DateUtils.formatTime(card.ev.start, CalendarState.use24Hour) + " – " + DateUtils.formatTime(card.ev.end, CalendarState.use24Hour)
                                    color: CalendarStyle.subtext
                                    font.family: CalendarStyle.fontNumbers
                                    font.pixelSize: CalendarStyle.typeCaption
                                }
                            }

                            StyledText {
                                visible: card.height >= Math.round(46 * root.d) && (String(card.ev.location || "").length > 0 || String(card.ev.calendarName || "").length > 0)
                                Layout.fillWidth: true
                                text: String(card.ev.location || "").length > 0
                                    ? (card.ev.location + " · " + card.ev.calendarName)
                                    : String(card.ev.calendarName || "")
                                color: CalendarStyle.subtext
                                font.family: CalendarStyle.fontMain
                                font.pixelSize: CalendarStyle.typeCaption
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: dayResizeGrip
                            visible: card.canDrag
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: Math.round(8 * root.d)
                            preventStealing: true
                            cursorShape: Qt.SizeVerCursor
                            onPressed: {
                                root.movingEvent = card.ev
                                root.moveMode = "resize"
                                root.origStartMin = card.startMin
                                root.moveStartMin = card.startMin
                                root.origDurMin = card.durMin
                                root.moveDurMin = card.durMin
                                root.moveActive = true
                            }
                            onPositionChanged: mouse => {
                                if (root.moveMode !== "resize") return
                                const cp = dayResizeGrip.mapToItem(dayCanvas, mouse.x, mouse.y)
                                const endM = Math.max(root.origStartMin + 15, Math.min(24 * 60, root.snapMinutes(cp.y)))
                                root.moveDurMin = endM - root.origStartMin
                            }
                            onReleased: root.commitMove()
                            onCanceled: root.cancelMove()
                        }
                    }
                }
            }

            // Live move/resize ghost card
            Rectangle {
                visible: root.moveActive && root.movingEvent !== null
                z: 20
                x: root.gutterWidth + Math.round(8 * root.d)
                width: Math.max(Math.round(120 * root.d), parent.width - root.gutterWidth - Math.round(16 * root.d))
                y: Math.round((root.moveStartMin / 60.0) * root.hourHeight)
                height: Math.max(Math.round(32 * root.d), Math.round((root.moveDurMin / 60.0) * root.hourHeight) - 3)
                radius: CalendarStyle.radiusTile
                color: CalendarStyle.resolveEventColor(root.movingEvent ? root.movingEvent.color : "")
                opacity: 0.9

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(12 * root.d)
                    anchors.rightMargin: Math.round(12 * root.d)
                    spacing: Math.round(8 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        text: String(root.movingEvent ? root.movingEvent.title : "")
                        color: CalendarStyle.eventInk(CalendarStyle.resolveEventColor(root.movingEvent ? root.movingEvent.color : ""))
                        font.family: CalendarStyle.fontTitle
                        font.pixelSize: CalendarStyle.typeLabel
                        font.weight: CalendarStyle.weight(Font.Bold)
                        elide: Text.ElideRight
                    }

                    StyledText {
                        text: DateUtils.minsToHHMM(root.moveStartMin) + " – " + DateUtils.minsToHHMM(root.moveStartMin + root.moveDurMin)
                        color: CalendarStyle.eventInk(CalendarStyle.resolveEventColor(root.movingEvent ? root.movingEvent.color : ""))
                        font.family: CalendarStyle.fontNumbers
                        font.pixelSize: CalendarStyle.typeMeta
                    }
                }
            }

            Rectangle {
                visible: root.isToday
                x: root.gutterWidth
                y: Math.round((root.nowMinutes / 60.0) * root.hourHeight)
                width: parent.width - root.gutterWidth
                height: Math.round(2 * root.d)
                color: CalendarStyle.danger
                z: 10

                Rectangle {
                    width: Math.round(9 * root.d)
                    height: width
                    radius: width / 2
                    x: -Math.round(4 * root.d)
                    anchors.verticalCenter: parent.verticalCenter
                    color: CalendarStyle.danger
                }
            }
        }
    }
}

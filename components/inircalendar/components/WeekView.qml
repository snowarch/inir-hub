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
    readonly property real hourHeight: Math.round(52 * root.d)
    readonly property real gutterWidth: Math.round(56 * root.d)
    readonly property var weekDays: DateUtils.buildWeekDays(CalendarState.selectedDate, CalendarState.weekStartsMonday, CalendarState.todayKey)
    readonly property var weekHeaders: DateUtils.weekdayShortNames(CalendarState.weekStartsMonday, CalendarState.uiLocale)

    // Drag-to-move & drag-to-resize state for existing events
    property var movingEvent: null
    property string moveMode: ""
    property int moveDayIdx: 0
    property int moveStartMin: 0
    property int moveDurMin: 60
    property int moveOffsetMin: 0
    property int origDayIdx: 0
    property int origStartMin: 0
    property int origDurMin: 60
    property real pressSceneX: 0
    property real pressSceneY: 0
    property bool moveActive: false

    function cancelMove(): void { root.movingEvent = null; root.moveMode = ""; root.moveActive = false }

    function commitMove(): void {
        const ev = root.movingEvent; const wasActive = root.moveActive
        const dIdx = root.moveDayIdx; const sMin = root.moveStartMin; const dur = root.moveDurMin
        const changed = dIdx !== root.origDayIdx || sMin !== root.origStartMin || dur !== root.origDurMin
        root.cancelMove()
        if (!ev) return
        if (!wasActive) { CalendarState.openEventPreview(ev); return }
        if (changed && dIdx >= 0 && dIdx < root.weekDays.length) {
            const targetKey = root.weekDays[dIdx].key
            const endMin = Math.min(23 * 60 + 55, sMin + dur)
            CalendarState.moveEvent(ev, targetKey + "T" + DateUtils.minsToHHMM(sMin) + ":00", targetKey + "T" + DateUtils.minsToHHMM(endMin) + ":00")
        }
    }

    function snapMinutes(py: real): int { return Math.max(0, Math.min(24 * 60, Math.round(((py / root.hourHeight) * 60.0) / 15.0) * 15)) }
    function minsToHHMM(totalMin: int): string { return DateUtils.minsToHHMM(Math.max(0, Math.min(23 * 60 + 45, totalMin))) }

    SystemClock {
        id: clock
        enabled: CalendarState.open
        precision: SystemClock.Minutes
    }

    readonly property real nowMinutes: {
        const dt = clock.date
        return dt ? (dt.getHours() * 60 + dt.getMinutes()) : 0
    }

    spacing: Math.round(6 * root.d)

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(4 * root.d)

        Item {
            implicitWidth: root.gutterWidth
            implicitHeight: Math.round(48 * root.d)
            StyledText {
                anchors.right: parent.right
                anchors.rightMargin: Math.round(6 * root.d)
                anchors.bottom: parent.bottom
                text: Translation.tr("All day")
                color: CalendarStyle.muted
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeCaption
            }
        }

        Repeater {
            model: root.weekDays
            delegate: ColumnLayout {
                id: colHead
                required property var modelData
                required property int index
                readonly property var allDayEvents: (CalendarState.eventsByDay[modelData.key] ?? []).filter(e => Boolean(e.allDay))

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Math.round(3 * root.d)

                MouseArea {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(42 * root.d)
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        CalendarState.selectDate(colHead.modelData.key)
                        CalendarState.setView("day")
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(2 * root.d)

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.weekHeaders[colHead.index] ?? ""
                            color: colHead.modelData.isToday ? CalendarStyle.accent : CalendarStyle.subtext
                            font.family: CalendarStyle.fontLabel
                            font.pixelSize: CalendarStyle.typeCaption
                            font.weight: CalendarStyle.weight(Font.DemiBold)
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: Math.round(24 * root.d)
                            height: width
                            radius: CalendarStyle.pillRadius(width)
                            color: colHead.modelData.isToday ? CalendarStyle.accentFill : "transparent"

                            StyledText {
                                anchors.centerIn: parent
                                text: String(colHead.modelData.day)
                                color: colHead.modelData.isToday ? CalendarStyle.inkOnAccentFill : CalendarStyle.text
                                font.family: CalendarStyle.fontNumbers
                                font.pixelSize: CalendarStyle.typeMeta
                                font.weight: CalendarStyle.weight(Font.Bold)
                            }
                        }
                    }
                }

                Repeater {
                    model: colHead.allDayEvents.slice(0, 2)
                    delegate: MouseArea {
                        id: adChip
                        required property var modelData
                        readonly property color c: CalendarStyle.resolveEventColor(modelData.color)
                        Layout.fillWidth: true
                        implicitHeight: Math.round(18 * root.d)
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                const pt = adChip.mapToItem(null, mouse.x, mouse.y)
                                CalendarState.openContextMenu(modelData, pt.x, pt.y)
                            } else {
                                CalendarState.openEventPreview(modelData)
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: CalendarStyle.compactRadius(4)
                            color: adChip.c
                            StyledText {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(5 * root.d)
                                anchors.rightMargin: Math.round(4 * root.d)
                                verticalAlignment: Text.AlignVCenter
                                text: String(adChip.modelData.title || "")
                                color: CalendarStyle.eventInk(adChip.c)
                                font.family: CalendarStyle.fontMain
                                font.pixelSize: CalendarStyle.typeCaption
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: CalendarStyle.hairline
        opacity: 0.7
    }

    Flickable {
        id: gridScroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: width
        contentHeight: root.hourHeight * 24
        boundsBehavior: Flickable.StopAtBounds

        function scrollToNow(): void {
            const target = Math.max(0, Math.round(((root.nowMinutes - 120) / 60.0) * root.hourHeight))
            const maxY = Math.max(0, contentHeight - height)
            scrollAnim.to = Math.min(maxY, target)
            scrollAnim.restart()
        }

        NumberAnimation {
            id: scrollAnim
            target: gridScroll
            property: "contentY"
            duration: CalendarStyle.motionEnabled ? 260 : 0
            easing.type: Easing.OutCubic
        }

        Connections {
            target: CalendarState
            function onTodayJumpTickChanged(): void { gridScroll.scrollToNow() }
        }

        Component.onCompleted: {
            const mins = root.nowMinutes > 0 ? root.nowMinutes : (8 * 60)
            contentY = Math.max(0, Math.round(((mins - 120) / 60.0) * root.hourHeight))
        }

        Item {
            width: gridScroll.width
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
                        width: root.gutterWidth - Math.round(8 * root.d)
                        horizontalAlignment: Text.AlignRight
                        text: index === 0 ? "" : DateUtils.formatHourLabel(index, CalendarState.use24Hour)
                        color: CalendarStyle.muted
                        font.family: CalendarStyle.fontNumbers
                        font.pixelSize: CalendarStyle.typeCaption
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

            RowLayout {
                id: weekRow
                x: root.gutterWidth
                y: 0
                width: parent.width - root.gutterWidth
                height: parent.height
                spacing: Math.round(4 * root.d)

                Repeater {
                    model: root.weekDays
                    delegate: Item {
                        id: dayCol
                        required property var modelData
                        required property int index
                        readonly property var layoutEvents: DateUtils.layoutTimedEvents((CalendarState.eventsByDay[modelData.key] ?? []).filter(e => !e.allDay))

                        property bool dragging: false
                        property int dragAnchorMin: 0
                        property int dragCurMin: 0
                        readonly property int selStartMin: Math.min(dayCol.dragAnchorMin, dayCol.dragCurMin)
                        readonly property int selEndMin: Math.max(dayCol.selStartMin + 15, Math.max(dayCol.dragAnchorMin, dayCol.dragCurMin))

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1

                        Rectangle {
                            visible: dayCol.modelData.isToday
                            anchors.fill: parent
                            color: CalendarStyle.tintFill(CalendarStyle.accent)
                            opacity: 0.32
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: 1
                            color: CalendarStyle.hairline
                            opacity: 0.35
                        }

                        // Press & drag vertically to create an event with 15-min snap
                        MouseArea {
                            anchors.fill: parent
                            preventStealing: true
                            cursorShape: dayCol.dragging ? Qt.SizeVerCursor : Qt.CrossCursor
                            onPressed: mouse => {
                                const m = root.snapMinutes(mouse.y)
                                dayCol.dragAnchorMin = m
                                dayCol.dragCurMin = Math.min(24 * 60, m + 30)
                                dayCol.dragging = true
                            }
                            onPositionChanged: mouse => {
                                if (!dayCol.dragging) return
                                dayCol.dragCurMin = root.snapMinutes(mouse.y)
                            }
                            onReleased: {
                                if (!dayCol.dragging) return
                                const sMin = dayCol.selStartMin
                                const rawDiff = Math.abs(dayCol.dragCurMin - dayCol.dragAnchorMin)
                                const eMin = rawDiff < 15 ? Math.min(23 * 60 + 45, sMin + 60) : Math.min(23 * 60 + 45, dayCol.selEndMin)
                                dayCol.dragging = false
                                CalendarState.selectDate(dayCol.modelData.key)
                                CalendarState.openNewEventRange(
                                    dayCol.modelData.key,
                                    root.minsToHHMM(sMin),
                                    dayCol.modelData.key,
                                    root.minsToHHMM(eMin),
                                    false
                                )
                            }
                            onCanceled: dayCol.dragging = false
                        }

                        // Live ghost block during drag-to-create
                        Rectangle {
                            visible: dayCol.dragging
                            z: 15
                            x: Math.round(3 * root.d)
                            width: Math.max(Math.round(24 * root.d), parent.width - Math.round(6 * root.d))
                            y: Math.round((dayCol.selStartMin / 60.0) * root.hourHeight)
                            height: Math.max(Math.round(20 * root.d), Math.round(((dayCol.selEndMin - dayCol.selStartMin) / 60.0) * root.hourHeight))
                            radius: CalendarStyle.compactRadius(7)
                            color: CalendarStyle.accentFill
                            opacity: 0.88

                            Column {
                                anchors.fill: parent
                                anchors.margins: Math.round(5 * root.d)
                                clip: true
                                spacing: Math.round(1 * root.d)

                                StyledText {
                                    width: parent.width
                                    text: Translation.tr("(No title)")
                                    color: CalendarStyle.inkOnAccentFill
                                    font.family: CalendarStyle.fontLabel
                                    font.pixelSize: CalendarStyle.typeCaption
                                    font.weight: CalendarStyle.weight(Font.Bold)
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    width: parent.width
                                    text: root.minsToHHMM(dayCol.selStartMin) + " – " + root.minsToHHMM(dayCol.selEndMin)
                                    color: CalendarStyle.inkOnAccentFill
                                    font.family: CalendarStyle.fontNumbers
                                    font.pixelSize: CalendarStyle.typeCaption
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        Repeater {
                            model: dayCol.layoutEvents
                            delegate: MouseArea {
                                id: evBlock
                                required property var modelData
                                readonly property var ev: modelData.event
                                readonly property int startMin: modelData.startMin
                                readonly property int durMin: modelData.durMin
                                readonly property int colIdx: modelData.col
                                readonly property int colCnt: Math.max(1, modelData.colCount)
                                readonly property real usableW: Math.max(Math.round(24 * root.d), parent.width - Math.round(6 * root.d))
                                readonly property real slotW: evBlock.usableW / evBlock.colCnt
                                readonly property color c: CalendarStyle.resolveEventColor(evBlock.ev.color)
                                readonly property bool canDrag: Boolean(evBlock.ev.writable) && !Boolean(evBlock.ev.isTask)
                                readonly property bool beingMoved: root.moveActive && root.movingEvent && root.movingEvent.id === evBlock.ev.id

                                x: Math.round(3 * root.d + evBlock.colIdx * evBlock.slotW)
                                width: Math.max(Math.round(18 * root.d), Math.round(evBlock.slotW - (evBlock.colCnt > 1 ? Math.round(2 * root.d) : 0)))
                                y: Math.round((evBlock.startMin / 60.0) * root.hourHeight)
                                height: Math.max(Math.round(22 * root.d), Math.round((evBlock.durMin / 60.0) * root.hourHeight) - 2)
                                opacity: evBlock.beingMoved ? 0.3 : 1.0
                                hoverEnabled: true
                                preventStealing: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: evBlock.beingMoved ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                onPressed: mouse => {
                                    if (mouse.button === Qt.RightButton) {
                                        const pt = evBlock.mapToItem(null, mouse.x, mouse.y)
                                        CalendarState.openContextMenu(evBlock.ev, pt.x, pt.y)
                                        return
                                    }
                                    const sp = evBlock.mapToItem(null, mouse.x, mouse.y)
                                    root.pressSceneX = sp.x
                                    root.pressSceneY = sp.y
                                    root.movingEvent = evBlock.ev
                                    root.moveMode = evBlock.canDrag ? "move" : ""
                                    root.origDayIdx = dayCol.index
                                    root.moveDayIdx = dayCol.index
                                    root.origStartMin = evBlock.startMin
                                    root.moveStartMin = evBlock.startMin
                                    root.origDurMin = evBlock.durMin
                                    root.moveDurMin = evBlock.durMin
                                    root.moveOffsetMin = root.snapMinutes(mouse.y)
                                    root.moveActive = false
                                }
                                onPositionChanged: mouse => {
                                    if (!root.movingEvent || root.moveMode !== "move") return
                                    const sp = evBlock.mapToItem(null, mouse.x, mouse.y)
                                    if (!root.moveActive && Math.abs(sp.x - root.pressSceneX) < 6 && Math.abs(sp.y - root.pressSceneY) < 6) return
                                    root.moveActive = true
                                    const wp = evBlock.mapToItem(weekRow, mouse.x, mouse.y)
                                    root.moveDayIdx = Math.max(0, Math.min(6, Math.floor((wp.x / Math.max(1, weekRow.width)) * 7)))
                                    const rawStart = root.snapMinutes(wp.y) - root.moveOffsetMin
                                    root.moveStartMin = Math.max(0, Math.min(24 * 60 - root.moveDurMin, rawStart))
                                }
                                onReleased: mouse => {
                                    if (mouse.button === Qt.RightButton) return
                                    root.commitMove()
                                }
                                onCanceled: root.cancelMove()

                                Rectangle {
                                    anchors.fill: parent
                                    radius: CalendarStyle.compactRadius(6)
                                    color: evBlock.containsMouse ? CalendarStyle.tintFillHover(evBlock.c) : CalendarStyle.tintFill(evBlock.c)
                                    border.width: 1
                                    border.color: evBlock.c

                                    Behavior on color {
                                        enabled: CalendarStyle.motionEnabled
                                        ColorAnimation { duration: CalendarStyle.feedbackDuration }
                                    }

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: Math.round(3 * root.d)
                                        radius: Math.round(2 * root.d)
                                        color: evBlock.c
                                    }

                                    Column {
                                        anchors.fill: parent
                                        anchors.leftMargin: Math.round(7 * root.d)
                                        anchors.rightMargin: Math.round(4 * root.d)
                                        anchors.topMargin: Math.round(3 * root.d)
                                        clip: true
                                        spacing: Math.round(1 * root.d)

                                        StyledText {
                                            width: parent.width
                                            text: String(evBlock.ev.title || "")
                                            color: CalendarStyle.text
                                            font.family: CalendarStyle.fontMain
                                            font.pixelSize: CalendarStyle.typeCaption
                                            font.weight: CalendarStyle.weight(Font.DemiBold)
                                            elide: Text.ElideRight
                                        }

                                        StyledText {
                                            visible: evBlock.height >= Math.round(34 * root.d)
                                            width: parent.width
                                            text: DateUtils.formatTime(evBlock.ev.start, CalendarState.use24Hour)
                                            color: CalendarStyle.subtext
                                            font.family: CalendarStyle.fontNumbers
                                            font.pixelSize: CalendarStyle.typeCaption
                                            elide: Text.ElideRight
                                        }
                                    }

                                    // Bottom resize grip
                                    MouseArea {
                                        id: resizeGrip
                                        visible: evBlock.canDrag
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: Math.round(7 * root.d)
                                        preventStealing: true
                                        cursorShape: Qt.SizeVerCursor
                                        onPressed: {
                                            root.movingEvent = evBlock.ev
                                            root.moveMode = "resize"
                                            root.origDayIdx = dayCol.index
                                            root.moveDayIdx = dayCol.index
                                            root.origStartMin = evBlock.startMin
                                            root.moveStartMin = evBlock.startMin
                                            root.origDurMin = evBlock.durMin
                                            root.moveDurMin = evBlock.durMin
                                            root.moveActive = true
                                        }
                                        onPositionChanged: mouse => {
                                            if (root.moveMode !== "resize") return
                                            const wp = resizeGrip.mapToItem(weekRow, mouse.x, mouse.y)
                                            const endM = Math.max(root.origStartMin + 15, Math.min(24 * 60, root.snapMinutes(wp.y)))
                                            root.moveDurMin = endM - root.origStartMin
                                        }
                                        onReleased: root.commitMove()
                                        onCanceled: root.cancelMove()
                                    }
                                }
                            }
                        }

                        // Live ghost preview while moving or resizing an event into this column
                        Rectangle {
                            visible: root.moveActive && root.movingEvent !== null && root.moveDayIdx === dayCol.index
                            z: 20
                            x: Math.round(3 * root.d)
                            width: Math.max(Math.round(24 * root.d), parent.width - Math.round(6 * root.d))
                            y: Math.round((root.moveStartMin / 60.0) * root.hourHeight)
                            height: Math.max(Math.round(22 * root.d), Math.round((root.moveDurMin / 60.0) * root.hourHeight) - 2)
                            radius: CalendarStyle.compactRadius(6)
                            color: CalendarStyle.resolveEventColor(root.movingEvent ? root.movingEvent.color : "")
                            opacity: 0.9

                            Column {
                                anchors.fill: parent
                                anchors.margins: Math.round(5 * root.d)
                                clip: true
                                spacing: Math.round(1 * root.d)

                                StyledText {
                                    width: parent.width
                                    text: String(root.movingEvent ? root.movingEvent.title : "")
                                    color: CalendarStyle.eventInk(CalendarStyle.resolveEventColor(root.movingEvent ? root.movingEvent.color : ""))
                                    font.family: CalendarStyle.fontMain
                                    font.pixelSize: CalendarStyle.typeCaption
                                    font.weight: CalendarStyle.weight(Font.Bold)
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    width: parent.width
                                    text: DateUtils.minsToHHMM(root.moveStartMin) + " – " + DateUtils.minsToHHMM(root.moveStartMin + root.moveDurMin)
                                    color: CalendarStyle.eventInk(CalendarStyle.resolveEventColor(root.movingEvent ? root.movingEvent.color : ""))
                                    font.family: CalendarStyle.fontNumbers
                                    font.pixelSize: CalendarStyle.typeCaption
                                }
                            }
                        }

                        Rectangle {
                            visible: dayCol.modelData.isToday
                            x: 0
                            y: Math.round((root.nowMinutes / 60.0) * root.hourHeight)
                            width: parent.width
                            height: Math.round(2 * root.d)
                            color: CalendarStyle.danger
                            z: 10

                            Rectangle {
                                width: Math.round(8 * root.d)
                                height: width
                                radius: CalendarStyle.pillRadius(width)
                                x: -Math.round(4 * root.d)
                                anchors.verticalCenter: parent.verticalCenter
                                color: CalendarStyle.danger
                            }
                        }
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

ColumnLayout {
    id: root

    readonly property real d: CalendarStyle.density
    readonly property var weekHeaders: DateUtils.weekdayShortNames(CalendarState.weekStartsMonday, CalendarState.uiLocale)
    readonly property var cells: DateUtils.buildMonthGrid(CalendarState.currentYear, CalendarState.currentMonth, CalendarState.weekStartsMonday, CalendarState.todayKey)
    readonly property int maxChips: root.height >= Math.round(620 * root.d) ? 3 : 2

    // Drag-to-create multi-day range state
    property bool draggingRange: false
    property int dragStartIdx: -1
    property int dragEndIdx: -1
    readonly property int dragMinIdx: root.draggingRange ? Math.min(root.dragStartIdx, root.dragEndIdx) : -1
    readonly property int dragMaxIdx: root.draggingRange ? Math.max(root.dragStartIdx, root.dragEndIdx) : -1

    // Drag-to-move existing event to another day
    property var movingEvent: null
    property int moveOriginIdx: -1
    property int moveTargetIdx: -1
    property real movePressX: 0
    property real movePressY: 0
    property bool moveActive: false

    function cancelMove(): void {
        root.movingEvent = null
        root.moveOriginIdx = -1
        root.moveTargetIdx = -1
        root.moveActive = false
    }

    function commitMove(): void {
        const ev = root.movingEvent
        const wasActive = root.moveActive
        const origI = root.moveOriginIdx
        const tgtI = root.moveTargetIdx
        root.cancelMove()
        if (!ev) return
        if (!wasActive) {
            CalendarState.openEventPreview(ev)
            return
        }
        if (tgtI >= 0 && tgtI !== origI && tgtI < root.cells.length) {
            CalendarState.moveEventToDay(ev, root.cells[tgtI].key)
        }
    }

    function indexFromGridPos(gx: real, gy: real): int {
        if (monthGrid.width <= 0 || monthGrid.height <= 0) return -1
        const col = Math.max(0, Math.min(6, Math.floor((gx / monthGrid.width) * 7)))
        const row = Math.max(0, Math.min(5, Math.floor((gy / monthGrid.height) * 6)))
        return row * 7 + col
    }

    function finishDrag(): void {
        if (!root.draggingRange) return
        const startI = root.dragMinIdx
        const endI = root.dragMaxIdx
        root.draggingRange = false
        root.dragStartIdx = -1
        root.dragEndIdx = -1
        if (startI >= 0 && endI >= 0 && startI !== endI && startI < root.cells.length && endI < root.cells.length) {
            const sCell = root.cells[startI]
            const eCell = root.cells[endI]
            CalendarState.selectDate(sCell.key)
            CalendarState.openNewEventRange(sCell.key, "09:00", eCell.key, "10:00", true)
        }
    }

    spacing: Math.round(6 * root.d)

    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(4 * root.d)

        Repeater {
            model: root.weekHeaders
            delegate: StyledText {
                required property string modelData
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: CalendarStyle.subtext
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeMeta
                font.weight: CalendarStyle.weight(Font.DemiBold)
            }
        }
    }

    GridLayout {
        id: monthGrid
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: 7
        rows: 6
        columnSpacing: Math.round(4 * root.d)
        rowSpacing: Math.round(4 * root.d)

        Repeater {
            model: root.cells
            delegate: CalPlate {
                id: dayCell
                required property var modelData
                required property int index
                readonly property bool isSelected: CalendarState.selectedDateKey === modelData.key
                readonly property bool inDragRange: root.draggingRange && index >= root.dragMinIdx && index <= root.dragMaxIdx
                readonly property bool isDropTarget: root.moveActive && root.moveTargetIdx === index && root.moveTargetIdx !== root.moveOriginIdx
                readonly property var dayEvents: CalendarState.eventsByDay[modelData.key] ?? []
                readonly property var visibleChips: dayCell.dayEvents.slice(0, root.maxChips)
                readonly property int extraCount: Math.max(0, dayCell.dayEvents.length - root.maxChips)

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 1
                radius: CalendarStyle.radiusTile
                color: {
                    if (dayCell.inDragRange || dayCell.isDropTarget) return CalendarStyle.tintFillHover(CalendarStyle.accent)
                    if (dayCell.isSelected) return CalendarStyle.fillActive
                    if (dayCell.modelData.inMonth) return cellArea.containsMouse ? CalendarStyle.fillHover : CalendarStyle.fill
                    return CalendarStyle.fillQuiet
                }

                Rectangle {
                    anchors.fill: parent
                    radius: dayCell.radius
                    color: "transparent"
                    border.width: (dayCell.inDragRange || dayCell.isDropTarget)
                        ? 1.5
                        : (CalendarStyle.isAnsi || dayCell.isSelected || dayCell.modelData.isToday ? 1 : 0)
                    border.color: (dayCell.inDragRange || dayCell.isDropTarget || dayCell.modelData.isToday || (CalendarStyle.isAnsi && dayCell.isSelected))
                        ? CalendarStyle.accent
                        : CalendarStyle.border
                }

                MouseArea {
                    id: cellArea
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    onPressed: {
                        CalendarState.selectDate(dayCell.modelData.key)
                        root.dragStartIdx = dayCell.index
                        root.dragEndIdx = dayCell.index
                        root.draggingRange = true
                    }
                    onPositionChanged: mouse => {
                        if (!root.draggingRange) return
                        const pt = cellArea.mapToItem(monthGrid, mouse.x, mouse.y)
                        const idx = root.indexFromGridPos(pt.x, pt.y)
                        if (idx >= 0) root.dragEndIdx = idx
                    }
                    onReleased: root.finishDrag()
                    onCanceled: {
                        root.draggingRange = false
                        root.dragStartIdx = -1
                        root.dragEndIdx = -1
                    }
                    onDoubleClicked: CalendarState.openNewEvent(dayCell.modelData.key, 9)
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(5 * root.d)
                    spacing: Math.round(3 * root.d)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * root.d)

                        Rectangle {
                            width: Math.round(22 * root.d)
                            height: width
                            radius: CalendarStyle.pillRadius(width)
                            color: dayCell.modelData.isToday ? CalendarStyle.accentFill : "transparent"

                            StyledText {
                                anchors.centerIn: parent
                                text: String(dayCell.modelData.day)
                                font.family: CalendarStyle.fontNumbers
                                font.pixelSize: CalendarStyle.typeMeta
                                font.weight: CalendarStyle.weight(dayCell.modelData.isToday || dayCell.isSelected ? Font.Bold : Font.Medium)
                                color: {
                                    if (dayCell.modelData.isToday) return CalendarStyle.inkOnAccentFill
                                    if (dayCell.modelData.inMonth) return CalendarStyle.text
                                    return CalendarStyle.muted
                                }
                                opacity: dayCell.modelData.inMonth || dayCell.modelData.isToday ? 1.0 : 0.45
                            }
                        }

                        Item { Layout.fillWidth: true }

                        MouseArea {
                            opacity: cellArea.containsMouse && !root.draggingRange ? 1.0 : 0.0
                            enabled: opacity > 0.5
                            implicitWidth: Math.round(18 * root.d)
                            implicitHeight: Math.round(18 * root.d)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: CalendarState.openNewEvent(dayCell.modelData.key, 9)

                            Behavior on opacity {
                                enabled: CalendarStyle.motionEnabled
                                NumberAnimation { duration: CalendarStyle.feedbackDuration }
                            }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: "add"
                                iconSize: Math.round(14 * root.d)
                                color: CalendarStyle.subtext
                            }
                        }
                    }

                    // Live ghost bar when dragging across multiple days
                    Rectangle {
                        visible: dayCell.inDragRange && root.dragMinIdx !== root.dragMaxIdx
                        Layout.fillWidth: true
                        implicitHeight: Math.round(18 * root.d)
                        radius: CalendarStyle.compactRadius(5)
                        color: CalendarStyle.accentFill

                        StyledText {
                            visible: dayCell.index === root.dragMinIdx
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(5 * root.d)
                            verticalAlignment: Text.AlignVCenter
                            text: Translation.tr("New event")
                            color: CalendarStyle.inkOnAccentFill
                            font.family: CalendarStyle.fontLabel
                            font.pixelSize: CalendarStyle.typeCaption
                            font.weight: CalendarStyle.weight(Font.DemiBold)
                            elide: Text.ElideRight
                        }
                    }

                    // Live ghost bar when moving an existing event into this day
                    Rectangle {
                        visible: dayCell.isDropTarget && root.movingEvent !== null
                        Layout.fillWidth: true
                        implicitHeight: Math.round(18 * root.d)
                        radius: CalendarStyle.compactRadius(5)
                        color: CalendarStyle.resolveEventColor(root.movingEvent ? root.movingEvent.color : "")
                        opacity: 0.9

                        StyledText {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(5 * root.d)
                            anchors.rightMargin: Math.round(4 * root.d)
                            verticalAlignment: Text.AlignVCenter
                            text: String(root.movingEvent ? root.movingEvent.title : "")
                            color: CalendarStyle.eventInk(CalendarStyle.resolveEventColor(root.movingEvent ? root.movingEvent.color : ""))
                            font.family: CalendarStyle.fontLabel
                            font.pixelSize: CalendarStyle.typeCaption
                            font.weight: CalendarStyle.weight(Font.DemiBold)
                            elide: Text.ElideRight
                        }
                    }

                    Repeater {
                        model: dayCell.visibleChips
                        delegate: MouseArea {
                            id: pill
                            required property var modelData
                            readonly property color evColor: CalendarStyle.resolveEventColor(modelData.color)
                            readonly property bool beingMoved: root.moveActive && root.movingEvent && root.movingEvent.id === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: Math.round(19 * root.d)
                            opacity: pill.beingMoved ? 0.35 : 1.0
                            hoverEnabled: true
                            preventStealing: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: pill.beingMoved ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            onPressed: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    const sp = pill.mapToItem(null, mouse.x, mouse.y)
                                    CalendarState.openContextMenu(modelData, sp.x, sp.y)
                                    return
                                }
                                const sp = pill.mapToItem(null, mouse.x, mouse.y)
                                root.movePressX = sp.x
                                root.movePressY = sp.y
                                root.movingEvent = modelData
                                root.moveOriginIdx = dayCell.index
                                root.moveTargetIdx = dayCell.index
                                root.moveActive = false
                            }
                            onPositionChanged: mouse => {
                                if (!root.movingEvent || !root.movingEvent.writable) return
                                const sp = pill.mapToItem(null, mouse.x, mouse.y)
                                if (!root.moveActive && Math.abs(sp.x - root.movePressX) < 6 && Math.abs(sp.y - root.movePressY) < 6) return
                                root.moveActive = true
                                const gp = pill.mapToItem(monthGrid, mouse.x, mouse.y)
                                const idx = root.indexFromGridPos(gp.x, gp.y)
                                if (idx >= 0) root.moveTargetIdx = idx
                            }
                            onReleased: mouse => {
                                if (mouse.button === Qt.RightButton) return
                                root.commitMove()
                            }
                            onCanceled: root.cancelMove()

                            Rectangle {
                                anchors.fill: parent
                                radius: CalendarStyle.compactRadius(5)
                                color: pill.modelData.allDay
                                    ? pill.evColor
                                    : (pill.containsMouse ? CalendarStyle.tintFillHover(pill.evColor) : CalendarStyle.tintFill(pill.evColor))

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Math.round(5 * root.d)
                                    anchors.rightMargin: Math.round(4 * root.d)
                                    spacing: Math.round(4 * root.d)

                                    MaterialSymbol {
                                        visible: Boolean(pill.modelData.isTask)
                                        text: pill.modelData.completed ? "check_circle" : "radio_button_unchecked"
                                        iconSize: Math.round(12 * root.d)
                                        color: pill.modelData.allDay ? CalendarStyle.eventInk(pill.evColor) : pill.evColor
                                    }

                                    Rectangle {
                                        visible: !pill.modelData.allDay && !pill.modelData.isTask
                                        width: Math.round(5 * root.d)
                                        height: width
                                        radius: width / 2
                                        color: pill.evColor
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: (pill.modelData.allDay ? "" : (DateUtils.formatTime(pill.modelData.start, CalendarState.use24Hour) + " ")) + String(pill.modelData.title || "")
                                        color: pill.modelData.allDay ? CalendarStyle.eventInk(pill.evColor) : CalendarStyle.text
                                        font.family: CalendarStyle.fontMain
                                        font.pixelSize: CalendarStyle.typeCaption
                                        font.weight: CalendarStyle.weight(Font.Medium)
                                        font.strikeout: Boolean(pill.modelData.isTask && pill.modelData.completed)
                                        opacity: pill.modelData.isTask && pill.modelData.completed ? 0.65 : 1.0
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }

                    MouseArea {
                        visible: dayCell.extraCount > 0
                        Layout.fillWidth: true
                        implicitHeight: Math.round(16 * root.d)
                        cursorShape: Qt.PointingHandCursor
                        onClicked: CalendarState.openDayPopover(dayCell.modelData.key)

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Translation.tr("+%1 more").arg(dayCell.extraCount)
                            color: CalendarStyle.accent
                            font.family: CalendarStyle.fontLabel
                            font.pixelSize: CalendarStyle.typeCaption
                            font.weight: CalendarStyle.weight(Font.DemiBold)
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}

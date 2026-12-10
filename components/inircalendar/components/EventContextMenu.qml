pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

Item {
    id: root

    readonly property real d: CalendarStyle.density
    readonly property var ev: CalendarState.contextEvent || ({})
    readonly property bool isTask: Boolean(root.ev.isTask)
    readonly property bool writable: Boolean(root.ev.writable)
    readonly property string meetLink: DateUtils.extractMeetingLink(root.ev.location, root.ev.description)
    property bool entered: false

    Component.onCompleted: root.entered = true

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: CalendarState.contextOpen = false
    }

    CalPlate {
        id: menuCard
        readonly property real pad: Math.round(10 * root.d)
        readonly property point localPt: root.mapFromItem(null, CalendarState.contextX, CalendarState.contextY)
        width: Math.round(236 * root.d)
        height: menuCol.implicitHeight + Math.round(16 * root.d)
        x: Math.max(pad, Math.min(root.width - width - pad, menuCard.localPt.x))
        y: Math.max(pad, Math.min(root.height - height - pad, menuCard.localPt.y))
        radius: CalendarStyle.radiusTile
        color: CalendarStyle.surface
        opacity: root.entered ? 1.0 : 0.0
        scale: root.entered ? 1.0 : 0.94

        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: menuCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.round(8 * root.d)
            spacing: Math.round(4 * root.d)

            // Title preview
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Math.round(6 * root.d)
                Layout.rightMargin: Math.round(6 * root.d)
                spacing: Math.round(6 * root.d)

                Rectangle {
                    width: Math.round(8 * root.d)
                    height: width
                    radius: width / 2
                    color: CalendarStyle.resolveEventColor(root.ev.color)
                }

                StyledText {
                    Layout.fillWidth: true
                    text: String(root.ev.title || Translation.tr("(No title)"))
                    color: CalendarStyle.subtext
                    font.family: CalendarStyle.fontLabel
                    font.pixelSize: CalendarStyle.typeCaption
                    font.weight: CalendarStyle.weight(Font.DemiBold)
                    elide: Text.ElideRight
                }
            }

            // Quick color recolor palette (for writable events)
            Flow {
                visible: root.writable && !root.isTask
                Layout.fillWidth: true
                Layout.leftMargin: Math.round(6 * root.d)
                Layout.rightMargin: Math.round(6 * root.d)
                Layout.topMargin: Math.round(2 * root.d)
                Layout.bottomMargin: Math.round(2 * root.d)
                spacing: Math.round(5 * root.d)

                Repeater {
                    model: CalendarState.presetColors
                    delegate: MouseArea {
                        id: sw
                        required property var modelData
                        readonly property bool picked: String(root.ev.color || "").toUpperCase() === String(modelData.hex).toUpperCase()
                        implicitWidth: Math.round(16 * root.d)
                        implicitHeight: implicitWidth
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            CalendarState.quickRecolorEvent(root.ev, String(modelData.hex))
                            CalendarState.contextOpen = false
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: CalendarStyle.resolveEventColor(sw.modelData.hex)
                            border.width: sw.picked ? 2 : 0
                            border.color: CalendarStyle.text
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: CalendarStyle.hairline; opacity: 0.5 }

            Repeater {
                model: {
                    const list = [{ id: "preview", icon: "visibility", label: Translation.tr("View details"), danger: false }]
                    if (root.isTask && root.writable && root.ev.taskObj) {
                        list.push({
                            id: "toggle_task",
                            icon: root.ev.completed ? "undo" : "check_circle",
                            label: root.ev.completed ? Translation.tr("Mark pending") : Translation.tr("Mark completed"),
                            danger: false
                        })
                    }
                    if (root.writable) {
                        list.push({ id: "edit", icon: "edit", label: Translation.tr("Edit"), danger: false })
                    }
                    if (root.writable && !root.isTask) {
                        list.push({ id: "duplicate", icon: "content_copy", label: Translation.tr("Duplicate"), danger: false })
                    }
                    if (root.meetLink.length > 0) {
                        list.push({ id: "join", icon: "videocam", label: Translation.tr("Join meeting"), danger: false })
                        list.push({ id: "copy_link", icon: "link", label: Translation.tr("Copy meeting link"), danger: false })
                    }
                    if (root.writable) {
                        list.push({ id: "delete", icon: "delete", label: Translation.tr("Delete"), danger: true })
                    }
                    return list
                }

                delegate: MouseArea {
                    id: mItem
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: Math.round(30 * root.d)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const target = root.ev
                        const act = mItem.modelData.id
                        CalendarState.contextOpen = false
                        if (act === "preview") CalendarState.openEventPreview(target)
                        else if (act === "edit") CalendarState.openEditEvent(target)
                        else if (act === "duplicate") CalendarState.duplicateEvent(target)
                        else if (act === "toggle_task" && target.taskObj) CalendarState.toggleTask(target.taskObj)
                        else if (act === "join") Qt.openUrlExternally(root.meetLink)
                        else if (act === "copy_link") CalendarState.copyText(root.meetLink)
                        else if (act === "delete") {
                            if (target.isTask && target.taskObj) CalendarState.deleteTask(target.taskObj)
                            else CalendarState.deleteEvent(target)
                        }
                    }

                    CalSquircle {
                        anchors.fill: parent
                        radius: CalendarStyle.radiusRow
                        color: mItem.containsMouse
                            ? (mItem.modelData.danger ? CalendarStyle.tintFillHover(CalendarStyle.danger) : CalendarStyle.fillHover)
                            : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(8 * root.d)
                            anchors.rightMargin: Math.round(8 * root.d)
                            spacing: Math.round(8 * root.d)

                            MaterialSymbol {
                                text: mItem.modelData.icon
                                iconSize: Math.round(15 * root.d)
                                color: mItem.modelData.danger ? CalendarStyle.danger : CalendarStyle.subtext
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: mItem.modelData.label
                                color: mItem.modelData.danger ? CalendarStyle.danger : CalendarStyle.text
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
}

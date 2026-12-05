pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.waffle.looks

Item {
    id: root

    readonly property var pinned: TaskbarApps.apps.filter(app => app.pinned && app.toplevels.length === 0)
    readonly property var running: TaskbarApps.apps.filter(app => app.toplevels.length > 0)
    readonly property bool hovered: hover.hovered

    Layout.fillHeight: true
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    HoverHandler { id: hover }

    RowLayout {
        id: row
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: Lattice.space1

        Repeater {
            model: ScriptModel {
                objectProp: "appId"
                values: root.pinned
            }
            delegate: TaskAppButton {
                required property var modelData
                appEntry: modelData
                preview: popup
            }
        }

        LDivider {
            vertical: true
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: Lattice.space2
            Layout.rightMargin: Lattice.space2
            visible: root.pinned.length > 0 && root.running.length > 0
        }

        Repeater {
            model: ScriptModel {
                objectProp: "appId"
                values: root.running
            }
            delegate: TaskAppButton {
                required property var modelData
                appEntry: modelData
                preview: popup
            }
        }
    }

    TaskPreview {
        id: popup
        tasksHovered: root.hovered
        anchor.window: root.QsWindow.window
    }
}

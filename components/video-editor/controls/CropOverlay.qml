// SPDX-License-Identifier: GPL-3.0-only
pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common.widgets
import "../state"

Item {
    id: root
    required property EditorSession session

    component CropHandle: Item {
        id: handle
        required property string horizontal
        required property string vertical
        readonly property bool corner: horizontal !== "" && vertical !== ""
        width: corner || horizontal !== "" ? 28 : 30
        height: corner || vertical !== "" ? 28 : 22
        x: horizontal === "left" ? -width / 2 : horizontal === "right" ? parent.width - width / 2 : (parent.width - width) / 2
        y: vertical === "top" ? -height / 2 : vertical === "bottom" ? parent.height - height / 2 : (parent.height - height) / 2
        z: 3
        Rectangle {
            anchors.centerIn: parent
            width: handle.corner ? EditorSkin.body : handle.horizontal !== "" ? EditorSkin.small * 2 : EditorSkin.body + EditorSkin.small
            height: handle.corner ? EditorSkin.body : handle.vertical !== "" ? EditorSkin.small * 2 : EditorSkin.body + EditorSkin.small
            radius: handle.corner ? EditorSkin.smallRadius / 2 : width / 2
            color: EditorSkin.colors.accent
            border.width: Math.max(1, EditorSkin.edgeWidth)
            border.color: EditorSkin.colors.page
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            preventStealing: true
            cursorShape: handle.corner
                ? ((handle.horizontal === "left" && handle.vertical === "top") || (handle.horizontal === "right" && handle.vertical === "bottom")
                    ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor)
                : handle.horizontal !== "" ? Qt.SizeHorCursor : Qt.SizeVerCursor
            property real pressRootX: 0
            property real pressRootY: 0
            property real startX: 0
            property real startY: 0
            property real startW: 1
            property real startH: 1
            onPressed: mouse => {
                const point = handle.mapToItem(root, mouse.x, mouse.y);
                pressRootX = point.x;
                pressRootY = point.y;
                startX = root.session.cropX;
                startY = root.session.cropY;
                startW = root.session.cropW;
                startH = root.session.cropH;
            }
            onPositionChanged: mouse => {
                if (!pressed) return;
                const point = handle.mapToItem(root, mouse.x, mouse.y);
                root.session.resizeCrop(handle.horizontal, handle.vertical, startX, startY, startW, startH,
                                        (point.x - pressRootX) / root.width, (point.y - pressRootY) / root.height);
            }
        }
    }

    Rectangle { anchors.left: parent.left; anchors.right: parent.right; height: box.y; color: EditorSkin.colors.scrim }
    Rectangle { anchors.left: parent.left; anchors.right: parent.right; y: box.y + box.height; height: Math.max(0, root.height - y); color: EditorSkin.colors.scrim }
    Rectangle { y: box.y; width: box.x; height: box.height; color: EditorSkin.colors.scrim }
    Rectangle { x: box.x + box.width; y: box.y; width: Math.max(0, root.width - x); height: box.height; color: EditorSkin.colors.scrim }
    Item {
        id: box
        x: root.session.cropX * root.width
        y: root.session.cropY * root.height
        width: root.session.cropW * root.width
        height: root.session.cropH * root.height
        Rectangle {
            anchors.fill: parent
            color: "transparent" // literal: only the crop outline paints
            border.color: EditorSkin.colors.accent
            border.width: Math.max(1, Math.round(EditorSkin.small / 3))
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.SizeAllCursor
            preventStealing: true
            property real pressRootX: 0
            property real pressRootY: 0
            property real startX: 0
            property real startY: 0
            onPressed: mouse => {
                const point = mapToItem(root, mouse.x, mouse.y);
                pressRootX = point.x;
                pressRootY = point.y;
                startX = root.session.cropX;
                startY = root.session.cropY;
            }
            onPositionChanged: mouse => {
                if (!pressed) return;
                const point = mapToItem(root, mouse.x, mouse.y);
                root.session.moveCrop(startX + (point.x - pressRootX) / root.width,
                                      startY + (point.y - pressRootY) / root.height);
            }
        }
        CropHandle { horizontal: "left"; vertical: "top" }
        CropHandle { horizontal: "right"; vertical: "top" }
        CropHandle { horizontal: "left"; vertical: "bottom" }
        CropHandle { horizontal: "right"; vertical: "bottom" }
        CropHandle { horizontal: ""; vertical: "top" }
        CropHandle { horizontal: ""; vertical: "bottom" }
        CropHandle { horizontal: "left"; vertical: "" }
        CropHandle { horizontal: "right"; vertical: "" }
    }
}

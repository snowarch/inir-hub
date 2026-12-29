pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import "../state"

// Pure vector diagram of a laptop + external TV/monitor pair using FamilyStyle tokens.
Item {
    id: root

    required property string mode
    property bool highlighted: false
    property bool enabledState: true

    readonly property real d: CastStyle.density
    readonly property real laptopW: Math.round(32 * root.d)
    readonly property real laptopH: Math.round(21 * root.d)
    readonly property real tvW: Math.round(36 * root.d)
    readonly property real tvH: Math.round(23 * root.d)
    readonly property real gap: root.mode === "extend" ? Math.round(2 * root.d) : Math.round(8 * root.d)
    readonly property real lineW: CastStyle.sharpGeometry ? 1 : Math.max(1, Math.round(1.5 * root.d))
    readonly property int animMs: CastStyle.duration(180)

    readonly property bool laptopLit: root.mode !== "secondOnly"
    readonly property bool tvLit: root.mode !== "pcOnly"
    readonly property color activeStroke: !root.enabledState ? FamilyStyle.border
        : root.highlighted ? FamilyStyle.accent
        : FamilyStyle.textSecondary
    readonly property color activeFill: root.enabledState && root.highlighted
        ? FamilyStyle.tintFill(FamilyStyle.accent)
        : FamilyStyle.fillQuiet

    implicitWidth: root.laptopW + root.tvW + root.gap
    implicitHeight: root.tvH + Math.round(7 * root.d)

    // Left unit: Laptop panel + keyboard deck
    Item {
        id: laptopUnit
        x: 0
        y: Math.round((root.tvH - root.laptopH) / 2)
        width: root.laptopW
        height: root.laptopH + Math.round(5 * root.d)

        Rectangle {
            id: laptopScreen
            width: parent.width
            height: root.laptopH
            radius: CastStyle.iconRadius(3 * root.d)
            color: root.laptopLit ? root.activeFill : "transparent"
            border.width: root.lineW
            border.color: root.laptopLit ? root.activeStroke : FamilyStyle.border
            opacity: root.laptopLit ? 1.0 : 0.5
            Behavior on color { ColorAnimation { duration: root.animMs } }
            Behavior on border.color { ColorAnimation { duration: root.animMs } }

            Rectangle {
                visible: root.mode === "duplicate" || root.mode === "pcOnly"
                anchors.centerIn: parent
                width: Math.round(parent.width * 0.46)
                height: Math.round(parent.height * 0.38)
                radius: CastStyle.iconRadius(2 * root.d)
                color: root.activeStroke
                Behavior on color { ColorAnimation { duration: root.animMs } }
            }
        }

        Rectangle {
            anchors.top: laptopScreen.bottom
            anchors.topMargin: Math.round(2 * root.d)
            anchors.horizontalCenter: laptopScreen.horizontalCenter
            width: parent.width + Math.round(4 * root.d)
            height: root.lineW
            radius: CastStyle.sharpGeometry ? 0 : root.lineW
            color: root.laptopLit ? root.activeStroke : FamilyStyle.border
            opacity: laptopScreen.opacity
            Behavior on color { ColorAnimation { duration: root.animMs } }
        }
    }

    // Right unit: External TV / Monitor + stand neck
    Item {
        id: tvUnit
        x: root.laptopW + root.gap
        y: 0
        width: root.tvW
        height: root.implicitHeight

        Rectangle {
            id: tvScreen
            width: parent.width
            height: root.tvH
            radius: CastStyle.iconRadius(3 * root.d)
            color: root.tvLit ? root.activeFill : "transparent"
            border.width: root.lineW
            border.color: root.tvLit ? root.activeStroke : FamilyStyle.border
            opacity: root.tvLit ? 1.0 : 0.5
            Behavior on color { ColorAnimation { duration: root.animMs } }
            Behavior on border.color { ColorAnimation { duration: root.animMs } }

            Rectangle {
                visible: root.mode === "duplicate" || root.mode === "secondOnly"
                anchors.centerIn: parent
                width: Math.round(parent.width * 0.48)
                height: Math.round(parent.height * 0.4)
                radius: CastStyle.iconRadius(2 * root.d)
                color: root.activeStroke
                Behavior on color { ColorAnimation { duration: root.animMs } }
            }
        }

        Rectangle {
            anchors.top: tvScreen.bottom
            anchors.topMargin: Math.round(2 * root.d)
            anchors.horizontalCenter: tvScreen.horizontalCenter
            width: Math.round(14 * root.d)
            height: root.lineW
            radius: CastStyle.sharpGeometry ? 0 : root.lineW
            color: root.tvLit ? root.activeStroke : FamilyStyle.border
            opacity: tvScreen.opacity
            Behavior on color { ColorAnimation { duration: root.animMs } }
        }
    }

    // Panoramic bar across both displays for Extend mode
    Rectangle {
        visible: root.mode === "extend"
        x: Math.round(root.laptopW * 0.28)
        y: Math.round((root.tvH - height) / 2)
        width: root.implicitWidth - Math.round(root.laptopW * 0.56)
        height: Math.round(root.laptopH * 0.36)
        radius: CastStyle.iconRadius(2 * root.d)
        color: root.activeStroke
        Behavior on color { ColorAnimation { duration: root.animMs } }
    }
}

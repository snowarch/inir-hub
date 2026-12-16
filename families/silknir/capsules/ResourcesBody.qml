pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Lazy-loaded Resources & Battery capsule body.
// Holds ResourceUsage.keepAlive(root) strictly while open && visible && worn;
// releases immediately on close/hide/destruction so polling auto-stops within 15 s.
ColumnLayout {
    id: root

    property var targetScreen: null

    readonly property bool shouldPoll: root.visible
        && SilkState.worn
        && SilkState.openCapsule === "resources"
    property bool _holdingPoll: false

    function _syncPoll(): void {
        if (root.shouldPoll && !root._holdingPoll) {
            root._holdingPoll = true
            ResourceUsage.keepAlive(root)
        } else if (!root.shouldPoll && root._holdingPoll) {
            root._holdingPoll = false
            ResourceUsage.releaseKeepAlive(root)
        }
    }

    onShouldPollChanged: root._syncPoll()
    Component.onCompleted: root._syncPoll()
    Component.onDestruction: {
        if (root._holdingPoll) {
            root._holdingPoll = false
            ResourceUsage.releaseKeepAlive(root)
        }
    }

    readonly property real cpuRatio: Math.max(0, Math.min(1, Number(ResourceUsage.cpuUsage ?? 0)))
    readonly property real memRatio: Math.max(0, Math.min(1, Number(ResourceUsage.memoryUsedPercentage ?? 0)))
    readonly property real batRatio: Math.max(0, Math.min(1, Number(Battery.percentage ?? 0)))

    readonly property string batteryStatusLabel: {
        if (!Battery.available)
            return Translation.tr("AC Power")
        if (Battery.isCharging)
            return Translation.tr("Charging")
        if (Battery.isFull)
            return Translation.tr("Full")
        if (Battery.onBattery)
            return Translation.tr("Discharging")
        return Translation.tr("Plugged in")
    }

    function meterColor(ratio: real): color {
        if (ratio >= 0.88) return SilkStyle.colorCrimson
        if (ratio >= 0.70) return SilkStyle.colorAmber
        return SilkStyle.colorMoss
    }

    spacing: 8

    // CPU header + meter
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: Translation.tr("CPU")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorSilk
        }

        Item { Layout.fillWidth: true }

        Text {
            text: Math.round(root.cpuRatio * 100) + "%"
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeFootnote
            color: SilkStyle.colorBone
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 5
        radius: 3
        color: ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.14)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(0, Math.min(parent.width, parent.width * root.cpuRatio))
            radius: 3
            color: root.meterColor(root.cpuRatio)
        }
    }

    // Memory header + meter
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: Translation.tr("Memory")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorSilk
        }

        Item { Layout.fillWidth: true }

        Text {
            text: ResourceUsage.memoryTotal > 0
                ? ResourceUsage.kbToGbString(ResourceUsage.memoryUsed)
                    + " (" + Math.round(root.memRatio * 100) + "%)"
                : Math.round(root.memRatio * 100) + "%"
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeFootnote
            color: SilkStyle.colorBone
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 5
        radius: 3
        color: ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.14)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(0, Math.min(parent.width, parent.width * root.memRatio))
            radius: 3
            color: root.meterColor(root.memRatio)
        }
    }

    // Hairline divider
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: SilkStyle.colorThread
    }

    // Battery / Power section
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            text: Battery.available ? Translation.tr("Battery") : Translation.tr("Power")
            font.family: SilkStyle.fontDisplay
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorSilk
        }

        Item { Layout.fillWidth: true }

        Text {
            text: Battery.available
                ? Math.round(root.batRatio * 100) + "% · " + root.batteryStatusLabel
                : root.batteryStatusLabel
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeFootnote
            color: Battery.available && Battery.isLow ? SilkStyle.colorCrimson : SilkStyle.colorAmber
        }
    }

    Rectangle {
        Layout.fillWidth: true
        visible: Battery.available
        implicitHeight: 5
        radius: 3
        color: ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.14)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(0, Math.min(parent.width, parent.width * root.batRatio))
            radius: 3
            color: Battery.isLow
                ? SilkStyle.colorCrimson
                : (Battery.isCharging ? SilkStyle.colorAmber : SilkStyle.colorMoss)
        }
    }
}

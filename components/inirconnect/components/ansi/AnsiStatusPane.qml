pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import "../../state"

// ANSi telemetry pane matching SystemPane's label + character gauge + right-aligned readout.
AnsiFrame {
    id: root

    title: Translation.tr("DEVICE STATUS")
    status: AndroidState.connected ? `${AndroidState.batteryLevel >= 0 ? AndroidState.batteryLevel + "%" : "--"}` : ConnectStyle.say(Translation.tr("Offline"))
    padX: 10
    padY: 4

    readonly property real battRatio: AndroidState.batteryLevel >= 0 ? AndroidState.batteryLevel / 100.0 : 0
    readonly property real sigRatio: AndroidState.signalStrength >= 0 ? Math.min(1, AndroidState.signalStrength / 4.0) : 0
    readonly property string sigLabel: {
        if (!AndroidState.connected || AndroidState.signalStrength < 0) return "--"
        if (AndroidState.signalStrength >= 4) return Translation.tr("Excellent")
        if (AndroidState.signalStrength >= 3) return Translation.tr("Good")
        if (AndroidState.signalStrength >= 2) return Translation.tr("Fair")
        return Translation.tr("Weak")
    }

    ColumnLayout {
        width: parent.width
        spacing: 2

        // Battery row
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: Math.round(52 * ConnectStyle.density)
                text: ConnectStyle.say(Translation.tr("Battery"))
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: ConnectStyle.subtext
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }

            AnsiGauge {
                Layout.fillWidth: true
                value: root.battRatio
                hot: true
                fillColor: AndroidState.batteryCharging
                    ? ConnectStyle.success
                    : (AndroidState.batteryLevel >= 0 && AndroidState.batteryLevel <= 20 ? ConnectStyle.danger : ConnectStyle.accent)
            }

            Text {
                Layout.preferredWidth: Math.round(78 * ConnectStyle.density)
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: {
                    if (AndroidState.batteryLevel < 0) return "--"
                    return AndroidState.batteryCharging
                        ? `${AndroidState.batteryLevel}% +`
                        : `${AndroidState.batteryLevel}%`
                }
                textFormat: Text.PlainText
                color: AndroidState.batteryCharging ? ConnectStyle.success : ConnectStyle.text
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }
        }

        // Network row
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: Math.round(52 * ConnectStyle.density)
                text: ConnectStyle.say(Translation.tr("Network"))
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: ConnectStyle.subtext
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: AndroidState.connected ? (AndroidState.networkType || "--") : ConnectStyle.say(Translation.tr("Offline"))
                textFormat: Text.PlainText
                color: AndroidState.connected ? ConnectStyle.text : ConnectStyle.muted
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }

            Text {
                Layout.preferredWidth: Math.round(78 * ConnectStyle.density)
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: AndroidState.deviceIp.length > 0 ? AndroidState.deviceIp : (AndroidState.hasAdb ? "usb" : "--")
                textFormat: Text.PlainText
                color: ConnectStyle.muted
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }
        }

        // Signal row
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: Math.round(52 * ConnectStyle.density)
                text: ConnectStyle.say(Translation.tr("Signal"))
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: ConnectStyle.subtext
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }

            AnsiGauge {
                Layout.fillWidth: true
                value: root.sigRatio
                fillColor: ConnectStyle.accent
            }

            Text {
                Layout.preferredWidth: Math.round(78 * ConnectStyle.density)
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: ConnectStyle.say(root.sigLabel)
                textFormat: Text.PlainText
                color: ConnectStyle.subtext
                font.family: ConnectStyle.fontMono
                font.pixelSize: ConnectStyle.typeCaption
                renderType: Text.NativeRendering
            }
        }
    }
}

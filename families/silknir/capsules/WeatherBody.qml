pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// Lazy-loaded Weather capsule body.
// Consumes Weather.{enabled, data, visibleCity, showVisibleCity, getData} with clean empty/disabled fallback.
ColumnLayout {
    id: root

    property var targetScreen: null

    readonly property var weatherData: Weather.data ?? ({})
    readonly property string tempText: String(root.weatherData.temp ?? "--°C")
    readonly property bool hasData: Weather.enabled
        && root.tempText.length > 0
        && root.tempText !== "--°C"
        && root.tempText !== "--"
    readonly property var forecastSlice: {
        const list = root.weatherData.forecast ?? []
        return Array.isArray(list) ? list.slice(0, 3) : []
    }

    spacing: 8

    // Fallback state when weather is disabled or still fetching
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.hasData
        spacing: 8

        Item { Layout.fillHeight: true }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Weather.enabled ? "cloud_sync" : "cloud_off"
            font.family: SilkStyle.fontIcon
            font.pixelSize: SilkStyle.typeTitle
            color: SilkStyle.colorMute
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Weather.enabled
                ? Translation.tr("Waiting for weather data")
                : Translation.tr("Weather disabled")
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeMeta
            color: SilkStyle.colorBone
            wrapMode: Text.WordWrap
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            visible: Weather.enabled
            implicitWidth: refreshLabel.implicitWidth + 20
            implicitHeight: 26
            radius: SilkStyle.radiusRow
            color: refreshMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
            border.width: 1
            border.color: refreshMouse.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

            Text {
                id: refreshLabel
                anchors.centerIn: parent
                text: Translation.tr("Refresh")
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorSilk
            }

            MouseArea {
                id: refreshMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Weather.getData()
            }
        }

        Item { Layout.fillHeight: true }
    }

    // Active weather data view
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.hasData
        spacing: 7

        // City + Current Temp
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: Weather.showVisibleCity ? Weather.visibleCity : Translation.tr("Local Weather")
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeMeta
                color: SilkStyle.colorSilk
                elide: Text.ElideRight
            }

            Text {
                text: root.tempText
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeLabel
                font.weight: Font.Medium
                color: SilkStyle.colorAmber
            }
        }

        // Condition row
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: Translation.tr("Condition")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            Item { Layout.fillWidth: true }

            Text {
                Layout.maximumWidth: 160
                text: String(root.weatherData.description ?? "").length > 0
                    ? String(root.weatherData.description)
                    : Translation.tr("Clear")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorBone
                elide: Text.ElideRight
            }
        }

        // Humidity & Wind row
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: Translation.tr("Humidity · Wind")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            Item { Layout.fillWidth: true }

            Text {
                text: String(root.weatherData.humidity ?? "--") + " · " + String(root.weatherData.wind ?? "--")
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorBone
            }
        }

        // Hairline divider
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: SilkStyle.colorThread
        }

        // 3-day forecast strip (or feels-like fallback when forecast is empty)
        RowLayout {
            Layout.fillWidth: true
            visible: root.forecastSlice.length > 0
            spacing: 8

            Repeater {
                model: root.forecastSlice

                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: String(parent.modelData?.dayName ?? "")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorMute
                    }

                    Text {
                        text: String(parent.modelData?.hi ?? "--")
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeFootnote
                        font.weight: Font.Medium
                        color: SilkStyle.colorAmber
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.forecastSlice.length === 0
            spacing: 8

            Text {
                text: Translation.tr("Feels like")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            Item { Layout.fillWidth: true }

            Text {
                text: String(root.weatherData.tempFeelsLike ?? root.tempText)
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorAmber
            }
        }
    }
}

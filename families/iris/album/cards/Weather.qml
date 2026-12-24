pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.album.kit

// The weather as a sleeve: what it is now printed large on the picture's colour, the hours on a plate under it, and three
// facts on another.
Column {
    id: root
    property var card: null
    readonly property real d: IrisStyle.density
    readonly property bool known: Weather.enabled && /[0-9]/.test(String(Weather.data?.temp ?? ""))
    readonly property string glyph: Icons.getWeatherIcon(Weather.data?.wCode, Weather.isNightNow()) ?? "cloud"
    readonly property var hours: Array.from(Weather.data?.hourly ?? [])
    function degrees(value: var): string { return String(value ?? "").replace(/°[CF]$/, "°") }
    spacing: Math.round(8 * root.d)

    ClippingRectangle {
        width: parent.width
        height: Math.round(132 * root.d)
        radius: IrisStyle.radiusTile
        color: field.low
        AlbumField {
            id: field
            anchors.fill: parent
            glyph: root.known ? root.glyph : "cloud_off"
            turn: Weather.isNightNow() ? 24 : -12 // iris-literal: a step of the wheel, the night's and the day's
        }
        AlbumWords {
            x: Math.round(14 * root.d)
            y: Math.round(12 * root.d)
            width: parent.width - 2 * x - refresh.width
            color: field.ink
            text: Weather.showVisibleCity && Weather.visibleCity ? Weather.visibleCity : Translation.tr("Now")
        }
        AlbumMark {
            id: refresh
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.round(6 * root.d)
            size: Math.round(17 * root.d)
            ink: field.ink
            enabled: Weather.enabled && !Weather.hasRunningRequests()
            glyph: "refresh"
            label: Translation.tr("Refresh weather")
            onClicked: Weather.forceRefresh()
        }
        Column {
            x: Math.round(14 * root.d)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(12 * root.d)
            width: parent.width - 2 * x
            AlbumWords {
                visible: root.known
                text: root.degrees(Weather.data?.temp)
                color: field.ink
                voice: "page"
                font.pixelSize: Math.round(46 * root.d)
            }
            AlbumWords {
                width: parent.width
                color: field.ink
                wrapMode: root.known ? Text.NoWrap : Text.WordWrap
                text: root.known ? Weather.withRain(Weather.data?.description, true)
                    : !Weather.enabled ? Translation.tr("Enable weather in Settings to see your forecast.")
                    : Weather.hasRunningRequests() ? Translation.tr("Fetching your forecast…") : Translation.tr("Weather unavailable. Try refreshing.")
            }
        }
    }
    AlbumSlab {
        visible: root.known && root.hours.length > 0
        width: parent.width
        Flickable {
            id: strip
            // Whole hours only: as many as fit, the rest a scroll away.
            readonly property int shown: Math.max(1, Math.min(root.hours.length, Math.floor(strip.width / (48 * root.d))))
            width: parent.width
            height: row.height
            contentWidth: row.width
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            IrisScrollFeel {}
            Row {
                id: row
                Repeater {
                    model: root.hours
                    Column {
                        id: hour
                        required property var modelData
                        required property int index
                        readonly property bool first: hour.index === 0
                        readonly property string glyph: Icons.getWeatherIcon(hour.modelData.code, hour.modelData.isNight) ?? "cloud"
                        width: strip.width / strip.shown
                        spacing: Math.round(4 * root.d)
                        Accessible.name: hour.modelData.label + ", " + hour.modelData.temp
                        AlbumWords { anchors.horizontalCenter: parent.horizontalCenter; voice: "small"; level: hour.first ? 1 : 3; text: hour.first ? Translation.tr("Now") : hour.modelData.label; font.features: ({ "tnum": 1 }) }
                        MaterialSymbol { anchors.horizontalCenter: parent.horizontalCenter; text: hour.glyph; fill: 1; iconSize: Math.round(18 * root.d); color: hour.first ? IrisTone.spark : IrisTone.ink2 }
                        AlbumWords { anchors.horizontalCenter: parent.horizontalCenter; text: hour.modelData.temp; font.features: ({ "tnum": 1 }) }
                        AlbumWords { anchors.horizontalCenter: parent.horizontalCenter; voice: "small"; text: Weather.probability(hour.modelData); color: IrisTone.spark }
                    }
                }
            }
        }
    }
    AlbumSlab {
        visible: root.known
        width: parent.width
        Row {
            width: parent.width
            Repeater {
                model: [
                    { label: Translation.tr("Feels like"), value: root.degrees(Weather.data?.tempFeelsLike) },
                    { label: Translation.tr("High and low"), value: root.degrees(Weather.data?.tempMax) + " / " + root.degrees(Weather.data?.tempMin) },
                    { label: Translation.tr("Humidity"), value: String(Weather.data?.humidity ?? "") }
                ]
                Column {
                    required property var modelData
                    width: parent.width / 3
                    AlbumWords { width: parent.width; voice: "small"; text: parent.modelData.label }
                    AlbumWords { text: parent.modelData.value; font.features: ({ "tnum": 1 }) }
                }
            }
        }
    }
}

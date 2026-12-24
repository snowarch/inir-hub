pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.album.kit
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// A section's cover, as a record's: one field of colour turned from the picture's own hues and one mark on it, cut by the
// sleeve. Every section turns the same two hues its own way, so the shelf reads as one collection and each cover is known
// from across the room. Three have a picture of their own: Appearance the wallpaper, the lock its greeting, media the
// song. Laid out from its own size, never scaled: the shelf, a page's head, the sidebar and the way between draw the same.
ClippingRectangle {
    id: root
    property string chapter: ""
    // Off while Settings is put away: the cover stays as it was and reads nothing.
    property bool reading: true
    // A cover the size of a mark: its glyph whole, in the middle.
    readonly property bool mini: root.height < PrismTheme.dp(64)
    readonly property real u: root.height / 100
    readonly property var order: ["look", "notifications", "compositor", "islandDock", "desk", "devices", "lockLogin", "tools", "media", "hub", "foot"]
    readonly property int place: Math.max(0, root.order.indexOf(root.chapter))

    readonly property string cover: root.chapter === "media" && IrisTone.singable ? IrisTone.cover : ""
    readonly property bool pictured: ["look", "lockLogin"].includes(root.chapter) || root.cover.length > 0

    // The picture's two hues, and a step of the wheel to either side of them: neighbours differ, none is foreign to it.
    readonly property real leadHue: IrisStyle.oklchHue(IrisTone.voice)
    readonly property real secondHue: IrisStyle.oklchHue(IrisTone.spark2)
    readonly property real voice: Math.min(1, PrismTheme.chromaOf(IrisTone.voice) / 0.09)
    readonly property real hue: (root.place % 3 === 2 ? root.secondHue : root.leadHue) + [0, 34, -26, 62, -48, 18, 0, 48, -34, 74, -12][root.place]
    // iris-literal: a sleeve's own light, deep enough at its foot for the white mark whatever the scheme
    readonly property color high: IrisStyle.oklch(0.7, 0.125 * root.voice, root.hue)
    readonly property color low: IrisStyle.oklch(0.47, 0.115 * root.voice, root.hue + 22)
    readonly property color gleam: IrisStyle.oklch(0.84, 0.095 * root.voice, root.hue - 26)

    radius: Math.round(root.height * (root.mini ? 0.24 : 0.12))
    color: root.low

    readonly property string glyph: {
        if (root.chapter === "notifications") return root.reading && Notifications.silent ? "notifications_off" : "notifications"
        if (root.chapter === "devices") return Battery.available ? "battery_charging_full" : "stadia_controller"
        return ({ look: "palette", compositor: "select_window", islandDock: "smart_button", desk: "widgets", lockLogin: "lock", tools: "search",
            media: "music_note", hub: "storefront", foot: "info" })[root.chapter] ?? PrismModel.chapterGlyph(root.chapter)
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.pictured
        gradient: Gradient {
            GradientStop { position: 0; color: root.high }
            GradientStop { position: 1; color: root.low }
        }
        AlbumGlow {
            anchors.fill: parent
            visible: !root.mini
            lead: root.gleam
            second: root.high
            strength: 0.75
            from: ["top", "right", "left"][root.place % 3]
        }
        // The mark as the sleeve's print: larger than it, run off its corner, and the same mark in full over it.
        PrismGlyph {
            visible: !root.mini
            x: Math.round(root.width - width * 0.72)
            y: Math.round(root.height - height * 0.74)
            text: root.glyph
            filled: true
            iconSize: Math.max(1, Math.round(root.u * 118))
            color: PrismTheme.paper
            opacity: 0.16 // iris-literal: a print in the sleeve's own stock
        }
        PrismGlyph {
            x: root.mini ? Math.round((root.width - width) / 2) : Math.round(root.u * 12)
            y: root.mini ? Math.round((root.height - height) / 2) : Math.round(root.u * 11)
            text: root.glyph
            filled: true
            iconSize: Math.max(1, Math.round(root.u * (root.mini ? 62 : 34)))
            color: PrismTheme.paper
        }
    }
    Loader {
        anchors.fill: parent
        active: root.pictured
        sourceComponent: root.cover.length > 0 ? songArt : root.chapter === "lockLogin" ? lockArt : wallpaperArt
    }

    component Wallpaper: Image {
        source: IrisTone.wallpaper
        // One decode for every size the cover takes on its way.
        sourceSize.width: root.mini ? PrismTheme.dp(120) : PrismTheme.dp(720)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
    }
    Component { id: wallpaperArt; Wallpaper {} }
    Component {
        id: songArt
        Image {
            source: root.cover
            sourceSize.width: root.mini ? PrismTheme.dp(96) : PrismTheme.dp(400)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            retainWhileLoading: true
        }
    }
    // The lock as it greets: the wallpaper and the hour.
    Component {
        id: lockArt
        Item {
            Wallpaper { anchors.fill: parent }
            Rectangle { anchors.fill: parent; color: PrismTheme.night; opacity: 0.3 }
            PrismText {
                visible: !root.mini
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(root.u * 14)
                text: DateTime.time
                figures: true
                color: PrismTheme.paper
                font.pixelSize: Math.max(1, Math.round(root.u * 25))
                font.weight: Font.DemiBold
            }
            PrismGlyph {
                anchors.centerIn: root.mini ? parent : null
                x: Math.round((parent.width - width) / 2)
                y: Math.round(root.u * 74)
                text: "lock"
                filled: true
                iconSize: Math.max(1, Math.round(root.u * (root.mini ? 56 : 14)))
                color: PrismTheme.paper
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

// A section's mark in the sidebar: its glyph on a small graphite tile, every section alike. The one on screen wears the
// page's own colour, so colour says where you are and nothing else.
Rectangle {
    id: root
    property string chapter: ""
    property bool current: false
    // Off while Settings is put away: the mark stays as it was and reads nothing.
    property bool reading: true

    readonly property string glyph: {
        if (root.chapter === "notifications") return root.reading && Notifications.silent ? "notifications_off" : "notifications"
        if (root.chapter === "devices") return Battery.available ? "battery_charging_full" : "stadia_controller"
        return ({ look: "palette", compositor: "select_window", islandDock: "smart_button", desk: "widgets", lockLogin: "lock", tools: "search",
            media: "music_note", hub: "storefront", foot: "info" })[root.chapter] ?? PrismModel.chapterGlyph(root.chapter)
    }
    radius: Math.round(root.height * 0.27)
    color: root.current ? IrisTone.voice : IrisTone.light ? IrisTone.key : IrisTone.hover
    Behavior on color { ColorAnimation { duration: PrismTheme.ms(180); easing.type: Easing.OutCubic } }
    PrismGlyph {
        anchors.centerIn: parent
        text: root.glyph
        filled: true
        iconSize: Math.max(1, Math.round(root.height * 0.64))
        color: root.current ? IrisTone.voiceInk : IrisTone.ink
    }
}

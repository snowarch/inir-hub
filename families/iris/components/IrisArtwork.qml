pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.modules.common.widgets
import qs.modules.common.glyph
import qs.modules.iris.style

Item {
    id: root
    property string source: ""
    // With no cover: the icon of the app an empty player offers to open, instead of a generic note.
    property string appIcon: ""
    property bool circular: false
    property bool paper: IrisStyle.light
    property real radius: circular ? width / 2 : Math.min(IrisStyle.tileRadius(width), IrisStyle.radiusTile)
    property real decodeSize: 0
    /// Comes apart into glyphs under the pointer; one the size of an icon never does.
    property bool breaks: Math.min(root.width, root.height) >= 44
    property Item tracker: root.parent
    /// The cover comes apart toward `way` (0 right, 90 down, 45 by both sides of that corner) instead of ending in an edge: for a cover
    /// that leads a card. What follows it starts where it is gone. 0 whole, 1 as far as it goes.
    property real melt: 0
    property real way: 0
    property real start: 0.56
    property real end: 1.02
    readonly property bool melting: root.melt > 0 && !root.circular && cover.painted
    implicitWidth: 64 * IrisStyle.density
    implicitHeight: implicitWidth
    IrisImage {
        id: cover
        anchors.fill: parent
        source: root.source
        decodeWidth: root.decodeSize > 0 ? root.decodeSize : root.width
        decodeHeight: root.decodeSize > 0 ? root.decodeSize : root.height
        visible: false
        // An effect samples this texture without mipmaps; a mipmapped one makes Qt rebuild its filtering.
        mipmap: false
    }
    Item {
        id: roundMask
        anchors.fill: parent
        visible: false
        // A widget may sample this whole artwork while its source is hidden. Its texture must remain complete.
        layer.enabled: cover.painted && !root.melting
        Rectangle {
            anchors.fill: parent
            radius: root.radius
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: cover
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: roundMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
        visible: cover.painted && !root.melting
    }
    Loader {
        id: leaving
        anchors.fill: parent
        active: root.melting
        sourceComponent: GlyphDissolve {
            surface: "artwork"
            source: cover
            radius: root.radius
            way: root.way
            corner: root.way === 45
            start: 1 + (root.start - 1) * root.melt
            end: 1.4 + (root.end - 1.4) * root.melt
            pitch: Math.max(3.5, Math.min(5, root.height / 26)) // iris-literal: points stay points on a small cover
            ragged: 0.2
        }
    }
    GlyphField {
        surface: "artwork"
        anchors.fill: parent
        source: root.melting ? leaving.item : cover
        radius: root.radius
        tracker: root.tracker
        active: root.breaks && cover.painted && IrisStyle.motionEnabled
        paper: root.paper
        tint: IrisStyle.accent
        warmth: IrisStyle.secondaryAccent
    }
    // No cover on screen shows the stand-in: a first cover loading (or never arriving) left an empty disc (11-02). A cover
    // being replaced keeps the old one until the new one is decoded.
    readonly property bool bare: !cover.painted
    // The decoded source can be sampled by a same-family material without opening a second decoder.
    readonly property alias texture: cover
    IconImage {
        anchors.centerIn: parent
        visible: root.bare && root.appIcon.length > 0
        implicitSize: Math.round(root.width * 0.62)
        source: root.appIcon.length > 0 ? Quickshell.iconPath(root.appIcon, "audio-x-generic") : ""
    }
    readonly property bool missing: root.bare && root.appIcon.length === 0
    readonly property bool fullMark: Math.min(width, height) >= 64 * IrisStyle.density
    Loader {
        anchors.fill: parent
        active: root.visible && root.missing && root.fullMark
        sourceComponent: IrisLight {
            surface: "artwork"
            glyph: "music_note"
            paper: root.paper
        }
    }
    MaterialSymbol {
        anchors.centerIn: parent
        visible: root.missing && !root.fullMark
        text: "music_note"
        iconSize: root.width * 0.55
        color: IrisStyle.subtext
    }
}

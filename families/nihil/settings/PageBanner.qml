pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.nihil.style

ClippingRectangle {
    id: root

    required property var host
    property string glyph: "tune"
    property string title: ""
    property string summary: ""
    property string pageId: ""
    property real reserve: 0
    property var facts: []
    property string version: ""
    readonly property bool widgets: root.pageId === "widgets"
    readonly property bool about: root.pageId === "about"
    readonly property bool showFacts: root.facts.length > 0 && root.width >= NihilStyle.s(640)
    readonly property bool appearance: root.pageId === "appearance"

    radius: NihilStyle.r(26)
    color: NihilStyle.inset

    Image {
        anchors.fill: parent
        source: Wallpapers.effectiveWallpaperUrl
        asynchronous: true
        retainWhileLoading: true
        sourceSize.width: Math.max(1, Math.ceil(root.width))
        fillMode: Image.PreserveAspectCrop
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(NihilStyle.pictureShade, 0.32) }
            GradientStop { position: 1; color: Qt.alpha(NihilStyle.pictureShade, 0.86) }
        }
    }
    Column {
        anchors.left: parent.left
        anchors.leftMargin: NihilStyle.s(24)
        anchors.right: parent.right
        anchors.rightMargin: root.showFacts ? Math.round(root.width * 0.34) : root.widgets ? editButton.width + NihilStyle.s(40) : NihilStyle.s(24)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: NihilStyle.s(20)
        spacing: NihilStyle.s(6)

        NIcon {
            visible: !root.about
            text: root.glyph
            size: NihilStyle.s(20)
            color: NihilStyle.pictureInk
        }
        NLogo { visible: root.about; size: NihilStyle.s(24) }
        NDisplay {
            width: parent.width
            text: root.about ? "NiHiL" : root.title
            size: NihilStyle.s(32)
            color: NihilStyle.pictureInk
            font.weight: Font.DemiBold
        }
        NText {
            width: parent.width
            text: root.about ? (root.version.length > 0 ? Translation.tr("Version %1").arg(root.version) + "  ·  " : "") + "GPL-3.0" : root.summary
            wrapMode: Text.Wrap
            maximumLineCount: 2
            font.pixelSize: NihilStyle.textSmall
            color: Qt.alpha(NihilStyle.pictureInk, 0.86)
        }
        Loader {
            active: root.appearance
            visible: active
            sourceComponent: Column {
                spacing: NihilStyle.s(8)
                NText {
                    topPadding: NihilStyle.s(6)
                    text: Translation.tr("Accent")
                    color: NihilStyle.pictureInk
                    font.weight: Font.Medium
                }
                AccentSwatches { host: root.host; availableWidth: parent.parent.width }
            }
        }
    }
    Column {
        anchors.right: parent.right
        anchors.rightMargin: NihilStyle.s(24)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: NihilStyle.s(20)
        width: Math.round(parent.width * 0.29)
        visible: root.showFacts
        spacing: NihilStyle.s(4)
        Repeater {
            model: root.showFacts ? root.facts.slice(0, 2) : []
            delegate: Row {
                id: fact
                required property var modelData
                width: parent.width
                spacing: NihilStyle.s(8)
                NText {
                    width: Math.floor(parent.width * 0.42)
                    text: fact.modelData.label
                    color: Qt.alpha(NihilStyle.pictureInk, 0.68)
                    font.pixelSize: NihilStyle.textCaption
                }
                NText {
                    width: Math.max(0, parent.width - parent.children[0].width - parent.spacing)
                    horizontalAlignment: Text.AlignRight
                    text: fact.modelData.value
                    font.pixelSize: NihilStyle.textSmall
                    font.weight: Font.DemiBold
                    color: NihilStyle.pictureInk
                }
            }
        }
    }
    NButton {
        id: editButton
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: NihilStyle.s(20)
        visible: root.widgets
        icon: "edit"
        label: Translation.tr("Edit desktop")
        highlighted: true
        onClicked: root.host.editWidgets()
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// A page of controls laid out as an album's: the picture from edge to edge at the top, melting into the page; under it,
// centred, the name, who it is by and a line of facts; a row of keys; then what it holds, as rows. It scrolls whole
// under two round keys that stay. The host draws the plate and gives the parts.
ClippingRectangle {
    id: root

    property Component hero: null
    property real heroHeight: Math.round(220 * root.d)
    property string title: ""
    property string subtitle: ""
    property string meta: ""
    property Component actions: null
    property Component body: null
    // The key opposite the way out: a glyph and its name, or nothing.
    property string toolGlyph: ""
    property string toolName: ""
    property bool toolDanger: false
    signal closed()
    signal tool()

    readonly property Item bodyItem: bodyLoader.item
    readonly property Item actionsItem: actionsLoader.item
    readonly property real d: IrisStyle.density
    readonly property real pad: Math.round(20 * root.d)
    implicitHeight: column.height
    color: "transparent"
    function rewind(): void { view.contentY = 0 }

    Flickable {
        id: view
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.height
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height + 1
        layer.enabled: edge.active
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: edge.mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Loader {
            id: art
            width: view.width
            height: root.heroHeight
            sourceComponent: root.hero
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: melt
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
        }
        Item {
            id: melt
            width: art.width
            height: art.height
            visible: false
            layer.enabled: true
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.5; color: "#ffffff" } // iris-literal: an opacity mask, only its alpha counts
                    GradientStop { position: 0.72; color: "#99ffffff" } // iris-literal: an opacity mask, only its alpha counts
                    GradientStop { position: 0.88; color: "#2affffff" } // iris-literal: an opacity mask, only its alpha counts
                    GradientStop { position: 1; color: "#00ffffff" } // iris-literal: an opacity mask, only its alpha counts
                }
            }
        }

        Column {
            id: column
            width: view.width
            topPadding: root.heroHeight - Math.round(8 * root.d)
            bottomPadding: root.pad

            IrisText {
                x: root.pad
                width: parent.width - 2 * root.pad
                horizontalAlignment: Text.AlignHCenter
                text: root.title
                elide: Text.ElideRight
                font.family: IrisStyle.fontTitle
                font.pixelSize: IrisStyle.typeTitle + 2
                font.weight: IrisStyle.weight(Font.Bold)
            }
            IrisText {
                x: root.pad
                width: parent.width - 2 * root.pad
                visible: text.length > 0
                horizontalAlignment: Text.AlignHCenter
                text: root.subtitle
                elide: Text.ElideRight
                font.pixelSize: IrisStyle.typeHeadline
            }
            IrisText {
                x: root.pad
                width: parent.width - 2 * root.pad
                topPadding: Math.round(4 * root.d)
                visible: text.length > 0
                horizontalAlignment: Text.AlignHCenter
                text: root.meta
                elide: Text.ElideRight
                color: IrisStyle.textSecondary
                font.pixelSize: IrisStyle.typeFootnote
                font.weight: IrisStyle.weight(Font.Medium)
            }
            Item { width: 1; height: Math.round(14 * root.d) }
            Loader {
                id: actionsLoader
                x: root.pad
                width: parent.width - 2 * root.pad
                sourceComponent: root.actions
            }
            Item { width: 1; height: Math.round(18 * root.d) }
            Loader {
                id: bodyLoader
                x: root.pad
                width: parent.width - 2 * root.pad
                sourceComponent: root.body
            }
        }
    }
    IrisScrollEdge {
        id: edge
        anchors.fill: view
        flick: view
        blurs: false
        reach: Math.round(56 * root.d)
    }

    component Corner: PrismRound {
        y: Math.round(14 * root.d)
        implicitWidth: Math.round(36 * root.d)
        glyphSize: Math.round(19 * root.d)
        // Smoke over the picture; once the page has moved under it, a key of the page.
        overArt: view.contentY < root.heroHeight * 0.55
        smoked: true
    }
    Corner {
        x: Math.round(14 * root.d)
        glyph: "close"
        Accessible.name: Translation.tr("Close")
        onClicked: root.closed()
    }
    Corner {
        x: root.width - width - Math.round(14 * root.d)
        visible: root.toolGlyph.length > 0
        glyph: root.toolGlyph
        Accessible.name: root.toolName
        onClicked: root.tool()
        HoverHandler { id: toolHover }
        StyledToolTip { text: root.toolName; extraVisibleCondition: toolHover.hovered }
    }
}

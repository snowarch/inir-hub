pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.iris.style
import qs.modules.iris.components

// A page of controls at the side of the desktop: one line that stays (the way out, the name with its facts, one more
// key), what the page is worked with under it (a search, a widget's pages), and then what it holds, scrolling under
// both. No picture: the thing it changes is on screen beside it.
Item {
    id: root

    property string title: ""
    property string meta: ""
    property Component actions: null
    property Component body: null
    // The way out: off the page, or back to the page this one was opened from.
    property bool nested: false
    property string backName: ""
    // The key opposite the way out: a glyph and its name, or nothing.
    property string toolGlyph: ""
    property string toolName: ""
    signal closed()
    signal tool()

    readonly property Item bodyItem: bodyLoader.item
    readonly property Item actionsItem: actionsLoader.item
    readonly property real d: IrisStyle.density
    readonly property real pad: Math.round(16 * root.d)
    clip: true
    function rewind(): void { view.contentY = 0 }

    Item {
        id: head
        x: root.pad
        y: Math.round(10 * root.d)
        width: root.width - 2 * root.pad
        height: Math.round(36 * root.d)

        component Corner: AlbumKey {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: Math.round(30 * root.d)
            glyphSize: Math.round(18 * root.d)
            tipPosition: "bottom"
        }
        Corner {
            id: out
            glyph: root.nested ? "arrow_back" : "close"
            Accessible.name: root.nested ? root.backName : Translation.tr("Close")
            onClicked: root.closed()
        }
        Column {
            anchors.left: out.right
            anchors.right: more.left
            anchors.margins: Math.round(10 * root.d)
            anchors.verticalCenter: parent.verticalCenter
            IrisText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                color: IrisTone.ink
                text: root.title
                font.family: IrisStyle.fontTitle
                font.pixelSize: IrisStyle.typeHeadline
                font.weight: IrisStyle.weight(Font.Bold)
            }
            IrisText {
                visible: text.length > 0
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                color: IrisTone.ink2
                text: root.meta
                font.pixelSize: IrisStyle.typeFootnote
            }
        }
        Corner {
            id: more
            anchors.right: parent.right
            visible: root.toolGlyph.length > 0
            glyph: root.toolGlyph
            Accessible.name: root.toolName
            onClicked: root.tool()
        }
    }
    Loader {
        id: actionsLoader
        x: root.pad
        y: head.y + head.height + Math.round(12 * root.d)
        width: root.width - 2 * root.pad
        sourceComponent: root.actions
    }
    Item {
        id: sheet
        width: root.width
        y: actionsLoader.y + actionsLoader.height + Math.round(8 * root.d)
        height: root.height - y
        clip: true
        Flickable {
            id: view
            anchors.fill: parent
            contentWidth: width
            contentHeight: bodyLoader.y + bodyLoader.height + root.pad
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height + 1
            Loader {
                id: bodyLoader
                x: root.pad
                y: Math.round(4 * root.d)
                width: view.width - 2 * root.pad
                sourceComponent: root.body
            }
        }
        // The page closes over what goes on past either end.
        AlbumShore { flick: view; horizontal: false; tone: IrisTone.pane; reach: Math.round(40 * root.d); headReach: Math.round(20 * root.d) }
    }
}

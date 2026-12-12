pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.prism.core
import qs.modules.iris.prism.fx
import qs.modules.iris.prism.controls

// A page's head: the page's own mark as a body of light over the page itself, no sheet round it. It stands at the
// right, runs past the head's foot and dies there, and its far side comes apart in points (Home is the iris itself). On the calm left the page's name, large, and what the page is for; at the right the machine's own fact when
// the page has one, and what acts on the whole page. A long name in a long language shrinks to the width; it is never
// cut. A search has no art: its words alone.
Item {
    id: root
    property string title: ""
    property string line: ""
    // Where the page lives: its caption in the sidebar.
    property string eyebrow: ""
    property string glyph: ""
    // The room behind the page the light is drawn in, wider than the column: it runs on under the window's keys and the
    // side column instead of ending at an edge. `stageX`, `stageY`: where this head stands in it.
    property Item stage: root
    property real stageX: 0
    property real stageY: 0
    property int turn: 0
    // The machine's own fact: { say, label }, or null.
    property var fact: null
    // Home: the person stands before their name.
    property bool person: false
    // A search: words alone, no art.
    property bool plain: false
    // The page opens on a picture of its own thing: the name stands close over it and no light is drawn behind.
    property bool pictured: false
    // The page's own switches stand right under the head: the light ends at its foot instead of running on behind them.
    property bool footed: false
    readonly property bool lit: !root.plain && !root.pictured
    // [{ id, glyph, text }]: the page's own keys, white.
    property var actions: []
    property bool restorable: false
    // Over the light the way back stands on smoke, so it reads whatever the drawing does behind it.
    readonly property string wayBack: PrismTheme.light || root.pictured ? "accent" : "dark"
    signal action(string id)
    signal restore()
    signal pictureAsked()

    // Tall enough for the light to be read, no taller: the page's first setting stays in the first half.
    readonly property real artHeight: root.plain ? 0
        : root.pictured ? words.implicitHeight + PrismTheme.dp(36) : Math.max(PrismTheme.dp(184), words.implicitHeight + PrismTheme.dp(64))
    readonly property bool told: root.fact !== null && String(root.fact?.say ?? "").length > 0
    // The page's keys stand under what the page is for, on the calm left: at the right they sat on the light's body
    // (Restore defaults over the art of every page), and the light moves out to the right when nothing stands there.
    readonly property bool keysUnder: keysProbe.implicitWidth > 0
    implicitHeight: root.plain ? plainWords.implicitHeight : root.artHeight

    Item {
        id: art
        parent: root.stage
        visible: root.lit && root.visible
        opacity: root.opacity
        // The column's centre where the drawing stands, as a share of the stage.
        readonly property real at: (root.stageX + root.width * (root.person ? 0.66 : name.implicitWidth < root.width * 0.46 ? 0.64 : 0.78)) / Math.max(1, art.width)
        width: root.stage?.width ?? 0
        height: root.stageY + root.artHeight + (root.footed ? PrismTheme.dp(6) : PrismTheme.dp(110))
        Loader {
            anchors.fill: parent
            active: root.lit
            sourceComponent: lightArt
        }
    }
    HoverHandler { id: over; enabled: root.lit }
    Component {
        id: lightArt
        PrismLight {
            // Home is the iris itself: a whole ring, larger than the head, rising behind what the person has.
            tracker: root
            glyph: root.person || root.glyph.length === 0 ? "circle" : root.glyph
            bare: true
            seed: 0.13 + (root.turn * 0.618034) % 1
            reach: root.person ? 1.5 : 0.96
            centre: Qt.point(art.at, root.person ? 0.8 : 0.46)
            turn: root.person ? 2.2 : [-0.12, 0.08, -0.05, 0.13][root.turn % 4]
            way: root.person ? -42 : [-28, -12, -36, 8][root.turn % 4]
            calmLeft: 0.34
            calmFoot: 0.5
            awake: over.hovered
        }
    }
    PrismText {
        visible: !root.plain && root.eyebrow.length > 0
        width: root.width * 0.5
        anchors.bottom: words.top
        anchors.bottomMargin: PrismTheme.dp(6)
        text: root.eyebrow
        elide: Text.ElideRight
        color: PrismTheme.accentInk
        font.pixelSize: PrismTheme.body
        font.weight: Font.DemiBold
    }
    // On the art's calm floor: the name, large, and what the page is for under it.
    Column {
        id: words
        visible: !root.plain
        anchors.bottom: root.bottom
        anchors.bottomMargin: PrismTheme.dp(8)
        width: root.width - (side.width > 0 ? side.width + PrismTheme.dp(24) : 0)
        spacing: PrismTheme.dp(4)
        Row {
            width: parent.width
            spacing: PrismTheme.dp(14)
            PrismAvatar {
                id: avatar
                visible: root.person
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: PrismTheme.dp(56)
                // Pointed, the picture offers a new one.
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: PrismTheme.spotScrim
                    opacity: avatarArea.containsMouse ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
                    PrismGlyph {
                        anchors.centerIn: parent
                        text: "photo_camera"
                        iconSize: PrismTheme.dp(20)
                        color: PrismTheme.paper
                    }
                }
                MouseArea {
                    id: avatarArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button
                    Accessible.name: Translation.tr("Profile picture")
                    onClicked: root.pictureAsked()
                }
            }
            PrismText {
                id: name
                width: parent.width - (avatar.visible ? avatar.width + parent.spacing : 0)
                height: Math.round(PrismTheme.poster * 1.16)
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                font.pixelSize: PrismTheme.poster
                font.weight: Font.Bold
                font.letterSpacing: -PrismTheme.poster * 0.028
                // A long word in a long language takes a smaller size, never an ellipsis.
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: Math.round(PrismTheme.poster * 0.5)
                elide: Text.ElideNone
            }
        }
        PrismText {
            visible: root.line.length > 0
            width: parent.width
            text: root.line
            prose: true
        }
        Item { visible: root.keysUnder; width: 1; height: PrismTheme.dp(8) }
        Loader {
            active: root.keysUnder
            visible: active
            sourceComponent: keysRow
        }
    }
    // At the right of the floor: the machine's own fact, then what acts on the whole page.
    Column {
        id: side
        visible: !root.plain && (root.told || !root.keysUnder && keysProbe.implicitWidth > 0)
        anchors.right: root.right
        anchors.bottom: root.bottom
        anchors.bottomMargin: PrismTheme.dp(8)
        // The fact's words measured apart from the lines that show them: those take this column's width, so their own
        // implicit width looped back into it.
        width: visible ? Math.min(root.width * 0.4, Math.max(root.keysUnder ? 0 : keysProbe.implicitWidth,
            root.told ? Math.ceil(Math.max(factSayMetrics.advanceWidth, factLabelMetrics.advanceWidth)) + 1 : 0)) : 0
        TextMetrics { id: factLabelMetrics; font: factLabel.font; text: factLabel.text }
        TextMetrics { id: factSayMetrics; font: factSay.font; text: factSay.text }
        spacing: PrismTheme.dp(12)
        Column {
            visible: root.told
            width: parent.width
            spacing: PrismTheme.dp(2)
            PrismText {
                id: factLabel
                width: parent.width
                horizontalAlignment: Text.AlignRight
                text: String(root.fact?.label ?? "")
                color: PrismTheme.ink2
                font.pixelSize: PrismTheme.small
            }
            PrismText {
                id: factSay
                width: parent.width
                horizontalAlignment: Text.AlignRight
                text: String(root.fact?.say ?? "")
                figures: true
                font.pixelSize: PrismTheme.dp(26)
                font.weight: Font.Bold
            }
        }
        Loader {
            id: sideKeys
            active: !root.keysUnder
            anchors.right: parent.right
            sourceComponent: keysRow
        }
    }
    // The keys, measured off screen so where they stand never loops on their own width. Unseen by opacity, not by
    // `visible`: a hidden Row is never laid out again, so a page that came to have a way back kept a width of nothing.
    Row {
        id: keysProbe
        opacity: 0
        enabled: false
        Accessible.ignored: true
        spacing: PrismTheme.dp(8)
        PrismPill { visible: root.restorable; tone: root.wayBack; glyph: "restart_alt"; text: Translation.tr("Restore defaults") }
        Repeater {
            model: root.actions
            delegate: PrismPill { required property var modelData; tone: "art"; glyph: String(modelData.glyph ?? ""); text: Translation.tr(String(modelData.text ?? "")) }
        }
    }
    Component {
        id: keysRow
        Row {
            spacing: PrismTheme.dp(8)
            PrismPill {
                visible: root.restorable
                tone: root.wayBack
                glyph: "restart_alt"
                text: Translation.tr("Restore defaults")
                onClicked: root.restore()
            }
            Repeater {
                model: root.actions
                delegate: PrismPill {
                    required property var modelData
                    tone: "art"
                    glyph: String(modelData.glyph ?? "")
                    text: Translation.tr(String(modelData.text ?? ""))
                    onClicked: root.action(String(modelData.id))
                }
            }
        }
    }

    // A search: what was asked, and what answers it.
    Column {
        id: plainWords
        visible: root.plain
        width: root.width
        spacing: PrismTheme.dp(4)
        PrismText {
            width: parent.width
            text: root.title
            font.pixelSize: PrismTheme.title
            font.weight: Font.Bold
            font.letterSpacing: -PrismTheme.title * 0.025
            wrapMode: Text.WordWrap
            maximumLineCount: 2
        }
        PrismText {
            width: parent.width
            visible: root.line.length > 0
            text: root.line
            prose: true
        }
    }
}

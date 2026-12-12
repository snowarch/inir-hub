pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.prism.core
import qs.modules.iris.prism.fx
import qs.modules.iris.prism.controls

// A page's head (B · Carpeta's page card): the page's own mark drawn large in light at the right, off the sheet's edge,
// so each page opens on its own picture (Home keeps the painted flow); on its calm floor the page's name, large, and at the right the machine's own
// fact when the page has one (the charge, what the screen can). Under the art what the page is for, and only what acts
// on the whole page (Restore defaults while something differs from iNiR's, the page's own key). A long name in a long
// language shrinks to the art's width; it is never cut. A search has no art: its words alone.
Item {
    id: root
    property string title: ""
    property string line: ""
    // Where the page lives: its caption in the sidebar.
    property string eyebrow: ""
    property string tint: "grey"
    property string glyph: ""
    // The window's own keys stand over the right end: the drawing keeps clear of them.
    property bool keysOver: false
    property int turn: 0
    // The machine's own fact: { say, label }, or null.
    property var fact: null
    // Home: the person stands before their name.
    property bool person: false
    // A search: words alone, no art.
    property bool plain: false
    // [{ id, glyph, text }]: the page's own keys, white.
    property var actions: []
    property bool restorable: false
    // Over the light the way back stands on smoke, so it reads whatever the drawing does behind it.
    readonly property string wayBack: PrismTheme.light ? "accent" : "dark"
    signal action(string id)
    signal restore()
    signal pictureAsked()

    readonly property real pad: PrismTheme.dp(24)
    // Tall enough for the name to stand on the art's floor, no taller: the page's first setting stays in the first half.
    readonly property real artHeight: root.plain ? 0 : Math.max(PrismTheme.dp(168), words.implicitHeight + PrismTheme.dp(72))
    readonly property bool told: root.fact !== null && String(root.fact?.say ?? "").length > 0
    // The page's keys stand at the right while they leave the name room; more of them go under what the page is for.
    readonly property bool keysUnder: keysProbe.implicitWidth > root.width * 0.4
    implicitHeight: root.plain ? plainWords.implicitHeight : root.artHeight

    Item {
        id: art
        visible: !root.plain
        width: root.width
        height: root.artHeight
    }
    Loader {
        anchors.fill: art
        active: !root.plain
        sourceComponent: root.person || root.glyph.length === 0 ? flowArt : lightArt
    }
    HoverHandler { id: over; enabled: !root.plain && !root.person }
    Component {
        id: lightArt
        PrismLight {
            glyph: root.glyph
            radius: PrismTheme.cardRadius
            seed: 0.13 + (root.turn * 0.618034) % 1
            // Large enough to run off the sheet's top and foot; a machine's fact at the right takes the light inward.
            reach: 1.46
            centre: Qt.point(root.told ? 0.6 : root.keysOver ? 0.7 : 0.8, 0.58)
            turn: [-0.12, 0.08, -0.05, 0.13][root.turn % 4]
            calmLeft: 0.5
            awake: over.hovered
            touched: over.hovered
            pointer: Qt.point(over.point.position.x / Math.max(1, width), over.point.position.y / Math.max(1, height))
        }
    }
    Component { id: flowArt; PrismFlow {
        radius: PrismTheme.cardRadius
        tint: root.tint
        turn: root.turn
        seed: 0.11 + root.turn * 0.37
        // The light gathers high at the right and dies before the words at the foot; where it gathers and how wide it
        // runs walk a little from page to page (golden steps), so each page opens on its own composition.
        readonly property real walk: (root.turn * 0.618034) % 1
        centre: Qt.point(0.64 + 0.24 * walk, 0.08 + 0.3 * ((root.turn * 0.381966 + 0.4) % 1))
        thickness: 0.4 + 0.2 * ((root.turn * 0.7548) % 1)
        fade: 0.5
        // The left third stays calm: where the page lives and its name read on the plain ground.
        side: 0.38
        strength: PrismTheme.light ? 0.8 : 1
    } }
    PrismText {
        visible: !root.plain && root.eyebrow.length > 0
        x: root.pad
        y: PrismTheme.dp(20)
        width: root.width * 0.38 - root.pad
        text: root.eyebrow
        elide: Text.ElideRight
        color: PrismTheme.ink
        font.pixelSize: PrismTheme.small
        font.weight: Font.DemiBold
        font.letterSpacing: PrismTheme.small * 0.04
    }
    // On the art's calm floor: the name, large, and what the page is for under it.
    Column {
        id: words
        visible: !root.plain
        x: root.pad
        anchors.bottom: art.bottom
        anchors.bottomMargin: PrismTheme.dp(20)
        width: root.width - 2 * root.pad - (side.width > 0 ? side.width + PrismTheme.dp(24) : 0)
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
                width: parent.width - (avatar.visible ? avatar.width + parent.spacing : 0)
                height: Math.round(PrismTheme.display * 1.2)
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                font.pixelSize: PrismTheme.display
                font.weight: Font.Bold
                font.letterSpacing: -PrismTheme.display * 0.02
                // A long word in a long language takes a smaller size, never an ellipsis.
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: Math.round(PrismTheme.display * 0.55)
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
        anchors.right: art.right
        anchors.rightMargin: root.pad
        anchors.bottom: art.bottom
        anchors.bottomMargin: PrismTheme.dp(20)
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

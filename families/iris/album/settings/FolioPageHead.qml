pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// A page opens as a record does: its cover, its name large in the middle, where it lives in the accent under it, what it
// is for, and what it does as wide cards.
Item {
    id: root
    property string title: ""
    property string line: ""
    // Where the page lives: its caption in the sidebar. On Home, the machine.
    property string eyebrow: ""
    // The machine's own fact: { say, label }, or null.
    property var fact: null
    // Home: the person stands over their name.
    property bool person: false
    // A search: words alone.
    property bool plain: false
    // The page opens on a picture of its own thing: the name stands close over it, with no cover.
    property bool pictured: false
    // The section this page opens: its card's cover stands here, the same drawing.
    property string cover: ""
    property bool reading: true
    readonly property bool covered: !root.plain && !root.pictured && root.cover.length > 0
    readonly property Item coverItem: root.covered ? art.item : null
    // The cover is still on its way here from Home.
    property bool coverAway: false
    // [{ id, glyph, text }]: what the page does.
    property var actions: []
    signal action(string id)
    signal pictureAsked()

    readonly property bool told: root.fact !== null && String(root.fact?.say ?? "").length > 0
    readonly property string where: root.eyebrow === root.title ? "" : root.eyebrow
    implicitHeight: root.plain ? plainWords.implicitHeight : words.y + words.implicitHeight + PrismTheme.dp(6)

    Column {
        id: words
        visible: !root.plain
        // Under the window's keys, so a long name never runs into them.
        y: PrismTheme.dp(root.covered || root.person ? 10 : 30)
        width: root.width
        spacing: PrismTheme.dp(3)
        Loader {
            id: art
            active: root.covered
            visible: active
            anchors.horizontalCenter: parent.horizontalCenter
            opacity: root.coverAway ? 0 : 1
            width: Math.round(Math.min(PrismTheme.dp(236), root.width * 0.7))
            height: Math.round(art.width * 0.48)
            sourceComponent: FolioSectionArt {
                chapter: root.cover
                reading: root.reading
                radius: PrismTheme.rowRadius
            }
        }
        PrismAvatar {
            id: avatar
            visible: root.person
            anchors.horizontalCenter: parent.horizontalCenter
            implicitWidth: PrismTheme.dp(84)
            // Pointed, the picture offers a new one.
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: PrismTheme.spotScrim
                opacity: avatarArea.containsMouse || avatarArea.activeFocus ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
                PrismGlyph {
                    anchors.centerIn: parent
                    text: "photo_camera"
                    iconSize: PrismTheme.dp(24)
                    color: PrismTheme.paper
                }
            }
            MouseArea {
                id: avatarArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                activeFocusOnTab: activeFocus || root.person
                Accessible.role: Accessible.Button
                Accessible.name: Translation.tr("Profile picture")
                Accessible.onPressAction: root.pictureAsked()
                Keys.onReturnPressed: root.pictureAsked()
                Keys.onSpacePressed: root.pictureAsked()
                onClicked: root.pictureAsked()
            }
        }
        Item { visible: art.visible || avatar.visible; width: 1; height: PrismTheme.dp(12) }
        PrismText {
            id: name
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.title
            font.pixelSize: PrismTheme.poster
            font.weight: Font.Bold
            font.letterSpacing: -PrismTheme.poster * 0.026
            // A narrow window or a long translation gets another line, preserving the page's type hierarchy.
            wrapMode: Text.Wrap
            maximumLineCount: undefined
            elide: Text.ElideNone
        }
        PrismText {
            visible: text.length > 0
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: [root.where, root.told ? [root.fact.label, root.fact.say].filter(part => String(part ?? "").length > 0).join(" ") : ""].filter(part => part.length > 0).join("  ·  ")
            color: IrisTone.spark
            font.pixelSize: PrismTheme.row
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        PrismText {
            visible: root.line.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, PrismTheme.dp(560))
            topPadding: PrismTheme.dp(3)
            horizontalAlignment: Text.AlignHCenter
            text: root.line
            prose: true
        }
        Item { visible: keys.visible; width: 1; height: PrismTheme.dp(18) }
        Row {
            id: keys
            visible: root.actions.length > 0
            width: parent.width
            spacing: PrismTheme.dp(12)
            Repeater {
                model: root.actions
                delegate: FolioAct {
                    required property var modelData
                    width: Math.floor((keys.width - (root.actions.length - 1) * keys.spacing) / root.actions.length)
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
        topPadding: PrismTheme.dp(30)
        spacing: PrismTheme.dp(4)
        PrismText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.title
            font.pixelSize: PrismTheme.title
            font.weight: Font.Bold
            font.letterSpacing: -PrismTheme.title * 0.025
            wrapMode: Text.WordWrap
            maximumLineCount: 2
        }
        PrismText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: root.line.length > 0
            text: root.line
            prose: true
        }
    }
}

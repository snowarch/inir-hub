pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// A section opens as a record does: its cover, its name beside it, how it is set, what it is for and what it does, then
// its pages on one line. The cover and the name stay where they are from page to page; only what follows changes.
Item {
    id: root
    property string title: ""
    property string line: ""
    // Where the page lives, when its name does not say it. On Home, the machine.
    property string eyebrow: ""
    // The machine's own fact: { say, label }, or null.
    property var fact: null
    // Home: the person stands beside their name.
    property bool person: false
    // A search: words alone.
    property bool plain: false
    // The section this page belongs to: its cover from Home's shelf.
    property string cover: ""
    property bool reading: true
    readonly property bool covered: !root.plain && !root.person && root.cover.length > 0
    readonly property Item coverItem: root.covered ? art.item : null
    // The cover is still on its way here from Home.
    property bool coverAway: false
    // [{ id, glyph, text }]: what the page does.
    property var actions: []
    // The section's pages, and the open one.
    property var pages: []
    property string page: ""
    signal action(string id)
    signal pictureAsked()
    signal pageAsked(string page)

    readonly property bool told: root.fact !== null && String(root.fact?.say ?? "").length > 0
    readonly property string where: root.eyebrow === root.title ? "" : root.eyebrow
    readonly property real side: root.covered ? PrismTheme.dp(128) : root.person ? PrismTheme.dp(56) : 0
    // Under the window's keys, so a long name never runs into them; Home and a search stand level with them.
    readonly property real lead: root.person || root.plain ? PrismTheme.dp(4) : PrismTheme.dp(34)
    readonly property real nameSize: root.person || root.plain ? PrismTheme.title : PrismTheme.poster
    readonly property real headHeight: Math.max(root.side, words.implicitHeight)
    implicitHeight: root.lead + root.headHeight + (tabs.visible ? PrismTheme.dp(20) + tabs.implicitHeight : 0)

    Loader {
        id: art
        active: root.covered
        visible: active
        y: root.lead + Math.round((root.headHeight - height) / 2)
        opacity: root.coverAway ? 0 : 1
        width: root.side
        height: root.side
        sourceComponent: FolioSectionArt {
            chapter: root.cover
            reading: root.reading
        }
    }
    PrismAvatar {
        id: avatar
        visible: root.person
        y: root.lead + Math.round((root.headHeight - height) / 2)
        implicitWidth: PrismTheme.dp(56)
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
                iconSize: PrismTheme.dp(20)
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
    Column {
        id: words
        x: root.side > 0 ? root.side + PrismTheme.dp(root.covered ? 24 : 16) : 0
        y: root.lead + Math.round((root.headHeight - height) / 2)
        // Home's name shares its line with the window's keys.
        width: root.width - x - (root.person || root.plain ? PrismTheme.dp(150) : 0)
        spacing: PrismTheme.dp(3)
        PrismText {
            width: parent.width
            text: root.title
            font.pixelSize: root.nameSize
            font.weight: Font.Bold
            font.letterSpacing: -root.nameSize * 0.022
            // A narrow window or a long translation gets another line, preserving the page's type hierarchy.
            wrapMode: Text.Wrap
            maximumLineCount: undefined
            elide: Text.ElideNone
        }
        PrismText {
            visible: text.length > 0
            width: parent.width
            text: [root.where, root.told ? [root.fact.label, root.fact.say].filter(part => String(part ?? "").length > 0).join(" ") : ""].filter(part => part.length > 0).join("  ·  ")
            color: root.person ? PrismTheme.ink2 : IrisTone.spark
            font.pixelSize: root.person ? PrismTheme.small : PrismTheme.row
            font.weight: root.person ? Font.Medium : Font.DemiBold
            elide: Text.ElideRight
        }
        PrismText {
            visible: root.line.length > 0 && !root.person
            width: Math.min(parent.width, PrismTheme.dp(620))
            text: root.line
            prose: true
        }
        Item { visible: keys.visible; width: 1; height: PrismTheme.dp(6) }
        Flow {
            id: keys
            visible: root.actions.length > 0
            width: parent.width
            spacing: PrismTheme.dp(6)
            Repeater {
                model: root.actions
                delegate: PrismPill {
                    required property var modelData
                    required property int index
                    tone: index === 0 ? "solid" : "quiet"
                    glyph: String(modelData.glyph ?? "")
                    text: Translation.tr(String(modelData.text ?? ""))
                    onClicked: root.action(String(modelData.id))
                }
            }
        }
    }
    FolioTabs {
        id: tabs
        visible: root.pages.length > 1 && !root.plain && !root.person
        y: root.lead + root.headHeight + PrismTheme.dp(20)
        width: root.width
        pages: visible ? root.pages : []
        current: root.page
        onPicked: page => root.pageAsked(page)
    }
}

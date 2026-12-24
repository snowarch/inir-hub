pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// A page's head: its name, large, and one line of fact where the machine has one to give. Where the sidebar is only marks
// the section's pages stand under the name; beside the whole map they are already in it.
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
    readonly property real side: root.person ? PrismTheme.dp(56) : 0
    // Level with the window's keys; where the page has no margin for the way back, under it.
    property bool tight: false
    readonly property real lead: root.tight && !root.person && !root.plain ? PrismTheme.dp(32) : PrismTheme.dp(4)
    readonly property real nameSize: root.person || root.plain ? PrismTheme.title : PrismTheme.poster
    readonly property real headHeight: Math.max(root.side, words.implicitHeight)
    implicitHeight: root.lead + root.headHeight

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
        x: root.side > 0 ? root.side + PrismTheme.dp(16) : 0
        y: root.lead + Math.round((root.headHeight - height) / 2)
        width: root.width - x
        spacing: PrismTheme.dp(tabs.visible ? 8 : 3)
        PrismText {
            id: name
            // The name shares its line with the window's keys.
            width: parent.width - PrismTheme.dp(150)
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
            color: PrismTheme.ink2
            font.pixelSize: PrismTheme.small
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
        PrismText {
            visible: root.line.length > 0 && root.plain
            width: Math.min(parent.width, PrismTheme.dp(620))
            text: root.line
            prose: true
        }
        FolioTabs {
            id: tabs
            visible: root.pages.length > 1 && !root.plain && !root.person
            width: parent.width - (keys.visible ? keys.width + PrismTheme.dp(16) : 0)
            pages: visible ? root.pages : []
            current: root.page
            onPicked: page => root.pageAsked(page)
        }
    }
    // What the page does: after its name, or at the far end of the line its pages stand on.
    Row {
        id: keys
        visible: root.actions.length > 0
        x: tabs.visible ? parent.width - width : words.x + Math.min(name.implicitWidth, name.width) + PrismTheme.dp(18)
        y: words.y + (tabs.visible ? tabs.y - Math.round((height - PrismTheme.dp(30)) / 2) : Math.round((name.height - height) / 2))
        spacing: PrismTheme.dp(6)
        Repeater {
            model: root.actions
            delegate: PrismPill {
                required property var modelData
                tone: "quiet"
                glyph: String(modelData.glyph ?? "")
                text: Translation.tr(String(modelData.text ?? ""))
                onClicked: root.action(String(modelData.id))
            }
        }
    }
}

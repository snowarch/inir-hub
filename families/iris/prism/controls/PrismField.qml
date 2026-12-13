import QtQuick
import qs.services
import qs.modules.iris.prism.core

// Words typed into a well; Enter or leaving it writes them.
Item {
    id: root
    property string text: ""
    property string placeholder: ""
    property string glyph: ""
    property int textSize: PrismTheme.small
    property bool outlined: false
    property bool searchMode: false
    property bool secret: false
    property alias input: input
    signal committed(string text)
    signal edited(string text)
    // Enter, before the field lets go of focus: a search takes its first hit.
    signal entered(string text)

    implicitWidth: PrismTheme.dp(200)
    implicitHeight: PrismTheme.dp(32)
    onTextChanged: if (!input.activeFocus) { input.text = root.text; input.cursorPosition = 0 }
    Accessible.name: root.placeholder
    // A long value reads from its beginning at rest. Editing keeps Qt's cursor scrolling; passwords never enter a label.
    readonly property bool elided: !input.activeFocus && !root.secret && input.text.length > 0 && input.contentWidth > input.width

    function clearSearch(): void {
        input.text = ""
        root.edited("")
        input.forceActiveFocus(Qt.ShortcutFocusReason)
    }

    // One focus treatment in the active palette. The well keeps its geometry and its words stay native-rendered.
    PrismWell {
        id: pill
        anchors.fill: parent
        hovered: area.containsMouse || input.activeFocus
        border.width: input.activeFocus || root.outlined ? 1 : 0
        border.color: input.activeFocus ? PrismTheme.navVoice : PrismTheme.fillHover
    }
    PrismGlyph {
        id: icon
        visible: root.glyph.length > 0
        x: PrismTheme.dp(10)
        anchors.verticalCenter: parent.verticalCenter
        text: root.glyph
        iconSize: PrismTheme.dp(16)
        color: input.activeFocus ? PrismTheme.ink : PrismTheme.ink2
    }
    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: root.glyph.length > 0 ? PrismTheme.dp(32) : PrismTheme.dp(14)
        anchors.rightMargin: root.searchMode ? root.height : PrismTheme.dp(14)
        verticalAlignment: TextInput.AlignVCenter
        renderType: TextInput.NativeRendering
        color: root.elided ? "transparent" : PrismTheme.ink
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        passwordMaskDelay: 0
        selectByMouse: true
        Accessible.name: root.Accessible.name
        Accessible.searchEdit: root.searchMode
        selectionColor: PrismTheme.accent
        selectedTextColor: PrismTheme.inkAccent
        font.family: PrismTheme.fontMain
        font.pixelSize: root.textSize
        clip: true
        activeFocusOnTab: root.enabled && root.visible
        text: root.text
        onAccepted: {
            const value = text
            // Commit through focus loss once, before a search result can unload this field.
            focus = false
            root.entered(value)
        }
        onActiveFocusChanged: if (!activeFocus) {
            if (!root.searchMode && text !== root.text) root.committed(text)
            cursorPosition = 0
        }
        onTextEdited: root.edited(text)
        Keys.onEscapePressed: event => {
            if (root.searchMode) {
                if (text.length === 0) { event.accepted = false; return }
                root.clearSearch()
            } else {
                // Escape cancels an edit. It must never erase and persist an existing setting.
                text = root.text
                focus = false
            }
        }
    }
    PrismText {
        anchors.left: input.left
        anchors.right: input.right
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0 || root.elided
        text: root.elided ? input.text : root.placeholder
        color: root.elided ? PrismTheme.ink : PrismTheme.ink2
        font.pixelSize: root.textSize
        elide: root.elided && /^~?\//.test(text) ? Text.ElideMiddle : Text.ElideRight
        Accessible.ignored: true
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        cursorShape: Qt.IBeamCursor
    }
    PrismRound {
        visible: root.searchMode && input.text.length > 0
        anchors.right: parent.right
        anchors.rightMargin: PrismTheme.dp(3)
        anchors.verticalCenter: parent.verticalCenter
        width: root.height - PrismTheme.dp(6)
        height: width
        ghost: true
        glyph: "close"
        glyphSize: PrismTheme.dp(14)
        Accessible.name: Translation.tr("Clear search")
        onClicked: root.clearSearch()
    }
}

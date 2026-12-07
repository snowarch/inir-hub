pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.modules.common
import qs.services
import qs.modules.common.functions

// The prompt field every style uses: a bare text field (the style draws around it) that sends with Enter,
// and that gets the keyboard on its own through KeyboardBridge, whatever iNiR's desktop layer allows.
Item {
    id: prompt

    required property var w
    property alias field: field
    property alias text: field.text
    property string placeholder: Translation.tr("Ask a question or type a system command…")
    property color ink: prompt.w.surfaceInk
    property color placeholderInk: ColorUtils.applyAlpha(prompt.ink, 0.40)
    property string family: prompt.w.effectiveFontFamily
    property int pixelSize: Math.round(prompt.w.typeLabel * prompt.w.scaleFactor)
    property bool italic: false
    property int weight: Font.Normal
    readonly property bool empty: field.text.trim().length === 0

    implicitHeight: field.implicitHeight

    function submit(): void {
        const q = field.text.trim()
        if (q.length === 0) return
        // A slash command (/clear, /stop…) runs even while the agent writes.
        if (q.startsWith("/") && prompt.w.runSlashCommand(q)) {
            field.text = ""
            return
        }
        if (prompt.w.copilotService.isGenerating) return
        field.text = ""
        prompt.w.sendPrompt(q)
    }

    TextField {
        id: field
        anchors.fill: parent
        verticalAlignment: TextInput.AlignVCenter
        leftPadding: 0
        rightPadding: 0
        color: prompt.ink
        font.family: prompt.family
        font.pixelSize: prompt.pixelSize
        font.italic: prompt.italic
        font.weight: prompt.weight
        selectByMouse: true
        selectionColor: prompt.w.colAccent
        selectedTextColor: ColorUtils.ensureReadable(Appearance.colors.colOnPrimary, prompt.w.colAccent, 4.5)
        placeholderText: prompt.placeholder
        placeholderTextColor: prompt.placeholderInk
        background: null
        clip: true
        opacity: bridge.active ? 0 : 1
        onAccepted: prompt.submit()
    }

    KeyboardBridge {
        id: bridge
        field: field
        shown: prompt.visible && !prompt.w.isSettingsActive
        submit: () => prompt.submit()
    }
}

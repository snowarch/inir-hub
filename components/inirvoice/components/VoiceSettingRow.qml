pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

// 5-family setting row card (1:1 twin of PrintSettingRow):
// VoicePlate formPlate + MaterialSymbol glyph + StyledText title/subtitle + VoiceSwitch!
VoicePlate {
    id: root

    property string glyph: ""
    property string title: ""
    property string subtitle: ""
    property bool checked: false
    property bool switchEnabled: true
    property bool showSwitch: true
    default property alias trailing: trailingHost.data
    signal toggled()

    readonly property real d: VoiceStyle.density

    Layout.fillWidth: true
    implicitHeight: Math.round(Math.max(46, textCol.implicitHeight + 16) * root.d)
    radius: VoiceStyle.radiusTile
    color: VoiceStyle.formPlate

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(12 * root.d)
        anchors.rightMargin: Math.round(12 * root.d)
        spacing: Math.round(10 * root.d)

        MaterialSymbol {
            visible: !VoiceStyle.isAnsi && root.glyph.length > 0
            Layout.preferredWidth: Math.round(20 * root.d)
            horizontalAlignment: Text.AlignHCenter
            text: root.glyph
            iconSize: Math.round(18 * root.d)
            color: root.checked && root.showSwitch ? VoiceStyle.accent : VoiceStyle.subtext
        }

        ColumnLayout {
            id: textCol
            Layout.fillWidth: true
            spacing: Math.round(1 * root.d)

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: VoiceStyle.say(root.title)
                color: VoiceStyle.text
                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                font.pixelSize: VoiceStyle.typeMeta
                font.weight: VoiceStyle.weight(Font.DemiBold)
            }

            StyledText {
                visible: root.subtitle.length > 0
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: VoiceStyle.say(root.subtitle)
                color: VoiceStyle.subtext
                font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                font.pixelSize: Math.max(9.5, Math.round(10.5 * root.d))
            }
        }

        Row {
            id: trailingHost
            spacing: Math.round(6 * root.d)
        }

        VoiceSwitch {
            visible: root.showSwitch
            checked: root.checked
            enabled: root.switchEnabled
            label: root.title
            onToggled: root.toggled()
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

HistoryPanel {
    id: root
    required property string label
    required property string value
    property string description: ""
    property string glyph: "bar_chart"
    tintStrength: 0.025
    Layout.fillWidth: true
    Layout.fillHeight: true
    RowLayout {
        Layout.fillWidth: true
        spacing: 7
        Rectangle {
            Layout.preferredWidth: 30; Layout.preferredHeight: 30
            radius: Appearance.rounding.small
            color: root.theme ? root.theme.tint(root.color, root.accent, 0.13) : Appearance.colors.colLayer2Base
            MaterialSymbol { anchors.centerIn: parent; text: root.glyph; iconSize: Appearance.font.pixelSize.large; fill: 1; color: root.theme ? root.theme.readable(root.accent, parent.color) : root.accent }
        }
        StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; text: root.label; font.pixelSize: Appearance.font.pixelSize.small; color: root.theme ? root.theme.readable(root.theme.muted, root.color) : Appearance.colors.colSubtext; wrapMode: Text.WordWrap }
    }
    StyledText { Layout.fillWidth: true; text: root.value; color: root.theme ? root.theme.readable(root.accent, root.color) : root.accent; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.huge; font.weight: Font.Bold; elide: Text.ElideRight }
    StyledText { font.family: Appearance.font.family.reading; Layout.fillWidth: true; visible: root.description !== ""; text: root.description; font.pixelSize: Appearance.font.pixelSize.smaller; color: root.theme ? root.theme.readable(root.theme.muted, root.color) : Appearance.colors.colSubtext; wrapMode: Text.WordWrap }
}

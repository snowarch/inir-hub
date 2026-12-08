import QtQuick
import qs.services
import qs.modules.iris.prism.core

// A folded choice laid out in place under its row: every option a key with its name printed on it, the chosen one
// solid (`.claude/ref/language`: the keycaps collage).
Flow {
    id: root
    property var choices: []
    property var current
    property bool multiple: false
    signal picked(var value)
    spacing: PrismTheme.dp(6)

    Repeater {
        model: root.choices
        delegate: Item {
            id: chip
            required property var modelData
            readonly property bool chosen: root.multiple
                ? Array.from(root.current ?? []).some(value => JSON.stringify(value) === JSON.stringify(modelData.value))
                : JSON.stringify(modelData.value) === JSON.stringify(root.current)
            implicitWidth: Math.min(root.width > 0 ? root.width : Number.POSITIVE_INFINITY,
                label.implicitWidth + PrismTheme.dp(28))
            implicitHeight: Math.max(PrismTheme.dp(32), label.implicitHeight + PrismTheme.dp(12))
            PrismKey {
                anchors.fill: parent
                face: chip.chosen ? PrismTheme.solid : PrismTheme.keyQuiet
                hovered: area.containsMouse
                down: area.pressed
                PrismText {
                    id: label
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, Math.max(1, chip.width - PrismTheme.dp(28)))
                    wrapMode: Text.Wrap
                    maximumLineCount: undefined
                    elide: Text.ElideNone
                    horizontalAlignment: Text.AlignHCenter
                    text: Translation.tr(chip.modelData.label)
                    font.pixelSize: PrismTheme.small
                    font.weight: Font.DemiBold
                    color: chip.chosen ? PrismTheme.inkSolid : PrismTheme.ink
                }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(chip.modelData.value)
            }
        }
    }
}

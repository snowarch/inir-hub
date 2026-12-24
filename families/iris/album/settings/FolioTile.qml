import QtQuick
import qs.services
import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls

// A tile of something a person flips or reads often (Home's Every day, a page's lead): its name, what it holds now in the
// accent under it, its mark at the far end. On, the accent's water stands in it. A press acts.
Item {
    id: root
    property string glyph: "tune"
    property string label: ""
    property string says: ""
    property bool on: false
    property bool isSwitch: true
    // Offered to add (Home's Edit): faint until pointed, a plus for its mark.
    property bool offer: false
    // Home's Edit: the tile comes off from its corner.
    property bool removable: false
    signal clicked()
    signal removeClicked()

    // As tall as its words: a long name in a long language takes two lines, never an ellipsis mid-word.
    readonly property real need: Math.max(PrismTheme.dp(62), words.implicitHeight + PrismTheme.dp(24))
    implicitHeight: root.need

    FolioSlab {
        anchors.fill: parent
        radius: PrismTheme.rowRadius
        opacity: root.offer && !press.containsMouse && !press.activeFocus ? 0.5 : 1
        // On, the tile is filled with the page's hue: read from across the room, never a shade of the card.
        face: root.on ? IrisTone.voice : IrisTone.card
        faceOver: root.on ? Qt.lighter(IrisTone.voice, 1.08) : IrisTone.key // iris-literal: the fill lifting under the hand
        pointed: press.containsMouse
        pressed: press.pressed
        keyed: press.activeFocus
        seed: root.x * 0.0013 + root.y * 0.0021
        scale: press.pressed ? 0.98 : 1
        Behavior on scale { NumberAnimation { duration: PrismTheme.ms(140); easing.type: Easing.OutCubic } }
    }
    Column {
        id: words
        x: PrismTheme.dp(16)
        width: mark.x - x - PrismTheme.dp(8)
        anchors.verticalCenter: parent.verticalCenter
        spacing: PrismTheme.dp(1)
        PrismText {
            width: parent.width
            text: root.label
            color: root.on ? IrisTone.voiceInk : root.offer && !press.containsMouse ? PrismTheme.ink2 : PrismTheme.ink
            font.pixelSize: PrismTheme.row
            font.weight: Font.DemiBold
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 1.05
        }
        PrismText {
            visible: text.length > 0
            width: parent.width
            text: root.says
            // What it holds is the accent's; off, or only offered, it is quiet.
            color: root.on ? Qt.alpha(IrisTone.voiceInk, 0.82) : root.offer || root.isSwitch ? PrismTheme.ink2 : IrisTone.spark
            font.pixelSize: PrismTheme.small
            font.weight: Font.Medium
        }
    }
    PrismGlyph {
        id: mark
        visible: !root.removable
        anchors.right: parent.right
        anchors.rightMargin: PrismTheme.dp(14)
        anchors.verticalCenter: parent.verticalCenter
        width: PrismTheme.dp(22)
        horizontalAlignment: Text.AlignHCenter
        text: root.offer ? "add" : root.glyph
        filled: root.on || !root.isSwitch
        iconSize: PrismTheme.dp(20)
        color: root.on ? IrisTone.voiceInk : root.offer || root.isSwitch ? PrismTheme.ink2 : IrisTone.spark
        Behavior on color { ColorAnimation { duration: PrismTheme.ms(180); easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: press
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        activeFocusOnTab: true
        Accessible.role: root.isSwitch && !root.offer && !root.removable ? Accessible.CheckBox : Accessible.Button
        Accessible.name: root.removable ? Translation.tr("Remove %1").arg(root.label)
            : root.offer ? Translation.tr("Add %1").arg(root.label) : root.label
        Accessible.description: root.says
        Accessible.checked: root.on
        Accessible.onPressAction: press.activate()
        Keys.onReturnPressed: press.activate()
        Keys.onSpacePressed: press.activate()
        function activate(): void { if (root.removable) root.removeClicked(); else root.clicked() }
        onClicked: root.clicked()
    }
    Loader {
        active: root.removable
        anchors.right: parent.right
        anchors.rightMargin: PrismTheme.dp(10)
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: PrismRound {
            implicitWidth: PrismTheme.dp(24)
            glyphSize: PrismTheme.dp(15)
            glyph: "remove"
            Accessible.name: Translation.tr("Remove %1").arg(root.label)
            onClicked: root.removeClicked()
        }
    }
}

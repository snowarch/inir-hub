import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// Edit Mode's find field, the one Settings has: the glass, the words and a cross to clear them on a capsule, whose edge
// takes the page's colour while it is typed in.
Item {
    id: root

    property string placeholder: ""
    property string text: ""
    readonly property bool typing: input.activeFocus
    readonly property real d: IrisStyle.density
    // Enter, and the arrow down out of the field.
    signal accepted()
    signal descended()
    function focusInput(): void { input.forceActiveFocus() }
    function type(what: string): void { input.forceActiveFocus(); input.insert(input.length, what) }
    function clear(): void { root.text = ""; input.focus = false }

    implicitHeight: Math.round(40 * root.d)
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: root.focusInput() }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: IrisTone.key
        border.width: input.activeFocus ? 2 : 0
        border.color: IrisTone.spark
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(10 * root.d)
        anchors.rightMargin: Math.round(4 * root.d)
        spacing: Math.round(8 * root.d)

        MaterialSymbol {
            text: "search"
            iconSize: Math.round(16 * root.d)
            font.weight: IrisStyle.weight(Font.DemiBold)
            color: input.activeFocus ? IrisTone.ink : IrisTone.ink2
        }
        TextInput {
            id: input
            Layout.fillWidth: true
            color: IrisTone.ink
            selectionColor: IrisTone.solid
            selectedTextColor: IrisTone.solidInk
            font.family: IrisStyle.fontMain
            font.pixelSize: IrisStyle.typeBody
            clip: true
            text: root.text
            Accessible.name: root.placeholder
            onTextChanged: root.text = text
            onAccepted: root.accepted()
            Keys.onDownPressed: root.descended()
            Keys.onEscapePressed: event => {
                if (input.text.length === 0) { event.accepted = false; return }
                root.clear()
                event.accepted = true
            }

            IrisText {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                elide: Text.ElideRight
                text: root.placeholder
                color: IrisTone.ink2
                font.pixelSize: IrisStyle.typeBody
                visible: input.text.length === 0
            }
        }
        IrisIconButton {
            visible: root.text.length > 0
            implicitWidth: Math.round(26 * root.d)
            implicitHeight: implicitWidth
            buttonRadius: width / 2
            buttonRadiusPressed: buttonRadius
            materialIcon: "close"
            iconSize: Math.round(15 * root.d)
            foreground: IrisTone.ink2
            Accessible.name: Translation.tr("Clear")
            onClicked: root.clear()
        }
    }
}

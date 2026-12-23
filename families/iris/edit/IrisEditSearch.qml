import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// Edit Mode's find box: the accent's glass, the words, a cross to clear them. A quiet capsule of its own, or bare
// (`plain`) in a host that is already one.
Rectangle {
    id: root

    property string placeholder: ""
    property string text: ""
    property bool plain: false
    readonly property bool typing: input.activeFocus
    readonly property real d: IrisStyle.density
    // Enter, and the arrow down out of the field.
    signal accepted()
    signal descended()
    function focusInput(): void { input.forceActiveFocus() }
    function type(what: string): void { input.forceActiveFocus(); input.insert(input.length, what) }
    function clear(): void { root.text = ""; input.focus = false }

    implicitHeight: Math.round(40 * root.d)
    radius: IrisStyle.capsule(height)
    color: root.plain ? "transparent" : input.activeFocus ? IrisStyle.fillHover : IrisStyle.fill
    Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: root.focusInput() }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.plain ? 0 : Math.round(14 * root.d)
        anchors.rightMargin: Math.round(8 * root.d)
        spacing: root.plain ? 0 : Math.round(8 * root.d)

        // In a host's round key the glyph stands where the key's own stood.
        Item {
            Layout.preferredWidth: root.plain ? root.height : glass.implicitWidth
            Layout.fillHeight: true
            MaterialSymbol {
                id: glass
                anchors.centerIn: parent
                text: "search"
                iconSize: Math.round((root.plain ? 24 : 18) * root.d)
                font.weight: IrisStyle.weight(Font.Medium)
                color: root.plain || input.activeFocus ? IrisStyle.accent : IrisStyle.textSecondary
            }
        }
        TextInput {
            id: input
            Layout.fillWidth: true
            color: IrisStyle.text
            selectionColor: IrisStyle.accent
            selectedTextColor: IrisStyle.inkOnAccent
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
                color: IrisStyle.textSecondary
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
            Accessible.name: Translation.tr("Clear")
            onClicked: root.clear()
        }
    }
}

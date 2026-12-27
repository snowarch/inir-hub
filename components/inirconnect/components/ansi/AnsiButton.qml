pragma ComponentBehavior: Bound

import QtQuick
import "../../state"

// Terminal button in ANSi's exact TButton idiom: [ word ], [x] word, or plain << / || / >>.
// Active, pressed, or focused buttons invert to solid reverse-video accent.
Item {
    id: root

    property string label: ""
    property bool raw: false
    property bool plain: false
    property bool checkable: false
    property bool on: false
    property bool danger: false
    property string hot: ""
    property string accessibleName: root.label
    signal clicked()

    readonly property bool lit: root.on || mouse.pressed
    readonly property color tone: root.danger ? ConnectStyle.danger : ConnectStyle.accent
    readonly property string words: root.raw ? root.label : ConnectStyle.say(root.label)
    readonly property string displayText: {
        if (root.checkable) return `${root.on ? "[x]" : "[ ]"} ${root.words}`
        if (root.plain) return ` ${root.words} `
        if (root.hot.length > 0) return `[${root.hot}] ${root.words}`
        return `[ ${root.words} ]`
    }

    implicitWidth: Math.ceil(face.implicitWidth + 6)
    implicitHeight: Math.max(18, Math.round(ConnectStyle.typeCaption * 1.55))
    height: implicitHeight
    opacity: root.enabled ? 1.0 : 0.42

    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName

    Rectangle {
        anchors.fill: parent
        color: root.lit && !root.checkable
            ? root.tone
            : (mouse.containsMouse ? ConnectStyle.fillHover : "transparent")
    }

    Text {
        id: face
        anchors.centerIn: parent
        width: Math.min(implicitWidth, Math.max(0, parent.width - 4))
        text: root.displayText
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: {
            if (root.checkable) return root.on ? root.tone : (mouse.containsMouse ? ConnectStyle.text : ConnectStyle.subtext)
            if (root.lit) return ConnectStyle.inkOnAccentFill
            if (root.danger) return ConnectStyle.danger
            return mouse.containsMouse ? ConnectStyle.text : ConnectStyle.subtext
        }
        font.family: ConnectStyle.fontMono
        font.pixelSize: ConnectStyle.typeCaption
        font.weight: root.lit ? Font.Bold : Font.Normal
        renderType: Text.NativeRendering
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}

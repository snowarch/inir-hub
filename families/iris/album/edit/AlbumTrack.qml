pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// Edit Mode's tools as one segmented key: each tool's glyph and name on a pane, the open one on a plate that slides along
// to the next. How each stands now is told to a screen reader. Short of room the tools give up their glyphs, then their names.
Item {
    id: root

    // [{ value, label, glyph }], and by value how each stands now.
    property var pages: []
    property var notes: ({})
    property string page: ""
    property real room: 0
    property bool animate: true
    signal toggled(string page)
    readonly property real d: IrisStyle.density
    readonly property real inset: Math.round(3 * root.d)
    readonly property string form: root.room >= full.implicitWidth + 2 * root.inset ? "full" : root.room >= names.implicitWidth + 2 * root.inset ? "names" : "glyphs"
    readonly property real side: Math.round(38 * root.d)
    implicitWidth: shown.implicitWidth + 2 * root.inset
    width: implicitWidth

    component Tool: MouseArea {
        id: tool
        required property var modelData
        property string form: "full"
        readonly property string standing: root.notes[tool.modelData.value] ?? ""
        readonly property bool open: root.page === tool.modelData.value
        implicitWidth: words.implicitWidth + Math.round((tool.form === "glyphs" ? 20 : 26) * root.d)
        width: implicitWidth
        height: root.side - 2 * root.inset
        hoverEnabled: true
        activeFocusOnTab: visible && enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(tool.modelData.value)
        Keys.onReturnPressed: root.toggled(tool.modelData.value)
        Keys.onSpacePressed: root.toggled(tool.modelData.value)
        Accessible.role: Accessible.Button
        Accessible.name: tool.modelData.label + (tool.standing.length > 0 ? ", " + tool.standing : "")
        Accessible.checkable: true
        Accessible.checked: tool.open
        Accessible.onPressAction: root.toggled(tool.modelData.value)
        Rectangle {
            anchors.fill: parent
            visible: tool.activeFocus
            radius: height / 2
            color: "transparent"
            border.width: 2
            border.color: IrisTone.spark
        }
        Row {
            id: words
            anchors.centerIn: parent
            spacing: Math.round(6 * root.d)
            MaterialSymbol {
                visible: tool.form !== "names"
                anchors.verticalCenter: parent.verticalCenter
                text: tool.modelData.glyph
                fill: tool.open ? 1 : 0
                iconSize: Math.round(17 * root.d)
                color: name.color
            }
            IrisText {
                id: name
                visible: tool.form !== "glyphs"
                anchors.verticalCenter: parent.verticalCenter
                text: tool.modelData.label
                color: tool.open || tool.containsMouse ? IrisTone.ink : IrisTone.ink2
                Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
                font.pixelSize: IrisStyle.typeBody
                font.weight: IrisStyle.weight(Font.DemiBold)
            }
        }
        Loader {
            anchors.fill: parent
            active: tool.enabled && tool.form === "glyphs"
            sourceComponent: StyledToolTip {
                text: tool.modelData.label
                position: "top"
                extraVisibleCondition: tool.containsMouse
            }
        }
    }

    // What each form needs, whether or not it is the one shown.
    Row { id: full; visible: false; Repeater { model: root.pages; delegate: Tool { enabled: false } } }
    Row { id: names; visible: false; Repeater { model: root.pages; delegate: Tool { form: "names"; enabled: false } } }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.side
        radius: height / 2
        color: IrisTone.pane

        // ── The plate under the open one ──
        Rectangle {
            x: root.inset + Math.round(headX.value)
            y: root.inset
            width: Math.max(height, Math.round(headWidth.value))
            height: parent.height - 2 * root.inset
            radius: height / 2
            color: IrisTone.key
            opacity: root.open ? 1 : 0
            Behavior on opacity { NumberAnimation { id: plateFade; duration: IrisStyle.duration(180); easing.type: IrisStyle.feedbackEasing } }
        }
        Row {
            id: shown
            x: root.inset
            y: root.inset
            Repeater { id: tools; model: root.pages; delegate: Tool { form: root.form } }
        }
    }
    readonly property int at: root.pages.findIndex(entry => entry.value === root.page)
    // Read through the row's width: the tools' places are only right once it is laid out.
    readonly property Item open: shown.implicitWidth > 0 && root.at >= 0 ? tools.itemAt(root.at) : null
    // Where it was stays under it while it goes out.
    property real openX: 0
    property real openWidth: 0
    readonly property rect openAt: root.open ? Qt.rect(root.open.x, 0, root.open.width, 0) : Qt.rect(0, 0, 0, 0)
    onOpenAtChanged: if (root.openAt.width > 0) { root.openX = root.openAt.x; root.openWidth = root.openAt.width }
    IrisSpring { id: headX; surface: "panels"; intent: "move"; epsilon: 0.2; animate: root.animate && !plateFade.running; to: root.openX }
    IrisSpring { id: headWidth; surface: "panels"; intent: "move"; epsilon: 0.2; animate: root.animate && !plateFade.running; to: root.openWidth }
}

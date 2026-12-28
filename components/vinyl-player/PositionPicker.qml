pragma ComponentBehavior: Bound

// Compact inline position switcher on the tab row:
// Collapsed: single quiet button showing the current anchor (left-click expands, right-click cycles).
// Expanded: unified pill with family default ("auto"), 7 screen presets (top-left/center/right, center,
// bottom-left/center/right), and a subtle close button. Works cleanly across all 5 iNiR families.

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: root

    property bool expanded: false

    readonly property var choices: [
        { id: "auto", icon: "restart_alt", glyph: "A" },
        { id: "top-left", icon: "north_west", glyph: "↖" },
        { id: "top-center", icon: "north", glyph: "↑" },
        { id: "top-right", icon: "north_east", glyph: "↗" },
        { id: "center", icon: "filter_center_focus", glyph: "◎" },
        { id: "bottom-left", icon: "south_west", glyph: "↙" },
        { id: "bottom-center", icon: "south", glyph: "↓" },
        { id: "bottom-right", icon: "south_east", glyph: "↘" }
    ]

    readonly property var currentChoice: {
        const cur = Skin.effectivePosition
        for (let i = 1; i < root.choices.length; i++) {
            if (root.choices[i].id === cur) return root.choices[i]
        }
        return root.choices[1]
    }

    readonly property int pad: 3
    implicitHeight: 30
    implicitWidth: root.expanded ? (expandedRow.implicitWidth + root.pad * 2) : 30
    clip: true
    radius: Skin.radiusSmall
    color: !root.expanded && collapsedBtn.containsMouse ? Skin.plateHover : Skin.plate
    border.width: 1
    border.color: Skin.ansi ? Skin.outline : Qt.alpha(Skin.text, 0.08)

    Behavior on implicitWidth {
        enabled: Appearance.animationsEnabled
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    // Collapsed single button
    MouseArea {
        id: collapsedBtn
        anchors.fill: parent
        visible: !root.expanded
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                Skin.cyclePosition()
            } else {
                root.expanded = true
            }
        }

        Text {
            visible: Skin.ansi
            anchors.centerIn: parent
            text: root.currentChoice.glyph
            textFormat: Text.PlainText
            font.family: Skin.fontMain
            font.pixelSize: Appearance.font.pixelSize.small
            font.weight: Font.Bold
            color: collapsedBtn.containsMouse ? Skin.text : Skin.subtext
            renderType: Text.NativeRendering
        }

        MaterialSymbol {
            visible: !Skin.ansi
            anchors.centerIn: parent
            text: root.currentChoice.icon
            iconSize: Appearance.font.pixelSize.normal
            color: collapsedBtn.containsMouse ? Skin.text : Skin.subtext
        }
    }

    // Expanded unified pill: Default (auto) + 7 preset anchors + subtle collapse ×
    RowLayout {
        id: expandedRow
        visible: root.expanded
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: root.choices
            MouseArea {
                id: opt
                required property var modelData
                readonly property bool isAuto: opt.modelData.id === "auto"
                readonly property bool active: opt.isAuto
                    ? Skin.position === "auto"
                    : (Skin.position === opt.modelData.id)
                implicitWidth: 24
                implicitHeight: 24
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Skin.setPosition(opt.modelData.id)
                    root.expanded = false
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Math.max(0, root.radius - root.pad / 2)
                    color: opt.active ? Skin.accent
                        : opt.containsMouse ? Skin.plateHover : "transparent"
                }

                Text {
                    visible: Skin.ansi
                    anchors.centerIn: parent
                    text: opt.modelData.glyph
                    textFormat: Text.PlainText
                    font.family: Skin.fontMain
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: opt.active ? Font.Bold : Font.Normal
                    color: opt.active ? Skin.accentInk : (opt.containsMouse ? Skin.text : Skin.subtext)
                    renderType: Text.NativeRendering
                }

                MaterialSymbol {
                    visible: !Skin.ansi
                    anchors.centerIn: parent
                    text: opt.modelData.icon
                    iconSize: Appearance.font.pixelSize.small + 2
                    color: opt.active ? Skin.accentInk : (opt.containsMouse ? Skin.text : Skin.subtext)
                }
            }
        }

        Rectangle {
            implicitWidth: 1
            implicitHeight: 14
            color: Skin.outline
            opacity: 0.5
        }

        MouseArea {
            id: closeBtn
            implicitWidth: 22
            implicitHeight: 24
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = false

            Rectangle {
                anchors.fill: parent
                radius: Math.max(0, root.radius - root.pad / 2)
                color: closeBtn.containsMouse ? Skin.plateHover : "transparent"
            }

            Text {
                visible: Skin.ansi
                anchors.centerIn: parent
                text: "×"
                textFormat: Text.PlainText
                font.family: Skin.fontMain
                font.pixelSize: Appearance.font.pixelSize.small
                color: closeBtn.containsMouse ? Skin.text : Skin.subtext
                renderType: Text.NativeRendering
            }

            MaterialSymbol {
                visible: !Skin.ansi
                anchors.centerIn: parent
                text: "close"
                iconSize: Appearance.font.pixelSize.small + 1
                color: closeBtn.containsMouse ? Skin.text : Skin.subtext
            }
        }
    }
}

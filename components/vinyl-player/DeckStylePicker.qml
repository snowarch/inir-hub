pragma ComponentBehavior: Bound

// Compact inline deck-style selector on the tab row:
// Lets the user pick between Vinyl (default), CD, Cassette, and MiniDisc (MD).
// Left-click expands the pill with all 4 options; right-click cycles straight to the next deck.

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Rectangle {
    id: root

    property bool expanded: false

    readonly property var choices: [
        { id: "vinyl", icon: "album", glyph: "◎", label: Translation.tr("Vinyl") },
        { id: "cd", icon: "trip_origin", glyph: "○", label: Translation.tr("CD") },
        { id: "cassette", icon: "voicemail", glyph: "▭", label: Translation.tr("Cassette") },
        { id: "minidisc", icon: "sd_storage", glyph: "▣", label: Translation.tr("MD") },
        { id: "reel", icon: "toll", glyph: "◉", label: Translation.tr("Reel") }
    ]

    readonly property var currentChoice: {
        const cur = Skin.mediaStyle
        for (let i = 0; i < root.choices.length; i++) {
            if (root.choices[i].id === cur) return root.choices[i]
        }
        return root.choices[0]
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

    MouseArea {
        id: collapsedBtn
        anchors.fill: parent
        visible: !root.expanded
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                Skin.cycleMediaStyle()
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
                readonly property bool active: Skin.mediaStyle === opt.modelData.id
                implicitWidth: optLbl.implicitWidth + 10
                implicitHeight: 24
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Skin.setMediaStyle(opt.modelData.id)
                    root.expanded = false
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Math.max(0, root.radius - root.pad / 2)
                    color: opt.active ? Skin.accent
                        : opt.containsMouse ? Skin.plateHover : "transparent"
                }

                StyledText {
                    id: optLbl
                    anchors.centerIn: parent
                    text: Skin.say(opt.modelData.label)
                    font.family: Skin.fontMain
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    font.weight: opt.active ? Font.DemiBold : Font.Normal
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

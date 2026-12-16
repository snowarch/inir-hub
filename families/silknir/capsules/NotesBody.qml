pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Expanded Quick Notes capsule body persisted in SilkConfig.notesItems.
Item {
    id: root
    property var targetScreen: null

    readonly property var items: {
        void SilkConfig.revision
        return SilkConfig.notesItems ?? []
    }

    function addNote(): void {
        const val = noteInput.text.trim()
        if (val.length === 0) return
        SilkConfig.setValue("notesItems", root.items.concat([val]))
        noteInput.text = ""
    }

    function removeNote(idx: int): void {
        const next = root.items.slice()
        if (idx < 0 || idx >= next.length) return
        next.splice(idx, 1)
        SilkConfig.setValue("notesItems", next)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 32
            radius: SilkStyle.radiusChip
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: noteInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 6
                spacing: 6

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: noteInput.text.length === 0
                        text: Translation.tr("Write a note + Enter...")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorMute
                    }

                    TextInput {
                        id: noteInput
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: SilkStyle.colorSilk
                        selectionColor: SilkStyle.fillActive
                        selectedTextColor: SilkStyle.colorSilk
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        clip: true
                        selectByMouse: true
                        Keys.onReturnPressed: root.addNote()
                        Keys.onEnterPressed: root.addNote()
                    }
                }

                Rectangle {
                    implicitWidth: 24
                    implicitHeight: 22
                    radius: SilkStyle.radiusChip
                    color: addMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: SilkStyle.colorAmber

                    Text {
                        anchors.centerIn: parent
                        text: "add"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeMeta
                        color: SilkStyle.colorSilk
                    }

                    MouseArea {
                        id: addMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.addNote()
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0

            Text {
                visible: root.items.length === 0
                anchors.centerIn: parent
                text: Translation.tr("No notes yet")
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            ListView {
                id: noteList
                anchors.fill: parent
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: root.items

                delegate: Rectangle {
                    id: nRow
                    required property string modelData
                    required property int index

                    width: noteList.width
                    height: Math.max(30, noteTxt.implicitHeight + 12)
                    radius: SilkStyle.radiusRow
                    color: SilkStyle.fillQuiet
                    border.width: 1
                    border.color: SilkStyle.colorThread

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 6
                        spacing: 6

                        Text {
                            id: noteTxt
                            Layout.fillWidth: true
                            text: nRow.modelData
                            wrapMode: Text.Wrap
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            color: SilkStyle.colorSilk
                        }

                        Text {
                            text: "content_copy"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: cpyMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorMute

                            MouseArea {
                                id: cpyMa
                                anchors.fill: parent
                                anchors.margins: -3
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.clipboardText = nRow.modelData
                            }
                        }

                        Text {
                            text: "close"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: delMa.containsMouse ? SilkStyle.colorCrimson : SilkStyle.colorMute

                            MouseArea {
                                id: delMa
                                anchors.fill: parent
                                anchors.margins: -3
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.removeNote(nRow.index)
                            }
                        }
                    }
                }
            }
        }
    }
}

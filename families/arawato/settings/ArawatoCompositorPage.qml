pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.arawato.style

// Multi-compositor settings page powered by iNiR 3.2.1 shared CompositorConfig + CompositorSettingRows.
// Automatically adapts to Niri, Umbriel, Hyprland, Rin, and Jay without hardcoded paths.
Item {
    id: root

    signal closeRequested()

    readonly property var groups: [
        "Arrangement", "Layout", "Borders", "Shape", "Movement",
        "Keyboard", "Mouse", "Trackpad", "Pointer"
    ]

    readonly property var activeSections: {
        void CompositorConfig.revision
        const out = []
        for (let i = 0; i < root.groups.length; i++) {
            const g = root.groups[i]
            const rows = CompositorSettingRows.of(g)
            if (rows && rows.length > 0)
                out.push({ title: g, rows: rows })
        }
        return out
    }

    Component.onCompleted: CompositorConfig.ensure()

    Flickable {
        id: compFlick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: compCol.implicitHeight + 16

        ColumnLayout {
            id: compCol
            width: compFlick.width
            spacing: 10

            // Header bar with active compositor info & keybinds shortcut
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                color: ArawatoStyle.graphite
                border.width: 1
                border.color: ArawatoStyle.crimsonDim

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "COMPOSITOR // " + (CompositorConfig.compositorName || String(CompositorService.compositor || "WAYLAND")).toUpperCase()
                            + (CompositorConfig.error ? (" · ERR: " + CompositorConfig.error) : " · READY")
                        color: CompositorConfig.error ? "#FF3B4E" : ArawatoStyle.bone // literal: compositor error alert
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        implicitWidth: kbTxt.implicitWidth + 14
                        implicitHeight: 24
                        color: kbMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
                        border.width: 1
                        border.color: ArawatoStyle.crimson
                        Text {
                            id: kbTxt
                            anchors.centerIn: parent
                            text: Translation.tr("[KEYBINDS]")
                            color: kbMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                            font.bold: true
                        }
                        MouseArea {
                            id: kbMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.closeRequested()
                                GlobalStates.cheatsheetOpen = true
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: root.activeSections.length === 0
                Layout.fillWidth: true
                implicitHeight: 64
                color: ArawatoStyle.graphite
                border.width: 1
                border.color: ArawatoStyle.dim
                Text {
                    anchors.centerIn: parent
                    text: CompositorConfig.available
                        ? Translation.tr("LOADING COMPOSITOR CONFIGURATION...")
                        : Translation.tr("NO DIRECT COMPOSITOR CONFIG BRIDGE AVAILABLE FOR THIS SESSION")
                    color: ArawatoStyle.mute
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                }
            }

            Repeater {
                model: root.activeSections
                delegate: ColumnLayout {
                    id: secWrap
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 5

                    RowLayout {
                        spacing: 6
                        Rectangle { width: 7; height: 7; color: ArawatoStyle.crimson }
                        Text {
                            text: "┤ " + String(secWrap.modelData.title).toUpperCase() + " ├"
                            color: ArawatoStyle.crimson
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                            font.bold: true
                        }
                    }

                    Repeater {
                        model: secWrap.modelData.rows
                        delegate: Rectangle {
                            id: rowCard
                            required property var modelData
                            readonly property var currentVal: {
                                void CompositorConfig.revision
                                return CompositorConfig.value(rowCard.modelData)
                            }
                            readonly property var choices: {
                                void CompositorConfig.revision
                                if (Array.isArray(rowCard.modelData.choices) && rowCard.modelData.choices.length > 0)
                                    return rowCard.modelData.choices
                                return CompositorConfig.choicesFor(rowCard.modelData) ?? []
                            }

                            Layout.fillWidth: true
                            implicitHeight: rowCol.implicitHeight + 12
                            color: ArawatoStyle.graphite
                            border.width: 1
                            border.color: ArawatoStyle.dim

                            ColumnLayout {
                                id: rowCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins: 8
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            Layout.fillWidth: true
                                            text: String(rowCard.modelData.label ?? rowCard.modelData.key)
                                            color: ArawatoStyle.bone
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textUi
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            visible: String(rowCard.modelData.description ?? "").length > 0
                                            Layout.fillWidth: true
                                            text: String(rowCard.modelData.description ?? "")
                                            color: ArawatoStyle.mute
                                            font.family: ArawatoStyle.fontUi
                                            font.pixelSize: ArawatoStyle.textMicro
                                            wrapMode: Text.WordWrap
                                        }
                                    }

                                    // Switch control
                                    Rectangle {
                                        visible: rowCard.modelData.kind === "switch"
                                        readonly property bool on: rowCard.currentVal === true
                                        implicitWidth: 68; implicitHeight: 24
                                        color: on ? ArawatoStyle.crimson : ArawatoStyle.carbon
                                        border.width: 1; border.color: on ? ArawatoStyle.crimson : ArawatoStyle.dim
                                        Text {
                                            anchors.centerIn: parent
                                            text: parent.on ? "ON" : "OFF"
                                            color: parent.on ? ArawatoStyle.inkOnAccent : ArawatoStyle.mute
                                            font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: CompositorConfig.set(rowCard.modelData, !parent.on) }
                                    }

                                    // Range stepper
                                    Row {
                                        visible: rowCard.modelData.kind === "range"
                                        spacing: 4
                                        readonly property real minV: Number(rowCard.modelData.min ?? 0)
                                        readonly property real maxV: Number(rowCard.modelData.max ?? 100)
                                        readonly property real stepV: Number(rowCard.modelData.step ?? 1)
                                        readonly property real scaleV: Number(rowCard.modelData.scale ?? 1)
                                        readonly property real curNum: Number(rowCard.currentVal ?? rowCard.modelData.fallback ?? minV)

                                        Rectangle {
                                            width: 22; height: 24; color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.dim
                                            Text { anchors.centerIn: parent; text: "-"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    const next = Math.max(parent.parent.minV, Number((parent.parent.curNum - parent.parent.stepV).toFixed(3)))
                                                    CompositorConfig.set(rowCard.modelData, next)
                                                }
                                            }
                                        }
                                        Rectangle {
                                            width: 64; height: 24; color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.crimsonDim
                                            Text {
                                                anchors.centerIn: parent
                                                text: Math.round(parent.parent.curNum * parent.parent.scaleV * 100) / 100 + String(rowCard.modelData.unit ?? "")
                                                color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true
                                            }
                                        }
                                        Rectangle {
                                            width: 22; height: 24; color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.dim
                                            Text { anchors.centerIn: parent; text: "+"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    const next = Math.min(parent.parent.maxV, Number((parent.parent.curNum + parent.parent.stepV).toFixed(3)))
                                                    CompositorConfig.set(rowCard.modelData, next)
                                                }
                                            }
                                        }
                                    }

                                    // Text field
                                    Rectangle {
                                        visible: rowCard.modelData.kind === "text"
                                        implicitWidth: 168; implicitHeight: 24
                                        color: ArawatoStyle.carbon; border.width: 1; border.color: cTxt.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
                                        TextInput {
                                            id: cTxt
                                            anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6
                                            verticalAlignment: TextInput.AlignVCenter
                                            color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall
                                            text: String(rowCard.currentVal ?? "")
                                            onEditingFinished: CompositorConfig.set(rowCard.modelData, text.trim())
                                        }
                                    }
                                }

                                // Choices flow
                                Flow {
                                    visible: rowCard.modelData.kind === "choice" && rowCard.choices.length > 0
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Repeater {
                                        model: rowCard.modelData.kind === "choice" ? rowCard.choices : []
                                        delegate: Rectangle {
                                            required property var modelData
                                            readonly property bool sel: String(rowCard.currentVal) === String(modelData.value)
                                            implicitWidth: cLbl.implicitWidth + 12; implicitHeight: 22
                                            color: sel ? ArawatoStyle.crimson : ArawatoStyle.carbon
                                            border.width: 1; border.color: sel ? ArawatoStyle.crimson : ArawatoStyle.dim
                                            Text {
                                                id: cLbl; anchors.centerIn: parent
                                                text: (parent.sel ? "▸ " : "") + String(modelData.label ?? modelData.value).toUpperCase()
                                                color: parent.sel ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                                                font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: parent.sel
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: CompositorConfig.set(rowCard.modelData, modelData.value) }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

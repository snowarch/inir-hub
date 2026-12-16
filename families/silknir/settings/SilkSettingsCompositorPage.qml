pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Multi-compositor settings page backed by iNiR 3.2.1 shared CompositorConfig + CompositorSettingRows.
// Automatically adapts to Niri, Umbriel, Hyprland, Rin and Jay with zero hardcoded local paths.
ColumnLayout {
    id: root
    spacing: 10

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

    // Active compositor status banner + Keybinds cheatsheet button
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 46
        radius: SilkStyle.radiusRow
        color: SilkStyle.fillQuiet
        border.width: 1
        border.color: CompositorConfig.error ? SilkStyle.colorCrimson : ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.52)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            spacing: 10

            Text {
                text: "space_dashboard"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeTitle
                color: CompositorConfig.error ? SilkStyle.colorCrimson : SilkStyle.colorAmber
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: String(CompositorConfig.compositorName || CompositorService.compositor || "Wayland")
                    font.family: SilkStyle.fontDisplay
                    font.pixelSize: SilkStyle.typeLabel
                    color: SilkStyle.colorSilk
                }

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: CompositorConfig.error
                        ? String(CompositorConfig.error)
                        : (CompositorConfig.available ? Translation.tr("Live compositor bridge ready") : Translation.tr("No direct config bridge for this compositor"))
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: CompositorConfig.error ? SilkStyle.colorCrimson : SilkStyle.colorMute
                }
            }

            Rectangle {
                implicitWidth: kbRow.implicitWidth + 16
                implicitHeight: 28
                radius: SilkStyle.radiusChip
                color: kbMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorAmber

                Row {
                    id: kbRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "keyboard"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorAmber; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: Translation.tr("Keybinds"); font.family: SilkStyle.fontBody; font.pixelSize: SilkStyle.typeFootnote; color: SilkStyle.colorSilk; anchors.verticalCenter: parent.verticalCenter }
                }

                MouseArea {
                    id: kbMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        SilkState.closeAll()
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
        radius: SilkStyle.radiusRow
        color: SilkStyle.fillQuiet
        border.width: 1
        border.color: SilkStyle.colorThread

        Text {
            anchors.centerIn: parent
            text: CompositorConfig.available
                ? Translation.tr("Loading compositor settings...")
                : Translation.tr("No configurable compositor bridge available")
            font.family: SilkStyle.fontBody
            font.pixelSize: SilkStyle.typeFootnote
            color: SilkStyle.colorMute
        }
    }

    Repeater {
        model: root.activeSections
        delegate: ColumnLayout {
            id: secWrap
            required property var modelData
            Layout.fillWidth: true
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 8

                Text {
                    text: Translation.tr(String(secWrap.modelData.title)).toUpperCase()
                    font.family: SilkStyle.fontDisplay
                    font.pixelSize: SilkStyle.typeMicro
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                    color: SilkStyle.colorAmber
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: SilkStyle.colorThread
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
                    implicitHeight: rowCol.implicitHeight + 16
                    radius: SilkStyle.radiusRow
                    color: SilkStyle.fillQuiet
                    border.width: 1
                    border.color: SilkStyle.colorThread

                    ColumnLayout {
                        id: rowCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 9
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: Translation.tr(String(rowCard.modelData.label ?? rowCard.modelData.key))
                                    font.family: SilkStyle.fontBody
                                    font.pixelSize: SilkStyle.typeLabel
                                    color: SilkStyle.colorSilk
                                }

                                Text {
                                    visible: String(rowCard.modelData.description ?? "").length > 0
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                    text: Translation.tr(String(rowCard.modelData.description ?? ""))
                                    font.family: SilkStyle.fontBody
                                    font.pixelSize: SilkStyle.typeFootnote
                                    color: SilkStyle.colorMute
                                }
                            }

                            // Switch control
                            Rectangle {
                                visible: rowCard.modelData.kind === "switch"
                                readonly property bool on: rowCard.currentVal === true
                                implicitWidth: 38
                                implicitHeight: 20
                                radius: 10
                                color: on ? ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.34) : SilkStyle.fillQuiet
                                border.width: 1
                                border.color: on ? SilkStyle.colorAmber : SilkStyle.colorThread

                                Rectangle {
                                    width: 14
                                    height: 14
                                    radius: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: parent.on ? parent.width - width - 3 : 3
                                    color: parent.on ? SilkStyle.colorSilk : SilkStyle.colorMute
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: CompositorConfig.set(rowCard.modelData, !parent.on)
                                }
                            }

                            // Range stepper
                            Row {
                                id: rangeRow
                                visible: rowCard.modelData.kind === "range"
                                spacing: 4
                                readonly property real minV: Number(rowCard.modelData.min ?? 0)
                                readonly property real maxV: Number(rowCard.modelData.max ?? 100)
                                readonly property real stepV: Number(rowCard.modelData.step ?? 1)
                                readonly property real scaleV: Number(rowCard.modelData.scale ?? 1)
                                readonly property real curNum: Number(rowCard.currentVal ?? rowCard.modelData.fallback ?? minV)

                                Rectangle {
                                    width: 24; height: 24; radius: SilkStyle.radiusChip
                                    color: SilkStyle.fillQuiet; border.width: 1; border.color: SilkStyle.colorThread
                                    Text { anchors.centerIn: parent; text: "-"; font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorSilk }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: CompositorConfig.set(rowCard.modelData, Math.max(rangeRow.minV, Number((rangeRow.curNum - rangeRow.stepV).toFixed(3))))
                                    }
                                }

                                Rectangle {
                                    width: 68; height: 24; radius: SilkStyle.radiusChip
                                    color: SilkStyle.colorVoid; border.width: 1; border.color: SilkStyle.colorThread
                                    Text {
                                        anchors.centerIn: parent
                                        text: Math.round(rangeRow.curNum * rangeRow.scaleV * 100) / 100 + String(rowCard.modelData.unit ?? "")
                                        font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeMicro; color: SilkStyle.colorAmber
                                    }
                                }

                                Rectangle {
                                    width: 24; height: 24; radius: SilkStyle.radiusChip
                                    color: SilkStyle.fillQuiet; border.width: 1; border.color: SilkStyle.colorThread
                                    Text { anchors.centerIn: parent; text: "+"; font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorSilk }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: CompositorConfig.set(rowCard.modelData, Math.min(rangeRow.maxV, Number((rangeRow.curNum + rangeRow.stepV).toFixed(3))))
                                    }
                                }
                            }

                            // Text input
                            Rectangle {
                                visible: rowCard.modelData.kind === "text"
                                implicitWidth: 164; implicitHeight: 26; radius: SilkStyle.radiusChip
                                color: SilkStyle.colorVoid; border.width: 1
                                border.color: cTxt.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread
                                TextInput {
                                    id: cTxt
                                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: SilkStyle.colorSilk; font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeFootnote
                                    clip: true; selectByMouse: true
                                    text: String(rowCard.currentVal ?? "")
                                    onEditingFinished: CompositorConfig.set(rowCard.modelData, text.trim())
                                }
                            }
                        }

                        // Choice pills
                        Flow {
                            visible: rowCard.modelData.kind === "choice" && rowCard.choices.length > 0
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: rowCard.modelData.kind === "choice" ? rowCard.choices : []
                                delegate: Rectangle {
                                    id: chPill
                                    required property var modelData
                                    readonly property bool sel: String(rowCard.currentVal) === String(chPill.modelData.value)
                                    implicitWidth: chLbl.implicitWidth + 14; implicitHeight: 24; radius: SilkStyle.radiusChip
                                    color: chPill.sel ? SilkStyle.fillActive : SilkStyle.fillQuiet
                                    border.width: 1; border.color: chPill.sel ? SilkStyle.colorAmber : SilkStyle.colorThread
                                    Text {
                                        id: chLbl; anchors.centerIn: parent
                                        text: Translation.tr(String(chPill.modelData.label ?? chPill.modelData.value))
                                        font.family: SilkStyle.fontBody; font.pixelSize: SilkStyle.typeMicro
                                        color: chPill.sel ? SilkStyle.colorSilk : SilkStyle.colorBone
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: CompositorConfig.set(rowCard.modelData, chPill.modelData.value) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.shared.regionSelector
import qs.modules.arawato.style

Rectangle {
    id: root

    property var action
    property var selectionMode
    signal dismiss()
    signal fullscreenRequested()
    signal colorPickerRequested()

    readonly property bool isRectMode: root.selectionMode === RegionSelection.SelectionMode.RectCorners || root.selectionMode === 0
    readonly property var actionList: [
        { action: RegionSelection.SnipAction.Copy, label: "COPY" },
        { action: RegionSelection.SnipAction.Edit, label: "EDIT" },
        { action: RegionSelection.SnipAction.CharRecognition, label: "OCR" },
        { action: RegionSelection.SnipAction.Search, label: "FIND" },
        { action: RegionSelection.SnipAction.Record, label: "REC" }
    ].concat(LivePins.supported ? [{ action: RegionSelection.SnipAction.Pin, label: "PIN" }] : [])

    function persistSnipChoice(): void {
        if (!(Config.options?.regionSelector?.rememberSnipChoice ?? true)) return
        const isRec = root.action === RegionSelection.SnipAction.Record
            || root.action === RegionSelection.SnipAction.RecordWithSound
            || root.action === RegionSelection.SnipAction.Pin
        const updates = { "regionSelector.lastMode": root.selectionMode }
        if (!isRec) updates["regionSelector.lastAction"] = root.action
        Config.setNestedValues(updates)
    }

    property real reveal: 1.0
    NumberAnimation {
        id: openAnim
        target: root
        property: "reveal"
        from: 0.0
        to: 1.0
        duration: ArawatoStyle.panelTransitionDuration
        easing.type: Easing.OutCubic
    }
    Component.onCompleted: {
        if (ArawatoStyle.panelTransitionsEnabled) {
            root.reveal = 0.0
            openAnim.start()
        } else {
            root.reveal = 1.0
        }
    }

    implicitWidth: barRow.implicitWidth + 16
    implicitHeight: 34
    color: ArawatoStyle.panelSurface
    border.width: 1
    border.color: ArawatoStyle.crimson
    opacity: root.reveal
    transform: Translate {
        y: (1.0 - root.reveal) * 7
    }

    RowLayout {
        id: barRow
        anchors.centerIn: parent
        spacing: 4

        Text {
            text: "┤ SNIP ├"
            color: ArawatoStyle.crimson
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textMicro
            font.bold: true
        }

        Repeater {
            model: root.actionList
            delegate: Rectangle {
                id: actBtn
                required property var modelData
                readonly property bool sel: root.action === modelData.action
                implicitWidth: actLbl.implicitWidth + 10
                implicitHeight: 22
                color: sel ? ArawatoStyle.crimson : (aMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
                border.width: 1
                border.color: sel ? ArawatoStyle.crimson : ArawatoStyle.dim
                Text {
                    id: actLbl
                    anchors.centerIn: parent
                    text: actBtn.modelData.label
                    color: actBtn.sel ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textMicro
                    font.bold: actBtn.sel
                }
                MouseArea {
                    id: aMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { root.action = actBtn.modelData.action; root.persistSnipChoice() }
                }
            }
        }

        Rectangle { width: 1; height: 16; color: ArawatoStyle.dim }

        Rectangle {
            implicitWidth: modeLbl.implicitWidth + 10; implicitHeight: 22
            color: mMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon
            border.width: 1; border.color: ArawatoStyle.dim
            Text { id: modeLbl; anchors.centerIn: parent; text: root.isRectMode ? "[RECT]" : "[FREE]"; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
            MouseArea {
                id: mMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.selectionMode = root.isRectMode ? RegionSelection.SelectionMode.Circle : RegionSelection.SelectionMode.RectCorners
                    root.persistSnipChoice()
                }
            }
        }

        Rectangle {
            implicitWidth: fsLbl.implicitWidth + 10; implicitHeight: 22
            color: fsMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
            border.width: 1; border.color: ArawatoStyle.dim
            Text { id: fsLbl; anchors.centerIn: parent; text: "[FULL]"; color: fsMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
            MouseArea { id: fsMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.fullscreenRequested() }
        }

        Rectangle {
            implicitWidth: cpLbl.implicitWidth + 10; implicitHeight: 22
            color: cpMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
            border.width: 1; border.color: ArawatoStyle.dim
            Text { id: cpLbl; anchors.centerIn: parent; text: "[HEX]"; color: cpMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
            MouseArea { id: cpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.colorPickerRequested() }
        }

        Rectangle {
            implicitWidth: 22; implicitHeight: 22
            color: xMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
            border.width: 1; border.color: ArawatoStyle.crimson
            Text { anchors.centerIn: parent; text: "×"; color: xMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
            MouseArea { id: xMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.dismiss() }
        }
    }
}

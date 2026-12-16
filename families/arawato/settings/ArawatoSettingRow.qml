pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.arawato.style

Rectangle {
    id: root

    required property var option
    required property var host

    readonly property bool isBase: root.option.base === true
    readonly property var defaultValue: root.isBase ? root.option.fallback : root.host.factory(root.option.key)
    readonly property var rawValue: {
        void Config.revision
        void ArawatoConfig.revision
        return root.isBase
            ? root.host.plain(Config.getNestedValue(root.option.key, root.option.fallback))
            : root.host.plain(ArawatoConfig.getValue(root.option.key, root.defaultValue))
    }
    readonly property bool conditionMet: {
        void Config.revision
        void ArawatoConfig.revision
        const expr = String(root.option.when ?? "")
        if (expr.length === 0) return true
        const neg = expr.startsWith("!")
        const clean = neg ? expr.slice(1) : expr
        const val = root.isBase
            ? Boolean(Config.getNestedValue(clean, false))
            : Boolean(ArawatoConfig.getValue(clean, Config.getNestedValue(clean, false)))
        return neg ? !val : val
    }
    readonly property var resolvedOptions: {
        if (root.option.source === "families") {
            return (Plugins.families ?? []).map(id => ({
                value: id,
                label: String(Plugins.manifests?.[id]?.name || id).toUpperCase()
            }))
        }
        return root.option.options ?? []
    }
    readonly property bool changed: root.option.type !== "action"
        && root.defaultValue !== undefined
        && JSON.stringify(root.rawValue) !== JSON.stringify(root.defaultValue)

    readonly property real levelRatio: {
        if (root.option.type !== "level") return 0
        const minV = Number(root.option.from ?? 0)
        const maxV = Number(root.option.to ?? 100)
        if (maxV <= minV) return 0
        return Math.max(0, Math.min(1, (Number(root.rawValue ?? minV) - minV) / (maxV - minV)))
    }

    function commit(val: var): void {
        if (root.isBase) Config.setNestedValue(root.option.key, val)
        else ArawatoConfig.setValue(root.option.key, val)
    }

    function formatLevel(v: real): string {
        const u = root.option.unit ?? ""
        if (u === "percent") return Math.round(v * 100) + "%"
        if (u === "pct") return Math.round(v) + "%"
        if (u === "px") return Math.round(v) + "PX"
        if (u === "ms") return Math.round(v) + "MS"
        if (u === "min") return Math.round(v) + "M"
        if (u === "K") return Math.round(v) + "K"
        if (u === "x") return Number(v).toFixed(2) + "X"
        return String(Number(v.toFixed(2)))
    }

    function stepLevel(delta: int): void {
        const step = Number(root.option.step ?? 1)
        const minV = Number(root.option.from ?? 0)
        const maxV = Number(root.option.to ?? 100)
        const cur = Number(root.rawValue ?? minV)
        root.commit(Math.max(minV, Math.min(maxV, Number((cur + delta * step).toFixed(3)))))
    }

    function setRatio(ratio: real): void {
        const step = Number(root.option.step ?? 1)
        const minV = Number(root.option.from ?? 0)
        const maxV = Number(root.option.to ?? 100)
        const raw = minV + Math.max(0, Math.min(1, ratio)) * (maxV - minV)
        const snapped = minV + Math.round((raw - minV) / step) * step
        root.commit(Math.max(minV, Math.min(maxV, Number(snapped.toFixed(3)))))
    }

    visible: root.conditionMet
    Layout.fillWidth: true
    implicitHeight: root.conditionMet ? (mainCol.implicitHeight + 14) : 0
    radius: 0
    color: rowHover.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.graphite
    border.width: 1
    border.color: root.changed ? ArawatoStyle.crimsonDim : ArawatoStyle.dim

    Rectangle {
        width: 3
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        color: root.changed ? ArawatoStyle.crimson : ArawatoStyle.dim
    }

    MouseArea { id: rowHover; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }

    ColumnLayout {
        id: mainCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    spacing: 6
                    Rectangle {
                        visible: root.changed
                        implicitWidth: modTag.implicitWidth + 8
                        implicitHeight: 15
                        color: ArawatoStyle.crimson
                        Text { id: modTag; anchors.centerIn: parent; text: "MOD"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true; color: ArawatoStyle.inkOnAccent }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: Translation.tr(root.option.label)
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textUi
                        font.bold: root.changed
                        color: ArawatoStyle.bone
                        elide: Text.ElideRight
                    }
                }
                Text {
                    visible: (root.option.note ?? "").length > 0
                    Layout.fillWidth: true
                    text: Translation.tr(root.option.note ?? "")
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                    color: ArawatoStyle.mute
                    wrapMode: Text.WordWrap
                }
            }

            Rectangle {
                visible: root.changed
                implicitWidth: rstLabel.implicitWidth + 10
                implicitHeight: 22
                color: rstMouse.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
                border.width: 1
                border.color: ArawatoStyle.crimson
                Text { id: rstLabel; anchors.centerIn: parent; text: "RST"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: rstMouse.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.crimson }
                MouseArea { id: rstMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.commit(root.defaultValue) }
            }

            Rectangle {
                id: swBox
                visible: root.option.type === "switch"
                readonly property bool isOn: root.rawValue === true
                implicitWidth: 78
                implicitHeight: 24
                color: isOn ? ArawatoStyle.crimson : ArawatoStyle.carbon
                border.width: 1
                border.color: isOn ? ArawatoStyle.crimson : ArawatoStyle.dim
                Row {
                    anchors.centerIn: parent
                    spacing: 5
                    Rectangle { width: 7; height: 7; anchors.verticalCenter: parent.verticalCenter; color: swBox.isOn ? ArawatoStyle.inkOnAccent : "transparent"; border.width: 1; border.color: swBox.isOn ? ArawatoStyle.inkOnAccent : ArawatoStyle.mute }
                    Text { text: swBox.isOn ? "ON" : "OFF"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: swBox.isOn ? ArawatoStyle.inkOnAccent : ArawatoStyle.mute }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.commit(!swBox.isOn) }
            }

            Row {
                visible: root.option.type === "level"
                spacing: 4
                Rectangle {
                    width: 22; height: 24; color: minusMa.pressed ? ArawatoStyle.crimson : ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.dim
                    Text { anchors.centerIn: parent; text: "-"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; color: minusMa.pressed ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone }
                    MouseArea { id: minusMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.stepLevel(-1) }
                }
                Rectangle {
                    id: lvlTrack
                    width: 96; height: 24; color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.dim
                    Row {
                        anchors.centerIn: parent; spacing: 2
                        Repeater {
                            model: 10
                            delegate: Rectangle { required property int index; width: 6; height: 14; color: (index / 10) < root.levelRatio ? ArawatoStyle.crimson : ArawatoStyle.graphite }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onPressed: mouse => root.setRatio(mouse.x / Math.max(1, lvlTrack.width))
                        onPositionChanged: mouse => { if (pressed) root.setRatio(mouse.x / Math.max(1, lvlTrack.width)) }
                    }
                }
                Rectangle {
                    width: 58; height: 24; color: ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.crimsonDim
                    Text { anchors.centerIn: parent; text: root.formatLevel(Number(root.rawValue ?? 0)); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: ArawatoStyle.bone }
                }
                Rectangle {
                    width: 22; height: 24; color: plusMa.pressed ? ArawatoStyle.crimson : ArawatoStyle.carbon; border.width: 1; border.color: ArawatoStyle.dim
                    Text { anchors.centerIn: parent; text: "+"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; color: plusMa.pressed ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone }
                    MouseArea { id: plusMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.stepLevel(1) }
                }
            }

            Rectangle {
                visible: root.option.type === "text"
                implicitWidth: 184; implicitHeight: 24; color: ArawatoStyle.carbon; border.width: 1; border.color: txtInput.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
                TextInput {
                    id: txtInput
                    anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; verticalAlignment: TextInput.AlignVCenter
                    font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: ArawatoStyle.bone; selectByMouse: true
                    text: String(root.rawValue ?? "")
                    onEditingFinished: root.commit(text.trim())
                    Text { visible: !txtInput.text && !txtInput.activeFocus; anchors.verticalCenter: parent.verticalCenter; text: String(root.option.placeholder ?? ""); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: ArawatoStyle.mute }
                }
            }

            Rectangle {
                visible: root.option.type === "action"
                implicitWidth: actTxt.implicitWidth + 18; implicitHeight: 24
                color: actMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
                border.width: 1; border.color: ArawatoStyle.crimson
                Text { id: actTxt; anchors.centerIn: parent; text: "[" + (root.option.button ?? "EXEC") + "]"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: actMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone }
                MouseArea { id: actMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.host.act(root.option.act) }
            }
        }

        Flow {
            visible: root.option.type === "choice"
            Layout.fillWidth: true; spacing: 5
            Repeater {
                model: root.option.type === "choice" ? root.resolvedOptions : []
                delegate: Rectangle {
                    id: chChip
                    required property var modelData
                    required property int index
                    readonly property bool selected: String(root.rawValue) === String(modelData.value)
                    implicitWidth: chLbl.implicitWidth + 14; implicitHeight: 22
                    color: selected ? ArawatoStyle.crimson : (chMa.containsMouse ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon)
                    border.width: 1; border.color: selected ? ArawatoStyle.crimson : ArawatoStyle.dim
                    Text { id: chLbl; anchors.centerIn: parent; text: (chChip.selected ? "▸ " : "") + Translation.tr(chChip.modelData.label).toUpperCase(); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: chChip.selected; color: chChip.selected ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone }
                    MouseArea { id: chMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.commit(chChip.modelData.value) }
                }
            }
        }

        Flow {
            visible: root.option.type === "list"
            Layout.fillWidth: true; spacing: 5
            Repeater {
                model: root.option.type === "list" ? root.resolvedOptions : []
                delegate: Rectangle {
                    id: lstChip
                    required property var modelData
                    readonly property var currentList: Array.isArray(root.rawValue) ? root.rawValue : []
                    readonly property bool activeItem: currentList.includes(modelData.value)
                    implicitWidth: lstLbl.implicitWidth + 14; implicitHeight: 22
                    color: activeItem ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon
                    border.width: 1; border.color: activeItem ? ArawatoStyle.crimson : ArawatoStyle.dim
                    Text { id: lstLbl; anchors.centerIn: parent; text: (lstChip.activeItem ? "■ " : "□ ") + lstChip.modelData.label; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: lstChip.activeItem ? ArawatoStyle.bone : ArawatoStyle.mute }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const next = lstChip.currentList.slice()
                            const idx = next.indexOf(lstChip.modelData.value)
                            if (idx >= 0) next.splice(idx, 1)
                            else next.push(lstChip.modelData.value)
                            root.commit(next)
                        }
                    }
                }
            }
        }
    }
}

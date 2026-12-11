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
    readonly property var rawValue: { Config.revision; return root.isBase ? root.host.plain(Config.getNestedValue(root.option.key, root.option.fallback)) : root.host.plain(Config.getNestedValue("arawato." + root.option.key, root.defaultValue)) }
    readonly property bool changed: root.option.type !== "action" && root.defaultValue !== undefined && JSON.stringify(root.rawValue) !== JSON.stringify(root.defaultValue)
    readonly property real levelRatio: {
        if (root.option.type !== "level") return 0
        const minV = Number(root.option.from ?? 0)
        const maxV = Number(root.option.to ?? 100)
        if (maxV <= minV) return 0
        return Math.max(0, Math.min(1, (Number(root.rawValue ?? minV) - minV) / (maxV - minV)))
    }
    function commit(val: var): void { if (root.isBase) Config.setNestedValue(root.option.key, val); else Config.setNestedValue("arawato." + root.option.key, val) }
    function formatLevel(v: real): string {
        const u = root.option.unit ?? ""
        if (u === "percent") return Math.round(v * 100) + "%"
        if (u === "px") return Math.round(v) + "PX"
        if (u === "ms") return Math.round(v) + "MS"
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
    Layout.fillWidth: true
    implicitHeight: mainCol.implicitHeight + 16
    radius: 0
    color: rowHover.containsMouse ? ArawatoStyle.hudCardHover : ArawatoStyle.hudCard
    border.width: 1
    border.color: root.changed ? ArawatoStyle.hudSand : ArawatoStyle.hudLine
    Rectangle { width: 3; anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left; color: root.changed ? ArawatoStyle.crimson : ArawatoStyle.hudLine }
    MouseArea { id: rowHover; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
    ColumnLayout {
        id: mainCol; anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; anchors.leftMargin: 13; anchors.rightMargin: 10; spacing: 8
        RowLayout {
            Layout.fillWidth: true; spacing: 8
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                RowLayout {
                    spacing: 6
                    Rectangle { visible: root.changed; implicitWidth: modTag.implicitWidth + 8; implicitHeight: 16; color: ArawatoStyle.crimson; Text { id: modTag; anchors.centerIn: parent; text: "MOD"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true; color: ArawatoStyle.hudSandBright } }
                    Text { Layout.fillWidth: true; text: Translation.tr(root.option.label); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; font.bold: root.changed; color: ArawatoStyle.hudSandBright; elide: Text.ElideRight }
                }
                Text { visible: (root.option.note ?? "").length > 0; Layout.fillWidth: true; text: Translation.tr(root.option.note ?? ""); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: ArawatoStyle.hudMute; wrapMode: Text.WordWrap }
            }
            Rectangle {
                visible: root.changed; implicitWidth: rstLabel.implicitWidth + 10; implicitHeight: 22; color: rstMouse.containsMouse ? ArawatoStyle.hudSand : ArawatoStyle.hudBg; border.width: 1; border.color: ArawatoStyle.hudSand
                Text { id: rstLabel; anchors.centerIn: parent; text: "RST"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: rstMouse.containsMouse ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudSand }
                MouseArea { id: rstMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.commit(root.defaultValue) }
            }
            Rectangle {
                visible: root.option.type === "switch"; readonly property bool isOn: root.rawValue === true; implicitWidth: 82; implicitHeight: 24; color: isOn ? ArawatoStyle.hudSand : ArawatoStyle.hudBg; border.width: 1; border.color: ArawatoStyle.hudSand
                Row {
                    anchors.centerIn: parent; spacing: 6
                    Rectangle { width: 8; height: 8; anchors.verticalCenter: parent.verticalCenter; color: parent.parent.isOn ? ArawatoStyle.crimson : "transparent"; border.width: 1; border.color: parent.parent.isOn ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudMute }
                    Text { text: parent.parent.isOn ? "ACTIVE" : "OFF"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: parent.parent.isOn ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudMute }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.commit(!parent.isOn) }
            }
            Row {
                visible: root.option.type === "level"; spacing: 4
                Rectangle { width: 22; height: 24; color: minusMa.pressed ? ArawatoStyle.hudSand : ArawatoStyle.hudOnAccent; border.width: 1; border.color: ArawatoStyle.hudLine; Text { anchors.centerIn: parent; text: "-"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; color: minusMa.pressed ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudSand } MouseArea { id: minusMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.stepLevel(-1) } }
                Rectangle {
                    width: 96; height: 24; color: ArawatoStyle.hudBg; border.width: 1; border.color: ArawatoStyle.hudLine
                    Row {
                        anchors.centerIn: parent; spacing: 2
                        Repeater {
                            model: 10
                            delegate: Rectangle { required property int index; width: 6; height: 14; color: (index / 10) < root.levelRatio ? ArawatoStyle.hudSand : ArawatoStyle.hudCard }
                        }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mouse => root.setRatio(mouse.x / Math.max(1, width)) }
                }
                Rectangle { width: 58; height: 24; color: ArawatoStyle.hudOnAccent; border.width: 1; border.color: ArawatoStyle.hudSand; Text { anchors.centerIn: parent; text: root.formatLevel(Number(root.rawValue ?? 0)); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: ArawatoStyle.hudSandBright } }
                Rectangle { width: 22; height: 24; color: plusMa.pressed ? ArawatoStyle.hudSand : ArawatoStyle.hudOnAccent; border.width: 1; border.color: ArawatoStyle.hudLine; Text { anchors.centerIn: parent; text: "+"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; color: plusMa.pressed ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudSand } MouseArea { id: plusMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.stepLevel(1) } }
            }
            Rectangle {
                visible: root.option.type === "text"; implicitWidth: 164; implicitHeight: 24; color: ArawatoStyle.hudBg; border.width: 1; border.color: txtInput.activeFocus ? ArawatoStyle.hudSandBright : ArawatoStyle.hudLine
                TextInput { id: txtInput; anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; verticalAlignment: TextInput.AlignVCenter; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: ArawatoStyle.hudSandBright; selectByMouse: true; text: String(root.rawValue ?? ""); onEditingFinished: root.commit(text.trim()) }
            }
            Item {
                visible: root.option.type === "action"; implicitWidth: actTxt.implicitWidth + 22; implicitHeight: 26
                HudFrame { anchors.fill: parent; cut: 5; fillColor: actMa.containsMouse ? ArawatoStyle.hudSand : ArawatoStyle.hudOnAccent; borderColor: ArawatoStyle.hudSand; doubleLine: true; innerBorderColor: ArawatoStyle.hudLine }
                Text { id: actTxt; anchors.centerIn: parent; text: root.option.button ?? "EXEC"; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: true; color: actMa.containsMouse ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudSandBright }
                MouseArea { id: actMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.host.act(root.option.act) }
            }
        }
        Flow {
            visible: root.option.type === "choice"; Layout.fillWidth: true; spacing: 6
            Repeater {
                model: root.option.type === "choice" ? (root.option.options ?? []) : []
                delegate: Rectangle {
                    id: chChip; required property var modelData; required property int index; readonly property bool selected: String(root.rawValue) === String(modelData.value)
                    implicitWidth: chLbl.implicitWidth + 14; implicitHeight: 22; color: selected ? ArawatoStyle.hudSand : chMa.containsMouse ? ArawatoStyle.hudCardHover : ArawatoStyle.hudBg; border.width: 1; border.color: selected ? ArawatoStyle.hudSandBright : ArawatoStyle.hudLine
                    Text { id: chLbl; anchors.centerIn: parent; text: (chChip.selected ? "▸ " : "0" + (chChip.index + 1) + " ") + Translation.tr(chChip.modelData.label).toUpperCase(); font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; font.bold: chChip.selected; color: chChip.selected ? ArawatoStyle.hudOnAccent : ArawatoStyle.hudMute }
                    MouseArea { id: chMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.commit(chChip.modelData.value) }
                }
            }
        }
        Flow {
            visible: root.option.type === "list"; Layout.fillWidth: true; spacing: 6
            Repeater {
                model: root.option.type === "list" ? (root.option.options ?? []) : []
                delegate: Rectangle {
                    id: lstChip; required property var modelData; readonly property var currentList: Array.isArray(root.rawValue) ? root.rawValue : []; readonly property bool activeItem: currentList.includes(modelData.value)
                    implicitWidth: lstLbl.implicitWidth + 14; implicitHeight: 22; color: activeItem ? ArawatoStyle.hudCardHover : ArawatoStyle.hudBg; border.width: 1; border.color: activeItem ? ArawatoStyle.hudSand : ArawatoStyle.hudLine
                    Text { id: lstLbl; anchors.centerIn: parent; text: (lstChip.activeItem ? "■ " : "□ ") + lstChip.modelData.label; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; color: lstChip.activeItem ? ArawatoStyle.hudSandBright : ArawatoStyle.hudMute }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { const next = lstChip.currentList.slice(); const idx = next.indexOf(lstChip.modelData.value); if (idx >= 0) next.splice(idx, 1); else next.push(lstChip.modelData.value); root.commit(next) } }
                }
            }
        }
    }
}


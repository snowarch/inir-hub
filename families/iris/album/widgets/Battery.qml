import QtQuick
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.widgets

Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        readonly property var devices: page.face.devices
        readonly property bool alone: page.devices.length === 1
        function tint(device: var): color { return device.low && !device.charging ? page.face.danger : sheet.spark }
        FaceBlank { visible: page.devices.length === 0; face: page.face; width: parent.width; anchors.verticalCenter: parent.verticalCenter; glyph: "power"; glyphFill: true; tint: sheet.spark; title: Translation.tr("On power"); detail: page.face.small ? "" : Translation.tr("Devices you pair show up here") }
        component Charge: Ring {
            id: charge
            required property var device
            value: charge.device.level
            tint: page.tint(charge.device)
            stroke: Math.max(3, Math.round(charge.width * 0.11))
            MaterialSymbol { anchors.centerIn: parent; text: charge.device.charging ? "bolt" : charge.device.glyph; fill: 1; iconSize: Math.round(charge.width * 0.38); color: sheet.ink }
        }
        Loader {
            active: page.alone
            anchors.fill: parent
            sourceComponent: Item {
                Charge { id: one; device: page.devices[0]; width: page.face.large ? page.face.dp(210) : page.face.small ? page.face.dp(84) : page.height; height: width }
                Figure { visible: !page.face.medium; face: page.face; anchors.right: parent.right; y: -page.face.dp(4); text: Math.round(page.devices[0].level * 100); size: page.face.small ? 30 : 56; tone: sheet.ink }
                Figure { visible: page.face.medium; face: page.face; x: one.width + page.face.dp(22); text: Math.round(page.devices[0].level * 100) + "%"; size: 62; tone: sheet.ink }
                Foot { leaf: sheet; x: page.face.medium ? one.width + page.face.dp(24) : 0; width: parent.width - x; y: parent.height - height; title: page.devices[0].name; detail: page.devices[0].charging ? Translation.tr("Charging") : Translation.tr("On battery") }
            }
        }
        Grid {
            visible: page.devices.length > 1
            columns: page.face.medium ? page.devices.length : page.face.small ? 2 : 1
            columnSpacing: page.face.dp(14)
            rowSpacing: page.face.dp(14)
            Repeater {
                model: page.devices.length > 1 ? page.devices : []
                Item {
                    id: cell
                    required property var modelData
                    readonly property real ring: page.face.small ? Math.floor((page.width - page.face.dp(14)) / 2) : page.face.medium ? Math.min(page.face.dp(76), Math.floor((page.width - page.face.dp(14) * (page.devices.length - 1)) / page.devices.length)) : page.face.dp(52)
                    width: page.face.large ? page.width : page.face.medium ? Math.floor((page.width - page.face.dp(14) * (page.devices.length - 1)) / page.devices.length) : cell.ring
                    height: cell.ring + (page.face.medium ? label.height + page.face.dp(10) : 0)
                    Charge { device: cell.modelData; width: cell.ring; height: width; x: page.face.medium ? Math.round((cell.width - width) / 2) : 0 }
                    FaceText { id: label; visible: page.face.medium; face: page.face; y: cell.ring + page.face.dp(10); width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Math.round(cell.modelData.level * 100) + "%"; size: 17; weight: Font.Bold; color: sheet.ink }
                    Foot { visible: page.face.large; leaf: sheet; x: cell.ring + page.face.dp(14); width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; title: cell.modelData.name; detail: Math.round(cell.modelData.level * 100) + "%" }
                }
            }
        }
    }
}

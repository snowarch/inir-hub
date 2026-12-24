import QtQuick
import qs.services
import qs.modules.common.functions
import qs.modules.iris.widgets

// The machine as rings, one inside the other: the reading that leads is the outer one and the figure beside them.
Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        readonly property var all: page.face.leadEntry ? [page.face.leadEntry].concat(page.face.rest) : []
        readonly property var ringed: page.all.slice(0, 3)
        readonly property real stroke: page.face.dp(page.face.small ? 9 : page.face.medium ? 13 : 16)
        function tint(index: int, key: string): color {
            return page.face.level(key) >= 0.85 ? page.face.danger : [sheet.spark, ColorUtils.mix(sheet.spark2, sheet.ink, 0.45), sheet.ink][index] ?? sheet.ink3 // iris-literal: where a reading asks for attention
        }
        Item {
            id: rings
            width: page.face.small ? page.face.dp(84) : page.face.medium ? page.height : page.face.dp(168)
            height: width
            Repeater {
                model: page.ringed
                Ring {
                    required property var modelData
                    required property int index
                    anchors.fill: parent
                    anchors.margins: index * (page.stroke + page.face.dp(3))
                    stroke: page.stroke
                    value: page.face.level(modelData.key)
                    tint: page.tint(index, modelData.key)
                }
            }
        }
        FaceText { visible: page.all.length === 0; anchors.centerIn: parent; face: page.face; text: Translation.tr("Choose what to watch"); size: 12.5; color: sheet.ink3 }
        Foot {
            visible: page.face.small && page.all.length > 0
            leaf: sheet
            width: parent.width
            y: page.height - height
            title: page.face.leadEntry ? page.face.name(page.face.leadEntry) : ""
            detail: page.face.rest.slice(0, 1).map(entry => page.face.short(entry) + " " + page.face.figure(entry.key) + page.face.unit(entry.key)).join("")
        }
        Column {
            visible: page.face.small && page.all.length > 0
            anchors.right: parent.right
            y: -page.face.dp(4)
            Figure { anchors.right: parent.right; face: page.face; rolls: false; text: page.face.figure(page.face.leadEntry?.key ?? "cpu"); size: 30; tone: sheet.ink }
            FaceText { anchors.right: parent.right; face: page.face; text: page.face.unit(page.face.leadEntry?.key ?? "cpu"); size: 13; weight: Font.DemiBold; color: sheet.ink2 }
        }
        Column {
            visible: !page.face.small
            x: page.face.medium ? rings.width + page.face.dp(24) : 0
            y: page.face.medium ? Math.round((page.height - height) / 2) : page.height - height
            width: page.width - x
            spacing: page.face.dp(page.face.medium ? 6 : 10)
            Repeater {
                model: page.face.small ? [] : page.all.slice(0, 5)
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: parent.width
                    height: page.face.dp(20)
                    Rectangle { id: dot; width: page.face.dp(8); height: width; radius: width / 2; anchors.verticalCenter: parent.verticalCenter; color: row.index < 3 ? page.tint(row.index, row.modelData.key) : sheet.key }
                    FaceText { face: page.face; x: dot.width + page.face.dp(10); width: parent.width - x - value.width - page.face.dp(8); anchors.verticalCenter: parent.verticalCenter; text: page.face.large ? page.face.name(row.modelData) : page.face.short(row.modelData); size: 13.5; weight: Font.DemiBold; color: sheet.ink2 }
                    FaceText { id: value; face: page.face; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: page.face.figure(row.modelData.key) + " " + page.face.unit(row.modelData.key); size: 15; weight: Font.Bold; font.features: ({ "tnum": 1 }); color: page.face.level(row.modelData.key) >= 0.85 ? page.face.danger : sheet.ink }
                }
            }
        }
        Column {
            visible: page.face.large && page.all.length > 0
            anchors.right: parent.right
            y: page.face.dp(4)
            Figure { anchors.right: parent.right; face: page.face; rolls: false; text: page.face.figure(page.face.leadEntry?.key ?? "cpu") + page.face.unit(page.face.leadEntry?.key ?? "cpu"); size: 48; tone: sheet.ink }
            FaceText { anchors.right: parent.right; face: page.face; text: page.face.leadEntry ? page.face.name(page.face.leadEntry) : ""; size: 13.5; weight: Font.DemiBold; color: sheet.ink2 }
        }
    }
}

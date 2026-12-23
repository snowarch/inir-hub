import QtQuick
import qs.services
import qs.modules.iris.widgets

// How long the machine has been on, and the hours of today it was.
Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        Row {
            id: lead
            x: -page.face.dp(2)
            y: -page.face.dp(6)
            spacing: page.face.dp(7)
            Repeater {
                model: page.face.parts
                Row {
                    id: part
                    required property var modelData
                    spacing: page.face.dp(2)
                    Figure { id: figure; face: page.face; text: part.modelData.value; size: page.face.small ? 44 : page.face.medium ? 56 : 76; tone: sheet.ink }
                    FaceText { face: page.face; anchors.baseline: figure.baseline; text: part.modelData.unit; size: page.face.small ? 15 : 19; weight: Font.Bold; color: sheet.spark }
                }
            }
        }
        Pills {
            leaf: sheet
            width: parent.width
            y: lead.height + page.face.dp(4)
            height: foot.y - y - page.face.dp(12)
            hour: page.face.now.getHours()
            levels: Array.from({ length: 24 }, (_, hour) => hour / 24 + 1 / 24 > page.face.bootAt && hour / 24 <= page.face.nowAt ? 1 : 0)
        }
        Foot {
            id: foot
            leaf: sheet
            width: parent.width
            y: page.height - height
            title: Translation.tr("Uptime")
            detail: page.face.widget.showSince ? (page.face.sinceYesterday ? page.face.bootDay + " " : Translation.tr("Since") + " ") + IrisFaceData.clockText(page.face.boot) : ""
        }
    }
}

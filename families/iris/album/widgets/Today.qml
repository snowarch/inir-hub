import QtQuick
import qs.services
import qs.modules.iris.widgets

Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        FaceText { id: name; face: page.face; visible: page.face.widget.showWeekday; width: lead.width; text: page.face.weekday; size: 15; weight: Font.Bold; color: sheet.spark }
        Figure {
            id: figure
            face: page.face
            x: -page.face.dp(3)
            y: page.face.large ? name.height - page.face.dp(8) : name.height - page.face.dp(9)
            text: page.face.today.getDate()
            size: page.face.large ? 92 : 78
            tone: sheet.ink
        }
        Item { id: lead; width: page.face.medium ? Math.round(page.width * 0.4) : page.width; height: page.height }
        Foot {
            leaf: sheet
            width: page.face.large ? Math.round(page.width * 0.5) : lead.width
            x: page.face.large ? page.width - width : 0
            y: page.face.large ? figure.y + figure.height - height - page.face.dp(12) : page.height - height
            trailing: page.face.large
            title: page.face.month
            detail: page.face.widget.showOrdinal ? Translation.tr("Week") + " " + page.face.week + (page.face.small ? "" : " · " + Translation.tr("Day") + " " + page.face.dayOfYear) : ""
        }
        Month {
            visible: !page.face.small
            leaf: sheet
            today: page.face.today
            size: page.face.large ? 14 : 11
            x: page.face.medium ? page.width - width : 0
            width: page.face.medium ? Math.round(page.width * 0.54) : page.width
            y: page.face.medium ? 0 : figure.y + figure.height + page.face.dp(4)
            height: page.height - y
        }
    }
}

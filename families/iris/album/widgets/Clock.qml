import QtQuick
import qs.services
import qs.modules.iris.widgets

Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        readonly property var parts: IrisFaceData.clockParts(page.face.timeText)

        // The dial is the widget; beside it, on a wide one, the day.
        Dial {
            id: dial
            visible: page.face.analog
            leaf: sheet
            time: page.face.now
            seconds: page.face.seconds
            readonly property real side: page.face.large ? page.height - week.height - page.face.dp(18) : page.height
            width: page.face.small ? page.width : dial.side
            height: width
            x: page.face.large ? Math.round((page.width - width) / 2) : 0
        }
        Column {
            visible: page.face.analog && page.face.medium
            x: dial.width + page.face.dp(24)
            width: page.width - x
            anchors.verticalCenter: parent.verticalCenter
            FaceText { face: page.face; width: parent.width; text: page.face.weekday; size: 15; weight: Font.Bold; color: sheet.spark }
            Figure { face: page.face; text: page.face.now.getDate(); size: 68; tone: sheet.ink }
            FaceText { face: page.face; width: parent.width; text: IrisFaceData.capitalized(Translation.locale.standaloneMonthName(page.face.now.getMonth())); size: 14; weight: Font.DemiBold; color: sheet.ink2 }
        }

        // In figures: small, the hours over the minutes; wider, one line across.
        Column {
            visible: !page.face.analog && !page.face.medium
            y: -page.face.dp(page.face.small ? 8 : 14)
            spacing: -page.face.dp(page.face.small ? 20 : 34)
            Figure { face: page.face; text: String(page.parts.hours).padStart(2, "0"); size: page.face.small ? 74 : 138; tone: sheet.ink }
            Figure { face: page.face; text: page.parts.minutes; size: page.face.small ? 74 : 138; tone: sheet.spark }
        }
        Foot {
            visible: !page.face.analog && page.face.small
            leaf: sheet
            trailing: true
            size: 13
            anchors.right: parent.right
            width: page.face.dp(44)
            title: Translation.locale.toString(page.face.now, "ddd").replace(/\./g, "")
            detail: page.parts.period.length > 0 ? page.parts.period : page.face.now.getDate()
        }
        FaceText { id: name; visible: !page.face.analog && page.face.medium; face: page.face; width: parent.width; text: page.face.weekday; size: 14.5; weight: Font.DemiBold; color: sheet.ink }
        FaceText { visible: name.visible; face: page.face; anchors.right: parent.right; text: page.face.longDate; size: 13; color: sheet.ink2 }
        Figure {
            visible: name.visible
            face: page.face
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: page.face.week ? -page.face.dp(4) : page.face.dp(12)
            text: page.face.timeText
            size: 74
            tone: sheet.ink
        }
        Week {
            id: week
            leaf: sheet
            today: page.face.now
            visible: page.face.week && (page.face.large || page.face.medium && !page.face.analog)
            width: parent.width
            anchors.bottom: parent.bottom
        }
    }
}

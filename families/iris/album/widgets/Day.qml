import QtQuick
import qs.services
import qs.modules.iris.widgets

Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        readonly property real night: 1 - (page.face.sunset - page.face.sunrise)
        readonly property real share: page.face.daytime ? (page.face.fraction - page.face.sunrise) / Math.max(0.01, page.face.sunset - page.face.sunrise)
            : ((page.face.fraction - page.face.sunset + 1) % 1) / Math.max(0.01, page.night)
        readonly property int until: Math.max(0, Math.round((page.face.daytime ? page.face.sunset - page.face.fraction : (page.face.sunrise - page.face.fraction + 1) % 1) * 1440))
        Sun {
            id: sun
            leaf: sheet
            share: page.share
            day: page.face.daytime
            width: page.face.medium ? Math.round(page.width * 0.5) : page.width
            height: page.face.medium ? page.height - page.face.dp(6) : page.face.large ? Math.round(page.height * 0.56) : page.height - foot.height - page.face.dp(12)
            x: page.face.medium ? page.width - width : 0
        }
        Figure {
            visible: page.face.small
            face: page.face
            anchors.horizontalCenter: sun.horizontalCenter
            y: sun.height - height + page.face.dp(4)
            text: page.face.figureParts.main
            size: 27
            tone: sheet.ink
        }
        Column {
            visible: !page.face.small
            y: page.face.large ? sun.height + page.face.dp(20) : 0
            FaceText { face: page.face; text: page.face.figureName; size: 14.5; weight: Font.Bold; color: sheet.spark }
            Row {
                spacing: page.face.dp(5)
                Figure { id: big; face: page.face; text: page.face.figureParts.main; size: page.face.large ? 58 : 46; tone: sheet.ink }
                FaceText { face: page.face; anchors.baseline: big.baseline; text: page.face.figureParts.suffix; size: 16; weight: Font.DemiBold; color: sheet.ink2 }
            }
            FaceText { face: page.face; visible: page.face.sunKnown; text: Translation.tr("in %1").arg(page.face.span(page.until)); size: 13; color: sheet.ink2 }
        }
        Foot {
            id: foot
            leaf: sheet
            width: page.face.medium ? Math.round(page.width * 0.46) : page.width
            y: page.height - height
            title: page.face.small ? page.face.figureName : page.face.other.name + " " + page.face.other.time
            detail: page.face.small && page.face.sunKnown ? Translation.tr("in %1").arg(page.face.span(page.until)) : ""
        }
    }
}

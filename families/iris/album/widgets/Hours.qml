import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.pieces
import qs.modules.iris.widgets
import qs.modules.iris.album.kit

// Screen time: the hours of the day by how much of each was spent here, and what they went to.
Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        readonly property real hours: Math.floor(page.face.total / 3600)
        Row {
            id: lead
            visible: page.face.on
            x: -page.face.dp(2)
            y: -page.face.dp(6)
            spacing: page.face.dp(7)
            Repeater {
                model: page.hours > 0 ? [[page.hours, Translation.tr("h")], [Math.floor(page.face.total % 3600 / 60), Translation.tr("min")]] : [[Math.floor(page.face.total / 60), Translation.tr("min")]]
                Row {
                    id: part
                    required property var modelData
                    spacing: page.face.dp(2)
                    Figure { id: figure; face: page.face; text: part.modelData[0]; size: page.face.small ? 44 : page.face.medium ? 52 : 72; tone: sheet.ink }
                    FaceText { face: page.face; anchors.baseline: figure.baseline; text: part.modelData[1]; size: page.face.small ? 15 : 18; weight: Font.Bold; color: sheet.spark }
                }
            }
        }
        Pills {
            id: bars
            visible: page.face.on
            leaf: sheet
            width: page.face.medium ? Math.round(page.width * 0.56) : page.width
            y: lead.height + page.face.dp(4)
            height: (page.face.large ? Math.round(page.height * 0.52) : foot.y) - y - page.face.dp(12)
            hour: page.face.hourNow
            levels: page.face.hourly.map(seconds => seconds / page.face.hourPeak)
        }
        Foot {
            id: foot
            visible: !page.face.large
            leaf: sheet
            width: page.face.medium ? bars.width : parent.width
            y: page.height - height
            title: Translation.tr("Screen Time")
            detail: !page.face.on ? "" : page.face.idle ? Translation.tr("Nothing yet today") : page.face.small && page.face.topApps.length > 0 ? String(page.face.topApps[0].name ?? "") : Translation.tr("Today")
        }
        AlbumButton { visible: !page.face.on; text: Translation.tr("Turn on"); lead: true; onClicked: Config.setNestedValue("screenTime.enable", true) }
        Column {
            visible: page.face.on && !page.face.small
            x: page.face.medium ? page.width - width : 0
            width: page.face.medium ? Math.round(page.width * 0.36) : page.width
            y: page.face.medium ? 0 : page.height - height
            spacing: page.face.dp(12)
            Repeater {
                model: page.face.small ? [] : page.face.apps.slice(0, page.face.large ? 4 : 3)
                Item {
                    id: app
                    required property var modelData
                    width: parent.width
                    height: page.face.dp(34)
                    SmartAppIcon { id: icon; implicitSize: page.face.dp(30); anchors.verticalCenter: parent.verticalCenter; icon: IrisPieces.appIcon(String(app.modelData.originalId ?? app.modelData.id ?? "")) }
                    Foot { leaf: sheet; size: 13; x: icon.width + page.face.dp(10); width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; title: String(app.modelData.name ?? ""); detail: page.face.duration(Number(app.modelData.seconds ?? app.modelData.totalSeconds ?? 0)) }
                }
            }
        }
    }
}

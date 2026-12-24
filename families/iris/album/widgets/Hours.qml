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
        Head {
            id: head
            leaf: sheet
            width: page.face.medium && !page.face.idle ? bars.width : page.width
            title: Translation.tr("Screen Time")
            state: !page.face.on ? "" : page.face.small ? "" : page.face.idle ? Translation.tr("Nothing yet today") : Translation.tr("Today")
        }
        Spans {
            id: lead
            visible: page.face.on
            leaf: sheet
            y: head.height + page.face.dp(page.face.large ? 8 : 2)
            size: page.face.small ? (page.hours > 9 ? 34 : 40) : page.face.medium ? 46 : 68
            parts: page.hours > 0 ? [{ value: page.hours, unit: Translation.tr("h") }, { value: Math.floor(page.face.total % 3600 / 60), unit: Translation.tr("min") }] : [{ value: Math.floor(page.face.total / 60), unit: Translation.tr("min") }]
        }
        Pills {
            id: bars
            visible: page.face.on
            leaf: sheet
            width: page.face.medium && !page.face.idle ? Math.round(page.width * 0.56) : page.width
            y: lead.y + lead.height + page.face.dp(page.face.large ? 12 : 6)
            height: (page.face.large && !page.face.idle ? Math.round(page.height * 0.52) : page.height) - y
            hour: page.face.hourNow
            levels: page.face.hourly.map(seconds => seconds / page.face.hourPeak)
        }
        AlbumButton { visible: !page.face.on; y: page.height - height; text: Translation.tr("Turn on"); lead: true; onClicked: Config.setNestedValue("screenTime.enable", true) }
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

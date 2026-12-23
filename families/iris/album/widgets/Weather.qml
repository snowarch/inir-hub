import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.widgets

Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        FaceBlank {
            visible: !page.face.ready
            face: page.face
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            glyph: "cloud_off"
            tint: sheet.spark
            title: Weather.enabled ? Translation.tr("Set up weather") : Translation.tr("Weather is off")
            detail: page.face.small ? "" : Translation.tr("Enable weather in Settings to see your forecast.")
        }
        Figure {
            id: figure
            visible: page.face.ready
            face: page.face
            y: -page.face.dp(10)
            x: -page.face.dp(2)
            text: page.face.figure + "°"
            size: page.face.large ? 84 : page.face.small ? 54 : 62
            tone: sheet.ink
        }
        MaterialSymbol {
            id: sky
            visible: page.face.ready
            x: page.face.small ? page.width - width : figure.width + page.face.dp(10)
            y: page.face.small ? page.face.dp(2) : Math.round(figure.y + (figure.height - height) / 2)
            text: page.face.glyph
            fill: 1
            iconSize: page.face.px(page.face.small ? 34 : 44)
            color: ["clear_day", "partly_cloudy_day"].includes(page.face.glyph) ? sheet.spark : sheet.ink
        }
        Foot {
            id: foot
            visible: page.face.ready
            leaf: sheet
            trailing: !page.face.small
            width: page.face.small ? page.width : page.width - x
            x: page.face.small ? 0 : sky.x + sky.width + page.face.dp(10)
            y: page.face.small ? page.height - height : page.face.dp(4)
            title: page.face.small && page.face.city.length > 0 ? page.face.city : page.face.condition
            detail: page.face.small ? [page.face.city.length > 0 ? page.face.condition : page.face.range, Weather.rainChance].filter(part => part.length > 0).join(" · ") : [page.face.city, page.face.range].filter(part => part.length > 0).join(" · ")
        }
        Row {
            id: hours
            visible: page.face.ready && !page.face.small
            width: parent.width
            y: page.face.large ? figure.y + figure.height + page.face.dp(6) : page.height - height
            Repeater {
                model: page.face.hours
                Column {
                    id: hour
                    required property var modelData
                    required property int index
                    width: Math.floor(hours.width / Math.max(1, page.face.hours.length))
                    spacing: page.face.dp(4)
                    FaceText { face: page.face; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: hour.index === 0 ? Translation.tr("Now") : String(hour.modelData.label).slice(0, 2); size: 11.5; color: sheet.ink2 }
                    MaterialSymbol { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Icons.getWeatherIcon(hour.modelData.code, Boolean(hour.modelData.isNight)) ?? "cloud"; fill: 1; iconSize: page.face.px(20); color: sheet.ink }
                    FaceText { face: page.face; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: page.face.degrees(hour.modelData.temp); size: 13.5; weight: Font.DemiBold; color: sheet.ink }
                }
            }
        }
        // The days ahead, each its span within the week's.
        Column {
            visible: page.face.ready && page.face.large
            width: parent.width
            y: page.height - height
            spacing: page.face.dp(8)
            Repeater {
                model: page.face.large ? page.face.days.slice(0, 5) : []
                Item {
                    id: day
                    required property var modelData
                    readonly property real week: Math.max(1, page.face.weekHigh - page.face.weekLow)
                    width: parent.width
                    height: page.face.dp(20)
                    FaceText { face: page.face; anchors.verticalCenter: parent.verticalCenter; width: page.face.dp(74); text: IrisFaceData.capitalized(String(day.modelData.dayName ?? "")); size: 13.5; weight: Font.DemiBold; color: sheet.ink }
                    MaterialSymbol { x: page.face.dp(82); anchors.verticalCenter: parent.verticalCenter; text: Icons.getWeatherIcon(day.modelData.code, false) ?? "cloud"; fill: 1; iconSize: page.face.px(19); color: sheet.ink }
                    FaceText { id: low; face: page.face; x: page.face.dp(116); anchors.verticalCenter: parent.verticalCenter; width: page.face.dp(34); horizontalAlignment: Text.AlignRight; text: page.face.degrees(day.modelData.lo); size: 13; color: sheet.ink2 }
                    Rectangle {
                        id: track
                        x: low.x + low.width + page.face.dp(10)
                        width: parent.width - x - page.face.dp(44)
                        height: page.face.dp(6)
                        anchors.verticalCenter: parent.verticalCenter
                        radius: height / 2
                        color: sheet.key
                        Rectangle {
                            x: Math.round(parent.width * (Number(day.modelData.loVal) - page.face.weekLow) / day.week)
                            width: Math.max(height, Math.round(parent.width * (Number(day.modelData.hiVal) - Number(day.modelData.loVal)) / day.week))
                            height: parent.height
                            radius: height / 2
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: sheet.spark2 } GradientStop { position: 1; color: sheet.spark } }
                        }
                    }
                    FaceText { face: page.face; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: page.face.degrees(day.modelData.hi); size: 13; weight: Font.DemiBold; color: sheet.ink }
                }
            }
        }
    }
}

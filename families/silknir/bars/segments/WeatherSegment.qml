pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Weather capsule segment (hidden automatically when !Weather.enabled).
SilkCapsule {
    id: root

    property var barSurface: null

    visible: Weather.enabled
    surfaceId: "weather"
    closedWidth: 108
    openWidth: 276
    openHeight: 192
    bodySource: Qt.resolvedUrl("../../capsules/WeatherBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "partly_cloudy_day"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: SilkStyle.colorBone
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: String(Weather.data?.temp ?? "--°C")
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: SilkStyle.colorSilk
        anchors.verticalCenter: parent.verticalCenter
    }
}

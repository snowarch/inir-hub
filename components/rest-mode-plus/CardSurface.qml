// What the three cards lie on
import QtQuick
import qs.modules.common

Rectangle {
    property real d: 1
    radius: Math.round(FamilyStyle.radiusPlate * d)
    color: FamilyStyle.veilStrong
    border.width: 1
    border.color: FamilyStyle.onMediaFill
}

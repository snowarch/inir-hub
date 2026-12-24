// The time in the soft, round digits of a phone's lock screen
import QtQuick
import qs.services
import qs.modules.common

Text {
    id: time
    property int size: 64
    property real air: 0.035 // between the digits, of their size
    text: DateTime.time
    color: FamilyStyle.onMedia
    font.family: "Google Sans Flex" // comes with iNiR; the one with round corners to turn up
    font.weight: Font.Bold
    font.variableAxes: ({ "ROND": 100, "opsz": 144, "wght": 700, "wdth": 130 })
    font.pixelSize: time.size
    font.letterSpacing: Math.round(time.size * time.air)
    renderType: Text.QtRendering // smooth where a digit's strokes cross
    renderTypeQuality: Text.VeryHighRenderTypeQuality
}

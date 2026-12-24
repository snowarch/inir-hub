// The screen's brightness
import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

SlimSlider {
    id: root
    property var light: null // of the screen it is on
    label: Translation.tr("Brightness")
    less: "brightness_low"
    more: "brightness_high"
    usable: root.light?.ready ?? false
    visible: root.light !== null
    value: root.light?.brightness ?? 0
    onMoved: v => root.light.setBrightness(v)
}

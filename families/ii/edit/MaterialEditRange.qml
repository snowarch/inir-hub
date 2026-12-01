import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// A range of the edit panel: the desktop follows the hand, a few writes a second, and the last one lands on release.
MaterialEditTile {
    id: root

    property real value: 0
    property bool mixed: false
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property string unit: "%"
    property string lowLabel: ""
    signal picked(real value)

    readonly property real shown: slider.pressed ? slider.value : root.value
    valueText: root.mixed && !slider.pressed ? Translation.tr("Mixed")
        : root.lowLabel.length > 0 && root.shown <= root.from ? root.lowLabel
        : Math.round(root.shown) + (root.unit === "%" ? "%" : " " + root.unit)

    StyledSlider {
        id: slider
        Layout.fillWidth: true
        enableSettingsSearch: false
        configuration: StyledSlider.Configuration.S
        stopIndicatorValues: []
        from: root.from
        to: root.to
        stepSize: root.stepSize
        value: root.value
        Accessible.name: root.label
        onMoved: if (!write.running) write.start()
        onPressedChanged: if (!pressed) { write.stop(); root.picked(slider.value) }
    }
    Timer { id: write; interval: 120; onTriggered: root.picked(slider.value) }
}

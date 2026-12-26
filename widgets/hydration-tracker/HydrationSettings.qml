pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import QtQuick.Controls
import qs.modules.common.functions
import qs.modules.common
import qs.modules.common.widgets

ColumnLayout {
    id: form
    required property var controller
    readonly property var c: form.controller
    spacing: c.px(7)
    component Stepper: RowLayout {
        id: stepper
        required property string caption
        required property string key
        required property int current
        required property int step
        required property int minimum
        required property int maximum
        property bool hour: false
        Layout.fillWidth: true
        spacing: form.c.px(6)
        StyledText {
            Layout.fillWidth: true
            text: stepper.caption
            elide: Text.ElideRight
            color: form.c.ink
            font.family: form.c.widgetBodyFamily
            font.pixelSize: form.c.px(11)
        }
        HydrationButton {
            label: Translation.tr("Decrease %1").arg(stepper.caption)
            glyph: "remove"; compact: true; buttonWidth: 26
            scaleFactor: form.c.scaleFactor
            ink: form.c.ink; accent: form.c.waterInk; backdrop: form.c.accentBackdrop
            enabled: form.c.interactable && stepper.current > stepper.minimum
            onClicked: form.c.adjust(stepper.key, stepper.current, -stepper.step, stepper.minimum, stepper.maximum)
        }
        TextField {
            id: amountField
            visible: stepper.key === "customMl"
            Layout.preferredWidth: form.c.px(58)
            Layout.preferredHeight: form.c.px(26)
            color: form.c.ink
            font.family: form.c.widgetNumbersFamily
            font.pixelSize: form.c.px(11)
            horizontalAlignment: TextInput.AlignHCenter
            text: String(stepper.current)
            selectByMouse: true
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 1; top: 1000 }
            Accessible.name: stepper.caption + " (ml)"
            background: Rectangle {
                radius: form.c.px(Appearance.rounding.small)
                color: ColorUtils.applyAlpha(form.c.ink, 0.1)
                border.width: amountField.activeFocus ? 2 : 1
                border.color: amountField.acceptableInput ? form.c.waterInk : form.c.lowInk
            }
            onEditingFinished: {
                form.c.setCustomAmount(text)
                text = Qt.binding(() => String(stepper.current))
            }
        }
        Text {
            visible: stepper.key !== "customMl"
            Layout.preferredWidth: form.c.px(58)
            horizontalAlignment: Text.AlignHCenter
            text: stepper.hour ? form.c.hourText(stepper.current) : stepper.current + " ml"
            font.family: form.c.widgetNumbersFamily
            font.pixelSize: form.c.px(11)
            font.weight: Font.DemiBold
            color: form.c.waterInk
        }
        HydrationButton {
            label: Translation.tr("Increase %1").arg(stepper.caption)
            glyph: "add"; compact: true; buttonWidth: 26
            scaleFactor: form.c.scaleFactor
            ink: form.c.ink; accent: form.c.waterInk; backdrop: form.c.accentBackdrop
            enabled: form.c.interactable && stepper.current < stepper.maximum
            onClicked: form.c.adjust(stepper.key, stepper.current, stepper.step, stepper.minimum, stepper.maximum)
        }
    }
    Stepper { caption: Translation.tr("Personal goal"); key: "goalMl"; current: form.c.goalMl; step: 250; minimum: 250; maximum: 5000 }
    Stepper { caption: Translation.tr("Start of day"); key: "startHour"; current: form.c.startHour; step: 1; minimum: 0; maximum: 12; hour: true }
    Stepper { caption: Translation.tr("End of tracking"); key: "endHour"; current: form.c.endHour; step: 1; minimum: 13; maximum: 24; hour: true }
    Stepper { caption: Translation.tr("Custom amount"); key: "customMl"; current: form.c.customMl; step: 50; minimum: 1; maximum: 1000 }
    Item { Layout.fillHeight: true }
    StyledText {
        Layout.fillWidth: true
        text: Translation.tr("Pace uses your goal. Logging limit: 10 L or 100 entries/day (technical only).")
        color: form.c.muted
        font.pixelSize: form.c.px(10)
        wrapMode: Text.WordWrap
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// What every style shows about commands: the confirmation asked before one runs, and the note left once an
// action is always allowed (or once saving the command mode failed).
ColumnLayout {
    id: notices
    required property var w
    readonly property var copilotService: w.copilotService
    spacing: Math.round(6 * notices.w.scaleFactor)
    // From the service, not from feedback.visible or card.visible: a child is never visible while its parent is
    // hidden, so the notices would wait for themselves and the confirmation would never show.
    visible: notices.copilotService.allowedActionFeedback.length > 0 || notices.copilotService.commandModeSaveError
        || notices.copilotService.pendingConfirmation !== null

    Rectangle {
        id: feedback
        Layout.fillWidth: true
        visible: notices.copilotService.allowedActionFeedback.length > 0 || notices.copilotService.commandModeSaveError
        radius: notices.w.radiusChip
        color: ColorUtils.applyAlpha(notices.copilotService.commandModeSaveError ? notices.w.colError : notices.w.colAccent, 0.15)
        border.width: 1
        border.color: notices.copilotService.commandModeSaveError ? notices.w.colError : notices.w.colAccent
        implicitHeight: feedbackText.implicitHeight + 10
        StyledText {
            id: feedbackText
            anchors.fill: parent
            anchors.margins: 5
            text: notices.copilotService.allowedActionFeedback
            font.pixelSize: notices.w.typeFootnote
            wrapMode: Text.WordWrap
            color: notices.copilotService.commandModeSaveError ? notices.w.colError : notices.w.surfaceInk
        }
    }
    ConfirmCard {
        id: card
        w: notices.w
        Layout.fillWidth: true
    }
}

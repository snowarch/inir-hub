pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.shared.background.widgets

// Asks before a command runs: what it does, the time left, and allow once, always or refuse. Every style shows it.
Rectangle {
    required property var w
    readonly property var copilotService: w.copilotService
    id: confirmCard
    visible: copilotService.pendingConfirmation !== null
    radius: w.radiusControl
    readonly property bool isExpired: copilotService.confirmationExpired || copilotService.confirmationSecondsLeft <= 0
    color: isExpired
        ? ColorUtils.applyAlpha(w.colError, 0.10)
        : ColorUtils.applyAlpha(w.colWarning, 0.12)
    border.width: 1
    border.color: isExpired
        ? w.colError
        : w.colWarning
    implicitHeight: confirmCol.implicitHeight + 16

    ColumnLayout {
        id: confirmCol
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            MaterialSymbol {
                text: confirmCard.isExpired ? "timer_off" : "security"
                iconSize: 14
                color: confirmCard.isExpired ? w.colError : w.colWarning
            }
            StyledText {
                Layout.fillWidth: true
                text: confirmCard.isExpired
                    ? Translation.tr("Request expired")
                    : Translation.tr("Command confirmation required (%1s)").arg(copilotService.confirmationSecondsLeft)
                font.weight: Font.Bold
                font.pixelSize: w.typeMeta
                color: confirmCard.isExpired ? w.colError : w.colWarning
            }
            Rectangle {
                implicitWidth: 18
                implicitHeight: 18
                radius: w.radiusChip
                color: ColorUtils.applyAlpha(w.surfaceInk, closeCardHov.hovered ? 0.22 : 0.08)
                MaterialSymbol { anchors.centerIn: parent; text: "close"; iconSize: 11; color: w.surfaceInk }
                HoverHandler { id: closeCardHov; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    onTapped: {
                        const reqId = copilotService.pendingConfirmation?.request_id || ""
                        copilotService.clearPendingConfirmation(reqId)
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            radius: w.radiusChip
            color: ColorUtils.applyAlpha(w.surfaceInk, 0.08)
            implicitHeight: cmdLabel.implicitHeight + 10
            StyledText {
                id: cmdLabel
                anchors.fill: parent
                anchors.margins: 5
                text: copilotService.pendingConfirmation ? copilotService.pendingConfirmation.command : ""
                font.family: "monospace"
                font.pixelSize: w.typeFootnote
                wrapMode: Text.WrapAnywhere
                color: w.surfaceInk
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: confirmCard.isExpired
            text: Translation.tr("⚠️ Timeout on runner side. The command was not executed.")
            font.pixelSize: w.typeFootnote
            color: w.colError
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: !confirmCard.isExpired

            Rectangle {
                implicitWidth: Math.round(110 * w.scaleFactor)
                implicitHeight: Math.round(22 * w.scaleFactor)
                radius: w.radiusChip
                color: ColorUtils.applyAlpha(w.colAccent, allowOnceHov.hovered ? 0.35 : 0.20)
                border.width: 1
                border.color: w.colAccent
                StyledText { anchors.centerIn: parent; text: Translation.tr("Allow once"); font.pixelSize: w.typeFootnote; font.weight: Font.DemiBold; color: w.colAccent }
                HoverHandler { id: allowOnceHov; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    onTapped: {
                        const reqId = copilotService.pendingConfirmation?.request_id || ""
                        copilotService.confirmPendingCommand(reqId)
                    }
                }
            }

            Rectangle {
                implicitWidth: Math.round(65 * w.scaleFactor)
                implicitHeight: Math.round(22 * w.scaleFactor)
                radius: w.radiusChip
                color: ColorUtils.applyAlpha(w.colError, denyHov.hovered ? 0.25 : 0.12)
                border.width: 1
                border.color: w.colError
                StyledText { anchors.centerIn: parent; text: Translation.tr("Deny"); font.pixelSize: w.typeFootnote; color: w.colError }
                HoverHandler { id: denyHov; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    onTapped: {
                        const reqId = copilotService.pendingConfirmation?.request_id || ""
                        copilotService.denyPendingCommand(reqId)
                    }
                }
            }

            Rectangle {
                implicitWidth: Math.round(115 * w.scaleFactor)
                implicitHeight: Math.round(22 * w.scaleFactor)
                visible: copilotService.pendingConfirmation?.can_remember ?? false
                enabled: !copilotService.isSavingAllowedAction
                opacity: enabled ? 1.0 : 0.4
                radius: w.radiusChip
                color: ColorUtils.applyAlpha(w.colWarning, rememberHov.hovered && enabled ? 0.35 : 0.18)
                border.width: 1
                border.color: w.colWarning
                StyledText { anchors.centerIn: parent; text: Translation.tr("Always allow"); font.pixelSize: w.typeFootnote; font.weight: Font.DemiBold; color: w.colWarning }
                HoverHandler { id: rememberHov; cursorShape: parent.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    enabled: !copilotService.isSavingAllowedAction
                    onTapped: {
                        if (copilotService.isSavingAllowedAction) return
                        const reqId = copilotService.pendingConfirmation?.request_id || ""
                        const cmd = copilotService.pendingConfirmation?.command || ""
                        copilotService.saveAndConfirmAction(cmd, reqId)
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: !confirmCard.isExpired
            text: Translation.tr("Allow executes the command for this request. 'Always allow' saves it for future turns.")
            font.pixelSize: Math.round(w.typeFootnote * 0.92)
            color: ColorUtils.applyAlpha(w.surfaceInk, 0.55)
            wrapMode: Text.WordWrap
        }
    }
}

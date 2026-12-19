pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/plan.js" as Plan
import "../views"

// Active Stage 1: Wired multi-compositor Win+P 2x2 projection grid + multi-monitor selector.
ColumnLayout {
    id: stage

    property int keyIndex: -1
    readonly property int focusedTile: stage.keyIndex >= 0
        ? stage.keyIndex
        : Math.max(0, Plan.WIRE_MODES.indexOf(CastState.activeWiredMode))

    signal tileActivated(int index)
    signal tileHovered(int index)

    readonly property real d: CastStyle.density
    readonly property bool hasIssue: !CastState.capabilities.wired.supported
        || CastState.wiredPhase === "failed"
        || (!CastState.outputsReady && CastState.probeError.length > 0)

    readonly property string statusText: {
        if (CastState.wiredPhase === "applying")
            return Translation.tr("Applying display configuration…")
        if (CastState.wiredPhase === "done")
            return Translation.tr("Display configuration updated")
        if (CastState.wiredPhase === "failed" || CastState.errorMessage.length > 0)
            return CastState.errorMessage
        if (!CastState.capabilities.wired.supported)
            return Translation.tr("Wired switching supports Niri, Umbriel and Hyprland")
        if (!CastState.outputsReady && CastState.probeError.length > 0)
            return Translation.tr("Could not query displays: %1").arg(CastState.probeError)
        if (!CastState.outputsReady)
            return Translation.tr("Detecting displays…")
        if (!CastState.primaryOutput)
            return Translation.tr("No active displays detected")
        if (!CastState.selectedTarget)
            return Translation.tr("No external HDMI/DP monitor plugged in — switch to Browser / QR for Wi-Fi casting.")
        if (!CastState.capabilities.wired.duplicateReady)
            return Translation.tr("External screen: %1 · install wl-mirror to enable Duplicate").arg(Plan.displayTitle(CastState.selectedTarget))
        const dims = Plan.displayResolution(CastState.selectedTarget)
        return Translation.tr("External screen: %1").arg(Plan.displayTitle(CastState.selectedTarget) + (dims.length > 0 ? ` · ${dims}` : ""))
    }

    spacing: Math.round(10 * stage.d)

    // Stage header
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * stage.d)

        StyledText {
            Layout.fillWidth: true
            text: Translation.tr("Wired Projection")
            color: CastStyle.textStrong
            font.family: CastStyle.fontTitle
            font.pixelSize: CastStyle.typeLabel
            font.weight: CastStyle.weight(Font.DemiBold)
        }

        CastButton {
            glyph: "refresh"
            text: Translation.tr("Refresh")
            onClicked: CastState.refresh()
        }
    }

    // 2x2 Win+P grid
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Math.round(10 * stage.d)
        rowSpacing: Math.round(10 * stage.d)

        Repeater {
            model: Plan.WIRE_MODES

            ModeTile {
                required property string modelData
                required property int index
                Layout.fillWidth: true
                Layout.fillHeight: true
                tileIndex: index
                mode: modelData
                current: CastState.activeWiredMode === modelData
                highlighted: stage.keyIndex >= 0 && stage.focusedTile === index
                applying: CastState.wiredPhase === "applying" && CastState.applyingMode === modelData
                completed: CastState.wiredPhase === "done" && CastState.applyingMode === modelData
                onActivated: stage.tileActivated(index)
                onHovered: stage.tileHovered(index)
            }
        }
    }

    // External display selector when multiple wired monitors are plugged in
    Flow {
        Layout.fillWidth: true
        visible: CastState.secondaryOutputs.length > 1
        spacing: Math.round(6 * stage.d)

        StyledText {
            height: Math.round(32 * stage.d)
            verticalAlignment: Text.AlignVCenter
            text: Translation.tr("Target screen:")
            color: CastStyle.subtext
            font.family: CastStyle.fontMain
            font.pixelSize: CastStyle.typeMeta
        }

        Repeater {
            model: CastState.secondaryOutputs

            CastButton {
                required property var modelData
                text: Plan.displayTitle(modelData)
                activeChoice: CastState.selectedTarget !== null && CastState.selectedTarget.name === modelData.name
                enabledBtn: CastState.wiredPhase !== "applying"
                onClicked: CastState.preferredTarget = modelData.name
            }
        }
    }

    // Status line
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * stage.d)

        MaterialSymbol {
            Layout.alignment: Qt.AlignTop
            text: stage.hasIssue ? "error"
                : CastState.wiredPhase === "done" ? "check_circle"
                : CastState.wiredPhase === "applying" ? "sync"
                : "info"
            iconSize: CastStyle.typeLabel
            color: stage.hasIssue ? CastStyle.danger
                : CastState.wiredPhase === "done" ? CastStyle.success
                : CastStyle.subtext
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: stage.statusText
            color: stage.hasIssue ? CastStyle.danger : CastStyle.subtext
            font.family: CastStyle.fontMain
            font.pixelSize: CastStyle.typeFootnote
        }
    }
}

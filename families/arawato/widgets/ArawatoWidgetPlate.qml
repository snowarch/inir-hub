pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.arawato.style

Rectangle {
    id: root

    required property var surface

    readonly property var wItem: root.surface?.widget ?? null
    readonly property string entryName: String(wItem?.configEntryName ?? "")
    readonly property bool isExternalHubWidget: entryName.startsWith("custom.")
    readonly property real strength: Math.max(0, Math.min(1, Number(root.surface.surfaceOpacity) || 0))
    readonly property bool backed: !isExternalHubWidget ? true : root.strength > 0.001
    readonly property bool isActiveState: Boolean(wItem?.isDragging) || Boolean(wItem?.editSelected) || plateHover.hovered
    readonly property bool isTuiVariant: String(ArawatoStyle.cfg?.widgets?.variant ?? "tui") !== "standard"
    readonly property string tuiFontStack: "JetBrainsMono Nerd Font, JetBrains Mono, " + ArawatoStyle.fontUi

    readonly property string terminalTitle: {
        switch (root.entryName) {
        case "systemMonitor": return "SYS.MON"
        case "mediaControls": return "MEDIA"
        case "monthCalendar": return "CALENDAR"
        case "calendarUpcoming": return "EVENTS"
        case "worldClock": return "WORLD.CLK"
        case "clock": return "CLOCK"
        case "weather": return "WEATHER"
        case "battery": return "BATTERY"
        case "uptime": return "UPTIME"
        case "notes": return "NOTES"
        case "todo": return "TODO"
        case "lyrics": return "LYRICS"
        case "userCard": return "HOST"
        case "dateBadge": return "DATE"
        case "timers": return "TIMERS"
        case "newsTicker": return "FEED"
        case "palette": return "PALETTE"
        case "imageConverter": return "IMG.CONV"
        case "controls": return "CTRL"
        case "dayProgress": return "DAY.PROG"
        case "visualizer": return "AUDIO.VIZ"
        default: {
            if (!root.entryName) return ""
            return root.entryName
                .replace(/([a-z])([A-Z])/g, "$1.$2")
                .replace(/[^a-zA-Z0-9.]+/g, ".")
                .toUpperCase()
        }
        }
    }

    readonly property bool showTerminalTitle: !root.isExternalHubWidget
        && root.backed
        && root.isTuiVariant
        && root.terminalTitle.length > 0
        && root.width >= 110
        && root.height >= 48

    property int moveDuration: FamilyStyle.revealDuration

    radius: isExternalHubWidget ? root.surface.surfaceRadius : Math.max(0, ArawatoStyle.corners)
    color: !backed ? "transparent"
        : isExternalHubWidget ? ColorUtils.applyAlpha(root.surface.surfaceFill, Math.max(0.75, root.strength))
        : ArawatoStyle.panelSurface
    border.width: isExternalHubWidget ? (root.surface.surfaceBorderWidth > 0 ? 1 : 0) : ArawatoStyle.borderWidth
    border.color: isExternalHubWidget
        ? root.surface.surfaceColor
        : (root.isActiveState ? ArawatoStyle.crimson : ArawatoStyle.dim)

    // Optional 2 px outer halo on hover/drag/edit
    Rectangle {
        visible: !root.isExternalHubWidget && root.backed && ArawatoStyle.glowEnabled && root.isActiveState
        anchors.fill: parent
        anchors.margins: -2
        radius: root.radius
        color: "transparent"
        border.width: 2
        border.color: ArawatoStyle.neonGlow
    }

    // Embedded terminal title tag centered directly on the top border line
    Rectangle {
        id: titleBadge
        visible: root.showTerminalTitle
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.top
        height: 14
        width: Math.min(Math.max(0, root.width - 20), titleRow.implicitWidth + 8)
        color: ArawatoStyle.carbon
        radius: 0

        Row {
            id: titleRow
            anchors.centerIn: parent
            spacing: 2

            Text {
                text: "["
                font.family: root.tuiFontStack
                font.pixelSize: ArawatoStyle.textMicro
                font.bold: true
                color: root.isActiveState ? ArawatoStyle.crimson : ArawatoStyle.dim
            }

            Text {
                text: root.terminalTitle
                font.family: root.tuiFontStack
                font.pixelSize: ArawatoStyle.textMicro
                font.bold: true
                font.letterSpacing: 0.7
                color: root.isActiveState ? ArawatoStyle.bone : ArawatoStyle.mute
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                text: "]"
                font.family: root.tuiFontStack
                font.pixelSize: ArawatoStyle.textMicro
                font.bold: true
                color: root.isActiveState ? ArawatoStyle.crimson : ArawatoStyle.dim
            }
        }
    }

    HoverHandler {
        id: plateHover
        enabled: !root.isExternalHubWidget && root.backed
    }
}

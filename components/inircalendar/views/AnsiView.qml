pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import "../state"
import "../components"
import "../components/ansi"

// Calendar-specific ANSi terminal stage: uses translucent-safe AnsiCalFrame, status-line
// safe-area margins, single-property reveal motion, and compositor blur integration.
Item {
    id: stage

    property bool windowed: CalendarState.windowed
    property bool open: CalendarState.open

    readonly property alias frame: calSheet
    readonly property Region blurRegion: calBlurRegion
    readonly property bool blurActive: !stage.windowed
        && stage.activeVisual
        && FamilyStyle.glassy
        && Boolean(Config.options?.ansi?.look?.blur ?? true)
        && stage.reveal > 0.35

    readonly property var screenInsets: typeof FamilyStyle.insets === "function"
        ? FamilyStyle.insets(stage.QsWindow.window?.screen ?? GlobalStates.focusedScreen)
        : ({ left: 0, top: 0, right: 0, bottom: 0 })

    readonly property string animKind: {
        if (!CalendarStyle.motionEnabled) return "none"
        const opt = String(Config.options?.ansi?.look?.opening ?? "draw")
        return opt === "none" || opt === "fade" ? opt : "draw"
    }
    readonly property real backdropAlpha: Math.max(0, Math.min(0.55, Number(Config.options?.ansi?.board?.veil ?? 0.3)))
    readonly property bool hintsOn: !stage.windowed && Boolean(Config.options?.ansi?.board?.hints ?? true)

    readonly property real revealTarget: stage.open ? 1.0 : 0.0
    property real reveal: stage.windowed ? stage.revealTarget : stage.revealTarget
    Behavior on reveal {
        enabled: !stage.windowed && stage.animKind !== "none"
        NumberAnimation {
            duration: stage.open ? Math.max(1, FamilyStyle.emergeDuration) : Math.max(1, FamilyStyle.recedeDuration)
            easing.type: stage.open ? Easing.OutCubic : Easing.InCubic
        }
    }
    readonly property bool activeVisual: stage.open || stage.reveal > 0.01

    readonly property real marginPx: Math.round(12 * CalendarStyle.density)
    readonly property real safeL: (stage.screenInsets?.left ?? 0) + stage.marginPx
    readonly property real safeR: (stage.screenInsets?.right ?? 0) + stage.marginPx
    readonly property real safeT: (stage.screenInsets?.top ?? 0) + stage.marginPx
    readonly property real safeB: (stage.screenInsets?.bottom ?? 0) + stage.marginPx
    readonly property real availW: Math.max(320, (stage.width > 0 ? stage.width : 1920) - stage.safeL - stage.safeR)
    readonly property real availH: Math.max(240, (stage.height > 0 ? stage.height : 1080) - stage.safeT - stage.safeB)

    readonly property string statusReadout: {
        const viewName = CalendarStyle.say(CalendarState.activeView)
        const count = (CalendarState.todayEvents ?? []).length
        const base = `${CalendarState.selectedDateKey} · ${viewName}`
        if (CalendarState.syncing) return `${base} · ...`
        return count > 0 ? `${base} · ${count}` : base
    }

    // Backdrop scrim + click-outside dismissal
    Rectangle {
        anchors.fill: parent
        color: FamilyStyle.scrim
        opacity: stage.windowed || CalendarState.pinned ? 0 : stage.reveal * stage.backdropAlpha
        visible: opacity > 0.005

        MouseArea {
            anchors.fill: parent
            enabled: stage.open && !stage.windowed && !CalendarState.pinned
            onClicked: CalendarState.open = false
        }
    }

    Region {
        id: calBlurRegion
        item: clipBox
    }

    Item {
        id: calSheet

        readonly property real targetW: Math.round(Math.min(stage.availW, 1140 * CalendarStyle.density))
        readonly property real targetH: Math.round(Math.min(stage.availH, 760 * CalendarStyle.density))

        width: stage.windowed ? stage.width : targetW
        height: stage.windowed ? stage.height : targetH
        x: stage.windowed ? 0 : Math.round(stage.safeL + (stage.availW - width) / 2)
        y: stage.windowed ? 0 : Math.round(stage.safeT + (stage.availH - height) / 2)
        visible: stage.windowed ? stage.open : stage.activeVisual

        readonly property bool wiping: !stage.windowed && stage.animKind === "draw" && stage.reveal < 0.995

        Item {
            id: clipBox
            width: calSheet.width
            height: calSheet.wiping ? Math.max(8, Math.round(calSheet.height * stage.reveal)) : calSheet.height
            clip: calSheet.wiping
            opacity: stage.windowed ? 1.0 : (stage.animKind === "fade" ? stage.reveal : 1.0)

            AnsiCalFrame {
                width: calSheet.width
                height: calSheet.height
                ground: true
                focused: true
                groundColor: stage.windowed ? CalendarStyle.bodySurface : CalendarStyle.surface
                title: "iNiRCalendar"
                status: stage.statusReadout
                footer: stage.hintsOn
                    ? `esc ${Translation.tr("Close")}  alt+1..6 ${Translation.tr("Month")}/${Translation.tr("Tasks")}  ^k ${Translation.tr("New event")}  ^r ${Translation.tr("Sync all calendars")}`
                    : ""
                padX: 10
                padY: 4

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                CalendarBody {
                    anchors.fill: parent
                    open: stage.open
                    windowed: stage.windowed
                }
            }
        }

        // Accent cursor bar tracking bottom edge during wipe reveal
        Rectangle {
            visible: calSheet.wiping && stage.reveal > 0.02
            x: 2
            y: Math.max(0, clipBox.height - 2)
            width: Math.max(0, calSheet.width - 4)
            height: 2
            color: CalendarStyle.accent
        }
    }
}

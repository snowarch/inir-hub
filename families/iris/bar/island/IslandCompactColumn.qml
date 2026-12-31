pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

Item {
    id: column

    required property Item island
    property string mode: "idle"
    property real thickness: 42
    property real clockScale: 1
    property color clockAccent: IrisStyle.secondaryAccent
    property string clockStyle: "dateTime"

    readonly property real d: IrisStyle.density
    readonly property real figure: IrisStyle.typeMeta
    readonly property Item current: ({ idle: clockStack, clock: clockStack, media: mediaStack, record: activityStack,
        timer: activityStack, task: activityStack, mic: activityStack, camera: activityStack, edit: editStack })[column.mode] ?? clockStack
    implicitWidth: column.thickness
    implicitHeight: column.current.implicitHeight + (column.island.zoned ? Math.round(16 * column.d) : 0)


    component Stack: Column {
        property string modes: ""
        readonly property bool shown: String(modes).split(" ").includes(column.mode)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(6 * column.d)
        opacity: shown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
    }

    component Figure: IrisNumber {
        anchors.horizontalCenter: parent.horizontalCenter
        pixelSize: text.length > 5 ? Math.round(column.figure * 0.8) : column.figure
        weight: IrisStyle.figureWeight
    }

    Stack {
        id: clockStack
        modes: "idle clock"
        Glyph {
            visible: column.clockStyle === "weather"
            anchors.horizontalCenter: parent.horizontalCenter
            text: Icons.getWeatherIcon(Weather.data?.wCode, Weather.isNightNow()) ?? "cloud"
            iconSize: 16 * column.d
            color: IrisStyle.subtext
        }
        IrisNumber {
            visible: column.clockStyle === "weather" && text.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            text: Weather.rainChance
            Accessible.name: Weather.rainLabel
            pixelSize: IrisStyle.typeCaption
            color: IrisStyle.subtext
        }
        IslandStackedClock {
            anchors.horizontalCenter: parent.horizontalCenter
            pixelSize: IrisStyle.typeHeadline * column.clockScale
            accent: column.clockAccent
            showDay: column.clockStyle === "dateTime"
        }
        PrivacyMarks { anchors.horizontalCenter: parent.horizontalCenter; spelled: false; quietToo: true }
    }

    Stack {
        id: mediaStack
        modes: "media"
        IrisArtwork {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(24 * column.d)
            height: width
            source: MediaArtwork.displaySource
            circular: IrisStyle.coverRound
            radius: circular ? width / 2 : 6 * column.d
        }
        IrisVisualizer {
            visible: !column.island.nothingLook
            anchors.horizontalCenter: parent.horizontalCenter
            running: visible && column.island.playing && column.mode === "media" && !column.island.visualExpanded
            tint: IrisStyle.visualizerTint(column.island.artTint)
            barHeight: 13 * column.d
        }
        IrisDotStrip {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: column.island.nothingLook && column.island.effectiveLength > 0
            vertical: true
            count: 6
            height: column.island.stripWidth(6)
            value: column.island.trackProgress
            fillColor: column.island.playing ? IrisStyle.text : IrisStyle.textSecondary
        }
        // On its side there is room for the time under what plays.
        IrisNumber {
            visible: column.clockStyle === "weather" && text.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            text: Weather.rainChance
            Accessible.name: Weather.rainLabel
            pixelSize: IrisStyle.typeCaption
            color: IrisStyle.subtext
        }
        IslandStackedClock {
            anchors.horizontalCenter: parent.horizontalCenter
            pixelSize: IrisStyle.typeLabel * column.clockScale
            accent: column.clockAccent
            showDay: false
        }
    }

    // A live activity: its mark, its figure, then the time where it always is.
    Stack {
        id: activityStack
        modes: "record timer task mic camera"
        ActivityMark { anchors.horizontalCenter: parent.horizontalCenter; island: column.island; mode: activityStack.shown ? column.mode : "" }
        IrisDotStrip {
            visible: column.island.nothingLook && column.mode === "task"
            anchors.horizontalCenter: parent.horizontalCenter
            vertical: true
            count: 6
            height: column.island.stripWidth(6)
            value: Math.max(0, Number(column.island.task?.progress ?? 0))
            indeterminate: Number(column.island.task?.progress ?? -1) < 0
        }
        Figure {
            visible: text.length > 0
            text: activityStack.shown ? column.island.activityFigure(column.mode) : ""
            countDown: column.mode === "timer" && column.island.timerKind !== "stopwatch"
            color: column.mode === "timer" && column.island.timerPaused ? IrisStyle.textSecondary
                : column.island.nothingLook ? IrisStyle.text : column.island.activityTint(column.mode)
        }
        IslandStackedClock {
            anchors.horizontalCenter: parent.horizontalCenter
            pixelSize: IrisStyle.typeLabel * column.clockScale
            accent: column.clockAccent
            showDay: false
        }
        PrivacyMarks { anchors.horizontalCenter: parent.horizontalCenter; spelled: false; quietToo: true; represented: ["mic", "camera"].includes(column.mode) ? column.mode : "" }
    }

    Stack {
        id: editStack
        modes: "edit"
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(26 * column.d)
            height: width
            radius: IrisStyle.capsule(width)
            color: IrisStyle.tintFill(IrisStyle.accent)
            Glyph {
                anchors.centerIn: parent
                text: "edit"
                iconSize: 15 * column.d
                color: IrisStyle.accent
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(26 * column.d)
            height: width
            radius: IrisStyle.capsule(width)
            color: IrisStyle.accent
            Glyph {
                anchors.centerIn: parent
                text: "check"
                iconSize: 16 * column.d
                color: IrisStyle.inkOnAccent
            }
        }
    }
}

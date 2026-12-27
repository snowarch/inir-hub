pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.iris.frame
import qs.modules.iris.style
import qs.modules.iris.components
import "../state"
import "../components"

Item {
    id: root
    property bool windowed: false
    property bool open: false
    readonly property Item frame: root.windowed ? winLoader.item : overlayLoader.item
    readonly property real d: IrisStyle.density ?? ConnectStyle.density
    readonly property real baseRadius: typeof IrisStyle.surfaceRadius === "function"
        ? IrisStyle.surfaceRadius("controlCenter", IrisStyle.radiusPanel ?? ConnectStyle.radiusCard)
        : (IrisStyle.radiusPanel ?? ConnectStyle.radiusCard)
    readonly property int pad: typeof IrisStyle.concentricPad === "function"
        ? IrisStyle.concentricPad(root.baseRadius, Math.round(16 * root.d))
        : FamilyStyle.concentricPad(root.baseRadius, Math.round(16 * root.d))

    readonly property string screenName: root.QsWindow.window?.screen?.name ?? (GlobalStates.focusedScreen?.name ?? "")
    readonly property real screenW: root.QsWindow.window?.screen?.width ?? 1920
    readonly property real screenH: root.QsWindow.window?.screen?.height ?? 1080
    readonly property real availW: root.width > 0 ? root.width : root.screenW
    readonly property real availH: root.height > 0 ? root.height : root.screenH

    implicitWidth: AndroidState.panelTargetWidth
    implicitHeight: Math.round((root.frame?.bodyNaturalHeight ?? 420) + 2 * root.pad)

    readonly property var appBubble: (Config.options?.iris?.bubbles?.apps ?? []).find(a => a?.appId === "inirconnect") ?? null
    readonly property string bubbleZone: String(root.appBubble?.place ?? "top-right")
    readonly property bool clustered: Boolean(Config.options?.iris?.bubbles?.cluster ?? true)
    readonly property string targetFieldId: root.appBubble
        ? (root.clustered && root.bubbleZone !== "free" && !root.bubbleZone.startsWith("edge:") ? "plate:" + root.bubbleZone : "piece:app:inirconnect")
        : "island"

    readonly property var bubbleOrigin: {
        const list = (IrisFrame.surfaces ?? ({}))[root.screenName] ?? []
        const z = root.bubbleZone
        const pieceRad = s => typeof IrisStyle.pieceRadius === "function"
            ? IrisStyle.pieceRadius(s)
            : Math.round(s / 2)
        for (const s of list) {
            const c = s?.core ?? null
            if (!c) continue
            const cx = c.x + c.width / 2
            const cy = c.y + c.height / 2
            if (z === "top-right" && cy < root.availH * 0.25 && cx > root.availW * 0.5)
                return { x: c.x, y: c.y, width: c.width, height: c.height, radius: pieceRad(Math.min(c.width, c.height)), obstacle: s, fuse: s.fuse }
            if (z === "top-left" && cy < root.availH * 0.25 && cx <= root.availW * 0.5)
                return { x: c.x, y: c.y, width: c.width, height: c.height, radius: pieceRad(Math.min(c.width, c.height)), obstacle: s, fuse: s.fuse }
            if (z === "bottom-right" && cy > root.availH * 0.75 && cx > root.availW * 0.5)
                return { x: c.x, y: c.y, width: c.width, height: c.height, radius: pieceRad(Math.min(c.width, c.height)), obstacle: s, fuse: s.fuse }
            if (z === "bottom-left" && cy > root.availH * 0.75 && cx <= root.availW * 0.5)
                return { x: c.x, y: c.y, width: c.width, height: c.height, radius: pieceRad(Math.min(c.width, c.height)), obstacle: s, fuse: s.fuse }
            if ((z === "left" || z.startsWith("left-")) && cx < root.availW * 0.25)
                return { x: c.x, y: c.y, width: c.width, height: c.height, radius: pieceRad(Math.min(c.width, c.height)), obstacle: s, fuse: s.fuse }
            if ((z === "right" || z.startsWith("right-")) && cx > root.availW * 0.75)
                return { x: c.x, y: c.y, width: c.width, height: c.height, radius: pieceRad(Math.min(c.width, c.height)), obstacle: s, fuse: s.fuse }
        }
        return null
    }

    readonly property var besides: root.bubbleOrigin && typeof IrisFrame.besides === "function"
        ? IrisFrame.besides(root.screenName, root.bubbleOrigin, false)
        : []

    readonly property var room: {
        const gap = Math.round(14 * root.d)
        const side = edge => (typeof IrisFrame.safeInset === "function"
            ? IrisFrame.safeInset(edge, root.screenName)
            : FamilyStyle.frameInset(edge)) + gap
        const left = side("left"), top = side("top")
        return {
            x: left,
            y: top,
            width: Math.max(0, root.availW - left - side("right")),
            height: Math.max(0, root.availH - top - side("bottom"))
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: AndroidState.open = false
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open && !root.windowed && !AndroidState.pinned
        onClicked: AndroidState.open = false
    }

    // Standalone floating window mode: clean IrisStyle surface without morph/chassis dependency
    Loader {
        id: winLoader
        anchors.fill: parent
        active: root.windowed
        sourceComponent: Rectangle {
            property real progress: root.open ? 1.0 : 0.0
            readonly property real bodyNaturalHeight: winBody.naturalHeight
            color: IrisStyle.surface ?? ConnectStyle.surface

            ConnectBody {
                id: winBody
                open: root.open
                scrollColor: IrisStyle.subtext ?? ConnectStyle.subtext
                anchors.fill: parent
                anchors.margins: root.pad
            }
        }
    }

    // Overlay mode: full IrisMorphSurface glass & chassis integration
    // Keep Loader unsized so it does not overwrite IrisMorphSurface's own x/y/width/height.
    Loader {
        id: overlayLoader
        active: !root.windowed
        sourceComponent: IrisMorphSurface {
            id: surfaceFrame
            readonly property real bodyNaturalHeight: body.naturalHeight
            readonly property var placement: root.bubbleOrigin && typeof IrisFrame.place === "function"
                ? IrisFrame.place(
                    root.bubbleOrigin,
                    surfaceFrame.width,
                    surfaceFrame.height,
                    root.availW,
                    root.availH,
                    root.baseRadius,
                    root.besides,
                    IrisStyle.cardJoins ? -(IrisStyle.weld ?? 0) : Math.max(IrisFrame.bodyAir ?? 8, IrisStyle.cardGap ?? 8),
                    root.screenName
                )
                : null

            open: root.open
            motionSurface: "controlCenter"
            settles: true
            compositorBlurred: true
            ownField: true
            overlay: true
            leasesOnAnyRuntime: true
            fieldBacked: surfaceFrame.chassisLeases
            chassisKey: "inirconnect"
            chassisJoin: {
                if (!IrisStyle.cardJoins || root.targetFieldId.length === 0)
                    return { id: "inirconnect" }
                const joinRise = typeof IrisStyle.ramp === "function"
                    ? IrisStyle.ramp(surfaceFrame.progress, 0.08, 0.3)
                    : surfaceFrame.progress
                return {
                    id: "inirconnect",
                    joins: joinRise > 0 ? root.targetFieldId : "",
                    fuse: Math.round((IrisStyle.fuseDeep ?? 16) * joinRise)
                }
            }
            glass: true
            color: IrisStyle.bodySurface ?? ConnectStyle.surface
            light: typeof IrisStyle.surfaceLight === "function"
                ? IrisStyle.surfaceLight("controlCenter", IrisStyle.wallpaperLight)
                : (IrisStyle.light ?? !ConnectStyle.dark)
            lightFrom: surfaceFrame.placement
                ? (surfaceFrame.placement.sideways ? (surfaceFrame.placement.towardsLeft ? "right" : "left") : (surfaceFrame.placement.towardsUp ? "bottom" : "top"))
                : "top"
            radius: root.baseRadius
            corners: surfaceFrame.placement && !IrisStyle.cardJoins && typeof IrisFrame.nestRadius === "function"
                ? IrisFrame.nestRadius(
                    { x: surfaceFrame.placement.x, y: surfaceFrame.placement.y, width: surfaceFrame.width, height: surfaceFrame.height },
                    root.baseRadius,
                    root.bubbleOrigin?.obstacle ?? root.bubbleOrigin,
                    Number(root.bubbleOrigin?.fuse ?? IrisStyle.fuse ?? 0),
                    root.availW,
                    root.availH,
                    root.besides
                )
                : null
            origin: root.bubbleOrigin
            width: Math.round(Math.min(root.room.width, AndroidState.panelTargetWidth))
            readonly property real naturalHeight: body.naturalHeight + 2 * root.pad
            readonly property real minTargetHeight: Math.round(130 * root.d)
            height: Math.min(root.room.height, Math.max(surfaceFrame.minTargetHeight, surfaceFrame.naturalHeight))
            x: surfaceFrame.placement ? Math.round(surfaceFrame.placement.x) : Math.round(root.room.x + (root.room.width - width) / 2)
            y: surfaceFrame.placement ? Math.round(surfaceFrame.placement.y) : Math.round(root.room.y + (root.room.height - height) / 2)

            Behavior on x {
                enabled: surfaceFrame.settled && (IrisStyle.motionEnabled ?? ConnectStyle.motionEnabled)
                NumberAnimation {
                    duration: IrisStyle.morphDuration ?? ConnectStyle.morphDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: IrisStyle.morphCurve ?? ConnectStyle.morphCurve
                }
            }

            Behavior on y {
                enabled: surfaceFrame.settled && (IrisStyle.motionEnabled ?? ConnectStyle.motionEnabled)
                NumberAnimation {
                    duration: IrisStyle.morphDuration ?? ConnectStyle.morphDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: IrisStyle.morphCurve ?? ConnectStyle.morphCurve
                }
            }

            Behavior on width {
                enabled: surfaceFrame.settled && (IrisStyle.motionEnabled ?? ConnectStyle.motionEnabled)
                NumberAnimation {
                    duration: IrisStyle.morphDuration ?? ConnectStyle.morphDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: IrisStyle.morphCurve ?? ConnectStyle.morphCurve
                }
            }

            Behavior on height {
                enabled: surfaceFrame.settled && (IrisStyle.motionEnabled ?? ConnectStyle.motionEnabled)
                NumberAnimation {
                    duration: IrisStyle.morphDuration ?? ConnectStyle.morphDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: IrisStyle.morphCurve ?? ConnectStyle.morphCurve
                }
            }

            MouseArea { anchors.fill: parent }

            ConnectBody {
                id: body
                open: root.open
                scrollColor: IrisStyle.subtext ?? ConnectStyle.subtext
                x: root.pad
                y: root.pad
                width: surfaceFrame.width - 2 * root.pad
                height: surfaceFrame.height - 2 * root.pad
            }
        }
    }

    IrisBodyShadow {
        visible: !root.windowed && overlayLoader.status === Loader.Ready
        z: -1
        readonly property var surf: overlayLoader.item
        readonly property var body: surf?.bodyRect ?? null
        x: body?.x ?? 0
        y: (body?.y ?? 0) + 6 * root.d * (surf?.progress ?? 0)
        width: body?.width ?? 0
        height: body?.height ?? 0
        radius: body?.radius ?? root.baseRadius
        blur: 28 * root.d
        spread: -4 * root.d
        color: IrisStyle.shadow ?? FamilyStyle.shadow
        opacity: typeof IrisStyle.shadowAt === "function" ? IrisStyle.shadowAt(surf?.progress ?? 0) : (surf?.progress ?? 0)
    }
}

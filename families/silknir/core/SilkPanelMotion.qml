pragma ComponentBehavior: Bound

import QtQuick

// Lightweight, GPU-friendly panel open motion controller for SiLKNiR ("liquid" | "silk" | "none").
// Animates ONLY opening with opacity + short Translate (no Scale, no OutBack, no shape re-rasterization).
// Closing snaps immediately in the same frame so Wayland unmaps surfaces cleanly without ghost panels.
Item {
    id: root

    property bool open: false
    property string direction: "center" // "center" | "top" | "bottom" | "left" | "right"
    property bool animateOnMount: false
    property real distanceScale: 1.0

    readonly property real _slide: SilkStyle.panelSlideDistance * root.distanceScale
    readonly property real _closedOffsetX: root.direction === "left"
        ? -root._slide
        : (root.direction === "right" ? root._slide : 0)
    readonly property real _closedOffsetY: root.direction === "top"
        ? -root._slide
        : (root.direction === "bottom"
            ? root._slide
            : (root.direction === "center" ? Math.round(root._slide * 0.65) : 0))

    property real _scrimOpacity: 0.0
    property real _cardOpacity: 0.0
    property real _offsetX: 0.0
    property real _offsetY: 0.0
    property bool _initialized: false

    readonly property real scrimOpacity: root._scrimOpacity
    readonly property real cardOpacity: root._cardOpacity
    readonly property real scaleX: 1.0
    readonly property real scaleY: 1.0
    readonly property real offsetX: root._offsetX
    readonly property real offsetY: root._offsetY
    readonly property bool animating: openAnim.running

    visible: false
    width: 0
    height: 0

    function _snapOpen(): void {
        openAnim.stop()
        root._scrimOpacity = 1.0
        root._cardOpacity = 1.0
        root._offsetX = 0.0
        root._offsetY = 0.0
    }

    function _snapClosed(): void {
        openAnim.stop()
        root._scrimOpacity = 0.0
        root._cardOpacity = 0.0
        root._offsetX = root._closedOffsetX
        root._offsetY = root._closedOffsetY
    }

    function _playOpen(): void {
        if (!SilkStyle.panelMotionEnabled || SilkStyle.panelOpenDuration <= 0) {
            root._snapOpen()
            return
        }
        openAnim.stop()
        root._scrimOpacity = 0.0
        root._cardOpacity = 0.0
        root._offsetX = root._closedOffsetX
        root._offsetY = root._closedOffsetY
        openAnim.restart()
    }

    // Subtle re-emerge glide when switching active capsule in-place
    function pulse(): void {
        if (!root.open || !SilkStyle.panelMotionEnabled || SilkStyle.panelOpenDuration <= 0)
            return
        openAnim.stop()
        root._cardOpacity = 0.86
        root._offsetX = root._closedOffsetX * 0.5
        root._offsetY = root._closedOffsetY * 0.5
        openAnim.restart()
    }

    Component.onCompleted: {
        if (root.open) {
            if (root.animateOnMount && SilkStyle.panelMotionEnabled && SilkStyle.panelOpenDuration > 0) {
                root._snapClosed()
                root._initialized = true
                Qt.callLater(() => {
                    if (root.open)
                        root._playOpen()
                })
            } else {
                root._snapOpen()
                root._initialized = true
            }
        } else {
            root._snapClosed()
            root._initialized = true
        }
    }

    Component.onDestruction: {
        openAnim.stop()
    }

    onOpenChanged: {
        if (!root._initialized) return
        if (root.open)
            root._playOpen()
        else
            root._snapClosed()
    }

    ParallelAnimation {
        id: openAnim

        NumberAnimation {
            target: root
            property: "_scrimOpacity"
            to: 1.0
            duration: SilkStyle.panelOpenDuration
            easing.type: SilkStyle.panelOpenOpacityEasing
        }
        NumberAnimation {
            target: root
            property: "_cardOpacity"
            to: 1.0
            duration: Math.max(70, Math.round(SilkStyle.panelOpenDuration * 0.85))
            easing.type: SilkStyle.panelOpenOpacityEasing
        }
        NumberAnimation {
            target: root
            property: "_offsetX"
            to: 0.0
            duration: SilkStyle.panelOpenDuration
            easing.type: SilkStyle.panelOpenEasing
        }
        NumberAnimation {
            target: root
            property: "_offsetY"
            to: 0.0
            duration: SilkStyle.panelOpenDuration
            easing.type: SilkStyle.panelOpenEasing
        }
    }
}

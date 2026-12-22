pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/plan.js" as Plan

// Collapsible Settings & About drawer: LAN port, capture source, VA-API diagnostic,
// Refresh probe, Compact/Wide layout toggle, and keyboard shortcuts.
Item {
    id: drawer

    readonly property real d: CastStyle.density
    readonly property bool shown: CastState.settingsOpen
    readonly property var enabledPhysicalOutputs: CastState.outputs.filter(o => o.enabled && !o.virtual)

    Layout.fillWidth: true
    implicitHeight: drawer.shown ? sheetPlate.implicitHeight : 0
    opacity: drawer.shown ? 1.0 : 0.0
    visible: drawer.implicitHeight > 0
    clip: true

    Behavior on implicitHeight {
        NumberAnimation {
            duration: CastStyle.morphDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: CastStyle.morphCurve
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: CastStyle.revealDuration
            easing.type: Easing.OutCubic
        }
    }

    CastPlate {
        id: sheetPlate
        width: parent.width
        implicitHeight: sheetCol.implicitHeight + Math.round(20 * drawer.d)

        ColumnLayout {
            id: sheetCol
            x: Math.round(12 * drawer.d)
            y: Math.round(10 * drawer.d)
            width: parent.width - Math.round(24 * drawer.d)
            spacing: Math.round(8 * drawer.d)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * drawer.d)

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Cast Settings & Info")
                    color: CastStyle.textStrong
                    font.family: CastStyle.fontTitle
                    font.pixelSize: CastStyle.typeLabel
                    font.weight: CastStyle.weight(Font.DemiBold)
                }

                CastButton {
                    glyph: CastState.verticalLayout ? "view_column" : "view_agenda"
                    text: CastState.verticalLayout ? Translation.tr("Wide") : Translation.tr("Compact")
                    onClicked: CastState.toggleLayout()
                }

                CastButton {
                    glyph: "refresh"
                    text: Translation.tr("Refresh probe")
                    onClicked: CastState.refresh()
                }

                CastButton {
                    glyph: "close"
                    accessibleLabel: Translation.tr("Close")
                    onClicked: CastState.settingsOpen = false
                }
            }

            // LAN HTTP Port picker
            Flow {
                Layout.fillWidth: true
                spacing: Math.round(6 * drawer.d)

                StyledText {
                    height: Math.round(34 * drawer.d)
                    verticalAlignment: Text.AlignVCenter
                    text: Translation.tr("LAN port:")
                    color: CastStyle.subtext
                    font.family: CastStyle.fontMain
                    font.pixelSize: CastStyle.typeMeta
                }

                Repeater {
                    model: [8765, 8080, 9000]

                    CastButton {
                        required property int modelData
                        text: String(modelData)
                        activeChoice: CastState.lanPort === modelData
                        onClicked: {
                            CastState.lanPort = modelData
                            if (CastState.casting && CastState.activeBackend === "browser")
                                CastState.startCast("browser")
                        }
                    }
                }
            }

            // Capture source display picker when multiple physical displays are active
            Flow {
                Layout.fillWidth: true
                visible: drawer.enabledPhysicalOutputs.length > 1
                spacing: Math.round(6 * drawer.d)

                StyledText {
                    height: Math.round(34 * drawer.d)
                    verticalAlignment: Text.AlignVCenter
                    text: Translation.tr("Capture display:")
                    color: CastStyle.subtext
                    font.family: CastStyle.fontMain
                    font.pixelSize: CastStyle.typeMeta
                }

                Repeater {
                    model: drawer.enabledPhysicalOutputs

                    CastButton {
                        required property var modelData
                        text: Plan.displayTitle(modelData)
                        activeChoice: (CastState.castSource.length > 0 && CastState.castSource === modelData.name)
                            || (CastState.castSource.length === 0 && CastState.primaryOutput && CastState.primaryOutput.name === modelData.name)
                        onClicked: {
                            CastState.castSource = modelData.name
                            if (CastState.casting && CastState.activeBackend === "browser")
                                CastState.startCast("browser")
                        }
                    }
                }
            }

            // Diagnostics + compact About/Shortcuts footer
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: CastStyle.border
            }

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: CastState.vaapiReady
                    ? Translation.tr("Hardware VA-API device ready: %1").arg(CastState.vaapiDevice)
                    : Translation.tr("VA-API render node unavailable: software MJPEG fallback active.")
                color: CastStyle.subtext
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeFootnote
            }

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: Translation.tr("Wired switches run at runtime (never editing compositor configs). Shortcuts: 1–4 wired modes, S settings, P pin, R refresh, Esc close.")
                color: CastStyle.muted
                font.family: CastStyle.fontMain
                font.pixelSize: CastStyle.typeFootnote
            }
        }
    }
}

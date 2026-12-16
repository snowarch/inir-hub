pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.silknir.core

// Native Silksong Polkit authentication dialog (1:1 visual translation of poolkit.png).
// Loaded via DeferredPanelLoader; creates a single PanelWindow only while PolkitService.active.
Scope {
    id: root

    readonly property var targetScreen: SilkState.targetScreen
        ?? GlobalStates.focusedScreen
        ?? GlobalStates.primaryScreen
        ?? Quickshell.screens[0]
        ?? null

    Loader {
        id: polkitLoader
        active: SilkState.worn && PolkitService.available && PolkitService.active
        focus: true

        sourceComponent: PanelWindow {
            id: polkitWin
            screen: root.targetScreen
            color: "transparent"

            property SurfaceBlurRegion blurRegion: SurfaceBlurRegion {
                plate: promptCard
                active: SilkStyle.compositorBlurWanted && polkitWin.visible
            }
            BackgroundEffect.blurRegion: CompositorService.blurRegions && SilkStyle.compositorBlurWanted
                ? polkitWin.blurRegion : null

            WlrLayershell.namespace: "quickshell:polkit"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0

            anchors { top: true; bottom: true; left: true; right: true }

            property bool revealPassword: false
            property int focusedButton: 0 // 0: Authenticate, 1: Cancel
            readonly property bool hasError: Boolean(PolkitService.flow?.supplementaryIsError ?? false)
            readonly property bool hideChars: !(PolkitService.flow?.responseVisible ?? false) && !polkitWin.revealPassword
            readonly property color ornamentTone: polkitWin.hasError ? SilkStyle.colorCrimson : SilkStyle.colorSilk

            function submitInput(): void {
                if (!PolkitService.interactionAvailable) return
                const value = passwordInput.text
                passwordInput.text = ""
                PolkitService.submit(value)
            }

            function focusInput(): void {
                if (PolkitService.interactionAvailable) {
                    passwordInput.forceActiveFocus()
                } else {
                    dialogRoot.forceActiveFocus()
                }
            }

            Component.onCompleted: {
                polkitWin.revealPassword = false
                Qt.callLater(() => polkitWin.focusInput())
            }

            Connections {
                target: PolkitService
                function onInteractionAvailableChanged(): void {
                    if (PolkitService.interactionAvailable) {
                        passwordInput.text = ""
                        polkitWin.revealPassword = false
                        passwordInput.forceActiveFocus()
                    }
                }
            }

            Item {
                id: dialogRoot
                anchors.fill: parent
                focus: true

                SilkPanelMotion {
                    id: polkitMotion
                    open: polkitWin.visible
                    direction: "center"
                    animateOnMount: true
                }

                Shortcut {
                    sequence: "Escape"
                    enabled: polkitWin.visible
                    onActivated: PolkitService.cancel()
                }

                Keys.onEscapePressed: event => {
                    PolkitService.cancel()
                    event.accepted = true
                }

                // Solid darkened void scrim (zero blur, matching poolkit.png)
                Rectangle {
                    anchors.fill: parent
                    opacity: polkitMotion.scrimOpacity
                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.78)
                }

                // Centered Silksong modal prompt card
                Item {
                    id: promptShell
                    anchors.centerIn: parent
                    width: Math.min(440, Math.max(320, dialogRoot.width - 48))
                    height: Math.min(dialogRoot.height - 64, contentCol.implicitHeight + 48)
                    opacity: polkitMotion.cardOpacity
                    transform: [
                        Translate { x: polkitMotion.offsetX; y: polkitMotion.offsetY },
                        Scale {
                            origin.x: promptShell.width / 2
                            origin.y: promptShell.height / 2
                            xScale: polkitMotion.scaleX
                            yScale: polkitMotion.scaleY
                        }
                    ]

                    Rectangle {
                        visible: SilkConfig.haloEffective
                        anchors.fill: promptCard
                        anchors.margins: -2
                        radius: promptCard.radius + 2
                        color: "transparent"
                        border.width: 2
                        border.color: polkitWin.hasError
                            ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.42)
                            : SilkStyle.colorHaloIdle
                    }

                    Rectangle {
                        id: promptCard
                        anchors.fill: parent
                        radius: SilkStyle.radiusPanel
                        clip: true
                        color: SilkStyle.surfaceCardFill(Math.max(86, SilkConfig.panelAlpha))
                        border.width: 1
                        border.color: polkitWin.hasError
                            ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.72)
                            : SilkStyle.colorPanelBorder

                        SilkSurfaceEffect {
                            targetRadius: promptCard.radius
                            alphaPercent: Math.max(86, SilkConfig.panelAlpha)
                            accentActive: polkitWin.hasError
                        }

                        ColumnLayout {
                            id: contentCol
                            anchors.fill: parent
                            anchors.margins: 24
                            spacing: 14

                            // Top symmetrical curling spool-crest divider (1:1 from poolkit.png)
                            Loader {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 260
                                Layout.preferredHeight: 34
                                active: polkitWin.visible
                                sourceComponent: Shape {
                                    width: 260
                                    height: 34
                                    preferredRendererType: Shape.CurveRenderer

                                    // Left & right curling organic tendrils
                                    ShapePath {
                                        strokeWidth: 2.0
                                        strokeColor: polkitWin.ornamentTone
                                        fillColor: "transparent"
                                        capStyle: ShapePath.RoundCap
                                        PathSvg {
                                            path: "M114 18 C92 12, 62 12, 34 18 C20 21, 10 25, 4 31 "
                                                + "M52 15 C38 18, 28 24, 22 30 M86 14 C72 18, 64 21, 56 22 "
                                                + "M146 18 C168 12, 198 12, 226 18 C240 21, 250 25, 256 31 "
                                                + "M208 15 C222 18, 232 24, 238 30 M174 14 C188 18, 196 21, 204 22"
                                        }
                                    }

                                    // Central circular spool/spiral medallion
                                    ShapePath {
                                        strokeWidth: 1.8
                                        strokeColor: polkitWin.ornamentTone
                                        fillColor: SilkStyle.colorVoid
                                        PathSvg {
                                            path: "M130 6 C137 6, 142 11, 142 18 C142 25, 137 30, 130 30 C123 30, 118 25, 118 18 C118 11, 123 6, 130 6 Z"
                                        }
                                    }

                                    // Inner horizontal silk spool thread grooves & top/bottom spire
                                    ShapePath {
                                        strokeWidth: 1.3
                                        strokeColor: polkitWin.ornamentTone
                                        fillColor: "transparent"
                                        PathSvg {
                                            path: "M123 15 L137 15 M122 18 L138 18 M123 21 L137 21 M130 2 L130 6 M130 30 L130 33"
                                        }
                                    }
                                }
                            }

                            // Action badge & uppercase tracked serif title
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 8

                                Text {
                                    text: PolkitService.batteryChargeLimitRequest ? "battery_saver" : "verified_user"
                                    font.family: SilkStyle.fontIcon
                                    font.pixelSize: SilkStyle.typeTitle
                                    color: polkitWin.hasError ? SilkStyle.colorCrimson : SilkStyle.colorAmber
                                }

                                Text {
                                    text: PolkitService.actionLabel.toUpperCase()
                                    font.family: SilkStyle.fontDisplay
                                    font.pixelSize: SilkStyle.typeTitle
                                    font.letterSpacing: 2.0
                                    color: SilkStyle.colorSilk
                                }
                            }

                            // Clean authentication message (and identity / error lines)
                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                                text: PolkitService.cleanMessage.length > 0
                                    ? PolkitService.cleanMessage
                                    : Translation.tr("Authentication is required to proceed.")
                                font.family: SilkStyle.fontBody
                                font.pixelSize: SilkStyle.typeMeta
                                color: polkitWin.hasError ? SilkStyle.colorCrimson : SilkStyle.colorBone
                            }

                            // Prompt label + input box
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                visible: PolkitService.interactionAvailable

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: PolkitService.cleanPrompt
                                    font.family: SilkStyle.fontDisplay
                                    font.pixelSize: SilkStyle.typeFootnote
                                    font.letterSpacing: 1.0
                                    color: SilkStyle.colorMute
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 40
                                    radius: SilkStyle.radiusRow
                                    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.88)
                                    border.width: 1
                                    border.color: polkitWin.hasError
                                        ? SilkStyle.colorCrimson
                                        : (passwordInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorPanelBorder)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 8
                                        spacing: 6

                                        TextInput {
                                            id: passwordInput
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            clip: true
                                            color: SilkStyle.colorSilk
                                            selectionColor: ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.35)
                                            selectedTextColor: SilkStyle.colorSilk
                                            font.family: SilkStyle.fontMono
                                            font.pixelSize: SilkStyle.typeLabel
                                            echoMode: polkitWin.hideChars ? TextInput.Password : TextInput.Normal
                                            passwordCharacter: "•"
                                            onAccepted: polkitWin.submitInput()
                                            Keys.onEscapePressed: event => {
                                                PolkitService.cancel()
                                                event.accepted = true
                                            }
                                        }

                                        Rectangle {
                                            visible: !(PolkitService.flow?.responseVisible ?? false)
                                            Layout.preferredWidth: 28
                                            Layout.preferredHeight: 28
                                            radius: SilkStyle.radiusChip
                                            color: eyeMa.containsMouse ? SilkStyle.fillHover : "transparent"

                                            Text {
                                                anchors.centerIn: parent
                                                text: polkitWin.revealPassword ? "visibility_off" : "visibility"
                                                font.family: SilkStyle.fontIcon
                                                font.pixelSize: SilkStyle.typeLabel
                                                color: SilkStyle.colorMute
                                            }

                                            MouseArea {
                                                id: eyeMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: polkitWin.revealPassword = !polkitWin.revealPassword
                                            }
                                        }
                                    }
                                }
                            }

                            // Waiting state indicator while PAM/Polkit verifies
                            Text {
                                visible: !PolkitService.interactionAvailable
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: Translation.tr("Verifying credentials…")
                                font.family: SilkStyle.fontBody
                                font.pixelSize: SilkStyle.typeMeta
                                color: SilkStyle.colorAmber
                            }

                            // Centered Silksong menu-style actions flanked by fleur-de-lis cursor wings (1:1 from poolkit.png)
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: [
                                        { id: "submit", label: Translation.tr("Authenticate") },
                                        { id: "cancel", label: Translation.tr("Cancel") }
                                    ]

                                    Item {
                                        id: actionRow
                                        required property var modelData
                                        required property int index

                                        readonly property bool disabled: actionRow.modelData.id === "submit" && !PolkitService.interactionAvailable
                                        readonly property bool highlighted: !actionRow.disabled && (rowMa.containsMouse || polkitWin.focusedButton === actionRow.index)

                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 34

                                        MouseArea {
                                            id: rowMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: !actionRow.disabled
                                            cursorShape: Qt.PointingHandCursor
                                            onEntered: polkitWin.focusedButton = actionRow.index
                                            onClicked: {
                                                if (actionRow.modelData.id === "submit")
                                                    polkitWin.submitInput()
                                                else
                                                    PolkitService.cancel()
                                            }
                                        }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 12

                                            // Left inward fleur-de-lis cursor wing (from poolkit.png)
                                            Loader {
                                                Layout.preferredWidth: 16
                                                Layout.preferredHeight: 14
                                                active: polkitWin.visible
                                                opacity: actionRow.highlighted ? 1.0 : 0.0
                                                sourceComponent: Shape {
                                                    width: 16
                                                    height: 14
                                                    preferredRendererType: Shape.CurveRenderer
                                                    ShapePath {
                                                        strokeWidth: -1
                                                        strokeColor: "transparent"
                                                        fillColor: actionRow.modelData.id === "submit" ? SilkStyle.colorAmber : SilkStyle.colorSilk
                                                        PathSvg { path: "M1 7 L14 2 L10 7 L14 12 Z" }
                                                    }
                                                }
                                            }

                                            Text {
                                                text: actionRow.modelData.label.toUpperCase()
                                                font.family: SilkStyle.fontDisplay
                                                font.pixelSize: SilkStyle.typeLabel
                                                font.letterSpacing: 1.6
                                                color: actionRow.disabled
                                                    ? SilkStyle.colorMute
                                                    : (actionRow.highlighted ? SilkStyle.colorSilk : SilkStyle.colorBone)
                                            }

                                            // Right inward fleur-de-lis cursor wing (from poolkit.png)
                                            Loader {
                                                Layout.preferredWidth: 16
                                                Layout.preferredHeight: 14
                                                active: polkitWin.visible
                                                opacity: actionRow.highlighted ? 1.0 : 0.0
                                                sourceComponent: Shape {
                                                    width: 16
                                                    height: 14
                                                    preferredRendererType: Shape.CurveRenderer
                                                    ShapePath {
                                                        strokeWidth: -1
                                                        strokeColor: "transparent"
                                                        fillColor: actionRow.modelData.id === "submit" ? SilkStyle.colorAmber : SilkStyle.colorSilk
                                                        PathSvg { path: "M15 7 L2 2 L6 7 L2 12 Z" }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Bottom symmetrical diamond-spire divider (1:1 from poolkit.png)
                            Loader {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 220
                                Layout.preferredHeight: 22
                                active: polkitWin.visible
                                sourceComponent: Shape {
                                    width: 220
                                    height: 22
                                    preferredRendererType: Shape.CurveRenderer

                                    ShapePath {
                                        strokeWidth: 1.6
                                        strokeColor: polkitWin.ornamentTone
                                        fillColor: "transparent"
                                        capStyle: ShapePath.RoundCap
                                        PathSvg {
                                            path: "M104 11 C84 15, 58 16, 30 10 C18 7, 9 6, 4 12 "
                                                + "M116 11 C136 15, 162 16, 190 10 C202 7, 211 6, 216 12"
                                        }
                                    }

                                    ShapePath {
                                        strokeWidth: -1
                                        strokeColor: "transparent"
                                        fillColor: polkitWin.ornamentTone
                                        PathSvg { path: "M110 1 L114 11 L110 21 L106 11 Z" }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

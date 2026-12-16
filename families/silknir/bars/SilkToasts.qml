pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// Passive Silksong notification toasts (bottom-right Overlay, WlrKeyboardFocus.None).
// Respects Notifications.silent, SilkConfig.motionEffective/ecoEffective,
// GameMode.hasFullscreenOnOutput and GlobalStates.screenLocked.
Scope {
    id: root

    readonly property bool toastsEnabled: SilkState.worn
        && SilkConfig.toastsEnabled
        && (Config.options?.enabledPanels ?? []).includes("silknirToasts")
        && !Notifications.silent
        && !Notifications.popupInhibited
        && !GlobalStates.screenLocked
    readonly property bool posTop: SilkConfig.toastPosition === "topRight" || SilkConfig.toastPosition === "topLeft"
    readonly property bool posLeft: SilkConfig.toastPosition === "bottomLeft" || SilkConfig.toastPosition === "topLeft"
    readonly property var activePopups: (Notifications.popupList ?? []).slice(0, 4)
    readonly property bool hasPopups: root.toastsEnabled && root.activePopups.length > 0

    Component.onCompleted: Notifications.ensureInitialized()

    function urgencyColor(urgency: int): color {
        if (urgency === NotificationUrgency.Critical) return SilkStyle.colorCrimson
        if (urgency === NotificationUrgency.Low) return SilkStyle.colorSilk
        return SilkStyle.colorAmber
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property ShellScreen modelData

            readonly property string screenName: screenScope.modelData?.name ?? ""
            readonly property bool isTargetScreen: (GlobalStates.focusedScreen?.name ?? "") === screenScope.screenName
                || (Quickshell.screens.length === 1)
            readonly property bool fullscreenSuppressed: screenScope.screenName.length > 0
                && GameMode.hasFullscreenOnOutput(screenScope.screenName)
            readonly property bool windowActive: root.hasPopups
                && screenScope.isTargetScreen
                && !screenScope.fullscreenSuppressed

            LazyLoader {
                active: screenScope.windowActive

                PanelWindow {
                    id: toastWin
                    screen: screenScope.modelData
                    color: "transparent"

                    WlrLayershell.namespace: "quickshell:silknir-toasts"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    exclusionMode: ExclusionMode.Ignore
                    exclusiveZone: 0

                    anchors {
                        top: root.posTop
                        bottom: !root.posTop
                        left: root.posLeft
                        right: !root.posLeft
                    }

                    margins {
                        top: root.posTop ? ((SilkConfig.frameMode === "interactive" && SilkConfig.barTopEnabled) ? 72 : 20) : 0
                        bottom: !root.posTop ? ((SilkConfig.frameMode === "interactive" && SilkConfig.barBottomEnabled) ? 72 : 20) : 0
                        left: root.posLeft ? ((SilkConfig.frameMode === "interactive" && SilkConfig.tabEnabled) ? (SilkStyle.reserveLeft + 8) : 20) : 0
                        right: !root.posLeft ? ((SilkConfig.frameMode === "interactive" && SilkConfig.railEnabled) ? (SilkStyle.reserveRight + 8) : 20) : 0
                    }

                    implicitWidth: 320
                    implicitHeight: 460

                    Region { id: emptyRegion }
                    Region { id: toastRegion; item: toastColumn }
                    mask: screenScope.windowActive ? toastRegion : emptyRegion

                    Column {
                        id: toastColumn
                        anchors.top: root.posTop ? parent.top : undefined
                        anchors.bottom: !root.posTop ? parent.bottom : undefined
                        anchors.left: root.posLeft ? parent.left : undefined
                        anchors.right: !root.posLeft ? parent.right : undefined
                        width: parent.width
                        spacing: 10

                        Repeater {
                            model: root.activePopups

                            Rectangle {
                                id: toastCard
                                required property var modelData

                                readonly property color accent: root.urgencyColor(
                                    toastCard.modelData?.urgency ?? NotificationUrgency.Normal
                                )
                                readonly property var cardActions: Array.from(toastCard.modelData?.actions ?? []).filter(
                                    a => a && String(a.identifier ?? "") !== "default" && String(a.text ?? "").trim().length > 0
                                ).slice(0, 3)

                                width: toastColumn.width
                                implicitHeight: toastContent.implicitHeight + 22
                                radius: SilkStyle.radiusSheet
                                color: SilkStyle.surfaceCardFill(SilkConfig.panelAlpha)
                                border.width: 1
                                border.color: (toastCard.modelData?.urgency === NotificationUrgency.Critical)
                                    ? SilkStyle.colorCrimson
                                    : SilkStyle.colorPanelBorder
                                clip: true

                                SilkSurfaceEffect {
                                    targetRadius: toastCard.radius
                                    alphaPercent: SilkConfig.panelAlpha
                                    accentActive: toastCard.modelData?.urgency === NotificationUrgency.Critical
                                    hovered: cardHover.hovered
                                }

                                HoverHandler { id: cardHover }

                                MouseArea {
                                    id: toastMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Notifications.open(toastCard.modelData.notificationId)
                                }

                                // Left urgency stripe
                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: 3
                                    color: toastCard.accent
                                }

                                ColumnLayout {
                                    id: toastContent
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.leftMargin: 13
                                    anchors.rightMargin: 12
                                    anchors.topMargin: 9
                                    spacing: 3

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            Layout.fillWidth: true
                                            text: String(toastCard.modelData?.appName ?? "") || Translation.tr("System")
                                            font.family: SilkStyle.fontDisplay
                                            font.pixelSize: SilkStyle.typeFootnote
                                            color: toastCard.accent
                                            elide: Text.ElideRight
                                        }

                                        Item {
                                            implicitWidth: 20
                                            implicitHeight: 20

                                            Text {
                                                anchors.centerIn: parent
                                                text: "close"
                                                font.family: SilkStyle.fontIcon
                                                font.pixelSize: SilkStyle.typeMeta
                                                color: closeMa.containsMouse ? SilkStyle.colorSilk : SilkStyle.colorMute
                                            }

                                            MouseArea {
                                                id: closeMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Notifications.timeoutNotification(toastCard.modelData.notificationId)
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        visible: text.length > 0
                                        text: String(toastCard.modelData?.summary ?? "")
                                        font.family: SilkStyle.fontBody
                                        font.pixelSize: SilkStyle.typeMeta
                                        font.weight: Font.DemiBold
                                        color: SilkStyle.colorSilk
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        visible: text.length > 0
                                        text: String(toastCard.modelData?.body ?? "")
                                        font.family: SilkStyle.fontBody
                                        font.pixelSize: SilkStyle.typeFootnote
                                        color: SilkStyle.colorBone
                                        maximumLineCount: 2
                                        wrapMode: Text.WordWrap
                                        elide: Text.ElideRight
                                    }

                                    Flow {
                                        Layout.fillWidth: true
                                        Layout.topMargin: 4
                                        visible: toastCard.cardActions.length > 0
                                        spacing: 6

                                        Repeater {
                                            model: toastCard.cardActions

                                            Rectangle {
                                                id: actionBtn
                                                required property var modelData

                                                implicitWidth: Math.min(toastContent.width, actionTxt.implicitWidth + 14)
                                                implicitHeight: 22
                                                radius: SilkStyle.radiusChip
                                                color: actMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                                                border.width: 1
                                                border.color: actMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                                                Text {
                                                    id: actionTxt
                                                    anchors.centerIn: parent
                                                    width: Math.min(implicitWidth, actionBtn.implicitWidth - 10)
                                                    text: String(actionBtn.modelData?.text ?? "")
                                                    font.family: SilkStyle.fontBody
                                                    font.pixelSize: SilkStyle.typeMicro
                                                    color: actMa.containsMouse ? SilkStyle.colorSilk : SilkStyle.colorBone
                                                    elide: Text.ElideRight
                                                }

                                                MouseArea {
                                                    id: actMa
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: Notifications.attemptInvokeAction(
                                                        toastCard.modelData.notificationId,
                                                        String(actionBtn.modelData?.identifier ?? "")
                                                    )
                                                }
                                            }
                                        }
                                    }
                                }

                                // 2 px shrinking silk thread (paused on hover, static in ecoEffective / !motionEffective)
                                Rectangle {
                                    id: silkThread
                                    anchors.left: parent.left
                                    anchors.bottom: parent.bottom
                                    height: 2
                                    width: toastCard.width
                                    color: toastCard.accent

                                    NumberAnimation {
                                        target: silkThread
                                        property: "width"
                                        from: toastCard.width
                                        to: 0
                                        duration: SilkConfig.toastDurationMs
                                        running: toastCard.visible && SilkState.worn && SilkConfig.motionEffective
                                        paused: cardHover.hovered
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

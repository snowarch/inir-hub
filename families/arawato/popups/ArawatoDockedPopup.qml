pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.arawato.style
import qs.modules.arawato.state
import "cards"

PanelWindow {
    id: win

    required property ShellScreen modelData
    required property string barId
    property var barWindow: null
    property Item barChain: null
    property string barEdge: barId
    property string barAlign: barId === "top" ? "end" : "start"
    property Item anchorSegment: null

    readonly property string outputName: modelData?.name ?? ""
    readonly property string activeId: barId === "top" ? ArawatoState.topPopupId : ArawatoState.bottomPopupId
    readonly property bool isOpen: activeId.length > 0
        && (ArawatoState.popupOutputName === "" || ArawatoState.popupOutputName === outputName)

    property real reveal: 0.0
    NumberAnimation {
        id: openAnim
        target: win
        property: "reveal"
        from: 0.0
        to: 1.0
        duration: ArawatoStyle.panelTransitionDuration
        easing.type: Easing.OutCubic
    }
    function _playOpen(): void {
        openAnim.stop()
        if (!win.isOpen) {
            win.reveal = 0.0
            return
        }
        if (ArawatoStyle.panelTransitionsEnabled) {
            win.reveal = 0.0
            openAnim.start()
        } else {
            win.reveal = 1.0
        }
    }

    readonly property bool wantsKeyboard: ["notes", "ai", "focus", "anime", "hour"].includes(activeId)
    readonly property bool isWideCard: ["mainMenu", "ai", "anime"].includes(activeId)
    readonly property bool isTopEdge: barEdge === "top"
    readonly property real screenW: win.width > 0 ? win.width : (modelData?.width ?? 1280)
    readonly property real safeMargin: ArawatoStyle.barMargin + 6
    readonly property real cardWidth: Math.min(win.isWideCard ? 390 : 340, Math.max(240, win.screenW - win.safeMargin * 2))
    readonly property real segmentCenterX: {
        const bw = win.barWindow
        const seg = win.anchorSegment
        const sw = win.screenW
        const cw = win.cardWidth
        const lo = win.safeMargin
        const hi = Math.max(lo, sw - win.safeMargin - cw)
        if (!bw || !seg || !bw.contentItem) {
            const fallbackX = win.barAlign === "start" ? lo : (win.barAlign === "end" ? hi : Math.round((sw - cw) / 2))
            return fallbackX + Math.round(cw / 2)
        }

        const bwW = bw.width > 0 ? bw.width : bw.implicitWidth
        const _cX = win.barChain ? win.barChain.x : 0
        const _cW = win.barChain ? win.barChain.width : 0
        const _sX = seg.x
        const segW = seg.width > 0 ? seg.width : seg.implicitWidth
        void (_cX + _cW + _sX)

        const barWinX = (bwW > 0 && bwW < sw)
            ? (win.barAlign === "start" ? 0 : (win.barAlign === "end" ? (sw - bwW) : Math.round((sw - bwW) / 2)))
            : 0
        const localPos = seg.mapToItem(bw.contentItem, 0, 0)
        return barWinX + localPos.x + segW / 2
    }
    readonly property real cardX: {
        const lo = win.safeMargin
        const hi = Math.max(lo, win.screenW - win.safeMargin - win.cardWidth)
        const desiredX = Math.round(win.segmentCenterX - win.cardWidth / 2)
        return Math.max(lo, Math.min(hi, desiredX))
    }
    readonly property real connectorX: Math.max(win.cardX + 12, Math.min(win.cardX + win.cardWidth - 13, Math.round(win.segmentCenterX)))

    screen: modelData
    visible: isOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: `quickshell:arawato-${barId}-popup`
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: (isOpen && wantsKeyboard && !PolkitService.active) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    onIsOpenChanged: win._playOpen()
    onActiveIdChanged: if (win.isOpen) win._playOpen()

    anchors { top: true; bottom: true; left: true; right: true }

    Shortcut {
        sequence: "Escape"
        enabled: win.isOpen
        onActivated: ArawatoState.closePopups()
    }

    MouseArea {
        anchors.fill: parent
        enabled: win.isOpen
        onClicked: ArawatoState.closePopups()
    }

    Rectangle {
        visible: win.isOpen
        x: win.connectorX
        width: 1
        height: 14
        color: ArawatoStyle.crimson
        opacity: win.reveal
        anchors.top: win.isTopEdge ? parent.top : undefined
        anchors.bottom: !win.isTopEdge ? parent.bottom : undefined
        anchors.topMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin
        anchors.bottomMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin
    }

    Rectangle {
        id: card
        Rectangle {
            visible: ArawatoStyle.glowEnabled
            anchors.fill: parent
            anchors.margins: -2
            color: "transparent"
            border.width: 3
            border.color: ArawatoStyle.neonGlowStrong
        }
        visible: win.isOpen
        x: win.cardX
        width: win.cardWidth
        implicitHeight: contentCol.implicitHeight + 28
        color: ArawatoStyle.panelSurface
        border.width: 1
        border.color: ArawatoStyle.crimson
        opacity: win.reveal
        transform: Translate {
            y: (1.0 - win.reveal) * (win.isTopEdge ? -7 : 7)
        }

        anchors.top: win.isTopEdge ? parent.top : undefined
        anchors.bottom: !win.isTopEdge ? parent.bottom : undefined
        anchors.topMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin + 13
        anchors.bottomMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin + 13

        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.top: parent.top
            anchors.topMargin: -9
            anchors.left: parent.left
            anchors.leftMargin: 12
            width: titleText.implicitWidth + 10
            height: 18
            color: ArawatoStyle.carbon

            Text {
                id: titleText
                anchors.centerIn: parent
                text: "┤ " + win.activeId.toUpperCase() + " ├"
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }
        }

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            anchors.topMargin: 16
            spacing: 8

            Loader { active: win.activeId === "appsStuff"; visible: active; Layout.fillWidth: true; sourceComponent: AppsStuffCard {} }
            Loader { active: win.activeId === "workspaces"; visible: active; Layout.fillWidth: true; sourceComponent: WorkspacesCard { outputName: win.outputName } }
            Loader { active: win.activeId === "mainMenu"; visible: active; Layout.fillWidth: true; sourceComponent: MainMenuCard {} }
            Loader { active: win.activeId === "bat"; visible: active; Layout.fillWidth: true; sourceComponent: BatCard {} }
            Loader { active: win.activeId === "ram"; visible: active; Layout.fillWidth: true; sourceComponent: RamCard {} }
            Loader { active: win.activeId === "music"; visible: active; Layout.fillWidth: true; sourceComponent: MusicCard {} }
            Loader { active: win.activeId === "notes"; visible: active; Layout.fillWidth: true; sourceComponent: NotesCard {} }
            Loader { active: win.activeId === "ai"; visible: active; Layout.fillWidth: true; sourceComponent: AiCard {} }
            Loader { active: win.activeId === "anime"; visible: active; Layout.fillWidth: true; sourceComponent: AnimeCard {} }
            Loader { active: win.activeId === "focus"; visible: active; Layout.fillWidth: true; sourceComponent: FocusCard {} }
            Loader { active: win.activeId === "shelf"; visible: active; Layout.fillWidth: true; sourceComponent: ShelfCard {} }
            Loader { active: win.activeId === "updates"; visible: active; Layout.fillWidth: true; sourceComponent: UpdatesCard {} }
            Loader { active: win.activeId === "vpn"; visible: active; Layout.fillWidth: true; sourceComponent: VpnCard {} }
            Loader { active: win.activeId === "hour"; visible: active; Layout.fillWidth: true; sourceComponent: HourCard {} }
            Loader { active: win.activeId === "cpu"; visible: active; Layout.fillWidth: true; sourceComponent: CpuCard {} }
            Loader { active: win.activeId === "net"; visible: active; Layout.fillWidth: true; sourceComponent: NetCard {} }
            Loader { active: win.activeId === "weather"; visible: active; Layout.fillWidth: true; sourceComponent: WeatherCard {} }
            Loader { active: win.activeId === "dock"; visible: active; Layout.fillWidth: true; sourceComponent: DockCard {} }
        }
    }
}

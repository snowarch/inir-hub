pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.modules.arawato.style
import qs.modules.arawato.state
import "cards"

PanelWindow {
    id: win

    required property ShellScreen modelData
    required property string barId

    readonly property string outputName: modelData?.name ?? ""
    readonly property string activeId: barId === "top" ? ArawatoState.topPopupId : ArawatoState.bottomPopupId
    readonly property bool isOpen: activeId.length > 0
        && (ArawatoState.popupOutputName === "" || ArawatoState.popupOutputName === outputName)

    screen: modelData
    visible: isOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: `quickshell:arawato-${barId}-popup`
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: activeId === "notes" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors { top: true; bottom: true; left: true; right: true }

    MouseArea {
        anchors.fill: parent
        enabled: win.isOpen
        onClicked: ArawatoState.closePopups()
    }

    Rectangle {
        visible: win.isOpen
        width: 1
        height: 14
        color: ArawatoStyle.crimson
        anchors.top: win.barId === "top" ? parent.top : undefined
        anchors.bottom: win.barId === "bottom" ? parent.bottom : undefined
        anchors.right: win.barId === "top" ? parent.right : undefined
        anchors.left: win.barId === "bottom" ? parent.left : undefined
        anchors.topMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin
        anchors.bottomMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin
        anchors.rightMargin: 54
        anchors.leftMargin: 42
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
        width: Math.min(340, win.width - 24)
        implicitHeight: contentCol.implicitHeight + 28
        color: ArawatoStyle.panelSurface
        border.width: 1
        border.color: ArawatoStyle.crimson

        anchors.top: win.barId === "top" ? parent.top : undefined
        anchors.bottom: win.barId === "bottom" ? parent.bottom : undefined
        anchors.right: win.barId === "top" ? parent.right : undefined
        anchors.left: win.barId === "bottom" ? parent.left : undefined
        anchors.topMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin + 13
        anchors.bottomMargin: ArawatoStyle.barHeight + ArawatoStyle.barMargin + 13
        anchors.rightMargin: ArawatoStyle.barMargin + 6
        anchors.leftMargin: ArawatoStyle.barMargin + 6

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
            Loader { active: win.activeId === "hour"; visible: active; Layout.fillWidth: true; sourceComponent: HourCard {} }
            Loader { active: win.activeId === "dock"; visible: active; Layout.fillWidth: true; sourceComponent: DockCard {} }
        }
    }
}

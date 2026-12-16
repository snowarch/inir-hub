pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.arawato.style

Item {
    id: root

    property bool open: false
    property real menuX: 0
    property real menuY: 0

    signal closeRequested()

    readonly property int safeTop: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 6
    readonly property int safeBottom: ArawatoStyle.barHeight + ArawatoStyle.barMargin * 2 + 6
    readonly property int boxW: 248
    readonly property int boxH: menuCol.implicitHeight + 22

    property real reveal: 0.0
    NumberAnimation {
        id: openAnim
        target: root
        property: "reveal"
        from: 0.0
        to: 1.0
        duration: ArawatoStyle.panelTransitionDuration
        easing.type: Easing.OutCubic
    }
    onOpenChanged: {
        openAnim.stop()
        if (!open) {
            reveal = 0.0
        } else if (ArawatoStyle.panelTransitionsEnabled) {
            reveal = 0.0
            openAnim.start()
        } else {
            reveal = 1.0
        }
    }

    visible: open
    anchors.fill: parent
    z: 999

    component CtxItem: Rectangle {
        id: itemRoot
        property string tag: ""
        property string label: ""
        property bool danger: false
        signal triggered()

        width: menuCol.width
        height: 28
        color: ma.containsMouse ? ArawatoStyle.graphiteActive : ArawatoStyle.carbon
        border.width: 1
        border.color: ma.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.dim

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8
            Text {
                text: "[" + itemRoot.tag + "]"
                color: itemRoot.danger ? ArawatoStyle.crimson : (ma.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.mute)
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: itemRoot.label
                color: ArawatoStyle.bone
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
                font.bold: ma.containsMouse
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.closeRequested()
                itemRoot.triggered()
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.menuX = mouse.x
                root.menuY = mouse.y
            } else {
                root.closeRequested()
            }
        }
    }

    Rectangle {
        id: card
        width: root.boxW
        height: root.boxH
        x: Math.max(8, Math.min(Math.max(8, root.width - width - 8), root.menuX))
        y: Math.max(root.safeTop, Math.min(Math.max(root.safeTop, root.height - height - root.safeBottom), root.menuY))
        color: ArawatoStyle.panelSurface
        border.width: ArawatoStyle.borderWidth
        border.color: ArawatoStyle.crimson
        opacity: root.reveal
        transform: Translate {
            y: (1.0 - root.reveal) * -6
        }

        Rectangle {
            visible: ArawatoStyle.glowEnabled
            anchors.fill: parent
            anchors.margins: -2
            color: "transparent"
            border.width: 2
            border.color: ArawatoStyle.neonGlowStrong
        }

        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.top: parent.top
            anchors.topMargin: -8
            anchors.left: parent.left
            anchors.leftMargin: 10
            width: hdrTxt.implicitWidth + 8
            height: 16
            color: ArawatoStyle.carbon
            Text {
                id: hdrTxt
                anchors.centerIn: parent
                text: "┤ DESKTOP.CTX ├"
                color: ArawatoStyle.crimson
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textMicro
                font.bold: true
            }
        }

        Column {
            id: menuCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.topMargin: 14
            spacing: 4

            CtxItem {
                tag: "WLP"
                label: Translation.tr("Cambiar fondo")
                onTriggered: GlobalStates.wallpaperSelectorOpen = true
            }

            CtxItem {
                tag: "WGT"
                label: Translation.tr("Editar / Añadir widgets")
                onTriggered: {
                    GlobalStates.setWidgetEditMode(true)
                    GlobalStates.widgetSearchOpen = true
                }
            }

            CtxItem {
                tag: "OVR"
                label: Translation.tr("Abrir Overview")
                onTriggered: GlobalStates.overviewOpen = true
            }

            CtxItem {
                tag: "CLP"
                label: Translation.tr("Portapapeles")
                onTriggered: GlobalStates.clipboardOpen = true
            }

            Rectangle { width: menuCol.width; height: 1; color: ArawatoStyle.dim }

            CtxItem {
                tag: "CFG"
                label: Translation.tr("Configuración aRaWaTo")
                onTriggered: GlobalStates.openSettings()
            }

            CtxItem {
                tag: "LCK"
                label: Translation.tr("Bloquear sesión")
                onTriggered: GlobalStates.screenLocked = true
            }

            CtxItem {
                tag: "RST"
                label: Translation.tr("Recargar shell")
                danger: true
                onTriggered: Quickshell.execDetached(["inir", "restart"])
            }
        }
    }
}

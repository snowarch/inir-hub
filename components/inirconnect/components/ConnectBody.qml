pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    property bool open: false
    property color scrollColor: ConnectStyle.subtext
    readonly property real d: ConnectStyle.density
    readonly property bool isVertical: AndroidState.effectiveVertical
    property bool displayedVertical: AndroidState.effectiveVertical
    property real contentProgress: 1.0
    readonly property real naturalHeight: headerBar.implicitHeight + root.spacing + bodyCol.implicitHeight

    spacing: Math.round(10 * root.d)
    implicitHeight: root.naturalHeight

    onIsVerticalChanged: {
        if (!root.open) {
            root.displayedVertical = root.isVertical
            root.contentProgress = 1.0
            return
        }
        morphTransition.restart()
    }

    SequentialAnimation {
        id: morphTransition
        NumberAnimation {
            target: root
            property: "contentProgress"
            to: 0.0
            duration: 75
            easing.type: Easing.InQuad
        }
        ScriptAction {
            script: {
                root.displayedVertical = root.isVertical
            }
        }
        NumberAnimation {
            target: root
            property: "contentProgress"
            to: 1.0
            duration: ConnectStyle.morphDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: ConnectStyle.morphCurve
        }
    }

    HeaderBar {
        id: headerBar
        Layout.fillWidth: true
    }

    Flickable {
        id: bodyScroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        implicitHeight: bodyCol.implicitHeight
        contentWidth: width
        contentHeight: bodyCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: bodyCol
            width: bodyScroll.width
            height: Math.max(bodyScroll.height, bodyCol.implicitHeight)
            spacing: Math.round(10 * root.d)

            DeviceSheet {
                Layout.fillWidth: true
            }

            NotificationsSheet {
                Layout.fillWidth: true
            }

            ShareSheet {
                Layout.fillWidth: true
            }

            WirelessSheet {
                Layout.fillWidth: true
            }

            CustomizeSheet {
                Layout.fillWidth: true
            }

            ConnectPlate {
                visible: AndroidState.incomingCall
                Layout.fillWidth: true
                implicitHeight: Math.round(44 * root.d)
                radius: ConnectStyle.radiusTile
                lit: true
                color: ConnectStyle.tintFill(ConnectStyle.success)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(10 * root.d)
                    anchors.rightMargin: Math.round(8 * root.d)
                    spacing: Math.round(8 * root.d)

                    MaterialSymbol {
                        text: "phone_in_talk"
                        iconSize: Math.round(18 * root.d)
                        fill: 1
                        color: ConnectStyle.success
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: AndroidState.incomingCallCaller.length > 0
                            ? `${Translation.tr("Incoming call")}: ${AndroidState.incomingCallCaller}`
                            : Translation.tr("Incoming call")
                        color: ConnectStyle.text
                        font.family: ConnectStyle.fontMain
                        font.pixelSize: ConnectStyle.typeMeta
                        font.weight: ConnectStyle.weight(Font.Bold)
                    }

                    ConnectButton {
                        text: Translation.tr("Mute")
                        implicitHeight: Math.round(28 * root.d)
                        onClicked: AndroidState.muteIncomingCall()
                    }

                    ConnectIconButton {
                        implicitWidth: Math.round(28 * root.d)
                        implicitHeight: Math.round(28 * root.d)
                        iconSize: Math.round(15 * root.d)
                        materialIcon: "call_end"
                        foreground: ConnectStyle.danger
                        Accessible.name: Translation.tr("Decline call")
                        onClicked: AndroidState.endIncomingCall()
                    }
                }
            }

            ConnectPlate {
                visible: !AndroidState.anyModuleVisible
                Layout.fillWidth: true
                implicitHeight: emptyCol.implicitHeight + Math.round(32 * root.d)
                radius: ConnectStyle.radiusCard
                color: ConnectStyle.formPlate

                Column {
                    id: emptyCol
                    anchors.centerIn: parent
                    width: parent.width - Math.round(24 * root.d)
                    spacing: Math.round(8 * root.d)

                    MaterialSymbol {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "dashboard_customize"
                        iconSize: Math.round(28 * root.d)
                        color: ConnectStyle.subtext
                    }

                    StyledText {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: Translation.tr("All modules are hidden")
                        color: ConnectStyle.subtext
                        font.family: ConnectStyle.fontMain
                        font.pixelSize: ConnectStyle.typeMeta
                    }

                    ConnectButton {
                        anchors.horizontalCenter: parent.horizontalCenter
                        emphasized: true
                        text: Translation.tr("Customize layout")
                        onClicked: AndroidState.toggleSheet("customize")
                    }
                }
            }

            GridLayout {
                id: contentGrid
                visible: AndroidState.anyModuleVisible
                columns: root.displayedVertical ? 1 : 2
                Layout.fillWidth: true
                Layout.fillHeight: true
                rowSpacing: Math.round(12 * root.d)
                columnSpacing: Math.round(14 * root.d)
                opacity: root.contentProgress
                scale: 0.96 + 0.04 * root.contentProgress
                transformOrigin: Item.Top

                PhoneMirror {
                    id: phoneMirror
                    visible: AndroidState.showMirror
                    Layout.fillWidth: true
                    Layout.fillHeight: !root.displayedVertical
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: root.displayedVertical ? -1 : Math.round(220 * root.d)
                }

                ColumnLayout {
                    id: rightCol
                    visible: AndroidState.hasRightColumn
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: root.displayedVertical ? -1 : Math.round(350 * root.d)
                    spacing: Math.round(10 * root.d)

                    StatusCards {
                        visible: AndroidState.showStatus
                        Layout.fillWidth: true
                    }

                    MediaCard {
                        visible: AndroidState.mediaVisible
                        Layout.fillWidth: true
                    }

                    QuickActions {
                        visible: AndroidState.hasVisibleActions
                        Layout.fillWidth: true
                    }
                }
            }
        }

        Rectangle {
            visible: bodyScroll.contentHeight > bodyScroll.height + 2
            anchors.right: parent.right
            y: bodyScroll.visibleArea.yPosition * bodyScroll.height
            width: Math.round(4 * root.d)
            height: Math.max(Math.round(24 * root.d), bodyScroll.visibleArea.heightRatio * bodyScroll.height)
            radius: ConnectStyle.pillRadius(width)
            color: root.scrollColor
            opacity: 0.45
        }
    }
}

pragma ComponentBehavior: Bound

// The iRiS face, on the Island's Desktop page: the headset you wear first (its battery as a ring round it), a notice
// only when the sound plays somewhere else, then every paired device as a row a click connects or disconnects, then
// the way to pair a new one. IrisStyle tokens and the Iris* parts only, so it follows the theme, the density and the
// type ladder of the Island.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

Item {
    id: root

    // Given by the Island: where the module sits, which screen it is on and the width of its row.
    property string irisSlot: ""
    property var targetScreen
    property real availableWidth: 0

    readonly property real d: IrisStyle.density
    readonly property var worn: BtState.wornDevice
    // The header keeps showing a headset you just disconnected, dimmed, for the few seconds "Reconnect" lasts.
    // It shows as disconnected from the click on, before Bluetooth has finished the disconnect.
    readonly property var lead: BtState.dropped ?? root.worn
    readonly property bool leadDropped: !!root.lead && root.lead === BtState.dropped
    readonly property bool leadBusy: root.leadDropped && !!BtState.job(root.lead)
    readonly property int level: root.leadDropped ? -1 : BtState.battery(root.lead)
    readonly property color ink: root.level >= 0 && root.level <= 20 ? IrisStyle.danger : IrisStyle.text
    readonly property bool soundAway: !root.leadDropped && BtState.soundElsewhere(root.lead)
    readonly property int ease: IrisStyle.duration(200)

    implicitWidth: root.availableWidth > 0 ? root.availableWidth : Math.round(360 * root.d)
    implicitHeight: content.implicitHeight + 2 * Math.round(10 * root.d)

    ColumnLayout {
        id: content
        x: Math.round(10 * root.d)
        y: Math.round(10 * root.d)
        width: root.width - 2 * x
        spacing: 0

        // What you wear. It slides open when a headset connects and closed when it goes.
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root.lead ? header.implicitHeight + Math.round(12 * root.d) : 0
            opacity: root.lead ? 1 : 0
            clip: true
            Behavior on Layout.preferredHeight { NumberAnimation { duration: root.ease; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: root.ease } }

            RowLayout {
                id: header
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: Math.round(6 * root.d)
                anchors.rightMargin: Math.round(2 * root.d)
                spacing: Math.round(12 * root.d)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(12 * root.d)
                    opacity: root.leadDropped && !root.leadBusy ? 0.45 : 1
                    Behavior on opacity { NumberAnimation { duration: root.ease } }
                    BtRing {
                        Layout.preferredWidth: Math.round(40 * root.d)
                        Layout.preferredHeight: Math.round(40 * root.d)
                        glyph: BluetoothStatus.iconForDevice(root.lead)
                        level: root.level
                        ink: root.ink
                        track: IrisStyle.trackOf(IrisStyle.text)
                        stroke: Math.max(2, 2.2 * root.d)
                        animate: IrisStyle.motionEnabled
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        IrisText {
                            Layout.fillWidth: true
                            text: root.lead?.name ?? ""
                            elide: Text.ElideRight
                            font.weight: IrisStyle.weight(Font.DemiBold)
                        }
                        IrisText {
                            Layout.fillWidth: true
                            role: IrisText.Meta
                            color: BtState.job(root.lead)?.phase === "failed" || (root.level >= 0 && root.level <= 20)
                                ? IrisStyle.danger : IrisStyle.textSecondary
                            text: root.leadBusy ? BtState.status(root.lead)
                                : root.leadDropped ? Translation.tr("Disconnected")
                                : root.level >= 0 ? Translation.tr("%1% battery").arg(root.level)
                                : Translation.tr("Connected")
                            elide: Text.ElideRight
                        }
                    }
                }
                // The one control that cuts the sound is a small, named button, never the whole header.
                IrisIconButton {
                    materialIcon: root.leadDropped ? "link" : "link_off"
                    selected: root.leadDropped
                    Accessible.name: root.leadDropped ? Translation.tr("Reconnect %1").arg(String(root.lead?.name ?? ""))
                        : Translation.tr("Disconnect %1").arg(String(root.lead?.name ?? ""))
                    enabled: BtState.job(root.lead)?.phase !== "connecting"
                    onClicked: root.leadDropped ? BtState.reconnect() : BtState.toggle(root.lead)
                }
            }
        }

        // Only when the sound is not where you would expect it, with the act that puts it there.
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root.soundAway ? away.implicitHeight + Math.round(8 * root.d) : 0
            opacity: root.soundAway ? 1 : 0
            clip: true
            Behavior on Layout.preferredHeight { NumberAnimation { duration: root.ease; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: root.ease } }

            Rectangle {
                id: away
                readonly property real pad: Math.round(10 * root.d)
                anchors.left: parent.left
                anchors.right: parent.right
                y: root.soundAway ? 0 : -Math.round(8 * root.d)
                Behavior on y { NumberAnimation { duration: root.ease; easing.type: Easing.OutCubic } }
                implicitHeight: awayRow.implicitHeight + 2 * away.pad
                radius: IrisStyle.radiusTile
                color: IrisStyle.tintFill(IrisStyle.text)
                RowLayout {
                    id: awayRow
                    anchors.fill: parent
                    anchors.margins: away.pad
                    spacing: Math.round(10 * root.d)
                    MaterialSymbol {
                        text: "volume_up"
                        iconSize: Math.round(17 * root.d)
                        color: IrisStyle.textSecondary
                    }
                    IrisText {
                        Layout.fillWidth: true
                        role: IrisText.Meta
                        text: BtState.soundPlace.length > 0 ? Translation.tr("Sound is playing on %1").arg(BtState.soundPlace)
                            : Translation.tr("Sound is playing somewhere else")
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    IrisChip {
                        label: Translation.tr("Move sound here")
                        onClicked: BtState.useHere(root.lead)
                    }
                }
            }
        }

        Rectangle {
            visible: !!root.lead
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(8 * root.d)
            Layout.rightMargin: Math.round(8 * root.d)
            Layout.bottomMargin: Math.round(6 * root.d)
            implicitHeight: 1
            color: IrisStyle.trackOf(IrisStyle.textSecondary)
            opacity: 0.5
        }

        BtList {
            Layout.fillWidth: true
            limit: 5
            skip: root.lead
        }

        IrisButton {
            Layout.fillWidth: true
            Layout.topMargin: Math.round(4 * root.d)
            quiet: true
            implicitHeight: Math.round(36 * root.d)
            buttonRadius: IrisStyle.radiusTile
            Accessible.name: Translation.tr("Pair new device (opens Blueman)")
            onClicked: BtState.pairNew()
            Row {
                anchors.centerIn: parent
                spacing: Math.round(6 * root.d)
                IrisText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Translation.tr("Pair new device")
                    role: IrisText.Meta
                    color: IrisStyle.textSecondary
                }
                MaterialSymbol {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "open_in_new"
                    iconSize: Math.round(15 * root.d)
                    color: IrisStyle.textSecondary
                }
            }
        }
    }
}

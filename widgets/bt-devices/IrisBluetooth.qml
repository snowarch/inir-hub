pragma ComponentBehavior: Bound

// The iRiS face, on the Island's Desktop page: the headset you wear first (its battery as a ring round it, where the
// sound plays), then every paired device as a row a click connects or disconnects, then the way to pair a new one.
// IrisStyle tokens and the Iris* parts only, so it follows the theme, the density and the type ladder of the Island.

import QtQuick
import QtQuick.Layouts
import qs.services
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
    readonly property int level: BtState.battery(root.worn)
    readonly property color ink: root.level >= 0 && root.level <= 20 ? IrisStyle.danger : IrisStyle.text

    implicitWidth: root.availableWidth > 0 ? root.availableWidth : Math.round(360 * root.d)
    implicitHeight: content.implicitHeight + 2 * Math.round(10 * root.d)

    ColumnLayout {
        id: content
        x: Math.round(10 * root.d)
        y: Math.round(10 * root.d)
        width: root.width - 2 * x
        spacing: Math.round(8 * root.d)

        // What you wear: only while a headset is connected. A click disconnects it, like its row would.
        IrisButton {
            visible: !!root.worn
            Layout.fillWidth: true
            quiet: true
            implicitHeight: header.implicitHeight + 2 * Math.round(6 * root.d)
            buttonRadius: IrisStyle.radiusTile
            Accessible.name: String(root.worn?.name ?? "") + ", " + BtState.status(root.worn)
            onClicked: BtState.toggle(root.worn)
            RowLayout {
                id: header
                anchors.fill: parent
                anchors.leftMargin: Math.round(6 * root.d)
                anchors.rightMargin: Math.round(10 * root.d)
                spacing: Math.round(12 * root.d)
                BtRing {
                    Layout.preferredWidth: Math.round(40 * root.d)
                    Layout.preferredHeight: Math.round(40 * root.d)
                    glyph: BluetoothStatus.iconForDevice(root.worn)
                    level: root.level
                    ink: root.ink
                    track: IrisStyle.trackOf(IrisStyle.text)
                    stroke: Math.max(2, 2.2 * root.d)
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    IrisText {
                        Layout.fillWidth: true
                        text: root.worn?.name ?? ""
                        elide: Text.ElideRight
                        font.weight: IrisStyle.weight(Font.DemiBold)
                    }
                    IrisText {
                        Layout.fillWidth: true
                        role: IrisText.Meta
                        color: IrisStyle.textSecondary
                        text: root.level >= 0 ? Translation.tr("%1% · %2").arg(root.level).arg(BtState.status(root.worn))
                            : BtState.status(root.worn)
                        elide: Text.ElideRight
                    }
                }
            }
        }

        BtList {
            Layout.fillWidth: true
            limit: 5
            skip: root.worn
        }

        IrisButton {
            Layout.fillWidth: true
            quiet: true
            implicitHeight: Math.round(36 * root.d)
            buttonRadius: IrisStyle.radiusTile
            onClicked: BtState.pairNew()
            IrisText {
                anchors.centerIn: parent
                text: Translation.tr("Pair new device…")
                role: IrisText.Meta
                color: IrisStyle.textSecondary
            }
        }
    }
}

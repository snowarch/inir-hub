pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

PrintPlate {
    id: root

    property string glyph: ""
    property string title: ""
    property string subtitle: ""
    property bool checked: false
    property bool switchEnabled: true
    property bool showSwitch: true
    default property alias trailing: trailingHost.data
    signal toggled()

    readonly property real d: PrinterStyle.density

    Layout.fillWidth: true
    implicitHeight: Math.round(Math.max(48, textCol.implicitHeight + 18) * root.d)
    radius: PrinterStyle.radiusTile
    color: PrinterStyle.formPlate

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(12 * root.d)
        anchors.rightMargin: Math.round(12 * root.d)
        spacing: Math.round(10 * root.d)

        MaterialSymbol {
            visible: !PrinterStyle.isAnsi && root.glyph.length > 0
            Layout.preferredWidth: Math.round(20 * root.d)
            horizontalAlignment: Text.AlignHCenter
            text: root.glyph
            iconSize: Math.round(18 * root.d)
            color: root.checked && root.showSwitch ? PrinterStyle.accent : PrinterStyle.subtext
        }

        ColumnLayout {
            id: textCol
            Layout.fillWidth: true
            spacing: Math.round(1 * root.d)

            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.title
                color: PrinterStyle.text
                font.family: PrinterStyle.fontMain
                font.pixelSize: PrinterStyle.typeMeta
                font.weight: PrinterStyle.weight(Font.DemiBold)
            }

            StyledText {
                visible: root.subtitle.length > 0
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.subtitle
                color: PrinterStyle.subtext
                font.family: PrinterStyle.fontMain
                font.pixelSize: Math.max(9.5, Math.round(10.5 * root.d))
            }
        }

        Row {
            id: trailingHost
            spacing: Math.round(6 * root.d)
        }

        PrintSwitch {
            visible: root.showSwitch
            checked: root.checked
            enabled: root.switchEnabled
            busy: PrinterState.busyAction
            label: root.title
            onToggled: root.toggled()
        }
    }
}

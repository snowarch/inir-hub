pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

ColumnLayout {
    id: root

    property var accounts: []
    property string provider: "google"

    readonly property real d: CalendarStyle.density
    visible: (root.accounts ?? []).length > 0
    spacing: Math.round(5 * root.d)

    Repeater {
        model: root.accounts ?? []
        delegate: CalPlate {
            id: acctRow
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: Math.round(34 * root.d)
            radius: CalendarStyle.radiusRow
            color: CalendarStyle.formPlate

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(10 * root.d)
                anchors.rightMargin: Math.round(6 * root.d)
                spacing: Math.round(8 * root.d)

                MaterialSymbol {
                    text: "check_circle"
                    iconSize: Math.round(15 * root.d)
                    color: CalendarStyle.success
                }

                StyledText {
                    Layout.fillWidth: true
                    text: CalendarState.displayEmail(String(acctRow.modelData.email || ""), Translation.tr("Connected"))
                    color: CalendarStyle.text
                    font.family: CalendarStyle.fontMain
                    font.pixelSize: CalendarStyle.typeCaption
                    font.weight: CalendarStyle.weight(Font.Medium)
                    elide: Text.ElideRight
                }

                CalIconButton {
                    icon: "delete"
                    size: 24
                    enabled: !CalendarState.syncing && !CalendarState.busyAction
                    onClicked: {
                        const aid = String(acctRow.modelData.accountId || "")
                        const apath = String(acctRow.modelData.path || "")
                        if (root.provider === "google") {
                            CalendarState.disconnectGoogleAccount(aid, apath)
                        } else {
                            CalendarState.disconnectMicrosoftAccount(aid, apath)
                        }
                    }
                }
            }
        }
    }
}

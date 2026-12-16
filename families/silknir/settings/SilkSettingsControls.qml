pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Reusable lightweight Silksong settings primitives with per-option Modified indicators,
// individual Reset buttons and section-level Reset controls. Zero GPU effects or literals.
QtObject {
    id: root

    readonly property SilkSettingsFieldControls _fields: SilkSettingsFieldControls {}
    readonly property Component sliderRow: root._fields.sliderRow
    readonly property Component textRow: root._fields.textRow
    readonly property Component actionRow: root._fields.actionRow
    readonly property Component noticeBanner: root._fields.noticeBanner

    readonly property Component sectionHeader: Component {
        RowLayout {
            id: hdr
            property string title: ""
            property bool canReset: false
            signal resetRequested()

            Layout.fillWidth: true
            Layout.topMargin: 6
            spacing: 8

            Rectangle {
                width: 6
                height: 6
                rotation: 45
                color: SilkStyle.colorAmber
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: hdr.title
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeFootnote
                font.weight: Font.DemiBold
                font.letterSpacing: 1.0
                color: SilkStyle.colorAmber
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: SilkStyle.colorThread
            }

            Rectangle {
                visible: hdr.canReset
                implicitWidth: secRstRow.implicitWidth + 12
                implicitHeight: 22
                radius: SilkStyle.radiusChip
                color: secRstMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: secRstMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                RowLayout {
                    id: secRstRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "restart_alt"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorAmber
                    }

                    Text {
                        text: Translation.tr("Reset section")
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorBone
                    }
                }

                MouseArea {
                    id: secRstMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: hdr.resetRequested()
                }
            }
        }
    }

    readonly property Component toggleRow: Component {
        Rectangle {
            id: toggleItem
            property string title: ""
            property string subtitle: ""
            property bool checked: false
            property bool effectiveOn: checked
            property string statusTag: ""
            property bool tagWarn: false
            property bool interactive: true
            property bool modified: false

            signal toggled()
            signal resetRequested()

            Layout.fillWidth: true
            implicitHeight: toggleContent.implicitHeight + 16
            radius: SilkStyle.radiusRow
            clip: true
            opacity: toggleItem.interactive ? 1.0 : 0.56
            color: (rowMouse.containsMouse && toggleItem.interactive) ? SilkStyle.fillHover : SilkStyle.fillQuiet
            border.width: 1
            border.color: toggleItem.modified
                ? SilkStyle.colorAmber
                : (toggleItem.effectiveOn
                    ? ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.48)
                    : SilkStyle.colorThread)

            Rectangle {
                visible: toggleItem.modified
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                color: SilkStyle.colorAmber
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                enabled: toggleItem.interactive
                hoverEnabled: true
                cursorShape: toggleItem.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: toggleItem.toggled()
            }

            RowLayout {
                id: toggleContent
                anchors.fill: parent
                anchors.margins: 8
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            visible: toggleItem.modified
                            width: 6
                            height: 6
                            rotation: 45
                            color: SilkStyle.colorAmber
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            Layout.fillWidth: true
                            text: toggleItem.title
                            elide: Text.ElideRight
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeMeta
                            font.weight: Font.DemiBold
                            color: SilkStyle.colorSilk
                        }

                        Rectangle {
                            visible: toggleItem.statusTag.length > 0
                            implicitWidth: tagText.implicitWidth + 10
                            implicitHeight: tagText.implicitHeight + 4
                            radius: SilkStyle.radiusChip
                            color: toggleItem.tagWarn
                                ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.24)
                                : SilkStyle.fillActive
                            border.width: 1
                            border.color: toggleItem.tagWarn ? SilkStyle.colorCrimson : SilkStyle.colorAmber

                            Text {
                                id: tagText
                                anchors.centerIn: parent
                                text: toggleItem.statusTag
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeMicro
                                color: SilkStyle.colorSilk
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: toggleItem.subtitle.length > 0
                        text: toggleItem.subtitle
                        wrapMode: Text.WordWrap
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorMute
                    }
                }

                Rectangle {
                    visible: toggleItem.modified
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignVCenter
                    radius: SilkStyle.radiusChip
                    color: rstMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: rstMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                    Text {
                        anchors.centerIn: parent
                        text: "restart_alt"
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeMeta
                        color: SilkStyle.colorAmber
                    }

                    MouseArea {
                        id: rstMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: toggleItem.resetRequested()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 20
                    Layout.alignment: Qt.AlignVCenter
                    radius: 10
                    color: toggleItem.effectiveOn
                        ? ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.34)
                        : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: toggleItem.effectiveOn ? SilkStyle.colorAmber : SilkStyle.colorThread

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        anchors.verticalCenter: parent.verticalCenter
                        x: toggleItem.effectiveOn ? parent.width - width - 3 : 3
                        color: toggleItem.effectiveOn ? SilkStyle.colorSilk : SilkStyle.colorMute
                    }
                }
            }
        }
    }

    readonly property Component choiceRow: Component {
        Rectangle {
            id: choiceItem
            property string title: ""
            property string subtitle: ""
            property var options: []
            property string currentValue: ""
            property bool modified: false

            signal picked(string value)
            signal resetRequested()

            Layout.fillWidth: true
            implicitHeight: choiceCol.implicitHeight + 18
            radius: SilkStyle.radiusRow
            clip: true
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: choiceItem.modified ? SilkStyle.colorAmber : SilkStyle.colorThread

            Rectangle {
                visible: choiceItem.modified
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                color: SilkStyle.colorAmber
            }

            ColumnLayout {
                id: choiceCol
                anchors.fill: parent
                anchors.margins: 9
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 7

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        visible: choiceItem.modified
                        width: 6
                        height: 6
                        rotation: 45
                        color: SilkStyle.colorAmber
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        Layout.fillWidth: true
                        text: choiceItem.title
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMeta
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                    }

                    Rectangle {
                        visible: choiceItem.modified
                        implicitWidth: chRstLbl.implicitWidth + 12
                        implicitHeight: 22
                        radius: SilkStyle.radiusChip
                        color: chRstMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                        border.width: 1
                        border.color: chRstMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                        Text {
                            id: chRstLbl
                            anchors.centerIn: parent
                            text: Translation.tr("Reset")
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeMicro
                            color: SilkStyle.colorAmber
                        }

                        MouseArea {
                            id: chRstMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: choiceItem.resetRequested()
                        }
                    }
                }

                Text {
                    visible: choiceItem.subtitle.length > 0
                    Layout.fillWidth: true
                    text: choiceItem.subtitle
                    wrapMode: Text.WordWrap
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorMute
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: choiceItem.options

                        Rectangle {
                            id: pill
                            required property var modelData
                            readonly property string pillId: String(pill.modelData?.id ?? "")
                            readonly property bool active: choiceItem.currentValue === pill.pillId

                            implicitWidth: Math.max(68, pillTxt.implicitWidth + 18)
                            implicitHeight: 28
                            radius: SilkStyle.radiusChip
                            color: pill.active
                                ? SilkStyle.fillActive
                                : (pillMouse.containsMouse ? SilkStyle.fillHover : "transparent")
                            border.width: 1
                            border.color: pill.active ? SilkStyle.colorAmber : SilkStyle.colorThread

                            Text {
                                id: pillTxt
                                anchors.centerIn: parent
                                text: String(pill.modelData?.label ?? pill.pillId)
                                font.family: SilkStyle.fontBody
                                font.pixelSize: SilkStyle.typeFootnote
                                font.weight: pill.active ? Font.DemiBold : Font.Normal
                                color: pill.active ? SilkStyle.colorSilk : SilkStyle.colorBone
                            }

                            MouseArea {
                                id: pillMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: choiceItem.picked(pill.pillId)
                            }
                        }
                    }
                }
            }
        }
    }
}

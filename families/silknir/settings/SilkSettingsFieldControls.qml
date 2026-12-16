pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core
import qs.modules.silknir.capsules

// Secondary settings row primitives (sliderRow, textRow, actionRow, noticeBanner)
// re-exported through SilkSettingsControls.qml to keep every QML module compact (< 400 lines).
QtObject {
    id: root

    readonly property Component sliderRow: Component {
        Rectangle {
            id: slItem
            property string title: ""
            property string subtitle: ""
            property real value: 0
            property real minValue: 0
            property real maxValue: 100
            property real stepSize: 1
            property string valueText: ""
            property bool interactive: true
            property bool modified: false

            signal moved(real nextValue)
            signal resetRequested()

            Layout.fillWidth: true
            implicitHeight: slCol.implicitHeight + 18
            radius: SilkStyle.radiusRow
            clip: true
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: slItem.modified ? SilkStyle.colorAmber : SilkStyle.colorThread

            Rectangle {
                visible: slItem.modified
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                color: SilkStyle.colorAmber
            }

            ColumnLayout {
                id: slCol
                anchors.fill: parent
                anchors.margins: 9
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        visible: slItem.modified
                        width: 6
                        height: 6
                        rotation: 45
                        color: SilkStyle.colorAmber
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        Layout.fillWidth: true
                        text: slItem.title
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMeta
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                    }

                    Rectangle {
                        visible: slItem.modified
                        implicitWidth: slRstLbl.implicitWidth + 12
                        implicitHeight: 22
                        radius: SilkStyle.radiusChip
                        color: slRstMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                        border.width: 1
                        border.color: slRstMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                        Text {
                            id: slRstLbl
                            anchors.centerIn: parent
                            text: Translation.tr("Reset")
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeMicro
                            color: SilkStyle.colorAmber
                        }

                        MouseArea {
                            id: slRstMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: slItem.resetRequested()
                        }
                    }
                }

                Text {
                    visible: slItem.subtitle.length > 0
                    Layout.fillWidth: true
                    text: slItem.subtitle
                    wrapMode: Text.WordWrap
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorMute
                }

                SilkSlider {
                    Layout.fillWidth: true
                    label: ""
                    value: slItem.value
                    minValue: slItem.minValue
                    maxValue: slItem.maxValue
                    stepSize: slItem.stepSize
                    interactive: slItem.interactive
                    valueText: slItem.valueText
                    onMoved: v => slItem.moved(v)
                }
            }
        }
    }

    readonly property Component textRow: Component {
        Rectangle {
            id: txtItem
            property string title: ""
            property string subtitle: ""
            property string value: ""
            property string placeholder: ""
            property bool colorPreview: false
            property string validationError: ""
            property bool modified: false

            signal committed(string value)
            signal resetRequested()

            Layout.fillWidth: true
            implicitHeight: txtCol.implicitHeight + 18
            radius: SilkStyle.radiusRow
            clip: true
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: txtItem.validationError.length > 0
                ? SilkStyle.colorCrimson
                : (txtItem.modified ? SilkStyle.colorAmber : SilkStyle.colorThread)

            Rectangle {
                visible: txtItem.modified
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 3
                color: SilkStyle.colorAmber
            }

            ColumnLayout {
                id: txtCol
                anchors.fill: parent
                anchors.margins: 9
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            spacing: 6
                            Rectangle {
                                visible: txtItem.modified
                                width: 6
                                height: 6
                                rotation: 45
                                color: SilkStyle.colorAmber
                                Layout.alignment: Qt.AlignVCenter
                            }
                            Text {
                                Layout.fillWidth: true
                                text: txtItem.title
                                elide: Text.ElideRight
                                font.family: SilkStyle.fontBody
                                font.pixelSize: SilkStyle.typeMeta
                                font.weight: Font.DemiBold
                                color: SilkStyle.colorSilk
                            }
                        }

                        Text {
                            visible: txtItem.subtitle.length > 0
                            Layout.fillWidth: true
                            text: txtItem.subtitle
                            wrapMode: Text.WordWrap
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            color: SilkStyle.colorMute
                        }
                    }

                    Rectangle {
                        visible: txtItem.colorPreview
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        radius: SilkStyle.radiusChip
                        color: SilkConfig.isValidHex(txtField.text) && txtField.text.trim().length > 0
                            ? Qt.color(txtField.text.trim().startsWith("#") ? txtField.text.trim() : ("#" + txtField.text.trim()))
                            : SilkStyle.colorAmber
                        border.width: 1
                        border.color: SilkStyle.colorPanelBorder
                    }

                    Rectangle {
                        Layout.preferredWidth: 168
                        Layout.preferredHeight: 28
                        radius: SilkStyle.radiusChip
                        color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.72)
                        border.width: 1
                        border.color: txtField.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

                        TextInput {
                            id: txtField
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            selectByMouse: true
                            font.family: SilkStyle.fontMono
                            font.pixelSize: SilkStyle.typeFootnote
                            color: SilkStyle.colorSilk
                            text: txtItem.value
                            onEditingFinished: txtItem.committed(txtField.text.trim())

                            Text {
                                visible: txtField.text.length === 0 && !txtField.activeFocus
                                anchors.verticalCenter: parent.verticalCenter
                                text: txtItem.placeholder
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeFootnote
                                color: SilkStyle.colorMute
                            }
                        }
                    }

                    Rectangle {
                        visible: txtItem.modified
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        radius: SilkStyle.radiusChip
                        color: tRstMa.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                        border.width: 1
                        border.color: tRstMa.containsMouse ? SilkStyle.colorAmber : SilkStyle.colorThread

                        Text {
                            anchors.centerIn: parent
                            text: "restart_alt"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeMeta
                            color: SilkStyle.colorAmber
                        }

                        MouseArea {
                            id: tRstMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: txtItem.resetRequested()
                        }
                    }
                }

                Text {
                    visible: txtItem.validationError.length > 0
                    Layout.fillWidth: true
                    text: txtItem.validationError
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorCrimson
                }
            }
        }
    }

    readonly property Component actionRow: Component {
        Rectangle {
            id: actionItem
            property string title: ""
            property string subtitle: ""
            property string buttonText: ""
            property string iconName: "chevron_right"
            property bool danger: false

            signal triggered()

            Layout.fillWidth: true
            implicitHeight: actionContent.implicitHeight + 16
            radius: SilkStyle.radiusRow
            color: actionMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
            border.width: 1
            border.color: actionMouse.containsMouse
                ? (actionItem.danger ? SilkStyle.colorCrimson : SilkStyle.colorAmber)
                : (actionItem.danger ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.50) : SilkStyle.colorThread)

            RowLayout {
                id: actionContent
                anchors.fill: parent
                anchors.margins: 8
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                Text {
                    text: actionItem.iconName
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeTitle
                    color: actionItem.danger ? SilkStyle.colorCrimson : SilkStyle.colorAmber
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: actionItem.title
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMeta
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: actionItem.subtitle.length > 0
                        text: actionItem.subtitle
                        wrapMode: Text.WordWrap
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorMute
                    }
                }

                Rectangle {
                    implicitWidth: btnTxt.implicitWidth + 16
                    implicitHeight: 26
                    radius: SilkStyle.radiusChip
                    color: actionItem.danger
                        ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.24)
                        : SilkStyle.fillActive
                    border.width: 1
                    border.color: actionItem.danger ? SilkStyle.colorCrimson : SilkStyle.colorAmber

                    Text {
                        id: btnTxt
                        anchors.centerIn: parent
                        text: actionItem.buttonText
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                    }
                }
            }

            MouseArea {
                id: actionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: actionItem.triggered()
            }
        }
    }

    readonly property Component noticeBanner: Component {
        Rectangle {
            id: noticeItem
            property string iconName: "info"
            property string title: ""
            property string subtitle: ""
            property bool warn: false

            Layout.fillWidth: true
            implicitHeight: noticeRow.implicitHeight + 16
            radius: SilkStyle.radiusRow
            color: noticeItem.warn
                ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.14)
                : ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.12)
            border.width: 1
            border.color: noticeItem.warn
                ? ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.62)
                : ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.52)

            RowLayout {
                id: noticeRow
                anchors.fill: parent
                anchors.margins: 8
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                Text {
                    text: noticeItem.iconName
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeTitle
                    color: noticeItem.warn ? SilkStyle.colorCrimson : SilkStyle.colorAmber
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        visible: noticeItem.title.length > 0
                        Layout.fillWidth: true
                        text: noticeItem.title
                        wrapMode: Text.WordWrap
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeMeta
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                    }

                    Text {
                        visible: noticeItem.subtitle.length > 0
                        Layout.fillWidth: true
                        text: noticeItem.subtitle
                        wrapMode: Text.WordWrap
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorBone
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.shared.background.widgets
import qs.modules.shared.background.widgets.instrument

Item {
    id: face
    required property var controller
    readonly property var c: face.controller
    // Reference-card logical design grid. px() applies the widget's scale once;
    // Qt applies the output DPR separately. No global font-size multiplier.
    clip: true
    Item {
        id: content
        anchors.fill: parent
        anchors.margins: face.c.px(13)
        clip: true
        RowLayout {
            id: headingRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: face.c.px(27)
            spacing: face.c.px(7)
            MaterialSymbol {
                text: "water_drop"; fill: 1
                color: face.c.waterInk
                iconSize: face.c.px(21)
            }
            StyledText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: face.c.settingsOpen ? Translation.tr("Hydration settings") : Translation.tr("Hydration")
                color: face.c.ink
                font.pixelSize: face.c.px(15)
                minimumPixelSize: face.c.px(11)
                fontSizeMode: Text.HorizontalFit
                font.weight: Font.DemiBold
                font.family: face.c.widgetTitleFamily
                elide: Text.ElideRight
            }
            StyledText {
                visible: !face.c.settingsOpen && content.width >= face.c.px(285)
                text: Qt.formatDate(face.c.now, Qt.locale().dateFormat(Locale.ShortFormat).indexOf("M") < Qt.locale().dateFormat(Locale.ShortFormat).indexOf("d") ? "MM/dd" : "dd/MM")
                color: face.c.muted
                font.family: face.c.widgetBodyFamily
                font.pixelSize: face.c.px(10)
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8 * face.c.scaleFactor
            }
            HydrationButton {
                visible: !face.c.settingsOpen
                label: Translation.tr("History")
                glyph: "history"; showLabel: true; compact: true; selected: true
                buttonWidth: 79; buttonHeight: 26; labelSize: 10; glyphSize: 15; labelWeight: Font.DemiBold
                scaleFactor: face.c.scaleFactor
                labelFamily: face.c.widgetBodyFamily
                ink: face.c.ink; accent: face.c.waterInk; backdrop: face.c.accentBackdrop
                enabled: face.c.interactable && face.c.loaded && !face.c.loadingError
                onClicked: face.c.openHistory()
            }
            HydrationButton {
                label: face.c.settingsOpen ? Translation.tr("Close settings") : Translation.tr("Settings")
                glyph: face.c.settingsOpen ? "check" : "settings"; compact: true
                buttonWidth: 26; buttonHeight: 26; glyphSize: 17
                scaleFactor: face.c.scaleFactor
                ink: face.c.ink; accent: face.c.waterInk; backdrop: face.c.accentBackdrop
                enabled: face.c.interactable
                onClicked: face.c.settingsOpen = !face.c.settingsOpen
            }
        }
        Loader {
            id: settings
            anchors.top: headingRow.bottom
            anchors.topMargin: face.c.px(9)
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            active: face.c.settingsOpen
            visible: active
            sourceComponent: HydrationSettings { controller: face.c }
        }
        Loader {
            anchors.top: headingRow.bottom
            anchors.topMargin: face.c.px(7)
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            active: !face.c.settingsOpen
            visible: active
            sourceComponent: Item {
                id: normal
                clip: true
                RowLayout {
                    id: heroRow
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: face.c.px(83)
                    spacing: face.c.px(13)
                    Item {
                        visible: !face.c.instrument
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: face.c.px(83)
                        Layout.preferredHeight: face.c.px(83)
                        Rectangle {
                            anchors.centerIn: parent
                            width: face.c.px(66)
                            height: width
                            radius: width / 2
                            gradient: Gradient {
                                GradientStop { position: 0; color: ColorUtils.applyAlpha(face.c.waterInk, 0.045) }
                                GradientStop { position: 1; color: ColorUtils.applyAlpha(face.c.waterInk, 0.18) }
                            }
                        }
                        CircularProgress {
                            anchors.centerIn: parent
                            implicitSize: face.c.px(83)
                            lineWidth: face.c.px(6)
                            value: face.c.progress
                            gapAngle: 0
                            enableAnimation: false
                            colPrimary: face.c.complete ? face.c.goodInk : face.c.waterInk
                            colSecondary: ColorUtils.applyAlpha(face.c.ink, 0.13)
                        }
                        Column {
                            anchors.centerIn: parent
                            spacing: face.c.px(1)
                            MaterialSymbol {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: face.c.complete ? "check" : "water_drop"
                                fill: 1; color: face.c.complete ? face.c.goodInk : face.c.waterInk
                                iconSize: face.c.px(16)
                            }
                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: face.c.loaded && !face.c.loadingError ? face.c.percent + "%" : "—"
                                color: face.c.ink
                                font.family: face.c.widgetNumbersFamily
                                font.pixelSize: face.c.px(16)
                                font.weight: Font.Bold
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: face.c.px(1)
                        StyledText {
                            Layout.fillWidth: true
                            text: Translation.tr("LOGGED TODAY")
                            color: face.c.muted
                            font.family: face.c.widgetBodyFamily
                            font.pixelSize: face.c.px(9)
                            font.letterSpacing: 0.55 * face.c.scaleFactor
                            elide: Text.ElideRight
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            StyledText {
                                Layout.fillWidth: true
                                text: face.c.loaded && !face.c.loadingError ? face.c.mlText(face.c.totalMl) : "—"
                                color: face.c.ink
                                font.family: face.c.widgetNumbersFamily
                                font.pixelSize: face.c.px(35)
                                minimumPixelSize: face.c.px(22)
                                fontSizeMode: Text.HorizontalFit
                                font.weight: Font.Bold
                                font.letterSpacing: -1 * face.c.scaleFactor
                            }
                            InstrumentLabel {
                                visible: face.c.instrument
                                text: face.c.percent + "%"
                                scaleFactor: face.c.scaleFactor
                                color: face.c.waterInk
                                strong: true
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: face.c.complete ? Translation.tr("%1 goal reached").arg(face.c.mlText(face.c.goalMl))
                                : Translation.tr("%1 left to reach %2").arg(face.c.mlText(face.c.remainingMl)).arg(face.c.mlText(face.c.goalMl))
                            color: face.c.complete ? face.c.goodInk : face.c.waterInk
                            font.family: face.c.widgetBodyFamily
                            font.pixelSize: face.c.px(10)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }
                Rectangle {
                    id: paceCard
                    anchors.top: heroRow.bottom
                    anchors.topMargin: face.c.px(6)
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: face.c.px(43)
                    radius: face.c.px(10)
                    color: ColorUtils.applyAlpha(face.c.ink, 0.055)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(face.c.ink, 0.10)
                    RowLayout {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: face.c.px(6)
                        anchors.leftMargin: face.c.px(8)
                        anchors.rightMargin: face.c.px(8)
                        spacing: face.c.px(5)
                        MaterialSymbol {
                            text: face.c.loadingError || face.c.savingError ? "error" : face.c.complete ? "check_circle" : face.c.behind || face.c.upcoming ? "schedule" : "check_circle"
                            color: face.c.paceInk
                            iconSize: face.c.px(14)
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: face.c.status
                            color: face.c.paceInk
                            font.family: face.c.widgetBodyFamily
                            font.pixelSize: face.c.px(11)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        StyledText {
                            visible: face.c.loaded && !face.c.loadingError && !face.c.savingError && !face.c.notice.length && !face.c.writing && !face.c.complete
                            text: face.c.upcoming ? Translation.tr("From %1").arg(face.c.hourText(face.c.startHour)) : Translation.tr("%1 expected").arg(face.c.mlText(face.c.expectedMl))
                            color: face.c.muted
                            font.family: face.c.widgetNumbersFamily
                            font.pixelSize: face.c.px(10)
                        }
                    }
                    Item {
                        id: progressSlot
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: face.c.px(9)
                        anchors.rightMargin: face.c.px(9)
                        anchors.bottomMargin: face.c.px(5)
                        height: face.c.px(10)
                        InstrumentScale {
                            anchors.fill: parent
                            visible: face.c.instrument
                            fraction: face.c.progress
                            divisions: 24
                            ink: face.c.ink
                            accent: face.c.waterInk
                            animated: false
                        }
                        Rectangle {
                            id: track
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: face.c.px(5)
                            radius: height / 2
                            visible: !face.c.instrument
                            color: ColorUtils.applyAlpha(face.c.ink, 0.15)
                            Rectangle {
                                width: track.width * face.c.progress
                                height: track.height
                                radius: track.radius
                                color: face.c.complete ? face.c.goodInk : face.c.waterInk
                            }
                        }
                        Rectangle {
                            visible: face.c.loaded && !face.c.loadingError && !face.c.complete && !face.c.upcoming
                            width: Math.max(2, face.c.px(2))
                            height: face.c.px(10)
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(parent.width - width, parent.width * face.c.expectedFraction - width / 2))
                            radius: width / 2
                            color: face.c.ink
                        }
                    }
                }
                RowLayout {
                    id: quickRow
                    anchors.top: paceCard.bottom
                    anchors.topMargin: face.c.px(8)
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: face.c.px(33)
                    spacing: face.c.px(5)
                    Repeater {
                        model: [face.c.customMl, 250, 500]
                        HydrationButton {
                            required property int modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: face.c.px(82)
                            label: "+" + modelData + " ml"
                            buttonHeight: 33; labelSize: 11; labelWeight: Font.DemiBold
                            labelFamily: face.c.widgetNumbersFamily
                            scaleFactor: face.c.scaleFactor
                            ink: face.c.ink; accent: face.c.waterInk; backdrop: face.c.accentBackdrop
                            selected: true
                            enabled: face.c.canLog
                            Accessible.name: Translation.tr("Log %1 ml").arg(modelData)
                            onClicked: face.c.change("add", modelData)
                        }
                    }
                    HydrationButton {
                        label: Translation.tr("Undo last intake"); glyph: "undo"
                        buttonWidth: 34; buttonHeight: 33; glyphSize: 15
                        scaleFactor: face.c.scaleFactor
                        ink: face.c.ink; accent: face.c.waterInk; backdrop: face.c.accentBackdrop
                        enabled: face.c.canUndo
                        onClicked: face.c.change("undo", 0)
                    }
                }
                Rectangle {
                    id: divider
                    anchors.top: quickRow.bottom
                    anchors.topMargin: face.c.px(8)
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: ColorUtils.applyAlpha(face.c.ink, 0.10)
                }
                RowLayout {
                    anchors.top: divider.bottom
                    anchors.topMargin: face.c.px(5)
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: face.c.px(8)
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: face.c.px(3)
                        StyledText {
                            Layout.fillWidth: true
                            text: (face.c.entries.length === 1 ? Translation.tr("%1 intake today") : Translation.tr("%1 intakes today")).arg(face.c.entries.length)
                            color: face.c.ink
                            font.family: face.c.widgetBodyFamily
                            font.pixelSize: face.c.px(11)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: face.c.lastEntry ? Translation.tr("Last: +%1 ml · %2").arg(face.c.lastEntry.ml).arg(face.c.lastTime(face.c.lastEntry.time)) : Translation.tr("No intakes logged")
                            color: face.c.muted
                            font.family: face.c.widgetBodyFamily
                            font.pixelSize: face.c.px(10)
                            elide: Text.ElideRight
                        }
                    }
                    Row {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: face.c.px(3)
                        Accessible.name: Translation.tr("Progress over the last seven days")
                        Repeater {
                            model: face.c.trend
                            Column {
                                id: dayBar
                                required property var modelData
                                spacing: face.c.px(2)
                                Accessible.name: dayBar.modelData.label + ": " + face.c.mlText(dayBar.modelData.ml)
                                Rectangle {
                                    id: capsule
                                    width: face.c.px(13)
                                    height: face.c.px(25)
                                    radius: face.c.px(3)
                                    color: ColorUtils.applyAlpha(face.c.ink, 0.08)
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.bottom: parent.bottom
                                        width: parent.width
                                        height: Math.max(0, parent.height * Math.min(1, dayBar.modelData.ml / Math.max(1, face.c.goalMl)))
                                        visible: dayBar.modelData.ml > 0
                                        radius: Math.min(face.c.px(3), height / 2)
                                        color: dayBar.modelData.ml >= face.c.goalMl ? ColorUtils.mix(face.c.waterInk, face.c.goodInk, 0.67) : face.c.waterInk
                                        opacity: dayBar.modelData.today ? 1 : 0.64
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: capsule.radius
                                        visible: dayBar.modelData.today
                                        color: "transparent"
                                        border.width: 1
                                        border.color: ColorUtils.applyAlpha(face.c.waterInk, 0.6)
                                    }
                                    StyledText {
                                        visible: dayBar.modelData.ml > face.c.goalMl * 3
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.top: parent.top
                                        text: "↑"
                                        color: face.c.ink
                                        font.weight: Font.Bold
                                        font.pixelSize: face.c.px(9)
                                    }
                                }
                                StyledText {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: dayBar.modelData.label
                                    color: dayBar.modelData.today ? face.c.waterInk : face.c.muted
                                    font.family: face.c.widgetNumbersFamily
                                    font.pixelSize: face.c.px(9)
                                    font.weight: dayBar.modelData.today ? Font.Bold : Font.Normal
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

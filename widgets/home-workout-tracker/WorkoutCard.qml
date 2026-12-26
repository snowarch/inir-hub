pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import "WorkoutHistoryMath.js" as H

Item {
    id: face
    required property var controller
    readonly property var c: controller
    clip: true
    component Label: StyledText {
        color: face.c.ink
        font.family: face.c.widgetBodyFamily
        font.pixelSize: face.c.px(11)
        elide: Text.ElideRight
    }
    component Action: WorkoutButton {
        scaleFactor: face.c.scaleFactor
        ink: face.c.ink
        accent: face.c.accent(face.c.selected)
        backdrop: face.c.accentBackdrop
        labelFamily: face.c.widgetBodyFamily
        enabled: face.c.interactable
        labelWeight: Font.DemiBold
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: face.c.px(13)
        spacing: face.c.px(7)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: face.c.px(27)
            spacing: face.c.px(6)
            MaterialSymbol { text: "fitness_center"; color: face.c.accent(face.c.selected); iconSize: face.c.px(21) }
            Label {
                Layout.fillWidth: true; Layout.minimumWidth: 0
                text: face.c.settingsOpen ? face.c.tr("Settings") : face.c.tr("Home workout")
                font.family: face.c.widgetTitleFamily
                font.pixelSize: face.c.px(15); font.weight: Font.DemiBold
                fontSizeMode: Text.HorizontalFit; minimumPixelSize: face.c.px(11)
            }
            Action {
                visible: !face.c.settingsOpen
                label: face.c.tr("History"); glyph: "history"; showLabel: true; compact: true
                buttonWidth: 80; labelSize: 10; selected: true
                enabled: face.c.interactable && face.c.loaded && !face.c.loadingError
                onClicked: face.c.historyOpen = true
            }
            Action {
                label: face.c.tr(face.c.settingsOpen ? "Close settings" : "Settings")
                glyph: face.c.settingsOpen ? "check" : "settings"
                compact: true; buttonWidth: 26
                onClicked: face.c.settingsOpen = !face.c.settingsOpen
            }
        }
        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: !face.c.settingsOpen
            visible: active
            sourceComponent: ColumnLayout {
                spacing: face.c.px(5)
                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: face.c.tr("Today") + " · " + H.dateLabel(H.key(face.c.now),Qt.locale(),true)
                        color: face.c.muted; font.pixelSize: face.c.px(10); font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }
                    Label {
                        text: face.c.completed + "/" + face.c.visibleExercises.length + " " + face.c.tr("Daily targets").toLowerCase(); visible: face.c.visibleExercises.length > 0
                        color: face.c.completed===face.c.visibleExercises.length ? face.c.good : face.c.muted
                        font.pixelSize: face.c.px(10)
                    }
                }
                Flickable {
                    id: homeList
                    visible: face.c.visibleExercises.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(5,face.c.visibleExercises.length)*face.c.px(34)+Math.max(0,Math.min(5,face.c.visibleExercises.length)-1)*face.c.px(5)
                    clip: true; boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: listed.implicitHeight
                    ScrollBar.vertical: ScrollBar {
                        policy: face.c.visibleExercises.length>5 ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                        width: face.c.px(5)
                        contentItem: Rectangle { radius:width/2; color:ColorUtils.applyAlpha(face.c.ink,0.40) }
                        background: Rectangle { color: "transparent" }
                    }
                    ColumnLayout {
                        id: listed
                        width: homeList.width - (homeList.contentHeight>homeList.height ? face.c.px(8) : 0)
                        spacing: face.c.px(5)
                        Repeater {
                            model: face.c.visibleExercises
                            delegate: Button {
                                id: exerciseRow
                                required property var modelData
                                readonly property string exerciseId: modelData.id
                                readonly property int value: face.c.totals[exerciseId] ?? 0
                                readonly property int goal: face.c.goals[exerciseId] ?? 1
                                readonly property bool chosen: face.c.selected===exerciseId
                                readonly property bool complete: value>=goal
                                readonly property color role: complete ? face.c.good : face.c.accent(exerciseId)
                                Layout.fillWidth: true
                                Layout.preferredHeight: face.c.px(34)
                                padding: 0
                                hoverEnabled: true
                                autoRepeat: false
                                focusPolicy: Qt.StrongFocus
                                enabled: face.c.interactable
                                Accessible.name: face.c.name(exerciseId)+" "+value+"/"+goal+" "+face.c.unit(exerciseId)
                                onClicked: face.c.select(exerciseId)
                                background: Rectangle {
                                    radius: face.c.px(8)
                                    color: ColorUtils.applyAlpha(exerciseRow.chosen ? exerciseRow.role : face.c.ink,
                                        exerciseRow.down ? 0.27 : exerciseRow.chosen ? 0.13 : exerciseRow.hovered ? 0.09 : 0.035)
                                    border.width: exerciseRow.visualFocus ? 2 : 1
                                    border.color: exerciseRow.chosen || exerciseRow.visualFocus ? ColorUtils.applyAlpha(exerciseRow.role,0.65) : ColorUtils.applyAlpha(face.c.ink,0.08)
                                }
                                contentItem: RowLayout {
                                    spacing: face.c.px(7)
                                    Rectangle {
                                        Layout.leftMargin: face.c.px(7)
                                        Layout.alignment: Qt.AlignVCenter
                                        Layout.preferredWidth: face.c.px(24); Layout.preferredHeight: face.c.px(24)
                                        radius: face.c.px(7); color: ColorUtils.applyAlpha(exerciseRow.role,0.14)
                                        MaterialSymbol { anchors.centerIn: parent; text: exerciseRow.complete ? "check" : exerciseRow.modelData.icon; color: exerciseRow.role; iconSize: face.c.px(15) }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        spacing: face.c.px(3)
                                        Label { Layout.fillWidth: true; textFormat: Text.PlainText; text: face.c.name(exerciseRow.exerciseId); font.weight: exerciseRow.chosen ? Font.DemiBold : Font.Normal; font.pixelSize: face.c.px(11) }
                                        Rectangle {
                                            Layout.fillWidth: true; Layout.preferredHeight: face.c.px(3)
                                            color: ColorUtils.applyAlpha(face.c.ink,0.10)
                                            radius: height/2
                                            Rectangle { anchors.left: parent.left; height: parent.height; width: Math.min(1,exerciseRow.value/exerciseRow.goal)*parent.width; radius: height/2; color: exerciseRow.role }
                                        }
                                    }
                                    Label {
                                        Layout.preferredWidth: face.c.px(108)
                                        Layout.rightMargin: face.c.px(8)
                                        horizontalAlignment: Text.AlignRight
                                        text: face.c.loaded && !face.c.loadingError ? exerciseRow.value+"/"+exerciseRow.goal+" "+face.c.unit(exerciseRow.exerciseId) : "—"
                                        font.family: face.c.widgetNumbersFamily
                                        font.pixelSize: face.c.px(11)
                                        color: exerciseRow.complete ? exerciseRow.role : face.c.ink
                                    }
                                }
                            }
                        }
                    }
                }
                ColumnLayout {
                    visible: face.c.visibleExercises.length === 0
                    Layout.fillWidth: true; Layout.fillHeight: true
                    spacing: face.c.px(5)
                    MaterialSymbol { Layout.alignment: Qt.AlignHCenter; text: "fitness_center"; color: face.c.muted; iconSize: face.c.px(24) }
                    Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: face.c.tr("No exercises shown"); font.weight: Font.DemiBold }
                    Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: face.c.tr(face.c.activeExercises.length===0?"No active exercises. Add or restore one.":"Choose exercises in Settings. Your history and targets stay saved."); wrapMode: Text.WordWrap; elide: Text.ElideNone; color: face.c.muted; font.pixelSize: face.c.px(10) }
                }
                Item { Layout.fillHeight: true; visible: face.c.visibleExercises.length > 0 }
                Rectangle {
                    visible: face.c.visibleExercises.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: face.c.px(77)
                    color: ColorUtils.applyAlpha(face.c.accent(face.c.selected),0.07)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(face.c.accent(face.c.selected),0.16)
                    radius: face.c.px(10)
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: face.c.px(8); spacing: face.c.px(4)
                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                Layout.fillWidth: true
                                textFormat: Text.PlainText; text: face.c.tr("Log")+" · "+face.c.name(face.c.selected)
                                font.weight: Font.DemiBold; color: face.c.accent(face.c.selected)
                            }
                            Label {
                                text: face.c.selectedEntries.length+" "+face.c.tr(face.c.selectedEntries.length===1?"set":"sets")
                                color: face.c.muted; font.pixelSize: face.c.px(10)
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: face.c.px(4)
                            Action {
                                readonly property int amount: face.c.isTimed(face.c.selected)?15:5
                                Layout.fillWidth: true
                                label: "+"+amount+" "+(amount===1&&!face.c.isTimed(face.c.selected)?face.c.tr("Rep").toLowerCase():face.c.unit(face.c.selected))
                                buttonHeight:31; buttonWidth:0; labelSize:11; selected:true
                                enabled:face.c.canLog
                                onClicked:face.c.submit("add",amount)
                            }
                            Action {
                                readonly property int amount: face.c.isTimed(face.c.selected)?30:10
                                Layout.fillWidth: true
                                label: "+"+amount+" "+(amount===1&&!face.c.isTimed(face.c.selected)?face.c.tr("Rep").toLowerCase():face.c.unit(face.c.selected))
                                buttonHeight:31; buttonWidth:0; labelSize:11; selected:true
                                enabled:face.c.canLog
                                onClicked:face.c.submit("add",amount)
                            }
                            Action {
                                readonly property int amount:face.c.steps[face.c.selected]??1
                                visible:face.c.isTimed(face.c.selected)?amount!==15&&amount!==30:amount!==5&&amount!==10
                                Layout.fillWidth: true
                                label: "+"+amount+" "+(amount===1&&!face.c.isTimed(face.c.selected)?face.c.tr("Rep").toLowerCase():face.c.unit(face.c.selected))
                                buttonHeight:31; buttonWidth:0; labelSize:11; selected:true
                                enabled:face.c.canLog
                                onClicked:face.c.submit("add",amount)
                            }
                            Action {
                                label: face.c.tr("Undo"); glyph: "undo"; compact: true
                                buttonWidth: 31; buttonHeight: 31
                                enabled: face.c.canUndo
                                onClicked: face.c.submit("undo",0)
                            }
                        }
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: face.c.status.length ? face.c.status : face.c.entries.filter(e=>face.c.visibility[e.exercise]).length+" "+face.c.tr(face.c.entries.filter(e=>face.c.visibility[e.exercise]).length===1?"set":"sets")+" · "+face.c.tr("Today").toLowerCase()
                    color: face.c.loadingError || face.c.savingError || face.c.notice.length ? face.c.warning : face.c.muted
                    font.pixelSize: face.c.px(10)
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: face.c.settingsOpen
            visible: active
            sourceComponent: WorkoutSettings { controller: face.c }
        }
    }
}

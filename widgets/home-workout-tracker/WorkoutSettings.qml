pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

ColumnLayout {
    id: form
    required property var controller
    readonly property var c: controller
    spacing: c.px(5)
    property bool creating: false
    property bool managing: false
    property bool confirming: false
    property bool manageArchived: false
    property string manageId: ""
    readonly property var managedItems: manageArchived ? c.archivedExercises : c.activeExercises
    readonly property var manageSelected: managedItems.find(e=>e.id===manageId) ?? managedItems[0] ?? null
    readonly property bool canDelete: c.loaded && !c.loadingError && c.catalogue.ok && !c.writing && c.interactable
    property string confirmKind: ""
    property string confirmId: ""
    property int confirmCount: 0
    property string confirmError: ""
    function beginManagement(): void {
        manageArchived=c.activeExercises.length===0
        manageId=c.settingsExercise
        managing=true
    }
    function finishManagement(): void {
        if(c.activeExercises.length && !c.activeExercises.some(e=>e.id===c.settingsExercise)) c.selectSettings(c.activeExercises[0].id)
        managing=false
        confirming=false
    }
    function prepare(kind: string): void {
        if(!manageSelected) return
        confirmKind=kind
        confirmId=manageSelected.id
        confirmCount=c.countFor(confirmId)
        confirmError=""
        c.deletionState="idle"
        confirming=true
    }
    function confirmAction(): void {
        if(confirmKind==="archive") {
            if(c.setArchived(confirmId,true)) confirming=false
            else confirmError="Could not save"
        } else if(!c.deleteCustom(confirmId,confirmCount)) {
            confirmError=c.countFor(confirmId)!==confirmCount?"Records changed. Cancel and review again.":"Could not delete exercise"
        }
    }
    Connections {
        target: form.c
        function onDeletionStateChanged() {
            if(!form.confirming) return
            if(form.c.deletionState==="success") { form.confirming=false; form.manageId=""; form.confirmError="" }
            else if(form.c.deletionState==="changed") form.confirmError="Records changed. Cancel and review again."
            else if(form.c.deletionState==="error") form.confirmError="Could not delete exercise"
        }
    }
    property string newUnit: "reps"
    property string creationError: ""
    property bool newShown: true
    Timer {
        id: revealTimer
        interval: 0
        onTriggered: {
            const index=form.c.activeExercises.findIndex(e=>e.id===form.c.settingsExercise)
            if(index>=0) catalogueList.contentY=Math.max(0,Math.min(catalogueList.contentHeight-catalogueList.height,index*form.c.px(31)))
        }
    }
    component Label: StyledText {
        color: form.c.ink; font.family: form.c.widgetBodyFamily; font.pixelSize: form.c.px(11)
        elide: Text.ElideRight
    }
    component Action: WorkoutButton {
        scaleFactor: form.c.scaleFactor
        ink: form.c.ink; accent: form.c.accent(form.c.settingsExercise); backdrop: form.c.accentBackdrop
        labelFamily: form.c.widgetBodyFamily; compact: true; enabled: form.c.interactable
    }
    component SettingRow: RowLayout {
        id: row
        required property string caption
        required property string key
        required property int current
        Layout.fillWidth: true
        Label { Layout.fillWidth: true; Layout.minimumWidth: 0; text: row.caption; fontSizeMode: Text.HorizontalFit; minimumPixelSize: form.c.px(9) }
        Action {
            label: form.c.tr("Decrease")+" "+row.caption; glyph: "remove"; buttonWidth: 27
            enabled: form.c.interactable && row.current>1
            onClicked: form.c.setValue(row.key,String(row.current-1))
        }
        TextField {
            id: field
            Layout.preferredWidth: form.c.px(62); Layout.preferredHeight: form.c.px(26)
            color: form.c.ink; font.family: form.c.widgetNumbersFamily; font.pixelSize: form.c.px(11)
            horizontalAlignment: TextInput.AlignHCenter; selectByMouse: true
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 1; top: form.c.maxFor(form.c.settingsExercise) }
            text: String(row.current)
            background: Rectangle {
                radius: form.c.px(7); color: ColorUtils.applyAlpha(form.c.ink,0.08)
                border.width: field.activeFocus?2:1
                border.color: field.acceptableInput?form.c.accent(form.c.settingsExercise):form.c.warning
            }
            Accessible.name: row.caption+" "+form.c.unit(form.c.settingsExercise)
            onEditingFinished: {
                form.c.setValue(row.key,text)
                text=Qt.binding(()=>String(row.current))
            }
        }
        Label {
            text: form.c.unit(form.c.settingsExercise); color: form.c.muted
            Layout.preferredWidth: form.c.px(24)
            horizontalAlignment: Text.AlignHCenter; font.pixelSize: form.c.px(9)
        }
        Action {
            label: form.c.tr("Increase")+" "+row.caption; glyph: "add"; buttonWidth: 27
            enabled: form.c.interactable && row.current<form.c.maxFor(form.c.settingsExercise)
            onClicked: form.c.setValue(row.key,String(row.current+1))
        }
    }
    ColumnLayout {
        visible: !form.creating && !form.managing
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: form.c.px(5)
        RowLayout {
            Layout.fillWidth: true
            Label { Layout.fillWidth: true; text: form.c.tr("Exercise"); color: form.c.muted }
            Label { text: form.c.tr("Show on home"); color: form.c.muted; font.pixelSize: form.c.px(10) }
        }
        Flickable {
            id: catalogueList
            Layout.fillWidth: true
            visible: form.c.activeExercises.length>0
            Layout.preferredHeight: form.c.px(Math.max(0,Math.min(5,form.c.activeExercises.length)*32-5))
            clip: true; boundsBehavior: Flickable.StopAtBounds
            contentWidth: width; contentHeight: catalogueRows.implicitHeight
            ScrollBar.vertical: ScrollBar {
                policy: form.c.activeExercises.length>5 ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                width: form.c.px(5)
                contentItem: Rectangle { radius:width/2; color:ColorUtils.applyAlpha(form.c.ink,0.40) }
                background: Rectangle { color: "transparent" }
            }
            ColumnLayout {
                id: catalogueRows
                width: catalogueList.width - (catalogueList.contentHeight>catalogueList.height ? form.c.px(9) : 0)
                spacing: form.c.px(5)
                Repeater {
                    model: form.c.activeExercises
                    delegate: RowLayout {
                        id: exerciseOption
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: form.c.px(5)
                        Action {
                            Layout.fillWidth: true
                            label: form.c.name(exerciseOption.modelData.id)
                            glyph: exerciseOption.modelData.icon
                            showLabel: true
                            selected: form.c.settingsExercise===exerciseOption.modelData.id
                            labelSize: 10; maxLabelWidth: form.c.px(235)
                            accent: form.c.accent(exerciseOption.modelData.id)
                            enabled: form.c.interactable
                            onClicked: form.c.selectSettings(exerciseOption.modelData.id)
                        }
                        Action {
                            label: form.c.tr(form.c.visibility[exerciseOption.modelData.id] ? "Hide" : "Show")+" "+form.c.name(exerciseOption.modelData.id)
                            glyph: form.c.visibility[exerciseOption.modelData.id] ? "check_box" : "check_box_outline_blank"
                            compact: true; buttonWidth: 29; showLabel: false
                            selected: form.c.visibility[exerciseOption.modelData.id] === true
                            accent: form.c.accent(exerciseOption.modelData.id)
                            onClicked: form.c.setShown(exerciseOption.modelData.id,!form.c.visibility[exerciseOption.modelData.id])
                        }
                    }
                }
            }
        }
        Label { visible: form.c.activeExercises.length>0; Layout.fillWidth: true; text: form.c.tr("Tap an exercise to edit its amounts"); color: form.c.muted; font.pixelSize: form.c.px(9) }
        Label { visible: form.c.activeExercises.length>0; Layout.fillWidth: true; textFormat: Text.PlainText; text: form.c.tr("Settings for")+": "+form.c.name(form.c.settingsExercise); font.weight: Font.DemiBold; color: form.c.accent(form.c.settingsExercise) }
        SettingRow { visible: form.c.activeExercises.length>0; caption: form.c.tr("Personal goal"); key: "goal_"+form.c.settingsExercise; current: form.c.goals[form.c.settingsExercise] ?? 1 }
        SettingRow { visible: form.c.activeExercises.length>0; caption: form.c.tr("Amount per tap"); key: "step_"+form.c.settingsExercise; current: form.c.steps[form.c.settingsExercise] ?? 1 }
        RowLayout {
            Layout.fillWidth: true
            Label { Layout.fillWidth: true; text: form.c.tr("Language") }
            Action { label: "Español"; selected: form.c.language==="es"; buttonWidth: 75; onClicked: form.c._setOutputValue("language","es") }
            Action { label: "English"; selected: form.c.language==="en"; buttonWidth: 75; onClicked: form.c._setOutputValue("language","en") }
        }
        Label {
            visible: form.c.activeExercises.length===0
            Layout.fillWidth:true; text:form.c.tr("No active exercises. Add or restore one.")
            wrapMode:Text.WordWrap; elide:Text.ElideNone; color:form.c.muted
        }
        RowLayout {
            Layout.fillWidth:true; spacing:form.c.px(5)
            Action {
                Layout.fillWidth: true
                label: form.c.tr("Add exercise"); glyph:"add"; showLabel:true; selected:true
                buttonHeight: 28; labelSize:10
                enabled: form.c.interactable && form.c.catalogue.ok && form.c.customExercises.length<form.c.customLimit
                onClicked: { form.creationError=""; form.newUnit="reps"; form.newShown=true; creationName.text=""; creationGoal.text="20"; creationStep.text="1"; form.creating=true }
            }
            Action {
                Layout.fillWidth:true; label:form.c.tr("Manage"); glyph:"tune"; showLabel:true
                buttonHeight:28; labelSize:10; onClicked:form.beginManagement()
            }
        }
        Item { Layout.fillHeight: true }
    }
    component EntryField: TextField {
        color: form.c.ink; font.family: form.c.widgetBodyFamily; font.pixelSize: form.c.px(12)
        selectByMouse: true
        Layout.preferredHeight: form.c.px(31)
        background: Rectangle {
            radius: form.c.px(8); color: ColorUtils.applyAlpha(form.c.ink,0.07)
            border.width: parent.activeFocus?2:1
            border.color: parent.activeFocus?form.c.accent(form.c.settingsExercise):ColorUtils.applyAlpha(form.c.ink,0.20)
        }
    }
    ColumnLayout {
        visible: form.creating
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: form.c.px(10)
        Label { Layout.fillWidth: true; text: form.c.tr("New exercise"); font.pixelSize: form.c.px(17); font.weight: Font.DemiBold }
        Label { Layout.fillWidth: true; text: form.c.tr("Exercise name"); color: form.c.muted }
        EntryField {
            id: creationName
            Layout.fillWidth: true
            placeholderText: form.c.tr("Exercise name")
            placeholderTextColor: form.c.muted
            maximumLength:40
            Accessible.name: form.c.tr("Exercise name")
            onTextEdited: form.creationError=""
        }
        Label { Layout.fillWidth: true; text: form.c.tr("Unit"); color: form.c.muted }
        RowLayout {
            Layout.fillWidth: true; spacing: form.c.px(5)
            Action {
                Layout.fillWidth: true; label:form.c.tr("Repetitions"); selected:form.newUnit==="reps"
                onClicked: if(form.newUnit!=="reps"){form.newUnit="reps";creationGoal.text="20";creationStep.text="1";form.creationError=""}
            }
            Action {
                Layout.fillWidth: true; label:form.c.tr("Seconds"); selected:form.newUnit==="seconds"
                onClicked: if(form.newUnit!=="seconds"){form.newUnit="seconds";creationGoal.text="60";creationStep.text="5";form.creationError=""}
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Label { Layout.fillWidth: true; text:form.c.tr("Personal goal") }
            EntryField {
                id: creationGoal
                Layout.preferredWidth:form.c.px(90)
                inputMethodHints:Qt.ImhDigitsOnly; horizontalAlignment:TextInput.AlignHCenter
                validator:IntValidator {bottom:1; top:form.newUnit==="seconds"?3600:1000}
                Accessible.name:form.c.tr("Personal goal")
            }
            Label { text:form.newUnit==="seconds"?"s":form.c.tr("reps"); color:form.c.muted; Layout.preferredWidth:form.c.px(24); font.pixelSize:form.c.px(10) }
        }
        RowLayout {
            Layout.fillWidth: true
            Label { Layout.fillWidth: true; text:form.c.tr("Amount per tap") }
            EntryField {
                id: creationStep
                Layout.preferredWidth:form.c.px(90)
                inputMethodHints:Qt.ImhDigitsOnly; horizontalAlignment:TextInput.AlignHCenter
                validator:IntValidator {bottom:1; top:form.newUnit==="seconds"?3600:1000}
                Accessible.name:form.c.tr("Amount per tap")
            }
            Label { text:form.newUnit==="seconds"?"s":form.c.tr("reps"); color:form.c.muted; Layout.preferredWidth:form.c.px(24); font.pixelSize:form.c.px(10) }
        }
        Action {
            Layout.fillWidth: true; label:form.c.tr("Show now"); glyph:form.newShown?"check_box":"check_box_outline_blank"
            showLabel:true; selected:form.newShown
            onClicked: form.newShown=!form.newShown
        }
        Label { Layout.fillWidth: true; text:form.c.tr("Name and unit are kept in history."); wrapMode:Text.WordWrap; elide:Text.ElideNone; color:form.c.muted; font.pixelSize:form.c.px(10) }
        Label {
            Layout.fillWidth: true; visible:form.creationError.length>0
            text:form.c.tr(form.creationError); wrapMode:Text.WordWrap; elide:Text.ElideNone
            color:form.c.warning
        }
        Item { Layout.fillHeight: true }
        RowLayout {
            Layout.fillWidth: true; spacing:form.c.px(6)
            Action { Layout.fillWidth:true;label:form.c.tr("Cancel");onClicked:form.creating=false }
            Action {
                Layout.fillWidth:true;label:form.c.tr("Create");glyph:"add";showLabel:true;selected:true
                onClicked:{
                    if(!creationGoal.acceptableInput||!creationStep.acceptableInput){form.creationError="Check the amount";return}
                    form.creationError=form.c.createExercise(creationName.text,form.newUnit,Number(creationGoal.text),Number(creationStep.text),form.newShown)
                    if(!form.creationError.length) { form.creating=false; revealTimer.restart() }
                }
            }
        }
    }
    ColumnLayout {
        visible: form.managing && !form.confirming
        Layout.fillWidth:true; Layout.fillHeight:true; spacing:form.c.px(7)
        RowLayout {
            Layout.fillWidth:true
            Label { Layout.fillWidth:true; text:form.c.tr("Manage exercises"); font.pixelSize:form.c.px(16); font.weight:Font.DemiBold }
            Action { label:form.c.tr("Back"); glyph:"arrow_back"; buttonWidth:28; onClicked:form.finishManagement() }
        }
        RowLayout {
            Layout.fillWidth:true
            Action { Layout.fillWidth:true;label:form.c.tr("Active")+" · "+form.c.activeExercises.length;selected:!form.manageArchived;onClicked:{form.manageArchived=false;form.manageId=""} }
            Action { Layout.fillWidth:true;label:form.c.tr("Archived")+" · "+form.c.archivedExercises.length;selected:form.manageArchived;onClicked:{form.manageArchived=true;form.manageId=""} }
        }
        Label { Layout.fillWidth:true; text:form.c.tr("Archive or restore exercises without losing history."); color:form.c.muted; wrapMode:Text.WordWrap; elide:Text.ElideNone; font.pixelSize:form.c.px(10) }
        Flickable {
            id: manageList
            Layout.fillWidth:true; Layout.fillHeight:true
            Layout.minimumHeight:form.c.px(72)
            clip:true; boundsBehavior:Flickable.StopAtBounds
            contentWidth:width; contentHeight:manageRows.implicitHeight
            ScrollBar.vertical: ScrollBar {
                policy:manageList.contentHeight>manageList.height?ScrollBar.AlwaysOn:ScrollBar.AlwaysOff
                width:form.c.px(5); contentItem:Rectangle {radius:width/2;color:ColorUtils.applyAlpha(form.c.ink,0.40)}
                background:Rectangle {color:"transparent"}
            }
            ColumnLayout {
                id:manageRows
                width:manageList.width-(manageList.contentHeight>manageList.height?form.c.px(8):0);spacing:form.c.px(5)
                Repeater {
                    model:form.managedItems
                    delegate: Action {
                        id: manageRow
                        required property var modelData
                        Layout.fillWidth:true
                        label:form.c.name(modelData.id); glyph:modelData.icon; showLabel:true
                        maxLabelWidth:form.c.px(255); selected:form.manageSelected?.id===modelData.id
                        accent:form.c.accent(modelData.id); buttonHeight:28
                        onClicked:form.manageId=modelData.id
                    }
                }
                Label {
                    visible:form.managedItems.length===0; Layout.fillWidth:true
                    horizontalAlignment:Text.AlignHCenter; color:form.c.muted
                    text:form.c.tr(form.manageArchived?"No archived exercises":"No active exercises")
                }
            }
        }
        Rectangle {
            visible:form.manageSelected!==null
            Layout.fillWidth:true; Layout.preferredHeight:form.c.px(34)
            radius:form.c.px(8); color:ColorUtils.applyAlpha(form.c.ink,0.06)
            RowLayout {
                anchors.fill:parent; anchors.margins:form.c.px(6)
                Label { Layout.fillWidth:true; text:form.manageSelected?.name??(form.manageSelected?form.c.name(form.manageSelected.id):""); textFormat:Text.PlainText; font.weight:Font.DemiBold }
                Label { text:form.manageSelected?form.c.countFor(form.manageSelected.id)+" "+form.c.tr(form.c.countFor(form.manageSelected.id)===1?"set":"sets"):""; color:form.c.muted; font.pixelSize:form.c.px(10) }
            }
        }
        Action {
            visible:!form.manageArchived && form.manageSelected!==null
            Layout.fillWidth:true;buttonHeight:31
            readonly property bool emptyCustom: form.manageSelected?.custom===true && form.canDelete && form.c.countFor(form.manageSelected.id)===0
            label:form.c.tr(emptyCustom?"Delete exercise":"Archive")
            glyph:emptyCustom?"delete_outline":"archive";showLabel:true
            accent:emptyCustom?form.c.warning:form.c.accent(form.manageSelected?.id??form.c.selected);selected:true
            enabled:form.c.interactable&&!form.c.writing
            onClicked:form.prepare(emptyCustom?"remove":"archive")
        }
        Action {
            visible:form.manageArchived && form.manageSelected!==null
            Layout.fillWidth:true;buttonHeight:31;label:form.c.tr("Restore");glyph:"unarchive";showLabel:true
            selected:true;enabled:form.c.interactable&&!form.c.writing
            onClicked:if(form.manageSelected){form.c.setArchived(form.manageSelected.id,false);form.manageId=""}
        }
        Action {
            visible:form.manageArchived && form.manageSelected?.custom===true
            Layout.fillWidth:true;buttonHeight:31;label:form.c.tr("Delete permanently");glyph:"delete_forever";showLabel:true
            accent:form.c.warning;enabled:form.canDelete
            onClicked:form.prepare("permanent")
        }
    }
    ColumnLayout {
        visible:form.confirming
        Layout.fillWidth:true;Layout.fillHeight:true;spacing:form.c.px(11)
        Item { Layout.fillHeight:true }
        MaterialSymbol {
            Layout.alignment:Qt.AlignHCenter; text:form.confirmKind==="archive"?"archive":"delete_forever"
            iconSize:form.c.px(40);color:form.confirmKind==="archive"?form.c.accent(form.confirmId):form.c.warning
        }
        Label {
            Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap;elide:Text.ElideNone
            font.pixelSize:form.c.px(17);font.weight:Font.DemiBold
            text:form.c.tr(form.confirmKind==="archive"?"Archive exercise?":form.confirmKind==="remove"?"Remove exercise?":"Permanently delete exercise?")
        }
        Label {
            Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.Wrap;elide:Text.ElideNone;textFormat:Text.PlainText
            text:form.c.name(form.confirmId);font.weight:Font.DemiBold;color:form.c.accent(form.confirmId)
        }
        Label {
            Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap;elide:Text.ElideNone
            color:form.c.muted
            text:form.c.tr(form.confirmKind==="archive"?"It will leave the home card and active list. Your records and targets will remain; restore it from Archived.":form.confirmKind==="remove"?"This custom exercise has no records. Its definition and targets will be removed.":"All records for this exercise, its definition and targets will be removed. This cannot be undone.")
        }
        Label {
            visible:form.confirmKind!=="archive"
            Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter
            text:form.c.tr("Records to delete")+": "+form.confirmCount
            font.weight:Font.DemiBold;color:form.c.warning
        }
        Label {
            visible:form.confirmError.length>0
            Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter;wrapMode:Text.WordWrap;elide:Text.ElideNone
            text:form.c.tr(form.confirmError);color:form.c.warning
        }
        Item { Layout.fillHeight:true }
        Action {
            Layout.fillWidth:true;buttonHeight:32;label:form.c.tr("Cancel")
            enabled:form.c.deletionState!=="busy";onClicked:form.confirming=false
        }
        Action {
            Layout.fillWidth:true;buttonHeight:32
            label:form.c.tr(form.c.deletionState==="busy"?"Deleting…":form.confirmKind==="archive"?"Archive":form.confirmKind==="remove"?"Delete exercise":"Delete permanently")
            accent:form.confirmKind==="archive"?form.c.accent(form.confirmId):form.c.warning
            glyph:form.confirmKind==="archive"?"archive":"delete_forever";showLabel:true;selected:true
            enabled:form.c.interactable&&!form.c.writing&&!form.confirmError.length
            onClicked:form.confirmAction()
        }
    }

}

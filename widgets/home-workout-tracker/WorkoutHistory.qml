pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import "WorkoutHistoryMath.js" as H

FloatingWindow {
    id: root
    required property var journalDays
    required property var goals
    required property var exercises
    required property string language
    required property date today
    readonly property string todayKey: H.key(today)
    readonly property var catalog: H.catalogue(exercises,journalDays)
    property string exercise: catalog[0]?.id ?? "pushups"
    readonly property var selectedExercise: catalog.find(item=>item.id===exercise) ?? catalog[0]
    readonly property string unit: selectedExercise?.unit ?? "reps"
    readonly property string exerciseLabel: H.display(selectedExercise,language)
    onCatalogChanged: if (!catalog.some(item=>item.id===exercise) && catalog.length>0) selectExercise(catalog[0].id)
    property int period: 7
    property string endDay: todayKey
    property string selectedDay: todayKey
    readonly property var values: H.series(journalDays,endDay,period,exercise)
    readonly property int goal: Math.max(0,Number(goals?.[exercise])||0)
    readonly property var summary: H.stats(values,goal)
    readonly property var rows: H.entries(journalDays,selectedDay,exercise).slice().reverse()
    readonly property real ceiling: Math.max(1,goal,...values.map(v=>v.amount))
    readonly property string earliest: Object.keys(journalDays||{}).filter(day=>H.total(journalDays,day,exercise)>0).sort()[0]??todayKey
    function opaque(c:color): color { return Qt.rgba(c.r,c.g,c.b,1) }
    function tint(base:color,accent:color,strength:real):color { return opaque(ColorUtils.mix(base,accent,1-strength)) }
    function contrast(ink:color,surface:color):color { return ColorUtils.ensureReadable(ink,surface,4.5) }
    readonly property color backdrop: opaque(Appearance.colors.colLayer0Base.a>0?Appearance.colors.colLayer0Base:Appearance.m3colors.m3background)
    readonly property color panel: tint(opaque(Appearance.colors.colLayer1Base),opaque(Appearance.colors.colLayer2Base),0.45)
    readonly property color plate: opaque(Appearance.colors.colLayer2Base)
    readonly property color ink: contrast(Appearance.m3colors.m3onSurface,panel)
    readonly property color muted: contrast(tint(ink,panel,0.28),panel)
    readonly property color accent: contrast(Appearance.colors.colPrimary,panel)
    readonly property color success: contrast(Appearance.colors.colSuccess,panel)
    readonly property color goalInk: contrast(Appearance.colors.colTertiary,panel)
    readonly property color borderInk: tint(panel,ink,0.15)
    signal dismissed()
    title: H.tr("Workout history",language)
    visible: true
    implicitWidth: 850
    implicitHeight: 650
    minimumSize: Qt.size(420,420)
    color: backdrop
    onClosed: dismissTimer.restart()
    Timer { id: dismissTimer; interval: 0; onTriggered: root.dismissed() }
    function selectExercise(id:string):void { if (!catalog.some(item=>item.id===id)) return; exercise=id; endDay=todayKey; selectedDay=todayKey }
    function changePeriod(days:int):void { period=days; endDay=todayKey; selectedDay=todayKey }
    function navigate(step:int):void { const next=H.shift(endDay,step*period); endDay=next>todayKey?todayKey:next; selectedDay=endDay }

    component Action: Button {
        id: button
        property string caption: ""
        property string glyph: ""
        property bool selected: false
        readonly property color face: root.tint(root.plate,root.accent,down?0.27:selected?0.16:hovered?0.075:0)
        implicitWidth: Math.max(36,actionRow.implicitWidth+16)
        implicitHeight: Math.max(34,actionRow.implicitHeight+12)
        padding: 0
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        autoRepeat: false
        opacity: enabled?1:0.48
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: event=> { event.accepted=event.isAutoRepeat&&[Qt.Key_Space,Qt.Key_Return,Qt.Key_Enter].includes(event.key) }
        Keys.onReleased: event=> { event.accepted=event.isAutoRepeat&&[Qt.Key_Space,Qt.Key_Return,Qt.Key_Enter].includes(event.key) }
        Accessible.name: caption
        background: Rectangle { radius: Appearance.rounding.small; color: button.face; border.width: button.selected||button.visualFocus?2:1; border.color: button.selected||button.visualFocus?ColorUtils.ensureReadable(root.accent,color,3):root.borderInk }
        contentItem: Item {
            Row {
                id: actionRow
                anchors.centerIn: parent
                spacing: 5
                MaterialSymbol { visible: button.glyph!==""; text: button.glyph; iconSize: Appearance.font.pixelSize.normal; color: root.contrast(root.ink,button.face); anchors.verticalCenter: parent.verticalCenter }
                StyledText { visible: button.caption!==""; text: button.caption; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small; font.weight: button.selected?Font.DemiBold:Font.Normal; color: root.contrast(root.ink,button.face); anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    component Tile: Rectangle {
        id: tile
        required property string caption
        required property string value
        property color tintColor: root.accent
        implicitHeight: tileContent.implicitHeight+20
        implicitWidth: 100
        radius: Appearance.rounding.large
        color: root.tint(root.panel,tintColor,0.035)
        border.width: 1; border.color: root.borderInk
        ColumnLayout {
            id: tileContent; anchors.fill: parent; anchors.margins: 10; spacing: 5
            StyledText { text: tile.caption; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small; color: root.muted; Layout.fillWidth: true; wrapMode: Text.WordWrap }
            StyledText { text: tile.value; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.huge; font.weight: Font.Bold; color: root.contrast(tile.tintColor,tile.color); Layout.fillWidth: true; elide: Text.ElideRight }
        }
    }
    component Panel: Rectangle {
        id: panelRoot
        default property alias elements: content.data
        implicitWidth: content.implicitWidth+24
        implicitHeight: content.implicitHeight+24
        color: root.panel; radius: Appearance.rounding.large; border.width: 1; border.color: root.borderInk
        ColumnLayout { id: content; anchors.fill: parent; anchors.margins: 12; spacing: 9 }
    }
    ColumnLayout {
        id: header
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 14
        height: implicitHeight; spacing: 9
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            Rectangle { Layout.preferredWidth: 42; Layout.preferredHeight: 42; radius: Appearance.rounding.large; color: root.tint(root.panel,root.accent,0.15); MaterialSymbol { anchors.centerIn: parent; text: "fitness_center"; iconSize: Appearance.font.pixelSize.huge; color: root.contrast(root.accent,parent.color) } }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                StyledText { Layout.fillWidth: true; text: H.tr("Workout history",root.language); font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.huge; font.weight: Font.Bold; color: root.ink; elide: Text.ElideRight }
                StyledText { Layout.fillWidth: true; text: H.tr("Home exercise · Your activity",root.language); font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small; color: root.muted; elide: Text.ElideRight }
            }
            Action { glyph: "close"; Accessible.name: H.tr("Close",root.language); onClicked: dismissTimer.restart() }
        }
        GridLayout {
            Layout.fillWidth: true; visible: root.catalog.length<=5; columns: root.width<600?3:5; uniformCellWidths: true; rowSpacing: 4; columnSpacing: 4
            Repeater {
                model: root.catalog
                delegate: Action {
                    required property var modelData
                    Layout.fillWidth: true; Layout.preferredWidth: 95
                    caption: root.width<600 && modelData.id==="bridge" ? (root.language==="es"?"Puente":"Bridge") : H.display(modelData,root.language); glyph: root.width>=730?modelData.icon:""
                    selected: root.exercise===modelData.id; onClicked: root.selectExercise(modelData.id)
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.catalog.length>5
            spacing: 8
            StyledText { text: H.tr("Exercise",root.language); font.family: Appearance.font.family.reading; color: root.muted; font.pixelSize: Appearance.font.pixelSize.small }
            ComboBox {
                id: chooser
                objectName: "workout-exercise-chooser"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                implicitHeight: 40
                model: root.catalog
                textRole: root.language==="es"?"es":"en"
                valueRole: "id"
                currentIndex: root.catalog.findIndex(item=>item.id===root.exercise)
                onActivated: index => { if (index>=0) root.selectExercise(root.catalog[index].id) }
                font.family: Appearance.font.family.reading
                font.pixelSize: Appearance.font.pixelSize.small
                Accessible.name: H.tr("Exercise",root.language)
                leftPadding: 12; rightPadding: 38
                background: Rectangle { radius: Appearance.rounding.small; color: root.plate; border.width: chooser.activeFocus?2:1; border.color: chooser.activeFocus?root.accent:root.borderInk }
                contentItem: StyledText { text: root.exerciseLabel; color: root.ink; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small; elide: Text.ElideRight; verticalAlignment: Text.AlignVCenter }
                indicator: MaterialSymbol { x: chooser.width-width-10; y: (chooser.height-height)/2; text: chooser.popup.visible?"expand_less":"expand_more"; iconSize: Appearance.font.pixelSize.large; color: root.muted }
                delegate: ItemDelegate {
                    id: choice
                    required property int index
                    required property var modelData
                    width: chooser.width-8; height: 38
                    highlighted: chooser.highlightedIndex===index
                    background: Rectangle { radius: Appearance.rounding.small; color: root.tint(root.plate,root.accent,choice.highlighted||choice.modelData.id===root.exercise?0.12:0); border.width: choice.modelData.id===root.exercise?1:0; border.color: root.accent }
                    contentItem: RowLayout {
                        MaterialSymbol { text: choice.modelData.icon; iconSize: Appearance.font.pixelSize.normal; color: root.muted }
                        StyledText { Layout.fillWidth: true; text: H.display(choice.modelData,root.language); color: root.ink; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small; elide: Text.ElideRight }
                        StyledText { text: H.tr(choice.modelData.unit==="seconds"?"sec":"reps",root.language); color: root.muted; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.small }
                    }
                }
                popup: Popup {
                    y: chooser.height+4; width: chooser.width; padding: 4
                    implicitHeight: Math.min(contentItem.implicitHeight+8,280)
                    background: Rectangle { radius: Appearance.rounding.small; color: root.plate; border.width: 1; border.color: root.borderInk }
                    contentItem: ListView { clip: true; implicitHeight: contentHeight; model: chooser.popup.visible?chooser.delegateModel:null; currentIndex: chooser.highlightedIndex; boundsBehavior: Flickable.StopAtBounds; ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded } }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 4
            Action { Layout.fillWidth: true; caption: H.tr("7 days",root.language); selected: root.period===7; onClicked: root.changePeriod(7) }
            Action { Layout.fillWidth: true; caption: H.tr("30 days",root.language); selected: root.period===30; onClicked: root.changePeriod(30) }
            Item { Layout.fillWidth: root.width>600 }
            Action { glyph: "chevron_left"; Accessible.name: H.tr("Previous period",root.language); enabled: H.shift(root.endDay,1-root.period)>root.earliest; onClicked: root.navigate(-1) }
            Action { caption: H.tr("Today",root.language); onClicked: {root.endDay=root.todayKey; root.selectedDay=root.todayKey} }
            Action { glyph: "chevron_right"; Accessible.name: H.tr("Next period",root.language); enabled: root.endDay<root.todayKey; onClicked: root.navigate(1) }
        }
        StyledText { Layout.fillWidth: true; text: H.dateLabel(H.shift(root.endDay,1-root.period),root.language)+" — "+H.dateLabel(root.endDay,root.language); font.family: Appearance.font.family.reading; color: root.muted; font.pixelSize: Appearance.font.pixelSize.small }
    }
    Flickable {
        id: scroll
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: header.bottom; anchors.bottom: parent.bottom
        anchors.leftMargin:14; anchors.rightMargin:14; anchors.topMargin:10; anchors.bottomMargin:14
        clip: true; contentWidth: width; contentHeight: body.implicitHeight; boundsBehavior: Flickable.StopAtBounds; flickableDirection: Flickable.VerticalFlick
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        ColumnLayout {
            id: body; width: Math.max(0,scroll.width-14); spacing: 10
            GridLayout {
                Layout.fillWidth: true; columns: body.width<480?1:3; uniformCellWidths: true; columnSpacing: 8; rowSpacing: 8
                Tile { Layout.fillWidth: true; Layout.fillHeight: true; caption: H.tr("Total",root.language); value: H.unitAmount(root.summary.total,root.unit,root.language) }
                Tile { Layout.fillWidth: true; Layout.fillHeight: true; caption: H.tr("Daily average",root.language); value: H.unitAmount(root.summary.total/root.period,root.unit,root.language); tintColor: root.goalInk }
                Tile { Layout.fillWidth: true; Layout.fillHeight: true; caption: H.tr("Goal days",root.language); value: root.summary.goalDays+"/"+root.period; tintColor: root.success }
            }
            GridLayout {
                Layout.fillWidth: true; columns: body.width<680?1:2; columnSpacing:10; rowSpacing:10
                Panel {
                    Layout.fillWidth: true; Layout.preferredWidth:440; Layout.alignment: Qt.AlignTop
                    Text { renderType: Text.NativeRendering; text: H.tr("Daily activity",root.language)+" · "+root.exerciseLabel; font.family: Appearance.font.family.reading; font.pixelSize: Appearance.font.pixelSize.large; font.weight: Font.DemiBold; color: root.ink; Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight }
                    StyledText { Layout.fillWidth: true; text: H.tr("Select a day to see your sets.",root.language); font.family: Appearance.font.family.reading; color: root.muted; font.pixelSize: Appearance.font.pixelSize.small; wrapMode: Text.WordWrap }
                    RowLayout {
                        Layout.fillWidth: true; Layout.preferredHeight: 180; spacing:4
                        Column { Layout.alignment: Qt.AlignTop; height: plot.height; StyledText {text:Math.round(root.ceiling); font.family:Appearance.font.family.reading; color:root.muted; font.pixelSize:Appearance.font.pixelSize.smaller} Item {width:1;height:Math.max(1,plot.height-34)} StyledText {text:"0";font.family:Appearance.font.family.reading; color:root.muted;font.pixelSize:Appearance.font.pixelSize.smaller} }
                        Item {
                            id: chartArea; Layout.fillWidth:true; Layout.fillHeight:true
                            Item {
                                id: plot; anchors.fill:parent; anchors.bottomMargin:19; clip:true; activeFocusOnTab:true
                                Accessible.role: Accessible.Pane; Accessible.name: H.tr("Daily activity",root.language)
                                Keys.onLeftPressed: root.selectedDay=root.values[Math.max(0,root.values.findIndex(v=>v.day===root.selectedDay)-1)].day
                                Keys.onRightPressed: root.selectedDay=root.values[Math.min(root.values.length-1,root.values.findIndex(v=>v.day===root.selectedDay)+1)].day
                                Rectangle { anchors.fill:parent;color:root.plate;radius:Appearance.rounding.small;border.width:plot.activeFocus?2:0;border.color:root.accent }
                                Repeater { model:4; delegate:Rectangle { required property int index; width:plot.width;height:1;y:index*plot.height/4;color:ColorUtils.applyAlpha(root.ink,0.12) } }
                                Repeater {
                                    model: root.values
                                    delegate: Item {
                                        id: bar; required property int index; required property var modelData
                                        x:index*plot.width/root.values.length; width:plot.width/root.values.length;height:plot.height
                                        Rectangle { anchors.fill:parent;visible:bar.modelData.day===root.selectedDay&&root.summary.logged>0;color:ColorUtils.applyAlpha(root.accent,0.07) }
                                        Rectangle { anchors.bottom:parent.bottom; anchors.horizontalCenter:parent.horizontalCenter; visible:bar.modelData.amount>0; width:Math.max(2,Math.min(38,parent.width*0.68));height:Math.max(2,parent.height*bar.modelData.amount/root.ceiling); radius:Math.min(width/2,Appearance.rounding.verysmall);color:bar.modelData.amount>=root.goal&&root.goal>0?root.success:root.accent }
                                        MouseArea { anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:{plot.forceActiveFocus();root.selectedDay=bar.modelData.day} }
                                        Accessible.role:Accessible.Button;Accessible.name:H.dateLabel(bar.modelData.day,root.language)+" · "+H.unitAmount(bar.modelData.amount,root.unit,root.language);Accessible.onPressAction:root.selectedDay=bar.modelData.day
                                    }
                                }
                                Repeater { model: root.goal>0?Math.ceil(plot.width/12):0; delegate: Rectangle { required property int index; x:index*12;width:7;height:1.5;y:Math.min(plot.height-height,Math.max(0,plot.height*(1-root.goal/root.ceiling)));color:root.goalInk;z:2 } }
                                StyledText { anchors.centerIn:parent;visible:root.summary.logged===0;text:H.tr("No sets in this period",root.language);font.family:Appearance.font.family.reading;color:root.muted;font.pixelSize:Appearance.font.pixelSize.small;z:3 }
                            }
                            Repeater { model:root.values; delegate:StyledText { required property int index;required property var modelData;visible:index===root.values.length-1||index%Math.ceil(root.values.length/5)===0;anchors.bottom:chartArea.bottom;x:Math.max(0,Math.min(chartArea.width-width,plot.width*(index+0.5)/root.values.length-width/2));text:H.dateLabel(modelData.day,root.language,true);font.family:Appearance.font.family.reading;font.pixelSize:Appearance.font.pixelSize.smaller;color:root.muted } }
                        }
                    }
                    RowLayout { Layout.fillWidth:true; StyledText {text:"● "+H.tr("Recorded",root.language);font.family:Appearance.font.family.reading;color:root.accent;font.pixelSize:Appearance.font.pixelSize.smaller;Layout.fillWidth:true} StyledText {text:"● "+H.tr("Completed",root.language);font.family:Appearance.font.family.reading;color:root.success;font.pixelSize:Appearance.font.pixelSize.smaller;Layout.fillWidth:true} StyledText {text:"┄ "+H.tr("Current goal",root.language);font.family:Appearance.font.family.reading;color:root.goalInk;font.pixelSize:Appearance.font.pixelSize.smaller} }
                }
                Panel {
                    Layout.fillWidth:true;Layout.preferredWidth:270;Layout.alignment:Qt.AlignTop
                    Text {renderType:Text.NativeRendering;text:H.dateLabel(root.selectedDay,root.language);font.family:Appearance.font.family.reading;font.pixelSize:Appearance.font.pixelSize.large;font.weight:Font.DemiBold;color:root.ink;Layout.fillWidth:true}
                    Text {renderType:Text.NativeRendering;text:H.unitAmount(H.total(root.journalDays,root.selectedDay,root.exercise),root.unit,root.language);font.family:Appearance.font.family.reading;font.pixelSize:Appearance.font.pixelSize.huge;font.weight:Font.Bold;color:root.accent;Layout.fillWidth:true}
                    StyledText {text:H.tr("Sets",root.language)+": "+root.rows.length+" · "+H.tr("Goal",root.language)+": "+H.unitAmount(root.goal,root.unit,root.language);font.family:Appearance.font.family.reading;color:root.muted;font.pixelSize:Appearance.font.pixelSize.small;Layout.fillWidth:true;wrapMode:Text.WordWrap}
                    StyledText {text:H.tr("No sets on this day",root.language);visible:root.rows.length===0;font.family:Appearance.font.family.reading;color:root.muted;Layout.fillWidth:true;wrapMode:Text.WordWrap}
                    ListView {
                        id:setList; Layout.fillWidth:true;Layout.preferredHeight:Math.min(root.rows.length*39,195);visible:root.rows.length>0;clip:true;spacing:4;boundsBehavior:Flickable.StopAtBounds;model:root.rows
                        ScrollBar.vertical:ScrollBar {policy:ScrollBar.AsNeeded}
                        delegate:Rectangle {
                            id:setRow;required property var modelData;width:Math.max(0,setList.width-10);height:35;color:root.plate;radius:Appearance.rounding.small
                            RowLayout {anchors.fill:parent;anchors.margins:6;MaterialSymbol{text:"schedule";iconSize:Appearance.font.pixelSize.normal;color:root.muted} StyledText{text:H.timeLabel(setRow.modelData.time);font.family:Appearance.font.family.reading;color:root.ink;Layout.fillWidth:true} StyledText{text:"+"+H.unitAmount(Number(setRow.modelData.amount),root.unit,root.language);font.family:Appearance.font.family.reading;color:root.accent;font.weight:Font.DemiBold} }
                        }
                    }
                }
            }
        }
    }
}

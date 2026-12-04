pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.waffle.looks

Item {
    id: root
    
    property string icon: ""
    property string label: ""
    property string description: ""
    property alias control: controlLoader.sourceComponent
    property bool clickable: false
    property bool showChevron: false
    
    property bool enableSettingsSearch: true
    property int settingsSearchOptionId: -1

    readonly property color rowHover: Looks.settings.tileHover
    readonly property color rowPressed: Looks.settings.tilePressed
    readonly property color rowTile: Looks.settings.tile

    signal clicked()

    activeFocusOnTab: root.clickable
    Accessible.role: root.clickable ? Accessible.Button : Accessible.NoRole
    Accessible.name: root.clickable ? root.label : ""
    Accessible.onPressAction: if (root.clickable) root.clicked()
    Keys.onReturnPressed: if (root.clickable) root.clicked()
    Keys.onEnterPressed: if (root.clickable) root.clicked()
    Keys.onSpacePressed: if (root.clickable) root.clicked()
    property bool landed: false

    WFocusVisual {
        parent: interactionBounds
        shown: (root.activeFocus && root.clickable) || root.landed
        radius: root._item ? Looks.settings.radiusSmall : Looks.settings.radiusLarge
        margin: 0
    }
    
    Layout.fillWidth: true
    Layout.leftMargin: 0
    Layout.rightMargin: 0
    
    Behavior on opacity {
        enabled: Looks.transition?.opacity !== undefined
        animation: NumberAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.normal : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.standard }
    }
    Behavior on scale {
        enabled: Looks.transition?.resize !== undefined
        animation: NumberAnimation { duration: Looks.transition.enabled ? Looks.transition.duration.medium : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.standard }
    }
    
    function _findSettingsContext(): var {
        var page = null;
        var sectionTitle = "";
        var p = root.parent;
        while (p) {
            if (!page && p.hasOwnProperty("settingsPageIndex")) {
                page = p;
            }
            if (!sectionTitle && p.hasOwnProperty("title") && typeof p.title === "string") {
                sectionTitle = p.title;
            }
            p = p.parent;
        }
        return { page: page, sectionTitle: sectionTitle };
    }
    
    function focusFromSettingsSearch(): void {
        let opened = null;
        for (let e = root.parent; e; e = e.parent)
            if (e.expander === true && !e.expanded && e.header !== root) {
                e.expanded = true;
                opened = e;
            }
        if (opened) {
            opened.landAfterOpen(root);
            return;
        }
        root.land();
    }

    function land(): void {
        var flick = null;
        var p = root.parent;
        while (p) {
            if (p.hasOwnProperty("contentY") && p.hasOwnProperty("contentHeight")) {
                flick = p;
                break;
            }
            p = p.parent;
        }
        
        if (flick) {
            var y = root.mapToItem(flick.contentItem, 0, 0).y;
            var centerOffset = (flick.height - root.height) / 2;
            var maxY = Math.max(0, flick.contentHeight - flick.height);
            var target = Math.max(0, Math.min(y - centerOffset, maxY));
            
            flick.contentY = target;
        }
        
        highlightAnim.stop();
        root.scale = 1.0;
        highlightOverlay.opacity = 0;
        highlightAnim.start();
    }
    
    Component.onCompleted: Qt.callLater(root._registerForSearch)

    function _registerForSearch(): void {
        if (!enableSettingsSearch) return;
        if (typeof SettingsSearchRegistry === "undefined") return;
        if (!root.label) return;
        
        var ctx = _findSettingsContext();
        var page = ctx.page;
        var sectionTitle = ctx.sectionTitle;
        
        settingsSearchOptionId = SettingsSearchRegistry.registerOption({
            control: root,
            pageIndex: page?.settingsPageIndex ?? -1,
            pageName: page?.settingsPageName ?? "",
            section: sectionTitle,
            label: root.label,
            description: root.description,
            keywords: []
        });
    }
    
    Component.onDestruction: {
        if (typeof SettingsSearchRegistry !== "undefined") {
            SettingsSearchRegistry.unregisterControl(root);
        }
    }
    
    property string cardStyle: "card"
    property bool flatBottom: false
    property real endInset: root._item ? Looks.dp(44) : Looks.settings.cardPadding
    property real itemIndent: Looks.dp(58)
    property bool hairline: false
    readonly property string settingsCardRole: "row"
    readonly property bool _item: root.cardStyle === "item"

    implicitHeight: Math.max(root._item ? Looks.settings.cardItemMinHeight : Looks.settings.cardMinHeight,
        contentRow.implicitHeight + (root._item ? Looks.dp(20) : Looks.dp(26)))

    Rectangle {
        id: background
        anchors.fill: parent
        radius: root._item ? 0 : Looks.settings.radiusLarge
        bottomLeftRadius: root.flatBottom ? 0 : radius
        bottomRightRadius: root.flatBottom ? 0 : radius
        color: {
            if (root._item)
                return "transparent"
            if (root.clickable && mouseArea.pressed)
                return Looks.settings.cardPressed
            if (root.clickable && rowHoverHandler.hovered)
                return Looks.settings.cardHover
            return Looks.settings.card
        }
        border.width: root._item ? 0 : 1
        border.color: Looks.settings.cardStroke
        Behavior on color {
            animation: ColorAnimation { duration: Looks.transition.enabled ? 83 : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Looks.transition.easing.bezierCurve.standard }
        }
        Rectangle {
            visible: root._item && root.hairline
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: root.itemIndent
            height: 1
            color: Looks.settings.cardStroke
        }
        Rectangle {
            visible: root._item && root.clickable
            anchors.fill: parent
            anchors.leftMargin: Looks.dp(4)
            anchors.rightMargin: Looks.dp(4)
            anchors.topMargin: Looks.dp(2)
            anchors.bottomMargin: Looks.dp(2)
            radius: Looks.settings.radiusSmall
            color: mouseArea.pressed ? Looks.settings.tilePressed : Looks.settings.tileHover
            opacity: rowHoverHandler.hovered || mouseArea.pressed ? 1 : 0
            Behavior on opacity {
                animation: NumberAnimation { duration: Looks.transition.enabled ? 110 : 0 }
            }
        }
    }

    Rectangle {
        id: highlightOverlay
        anchors.fill: parent
        radius: background.radius
        color: Looks.colors.accent
        opacity: 0
    }

    SequentialAnimation {
        id: highlightAnim
        ScriptAction { script: root.landed = true }
        NumberAnimation { target: highlightOverlay; property: "opacity"; to: 0.18; duration: 200; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 1400 }
        ScriptAction { script: root.landed = false }
        NumberAnimation { target: highlightOverlay; property: "opacity"; to: 0; duration: 400; easing.type: Easing.InCubic }
    }

    Item {
        id: interactionBounds
        anchors.fill: parent
        anchors.leftMargin: root._item ? Looks.dp(4) : 0
        anchors.rightMargin: anchors.leftMargin
        anchors.topMargin: root._item ? Looks.dp(2) : 0
        anchors.bottomMargin: anchors.topMargin
        HoverHandler {
            id: rowHoverHandler
            enabled: root.clickable
            cursorShape: Qt.PointingHandCursor
        }
        MouseArea {
            id: mouseArea
            anchors.fill: parent
            enabled: root.clickable
            onClicked: root.clicked()
        }
    }

    RowLayout {
        id: contentRow
        opacity: root.enabled ? 1 : 0.4
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: root._item ? (root.icon !== "" ? Looks.settings.cardPadding : root.itemIndent) : Looks.settings.cardPadding
            rightMargin: root.endInset
        }
        spacing: Looks.dp(16)

        Item {
            visible: root.icon !== ""
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: Looks.dp(24)
            implicitHeight: Looks.dp(24)
            FluentIcon {
                anchors.centerIn: parent
                icon: root.icon
                implicitSize: Looks.dp(22)
                color: Looks.colors.fg
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            WText {
                Layout.fillWidth: true
                text: root.label
                font.pixelSize: Looks.settings.body
                font.weight: Looks.font.weight.thin
                elide: Text.ElideRight
            }

            WText {
                visible: root.description !== ""
                Layout.fillWidth: true
                text: root.description
                font.pixelSize: Looks.settings.caption
                font.weight: Looks.font.weight.thin
                color: Looks.colors.subfg
                wrapMode: Text.WordWrap
                lineHeight: 1.15
            }
        }

        Loader {
            id: controlLoader
            Layout.alignment: Qt.AlignVCenter
        }

        FluentIcon {
            visible: root.showChevron
            icon: "chevron-right"
            implicitSize: Looks.dp(13)
            color: Looks.colors.subfg
            transform: Translate {
                x: rowHoverHandler.hovered ? Looks.dp(3) : 0
                Behavior on x { animation: NumberAnimation { duration: Looks.transition.enabled ? 160 : 0; easing.type: Easing.OutCubic } }
            }
        }
    }
}

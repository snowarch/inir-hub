pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.waffle.looks

Item {
    id: root

    required property var workspace
    required property int workspaceIndex
    required property real thumbnailWidth
    required property real thumbnailHeight
    property bool isActive: false
    property bool isSelected: false
    property bool isDragTarget: false
    property bool isLastEmpty: false

    property bool isEmpty: false  // True if workspace has no windows (but not the "new desktop" placeholder)
    
    // Centered mode properties
    property string viewMode: "carousel"
    property int distanceFromSelected: 0
    property int relativePosition: 0
    readonly property bool isCenteredMode: viewMode === "centered"
    readonly property real coverflowScale: isCenteredMode ? Math.max(0.7, 1 - distanceFromSelected * 0.15) : 1
    readonly property real coverflowOpacity: isCenteredMode ? Math.max(0.4, 1 - distanceFromSelected * 0.3) : 1
    
    signal clicked()
    signal dragEntered()
    signal closeRequested()

    signal namingLeft()

    required property real labelHeight
    required property real labelSpacing

    function rename(): void {
        if (!CompositorService.isJay && !root.isLastEmpty) root.isEditing = true
    }
    
    implicitWidth: thumbnailWidth
    implicitHeight: thumbnailHeight + labelHeight + labelSpacing
    
    // Z-index: selected on top in centered mode
    z: isCenteredMode ? (100 - distanceFromSelected) : 0
    
    // Scale transform for centered mode
    transform: [
        Translate { id: entryTranslate; y: 20 },
        Scale {
            origin.x: root.thumbnailWidth / 2
            origin.y: root.labelHeight + root.labelSpacing + root.thumbnailHeight / 2
            xScale: root.coverflowScale
            yScale: root.coverflowScale
            Behavior on xScale {
                NumberAnimation {
                    duration: Lattice.slow
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Lattice.decelerate
                }
            }
            Behavior on yScale {
                NumberAnimation {
                    duration: Lattice.slow
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Lattice.decelerate
                }
            }
        }
    ]

    // Entry animation - respects GameMode
    opacity: 0
    
    Component.onCompleted: {
        if (Lattice.motion) {
            entryAnim.start()
        } else {
            opacity = 1
            entryTranslate.y = 0
        }
    }
    
    SequentialAnimation {
        id: entryAnim
        PauseAnimation { duration: Lattice.ms(Math.min(8, root.workspaceIndex) * 35) }
        ParallelAnimation {
            NumberAnimation { 
                target: root
                property: "opacity"
                to: 1
                duration: Lattice.calm
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Lattice.decelerate
            }
            NumberAnimation { 
                target: entryTranslate
                property: "y"
                to: 0
                duration: Lattice.slow
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Lattice.decelerate
            }
        }
    }

    readonly property string wallpaperPath: {
        const wBg = Config.options?.waffles?.background ?? {}
        if (wBg.useMainWallpaper ?? true)
            return Config.options?.background?.wallpaperPath ?? ""
        return wBg.wallpaperPath ?? Config.options?.background?.wallpaperPath ?? ""
    }

    readonly property string workspaceName: {
        if (root.isLastEmpty) return Translation.tr("New desktop")
        if (CompositorService.isJay && workspace?.name) return workspace.name
        const idx = workspace?.idx ?? (workspaceIndex + 1)
        const named = Array.from(Config.options?.waffles?.taskView?.names ?? []).find(entry => entry?.workspace === idx)
        return named?.name || Translation.tr("Desktop") + " " + idx
    }

    property bool isEditing: false
    
    signal workspaceRenamed(int wsIdx, string newName)

    Item {
        anchors.bottom: desk.top
        anchors.bottomMargin: root.labelSpacing
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.isEditing ? Lattice.s(220) : Math.min(root.thumbnailWidth, name.implicitWidth + 2 * Lattice.space4)
        height: root.labelHeight
        opacity: !root.isCenteredMode ? root.coverflowOpacity : root.isSelected ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Lattice.brisk; easing.type: Easing.OutCubic } }

        LSurface {
            anchors.fill: parent
            level: "sheet"
            elevation: 0
            radius: Lattice.radiusControl
        }
        LText {
            id: name
            visible: !root.isEditing
            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.thumbnailWidth - 2 * Lattice.space4)
            text: root.workspaceName
            strong: true
            elide: Text.ElideRight
        }
        Rectangle {
            visible: root.isActive && !root.isEditing
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: Lattice.s(16)
            height: Lattice.s(3)
            radius: Lattice.radiusIndicator
            color: Lattice.accent
        }
        MouseArea {
            anchors.fill: parent
            enabled: !root.isEditing
            onClicked: root.clicked()
            onDoubleClicked: root.rename()
        }
        Loader {
            anchors.fill: parent
            active: root.isEditing
            sourceComponent: LField {
                id: field
                navigates: true
                value: root.workspaceName
                placeholder: Translation.tr("Rename")
                Component.onCompleted: { field.take(); field.input.selectAll() }
                onEntered: {
                    const typed = field.input.text.trim()
                    if (typed.length > 0) root.workspaceRenamed(root.workspace?.idx ?? (root.workspaceIndex + 1), typed)
                    root.isEditing = false
                    root.namingLeft()
                }
                onEscaped: { root.isEditing = false; root.namingLeft() }
                onTypingChanged: if (!field.typing) root.isEditing = false
            }
        }
    }

    Item {
        id: desk
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.thumbnailWidth
        height: root.thumbnailHeight
        opacity: root.coverflowOpacity
        Behavior on opacity { NumberAnimation { duration: Lattice.brisk; easing.type: Easing.OutCubic } }

        HoverHandler { id: over }

        LSurface {
            anchors.fill: parent
            level: "sheet"
            elevation: root.isSelected ? 40 : 18
            radius: Lattice.radiusPanel
        }
        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Lattice.radiusPanel - 1
            color: "transparent"

            Image {
                anchors.fill: parent
                visible: !root.isLastEmpty
                source: visible ? Wallpapers.stillUrlFor(root.wallpaperPath) : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(
                    Math.ceil(root.thumbnailWidth * Math.max(1, root.QsWindow.window?.devicePixelRatio ?? 1)),
                    Math.ceil(root.thumbnailHeight * Math.max(1, root.QsWindow.window?.devicePixelRatio ?? 1)))
            }
            Rectangle {
                anchors.fill: parent
                color: root.isDragTarget ? Lattice.veil(Lattice.accent, 0.4)
                    : root.isLastEmpty ? (over.hovered ? Lattice.subtleHover : "transparent")
                    : Qt.rgba(0, 0, 0, root.isSelected || over.hovered ? 0.08 : 0.24)
                Behavior on color { ColorAnimation { duration: Lattice.brisk } }
            }
        }
        Column {
            visible: root.isLastEmpty
            anchors.centerIn: parent
            spacing: Lattice.space3
            LIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "add"
                size: Lattice.s(28)
                color: over.hovered ? Lattice.accentText : Lattice.textSecondary
            }
            LText {
                visible: root.isCenteredMode && !root.isSelected
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.workspaceName
                color: Lattice.textSecondary
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.clicked()
        }
        DropArea {
            anchors.fill: parent
            onEntered: root.dragEntered()
        }
        LButton {
            visible: root.isEmpty && !root.isLastEmpty && over.hovered
            anchors { right: parent.right; top: parent.top; margins: Lattice.space3 }
            icon: "dismiss"
            Accessible.name: Translation.tr("Close")
            onClicked: root.closeRequested()
        }
    }
}

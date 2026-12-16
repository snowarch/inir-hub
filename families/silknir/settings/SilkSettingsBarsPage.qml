pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// 2. Bars, Segments & Dock page: live bar silhouette preview, overlap mode,
// configurable top/bottom bars (alignment, edge, selectable/reorderable segments),
// SilkDock settings, workspace rail, drawer tab and passive overlays.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var topBarKeys: ["barTopEnabled", "topBarAlign", "topSegments"]
    readonly property var bottomBarKeys: ["barBottomEnabled", "bottomBarEdge", "bottomBarAlign", "bottomSegments"]
    readonly property var edgePanelKeys: ["barOverlapMode", "railEnabled", "tabEnabled"]

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.frameMode !== "interactive"
        sourceComponent: ctrl.noticeBanner
        onLoaded: {
            item.iconName = "info"
            item.title = Qt.binding(() => Translation.tr("Frame mode is not Interactive"))
            item.subtitle = Qt.binding(() => Translation.tr("Bars, dock, rail and drawer tab stay hidden while Frame mode is Ambient or Hidden."))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("BAR SILHOUETTE & OVERLAP"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(["barStyle"].concat(root.edgePanelKeys)))
            item.resetRequested.connect(() => SilkConfig.resetSection(["barStyle"].concat(root.edgePanelKeys)))
        }
    }

    SilkBarPreview {
        Layout.fillWidth: true
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.actionRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Live Edit Mode (Bars & Widgets)"))
            item.subtitle = Qt.binding(() => Translation.tr("Reorder bar segments and arrange desktop widgets live with Undo"))
            item.buttonText = Qt.binding(() => Translation.tr("Live Edit"))
            item.iconName = "tune"
            item.triggered.connect(() => {
                SilkState.editModeTab = "bars"
                SilkState.open("widgets")
            })
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Window overlap"))
            item.subtitle = Qt.binding(() => Translation.tr("Free floats above tiles; Dodge hides on windows; Reserve claims edge space"))
            item.options = Qt.binding(() => [
                { id: "free", label: Translation.tr("Free") },
                { id: "dodge", label: Translation.tr("Dodge") },
                { id: "reserve", label: Translation.tr("Reserve") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.barOverlapMode)
            item.modified = Qt.binding(() => SilkConfig.isModified("barOverlapMode"))
            item.picked.connect(val => SilkState.setBarOverlapMode(val))
            item.resetRequested.connect(() => SilkConfig.resetKey("barOverlapMode"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("TOP BAR"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.topBarKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.topBarKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Top capsule bar"))
            item.subtitle = Qt.binding(() => Translation.tr("Enable the primary configurable bar on the top monitor edge"))
            item.checked = Qt.binding(() => SilkConfig.barTopEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("barTopEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("barTopEnabled", !SilkConfig.barTopEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("barTopEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.barTopEnabled
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Top bar alignment"))
            item.subtitle = Qt.binding(() => Translation.tr("Horizontal anchor along the top edge"))
            item.options = Qt.binding(() => [
                { id: "start", label: Translation.tr("Start") },
                { id: "center", label: Translation.tr("Center") },
                { id: "end", label: Translation.tr("End") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.topBarAlign)
            item.modified = Qt.binding(() => SilkConfig.isModified("topBarAlign"))
            item.picked.connect(val => SilkConfig.setValue("topBarAlign", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("topBarAlign"))
        }
    }

    SilkSegmentPicker {
        visible: SilkConfig.barTopEnabled
        configKey: "topSegments"
        title: Translation.tr("Active top segments")
        subtitle: Translation.tr("Toggle modules on or off; disabled segments are never instantiated")
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("BOTTOM BAR"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.bottomBarKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.bottomBarKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Bottom capsule bar"))
            item.subtitle = Qt.binding(() => Translation.tr("Enable the secondary configurable bar"))
            item.checked = Qt.binding(() => SilkConfig.barBottomEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("barBottomEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("barBottomEnabled", !SilkConfig.barBottomEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("barBottomEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.barBottomEnabled
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Bottom bar edge"))
            item.subtitle = Qt.binding(() => Translation.tr("Place the secondary bar on the bottom or top screen edge"))
            item.options = Qt.binding(() => [
                { id: "bottom", label: Translation.tr("Bottom") },
                { id: "top", label: Translation.tr("Top") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.bottomBarEdge)
            item.modified = Qt.binding(() => SilkConfig.isModified("bottomBarEdge"))
            item.picked.connect(val => SilkConfig.setValue("bottomBarEdge", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("bottomBarEdge"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.barBottomEnabled
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Bottom bar alignment"))
            item.subtitle = Qt.binding(() => Translation.tr("Horizontal anchor along the chosen edge"))
            item.options = Qt.binding(() => [
                { id: "start", label: Translation.tr("Start") },
                { id: "center", label: Translation.tr("Center") },
                { id: "end", label: Translation.tr("End") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.bottomBarAlign)
            item.modified = Qt.binding(() => SilkConfig.isModified("bottomBarAlign"))
            item.picked.connect(val => SilkConfig.setValue("bottomBarAlign", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("bottomBarAlign"))
        }
    }

    SilkSegmentPicker {
        visible: SilkConfig.barBottomEnabled
        configKey: "bottomSegments"
        title: Translation.tr("Active bottom segments")
        subtitle: Translation.tr("Toggle modules on or off; disabled segments are never instantiated")
    }

    SilkDockSettings {
        Layout.fillWidth: true
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("EDGE PANELS & PASSIVE OVERLAYS"))
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Workspace rail"))
            item.subtitle = Qt.binding(() => Translation.tr("Right-edge vertical rail for workspaces and active windows"))
            item.checked = Qt.binding(() => SilkConfig.railEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("railEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("railEnabled", !SilkConfig.railEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("railEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Drawer tab"))
            item.subtitle = Qt.binding(() => Translation.tr("Left-edge vertical trigger pill for the App Drawer"))
            item.checked = Qt.binding(() => SilkConfig.tabEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("tabEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("tabEnabled", !SilkConfig.tabEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("tabEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Notification toasts"))
            item.subtitle = Qt.binding(() => Translation.tr("Mount SilkToasts for incoming notification banners"))
            item.checked = Qt.binding(() => SilkConfig.toastsEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("toastsEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("toastsEnabled", !SilkConfig.toastsEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("toastsEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Silk-Spool OSD"))
            item.subtitle = Qt.binding(() => Translation.tr("Mount SilkOsd for volume, brightness and mic feedback"))
            item.checked = Qt.binding(() => SilkConfig.osdEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("osdEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("osdEnabled", !SilkConfig.osdEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("osdEnabled"))
        }
    }
}

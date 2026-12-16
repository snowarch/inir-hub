pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// Dock configuration section embedded inside Bars & Capsules Settings page.
// Controls SilkConfig.dockEnabled (default false), position, overlap mode, icon size and accent tint.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var dockKeys: ["dockEnabled", "dockPosition", "dockOverlapMode", "dockBehavior", "dockCloseOnActivate", "dockIconSize", "dockTintIcons"]

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("SILK DOCK"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.dockKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.dockKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Enable Dock"))
            item.subtitle = Qt.binding(() => Translation.tr("Optional pinned & active apps dock (0 memory and 0 windows when off)"))
            item.checked = Qt.binding(() => SilkConfig.dockEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("dockEnabled"))
            item.toggled.connect(() => SilkConfig.setDockEnabled(!SilkConfig.dockEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("dockEnabled"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.dockEnabled
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Dock behavior"))
            item.subtitle = Qt.binding(() => Translation.tr("Toggle opens on demand; Dodge hides on open windows; Always stays visible"))
            item.options = Qt.binding(() => [
                { id: "toggle", label: Translation.tr("Toggle") },
                { id: "dodge", label: Translation.tr("Dodge") },
                { id: "always", label: Translation.tr("Always") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.dockBehavior)
            item.modified = Qt.binding(() => SilkConfig.isModified("dockBehavior"))
            item.picked.connect(val => SilkConfig.setValue("dockBehavior", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("dockBehavior"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.dockEnabled && SilkConfig.dockToggleMode
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Close dock on activate"))
            item.subtitle = Qt.binding(() => Translation.tr("Close the dock after focusing or launching an app"))
            item.checked = Qt.binding(() => SilkConfig.dockCloseOnActivate)
            item.modified = Qt.binding(() => SilkConfig.isModified("dockCloseOnActivate"))
            item.toggled.connect(() => SilkConfig.setValue("dockCloseOnActivate", !SilkConfig.dockCloseOnActivate))
            item.resetRequested.connect(() => SilkConfig.resetKey("dockCloseOnActivate"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.dockEnabled
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Dock position"))
            item.subtitle = Qt.binding(() => Translation.tr("Monitor edge where SilkDock anchors"))
            item.options = Qt.binding(() => [
                { id: "bottom", label: Translation.tr("Bottom") },
                { id: "left", label: Translation.tr("Left") },
                { id: "right", label: Translation.tr("Right") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.dockPosition)
            item.modified = Qt.binding(() => SilkConfig.isModified("dockPosition"))
            item.picked.connect(val => SilkConfig.setValue("dockPosition", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("dockPosition"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.dockEnabled && !SilkConfig.dockToggleMode
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Dock overlap"))
            item.subtitle = Qt.binding(() => Translation.tr("Dodge hides on open windows; Reserve claims edge strut; Free floats"))
            item.options = Qt.binding(() => [
                { id: "dodge", label: Translation.tr("Dodge") },
                { id: "reserve", label: Translation.tr("Reserve") },
                { id: "free", label: Translation.tr("Free") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.dockOverlapMode)
            item.modified = Qt.binding(() => SilkConfig.isModified("dockOverlapMode"))
            item.picked.connect(val => SilkConfig.setValue("dockOverlapMode", val))
            item.resetRequested.connect(() => SilkConfig.resetKey("dockOverlapMode"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.dockEnabled
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Dock icon size"))
            item.subtitle = Qt.binding(() => Translation.tr("Icon size in pixels (24 to 52 px)"))
            item.minValue = 24
            item.maxValue = 52
            item.stepSize = 2
            item.value = Qt.binding(() => SilkConfig.dockIconSize)
            item.valueText = Qt.binding(() => SilkConfig.dockIconSize + " px")
            item.modified = Qt.binding(() => SilkConfig.isModified("dockIconSize"))
            item.moved.connect(v => SilkConfig.setValue("dockIconSize", Math.round(v)))
            item.resetRequested.connect(() => SilkConfig.resetKey("dockIconSize"))
        }
    }

    Loader {
        Layout.fillWidth: true
        visible: SilkConfig.dockEnabled
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Tint dock icons to accent"))
            item.subtitle = Qt.binding(() => (SilkConfig.dockTintIcons && !SilkConfig.dockTintEffective)
                ? Translation.tr("Paused automatically under Eco, Low Power or memory pressure")
                : Translation.tr("Subtle accent colorization on dock app icons (opt-in)"))
            item.checked = Qt.binding(() => SilkConfig.dockTintIcons)
            item.effectiveOn = Qt.binding(() => SilkConfig.dockTintEffective)
            item.statusTag = Qt.binding(() => (SilkConfig.dockTintIcons && !SilkConfig.dockTintEffective) ? Translation.tr("Eco") : "")
            item.modified = Qt.binding(() => SilkConfig.isModified("dockTintIcons"))
            item.toggled.connect(() => SilkConfig.setValue("dockTintIcons", !SilkConfig.dockTintIcons))
            item.resetRequested.connect(() => SilkConfig.resetKey("dockTintIcons"))
        }
    }
}

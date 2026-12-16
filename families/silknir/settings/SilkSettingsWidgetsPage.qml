pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.shared.background.widgets
import qs.modules.silknir.core

// 4. Desktop Widgets page: master toggle, SilkWidgetEdit shortcut, shared widget design,
// individual toggles inside DesktopWidgetLayout.familyEnables["silknir"], and position reset.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var opts: { void Config.revision; return Config.options ?? ({}) }
    readonly property string screenName: String(SilkState.targetScreen?.name ?? "")

    readonly property var widgetEntries: {
        void Config.revision
        const out = []
        const builtIn = DesktopWidgetRegistry.entries ?? []
        for (let i = 0; i < builtIn.length; i++) {
            const e = builtIn[i]
            const key = String(e?.key ?? "")
            if (key.length === 0 || !DesktopWidgetRegistry.offered(key, "silknir"))
                continue
            out.push({
                key: key,
                name: Translation.tr(String(e?.name ?? key)),
                group: String(e?.group ?? "desktop")
            })
        }
        const customList = CustomWidgets.widgets ?? []
        for (let i = 0; i < customList.length; i++) {
            const cw = customList[i]
            const cid = String(cw?.id ?? "")
            if (cid.length === 0) continue
            out.push({
                key: "custom." + cid,
                name: String(cw?.name ?? cid),
                group: Translation.tr("Custom")
            })
        }
        return out
    }

    function isWidgetEnabled(key: string): bool {
        void Config.revision
        return DesktopWidgetLayout.enabled(root.screenName, key, false)
    }

    function toggleWidget(key: string): void {
        const next = !root.isWidgetEnabled(key)
        if (next && !SilkConfig.widgets)
            SilkConfig.setWidgets(true)
        DesktopWidgetLayout.setGloballyEnabled(key, next)
    }

    function resetPositions(): void {
        if (root.screenName.length > 0)
            DesktopWidgetLayout.clearOutput(root.screenName)
        DesktopWidgetLayout.setLayerOrder([])
    }

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("WIDGET ENGINE & EDITOR"))
            item.canReset = Qt.binding(() => SilkConfig.isModified("widgets"))
            item.resetRequested.connect(() => SilkConfig.resetKey("widgets"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Desktop widgets"))
            item.subtitle = Qt.binding(() => Translation.tr("Show plated widgets on shared desktop"))
            item.checked = Qt.binding(() => SilkConfig.widgets)
            item.modified = Qt.binding(() => SilkConfig.isModified("widgets"))
            item.toggled.connect(() => SilkConfig.setWidgets(!SilkConfig.widgets))
            item.resetRequested.connect(() => SilkConfig.resetKey("widgets"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.actionRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Edit widgets"))
            item.subtitle = Qt.binding(() => Translation.tr("Drag widgets on desktop and manage per-family list"))
            item.buttonText = Qt.binding(() => Translation.tr("Open"))
            item.iconName = "widgets"
            item.triggered.connect(() => {
                SilkState.editModeTab = "widgets"
                SilkState.open("widgets")
            })
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Dynamic widget opacity"))
            item.subtitle = Qt.binding(() => Translation.tr("Dim desktop widgets when tiled windows cover the screen (0% = off)"))
            item.minValue = 0
            item.maxValue = 85
            item.stepSize = 5
            item.value = Qt.binding(() => Math.max(0, Math.min(85, Number(root.opts?.background?.widgets?.dynamicOpacity ?? 0))))
            item.valueText = Qt.binding(() => Math.round(Number(root.opts?.background?.widgets?.dynamicOpacity ?? 0)) + "%")
            item.modified = Qt.binding(() => Number(root.opts?.background?.widgets?.dynamicOpacity ?? 0) !== 0)
            item.moved.connect(v => Config.setNestedValue("background.widgets.dynamicOpacity", Math.round(v)))
            item.resetRequested.connect(() => Config.setNestedValue("background.widgets.dynamicOpacity", 0))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Widget design"))
            item.subtitle = Qt.binding(() => Translation.tr("Shared plate presentation style for desktop widgets"))
            item.options = Qt.binding(() => [
                { id: "individual", label: Translation.tr("Individual") },
                { id: "instrument", label: Translation.tr("Instrument") },
                { id: "readout", label: Translation.tr("Readout") }
            ])
            item.currentValue = Qt.binding(() => String(root.opts?.background?.widgets?.design ?? "individual"))
            item.modified = Qt.binding(() => String(root.opts?.background?.widgets?.design ?? "individual") !== "individual")
            item.picked.connect(val => Config.setNestedValue("background.widgets.design", val))
            item.resetRequested.connect(() => Config.setNestedValue("background.widgets.design", "individual"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.actionRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Reset widget positions"))
            item.subtitle = Qt.binding(() => Translation.tr("Clear saved coordinates and stacking order on this screen"))
            item.buttonText = Qt.binding(() => Translation.tr("Reset"))
            item.iconName = "restart_alt"
            item.triggered.connect(() => root.resetPositions())
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("SILKNIR WIDGET CATALOG") + " (" + root.widgetEntries.length + ")")
    }

    Repeater {
        model: root.widgetEntries

        Loader {
            id: wLoader
            required property var modelData
            readonly property string wKey: String(wLoader.modelData.key)
            readonly property bool defaultOn: wLoader.wKey === "clock"

            Layout.fillWidth: true
            sourceComponent: ctrl.toggleRow
            onLoaded: {
                item.title = Qt.binding(() => String(wLoader.modelData.name))
                item.subtitle = Qt.binding(() => String(wLoader.modelData.group) + " · " + wLoader.wKey)
                item.checked = Qt.binding(() => root.isWidgetEnabled(wLoader.wKey))
                item.modified = Qt.binding(() => root.isWidgetEnabled(wLoader.wKey) !== wLoader.defaultOn)
                item.toggled.connect(() => root.toggleWidget(wLoader.wKey))
                item.resetRequested.connect(() => DesktopWidgetLayout.setGloballyEnabled(wLoader.wKey, wLoader.defaultOn))
            }
        }
    }
}

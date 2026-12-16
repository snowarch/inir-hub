pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.silknir.core

// 10. System, Hub & About page: safe family switcher (Ipc.call, zero Process), shared shell options,
// plugin/ShellUpdates summary, live multi-compositor diagnostics and full SiLKNiR defaults reset.
ColumnLayout {
    id: root
    spacing: 10

    property bool confirmResetAll: false

    readonly property var opts: { void Config.revision; return Config.options ?? ({}) }
    readonly property var silknirManifest: Plugins.manifests?.silknir ?? ({})
    readonly property string pluginVersion: String(root.silknirManifest?.version ?? "0.3.0")
    readonly property var familyOptions: {
        const list = Plugins.families ?? []
        return list.slice(0, 8).map(id => {
            const m = Plugins.manifests?.[id]
            return { id: String(id), label: String(m?.name ?? id) }
        })
    }
    readonly property string outputSummary: {
        const list = Quickshell.screens ?? []
        const names = []
        for (let i = 0; i < list.length; i++)
            names.push(String(list[i]?.name ?? ("#" + i)))
        return list.length + " (" + names.join(", ") + ")"
    }
    readonly property string updateStatusText: {
        if (ShellUpdates.isChecking) return Translation.tr("Checking...")
        if (ShellUpdates.hasUpdate)
            return Translation.tr("Update available") + " (+" + ShellUpdates.commitsBehind + ")"
        if (ShellUpdates.available)
            return Translation.tr("Up to date") + (ShellUpdates.localVersion.length > 0 ? (" · v" + ShellUpdates.localVersion) : "")
        return Translation.tr("Unavailable")
    }

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("SHELL & FAMILY"))
    }

    Loader {
        Layout.fillWidth: true
        visible: root.familyOptions.length > 0
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Active panel family"))
            item.subtitle = Qt.binding(() => Translation.tr("Switch safely via panelFamily IPC without spawning a subprocess"))
            item.options = Qt.binding(() => root.familyOptions)
            item.currentValue = Qt.binding(() => String(root.opts?.panelFamily ?? "silknir"))
            item.picked.connect(val => {
                const next = String(val ?? "")
                if (next.length === 0 || next === String(root.opts?.panelFamily ?? ""))
                    return
                if (SystemInfo.runtimeHas(["ipc-call"]) && Ipc.call("panelFamily", "set", [next]))
                    return
                SilkState.closeAll()
                Config.setNestedValue("panelFamily", next)
            })
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Animate family switch"))
            item.subtitle = Qt.binding(() => Translation.tr("Show transition curtain when changing panel family"))
            item.checked = Qt.binding(() => Boolean(root.opts?.familyTransitionAnimation ?? true))
            item.modified = Qt.binding(() => Boolean(root.opts?.familyTransitionAnimation ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("familyTransitionAnimation", !Boolean(root.opts?.familyTransitionAnimation ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("familyTransitionAnimation", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Interface language"))
            item.options = Qt.binding(() => [
                { id: "auto", label: Translation.tr("Auto") },
                { id: "en_US", label: "English" },
                { id: "es_ES", label: "Español" }
            ])
            item.currentValue = Qt.binding(() => String(root.opts?.language?.ui ?? "auto"))
            item.modified = Qt.binding(() => String(root.opts?.language?.ui ?? "auto") !== "auto")
            item.picked.connect(val => Config.setNestedValue("language.ui", val))
            item.resetRequested.connect(() => Config.setNestedValue("language.ui", "auto"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Clock format"))
            item.options = Qt.binding(() => [
                { id: "hh:mm", label: "24h" },
                { id: "h:mm ap", label: "12h" },
                { id: "h:mm AP", label: "12h AM/PM" }
            ])
            item.currentValue = Qt.binding(() => String(root.opts?.time?.format ?? "hh:mm"))
            item.modified = Qt.binding(() => String(root.opts?.time?.format ?? "hh:mm") !== "hh:mm")
            item.picked.connect(val => Config.setNestedValue("time.format", val))
            item.resetRequested.connect(() => Config.setNestedValue("time.format", "hh:mm"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Weather telemetry"))
            item.subtitle = Qt.binding(() => Translation.tr("Enable weather capsule and service"))
            item.checked = Qt.binding(() => Boolean(root.opts?.weather?.enable ?? true))
            item.modified = Qt.binding(() => Boolean(root.opts?.weather?.enable ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("weather.enable", !Boolean(root.opts?.weather?.enable ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("weather.enable", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Auto GameMode"))
            item.subtitle = Qt.binding(() => Translation.tr("Automatically detect fullscreen applications"))
            item.checked = Qt.binding(() => Boolean(root.opts?.gameMode?.autoDetect ?? true))
            item.modified = Qt.binding(() => Boolean(root.opts?.gameMode?.autoDetect ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("gameMode.autoDetect", !Boolean(root.opts?.gameMode?.autoDetect ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("gameMode.autoDetect", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("PLUGIN, UPDATES & DIAGNOSTICS"))
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Watch for shell updates"))
            item.subtitle = Qt.binding(() => Translation.tr("Notify when a newer iNiR release is available"))
            item.checked = Qt.binding(() => Boolean(root.opts?.shellUpdates?.enabled ?? true))
            item.modified = Qt.binding(() => Boolean(root.opts?.shellUpdates?.enabled ?? true) !== true)
            item.toggled.connect(() => Config.setNestedValue("shellUpdates.enabled", !Boolean(root.opts?.shellUpdates?.enabled ?? true)))
            item.resetRequested.connect(() => Config.setNestedValue("shellUpdates.enabled", true))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.actionRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Shell updates"))
            item.subtitle = Qt.binding(() => root.updateStatusText)
            item.buttonText = Qt.binding(() => ShellUpdates.hasUpdate ? Translation.tr("Open") : Translation.tr("Check"))
            item.iconName = "system_update"
            item.triggered.connect(() => {
                if (ShellUpdates.hasUpdate) {
                    SilkState.closeAll()
                    ShellUpdates.openOverlay()
                } else {
                    ShellUpdates.check()
                }
            })
        }
    }

    // Live plugin & environment diagnostics card
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: diagCol.implicitHeight + 18
        radius: SilkStyle.radiusRow
        color: SilkStyle.fillQuiet
        border.width: 1
        border.color: SilkStyle.colorThread

        ColumnLayout {
            id: diagCol
            anchors.fill: parent
            anchors.margins: 9
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 4

            Text {
                text: "SiLKNiR v" + root.pluginVersion + " · inir-hub (" + String(root.silknirManifest?.provides ?? "modules/silknir") + ")"
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeMeta
                font.weight: Font.DemiBold
                color: SilkStyle.colorAmber
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: Translation.tr("Compositor") + ": " + String(CompositorService.compositor || "wayland")
                    + (CompositorService.niriNative ? " (niriNative)" : "")
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorSilk
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: Translation.tr("Monitors") + ": " + root.outputSummary
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorBone
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideMiddle
                text: Translation.tr("SiLKNiR config") + ": " + Directories.shortHomePath(SilkConfig.filePath)
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeMicro
                color: SilkStyle.colorMute
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideMiddle
                text: Translation.tr("Shell config") + ": " + Directories.shortHomePath(Directories.configPath + "/inir/config.json")
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeMicro
                color: SilkStyle.colorMute
            }
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.actionRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Reset all SiLKNiR settings"))
            item.subtitle = Qt.binding(() => root.confirmResetAll
                ? Translation.tr("Click Confirm to restore every silknir.json option to factory defaults")
                : Translation.tr("Restore all SiLKNiR preferences to defaults (keeps config.json untouched)"))
            item.buttonText = Qt.binding(() => root.confirmResetAll ? Translation.tr("Confirm") : Translation.tr("Reset all"))
            item.iconName = "restart_alt"
            item.danger = true
            item.triggered.connect(() => {
                if (!root.confirmResetAll) {
                    root.confirmResetAll = true
                    return
                }
                SilkConfig.resetAll()
                root.confirmResetAll = false
            })
        }
    }
}

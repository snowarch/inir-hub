pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// 7. Frame & Corners page: SilkFrame mode (interactive / static ambient / off),
// corner filigree, top crest, perimeter border, frame margin scale and desktop context menu.
ColumnLayout {
    id: root
    spacing: 10

    readonly property var frameKeys: [
        "frameMode", "frameShowCorners", "frameShowCrest", "frameShowBorder",
        "frameMarginScale", "desktopMenuEnabled"
    ]

    SilkSettingsControls { id: ctrl }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("SILK FRAME & FILIGREE"))
            item.canReset = Qt.binding(() => SilkConfig.isSectionModified(root.frameKeys))
            item.resetRequested.connect(() => SilkConfig.resetSection(root.frameKeys))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.choiceRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Frame mode"))
            item.subtitle = Qt.binding(() => Translation.tr("Interactive enables bars and rail; Static keeps only the passive frame; Off unloads the frame"))
            item.options = Qt.binding(() => [
                { id: "interactive", label: Translation.tr("Interactive") },
                { id: "ambient", label: Translation.tr("Static (Ambient)") },
                { id: "hidden", label: Translation.tr("Off (Hidden)") }
            ])
            item.currentValue = Qt.binding(() => SilkConfig.frameMode)
            item.modified = Qt.binding(() => SilkConfig.isModified("frameMode"))
            item.picked.connect(val => SilkState.setFrameMode(val))
            item.resetRequested.connect(() => SilkConfig.resetKey("frameMode"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Corner filigree"))
            item.subtitle = Qt.binding(() => Translation.tr("Display SilkCorner vector ornaments on top-left and bottom-right"))
            item.checked = Qt.binding(() => SilkConfig.frameShowCorners)
            item.interactive = Qt.binding(() => SilkConfig.frameMode !== "hidden")
            item.modified = Qt.binding(() => SilkConfig.isModified("frameShowCorners"))
            item.toggled.connect(() => SilkConfig.setValue("frameShowCorners", !SilkConfig.frameShowCorners))
            item.resetRequested.connect(() => SilkConfig.resetKey("frameShowCorners"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Top silk crest"))
            item.subtitle = Qt.binding(() => Translation.tr("Display SilkCrest emblem centered along the top frame edge"))
            item.checked = Qt.binding(() => SilkConfig.frameShowCrest)
            item.interactive = Qt.binding(() => SilkConfig.frameMode !== "hidden")
            item.modified = Qt.binding(() => SilkConfig.isModified("frameShowCrest"))
            item.toggled.connect(() => SilkConfig.setValue("frameShowCrest", !SilkConfig.frameShowCrest))
            item.resetRequested.connect(() => SilkConfig.resetKey("frameShowCrest"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Perimeter silk border"))
            item.subtitle = Qt.binding(() => Translation.tr("Show workspace-tinted 1 px silk thread border around the screen"))
            item.checked = Qt.binding(() => SilkConfig.frameShowBorder)
            item.interactive = Qt.binding(() => SilkConfig.frameMode !== "hidden")
            item.modified = Qt.binding(() => SilkConfig.isModified("frameShowBorder"))
            item.toggled.connect(() => SilkConfig.setValue("frameShowBorder", !SilkConfig.frameShowBorder))
            item.resetRequested.connect(() => SilkConfig.resetKey("frameShowBorder"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sliderRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Frame margin scale"))
            item.subtitle = Qt.binding(() => Translation.tr("Scale inset distance of the silk frame and corner ornaments"))
            item.minValue = 50
            item.maxValue = 140
            item.stepSize = 5
            item.interactive = Qt.binding(() => SilkConfig.frameMode !== "hidden")
            item.value = Qt.binding(() => SilkConfig.frameMarginScale)
            item.valueText = Qt.binding(() => SilkConfig.frameMarginScale + "%")
            item.modified = Qt.binding(() => SilkConfig.isModified("frameMarginScale"))
            item.moved.connect(v => SilkConfig.setValue("frameMarginScale", Math.round(v)))
            item.resetRequested.connect(() => SilkConfig.resetKey("frameMarginScale"))
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.sectionHeader
        onLoaded: item.title = Qt.binding(() => Translation.tr("DESKTOP INTERACTION"))
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: ctrl.toggleRow
        onLoaded: {
            item.title = Qt.binding(() => Translation.tr("Desktop context menu"))
            item.subtitle = Qt.binding(() => Translation.tr("Enable native Silksong right-click menu on the desktop surface"))
            item.checked = Qt.binding(() => SilkConfig.desktopMenuEnabled)
            item.modified = Qt.binding(() => SilkConfig.isModified("desktopMenuEnabled"))
            item.toggled.connect(() => SilkConfig.setValue("desktopMenuEnabled", !SilkConfig.desktopMenuEnabled))
            item.resetRequested.connect(() => SilkConfig.resetKey("desktopMenuEnabled"))
        }
    }
}

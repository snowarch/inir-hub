pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.kit
import qs.services

// The Crystal recipe (appearance.crystal) with the glass itself on top: every control writes what the slab reads.
ColumnLayout {
    id: root
    Layout.fillWidth: true
    spacing: 14

    readonly property var presetNames: ({ crystal: Translation.tr("Crystal"), clear: Translation.tr("Clear glass"), frost: Translation.tr("Frost"),
        liquid: Translation.tr("Liquid"), ember: Translation.tr("Ember"), quiet: Translation.tr("Soft") })

    component SliderRow: ColumnLayout {
        id: row
        required property string key
        required property string label
        property string description: ""
        property string suffix: "%"
        property real to: 100
        readonly property real current: Number(CrystalStyle.cfg?.[row.key] ?? CrystalStyle.factory[row.key])
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignTop
        spacing: 3
        RowLayout {
            Layout.fillWidth: true
            StyledText {
                Layout.fillWidth: true
                text: row.label
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnLayer1
            }
            StyledText {
                text: Math.round(slider.pressed ? slider.value : row.current) + row.suffix
                font.family: Appearance.font.family.monospace
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colPrimary
            }
        }
        StyledText {
            Layout.fillWidth: true
            visible: row.description.length > 0
            text: row.description
            wrapMode: Text.WordWrap
            font.pixelSize: Appearance.font.pixelSize.smallest
            color: Appearance.colors.colSubtext
        }
        StyledSlider {
            id: slider
            Layout.fillWidth: true
            from: 0
            to: row.to
            stepSize: 1
            value: row.current
            configuration: StyledSlider.Configuration.S
            settingsSearchLabel: row.label
            settingsSearchDescription: row.description
            settingsSearchKeywords: ["crystal", "glass", row.label.toLowerCase()]
            onMoved: Config.setNestedValue("appearance.crystal." + row.key, Math.round(slider.value))
        }
    }

    component Caption: StyledText {
        Layout.fillWidth: true
        font.pixelSize: Appearance.font.pixelSize.small
        font.weight: Font.DemiBold
        color: Appearance.colors.colOnLayer1
    }

    // The slab over the wallpaper, sharp around it so the wall's bend shows.
    Item {
        id: stage
        Layout.fillWidth: true
        implicitHeight: 220

        Image {
            id: scene
            anchors.fill: parent
            source: WallpaperListener.wallpaperUrlForScreen(root.QsWindow?.window?.screen ?? null)
            sourceSize.width: 1100
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: scene.width
                    height: scene.height
                    radius: Appearance.rounding.normal
                }
            }
        }
        CrystalGlass {
            id: slab
            x: 24
            y: 24
            width: stage.width - stage.height - 12
            height: stage.height - 48
            radius: Appearance.rounding.large
            screenX: slab.x
            screenY: slab.y
            screenWidth: stage.width
            screenHeight: stage.height
            ColumnLayout {
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 28 }
                spacing: 4
                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Crystal")
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.huge
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer0
                }
                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Cut glass that bends and colours what is behind it")
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colOnLayer0
                }
            }
        }
        CrystalGlass {
            id: disc
            x: stage.width - disc.width - 24
            anchors.verticalCenter: parent.verticalCenter
            width: stage.height - 64
            height: disc.width
            radius: disc.width / 2
            screenX: disc.x
            screenY: disc.y
            screenWidth: stage.width
            screenHeight: stage.height
            readable: false
        }
    }

    ConfigSelectionArray {
        enableSettingsSearch: false
        currentValue: CrystalStyle.preset
        onSelected: value => CrystalStyle.applyPreset(value)
        options: Object.keys(CrystalStyle.presets).map(name => ({ displayName: root.presetNames[name] ?? name, value: name }))
    }

    Caption { text: Translation.tr("Colour of the light") }
    ConfigSelectionArray {
        currentValue: CrystalStyle.colours
        onSelected: value => Config.setNestedValue("appearance.crystal.colours", value)
        options: [
            { displayName: Translation.tr("Prism"), value: "prism" },
            { displayName: Translation.tr("Ice"), value: "ice" },
            { displayName: Translation.tr("Emerald"), value: "emerald" },
            { displayName: Translation.tr("Ember"), value: "ember" },
            { displayName: Translation.tr("Mono"), value: "mono" },
            { displayName: Translation.tr("Accent"), value: "accent" },
            { displayName: Translation.tr("Wallpaper"), value: "wallpaper" }
        ]
    }

    Caption { text: Translation.tr("Behind the glass") }
    ConfigSelectionArray {
        currentValue: CrystalStyle.refracts ? "wallpaper" : "compositor"
        onSelected: value => Config.setNestedValue("appearance.crystal.behind", value)
        options: [
            { displayName: Translation.tr("Wallpaper, refracted"), icon: "wallpaper", value: "wallpaper" },
            { displayName: Translation.tr("Windows, compositor blur"), icon: "blur_on", value: "compositor" }
        ]
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width >= 640 ? 2 : 1
        columnSpacing: 28
        rowSpacing: 12
        uniformCellWidths: true

        SliderRow { key: "blur"; label: Translation.tr("Blur"); to: 64; suffix: " px"; description: Translation.tr("How soft what is behind looks") }
        SliderRow { key: "tint"; label: Translation.tr("Tint"); to: 95; description: Translation.tr("How much of the theme's colour covers what is behind") }
        SliderRow { key: "depth"; label: Translation.tr("Wall thickness"); to: 24; suffix: " px"; description: Translation.tr("How wide the cut edge is") }
        SliderRow { key: "lean"; label: Translation.tr("Perspective"); description: Translation.tr("How far the face sits above its walls") }
        SliderRow { key: "refraction"; label: Translation.tr("Refraction"); to: 200; description: Translation.tr("How far the edge bends what is behind") }
        SliderRow { key: "dispersion"; label: Translation.tr("Dispersion"); description: Translation.tr("Rainbow where the wall bends light") }
        SliderRow { key: "light"; label: Translation.tr("Edge light"); to: 150; description: Translation.tr("How bright the edges shine") }
        SliderRow { key: "iridescence"; label: Translation.tr("Iridescence"); to: 150; description: Translation.tr("Coloured light across the face") }
        SliderRow { key: "angle"; label: Translation.tr("Light angle"); to: 360; suffix: "°"; description: Translation.tr("Where the light comes from") }
    }
}

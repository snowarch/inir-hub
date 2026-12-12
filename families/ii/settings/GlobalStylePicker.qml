pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.kit

Item {
    id: root

    property string currentValue: "material"
    signal selected(string value)

    readonly property var styles: StyleChoices.styles
    readonly property real gap: 10
    readonly property int columns: root.width >= 5 * 148 + 4 * root.gap ? 5 : Math.max(2, Math.min(4, Math.floor((root.width + root.gap) / (150 + root.gap))))
    readonly property real cardWidth: Math.floor((root.width - root.gap * (root.columns - 1)) / root.columns)

    Layout.fillWidth: true
    implicitHeight: grid.implicitHeight

    property int settingsSearchOptionId: -1
    function focusFromSettingsSearch() { root.forceActiveFocus() }
    Component.onCompleted: {
        if (typeof SettingsSearchRegistry === "undefined" || !SettingsSearchRegistry.dynamicRegistrationEnabled)
            return
        let page = null
        for (let p = root.parent; p && !page; p = p.parent)
            if (p.hasOwnProperty("settingsPageIndex")) page = p
        const names = root.styles.map(style => String(style.name).toLowerCase())
        root.settingsSearchOptionId = SettingsSearchRegistry.registerOption({
            control: root,
            pageIndex: page?.settingsPageIndex ?? -1,
            pageName: page?.settingsPageName ?? "",
            section: Translation.tr("Global Style"),
            label: Translation.tr("Global Style"),
            description: names.join(", "),
            keywords: names
        })
    }
    Component.onDestruction: if (typeof SettingsSearchRegistry !== "undefined") SettingsSearchRegistry.unregisterControl(root)

    GridLayout {
        id: grid
        width: root.width
        columns: root.columns
        columnSpacing: root.gap
        rowSpacing: root.gap

        Repeater {
            model: root.styles
            delegate: RippleButton {
                id: card
                required property var modelData
                required property int index
                readonly property bool chosen: root.currentValue === card.modelData.value
                readonly property bool broad: (root.columns === 3 || root.columns === 4) && (card.index === 0 || card.index === root.styles.length - 1)
                readonly property color ink: card.chosen
                    ? ColorUtils.ensureReadable(Appearance.colors.colOnLayer2, Appearance.m3colors.m3secondaryContainer, 4.5)
                    : Appearance.colors.colOnLayer2
                Layout.columnSpan: card.broad ? 2 : 1
                Layout.preferredWidth: card.broad ? 2 * root.cardWidth + root.gap : root.cardWidth
                Layout.preferredHeight: 180
                buttonRadius: Appearance.rounding.normal
                colBackground: card.chosen ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer2
                colBackgroundHover: card.chosen ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer2Hover
                colRipple: card.chosen ? Appearance.colors.colSecondaryContainerActive : Appearance.colors.colLayer2Active
                Accessible.name: card.modelData.name
                Accessible.description: card.modelData.line
                onClicked: root.selected(card.modelData.value)

                contentItem: Item {
                    anchors.fill: parent
                    StyleArt {
                        style: card.modelData.value
                        awake: card.chosen || card.hovered || card.activeFocus
                        radius: card.buttonRadius
                        inset: 14
                        head: 82
                    }
                    ColumnLayout {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                        spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            StyledText {
                                Layout.fillWidth: true
                                text: card.modelData.name
                                elide: Text.ElideRight
                                font.pixelSize: Appearance.font.pixelSize.large
                                font.weight: Font.DemiBold
                                color: card.ink
                            }
                            MaterialSymbol {
                                visible: card.chosen
                                text: "check"
                                iconSize: 18
                                color: card.ink
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: card.modelData.line
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: card.chosen ? card.ink : Appearance.colors.colSubtext
                        }
                    }
                }
            }
        }
    }
}

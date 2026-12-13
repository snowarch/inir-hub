pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.welcome
import qs.modules.iris.style
import qs.modules.iris.preview
import qs.modules.iris.prism.core
import qs.modules.iris.prism.controls
import qs.modules.iris.components as Iris

// The last step in Prism's voice: the desktop as it now stands, live, with what was chosen under it; beside it the
// things worth knowing on day one as rows that act where they stand, each with its keys. Nothing boxed.
Flickable {
    id: page
    Iris.IrisScrollFeel {}
    readonly property var root: WelcomeHost.wizard
    readonly property bool narrow: width < 820
    readonly property real gap: root.compact ? 24 : 34
    readonly property real sideWidth: page.narrow ? page.width : Math.min(460, Math.max(340, page.width * 0.42))
    readonly property real previewWidth: page.narrow ? page.width
        : Math.min(page.width - page.sideWidth - page.gap,
            (page.height - page.topMargin - page.bottomMargin - facts.implicitHeight - 18) * root.screenAspect)
    width: root.stepWidth
    contentHeight: grid.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    topMargin: root.compact ? 8 : 14
    bottomMargin: 8

    readonly property var summary: [
        { label: Translation.tr("Layout"), value: root.familyWelcome?.startSummary ?? "" },
        { label: Translation.tr("Theme"), value: root.familyWelcome?.styleSummary ?? "" },
        { label: Translation.tr("Effects"), value: root.effectivePerformancePreset === "custom" ? Translation.tr("Custom") : root.currentPerformancePreset.name }
    ].filter(row => String(row.value).length > 0)

    readonly property var tries: [
        { glyph: "search", name: Translation.tr("App launcher"), line: Translation.tr("Apps, files and actions"), keys: ["Super", "Space"], verb: ["overview", "toggle"] },
        { glyph: "content_paste", name: Translation.tr("Clipboard history"), line: Translation.tr("Everything you copied"), keys: ["Super", "V"], verb: ["clipboard", "toggle"] },
        { glyph: "wallpaper", name: Translation.tr("Wallpapers"), line: Translation.tr("Choose a background"), keys: ["Ctrl", "Alt", "T"], verb: ["wallpaperSelector", "toggle"] },
        { glyph: "tune", name: Translation.tr("Settings"), line: Translation.tr("Every option, searchable"), keys: ["Super", ","], verb: ["settings"] },
        { glyph: "keyboard", name: Translation.tr("All shortcuts"), line: Translation.tr("Open the full shortcut list"), keys: ["Super", "/"], verb: ["cheatsheet", "toggle"] }
    ]

    GridLayout {
        id: grid
        width: page.width
        columns: page.narrow ? 1 : 2
        columnSpacing: page.gap
        rowSpacing: 22

        ColumnLayout {
            Layout.preferredWidth: page.previewWidth
            Layout.alignment: Qt.AlignTop
            spacing: 18

            // The subject: the person's own desktop, with the arrangement and theme just chosen.
            IrisScreenPreview {
                Layout.preferredWidth: page.previewWidth
                Layout.preferredHeight: Math.max(180, page.previewWidth / page.root.screenAspect)
                screen: page.root.focusedScreen
                maxScale: 1
                radius: IrisStyle.radiusPlate
            }
            RowLayout {
                id: facts
                Layout.fillWidth: true
                spacing: 26
                Repeater {
                    model: page.summary
                    ColumnLayout {
                        id: fact
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: 2
                        PrismText { Layout.fillWidth: true; text: fact.modelData.label; prose: false; color: PrismTheme.ink2; font.pixelSize: PrismTheme.small }
                        PrismText { Layout.fillWidth: true; text: fact.modelData.value; font.pixelSize: PrismTheme.head; font.weight: Font.DemiBold }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.preferredWidth: page.sideWidth
            Layout.fillWidth: page.narrow
            Layout.alignment: Qt.AlignTop
            spacing: 0

            // A group head as Prism draws one: its mark, its name, then the rows under it.
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 6
                spacing: 12
                PrismGlyph { text: "bolt"; filled: true; color: PrismTheme.accentInk; iconSize: PrismTheme.dp(20) }
                PrismText { Layout.fillWidth: true; text: Translation.tr("Try it now"); font.pixelSize: PrismTheme.head; font.weight: Font.DemiBold }
            }
            Repeater {
                model: page.tries
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: Math.max(PrismTheme.dp(56), words.implicitHeight + PrismTheme.dp(18))
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: row.modelData.name
                    function act(): void { ShellExec.inir(row.modelData.verb) }
                    Keys.onReturnPressed: row.act()
                    Keys.onSpacePressed: row.act()

                    Iris.IrisHairline { visible: row.index > 0; anchors { left: parent.left; leftMargin: 32; right: parent.right; top: parent.top } }
                    Rectangle {
                        anchors.fill: parent
                        anchors.topMargin: 2
                        anchors.bottomMargin: 2
                        anchors.leftMargin: -10
                        anchors.rightMargin: -10
                        radius: IrisStyle.radiusRow
                        color: area.pressed ? PrismTheme.fillPress : area.containsMouse ? PrismTheme.fillHover : "transparent"
                        border.width: row.activeFocus ? PrismTheme.dp(2) : 0
                        border.color: PrismTheme.accent
                        Behavior on color { ColorAnimation { duration: PrismTheme.ms(120); easing.type: Easing.OutCubic } }
                    }
                    PrismGlyph {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.glyph
                        color: PrismTheme.ink2
                        iconSize: PrismTheme.dp(20)
                    }
                    Column {
                        id: words
                        anchors { left: parent.left; leftMargin: 32; right: keys.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 1
                        PrismText { width: parent.width; text: row.modelData.name; font.weight: Font.Medium }
                        PrismText { width: parent.width; text: row.modelData.line; color: PrismTheme.ink2; font.pixelSize: PrismTheme.small }
                    }
                    Row {
                        id: keys
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Repeater {
                            model: row.modelData.keys
                            PrismKey {
                                id: cap
                                required property string modelData
                                width: Math.max(height, label.implicitWidth + PrismTheme.dp(16))
                                height: PrismTheme.dp(26)
                                radius: PrismTheme.dp(7)
                                hovered: area.containsMouse
                                down: area.pressed
                                PrismText { id: label; anchors.centerIn: parent; text: cap.modelData; font.pixelSize: PrismTheme.small; font.weight: Font.DemiBold; color: PrismTheme.ink }
                            }
                        }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: row.act()
                    }
                }
            }
            Iris.IrisHairline { Layout.fillWidth: true; Layout.topMargin: 6 }
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 16
                spacing: 8
                Repeater {
                    model: [
                        { label: Translation.tr("Docs"), glyph: "menu_book", url: "https://inir.space/docs/" },
                        { label: Translation.tr("Troubleshoot"), glyph: "build", url: "https://inir.space/docs/limitations/" },
                        { label: Translation.tr("Report"), glyph: "bug_report", url: "https://github.com/snowarch/inir/issues" }
                    ]
                    PrismPill {
                        required property var modelData
                        tone: "quiet"
                        glyph: modelData.glyph
                        text: modelData.label
                        onClicked: Qt.openUrlExternally(modelData.url)
                    }
                }
            }
        }
    }
}

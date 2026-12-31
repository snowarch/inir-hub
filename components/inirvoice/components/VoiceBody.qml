pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"
import "../views"

// Flagship 2-pane studio interior matching iNiRPrint (PrintBody) & iNiRCalendar (CalendarBody):
// Left VoiceSidebarRail (wrapped in AnsiVoiceFrame in ANSi) + 1px hairline divider + spacious
// right page canvas with calm header, VoiceIconButton action cluster, and Alt+1..5 navigation.
Item {
    id: root

    property bool open: false
    property color scrollColor: VoiceStyle.subtext
    readonly property real d: VoiceStyle.density
    readonly property bool compactRail: root.width > 0 && root.width < Math.round(640 * root.d)
    readonly property real naturalHeight: Math.round(580 * root.d)

    implicitWidth: Math.round(820 * root.d)
    implicitHeight: root.naturalHeight

    readonly property var pageMeta: ({
        dictate:  { title: VoiceState.tr("tab.dictate"),  sub: VoiceState.tr("dictate.placeholder") },
        memos:    { title: VoiceState.tr("memos.title"),  sub: VoiceState.tr("memos.count", { n: VoiceState.memos.length }) },
        commands: { title: VoiceState.tr("commands.title"), sub: VoiceState.tr("commands.hint") },
        speak:    { title: VoiceState.tr("speak.title"),  sub: VoiceState.tr("speak.placeholder") },
        settings: { title: VoiceState.tr("tab.settings"), sub: VoiceState.resolvedSttLabel }
    })

    readonly property var currentMeta: root.pageMeta[VoiceState.activeTab] ?? root.pageMeta.dictate

    Shortcut { sequence: "Alt+1"; enabled: root.open; onActivated: VoiceState.activeTab = "dictate" }
    Shortcut { sequence: "Alt+2"; enabled: root.open; onActivated: VoiceState.activeTab = "memos" }
    Shortcut { sequence: "Alt+3"; enabled: root.open; onActivated: VoiceState.activeTab = "commands" }
    Shortcut { sequence: "Alt+4"; enabled: root.open; onActivated: VoiceState.activeTab = "speak" }
    Shortcut { sequence: "Alt+5"; enabled: root.open; onActivated: VoiceState.activeTab = "settings" }

    RowLayout {
        anchors.fill: parent
        spacing: VoiceStyle.isAnsi ? 8 : 0

        // ── Left Navigation Sidebar Rail ──
        Item {
            Layout.fillHeight: true
            Layout.preferredWidth: VoiceStyle.isAnsi ? (rail.implicitWidth + 16) : rail.implicitWidth

            AnsiVoiceFrame {
                visible: VoiceStyle.isAnsi
                anchors.fill: parent
                title: VoiceState.tr("title")
                status: VoiceStyle.say(VoiceState.sttReady ? "local" : "setup")
                padX: 4
                padY: 2
            }

            VoiceSidebarRail {
                id: rail
                anchors.fill: parent
                anchors.leftMargin: VoiceStyle.isAnsi ? 8 : 0
                anchors.rightMargin: VoiceStyle.isAnsi ? 8 : 0
                anchors.topMargin: VoiceStyle.isAnsi ? 18 : 0
                anchors.bottomMargin: VoiceStyle.isAnsi ? 14 : 0
                compact: root.compactRail
            }
        }

        // 1px vertical hairline divider (Material / iRiS / Waffle / NiHiL)
        Rectangle {
            visible: !VoiceStyle.isAnsi
            Layout.fillHeight: true
            Layout.topMargin: Math.round(8 * root.d)
            Layout.bottomMargin: Math.round(8 * root.d)
            implicitWidth: 1
            color: VoiceStyle.hairline
            opacity: 0.65
        }

        // ── Right Content Pane ──
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: Math.round(16 * root.d)
            Layout.rightMargin: Math.round(6 * root.d)
            Layout.topMargin: Math.round(6 * root.d)
            Layout.bottomMargin: Math.round(6 * root.d)
            spacing: Math.round(12 * root.d)

            // Calm page header + quiet icon action cluster
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.d)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(1 * root.d)

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: VoiceStyle.say(root.currentMeta.title)
                        color: VoiceStyle.text
                        font.family: VoiceStyle.fontTitle
                        font.pixelSize: Math.round((VoiceStyle.isAnsi ? 15 : 18) * root.d)
                        font.weight: VoiceStyle.weight(Font.Bold)
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: VoiceStyle.say(VoiceState.statusBanner || root.currentMeta.sub)
                        color: VoiceState.statusIsError ? VoiceStyle.danger : VoiceStyle.subtext
                        font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                        font.pixelSize: VoiceStyle.typeCaption
                    }
                }

                Row {
                    Layout.alignment: Qt.AlignTop
                    spacing: Math.round(4 * root.d)

                    // 1-click Stop Background Audio badge visible from ANY tab when active
                    MouseArea {
                        visible: VoiceState.bgMediaActive
                        anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: bgStopRow.implicitWidth + 12
                        implicitHeight: Math.round(24 * root.d)
                        cursorShape: Qt.PointingHandCursor
                        onClicked: VoiceState.stopBgMedia()
                        Rectangle {
                            anchors.fill: parent
                            radius: VoiceStyle.pillRadius(height)
                            color: VoiceStyle.tintFill(VoiceStyle.danger)
                            border.width: 1
                            border.color: VoiceStyle.danger
                        }
                        RowLayout {
                            id: bgStopRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol { visible: !VoiceStyle.isAnsi; text: "stop_circle"; iconSize: 13; color: VoiceStyle.danger }
                            Text {
                                text: VoiceStyle.say(VoiceState.tr("routines.stopBg"))
                                textFormat: Text.PlainText
                                color: VoiceStyle.danger
                                font.family: VoiceStyle.fontMono
                                font.pixelSize: VoiceStyle.typeCaption
                                font.weight: Font.Bold
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    VoiceIconButton {
                        materialIcon: "refresh"
                        onClicked: VoiceState.refreshAll()
                    }

                    VoiceIconButton {
                        materialIcon: "dock_to_bottom"
                        selected: VoiceState.barIndicatorEnabled
                        onClicked: {
                            VoiceState.barIndicatorEnabled = !VoiceState.barIndicatorEnabled
                            VoiceState.saveSettings()
                        }
                    }

                    VoiceIconButton {
                        materialIcon: VoiceState.windowed ? "close_fullscreen" : "open_in_new"
                        selected: VoiceState.windowed
                        onClicked: VoiceState.windowed = !VoiceState.windowed
                    }

                    VoiceIconButton {
                        visible: !VoiceState.windowed
                        materialIcon: "keep"
                        selected: VoiceState.pinned
                        onClicked: VoiceState.pinned = !VoiceState.pinned
                    }

                    VoiceIconButton {
                        visible: !VoiceState.windowed
                        materialIcon: "close"
                        onClicked: VoiceState.open = false
                    }
                }
            }

            // Active page content
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                DictateView  { anchors.fill: parent; visible: VoiceState.activeTab === "dictate" }
                MemosView    { anchors.fill: parent; visible: VoiceState.activeTab === "memos" }
                CommandsView { anchors.fill: parent; visible: VoiceState.activeTab === "commands" }
                SpeakView    { anchors.fill: parent; visible: VoiceState.activeTab === "speak" }
                SettingsView { anchors.fill: parent; visible: VoiceState.activeTab === "settings" }
            }
        }
    }
}

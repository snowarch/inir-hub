pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import "../state"

// Flagship left sidebar rail matching iNiRPrint's SidebarRail & iNiRCalendar's CalendarSidebar:
// Brand squircle header + live STT status dot, 5 primary vertical navigation items with filled
// active glyphs & badges, ANSi [1]..[5] indices, and bottom Quick Dictate footer button!
Item {
    id: root

    property bool compact: false
    readonly property real d: VoiceStyle.density

    readonly property var navItems: [
        { id: "dictate",  glyph: "mic",               label: VoiceState.tr("tab.dictate"),  badge: VoiceState.recording && VoiceState.captureIntent === "dictate" ? "REC" : "", showBadge: VoiceState.recording && VoiceState.captureIntent === "dictate" },
        { id: "memos",    glyph: "graphic_eq",        label: VoiceState.tr("tab.memos"),    badge: String(VoiceState.memos.length), showBadge: VoiceState.memos.length > 0 },
        { id: "commands", glyph: "terminal",          label: VoiceState.tr("tab.commands"), badge: String((VoiceState.customCommands || []).length), showBadge: (VoiceState.customCommands || []).length > 0 },
        { id: "speak",    glyph: "record_voice_over", label: VoiceState.tr("tab.speak"),    badge: VoiceState.phase === "speaking" ? "TTS" : "", showBadge: VoiceState.phase === "speaking" },
        { id: "settings", glyph: "tune",              label: VoiceState.tr("tab.settings"), badge: VoiceState.downloadingModelId ? `${VoiceState.downloadPct}%` : "", showBadge: VoiceState.downloadingModelId.length > 0 }
    ]

    implicitWidth: Math.round((root.compact ? 58 : 194) * root.d)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(6 * root.d)
        spacing: Math.round(6 * root.d)

        // Brand Header (hidden in ANSi where outer AnsiVoiceFrame shows title + status)
        RowLayout {
            visible: !VoiceStyle.isAnsi
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(root.compact ? 4 : 6 * root.d)
            Layout.rightMargin: Math.round(4 * root.d)
            Layout.topMargin: Math.round(4 * root.d)
            Layout.bottomMargin: Math.round(6 * root.d)
            spacing: Math.round(9 * root.d)

            VoiceSquircle {
                Layout.preferredWidth: Math.round(32 * root.d)
                Layout.preferredHeight: Math.round(32 * root.d)
                glyph: VoiceState.recording ? "graphic_eq" : "mic"
                tint: VoiceState.recording ? VoiceStyle.danger : (VoiceState.sttReady ? VoiceStyle.accent : VoiceStyle.warning)
            }

            ColumnLayout {
                visible: !root.compact
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: VoiceStyle.say(VoiceState.tr("title"))
                    color: VoiceStyle.text
                    font.family: VoiceStyle.fontTitle
                    font.pixelSize: VoiceStyle.typeBody
                    font.weight: VoiceStyle.weight(Font.Bold)
                }

                RowLayout {
                    spacing: Math.round(4 * root.d)

                    Rectangle {
                        width: Math.round(6 * root.d)
                        height: width
                        radius: VoiceStyle.pillRadius(width)
                        color: VoiceState.recording ? VoiceStyle.danger
                            : (VoiceState.sttReady ? VoiceStyle.success : VoiceStyle.warning)
                    }

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: VoiceStyle.say(VoiceState.recording
                            ? `REC ${VoiceState.fmtDuration(VoiceState.recordSec)}`
                            : VoiceState.resolvedSttLabel)
                        color: VoiceStyle.subtext
                        font.family: VoiceStyle.fontMain
                        font.pixelSize: Math.max(9, Math.round(10 * root.d))
                    }
                }
            }
        }

        // Primary Vertical Navigation Rail
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Math.round(3 * root.d)

            Repeater {
                model: root.navItems

                delegate: MouseArea {
                    id: navItem
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: VoiceState.activeTab === navItem.modelData.id

                    Layout.fillWidth: true
                    implicitHeight: Math.round((VoiceStyle.isAnsi ? 30 : 38) * root.d)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: VoiceState.activeTab = navItem.modelData.id

                    Rectangle {
                        anchors.fill: parent
                        radius: VoiceStyle.isAnsi ? 0 : (VoiceStyle.isNihil ? Math.round(height / 2) : VoiceStyle.radiusTile)
                        color: navItem.isCurrent
                            ? VoiceStyle.accentFill
                            : (navItem.containsMouse ? VoiceStyle.fillHover : "transparent")
                        Behavior on color { enabled: VoiceStyle.motionEnabled; ColorAnimation { duration: VoiceStyle.feedbackDuration } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round((root.compact ? 0 : (VoiceStyle.isAnsi ? 8 : 12)) * root.d)
                        anchors.rightMargin: Math.round((root.compact ? 0 : (VoiceStyle.isAnsi ? 8 : 10)) * root.d)
                        spacing: Math.round((VoiceStyle.isAnsi ? 6 : 10) * root.d)

                        Text {
                            visible: VoiceStyle.isAnsi
                            Layout.alignment: root.compact ? Qt.AlignHCenter : Qt.AlignVCenter
                            Layout.fillWidth: root.compact
                            horizontalAlignment: Text.AlignHCenter
                            text: `[${navItem.index + 1}]`
                            textFormat: Text.PlainText
                            color: navItem.isCurrent ? VoiceStyle.inkOnAccent : VoiceStyle.accent
                            font.family: VoiceStyle.fontMono
                            font.pixelSize: VoiceStyle.typeCaption
                            font.weight: navItem.isCurrent ? Font.Bold : Font.Normal
                            renderType: Text.NativeRendering
                        }

                        MaterialSymbol {
                            visible: !VoiceStyle.isAnsi
                            Layout.alignment: root.compact ? Qt.AlignHCenter : Qt.AlignVCenter
                            Layout.fillWidth: root.compact
                            horizontalAlignment: Text.AlignHCenter
                            text: navItem.modelData.glyph
                            iconSize: Math.round(18 * root.d)
                            fill: navItem.isCurrent ? 1 : 0
                            animateFill: true
                            color: navItem.isCurrent ? VoiceStyle.inkOnAccent : VoiceStyle.subtext
                        }

                        StyledText {
                            visible: !root.compact
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: VoiceStyle.say(navItem.modelData.label)
                            color: navItem.isCurrent ? VoiceStyle.inkOnAccent : VoiceStyle.text
                            font.family: VoiceStyle.isAnsi ? VoiceStyle.fontMono : VoiceStyle.fontMain
                            font.pixelSize: VoiceStyle.typeLabel
                            font.weight: navItem.isCurrent ? VoiceStyle.weight(Font.DemiBold) : VoiceStyle.weight(Font.Normal)
                        }

                        Rectangle {
                            visible: !root.compact && navItem.modelData.showBadge
                            implicitWidth: Math.max(Math.round(18 * root.d), bdgTxt.implicitWidth + Math.round(8 * root.d))
                            implicitHeight: Math.round(18 * root.d)
                            radius: VoiceStyle.pillRadius(height)
                            color: navItem.isCurrent ? Qt.alpha(VoiceStyle.inkOnAccent, 0.22) : VoiceStyle.tintFill(VoiceStyle.accent)
                            Text {
                                id: bdgTxt
                                anchors.centerIn: parent
                                text: navItem.modelData.badge
                                textFormat: Text.PlainText
                                color: navItem.isCurrent ? VoiceStyle.inkOnAccent : VoiceStyle.accent
                                font.family: VoiceStyle.fontMono
                                font.pixelSize: Math.max(9, VoiceStyle.typeCaption - 1)
                                font.weight: Font.Bold
                                renderType: Text.NativeRendering
                            }
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        // Bottom Quick Dictate Action (mirrors iNiRPrint's footer Connect VoiceButton!)
        VoiceButton {
            Layout.fillWidth: true
            implicitHeight: Math.round((VoiceStyle.isAnsi ? 30 : 36) * root.d)
            emphasized: VoiceState.recording
            destructive: VoiceState.recording
            selected: !VoiceState.recording
            glyph: VoiceState.recording ? "stop" : "mic"
            text: root.compact ? "" : (VoiceState.recording
                ? `${VoiceState.tr("action.stop")} ${VoiceState.fmtDuration(VoiceState.recordSec)}`
                : VoiceState.tr("tab.dictate"))
            onClicked: VoiceState.startCapture("dictate", false)

            MaterialSymbol {
                visible: root.compact && !VoiceStyle.isAnsi
                anchors.centerIn: parent
                text: VoiceState.recording ? "stop" : "mic"
                iconSize: Math.round(16 * root.d)
                fill: 1
                color: VoiceState.recording ? VoiceStyle.inkOnAccent : VoiceStyle.accent
            }
        }
    }
}

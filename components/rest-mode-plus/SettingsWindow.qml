pragma ComponentBehavior: Bound

// The options, on a card in the middle of the screen. Esc or a click beside it closes it.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

PanelWindow {
    id: window

    required property var options
    signal previewRequested()
    signal closeRequested()

    readonly property var onOff: [{ text: Translation.tr("On"), value: true }, { text: Translation.tr("Off"), value: false }]
    function minutes(n: int): string { return Translation.tr("%1 min").arg(n) }

    screen: GlobalStates.focusedScreen ?? GlobalStates.primaryScreen ?? Quickshell.screens[0] ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "quickshell:rest-mode-plus-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

    Rectangle { anchors.fill: parent; color: FamilyStyle.inkOnLight; opacity: 0.45 }
    MouseArea { anchors.fill: parent; onClicked: window.closeRequested() }

    Rectangle {
        id: card
        readonly property real pad: Math.round(24 * FamilyStyle.density)
        anchors.centerIn: parent
        width: Math.min(window.width - 48, Math.round(640 * FamilyStyle.density))
        height: Math.min(window.height - 48, rows.height + card.pad * 2)
        radius: FamilyStyle.radiusPanel
        color: FamilyStyle.surface
        border.width: 1
        border.color: FamilyStyle.border
        focus: true
        Keys.onEscapePressed: window.closeRequested()

        MouseArea { anchors.fill: parent }

        StyledFlickable {
            anchors.fill: parent
            anchors.margins: card.pad
            contentHeight: rows.height
            clip: true

            Column {
                id: rows
                width: parent.width
                spacing: Math.round(20 * FamilyStyle.density)

                Item {
                    width: parent.width
                    height: Math.round(36 * FamilyStyle.density)
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("Rest Mode+")
                        color: FamilyStyle.textStrong
                        font.family: FamilyStyle.fontTitle
                        font.pixelSize: FamilyStyle.typeTitle
                        font.weight: FamilyStyle.weight(Font.Bold)
                    }
                    Rectangle {
                        anchors.right: parent.right
                        width: see.implicitWidth + 32 * FamilyStyle.density
                        height: parent.height
                        radius: Math.min(height / 2, FamilyStyle.radiusRow)
                        color: seeTouch.containsMouse ? FamilyStyle.fillHover : FamilyStyle.fillQuiet
                        border.width: activeFocus ? 2 : 0
                        border.color: FamilyStyle.text
                        activeFocusOnTab: true
                        Keys.onSpacePressed: window.previewRequested()
                        Keys.onReturnPressed: window.previewRequested()
                        Accessible.role: Accessible.Button
                        Accessible.name: see.text
                        Accessible.onPressAction: window.previewRequested()
                        StyledText {
                            id: see
                            anchors.centerIn: parent
                            text: Translation.tr("Preview")
                            color: FamilyStyle.text
                            font.family: FamilyStyle.fontMain
                            font.pixelSize: FamilyStyle.typeLabel
                        }
                        MouseArea {
                            id: seeTouch
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.previewRequested()
                        }
                    }
                }

                Choice {
                    width: parent.width
                    label: Translation.tr("Look")
                    detail: Translation.tr("New: the cover beside the lyrics and round clocks. Classic: how it was before.")
                    answers: [{ text: Translation.tr("New"), value: "new" }, { text: Translation.tr("Classic"), value: "classic" }]
                    value: window.options.look
                    onPicked: v => window.options.look = v
                }
                Choice {
                    width: parent.width
                    label: Translation.tr("Rest screen time")
                    detail: (Config.options?.idle?.restTimeout ?? 0) > 0
                        ? Translation.tr("iNiR's own rest screen is on too. Set it to Never in Settings to see only this one.") : ""
                    answers: [{ text: Translation.tr("Never"), value: 0 }].concat([1, 2, 5, 10, 15, 30].map(n => ({ text: window.minutes(n), value: n * 60 })))
                    value: window.options.restSeconds
                    onPicked: v => window.options.restSeconds = v
                }
                Choice {
                    width: parent.width
                    label: Translation.tr("Don't open when focused on a window")
                    detail: Translation.tr("It only opens on the empty desktop. Doesn't affect the music timer.")
                    answers: window.onOff
                    value: window.options.restOnlyOnDesktop
                    onPicked: v => window.options.restOnlyOnDesktop = v
                }
                Choice {
                    width: parent.width
                    label: Translation.tr("Rest screen time (when listening to music)")
                    answers: [{ text: Translation.tr("Never"), value: 0 }, { text: Translation.tr("%1 s").arg(15), value: 15 },
                        { text: Translation.tr("%1 s").arg(30), value: 30 }].concat([1, 2, 5].map(n => ({ text: window.minutes(n), value: n * 60 })))
                    value: window.options.musicSeconds
                    onPicked: v => window.options.musicSeconds = v
                }
                Choice {
                    width: parent.width
                    label: Translation.tr("Don't open when focused on a window (for music)")
                    detail: Translation.tr("It only opens on the empty desktop. Only affects the music timer.")
                    answers: window.onOff
                    value: window.options.musicOnlyOnDesktop
                    onPicked: v => window.options.musicOnlyOnDesktop = v
                }
                Choice {
                    width: parent.width
                    label: Translation.tr("Music from")
                    detail: Translation.tr("Music sites in a browser count too, and YouTube when the song has lyrics. Other videos don't.")
                    answers: [{ text: Translation.tr("Any music app"), value: "any" }, { text: Translation.tr("Only Spotify"), value: "spotify" }]
                    value: window.options.source
                    onPicked: v => window.options.source = v
                }
                Choice {
                    width: parent.width
                    label: Translation.tr("While music plays, show")
                    answers: [{ text: Translation.tr("Bars"), value: false }, { text: Translation.tr("Lyrics"), value: true }]
                    value: window.options.lyrics
                    onPicked: v => window.options.lyrics = v
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.silknir.core

// Bottom bar for SilkWallpapers: search input pill (/ or Ctrl+F), view mode capsules (1/2/3),
// live preview & adaptive palette toggles, and keyboard-first focus helpers.
RowLayout {
    id: root

    required property string viewMode
    required property bool pathMode
    required property bool isOnline
    required property string provider
    required property bool livePreview
    required property bool syncAdaptive

    readonly property bool searchFocused: wallSearch.activeFocus
    readonly property string searchText: wallSearch.text

    signal queryEdited(string text)
    signal searchSubmitted(bool shiftHeld)
    signal searchEscaped()
    signal navigateHorizontal(int delta)
    signal navigateVertical(int dir)
    signal tabCycleRequested(int delta)
    signal viewModeSelected(string mode)
    signal livePreviewToggled()
    signal syncAdaptiveToggled()

    function focusSearch(): void {
        wallSearch.forceActiveFocus()
        wallSearch.selectAll()
    }

    function clearSearch(): void {
        if (wallSearch.text.length > 0)
            wallSearch.text = ""
    }

    spacing: 6

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 30
        radius: 15
        color: SilkStyle.fillQuiet
        border.width: 1
        border.color: wallSearch.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 6
            spacing: 6

            Text {
                text: root.pathMode ? "folder_open" : "search"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeMeta
                color: (root.pathMode || wallSearch.activeFocus) ? SilkStyle.colorAmber : SilkStyle.colorMute
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    visible: wallSearch.text.length === 0
                    text: root.isOnline
                        ? (Translation.tr("Search") + " " + root.provider + " (/)")
                        : Translation.tr("Filter wallpapers or path (~/...) — / to search")
                    elide: Text.ElideRight
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorMute
                }

                TextInput {
                    id: wallSearch
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    color: SilkStyle.colorSilk
                    selectionColor: SilkStyle.fillActive
                    selectedTextColor: SilkStyle.colorSilk
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    clip: true
                    selectByMouse: true

                    onTextChanged: root.queryEdited(wallSearch.text)

                    Keys.onEscapePressed: event => {
                        if (wallSearch.text.length > 0)
                            wallSearch.text = ""
                        root.searchEscaped()
                        event.accepted = true
                    }
                    Keys.onTabPressed: event => {
                        root.tabCycleRequested(1)
                        event.accepted = true
                    }
                    Keys.onBacktabPressed: event => {
                        root.tabCycleRequested(-1)
                        event.accepted = true
                    }
                    Keys.onUpPressed: event => {
                        root.navigateVertical(-1)
                        event.accepted = true
                    }
                    Keys.onDownPressed: event => {
                        root.navigateVertical(1)
                        event.accepted = true
                    }
                    Keys.onLeftPressed: event => {
                        if (wallSearch.text.length === 0) {
                            root.navigateHorizontal(-1)
                            event.accepted = true
                        }
                    }
                    Keys.onRightPressed: event => {
                        if (wallSearch.text.length === 0) {
                            root.navigateHorizontal(1)
                            event.accepted = true
                        }
                    }
                    Keys.onReturnPressed: event => {
                        root.searchSubmitted(Boolean(event.modifiers & Qt.ShiftModifier))
                        event.accepted = true
                    }
                    Keys.onEnterPressed: event => {
                        root.searchSubmitted(Boolean(event.modifiers & Qt.ShiftModifier))
                        event.accepted = true
                    }
                }
            }

            // Clear search button
            Rectangle {
                visible: wallSearch.text.length > 0
                implicitWidth: 20
                implicitHeight: 20
                radius: 10
                color: clearMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread

                Text {
                    anchors.centerIn: parent
                    text: "close"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorBone
                }

                MouseArea {
                    id: clearMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        wallSearch.text = ""
                        root.searchEscaped()
                    }
                }
            }
        }
    }

    // View mode selector capsules: Inclinado (1) | Galería (2) | Cuadrícula (3)
    Repeater {
        model: [
            { id: "skewed", icon: "view_carousel", label: Translation.tr("Inclinado") },
            { id: "gallery", icon: "photo_size_select_large", label: Translation.tr("Galería") },
            { id: "grid", icon: "grid_view", label: Translation.tr("Cuadrícula") }
        ]
        delegate: Rectangle {
            id: modePill
            required property var modelData
            readonly property bool active: root.viewMode === String(modePill.modelData.id)

            implicitWidth: modeRow.implicitWidth + 14
            implicitHeight: 28
            radius: 14
            color: modePill.active ? SilkStyle.fillActive : (mMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet)
            border.width: 1
            border.color: modePill.active ? SilkStyle.colorAmber : SilkStyle.colorThread

            Row {
                id: modeRow
                anchors.centerIn: parent
                spacing: 4
                Text { text: String(modePill.modelData.icon); font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMicro; color: modePill.active ? SilkStyle.colorAmber : SilkStyle.colorMute; anchors.verticalCenter: parent.verticalCenter }
                Text { text: String(modePill.modelData.label); font.family: SilkStyle.fontBody; font.pixelSize: SilkStyle.typeMicro; color: modePill.active ? SilkStyle.colorSilk : SilkStyle.colorBone; anchors.verticalCenter: parent.verticalCenter }
            }

            MouseArea {
                id: mMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.viewModeSelected(String(modePill.modelData.id))
            }
        }
    }

    // Quick toggles: Preview + Adaptive
    Rectangle {
        implicitWidth: prvRow.implicitWidth + 12
        implicitHeight: 28
        radius: 14
        color: root.livePreview ? SilkStyle.fillActive : SilkStyle.fillQuiet
        border.width: 1
        border.color: root.livePreview ? SilkStyle.colorAmber : SilkStyle.colorThread

        Row {
            id: prvRow
            anchors.centerIn: parent
            spacing: 4
            Text { text: "visibility"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMicro; color: root.livePreview ? SilkStyle.colorAmber : SilkStyle.colorMute; anchors.verticalCenter: parent.verticalCenter }
            Text { text: Translation.tr("Preview"); font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeMicro; color: root.livePreview ? SilkStyle.colorSilk : SilkStyle.colorMute; anchors.verticalCenter: parent.verticalCenter }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.livePreviewToggled()
        }
    }

    Rectangle {
        implicitWidth: palRow.implicitWidth + 12
        implicitHeight: 28
        radius: 14
        color: root.syncAdaptive ? SilkStyle.fillActive : SilkStyle.fillQuiet
        border.width: 1
        border.color: root.syncAdaptive ? SilkStyle.colorAmber : SilkStyle.colorThread

        Row {
            id: palRow
            anchors.centerIn: parent
            spacing: 4
            Text { text: "palette"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMicro; color: root.syncAdaptive ? SilkStyle.colorAmber : SilkStyle.colorMute; anchors.verticalCenter: parent.verticalCenter }
            Text { text: Translation.tr("Adaptive"); font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeMicro; color: root.syncAdaptive ? SilkStyle.colorSilk : SilkStyle.colorMute; anchors.verticalCenter: parent.verticalCenter }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.syncAdaptiveToggled()
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common.functions
import qs.modules.silknir.core

// Left navigation sidebar for SiLKNiR Settings: live Ctrl+F search, filtered sections,
// modified-section diamond indicators and live compositor/monitor/preset status footer.
Rectangle {
    id: root

    required property var pages
    required property string activePageId
    required property bool searching
    required property string searchQuery
    required property var matchCounts

    signal searchTextEdited(string nextText)
    signal pagePicked(string pageId)
    signal escapePressed()

    function focusSearch(): void {
        searchInput.forceActiveFocus()
        searchInput.selectAll()
    }

    function clearSearchInput(): void {
        if (searchInput.text.length > 0)
            searchInput.text = ""
    }

    radius: SilkStyle.radiusCard
    color: ColorUtils.applyAlpha(SilkStyle.colorVoid, 0.56)
    border.width: 1
    border.color: SilkStyle.colorThread

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Brand header
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "auto_awesome"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeTitle
                color: SilkStyle.colorAmber
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: Translation.tr("SiLKNiR Settings")
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font.family: SilkStyle.fontDisplay
                    font.pixelSize: SilkStyle.typeLabel
                    font.weight: Font.DemiBold
                    color: SilkStyle.colorSilk
                }

                Text {
                    text: "silknir.json · config.json"
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorMute
                }
            }
        }

        // Live Ctrl+F search pill
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 32
            radius: 16
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: searchInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 6

                Text {
                    text: "search"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeMeta
                    color: searchInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorMute
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        visible: searchInput.text.length === 0
                        text: Translation.tr("Search (Ctrl+F)...")
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorMute
                    }

                    TextInput {
                        id: searchInput
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        clip: true
                        selectByMouse: true
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        color: SilkStyle.colorSilk
                        selectionColor: SilkStyle.fillActive
                        selectedTextColor: SilkStyle.colorSilk
                        onTextChanged: root.searchTextEdited(text)
                        Keys.onEscapePressed: event => {
                            root.escapePressed()
                            event.accepted = true
                        }
                    }
                }

                Text {
                    visible: searchInput.text.length > 0
                    text: "close"
                    font.family: SilkStyle.fontIcon
                    font.pixelSize: SilkStyle.typeFootnote
                    color: clrMa.containsMouse ? SilkStyle.colorSilk : SilkStyle.colorMute
                    MouseArea {
                        id: clrMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            searchInput.text = ""
                            root.searchTextEdited("")
                        }
                    }
                }
            }
        }

        // Navigation list
        ListView {
            id: navList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: root.pages

            delegate: Rectangle {
                id: navItem
                required property var modelData
                readonly property string pId: String(navItem.modelData.id)
                readonly property bool active: !root.searching && root.activePageId === navItem.pId
                readonly property bool dirty: SilkConfig.isSectionModified(navItem.modelData.keys)
                readonly property int hits: Number(root.matchCounts[navItem.pId] ?? 0)

                width: navList.width
                height: 34
                radius: SilkStyle.radiusRow
                color: navItem.active
                    ? SilkStyle.fillActive
                    : (navMa.containsMouse ? SilkStyle.fillHover : "transparent")
                border.width: 1
                border.color: navItem.active
                    ? SilkStyle.colorAmber
                    : (navMa.containsMouse ? SilkStyle.colorThread : "transparent")

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        text: String(navItem.modelData.icon)
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeLabel
                        color: navItem.active ? SilkStyle.colorAmber : SilkStyle.colorMute
                    }

                    Text {
                        Layout.fillWidth: true
                        text: Translation.tr(String(navItem.modelData.label))
                        elide: Text.ElideRight
                        font.family: SilkStyle.fontBody
                        font.pixelSize: SilkStyle.typeFootnote
                        font.weight: navItem.active ? Font.DemiBold : Font.Normal
                        color: navItem.active ? SilkStyle.colorSilk : SilkStyle.colorBone
                    }

                    Rectangle {
                        visible: !root.searching && navItem.dirty
                        width: 6
                        height: 6
                        rotation: 45
                        color: SilkStyle.colorAmber
                    }

                    Rectangle {
                        visible: root.searching && navItem.hits > 0
                        implicitWidth: hitTxt.implicitWidth + 8
                        implicitHeight: 16
                        radius: 8
                        color: SilkStyle.fillActive
                        border.width: 1
                        border.color: SilkStyle.colorAmber

                        Text {
                            id: hitTxt
                            anchors.centerIn: parent
                            text: String(navItem.hits)
                            font.family: SilkStyle.fontMono
                            font.pixelSize: SilkStyle.typeMicro
                            color: SilkStyle.colorSilk
                        }
                    }
                }

                MouseArea {
                    id: navMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pagePicked(navItem.pId)
                }
            }
        }

        // Live status footer (compositor, outputs, active theme preset)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: statusCol.implicitHeight + 12
            radius: SilkStyle.radiusRow
            color: SilkStyle.fillQuiet
            border.width: 1
            border.color: SilkStyle.colorThread

            ColumnLayout {
                id: statusCol
                anchors.fill: parent
                anchors.margins: 6
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: String(CompositorService.compositor || "wayland").toUpperCase()
                        + " · " + Quickshell.screens.length + " " + Translation.tr("out")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorBone
                }

                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: Translation.tr("Preset") + ": " + SilkConfig.themePreset
                        + (SilkConfig.ecoEffective ? (" · " + Translation.tr("Eco")) : "")
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorAmber
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.shared.background.widgets
import qs.modules.silknir.core

// Searchable per-family desktop widget catalog + category chips + dynamicOpacity toggle for SilkWidgetEdit.
ColumnLayout {
    id: root

    required property string screenName
    required property var catalogEntries
    property string searchQuery: ""
    property string activeCategory: "all"

    signal searchQueryEdited(string query)
    signal categoryPicked(string cat)
    signal widgetToggled(string key)
    signal escapePressed()

    readonly property var opts: { void Config.revision; return Config.options ?? ({}) }
    readonly property int dynamicDimPct: Math.max(0, Math.min(85, Number(root.opts?.background?.widgets?.dynamicOpacity ?? 0)))

    function isWidgetEnabled(key: string): bool {
        void Config.revision
        return DesktopWidgetLayout.enabled(root.screenName, key, false)
    }

    spacing: 8

    // Dynamic opacity dim control (shared 3.2.1 background.widgets.dynamicOpacity: 0..85%)
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 30
        radius: SilkStyle.radiusChip
        color: SilkStyle.fillQuiet
        border.width: 1
        border.color: root.dynamicDimPct > 0 ? ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.45) : SilkStyle.colorThread

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 6
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: Translation.tr("Dim behind windows")
                elide: Text.ElideRight
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorBone
            }

            Rectangle {
                implicitWidth: 22
                implicitHeight: 20
                radius: SilkStyle.radiusChip
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text { anchors.centerIn: parent; text: "-"; font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeFootnote; color: SilkStyle.colorSilk }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Config.setNestedValue("background.widgets.dynamicOpacity", Math.max(0, root.dynamicDimPct - 5))
                }
            }

            Text {
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignHCenter
                text: root.dynamicDimPct + "%"
                font.family: SilkStyle.fontMono
                font.pixelSize: SilkStyle.typeMicro
                color: root.dynamicDimPct > 0 ? SilkStyle.colorAmber : SilkStyle.colorMute
            }

            Rectangle {
                implicitWidth: 22
                implicitHeight: 20
                radius: SilkStyle.radiusChip
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text { anchors.centerIn: parent; text: "+"; font.family: SilkStyle.fontMono; font.pixelSize: SilkStyle.typeFootnote; color: SilkStyle.colorSilk }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Config.setNestedValue("background.widgets.dynamicOpacity", Math.min(85, root.dynamicDimPct + 5))
                }
            }
        }
    }

    // Filter input
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 30
        radius: 15
        color: SilkStyle.fillQuiet
        border.width: 1
        border.color: filterInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 6

            Text {
                text: "search"
                font.family: SilkStyle.fontIcon
                font.pixelSize: SilkStyle.typeMeta
                color: filterInput.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorMute
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: filterInput.text.length === 0
                    text: Translation.tr("Filter widgets...")
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    color: SilkStyle.colorMute
                }

                TextInput {
                    id: filterInput
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    color: SilkStyle.colorSilk
                    font.family: SilkStyle.fontBody
                    font.pixelSize: SilkStyle.typeFootnote
                    clip: true
                    text: root.searchQuery
                    onTextChanged: root.searchQueryEdited(text)
                    Keys.onEscapePressed: root.escapePressed()
                }
            }
        }
    }

    // Category filter chips
    Flow {
        Layout.fillWidth: true
        spacing: 4

        Repeater {
            model: [
                { id: "all", label: Translation.tr("All") },
                { id: "today", label: Translation.tr("Today") },
                { id: "media", label: Translation.tr("Media") },
                { id: "system", label: Translation.tr("System") },
                { id: "notes", label: Translation.tr("Notes") },
                { id: "decor", label: Translation.tr("Decor") },
                { id: "custom", label: Translation.tr("Custom") }
            ]

            delegate: Rectangle {
                id: catChip
                required property var modelData
                readonly property bool activeCat: root.activeCategory === catChip.modelData.id

                width: catLbl.implicitWidth + 12
                height: 22
                radius: SilkStyle.radiusChip
                color: catChip.activeCat ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: catChip.activeCat ? SilkStyle.colorAmber : SilkStyle.colorThread

                Text {
                    id: catLbl
                    anchors.centerIn: parent
                    text: catChip.modelData.label
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: catChip.activeCat ? SilkStyle.colorAmber : SilkStyle.colorBone
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.categoryPicked(catChip.modelData.id)
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: SilkStyle.colorThread
    }

    // Scrollable per-family widget catalog
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        clip: true

        ListView {
            anchors.fill: parent
            clip: true
            model: root.catalogEntries
            boundsBehavior: Flickable.StopAtBounds
            spacing: 4

            delegate: Rectangle {
                id: rowItem
                required property var modelData
                readonly property string wKey: String(rowItem.modelData?.key ?? "")
                readonly property bool enabledHere: root.isWidgetEnabled(rowItem.wKey)

                width: ListView.view ? ListView.view.width : 280
                height: 44
                clip: true
                radius: SilkStyle.radiusRow
                color: rowMouse.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: rowItem.enabledHere
                    ? ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.52)
                    : SilkStyle.colorThread

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        text: String(rowItem.modelData?.iconName ?? "widgets")
                        font.family: SilkStyle.fontIcon
                        font.pixelSize: SilkStyle.typeLabel
                        color: rowItem.enabledHere ? SilkStyle.colorAmber : SilkStyle.colorMute
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: String(rowItem.modelData?.name ?? "")
                            elide: Text.ElideRight
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeMeta
                            font.weight: rowItem.enabledHere ? Font.DemiBold : Font.Normal
                            color: rowItem.enabledHere ? SilkStyle.colorSilk : SilkStyle.colorBone
                        }

                        Text {
                            Layout.fillWidth: true
                            text: String(rowItem.modelData?.group ?? "")
                            elide: Text.ElideRight
                            font.family: SilkStyle.fontMono
                            font.pixelSize: SilkStyle.typeMicro
                            color: SilkStyle.colorMute
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 18
                        radius: 9
                        color: rowItem.enabledHere
                            ? ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.34)
                            : SilkStyle.fillQuiet
                        border.width: 1
                        border.color: rowItem.enabledHere ? SilkStyle.colorAmber : SilkStyle.colorThread

                        Rectangle {
                            width: 12
                            height: 12
                            radius: 6
                            anchors.verticalCenter: parent.verticalCenter
                            x: rowItem.enabledHere ? parent.width - width - 3 : 3
                            color: rowItem.enabledHere ? SilkStyle.colorSilk : SilkStyle.colorMute
                        }
                    }
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.widgetToggled(rowItem.wKey)
                }
            }
        }
    }
}

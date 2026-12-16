pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.arawato.style

ColumnLayout {
    id: root

    property string kindFilter: ""
    property string searchQuery: ""
    property bool installedOnly: false
    property bool showSources: false

    readonly property var kindTabs: [
        { id: "", label: "ALL" },
        { id: "family", label: "FAMILIES" },
        { id: "widget", label: "WIDGETS" },
        { id: "component", label: "COMPONENTS" },
        { id: "design", label: "DESIGNS" },
        { id: "theme", label: "THEMES" },
        { id: "iris-theme", label: "IRIS" },
        { id: "webapp", label: "WEBAPPS" }
    ]

    readonly property var filteredItems: {
        const list = Array.isArray(Hub.items) ? Hub.items : []
        const hits = list.filter(item => Hub.matches(item, root.kindFilter, root.searchQuery, root.installedOnly))
        return Hub.sorted(hits, "popular")
    }

    function addCustomSource(): void {
        const u = srcInput.text.trim()
        if (u.length === 0) return
        Hub.addSource(u)
        srcInput.text = ""
    }

    Component.onCompleted: {
        Hub.ensureLoaded()
        const reqKind = Hub.takeKind()
        if (reqKind.length > 0) root.kindFilter = reqKind
        const reqId = Hub.takeRequest()
        if (reqId.length > 0) {
            root.searchQuery = reqId
            hubSearch.text = reqId
        }
    }

    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 26
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: hubSearch.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 7; anchors.rightMargin: 7; spacing: 5
                Text { text: "⌕"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                TextInput {
                    id: hubSearch
                    Layout.fillWidth: true
                    color: ArawatoStyle.bone
                    font.family: ArawatoStyle.fontUi
                    font.pixelSize: ArawatoStyle.textSmall
                    selectByMouse: true
                    onTextChanged: root.searchQuery = text
                    Text {
                        visible: hubSearch.text.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("SEARCH HUB CATALOG...")
                        color: ArawatoStyle.mute
                        font.family: ArawatoStyle.fontUi
                        font.pixelSize: ArawatoStyle.textSmall
                    }
                }
            }
        }

        Rectangle {
            implicitWidth: instLbl.implicitWidth + 14; implicitHeight: 26
            color: root.installedOnly ? ArawatoStyle.crimson : (instMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
            border.width: 1; border.color: root.installedOnly ? ArawatoStyle.crimson : ArawatoStyle.dim
            Text { id: instLbl; anchors.centerIn: parent; text: Translation.tr("[INSTALLED]"); color: root.installedOnly ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: root.installedOnly }
            MouseArea { id: instMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.installedOnly = !root.installedOnly }
        }

        Rectangle {
            visible: Hub.updates > 0
            implicitWidth: upAllLbl.implicitWidth + 14; implicitHeight: 26
            color: upAllMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.graphiteActive
            border.width: 1; border.color: ArawatoStyle.crimson
            Text { id: upAllLbl; anchors.centerIn: parent; text: Translation.tr("[UPDATE ALL]") + " (" + Hub.updates + ")"; color: upAllMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true }
            MouseArea { id: upAllMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.updateAll() }
        }

        Rectangle {
            implicitWidth: srcBtnLbl.implicitWidth + 14; implicitHeight: 26
            color: root.showSources ? ArawatoStyle.crimson : (srcBtnMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
            border.width: 1; border.color: root.showSources ? ArawatoStyle.crimson : ArawatoStyle.dim
            Text { id: srcBtnLbl; anchors.centerIn: parent; text: Translation.tr("[SOURCES]") + " (" + Hub.extraSources.length + ")"; color: root.showSources ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
            MouseArea { id: srcBtnMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.showSources = !root.showSources }
        }

        Rectangle {
            implicitWidth: syncLbl.implicitWidth + 14; implicitHeight: 26
            color: syncMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
            border.width: 1; border.color: ArawatoStyle.crimsonDim
            Text { id: syncLbl; anchors.centerIn: parent; text: Hub.loading ? Translation.tr("[SYNC...]") : Translation.tr("[↻ SYNC]"); color: syncMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true }
            MouseArea { id: syncMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.refresh(true) }
        }
    }

    Rectangle {
        visible: root.showSources
        Layout.fillWidth: true
        implicitHeight: srcCol.implicitHeight + 14
        color: ArawatoStyle.graphite
        border.width: 1
        border.color: ArawatoStyle.crimsonDim

        ColumnLayout {
            id: srcCol
            anchors.fill: parent; anchors.margins: 7; spacing: 5

            Text {
                text: "┤ " + Translation.tr("EXTRA HUB SOURCES (URL OR LOCAL DIST FOLDER)") + " ├"
                color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true
            }

            RowLayout {
                Layout.fillWidth: true; spacing: 5
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 24; color: ArawatoStyle.carbon; border.width: 1; border.color: srcInput.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
                    TextInput {
                        id: srcInput; anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; verticalAlignment: TextInput.AlignVCenter
                        color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; selectByMouse: true
                        Keys.onReturnPressed: root.addCustomSource()
                        Text { visible: srcInput.text.length === 0; anchors.verticalCenter: parent.verticalCenter; text: "repo-host/index.json  or  /path/to/dist"; color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
                    }
                }
                Rectangle {
                    implicitWidth: addSrcLbl.implicitWidth + 14; implicitHeight: 24
                    color: addSrcMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
                    border.width: 1; border.color: ArawatoStyle.crimson
                    Text { id: addSrcLbl; anchors.centerIn: parent; text: Translation.tr("[+ ADD]"); color: addSrcMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true }
                    MouseArea { id: addSrcMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.addCustomSource() }
                }
            }

            Text {
                visible: Hub.extraSources.length === 0
                text: Translation.tr("  [ONLY OFFICIAL INIR HUB ACTIVE]")
                color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro
            }

            Repeater {
                model: Hub.extraSources
                delegate: RowLayout {
                    required property string modelData
                    Layout.fillWidth: true; spacing: 6
                    Text { Layout.fillWidth: true; text: "▸ " + modelData; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; elide: Text.ElideMiddle }
                    Text {
                        text: "[×]"; color: rmSrcMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro
                        MouseArea { id: rmSrcMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.removeSource(modelData) }
                    }
                }
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 4
        Repeater {
            model: root.kindTabs
            delegate: Rectangle {
                id: kChip
                required property var modelData
                readonly property bool sel: root.kindFilter === modelData.id
                implicitWidth: kLbl.implicitWidth + 12; implicitHeight: 22
                color: sel ? ArawatoStyle.crimson : (kMa.containsMouse ? ArawatoStyle.graphiteHover : ArawatoStyle.carbon)
                border.width: 1; border.color: sel ? ArawatoStyle.crimson : ArawatoStyle.dim
                Text { id: kLbl; anchors.centerIn: parent; text: kChip.modelData.label; color: kChip.sel ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: kChip.sel }
                MouseArea { id: kMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.kindFilter = kChip.modelData.id }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        color: ArawatoStyle.carbon
        border.width: 1
        border.color: ArawatoStyle.dim

        Text {
            visible: root.filteredItems.length === 0
            anchors.centerIn: parent
            width: parent.width - 32
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: Hub.loading
                ? Translation.tr("LOADING INIR HUB CATALOG...")
                : (Hub.error.length > 0
                    ? ("ERR // " + Hub.error)
                    : Translation.tr("NO MATCHING HUB ITEMS FOUND"))
            color: Hub.error.length > 0 ? ArawatoStyle.crimson : ArawatoStyle.mute
            font.family: ArawatoStyle.fontUi
            font.pixelSize: ArawatoStyle.textSmall
        }

        ListView {
            id: hubList
            anchors.fill: parent
            anchors.margins: 8
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: root.filteredItems

            delegate: Rectangle {
                id: itemCard
                required property var modelData
                readonly property string itemId: String(modelData?.id ?? "")
                readonly property string kind: String(modelData?.kind ?? "")
                readonly property bool owned: Hub.owned(modelData)
                readonly property bool isActiveFamily: kind === "family" && Plugins.active === itemId
                readonly property bool isBusy: Boolean(Hub.busy?.[itemId])
                readonly property string failMsg: String(Hub.failures?.[itemId] ?? "")
                readonly property var perms: Array.isArray(modelData?.permissions) ? modelData.permissions : []

                width: hubList.width
                height: cardRow.implicitHeight + 14
                color: ArawatoStyle.graphite
                border.width: 1
                border.color: itemCard.isActiveFamily ? ArawatoStyle.crimson : (itemCard.owned ? ArawatoStyle.ok : ArawatoStyle.dim)

                RowLayout {
                    id: cardRow
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 7; spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 96
                        Layout.preferredHeight: 60
                        Layout.alignment: Qt.AlignTop
                        color: ArawatoStyle.carbon
                        border.width: 1
                        border.color: ArawatoStyle.dim
                        clip: true

                        Text {
                            anchors.centerIn: parent
                            text: "[" + itemCard.kind.toUpperCase().slice(0, 6) + "]"
                            color: ArawatoStyle.mute
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textMicro
                        }

                        Image {
                            anchors.fill: parent
                            source: String(itemCard.modelData?.previewUrl || itemCard.modelData?.preview || "")
                            sourceSize.width: 192
                            sourceSize.height: 120
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: source.toString().length > 0 && status === Image.Ready
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true; spacing: 6
                            Text { text: "[" + Hub.kindLabel(itemCard.kind).toUpperCase() + "]"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true }
                            Text { Layout.fillWidth: true; text: String(itemCard.modelData?.name || itemCard.itemId); color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textUi; font.bold: true; elide: Text.ElideRight }
                            Text { text: "v" + String(itemCard.modelData?.version ?? "0.0.0"); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: String(itemCard.modelData?.summary ?? "")
                            color: ArawatoStyle.bone
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textSmall
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        RowLayout {
                            Layout.fillWidth: true; spacing: 8
                            Text {
                                Layout.fillWidth: true
                                text: "by " + (Array.isArray(itemCard.modelData?.authors) ? itemCard.modelData.authors.join(", ") : "community")
                                    + (itemCard.perms.length > 0 ? (" · [" + itemCard.perms.join(",") + "]") : "")
                                color: ArawatoStyle.mute
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textMicro
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                visible: itemCard.modelData?.update && !itemCard.isBusy
                                implicitWidth: uLbl.implicitWidth + 12; implicitHeight: 22
                                color: uMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.graphiteActive
                                border.width: 1; border.color: ArawatoStyle.crimson
                                Text { id: uLbl; anchors.centerIn: parent; text: Translation.tr("[UPDATE]"); color: uMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true }
                                MouseArea { id: uMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.update(itemCard.itemId) }
                            }

                            Rectangle {
                                visible: itemCard.owned && !itemCard.isBusy && (itemCard.kind === "family" || itemCard.kind === "widget" || itemCard.kind === "theme")
                                implicitWidth: useLbl.implicitWidth + 12; implicitHeight: 22
                                color: itemCard.isActiveFamily ? ArawatoStyle.ok : (useMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon)
                                border.width: 1; border.color: itemCard.isActiveFamily ? ArawatoStyle.ok : ArawatoStyle.crimson
                                Text {
                                    id: useLbl; anchors.centerIn: parent
                                    text: itemCard.isActiveFamily ? Translation.tr("[ACTIVE]") : Translation.tr("[USE]")
                                    color: (itemCard.isActiveFamily || useMa.containsMouse) ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true
                                }
                                MouseArea {
                                    id: useMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    enabled: !itemCard.isActiveFamily
                                    onClicked: {
                                        if (itemCard.kind === "family") Hub.useFamily(itemCard.itemId)
                                        else if (itemCard.kind === "widget") Hub.useWidget(itemCard.itemId, "arawato")
                                        else if (itemCard.kind === "theme") Hub.useTheme(itemCard.itemId)
                                    }
                                }
                            }

                            Rectangle {
                                visible: itemCard.owned && !itemCard.isBusy && itemCard.kind !== "family"
                                implicitWidth: rmLbl.implicitWidth + 12; implicitHeight: 22
                                color: rmMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon
                                border.width: 1; border.color: ArawatoStyle.dim
                                Text { id: rmLbl; anchors.centerIn: parent; text: Translation.tr("[REMOVE]"); color: rmMa.containsMouse ? ArawatoStyle.inkOnAccent : ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro }
                                MouseArea { id: rmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.remove(itemCard.itemId) }
                            }

                            Rectangle {
                                visible: !itemCard.owned || itemCard.isBusy
                                implicitWidth: inLbl.implicitWidth + 14; implicitHeight: 22
                                color: itemCard.isBusy ? ArawatoStyle.graphiteActive : (inMa.containsMouse ? ArawatoStyle.crimson : ArawatoStyle.carbon)
                                border.width: 1; border.color: ArawatoStyle.crimson
                                Text {
                                    id: inLbl; anchors.centerIn: parent
                                    text: itemCard.isBusy ? Translation.tr("[...]") : Translation.tr("[INSTALL]")
                                    color: inMa.containsMouse && !itemCard.isBusy ? ArawatoStyle.inkOnAccent : ArawatoStyle.bone
                                    font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textMicro; font.bold: true
                                }
                                MouseArea { id: inMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !itemCard.isBusy; onClicked: Hub.install(itemCard.itemId) }
                            }
                        }

                        Text {
                            visible: itemCard.failMsg.length > 0
                            Layout.fillWidth: true
                            text: "ERR: " + itemCard.failMsg
                            color: ArawatoStyle.crimson
                            font.family: ArawatoStyle.fontUi
                            font.pixelSize: ArawatoStyle.textMicro
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
}

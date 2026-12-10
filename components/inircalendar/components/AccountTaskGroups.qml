pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

Flickable {
    id: root

    property string activeListId: ""
    signal listSelected(string listId)
    signal localListDeleted(string listId)

    readonly property real d: CalendarStyle.density
    property var collapsedMap: ({})

    clip: true
    contentWidth: width
    contentHeight: groupsCol.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    function isExpanded(groupId: string): bool {
        return root.collapsedMap[groupId] !== true
    }

    function toggleGroup(groupId: string): void {
        const next = Object.assign({}, root.collapsedMap)
        next[groupId] = root.isExpanded(groupId)
        root.collapsedMap = next
    }

    readonly property var taskGroups: {
        const lists = CalendarState.taskLists ?? []
        const order = []
        const byId = {}

        function ensureGroup(gid, title, icon, provider) {
            if (!byId[gid]) {
                byId[gid] = { id: gid, title: title, icon: icon, provider: provider, items: [] }
                order.push(byId[gid])
            }
            return byId[gid]
        }

        const provCounts = {}
        function hiddenTitle(prov, base) {
            provCounts[prov] = (provCounts[prov] || 0) + 1
            return provCounts[prov] > 1 ? (base + " " + provCounts[prov]) : base
        }

        for (let i = 0; i < lists.length; i++) {
            const lst = lists[i]
            const prov = String(lst.provider || "local")
            const email = String(lst.accountEmail || "")
            const acctId = String(lst.accountId || "")
            if (prov === "local") {
                ensureGroup("local", Translation.tr("Local"), "checklist", "local").items.push(lst)
            } else if (prov === "google") {
                const key = email.length > 0 ? email : (acctId.length > 0 ? acctId : "google")
                const gid = "google:" + key
                const lbl = byId[gid] ? byId[gid].title : CalendarState.displayEmail(email, hiddenTitle("google", Translation.tr("Google")))
                ensureGroup(gid, lbl, "cloud_done", "google").items.push(lst)
            } else {
                const key = email.length > 0 ? email : (acctId.length > 0 ? acctId : "microsoft")
                const gid = "microsoft:" + key
                const lbl = byId[gid] ? byId[gid].title : CalendarState.displayEmail(email, hiddenTitle("microsoft", Translation.tr("Microsoft")))
                ensureGroup(gid, lbl, "mail", "microsoft").items.push(lst)
            }
        }
        return order
    }

    ColumnLayout {
        id: groupsCol
        width: root.width
        spacing: Math.round(5 * root.d)

        Repeater {
            model: root.taskGroups
            delegate: ColumnLayout {
                id: gBox
                required property var modelData
                readonly property bool expanded: root.isExpanded(gBox.modelData.id)

                Layout.fillWidth: true
                spacing: Math.round(2 * root.d)

                MouseArea {
                    id: hdrMouse
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * root.d)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleGroup(gBox.modelData.id)

                    CalSquircle {
                        anchors.fill: parent
                        radius: CalendarStyle.radiusRow
                        color: hdrMouse.containsMouse ? CalendarStyle.fillHover : CalendarStyle.formPlate

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(6 * root.d)
                            anchors.rightMargin: Math.round(8 * root.d)
                            spacing: Math.round(5 * root.d)

                            MaterialSymbol {
                                text: "expand_more"
                                iconSize: Math.round(14 * root.d)
                                color: CalendarStyle.subtext
                                rotation: gBox.expanded ? 0 : -90
                                Behavior on rotation {
                                    NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                                }
                            }

                            ProviderLogo {
                                provider: String(gBox.modelData.provider || "local")
                                fallbackIcon: String(gBox.modelData.icon || "checklist")
                                size: 14
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: String(gBox.modelData.title || "")
                                color: CalendarStyle.text
                                font.family: CalendarStyle.fontLabel
                                font.pixelSize: CalendarStyle.typeCaption
                                font.weight: CalendarStyle.weight(Font.DemiBold)
                                elide: Text.ElideMiddle
                            }

                            StyledText {
                                text: String((gBox.modelData.items ?? []).length)
                                color: CalendarStyle.muted
                                font.family: CalendarStyle.fontMono
                                font.pixelSize: CalendarStyle.typeCaption
                            }
                        }
                    }
                }

                Item {
                    id: tWrap
                    Layout.fillWidth: true
                    clip: true
                    implicitHeight: gBox.expanded ? tCol.implicitHeight : 0
                    opacity: gBox.expanded ? 1.0 : 0.0
                    visible: gBox.expanded || implicitHeight > 0.5

                    Behavior on implicitHeight {
                        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }

                    ColumnLayout {
                        id: tCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: Math.round(8 * root.d)
                        spacing: Math.round(2 * root.d)

                        Repeater {
                            model: gBox.modelData.items ?? []
                            delegate: MouseArea {
                                id: tlRow
                                required property var modelData
                                readonly property bool selected: root.activeListId === modelData.id

                                Layout.fillWidth: true
                                implicitHeight: Math.round(30 * root.d)
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.listSelected(String(modelData.id))

                                HoverHandler {
                                    id: tlHover
                                }

                                CalSquircle {
                                    anchors.fill: parent
                                    radius: CalendarStyle.radiusRow
                                    color: tlRow.selected ? CalendarStyle.fillActive : (tlHover.hovered ? CalendarStyle.fillHover : "transparent")

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Math.round(8 * root.d)
                                        anchors.rightMargin: Math.round(6 * root.d)
                                        spacing: Math.round(8 * root.d)

                                        Rectangle {
                                            width: Math.round(9 * root.d)
                                            height: width
                                            radius: width / 2
                                            color: CalendarStyle.resolveEventColor(tlRow.modelData.color)
                                        }

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: String(tlRow.modelData.name || "")
                                            color: CalendarStyle.text
                                            font.family: CalendarStyle.fontMain
                                            font.pixelSize: CalendarStyle.typeMeta
                                            elide: Text.ElideRight
                                        }

                                        CalIconButton {
                                            visible: tlRow.modelData.provider === "local" && (CalendarState.taskLists ?? []).filter(l => l.provider === "local").length > 1 && tlHover.hovered
                                            icon: "delete"
                                            danger: true
                                            size: 22
                                            onClicked: root.localListDeleted(String(tlRow.modelData.id))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

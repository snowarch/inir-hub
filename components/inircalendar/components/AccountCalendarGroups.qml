pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"

Flickable {
    id: root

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

    readonly property var calendarGroups: {
        const cals = CalendarState.allCalendars ?? []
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

        for (let i = 0; i < cals.length; i++) {
            const c = cals[i]
            const prov = String(c.provider || "local")
            const email = String(c.accountEmail || "")
            const acctId = String(c.accountId || "")
            if (prov === "local") {
                ensureGroup("local", Translation.tr("Local"), "calendar_today", "local").items.push(c)
            } else if (prov === "google") {
                const key = email.length > 0 ? email : (acctId.length > 0 ? acctId : "google")
                const gid = "google:" + key
                const lbl = byId[gid] ? byId[gid].title : CalendarState.displayEmail(email, hiddenTitle("google", Translation.tr("Google")))
                ensureGroup(gid, lbl, "cloud_done", "google").items.push(c)
            } else if (prov === "microsoft") {
                const key = email.length > 0 ? email : (acctId.length > 0 ? acctId : "microsoft")
                const gid = "microsoft:" + key
                const lbl = byId[gid] ? byId[gid].title : CalendarState.displayEmail(email, hiddenTitle("microsoft", Translation.tr("Microsoft")))
                ensureGroup(gid, lbl, "mail", "microsoft").items.push(c)
            } else if (prov === "owncloud") {
                const key = email.length > 0 ? email : (acctId.length > 0 ? acctId : "owncloud")
                const gid = "owncloud:" + key
                const lbl = byId[gid] ? byId[gid].title : CalendarState.displayEmail(email, hiddenTitle("owncloud", Translation.tr("Nextcloud / ownCloud")))
                ensureGroup(gid, lbl, "cloud_done", "owncloud").items.push(c)
            } else if (prov === "webdav") {
                const key = email.length > 0 ? email : (acctId.length > 0 ? acctId : "webdav")
                const gid = "webdav:" + key
                const lbl = byId[gid] ? byId[gid].title : CalendarState.displayEmail(email, hiddenTitle("webdav", Translation.tr("WebDAV / CalDAV")))
                ensureGroup(gid, lbl, "dns", "webdav").items.push(c)
            } else if (prov === "caldav") {
                ensureGroup("caldav", Translation.tr("CalDAV"), "dns", "caldav").items.push(c)
            } else if (prov === "ics") {
                ensureGroup("ics", Translation.tr("ICS Feeds"), "rss_feed", "ics").items.push(c)
            } else {
                ensureGroup("shell", Translation.tr("Shell CalendarSync"), "sync", "shell").items.push(c)
            }
        }
        return order
    }

    ColumnLayout {
        id: groupsCol
        width: root.width
        spacing: Math.round(6 * root.d)

        Repeater {
            model: root.calendarGroups
            delegate: ColumnLayout {
                id: groupBox
                required property var modelData
                readonly property bool expanded: root.isExpanded(groupBox.modelData.id)
                readonly property bool anyVisible: (groupBox.modelData.items ?? []).some(c => c.visible !== false)

                Layout.fillWidth: true
                spacing: Math.round(3 * root.d)

                // Collapsible email / account dropdown header
                MouseArea {
                    id: hdrMouse
                    Layout.fillWidth: true
                    implicitHeight: Math.round(30 * root.d)
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleGroup(groupBox.modelData.id)

                    HoverHandler {
                        id: hdrHover
                    }

                    CalSquircle {
                        anchors.fill: parent
                        radius: CalendarStyle.radiusRow
                        color: hdrHover.hovered ? CalendarStyle.fillHover : CalendarStyle.fill

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(6 * root.d)
                            anchors.rightMargin: Math.round(4 * root.d)
                            spacing: Math.round(5 * root.d)

                            MaterialSymbol {
                                text: "expand_more"
                                iconSize: Math.round(15 * root.d)
                                color: CalendarStyle.subtext
                                rotation: groupBox.expanded ? 0 : -90
                                Behavior on rotation {
                                    NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                                }
                            }

                            ProviderLogo {
                                provider: String(groupBox.modelData.provider || "local")
                                fallbackIcon: String(groupBox.modelData.icon || "calendar_today")
                                fallbackColor: groupBox.anyVisible ? CalendarStyle.accent : CalendarStyle.muted
                                size: 14
                                opacity: groupBox.anyVisible ? 1.0 : 0.45
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: String(groupBox.modelData.title || "")
                                color: groupBox.anyVisible ? CalendarStyle.text : CalendarStyle.muted
                                font.family: CalendarStyle.fontLabel
                                font.pixelSize: CalendarStyle.typeCaption
                                font.weight: CalendarStyle.weight(Font.DemiBold)
                                elide: Text.ElideMiddle
                            }

                            StyledText {
                                text: String((groupBox.modelData.items ?? []).length)
                                color: CalendarStyle.muted
                                font.family: CalendarStyle.fontMono
                                font.pixelSize: CalendarStyle.typeCaption
                            }

                            CalIconButton {
                                visible: hdrHover.hovered || !groupBox.anyVisible
                                icon: groupBox.anyVisible ? "visibility" : "visibility_off"
                                tooltip: groupBox.anyVisible ? Translation.tr("Hide all in group") : Translation.tr("Show all in group")
                                size: 22
                                onClicked: {
                                    const items = groupBox.modelData.items ?? []
                                    const targetVis = !groupBox.anyVisible
                                    const ids = []
                                    for (let i = 0; i < items.length; i++) {
                                        if (items[i].provider === "shell") {
                                            CalendarState.showShellSync = targetVis
                                        } else {
                                            ids.push(items[i].id)
                                        }
                                    }
                                    if (ids.length > 0) CalendarState.toggleCalendars(ids, targetVis)
                                }
                            }
                        }
                    }
                }

                // Animated collapsible calendars list for this account
                Item {
                    id: itemsWrap
                    Layout.fillWidth: true
                    clip: true
                    implicitHeight: groupBox.expanded ? itemsCol.implicitHeight : 0
                    opacity: groupBox.expanded ? 1.0 : 0.0
                    visible: groupBox.expanded || implicitHeight > 0.5

                    Behavior on implicitHeight {
                        NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }

                    ColumnLayout {
                        id: itemsCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: Math.round(8 * root.d)
                        spacing: Math.round(2 * root.d)

                        Repeater {
                            model: groupBox.modelData.items ?? []
                            delegate: MouseArea {
                                id: calRow
                                required property var modelData
                                readonly property bool isVisible: modelData.visible !== false
                                readonly property bool isShell: modelData.provider === "shell"

                                Layout.fillWidth: true
                                implicitHeight: Math.round(30 * root.d)
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (calRow.isShell) {
                                        CalendarState.showShellSync = !CalendarState.showShellSync
                                    } else {
                                        CalendarState.toggleCalendar(modelData.id, !calRow.isVisible)
                                    }
                                }

                                CalSquircle {
                                    anchors.fill: parent
                                    radius: CalendarStyle.radiusRow
                                    color: calRow.containsMouse ? CalendarStyle.fillHover : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Math.round(8 * root.d)
                                        anchors.rightMargin: Math.round(8 * root.d)
                                        spacing: Math.round(8 * root.d)

                                        Rectangle {
                                            width: Math.round(13 * root.d)
                                            height: width
                                            radius: Math.round(4 * root.d)
                                            color: calRow.isVisible ? CalendarStyle.resolveEventColor(calRow.modelData.color) : "transparent"
                                            border.width: Math.round(2 * root.d)
                                            border.color: CalendarStyle.resolveEventColor(calRow.modelData.color)

                                            MaterialSymbol {
                                                visible: calRow.isVisible
                                                anchors.centerIn: parent
                                                text: "check"
                                                iconSize: Math.round(9 * root.d)
                                                color: CalendarStyle.eventInk(CalendarStyle.resolveEventColor(calRow.modelData.color))
                                            }
                                        }

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: String(calRow.modelData.name || "")
                                            color: calRow.isVisible ? CalendarStyle.text : CalendarStyle.muted
                                            font.family: CalendarStyle.fontMain
                                            font.pixelSize: CalendarStyle.typeMeta
                                            font.weight: CalendarStyle.weight(Font.Medium)
                                            elide: Text.ElideRight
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

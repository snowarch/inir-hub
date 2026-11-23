pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.services
import qs.modules.common.functions
import qs.modules.nihil.style
import "NihilOptions.js" as Options

// NiHiL's own sheet: its mark, its version and what it is; then every option that differs from how it came, page by page,
// as live rows with their own key back; then the way back to how it came, whole.
NScroller {
    id: root

    required property var host

    property bool armed: false
    property string version: ""

    // NiHiL's own options away from how it came, once each and grouped by page: what Restore every option takes back. The
    // shell's and the compositor's settings are theirs.
    readonly property var groups: {
        const seen = new Set()
        const groups = []
        for (const row of Options.allRows()) {
            if (!row.key || row.base || row.type === "compositor" || row.type === "action" || row.type === "screens"
                || row.key === "panelFamily" || seen.has(row.key))
                continue
            seen.add(row.key)
            if (JSON.stringify(root.host.read(row.key)) === JSON.stringify(root.host.factory(row.key)))
                continue
            let group = groups.find(item => item.title === row.page)
            if (!group) {
                group = { title: row.page, page: Options.pages.find(page => page.title === row.page)?.id ?? "", rows: [] }
                groups.push(group)
            }
            group.rows.push(row)
        }
        return groups
    }

    spacing: NihilStyle.s(26)
    bottomPad: NihilStyle.s(32)

    FileView {
        id: manifest
        path: FileUtils.trimFileProtocol(Qt.resolvedUrl("../plugin.json").toString())
        onLoaded: {
            try {
                root.version = JSON.parse(manifest.text()).version ?? ""
            } catch (error) {
                root.version = ""
            }
        }
    }

    Timer {
        interval: 4000
        running: root.armed
        onTriggered: root.armed = false
    }

    // The mark large beside the name, the version and what NiHiL is.
    NInset {
        width: root.innerWidth
        height: Math.max(mark.height, words.implicitHeight) + NihilStyle.s(56)
        radius: NihilStyle.r(26)

        NLogo {
            id: mark
            x: NihilStyle.s(30)
            y: Math.round((parent.height - height) / 2)
            size: NihilStyle.s(84)
        }
        Column {
            id: words
            x: mark.x + mark.width + NihilStyle.s(26)
            y: Math.round((parent.height - height) / 2)
            width: parent.width - x - NihilStyle.s(30)
            spacing: NihilStyle.s(4)

            NDisplay {
                width: parent.width
                text: "NiHiL"
                size: NihilStyle.s(44)
            }
            NLabel {
                width: parent.width
                text: (root.version.length > 0 ? Translation.tr("Version %1").arg(root.version) + "  ·  " : "") + "GPL-3.0"
            }
            NText {
                width: parent.width
                height: Math.ceil(implicitHeight)
                topPadding: NihilStyle.s(8)
                text: Translation.tr("Panes of glass in front of your wallpaper: a bar on any edge, one dashboard for every page and the compositor's own overview.")
                color: NihilStyle.textSecondary
                wrapMode: Text.Wrap
            }
        }
    }

    // What differs from how NiHiL came, under the page it lives on; the page's name opens it.
    Column {
        width: root.innerWidth
        spacing: NihilStyle.s(10)

        NText {
            x: NihilStyle.s(18)
            text: Translation.tr("Changed from how NiHiL came")
            font.pixelSize: NihilStyle.textSmall
            font.weight: Font.DemiBold
            color: NihilStyle.textSecondary
        }

        Rectangle {
            visible: root.groups.length === 0
            width: parent.width
            height: NihilStyle.s(56)
            radius: NihilStyle.r(22)
            color: NihilStyle.fill
            border.width: 1
            border.color: NihilStyle.border

            Row {
                x: NihilStyle.s(20)
                y: Math.round((parent.height - height) / 2)
                spacing: NihilStyle.s(10)
                NIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "check"
                    size: NihilStyle.s(18)
                    color: NihilStyle.accent
                }
                NText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Translation.tr("Every option is as NiHiL came")
                    color: NihilStyle.textSecondary
                }
            }
        }

        Repeater {
            model: root.groups

            delegate: Column {
                id: group
                required property var modelData
                width: parent.width
                spacing: NihilStyle.s(6)

                MouseArea {
                    id: opener
                    x: NihilStyle.s(10)
                    width: Math.ceil(pageRow.implicitWidth + NihilStyle.s(16))
                    height: NihilStyle.s(28)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Link
                    Accessible.name: Translation.tr(group.modelData.title)
                    Keys.onSpacePressed: root.host.goTo(group.modelData.page)
                    Keys.onReturnPressed: root.host.goTo(group.modelData.page)
                    onClicked: root.host.goTo(group.modelData.page)

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: opener.pressed ? NihilStyle.fillPressed : opener.containsMouse ? NihilStyle.fillHover : "transparent"
                        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }
                    }
                    Row {
                        id: pageRow
                        x: NihilStyle.s(8)
                        y: Math.round((opener.height - height) / 2)
                        spacing: NihilStyle.s(2)
                        NText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.ceil(implicitWidth)
                            text: Translation.tr(group.modelData.title)
                            font.pixelSize: NihilStyle.textSmall
                            font.weight: Font.Medium
                            color: opener.containsMouse || opener.activeFocus ? NihilStyle.text : NihilStyle.textSecondary
                        }
                        NIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "chevron_right"
                            size: NihilStyle.s(16)
                            color: NihilStyle.textSecondary
                        }
                    }
                    NFocusRing { round: height / 2 }
                }

                Rectangle {
                    width: group.width
                    height: rows.implicitHeight
                    radius: NihilStyle.r(22)
                    color: NihilStyle.fill
                    border.width: 1
                    border.color: NihilStyle.border

                    Column {
                        id: rows
                        x: NihilStyle.s(20)
                        width: parent.width - NihilStyle.s(40)

                        Repeater {
                            model: group.modelData.rows

                            delegate: SettingRow {
                                required property var modelData
                                width: rows.width
                                option: modelData
                                host: root.host
                            }
                        }
                    }
                }
            }
        }
    }

    // Everything back to how NiHiL came, at the second press.
    Rectangle {
        width: root.innerWidth
        height: Math.max(NihilStyle.s(64), restoreWords.implicitHeight + NihilStyle.s(28))
        radius: NihilStyle.r(22)
        color: root.armed ? Qt.alpha(NihilStyle.accent, 0.12) : NihilStyle.fill
        border.width: 1
        border.color: root.armed ? Qt.alpha(NihilStyle.accent, 0.4) : NihilStyle.border
        Behavior on color { ColorAnimation { duration: NihilStyle.durationShort } }

        NText {
            id: restoreWords
            x: NihilStyle.s(20)
            y: Math.round((parent.height - height) / 2)
            width: parent.width - x - restore.width - NihilStyle.s(36)
            height: Math.ceil(implicitHeight)
            text: Translation.tr("Kept profiles and the compositor's settings stay as they are")
            color: NihilStyle.textSecondary
            wrapMode: Text.Wrap
        }
        NButton {
            id: restore
            x: Math.round(parent.width - width - NihilStyle.s(14))
            y: Math.round((parent.height - height) / 2)
            icon: "undo"
            label: root.armed ? Translation.tr("Press again to restore everything") : Translation.tr("Restore every option")
            highlighted: root.armed
            onClicked: {
                if (!root.armed) {
                    root.armed = true
                    return
                }
                root.armed = false
                root.host.restoreAll()
            }
        }
    }
}

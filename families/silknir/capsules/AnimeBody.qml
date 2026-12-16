pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.common.functions
import qs.modules.silknir.core

// Expanded Anime schedule & watchlist capsule body backed by deferred AnimeService.
Item {
    id: root
    property var targetScreen: null

    property string tab: "airing"
    property string query: ""

    readonly property var following: {
        void SilkConfig.revision
        return (SilkConfig.animeFollowing ?? []).map(n => Number(n))
    }
    readonly property string cliMode: SilkConfig.animeCli

    function isFollowed(id: real): bool { return root.following.includes(Number(id)) }

    function toggleCliMode(): void {
        SilkConfig.setValue("animeCli", root.cliMode === "anicli-esp" ? "ani-cli" : "anicli-esp")
    }

    function toggleFollow(id: real): void {
        const v = String(Number(id))
        const cur = (SilkConfig.animeFollowing ?? []).map(String)
        const next = cur.includes(v) ? cur.filter(x => x !== v) : cur.concat([v])
        SilkConfig.setValue("animeFollowing", next)
    }

    function launchAnimeCli(title: string): void {
        const clean = String(title ?? "").replace(/["'`$\\]/g, "").trim()
        const configured = String(Config.options?.apps?.terminal ?? "kitty").trim() || "kitty"
        const term = /^[A-Za-z0-9._+-]+$/.test(configured) ? configured : "kitty"
        const prefix = term === "wezterm" ? [term, "start", "--"] : [term, "-e"]
        SilkState.closeAll()
        if (root.cliMode === "anicli-esp") {
            if (clean.length > 0) Quickshell.clipboardText = clean
            Quickshell.execDetached(prefix.concat(["anicli-esp"]))
            return
        }
        Quickshell.execDetached(clean.length > 0 ? prefix.concat(["ani-cli", clean]) : prefix.concat(["ani-cli"]))
    }

    readonly property var rawEntries: {
        const airing = Array.isArray(AnimeService.topAiring) ? AnimeService.topAiring : []
        if (root.tab === "following") return airing.filter(e => root.isFollowed(e?.id ?? -1))
        if (root.tab === "today") return Array.isArray(AnimeService.schedule) ? AnimeService.schedule : []
        return airing
    }
    readonly property var entries: {
        const q = root.query.trim().toLowerCase()
        if (q.length === 0) return root.rawEntries.slice(0, 25)
        return root.rawEntries.filter(e => String(e?.title || e?.titleRomaji || "").toLowerCase().includes(q)).slice(0, 25)
    }

    Component.onCompleted: {
        if ((AnimeService.topAiring ?? []).length === 0) AnimeService.fetchTopAiring()
        if ((AnimeService.schedule ?? []).length === 0) AnimeService.fetchSchedule("today")
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: [
                    { id: "airing", label: Translation.tr("Airing") },
                    { id: "today", label: Translation.tr("Today") },
                    { id: "following", label: "★ " + root.following.length }
                ]
                delegate: Rectangle {
                    id: tabChip
                    required property var modelData
                    readonly property bool active: root.tab === tabChip.modelData.id
                    Layout.fillWidth: true
                    implicitHeight: 24
                    radius: SilkStyle.radiusChip
                    color: tabChip.active ? SilkStyle.fillActive : SilkStyle.fillQuiet
                    border.width: 1
                    border.color: tabChip.active ? SilkStyle.colorAmber : SilkStyle.colorThread
                    Text {
                        anchors.centerIn: parent
                        text: tabChip.modelData.label
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: tabChip.active ? SilkStyle.colorSilk : SilkStyle.colorBone
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.tab = tabChip.modelData.id }
                }
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: refMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text { anchors.centerIn: parent; text: "refresh"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorAmber }
                MouseArea {
                    id: refMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { AnimeService.invalidateTopCache(); AnimeService.fetchTopAiring(); AnimeService.refresh() }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 28
                radius: SilkStyle.radiusChip
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: filterIn.activeFocus ? SilkStyle.colorAmber : SilkStyle.colorThread

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 5
                    Text { text: "search"; font.family: SilkStyle.fontIcon; font.pixelSize: SilkStyle.typeMeta; color: SilkStyle.colorMute }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: filterIn.text.length === 0
                            text: Translation.tr("Filter anime...")
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            color: SilkStyle.colorMute
                        }
                        TextInput {
                            id: filterIn
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            color: SilkStyle.colorSilk
                            font.family: SilkStyle.fontBody
                            font.pixelSize: SilkStyle.typeFootnote
                            clip: true
                            selectByMouse: true
                            onTextChanged: root.query = text
                        }
                    }
                }
            }

            Rectangle {
                implicitWidth: cliTxt.implicitWidth + 14
                implicitHeight: 28
                radius: SilkStyle.radiusChip
                color: cliMa.containsMouse ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorThread
                Text {
                    id: cliTxt
                    anchors.centerIn: parent
                    text: root.cliMode
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorBone
                }
                MouseArea { id: cliMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleCliMode() }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0

            Text {
                visible: root.entries.length === 0
                anchors.centerIn: parent
                width: parent.width - 20
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: AnimeService.loading
                    ? Translation.tr("Loading schedule...")
                    : (String(AnimeService.lastError ?? "").length > 0
                        ? String(AnimeService.lastError)
                        : Translation.tr("No anime entries found"))
                font.family: SilkStyle.fontBody
                font.pixelSize: SilkStyle.typeFootnote
                color: SilkStyle.colorMute
            }

            ListView {
                id: aniList
                anchors.fill: parent
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: root.entries

                delegate: Rectangle {
                    id: aniCard
                    required property var modelData
                    readonly property bool fol: root.isFollowed(aniCard.modelData?.id ?? -1)
                    readonly property string titleTxt: String(aniCard.modelData?.title || aniCard.modelData?.titleRomaji || "Unknown")
                    readonly property string metaTxt: {
                        const parts = []
                        if (aniCard.modelData?.broadcast) parts.push(aniCard.modelData.broadcast)
                        else if (Number(aniCard.modelData?.nextEpisode ?? 0) > 0) parts.push("EP " + aniCard.modelData.nextEpisode)
                        if (Number(aniCard.modelData?.score ?? 0) > 0) parts.push("★ " + Number(aniCard.modelData.score).toFixed(1))
                        return parts.join(" · ") || String(aniCard.modelData?.type || "TV")
                    }

                    width: aniList.width
                    height: 62
                    radius: SilkStyle.radiusRow
                    color: SilkStyle.fillQuiet
                    border.width: 1
                    border.color: aniCard.fol ? SilkStyle.colorAmber : SilkStyle.colorThread

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 36
                            Layout.fillHeight: true
                            radius: SilkStyle.radiusChip
                            color: SilkStyle.colorVoid
                            clip: true
                            Image {
                                anchors.fill: parent
                                source: String(aniCard.modelData?.imageSmall || aniCard.modelData?.image || "")
                                sourceSize.width: 72
                                sourceSize.height: 100
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: aniCard.titleTxt
                                elide: Text.ElideRight
                                font.family: SilkStyle.fontBody
                                font.pixelSize: SilkStyle.typeFootnote
                                font.weight: Font.DemiBold
                                color: SilkStyle.colorSilk
                            }

                            Text {
                                Layout.fillWidth: true
                                text: aniCard.metaTxt
                                elide: Text.ElideRight
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeMicro
                                color: SilkStyle.colorAmber
                            }
                        }

                        Text {
                            text: aniCard.fol ? "star" : "star_outline"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeLabel
                            color: aniCard.fol ? SilkStyle.colorAmber : SilkStyle.colorMute
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -3
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleFollow(aniCard.modelData?.id ?? -1)
                            }
                        }

                        Text {
                            text: "play_arrow"
                            font.family: SilkStyle.fontIcon
                            font.pixelSize: SilkStyle.typeLabel
                            color: SilkStyle.colorSilk
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -3
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.launchAnimeCli(aniCard.titleTxt)
                            }
                        }
                    }
                }
            }
        }
    }
}

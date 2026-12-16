pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.arawato.style

Item {
    id: root

    property string tab: "airing"
    property string query: ""

    readonly property var following: Array.from(ArawatoStyle.cfg?.anime?.following ?? []).map(n => Number(n))
    readonly property string cliMode: String(ArawatoStyle.cfg?.anime?.cli ?? "anicli-esp")

    function isFollowed(id: real): bool { return root.following.includes(Number(id)) }

    function toggleCliMode(): void {
        ArawatoStyle.setConfigValue("anime.cli", root.cliMode === "anicli-esp" ? "ani-cli" : "anicli-esp")
    }

    function toggleFollow(id: real): void {
        const v = Number(id)
        const next = root.isFollowed(v)
            ? root.following.filter(x => x !== v)
            : root.following.concat([v])
        ArawatoStyle.setConfigValue("anime.following", next)
    }

    function launchAnimeCli(title: string): void {
        const clean = String(title ?? "").replace(/["'`$\\]/g, "").trim()
        const configured = String(Config.options?.apps?.terminal ?? "kitty").trim() || "kitty"
        const term = /^[A-Za-z0-9._+-]+$/.test(configured) ? configured : "kitty"
        const prefix = term === "wezterm" ? [term, "start", "--"] : [term, "-e"]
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

    implicitWidth: 360
    implicitHeight: Math.min(450, mainCol.implicitHeight + 4)

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("[AIRING]"); active: root.tab === "airing"; onClicked: root.tab = "airing" }
            MainMenuBtn { Layout.fillWidth: true; label: Translation.tr("[TODAY]"); active: root.tab === "today"; onClicked: root.tab = "today" }
            MainMenuBtn { Layout.fillWidth: true; label: "★(" + root.following.length + ")"; active: root.tab === "following"; onClicked: root.tab = "following" }
            MainMenuBtn { label: AnimeService.loading ? "[..]" : "[↻]"; onClicked: { AnimeService.invalidateTopCache(); AnimeService.fetchTopAiring(); AnimeService.refresh() } }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            MainMenuBtn {
                Layout.fillWidth: true
                label: root.cliMode === "anicli-esp" ? "[CLI: ANICLI-ESP]" : "[CLI: ANI-CLI]"
                active: true
                onClicked: root.toggleCliMode()
            }
            MainMenuBtn {
                label: root.cliMode === "anicli-esp" ? "[▶ ANICLI-ESP]" : "[▶ ANI-CLI]"
                accent: true
                onClicked: root.launchAnimeCli(root.query)
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 24
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: filterIn.activeFocus ? ArawatoStyle.crimson : ArawatoStyle.dim
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 4
                Text { text: "⌕"; color: ArawatoStyle.crimson; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                TextInput {
                    id: filterIn; Layout.fillWidth: true; color: ArawatoStyle.bone; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall; selectByMouse: true
                    onTextChanged: root.query = text
                    Text { visible: filterIn.text.length === 0; anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("FILTER ANIME..."); color: ArawatoStyle.mute; font.family: ArawatoStyle.fontUi; font.pixelSize: ArawatoStyle.textSmall }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 300
            color: ArawatoStyle.carbon
            border.width: 1
            border.color: ArawatoStyle.dim

            Text {
                visible: root.entries.length === 0
                anchors.centerIn: parent
                width: parent.width - 20
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: AnimeService.loading
                    ? Translation.tr("LOADING ANILIST SCHEDULE...")
                    : (AnimeService.lastError.length > 0
                        ? ("ERR: " + AnimeService.lastError)
                        : Translation.tr("NO ANIME ENTRIES FOUND"))
                color: ArawatoStyle.mute
                font.family: ArawatoStyle.fontUi
                font.pixelSize: ArawatoStyle.textSmall
            }

            ListView {
                id: aniList
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                spacing: 5
                boundsBehavior: Flickable.StopAtBounds
                model: root.entries

                delegate: Rectangle {
                    id: aniCard
                    required property var modelData
                    readonly property bool fol: root.isFollowed(modelData?.id ?? -1)
                    readonly property string titleTxt: String(modelData?.title || modelData?.titleRomaji || "Unknown")
                    readonly property string metaTxt: {
                        const parts = []
                        if (modelData?.broadcast) parts.push(modelData.broadcast)
                        else if (Number(modelData?.nextEpisode ?? 0) > 0) parts.push("EP " + modelData.nextEpisode)
                        if (Number(modelData?.score ?? 0) > 0) parts.push("★" + Number(modelData.score).toFixed(1))
                        return parts.join(" · ") || String(modelData?.type || "TV")
                    }

                    width: aniList.width
                    height: 62
                    color: ArawatoStyle.graphite
                    border.width: 1
                    border.color: aniCard.fol ? ArawatoStyle.crimson : ArawatoStyle.dim

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 7

                        Rectangle {
                            Layout.preferredWidth: 38
                            Layout.fillHeight: true
                            color: ArawatoStyle.carbon
                            border.width: 1
                            border.color: ArawatoStyle.dim
                            clip: true
                            Image {
                                anchors.fill: parent
                                source: String(aniCard.modelData?.imageSmall || aniCard.modelData?.image || "")
                                sourceSize.width: 76
                                sourceSize.height: 108
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: aniCard.titleTxt
                                color: ArawatoStyle.bone
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textSmall
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: aniCard.metaTxt
                                color: ArawatoStyle.crimson
                                font.family: ArawatoStyle.fontUi
                                font.pixelSize: ArawatoStyle.textMicro
                                elide: Text.ElideRight
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                MainMenuBtn { label: aniCard.fol ? "★" : "☆"; active: aniCard.fol; onClicked: root.toggleFollow(aniCard.modelData?.id ?? -1) }
                                MainMenuBtn { label: root.cliMode === "anicli-esp" ? "[ESP]" : "[WATCH]"; accent: true; onClicked: root.launchAnimeCli(aniCard.titleTxt) }
                                MainMenuBtn {
                                    label: "[WEB]"
                                    onClicked: {
                                        const u = String(aniCard.modelData?.url ?? "")
                                        if (u.length > 0) Quickshell.execDetached(["xdg-open", u])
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

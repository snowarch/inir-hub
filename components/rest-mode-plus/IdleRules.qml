pragma ComponentBehavior: Bound

// What keeps the rest screen away, and whether music plays. Players are known by the name they announce on the session
// bus (MPRIS), never by a package: Spotify says "spotify" from every package, Flatpak and Snap alike.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common

QtObject {
    id: root

    property string source: "any" // "any" music app, or "spotify"
    property bool restOnlyOnDesktop: true
    property bool musicOnlyOnDesktop: true

    readonly property var spotifyNames: ["spotify", "ncspot", "spotube", "psst"]
    // A browser or a video player rarely says what it plays: not taken for music...
    readonly property var otherNames: ["firefox", "zen", "librewolf", "waterfox", "floorp", "chrom", "brave", "vivaldi",
        "edge", "opera", "epiphany", "falkon", "qutebrowser", "plasma-browser", "mpv", "vlc", "celluloid", "totem",
        "showtime", "haruna", "clapper", "smplayer", "dragon", "kodi", "jellyfin", "stremio", "plex"]
    // Only repeats another player, or speaks for a phone
    readonly property var echoes: ["playerctld", "kdeconnect"]

    function namesOf(player): var {
        return [String(player?.dbusName ?? "").replace("org.mpris.MediaPlayer2.", ""), player?.desktopEntry, player?.identity]
            .map(name => String(name ?? "").toLowerCase()).filter(name => name.length > 0)
    }
    function among(player, list): bool { return root.namesOf(player).some(name => list.some(part => name.includes(part))) }

    // ...unless it says what page it plays (Firefox and Chromium do): music from YouTube, Spotify or Apple Music is
    // music, in a browser as in its app. The site is read from the address, never from the title.
    readonly property var musicSites: [/^music\.youtube\.com$/, /^open\.spotify\.com$/, /^music\.apple\.com$/]
    // YouTube plays songs and everything else: a video there is a song once the shell finds lyrics for it (the lookup
    // the lyrics use), and until then a video, which keeps the rest screen from opening.
    readonly property var songOrVideoSites: [/(^|\.)youtube\.com$/, /^youtu\.be$/]
    // Streams and videos, never music
    readonly property var videoSites: [/(^|\.)twitch\.tv$/, /(^|\.)kick\.com$/, /(^|\.)vimeo\.com$/,
        /(^|\.)dailymotion\.com$/, /(^|\.)rumble\.com$/, /(^|\.)tiktok\.com$/, /(^|\.)bilibili\.com$/,
        /(^|\.)nicovideo\.jp$/, /(^|\.)netflix\.com$/, /(^|\.)primevideo\.com$/, /(^|\.)disneyplus\.com$/,
        /(^|\.)max\.com$/, /(^|\.)hulu\.com$/, /(^|\.)crunchyroll\.com$/]
    function siteOf(player): string {
        const page = /^https?:\/\/([^\/:?#]+)/i.exec(String(player?.metadata?.["xesam:url"] ?? ""))
        return page ? page[1].toLowerCase() : ""
    }
    function onSite(player, list): bool {
        const site = root.siteOf(player)
        return site !== "" && list.some(pattern => pattern.test(site))
    }
    function onMusicSite(player): bool {
        return root.onSite(player, root.musicSites) || root.onSite(player, root.songOrVideoSites)
    }

    function isMusic(player): bool {
        if (!player) return false
        if (root.source === "spotify") return root.among(player, root.spotifyNames) || root.siteOf(player) === "open.spotify.com"
        if (root.onSite(player, root.videoSites)) return false
        return !root.among(player, root.otherNames) || root.onMusicSite(player)
            || (MprisController.isYtMusicActive && player === MprisController.activePlayer)
    }

    // Lyrics are looked up for the player the shell follows, while it is on YouTube
    readonly property bool askLyrics: root.onSite(root.player, root.songOrVideoSites)
    onAskLyricsChanged: root.askLyrics ? LyricsService.subscribe(root) : LyricsService.unsubscribe(root)
    Component.onCompleted: if (root.askLyrics) LyricsService.subscribe(root)
    Component.onDestruction: LyricsService.unsubscribe(root)
    // iNiR can name another YouTube video with no word from the player (snowarch/iNiR#396): look again then too
    readonly property string song: MprisController.titleOf(root.player) + "\n" + MprisController.artistOf(root.player)
    onSongChanged: if (root.askLyrics) LyricsService.scheduleRefresh()
    property bool copyLyrics: false // a slowed copy of a song plays, and the original's lyrics were found (SlowedSong)
    readonly property bool lyricsFound: (LyricsService.status === "ok" && LyricsService.lyricsLines.length > 0) || root.copyLyrics
    // A YouTube video without lyrics plays (or they are still being looked for). Only keeps the screen from opening:
    // once open, the next video autoplay picks does not close it.
    readonly property bool watching: root.sounding.some(p => root.onSite(p, root.songOrVideoSites)
        && !(p === root.player && root.lyricsFound))
    // A browser keeps the session awake while its page plays, a song as much as a film. A song in a browser
    // (a YouTube video with lyrics, Spotify, Apple Music) should not keep the rest screen away: that wish is not kept.
    readonly property bool browserSong: root.playing && !root.watching && root.onMusicSite(root.player)

    readonly property var sounding: Mpris.players.values.filter(p => p.isPlaying && !root.among(p, root.echoes))
    readonly property var player: MprisController.activePlayer
    readonly property bool hasMusic: root.isMusic(root.player)
    readonly property bool playing: root.hasMusic && root.player.isPlaying
    readonly property bool otherSound: root.sounding.some(p => !root.isMusic(p))

    // In a window, or looking at the empty desktop. An open panel of the shell does not turn a window into a desktop
    readonly property bool inWindow: CompositorService.isNiri || CompositorService.isJay
        ? CompositorService.activeWindowOnOutput((GlobalStates.focusedScreen ?? Quickshell.screens[0])?.name ?? "") !== null
        : ToplevelManager.activeToplevel !== null
    // A game or a film, on any workspace: no option lets it through
    readonly property bool fullscreen: GameMode.hasAnyFullscreenWindow || ToplevelManager.toplevels.values.some(w => w.fullscreen)

    readonly property bool locked: GlobalStates.screenLocked || GlobalStates.sessionOpen
    readonly property bool away: root.locked || GlobalStates.restOpen || GameMode.active || root.fullscreen || root.otherSound
    readonly property bool mayPlay: !root.away && !(root.musicOnlyOnDesktop && root.inWindow) // with music
    readonly property bool mayRest: !root.away && !(root.restOnlyOnDesktop && root.inWindow)  // without

    // Why it does not come, for `inir rest-mode-plus status`
    readonly property string reason: GlobalStates.screenLocked ? "the screen is locked"
        : GlobalStates.sessionOpen || GlobalStates.restOpen ? "another screen of the shell is open"
        : root.fullscreen ? "an app is full screen" : GameMode.active ? "game mode is on"
        : root.otherSound ? "something that is not music plays"
        : root.watching ? "a video without lyrics plays"
        : (root.playing ? root.mayPlay : root.mayRest) ? "" : "you are in a window"
}

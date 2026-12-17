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
    // A browser or a video player says nothing about what it plays: never taken for music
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
    function isMusic(player): bool {
        if (!player) return false
        if (root.source === "spotify") return root.among(player, root.spotifyNames)
        return !root.among(player, root.otherNames) || (MprisController.isYtMusicActive && player === MprisController.activePlayer)
    }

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
        : (root.playing ? root.mayPlay : root.mayRest) ? "" : "you are in a window"
}

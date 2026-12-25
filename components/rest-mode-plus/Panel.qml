pragma ComponentBehavior: Bound

// Rest Mode+: after a while without input a clock over the wallpaper, sooner and with bars or lyrics while music plays.
// This file decides when (by IdleRules); IdleWindow draws it and SettingsWindow holds the options. While it is closed
// the compositor's own idle notice is all there is: no timer, no process.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.modules.common

Scope {
    id: root

    property bool open: false
    property bool byHand: false // asked for: only the lock and the session screen send it away
    property bool settings: false

    FileView {
        path: Directories.pluginFile("rest-mode-plus")
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: options
            property int restSeconds: 120 // 0: never
            property int musicSeconds: 30 // 0: never
            property string source: "any"
            property bool restOnlyOnDesktop: true  // not while a window has the focus
            property bool musicOnlyOnDesktop: true // the same for the music timer
            property bool lyrics: false
            property string look: "new" // or "classic"
        }
    }

    IdleRules {
        id: rules
        copyLyrics: songCopy.active
        source: options.source
        restOnlyOnDesktop: options.restOnlyOnDesktop
        musicOnlyOnDesktop: options.musicOnlyOnDesktop
    }

    // A slowed or sped up copy of a song (its title says so), and the original's lyrics at the copy's speed. Looked
    // up while the screen is open, and on YouTube while it is closed too: a video counts as a song once it has lyrics.
    SlowedSong {
        id: songCopy
        player: rules.player
        wanted: rules.hasMusic && (view.active || rules.askLyrics)
    }
    // The copy's clock, while the screen is open: the shell's own follows the player only while it has lyrics itself.
    // It also keeps the time of a song the Music Speed widget slows or speeds up
    SlowedClock {
        id: slowed
        player: rules.player
        follow: songCopy.active && view.active
        shown: view.active
    }

    // Paused from its card it is still the music's, until the clock takes over
    readonly property bool musical: rules.playing || (view.item?.music ?? false)
    readonly property bool mayStay: root.byHand ? !rules.locked : root.musical ? rules.mayPlay : rules.mayRest
    onMayStayChanged: if (!root.mayStay) root.open = false

    function show(byHand: bool): void {
        root.byHand = byHand
        root.settings = false
        root.open = true
    }

    // Videos and calls that keep the screen awake keep this away too, but a song in a browser does not
    component Watch: IdleMonitor {
        respectInhibitors: !rules.browserSong
        onIsIdleChanged: if (isIdle) root.show(false)
    }
    LazyLoader {
        active: options.musicSeconds > 0 && rules.playing && rules.mayPlay && !rules.watching && !root.open && !root.settings
        Watch { timeout: options.musicSeconds }
    }
    LazyLoader {
        active: options.restSeconds > 0 && !rules.playing && rules.mayRest && !rules.watching && !root.open && !root.settings
        Watch { timeout: options.restSeconds }
    }

    LazyLoader {
        id: view
        active: root.open || closing.running
        IdleWindow {
            open: root.open
            player: rules.hasMusic ? rules.player : null
            clock: slowed
            copy: songCopy
            lyrics: options.lyrics
            classic: options.look === "classic"
            mayRest: root.byHand || (options.restSeconds > 0 && rules.mayRest)
            onLyricsRequested: on => options.lyrics = on
            onCloseRequested: root.open = false
        }
    }
    // Keeps the window while it fades out
    Timer { id: closing; interval: FamilyStyle.duration(320) + 60 }
    onOpenChanged: if (!root.open) closing.restart()

    LazyLoader {
        active: root.settings
        SettingsWindow {
            options: options
            onPreviewRequested: root.show(true)
            onCloseRequested: root.settings = false
        }
    }

    /// Rest Mode+: a clock on an idle desktop, with bars or lyrics while music plays.
    ///
    /// ```kdl
    /// Mod+Shift+M { spawn "inir" "rest-mode-plus" "show"; }
    /// ```
    IpcHandler {
        target: "rest-mode-plus"
        /// Open or close its settings
        function toggle(): void { root.settings = !root.settings }
        /// Show the rest screen now
        function show(): void { root.show(true) }
        /// Send the rest screen away
        function hide(): void { root.open = false }
        /// What it waits for, or what keeps it away
        function status(): string {
            if (root.open) return "shown"
            const seconds = rules.playing ? options.musicSeconds : options.restSeconds
            return rules.reason ? "away: " + rules.reason : seconds > 0 ? `after ${seconds} s${rules.playing ? ", music plays" : ""}` : "never"
        }
    }
}

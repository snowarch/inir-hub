pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// Stateless catalogs, icons, summaries, and adaptive routine templates for iNiRVoice.
Singleton {
    id: cat

    readonly property var shellActionCatalog: [
        // Focus & Notifications
        { id: "dnd_toggle",       cat: "focus", icon: "notifications_off", en: "Silence Notifications (DND)", es: "Silenciar notificaciones (No molestar)" },
        { id: "notif_clear",      cat: "focus", icon: "clear_all",         en: "Clear All Notifications",     es: "Limpiar notificaciones" },
        { id: "pomodoro_toggle",  cat: "focus", icon: "timer",             en: "Start / Pause Pomodoro",      es: "Iniciar / Pausar Pomodoro" },
        { id: "countdown_25m",    cat: "focus", icon: "hourglass_top",     en: "Countdown 25 min",            es: "Temporizador 25 min" },
        { id: "countdown_15m",    cat: "focus", icon: "hourglass_top",     en: "Countdown 15 min",            es: "Temporizador 15 min" },
        { id: "countdown_5m",     cat: "focus", icon: "hourglass_top",     en: "Countdown 5 min (Break)",     es: "Temporizador 5 min (Descanso)" },
        { id: "stopwatch_toggle", cat: "focus", icon: "av_timer",          en: "Toggle Stopwatch",            es: "Iniciar / Pausar Cronómetro" },
        { id: "timer_stop",       cat: "focus", icon: "timer_off",         en: "Stop All Timers",             es: "Detener temporizadores" },
        // Appearance & Modes
        { id: "theme_dark",       cat: "shell", icon: "dark_mode",         en: "Dark Mode",                   es: "Modo oscuro" },
        { id: "theme_light",      cat: "shell", icon: "light_mode",        en: "Light Mode",                  es: "Modo claro" },
        { id: "theme_toggle",     cat: "shell", icon: "contrast",          en: "Toggle Dark / Light",         es: "Alternar oscuro / claro" },
        { id: "gamemode_on",      cat: "shell", icon: "sports_esports",    en: "Enable Game Mode",            es: "Activar Modo Juego" },
        { id: "gamemode_off",     cat: "shell", icon: "sports_esports",    en: "Disable Game Mode",           es: "Desactivar Modo Juego" },
        { id: "family_ii",        cat: "shell", icon: "palette",           en: "Family → Material ii",        es: "Familia → Material ii" },
        { id: "family_ansi",      cat: "shell", icon: "terminal",          en: "Family → ANSi",               es: "Familia → ANSi" },
        { id: "family_iris",      cat: "shell", icon: "blur_on",           en: "Family → iRiS",               es: "Familia → iRiS" },
        { id: "family_waffle",    cat: "shell", icon: "grid_view",         en: "Family → Waffle",             es: "Familia → Waffle" },
        { id: "family_nihil",     cat: "shell", icon: "layers",            en: "Family → NiHiL",              es: "Familia → NiHiL" },
        // Audio, Media & Brightness
        { id: "vol_mute",         cat: "media", icon: "volume_off",        en: "Toggle Volume Mute",          es: "Silenciar / Activar audio" },
        { id: "vol_30",           cat: "media", icon: "volume_down",       en: "Set Volume 30%",              es: "Volumen al 30%" },
        { id: "vol_50",           cat: "media", icon: "volume_down",       en: "Set Volume 50%",              es: "Volumen al 50%" },
        { id: "vol_80",           cat: "media", icon: "volume_up",         en: "Set Volume 80%",              es: "Volumen al 80%" },
        { id: "mic_mute",         cat: "media", icon: "mic_off",           en: "Toggle Mic Mute",             es: "Silenciar micrófono" },
        { id: "media_playpause",  cat: "media", icon: "play_arrow",        en: "Media Play / Pause",          es: "Música Reproducir / Pausa" },
        { id: "media_next",       cat: "media", icon: "skip_next",         en: "Next Track",                  es: "Siguiente canción" },
        { id: "ytmusic_play",     cat: "media", icon: "music_note",        en: "YtMusic Play / Pause",        es: "YtMusic Reproducir / Pausa" },
        { id: "ytmusic_stop",     cat: "media", icon: "music_off",         en: "YtMusic Stop",                es: "Detener YtMusic" },
        { id: "stop_bg_media",    cat: "media", icon: "stop_circle",       en: "Stop Background Stream",      es: "Detener música de fondo" },
        { id: "bright_30",        cat: "media", icon: "brightness_low",    en: "Brightness 30%",              es: "Brillo al 30%" },
        { id: "bright_70",        cat: "media", icon: "brightness_medium", en: "Brightness 70%",              es: "Brillo al 70%" },
        { id: "bright_100",       cat: "media", icon: "brightness_high",   en: "Brightness 100%",             es: "Brillo al 100%" },
        // Panels & Tools
        { id: "overview",         cat: "tools", icon: "view_carousel",     en: "Toggle Overview",             es: "Vista general" },
        { id: "sidebar_left",     cat: "tools", icon: "dock_to_right",     en: "Toggle Left Sidebar",         es: "Panel izquierdo" },
        { id: "sidebar_right",    cat: "tools", icon: "dock_to_left",      en: "Toggle Right Sidebar",        es: "Panel derecho" },
        { id: "clipboard",        cat: "tools", icon: "content_paste",     en: "Clipboard History",           es: "Historial del portapapeles" },
        { id: "screenshot",       cat: "tools", icon: "screenshot_region", en: "Region Screenshot",           es: "Captura de pantalla" },
        { id: "record_toggle",    cat: "tools", icon: "screen_record",     en: "Toggle Screen Record",        es: "Grabar pantalla" },
        { id: "color_picker",     cat: "tools", icon: "colorize",          en: "Color Picker",                es: "Selector de color" },
        { id: "wallpaper_picker", cat: "tools", icon: "wallpaper",         en: "Wallpaper Selector",          es: "Selector de fondos" },
        { id: "lock",             cat: "tools", icon: "lock",              en: "Lock Screen",                 es: "Bloquear pantalla" },
        { id: "open_calendar",    cat: "tools", icon: "calendar_month",    en: "Toggle iNiRCalendar",         es: "Abrir iNiRCalendar", plugin: "inircalendar" },
        { id: "open_print",       cat: "tools", icon: "print",             en: "Toggle iNiRPrint",            es: "Abrir iNiRPrint",    plugin: "inirprint" },
        { id: "open_connect",     cat: "tools", icon: "smartphone",        en: "Toggle iNiRConnect",          es: "Abrir iNiRConnect",  plugin: "inirconnect" }
    ]

    readonly property var webPresets: [
        { title: "Lofi Girl Live",      url: "https://www.youtube.com/@LofiGirl/live",      icon: "headphones",    media: true },
        { title: "Lofi Streams",        url: "https://www.youtube.com/@LofiGirl/streams",   icon: "radio",         media: false },
        { title: "YouTube Music",       url: "https://music.youtube.com",                   icon: "music_note",    media: false },
        { title: "Spotify Web",         url: "https://open.spotify.com",                    icon: "graphic_eq",    media: false },
        { title: "YouTube",             url: "https://www.youtube.com",                     icon: "smart_display", media: false },
        { title: "GitHub",              url: "https://github.com",                          icon: "code",          media: false },
        { title: "ChatGPT",             url: "https://chatgpt.com",                         icon: "auto_awesome",  media: false },
        { title: "Notion",              url: "https://www.notion.so",                       icon: "description",   media: false },
        { title: "Google Calendar",     url: "https://calendar.google.com",                 icon: "event",         media: false },
        { title: "Gmail",               url: "https://mail.google.com",                     icon: "mail",          media: false }
    ]

    function builtinChipsFor(langCode: string): var {
        switch (langCode) {
        case "es": return ["cambia a ansi", "cambia a iris", "siguiente familia", "sube volumen", "baja volumen", "silencia", "pausa", "silenciar notificaciones", "iniciar pomodoro", "modo oscuro", "modo juego", "panel izquierdo", "vista general", "captura de pantalla"]
        case "fr": return ["passe à ansi", "passe à iris", "famille suivante", "monte le volume", "baisse le volume", "muet", "pause", "ne pas déranger", "pomodoro", "mode sombre", "panneau gauche", "aperçu", "capture d'écran"]
        case "de": return ["wechsel zu ansi", "wechsel zu iris", "nächste familie", "lauter", "leiser", "stumm", "pause", "nicht stören", "pomodoro", "dunkelmodus", "linke leiste", "übersicht", "bildschirmfoto"]
        case "pt": return ["muda para ansi", "muda para iris", "próxima família", "aumenta volume", "abaixa volume", "silenciar", "pausar", "não perturbe", "pomodoro", "modo escuro", "painel esquerdo", "visão geral", "captura de tela"]
        case "it": return ["passa a ansi", "passa a iris", "prossima famiglia", "alza volume", "abbassa volume", "muto", "pausa", "pomodoro", "barra sinistra", "panoramica", "screenshot"]
        case "ru": return ["включи ansi", "включи iris", "следующая тема", "громче", "тише", "без звука", "пауза", "левая панель", "обзор", "скриншот"]
        case "ja": return ["ansiにして", "irisにして", "次のテーマ", "音量上げて", "音量下げて", "ミュート", "一時停止", "左サイドバー", "オーバービュー", "スクリーンショット"]
        case "ko": return ["ansi로", "iris로", "다음 테마", "볼륨 올려", "볼륨 내려", "음소거", "일시정지", "왼쪽 패널", "개요", "스크린샷"]
        case "zh": return ["切换到ansi", "切换到iris", "下一个主题", "调高音量", "调低音量", "静音", "暂停", "左侧栏", "概览", "截图"]
        default:   return ["switch to ansi", "switch to iris", "next family", "volume up", "volume down", "mute", "pause music", "do not disturb", "start pomodoro", "dark mode", "game mode", "left sidebar", "overview", "screenshot"]
        }
    }

    function detectedChipsFrom(defaults: var): var {
        const d = defaults || ({})
        const out = []
        const roles = [
            { key: "browser",  icon: "public" },
            { key: "notes",    icon: "edit_note" },
            { key: "terminal", icon: "terminal" },
            { key: "files",    icon: "folder" },
            { key: "music",    icon: "music_note" },
            { key: "chat",     icon: "forum" },
            { key: "gaming",   icon: "sports_esports" }
        ]
        for (let i = 0; i < roles.length; i++) {
            const app = d[roles[i].key]
            if (app && app.name && app.exec) {
                out.push({
                    role: roles[i].key,
                    icon: roles[i].icon,
                    name: app.name,
                    exec: app.exec,
                    desktopId: app.desktopId || "",
                    terminal: Boolean(app.terminal)
                })
            }
        }
        return out
    }

    function shellActionLabel(actionId: string, useSpanish: bool): string {
        for (let i = 0; i < cat.shellActionCatalog.length; i++) {
            const it = cat.shellActionCatalog[i]
            if (it.id === actionId) return useSpanish ? it.es : it.en
        }
        return actionId
    }

    function shellActionIcon(actionId: string): string {
        for (let i = 0; i < cat.shellActionCatalog.length; i++) {
            if (cat.shellActionCatalog[i].id === actionId) return cat.shellActionCatalog[i].icon
        }
        return "bolt"
    }

    function actionIcon(act: var): string {
        if (!act) return "bolt"
        const t = String(act.type || "")
        if (t === "app") return "apps"
        if (t === "url") return "public"
        if (t === "media_audio") return "headphones"
        if (t === "media_video") return "smart_display"
        if (t === "shell_action") return cat.shellActionIcon(String(act.actionId || ""))
        if (t === "timer") return "timer"
        if (t === "volume") return "volume_up"
        if (t === "speak") return "record_voice_over"
        if (t === "notify") return "notifications"
        if (t === "wait") return "schedule"
        return "terminal"
    }

    function actionSummary(act: var, useSpanish: bool): string {
        if (!act) return ""
        const t = String(act.type || "")
        if (t === "app") return String(act.name || act.exec || "App")
        if (t === "url") return String(act.title || act.url || "Web")
        if (t === "media_audio") return `BG · ${String(act.title || act.url || "Audio")}`
        if (t === "media_video") return `Video · ${String(act.title || act.url || "Video")}`
        if (t === "shell_action") return cat.shellActionLabel(String(act.actionId || ""), useSpanish)
        if (t === "timer") return `${act.minutes || 25} min`
        if (t === "volume") return `Vol ${act.percent || 50}%`
        if (t === "speak") return `"${String(act.text || "").slice(0, 32)}"`
        if (t === "notify") return String(act.title || act.text || "Notice")
        if (t === "wait") return `${act.seconds || 1}s`
        return String(act.command || "")
    }

    function normalizeRoutine(item: var, idx: int): var {
        if (!item) return { id: `rtn-${idx}`, name: "", phrase: "", aliases: "", icon: "bolt", enabled: true, actions: [] }
        const acts = Array.isArray(item.actions) && item.actions.length > 0
            ? item.actions
            : (item.command ? [{ type: "shell", command: String(item.command) }] : [])
        return {
            id: String(item.id || `rtn-legacy-${idx}`),
            name: String(item.name || item.phrase || ""),
            phrase: String(item.phrase || ""),
            aliases: String(item.aliases || ""),
            icon: String(item.icon || "bolt"),
            enabled: item.enabled !== false,
            actions: acts
        }
    }

    function buildTemplateRoutine(templateKey: string, useSpanish: bool, defaults: var): var {
        const es = useSpanish
        const d = defaults || ({})
        const appStep = appObj => ({
            type: "app",
            name: appObj.name,
            exec: appObj.exec,
            desktopId: appObj.desktopId || "",
            terminal: Boolean(appObj.terminal)
        })

        if (templateKey === "productivity") {
            const acts = [{ type: "shell_action", actionId: "dnd_toggle" }]
            if (d.notes) acts.push(appStep(d.notes))
            acts.push(
                { type: "url", title: "Lofi Girl Live", url: "https://www.youtube.com/@LofiGirl/live" },
                { type: "shell_action", actionId: "pomodoro_toggle" },
                { type: "speak", text: es ? "Modo productividad activado" : "Productivity mode enabled" }
            )
            return {
                id: "", name: es ? "Modo Productividad" : "Productivity Mode",
                phrase: es ? "modo productividad" : "productivity mode",
                aliases: es ? "activar productividad, modo enfoque" : "focus mode, work mode",
                icon: "rocket_launch", enabled: true, actions: acts
            }
        }
        if (templateKey === "study") {
            const acts = [
                { type: "shell_action", actionId: "dnd_toggle" },
                { type: "shell_action", actionId: "theme_dark" }
            ]
            if (d.browser) acts.push(appStep(d.browser))
            else acts.push({ type: "url", title: "Notion", url: "https://www.notion.so" })
            acts.push(
                { type: "timer", minutes: 25 },
                { type: "notify", title: es ? "Sesión de estudio" : "Study Session", text: es ? "25 minutos de enfoque iniciados" : "25-minute focus timer started" }
            )
            return {
                id: "", name: es ? "Modo Estudio" : "Study Mode",
                phrase: es ? "modo estudio" : "study mode",
                aliases: es ? "hora de estudiar, estudiar" : "time to study, study session",
                icon: "school", enabled: true, actions: acts
            }
        }
        if (templateKey === "chill") {
            const acts = [
                { type: "shell_action", actionId: "dnd_toggle" },
                { type: "shell_action", actionId: "vol_50" }
            ]
            if (d.music) acts.push(appStep(d.music))
            else acts.push({ type: "url", title: "YouTube Music", url: "https://music.youtube.com" })
            acts.push({ type: "shell_action", actionId: "countdown_5m" })
            return {
                id: "", name: es ? "Modo Descanso" : "Chill Mode",
                phrase: es ? "modo descanso" : "chill mode",
                aliases: es ? "descansar, modo relax" : "relax mode, break time",
                icon: "self_improvement", enabled: true, actions: acts
            }
        }
        const gActs = [
            { type: "shell_action", actionId: "dnd_toggle" },
            { type: "shell_action", actionId: "gamemode_on" },
            { type: "shell_action", actionId: "vol_80" }
        ]
        if (d.gaming) gActs.push(appStep(d.gaming))
        if (d.chat) gActs.push(appStep(d.chat))
        return {
            id: "", name: es ? "Modo Gaming" : "Gaming Mode",
            phrase: es ? "modo gaming" : "gaming mode",
            aliases: es ? "hora de jugar, modo juegos" : "game time, play games",
            icon: "sports_esports", enabled: true, actions: gActs
        }
    }
}

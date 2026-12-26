.pragma library
// Every module there is. `cols` and `rows` are the room it asks for alone, beside the bar.
var list = [
    { id: "clock", title: "Clock", file: "ClockPane.qml", cols: 38, rows: 11 },
    { id: "agenda", title: "Coming up", file: "AgendaPane.qml", cols: 46, rows: 14 },
    { id: "day", title: "Day", file: "DayPane.qml", cols: 46, rows: 9 },
    { id: "calendar", title: "Calendar", file: "CalendarPane.qml", cols: 38, rows: 19 },
    { id: "weather", title: "Weather", file: "WeatherPane.qml", cols: 46, rows: 17 },
    { id: "media", title: "Media", file: "MediaPane.qml", cols: 64, rows: 14 },
    { id: "visualizer", title: "Spectrum", file: "SpectrumPane.qml", cols: 56, rows: 12 },
    { id: "lyrics", title: "Lyrics", file: "LyricsPane.qml", cols: 48, rows: 13 },
    { id: "audio", title: "Sound", file: "AudioPane.qml", cols: 54, rows: 17 },
    { id: "system", title: "System", file: "SystemPane.qml", cols: 70, rows: 19 },
    { id: "processes", title: "Processes", file: "ProcessesPane.qml", cols: 66, rows: 20 },
    { id: "network", title: "Network", file: "NetworkPane.qml", cols: 50, rows: 17 },
    { id: "bluetooth", title: "Bluetooth", file: "BluetoothPane.qml", cols: 46, rows: 13 },
    { id: "battery", title: "Power", file: "BatteryPane.qml", cols: 46, rows: 11 },
    { id: "controls", title: "Controls", file: "ControlsPane.qml", cols: 46, rows: 19 },
    { id: "notices", title: "Notifications", file: "NoticesPane.qml", cols: 58, rows: 19 },
    { id: "workspaces", title: "Windows", file: "WindowsPane.qml", cols: 60, rows: 18 },
    { id: "clipboard", title: "Clipboard", file: "ClipboardPane.qml", cols: 88, rows: 22 },
    { id: "wallpapers", title: "Wallpapers", file: "WallpapersPane.qml", cols: 112, rows: 28 },
    { id: "todo", title: "To do", file: "TodoPane.qml", cols: 46, rows: 16 },
    { id: "notes", title: "Notes", file: "NotesPane.qml", cols: 58, rows: 18 },
    { id: "timer", title: "Timer", file: "TimerPane.qml", cols: 40, rows: 12 },
    { id: "news", title: "News", file: "NewsPane.qml", cols: 76, rows: 20 },
    { id: "world", title: "World clock", file: "WorldPane.qml", cols: 42, rows: 9 },
    { id: "screentime", title: "Screen time", file: "ScreenTimePane.qml", cols: 50, rows: 14 },
    { id: "fetch", title: "This computer", file: "FetchPane.qml", cols: 54, rows: 15 },
    { id: "sky", title: "Sky", file: "SkyPane.qml", cols: 66, rows: 12 },
    { id: "keys", title: "Shortcuts", file: "KeysPane.qml", cols: 72, rows: 26 },
    { id: "journal", title: "Journal", file: "JournalPane.qml", cols: 110, rows: 24 },
    { id: "scene", title: "Scene", file: "ScenePane.qml", cols: 72, rows: 22 },
    { id: "snake", title: "Snake", file: "SnakePane.qml", cols: 60, rows: 20 }
]
function find(id) { return list.find(function (item) { return item.id === id }) || null }
// What a bar part opens, and what it is called in Settings.
var parts = [
    { id: "logo", label: "Board key", opens: "board" }, { id: "workspaces", label: "Workspaces", opens: "workspaces" },
    { id: "title", label: "Window title", opens: "workspaces" }, { id: "windows", label: "Open windows", opens: "workspaces" },
    { id: "clock", label: "Clock", opens: "calendar" }, { id: "media", label: "What plays", opens: "media" },
    { id: "spectrum", label: "Spectrum", opens: "visualizer" }, { id: "cpu", label: "Processor", opens: "system" },
    { id: "memory", label: "Memory", opens: "processes" }, { id: "temperature", label: "Temperature", opens: "system" },
    { id: "disk", label: "Disk", opens: "system" }, { id: "network", label: "Network", opens: "network" },
    { id: "bluetooth", label: "Bluetooth", opens: "bluetooth" }, { id: "volume", label: "Volume", opens: "audio" },
    { id: "brightness", label: "Brightness", opens: "controls" }, { id: "battery", label: "Battery", opens: "battery" },
    { id: "weather", label: "Weather", opens: "weather" }, { id: "notices", label: "Notifications", opens: "notices" },
    { id: "todo", label: "To do", opens: "todo" }, { id: "timer", label: "Timer", opens: "timer" },
    { id: "keyboard", label: "Keyboard layout", opens: "" }, { id: "updates", label: "Updates", opens: "" },
    { id: "uptime", label: "Uptime", opens: "fetch" }, { id: "tray", label: "Tray", opens: "" },
    { id: "controls", label: "Controls", opens: "controls" }, { id: "power", label: "Power", opens: "power" },
    { id: "speed", label: "Network speed", opens: "network" }, { id: "gpu", label: "GPU", opens: "system" },
    { id: "lyrics", label: "Lyrics", opens: "lyrics" }, { id: "privacy", label: "Privacy", opens: "" },
    { id: "record", label: "Screen recording", opens: "" }, { id: "awake", label: "Keep awake", opens: "" },
    { id: "scheme", label: "Dark or light", opens: "" }, { id: "caps", label: "Caps Lock", opens: "" },
    { id: "vpn", label: "VPN", opens: "network" }, { id: "launcher", label: "Launcher", opens: "launcher" }
]
function part(id) { return parts.find(function (item) { return item.id === id }) || null }

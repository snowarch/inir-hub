import QtQuick
import Quickshell.Io
JsonObject {
    property string profile: "tui"
    property JsonObject look: JsonObject {
        property string theme: "classic"
        property string panelStyle: "tui"
        property string scheme: "dark"
        property string palette: "arawato"
        property string accent: "#D10A12" // literal: arawato default crimson
        property string customAccent: "#D10A12" // literal: arawato default custom accent
        property string sampledAccent: ""
        property string shape: "chevron"
        property string labels: "glyph"
        property int notch: 12
        property int overlap: 9
        property int borderWidth: 1
        property bool doubleBorder: true
        property bool glow: false
        property bool blur: false
        property bool scanlines: false
        property bool vignette: false
        property bool backdropBlur: false
        property int corners: 0
        property real surfaceAlpha: 0.94
        property real borderAlpha: 0.34
        property string font: "Share Tech Mono"
        property string displayFont: "VT323"
        property real fontScale: 1.0
        property real motion: 1.0
    }
    property JsonObject bars: JsonObject {
        property bool reserveSpace: true
        property int height: 34
        property int margin: 6
        property list<string> screenList: []
        property bool dockPaletteTint: true
        property list<string> collapsedSegments: ["notes", "hour", "cpu", "net", "weather", "ai", "anime", "focus", "shelf", "updates", "vpn"]
        property JsonObject top: JsonObject { property bool enabled: true; property string edge: "top"; property string align: "end"; property list<string> segments: ["appsStuff", "workspaces", "mainMenu"] }
        property JsonObject bottom: JsonObject { property bool enabled: true; property string edge: "bottom"; property string align: "start"; property list<string> segments: ["bat", "ram", "music", "notes", "hour", "dock"] }
    }
    property JsonObject widgets: JsonObject {
        property bool enabled: true; property bool grouped: false; property string variant: "tui"; property string lyricsVariant: "floating"; property string screenLayoutsJson: "{}"; property int x: -1; property int y: -1; property int width: 460; property int height: 0
        property int clockX: -1; property int clockY: -1; property int clockW: 230; property int clockH: 0
        property int weatherX: -1; property int weatherY: -1; property int weatherW: 230; property int weatherH: 0
        property int mediaX: -1; property int mediaY: -1; property int mediaW: 468; property int mediaH: 0
        property bool showClock: true; property bool showWeather: true; property bool showMedia: true; property bool showVisualizer: true; property bool vinylSpin: true
    }
    property JsonObject core: JsonObject { property string mode: "onDemand"; property bool adjacent: true }
    property JsonObject background: JsonObject { property bool dimWallpaper: true; property real dimOpacity: 0.45; property bool backdropEnable: true; property real backdropDim: 0.45; property string wallpaperMode: "reel"; property string wallpaperTarget: "main"; property bool livePreview: true; property bool syncPalette: true; property bool desktopMenu: true }
    property JsonObject performance: JsonObject { property bool followShell: true; property int metricsIntervalMs: 1800 }
    property JsonObject animations: JsonObject { property bool panelTransitions: true }
    property JsonObject settings: JsonObject { property bool overlay: true }
    property JsonObject notes: JsonObject { property list<string> items: [] }
    property JsonObject lock: JsonObject {
        property bool enabled: true
        property bool vinylSpin: true
        property bool showVisualizer: true
        property bool showLyrics: false
    }
    property JsonObject quickPanel: JsonObject {
        property bool showConnections: true
        property bool showEnergy: true
        property bool showToggles: true
        property bool showUtilities: true
        property bool showAudio: true
        property bool showBrightness: true
        property bool showNotifications: true
        property int maxNotifsHistory: 40
    }
    property JsonObject osd: JsonObject {
        property bool powerProfile: false
    }
    property JsonObject corners: JsonObject {
        property string topLeft: "overview"
        property string topRight: "quickpanel"
        property string bottomLeft: "none"
        property string bottomRight: "none"
    }
    property JsonObject anime: JsonObject {
        property string cli: "anicli-esp"
        property list<int> following: []
    }
}


.pragma library
.import "Rows.js" as Rows

// Screenshots, the text in them and recordings of the screen.
var system = Rows.system
function many(list, unit) { return list.map(function (value) { return [value, value + " " + unit] }) }
var custom = "screenRecord.qualityPreset=custom"
var heard = "screenRecord.audioMode!=none & screenRecord.audioMode!=microphone"
var spoken = "screenRecord.audioMode!=none & screenRecord.audioMode!=system"
var copy = "screenRecord.discordCompress.enabled"

var page = {
    id: "captures", summary: "Screenshots, text in pictures and screen recording", title: "Captures",
    sections: [
        { title: "Screenshots", rows: [
            system("regionSelector.savePath", "Save screenshots to", "text", "", { placeholder: "~/Pictures/Screenshots", keywords: ["screenshot", "folder", "captura"] }),
            system("regionSelector.screenshotNameFormat", "File name", "text", "ss-%Y%m%d-%H%M%S", { placeholder: "ss-%Y%m%d-%H%M%S", note: "Date codes such as %Y, %m and %H fill in when it is saved." }),
            system("regionSelector.rememberSnipChoice", "Remember the last mode", "switch", true),
            system("regionSelector.targetRegions.windows", "Snap to windows", "switch", true),
            system("regionSelector.targetRegions.content", "Snap to content", "switch", true, { note: "Images and blocks of text inside a window." }),
            system("regionSelector.targetRegions.layers", "Snap to panels", "switch", false),
            system("regionSelector.rect.showAimLines", "Crosshair", "switch", true),
            system("regionSelector.annotation.useSatty", "Annotate in Satty", "switch", false, { note: "Edit opens Satty instead of the built-in editor." }),
            system("search.imageSearch.useCircleSelection", "Circle to search", "switch", false, { note: "Circle anything to search it with Google Lens.", keywords: ["lens", "google"] }),
            system("regionSelector.circle.strokeWidth", "Circle stroke", "level", 6, { from: 1, to: 20, step: 1, unit: "px", when: "search.imageSearch.useCircleSelection" }),
            system("regionSelector.circle.padding", "Circle padding", "level", 10, { from: 0, to: 100, step: 5, unit: "px", when: "search.imageSearch.useCircleSelection" })
        ] },
        { title: "Read text", rows: [
            system("regionSelector.ocrLanguage", "Read text in", "choice", "auto", { keywords: ["ocr", "tesseract", "texto"], options: [["auto", "Auto"], ["eng", "English"], ["spa", "Spanish"], ["rus", "Russian"],
                ["jpn", "Japanese"], ["jpn_vert", "Japanese, vertical"], ["chi_sim", "Chinese"], ["chi_tra", "Chinese, traditional"], ["eng+spa", "English + Spanish"], ["jpn+eng", "Japanese + English"]] }),
            system("regionSelector.japaneseLookup.enabled", "Look up Japanese", "switch", true, { note: "Readings and meanings for captured Japanese." }),
            system("regionSelector.japaneseLookup.anki.enabled", "Send words to Anki", "switch", false, { note: "Adds the word you pick as a card through AnkiConnect.", when: "regionSelector.japaneseLookup.enabled" }),
            system("regionSelector.japaneseLookup.anki.deck", "Deck", "text", "Default", { placeholder: "Default", when: "regionSelector.japaneseLookup.enabled & regionSelector.japaneseLookup.anki.enabled" })
        ] },
        { title: "Recording", rows: [
            system("screenRecord.audioMode", "Sound", "choice", "system", { options: [["none", "None"], ["system", "System"], ["microphone", "Microphone"], ["both", "Both"]], keywords: ["record", "grabar", "audio"] }),
            system("screenRecord.systemAudioSource", "System sound from", "choice", "", { source: "soundOutputs", when: heard }),
            system("screenRecord.microphoneSource", "Microphone", "choice", "", { source: "microphones", when: spoken }),
            system("screenRecord.savePath", "Save to", "text", "", { placeholder: "~/Videos" }),
            system("screenRecord.recordingNameFormat", "File name", "text", "recording_%Y-%m-%d_%H.%M.%S", { placeholder: "recording_%Y-%m-%d_%H.%M.%S" }),
            system("screenRecord.showNotifications", "Tell me when it is saved", "switch", true),
            system("screenRecord.recordingOsd.autoHide", "Hide the controls while it records", "switch", false, { note: "They come back under the pointer" })
        ] },
        { title: "Quality", rows: [
            system("screenRecord.qualityPreset", "Quality", "choice", "balanced", { options: [["compact", "Compact"], ["balanced", "Balanced"], ["quality", "High"], ["master", "Master"], ["custom", "Custom"]],
                note: "Small files, a balance, sharper, or near lossless and large.", keywords: ["bitrate", "fps", "calidad"] }),
            system("screenRecord.fps", "Frame rate", "choice", 60, { when: custom, options: many([24, 30, 45, 60, 90, 120, 144], "FPS") }),
            system("screenRecord.videoCodec", "Video codec", "choice", "auto", { when: custom, source: "videoCodecs" }),
            system("screenRecord.bitrateMode", "Bitrate mode", "choice", "qp", { when: custom, options: [["qp", "Constant quality"], ["cbr", "Constant bitrate"]] }),
            system("screenRecord.videoQuality", "Quality", "choice", "high", { when: custom + " & screenRecord.bitrateMode!=cbr", options: [["medium", "Compact"], ["high", "Balanced"], ["very_high", "High"], ["ultra", "Master"]] }),
            system("screenRecord.videoBitrateKbps", "Video bitrate", "choice", 12000, { when: custom + " & screenRecord.bitrateMode=cbr", options: many([4000, 6000, 8000, 10000, 12000, 16000, 20000, 28000], "kbps") }),
            system("screenRecord.frameRateMode", "Frame rate mode", "choice", "vfr", { when: custom, options: [["vfr", "Variable frame rate"], ["cfr", "Constant frame rate"]] }),
            system("screenRecord.pixelFormat", "Pixel format", "choice", "yuv420p", { when: custom, options: [["yuv420p", "yuv420p"], ["yuv444p", "yuv444p"]] }),
            system("screenRecord.audioCodec", "Audio codec", "choice", "aac", { when: custom, options: [["aac", "AAC"], ["opus", "Opus"]] }),
            system("screenRecord.audioBitrateKbps", "Audio bitrate", "choice", 192, { when: custom, options: many([96, 128, 160, 192, 256, 320], "kbps") }),
            system("screenRecord.accelerationMode", "Acceleration", "choice", "auto", { options: [["auto", "Auto"], ["gpu", "Prefer GPU"], ["software", "Software only"]] }),
            system("screenRecord.enableFallback", "Retry in software", "switch", true, { note: "Allow H.264 software encoding when GPU encoding is unavailable." })
        ] },
        { title: "A copy for Discord", rows: [
            system(copy, "A copy for Discord", "switch", false, { note: "A smaller copy that fits Discord's limit." }),
            system("screenRecord.discordCompress.targetSizeMb", "Keep it under", "choice", 10, { when: copy, options: many([8, 10, 25, 50], "MB") }),
            system("screenRecord.discordCompress.onlyIfNeeded", "Only when it is too big", "switch", true, { when: copy }),
            system("screenRecord.discordCompress.maxDimension", "Largest side", "choice", 1280, { when: copy, options: many([540, 720, 960, 1280, 1440, 1920], "px") }),
            system("screenRecord.discordCompress.audioBitrateKbps", "Copy sound", "choice", 96, { when: copy, options: many([96, 128, 160, 192, 256, 320], "kbps") }),
            system("screenRecord.discordCompress.preset", "Copy encoding", "choice", "slow", { when: copy, note: "Slower makes a better copy at the same size.", options: [["veryfast", "Fast"], ["medium", "Balanced"], ["slow", "Slow"], ["veryslow", "Slowest"]] })
        ] }
    ]
}

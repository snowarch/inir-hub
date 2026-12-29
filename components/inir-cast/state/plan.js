.pragma library
// SPDX-License-Identifier: GPL-3.0-or-later
// Pure multi-compositor output normalization, safety-first display transition planning,
// virtual wireless-extend resolution, and capability evaluation for iNiR Cast.

var WIRE_MODES = ["pcOnly", "duplicate", "extend", "secondOnly"]
var CAST_TABS = ["browser", "miracast", "vnc"]
var QUALITY_PRESETS = {
    eco: { id: "eco", width: 1280, height: 720, fps: 15, quality: 70 },
    balanced: { id: "balanced", width: 1280, height: 720, fps: 30, quality: 78 },
    sharp: { id: "sharp", width: 1920, height: 1080, fps: 30, quality: 84 },
    native: { id: "native", width: 0, height: 0, fps: 30, quality: 86 }
}

function isEmbeddedPanel(connector) {
    return /^(eDP|LVDS|DSI)(?:$|-|\d)/i.test(String(connector || ""))
}

function isHeadlessOutput(connector) {
    return /^(HEADLESS|VIRTUAL|WL-CAST|Unknown)(?:$|-|\d)/i.test(String(connector || ""))
}

function isVirtualOutput(connector) {
    return isHeadlessOutput(connector)
}

function _positiveInt(val) {
    var num = Number(val)
    return isFinite(num) && num > 0 ? Math.round(num) : 0
}

function _sortOutputs(items) {
    var copy = (items || []).slice()
    copy.sort(function (a, b) {
        if (Boolean(a.virtual) !== Boolean(b.virtual))
            return a.virtual ? 1 : -1
        var aEmb = isEmbeddedPanel(a.name)
        var bEmb = isEmbeddedPanel(b.name)
        if (aEmb !== bEmb)
            return aEmb ? -1 : 1
        return a.name < b.name ? -1 : (a.name > b.name ? 1 : 0)
    })
    return copy
}

function _coerceJson(input) {
    if (typeof input === "string") {
        var trimmed = input.trim()
        if (!trimmed)
            return null
        return JSON.parse(trimmed)
    }
    return input
}

function _extractModes(modes) {
    var out = [], seen = {}
    for (var i = 0; i < (modes || []).length; i++) {
        var m = modes[i], w = _positiveInt(m && m.width), h = _positiveInt(m && m.height)
        if (w > 0 && h > 0 && !seen[w + "x" + h]) { seen[w + "x" + h] = true; out.push({ width: w, height: h }) }
    }
    return out
}

// Normalizes Niri's `niri msg -j outputs` map (connector -> descriptor).
function parseNiriOutputs(raw) {
    var obj = _coerceJson(raw)
    if (!obj || typeof obj !== "object" || Array.isArray(obj))
        throw new Error("Expected Niri outputs object map")
    var out = []
    var names = Object.keys(obj)
    for (var i = 0; i < names.length; i++) {
        var entry = obj[names[i]]
        if (!entry || typeof entry !== "object")
            continue
        var modes = Array.isArray(entry.modes) ? entry.modes : []
        var activeIdx = typeof entry.current_mode === "number" ? entry.current_mode : -1
        var chosenMode = (activeIdx >= 0 && activeIdx < modes.length ? modes[activeIdx] : null)
            || modes.find(function (m) { return m && (m.is_preferred || m.preferred) })
            || modes[0]
            || null
        var connector = String(entry.name || names[i])
        var logical = entry.logical
        out.push({
            name: connector,
            make: String(entry.make || ""),
            model: String(entry.model || ""),
            enabled: logical !== null && logical !== undefined,
            focused: Boolean(entry.is_focused || entry.focused),
            virtual: isHeadlessOutput(connector),
            width: _positiveInt(chosenMode && chosenMode.width),
            height: _positiveInt(chosenMode && chosenMode.height),
            modes: _extractModes(modes)
        })
    }
    return _sortOutputs(out)
}

// Normalizes Hyprland's `hyprctl -j monitors all` (or `monitors`) array.
function parseHyprlandMonitors(raw) {
    var arr = _coerceJson(raw)
    if (!Array.isArray(arr))
        throw new Error("Expected Hyprland monitors array")
    var out = []
    for (var i = 0; i < arr.length; i++) {
        var mon = arr[i]
        if (!mon || typeof mon !== "object" || !mon.name)
            continue
        var connector = String(mon.name)
        var disabled = mon.disabled === true
        var dpmsOff = mon.dpmsStatus === false
        out.push({
            name: connector,
            make: String(mon.make || ""),
            model: String(mon.model || mon.description || ""),
            enabled: !disabled && !dpmsOff,
            focused: Boolean(mon.focused),
            virtual: isHeadlessOutput(connector),
            width: _positiveInt(mon.width),
            height: _positiveInt(mon.height)
        })
    }
    return _sortOutputs(out)
}

// Normalizes Umbriel output snapshots: array, `{ outputs: [...] }`, `{ event: "outputs", data: [...] }`, or Niri map.
function parseUmbrielOutputs(raw) {
    var data = _coerceJson(raw)
    if (!data || typeof data !== "object")
        throw new Error("Expected Umbriel outputs payload")
    var list = Array.isArray(data) ? data
        : Array.isArray(data.data) ? data.data
        : Array.isArray(data.outputs) ? data.outputs
        : null
    if (!list)
        return parseNiriOutputs(data)
    var out = []
    for (var i = 0; i < list.length; i++) {
        var item = list[i]
        if (!item || typeof item !== "object" || !item.name)
            continue
        var modes = Array.isArray(item.modes) ? item.modes : []
        var chosen = modes.find(function (m) { return m && (m.current || m.is_current) })
            || modes.find(function (m) { return m && (m.preferred || m.is_preferred) })
            || modes[0]
            || null
        var connector = String(item.name)
        var hasLogical = item.logical !== undefined ? item.logical !== null : true
        var enabled = typeof item.enabled === "boolean" ? item.enabled : hasLogical
        out.push({
            name: connector,
            make: String(item.make || ""),
            model: String(item.model || ""),
            enabled: enabled,
            focused: Boolean(item.focused || item.is_focused),
            virtual: isHeadlessOutput(connector),
            width: _positiveInt((chosen && chosen.width) || (item.logical_size && item.logical_size.width)),
            height: _positiveInt((chosen && chosen.height) || (item.logical_size && item.logical_size.height)),
            modes: _extractModes(modes)
        })
    }
    return _sortOutputs(out)
}

function normalizeOutputs(compositor, payload) {
    var comp = String(compositor || "").toLowerCase()
    var parsed = _coerceJson(payload)
    if (parsed === null || parsed === undefined)
        return []
    if (comp === "hyprland")
        return parseHyprlandMonitors(parsed)
    if (comp === "umbriel")
        return parseUmbrielOutputs(parsed)
    if (comp === "niri")
        return parseNiriOutputs(parsed)
    if (Array.isArray(parsed)) {
        if (parsed.length > 0 && parsed[0] && Array.isArray(parsed[0].modes))
            return parseUmbrielOutputs(parsed)
        return parseHyprlandMonitors(parsed)
    }
    return parseNiriOutputs(parsed)
}

function displayTitle(output) {
    if (!output)
        return ""
    var rawModel = String(output.model || "").trim()
    if (!rawModel || /^0x[0-9a-f]+$/i.test(rawModel) || rawModel.toLowerCase() === "unknown")
        return String(output.name || "")
    return rawModel
}

function displayResolution(output) {
    if (!output || !(output.width > 0) || !(output.height > 0))
        return ""
    return output.width + "×" + output.height
}

function selectPrimary(outputs) {
    var all = outputs || []
    var physical = all.filter(function (o) { return !o.virtual })
    var pool = physical.length > 0 ? physical : all
    return pool.find(function (o) { return isEmbeddedPanel(o.name) }) || pool[0] || null
}

function listSecondaries(outputs, includeVirtual) {
    var main = selectPrimary(outputs)
    return (outputs || []).filter(function (o) {
        if (main && o.name === main.name)
            return false
        if (!includeVirtual && o.virtual)
            return false
        return true
    })
}

function listVirtualOutputs(outputs) {
    return (outputs || []).filter(function (o) { return Boolean(o && o.virtual) })
}

function pickSecondary(outputs, preferredName, includeVirtual) {
    var candidates = listSecondaries(outputs, includeVirtual)
    if (preferredName) {
        var hit = candidates.find(function (o) { return o.name === preferredName })
        if (hit)
            return hit
    }
    return candidates[0] || null
}

// Extracts fullscreen `wl-mirror` instances from `pgrep -a -x wl-mirror`.
function parseMirrorProcesses(pgrepText) {
    var active = []
    var rows = String(pgrepText || "").split("\n")
    for (var i = 0; i < rows.length; i++) {
        var tokens = rows[i].trim().split(/\s+/)
        if (tokens.length < 2 || !/^\d+$/.test(tokens[0]))
            continue
        var argv = tokens.slice(2)
        var targetOpt = argv.indexOf("--fullscreen-output")
        if (targetOpt < 0)
            targetOpt = argv.indexOf("-F")
        var isFull = targetOpt >= 0 || argv.indexOf("--fullscreen") >= 0 || argv.indexOf("-f") >= 0
        if (!isFull)
            continue
        var lastArg = argv.length > 0 ? argv[argv.length - 1] : ""
        active.push({
            pid: tokens[0],
            target: (targetOpt >= 0 && targetOpt + 1 < argv.length) ? argv[targetOpt + 1] : "",
            source: (lastArg && lastArg.charAt(0) !== "-") ? lastArg : ""
        })
    }
    return active
}

function inferWiredMode(outputs, activeMirrors) {
    var main = selectPrimary(outputs)
    if (!main)
        return ""
    var secondaries = listSecondaries(outputs, false)
    var anySecondaryOn = secondaries.some(function (o) { return o.enabled })
    if (!anySecondaryOn)
        return "pcOnly"
    if (!main.enabled)
        return "secondOnly"
    var mirroring = Array.isArray(activeMirrors) ? activeMirrors.length > 0 : Boolean(activeMirrors)
    return mirroring ? "duplicate" : "extend"
}

function isSupportedCompositor(compositor) {
    var c = String(compositor || "").toLowerCase()
    return c === "niri" || c === "umbriel" || c === "hyprland"
}

function outputToggleCommand(compositor, outputName, enable) {
    var c = String(compositor || "").toLowerCase()
    var name = String(outputName || "").trim()
    if (!name)
        return null
    if (c === "niri")
        return ["niri", "msg", "output", name, enable ? "on" : "off"]
    if (c === "umbriel")
        return ["umbriel", "msg", enable ? "output-enable" : "output-disable", name]
    if (c === "hyprland")
        return ["hyprctl", "keyword", "monitor", enable ? (name + ",preferred,auto,1") : (name + ",disable")]
    return null
}

function outputModeCommand(compositor, outputName, modeStr) {
    var c = String(compositor || "").toLowerCase(), name = String(outputName || "").trim(), mode = String(modeStr || "").trim()
    if (!name || !mode) return null
    if (c === "niri") return ["niri", "msg", "output", name, "mode", mode]
    if (c === "hyprland") return ["hyprctl", "keyword", "monitor", name + "," + (mode === "auto" ? "preferred" : mode) + ",auto,1"]
    return null
}

function pickDuplicateMode(primary, target) {
    if (!primary || !target || !(primary.width > 0) || !(primary.height > 0)) return ""
    var modes = Array.isArray(target.modes) ? target.modes : []
    var chosen = modes.find(function (m) { return m.width === primary.width && m.height === primary.height }) || null
    if (!chosen && modes.length > 0) {
        var ratio = primary.width / primary.height
        var same = modes.filter(function (m) { return Math.abs((m.width / m.height) - ratio) <= 0.04 && m.width <= 1920 && m.height <= 1200 })
        var ge = same.filter(function (m) { return m.width >= primary.width })
        if (ge.length > 0) { ge.sort(function (a, b) { return a.width - b.width }); chosen = ge[0] }
        else if (same.length > 0) { same.sort(function (a, b) { return b.width - a.width }); chosen = same[0] }
    }
    return chosen ? (chosen.width + "x" + chosen.height) : ""
}

function virtualOutputSpec(compositor, customName, modeSpec) {
    var c = String(compositor || "").toLowerCase()
    var outName = String(customName || "HEADLESS-CAST").trim()
    var res = String(modeSpec || "1280x720@30").trim()
    if (c === "hyprland") {
        return {
            supported: true,
            name: outName,
            createCommand: ["hyprctl", "output", "create", "headless", outName],
            configureCommand: ["hyprctl", "keyword", "monitor", outName + "," + res + ",auto,1"],
            destroyCommand: ["hyprctl", "output", "remove", outName]
        }
    }
    if (c === "umbriel") {
        return {
            supported: true,
            name: outName,
            createCommand: ["umbriel", "output-create", outName, res],
            configureCommand: null,
            destroyCommand: ["umbriel", "output-destroy", outName]
        }
    }
    return {
        supported: false,
        name: "",
        reason: "compositorNoHeadless",
        createCommand: null,
        configureCommand: null,
        destroyCommand: null
    }
}

// Resolves how wireless Extend (secondary monitor over Wi-Fi) should obtain its capture output.
function resolveWirelessExtendPlan(compositor, outputs, presetId) {
    var comp = String(compositor || "").toLowerCase()
    var preset = QUALITY_PRESETS[presetId] || QUALITY_PRESETS.balanced
    var w = preset.width > 0 ? preset.width : 1280
    var h = preset.height > 0 ? preset.height : 720
    var modeSpec = w + "x" + h + "@" + preset.fps
    var existingVirtuals = listVirtualOutputs(outputs)

    if (existingVirtuals.length > 0) {
        var chosen = existingVirtuals.find(function (o) { return o.enabled }) || existingVirtuals[0]
        return {
            ready: true,
            strategy: "existingVirtual",
            outputName: chosen.name,
            needsCreate: false,
            enableCommand: chosen.enabled ? null : outputToggleCommand(comp, chosen.name, true),
            disableCommand: outputToggleCommand(comp, chosen.name, false),
            createCommand: null,
            configureCommand: null,
            destroyCommand: null
        }
    }

    var virt = virtualOutputSpec(comp, comp === "umbriel" ? "VIRTUAL-CAST" : "HEADLESS-CAST", modeSpec)
    if (virt.supported) {
        return {
            ready: true,
            strategy: "createHeadless",
            outputName: virt.name,
            needsCreate: true,
            enableCommand: null,
            disableCommand: null,
            createCommand: virt.createCommand,
            configureCommand: virt.configureCommand,
            destroyCommand: virt.destroyCommand
        }
    }

    return {
        ready: false,
        strategy: "needsVkms",
        outputName: "",
        needsCreate: false,
        enableCommand: null,
        disableCommand: null,
        createCommand: null,
        configureCommand: null,
        destroyCommand: null
    }
}

// Builds optimal wayvnc argv: GPU capture (-g) is only used on physical mirror outputs,
// never on virtual/vkms/headless outputs where -g crashes on client connect.
function buildWayvncCommand(options) {
    var opts = options || {}
    var output = String(opts.output || "").trim()
    var port = _positiveInt(opts.port) || 5900
    var allowGpu = opts.allowGpu !== false
    var isVirtual = Boolean(opts.virtualExtend) || isVirtualOutput(output)
    var useGpu = allowGpu && !isVirtual
    var cmd = ["wayvnc", "--disable-input", "-f", "60", "-r"]
    if (useGpu)
        cmd.push("-g")
    if (output.length > 0) {
        cmd.push("-o")
        cmd.push(output)
    }
    cmd.push("127.0.0.1")
    cmd.push(String(port))
    return { command: cmd, useGpu: useGpu, isVirtual: isVirtual }
}

// Builds an ordered transition plan enforcing the invariant:
// ALWAYS enable at least one destination display BEFORE disabling any currently active display.
function buildWiredPlan(params) {
    var opts = params || {}
    var mode = String(opts.mode || "")
    var compositor = String(opts.compositor || "").toLowerCase()
    if (WIRE_MODES.indexOf(mode) < 0)
        return { error: "unknownMode" }
    if (!isSupportedCompositor(compositor))
        return { error: "unsupportedCompositor" }

    var outputs = opts.outputs || []
    var main = selectPrimary(outputs)
    if (!main)
        return { error: "noDisplays" }

    var mirrors = Array.isArray(opts.mirrors) ? opts.mirrors : []
    var pids = mirrors.map(function (m) { return String(m.pid) }).filter(Boolean)
    var secondaries = listSecondaries(outputs, false)
    var target = pickSecondary(outputs, opts.targetName, false)
    var steps = []

    function pushEnable(disp) {
        if (!disp.enabled) {
            steps.push({
                action: "enable",
                output: disp.name,
                command: outputToggleCommand(compositor, disp.name, true)
            })
        }
    }
    function pushDisable(disp) {
        if (disp.enabled) {
            steps.push({
                action: "disable",
                output: disp.name,
                command: outputToggleCommand(compositor, disp.name, false)
            })
        }
    }
    function pushStopMirrors() {
        if (pids.length > 0) {
            steps.push({
                action: "stopMirrors",
                pids: pids,
                command: ["kill"].concat(pids)
            })
        }
    }

    if (mode === "pcOnly") {
        pushEnable(main)
        pushStopMirrors()
        for (var i = 0; i < secondaries.length; i++)
            pushDisable(secondaries[i])
        return { steps: steps, target: null, primary: main }
    }

    if (!target)
        return { error: "noSecondary" }

    if (mode === "secondOnly") {
        pushEnable(target)
        pushStopMirrors()
        if (pids.length > 0) {
            var resetSec = outputModeCommand(compositor, target.name, "auto")
            if (resetSec)
                steps.push({ action: "setMode", output: target.name, mode: "auto", command: resetSec })
        }
        for (var j = 0; j < secondaries.length; j++) {
            if (secondaries[j].name !== target.name)
                pushDisable(secondaries[j])
        }
        pushDisable(main)
        return { steps: steps, target: target, primary: main }
    }

    pushEnable(main)
    pushEnable(target)
    pushStopMirrors()
    for (var k = 0; k < secondaries.length; k++) {
        if (secondaries[k].name !== target.name)
            pushDisable(secondaries[k])
    }
    if (mode === "extend" && pids.length > 0) {
        var resetExt = outputModeCommand(compositor, target.name, "auto")
        if (resetExt)
            steps.push({ action: "setMode", output: target.name, mode: "auto", command: resetExt })
    }
    if (mode === "duplicate") {
        steps.push({ action: "awaitOutput", output: target.name })
        var dupMode = pickDuplicateMode(main, target)
        var dupCmd = dupMode ? outputModeCommand(compositor, target.name, dupMode) : null
        if (dupCmd)
            steps.push({ action: "setMode", output: target.name, mode: dupMode, command: dupCmd })
        steps.push({
            action: "startMirror",
            source: main.name,
            target: target.name,
            command: ["wl-mirror", "--fullscreen-output", target.name, main.name]
        })
    }
    return { steps: steps, target: target, primary: main }
}

function disablesOutput(steps, outputName) {
    if (!outputName || !Array.isArray(steps))
        return false
    return steps.some(function (s) { return s && s.action === "disable" && s.output === outputName })
}

// Pure capability matrix from detected binaries, hardware acceleration, LAN IP, outputs, and compositor.
function evaluateCapabilities(compositor, toolsMap, hwInfo, outputs) {
    var comp = String(compositor || "").toLowerCase()
    var t = toolsMap || {}
    var hw = hwInfo || {}
    var hasWf = Boolean(t["wf-recorder"] || t.wfRecorder)
    var hasFfmpeg = Boolean(t.ffmpeg)
    var hasGrim = Boolean(t.grim)
    var hasQr = Boolean(t.qrencode)
    var hasMirror = Boolean(t["wl-mirror"] || t.wlMirror)
    var hasGnd = Boolean(t["gnome-network-displays"] || t.gnomeNetworkDisplays)
    var hasWayvnc = Boolean(t.wayvnc)
    var hasWlCopy = Boolean(t["wl-copy"] || t.wlCopy)
    var vaapi = Boolean(hw.vaapiReady || hw.vaapi)
    var lanIp = String(hw.lanIp || "").trim()
    var wifiP2p = hw.wifiP2p === false ? false : (hw.wifiP2p === true ? true : null)
    var miracastReason = !hasGnd ? "notInstalled" : (wifiP2p === false ? "noWifiP2p" : "")

    var encoder = "none"
    if (hasWf && hasFfmpeg && vaapi)
        encoder = "vaapi"
    else if (hasWf)
        encoder = "wf-recorder"
    else if (hasGrim)
        encoder = "grim"

    var extendPlan = resolveWirelessExtendPlan(comp, outputs || [], "balanced")

    return {
        wired: {
            supported: isSupportedCompositor(comp),
            compositor: comp,
            duplicateReady: hasMirror
        },
        browser: {
            available: encoder !== "none" && lanIp.length > 0,
            encoder: encoder,
            hardwareAccelerated: encoder === "vaapi",
            qrAvailable: hasQr,
            clipboardAvailable: hasWlCopy,
            hasLanIp: lanIp.length > 0,
            lanIp: lanIp
        },
        miracast: {
            available: hasGnd && wifiP2p !== false,
            installed: hasGnd,
            p2pSupported: wifiP2p,
            reason: miracastReason,
            requiresWifiP2p: true
        },
        vnc: {
            available: hasWayvnc,
            virtualExtendSupported: extendPlan.ready,
            virtualStrategy: extendPlan.strategy,
            virtualOutputName: extendPlan.outputName,
            virtualReason: extendPlan.ready ? "" : "needsVkms"
        },
        wirelessExtend: {
            ready: extendPlan.ready,
            strategy: extendPlan.strategy,
            outputName: extendPlan.outputName
        }
    }
}

'use strict';
// Run with: node --test src/tests/test_plan.js
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const planFile = path.join(__dirname, '../state/plan.js');
const rawSource = fs.readFileSync(planFile, 'utf8');
assert.equal(rawSource.split('\n')[0].trim(), '.pragma library', 'plan.js must start with .pragma library');

const jsBody = rawSource.split('\n').slice(1).join('\n');
const sandbox = vm.createContext({});
const Plan = vm.runInContext(
    jsBody + `\n;({
        WIRE_MODES, CAST_TABS, QUALITY_PRESETS,
        isEmbeddedPanel, isHeadlessOutput, isVirtualOutput,
        parseNiriOutputs, parseHyprlandMonitors, parseUmbrielOutputs, normalizeOutputs,
        displayTitle, displayResolution,
        selectPrimary, listSecondaries, listVirtualOutputs, pickSecondary,
        parseMirrorProcesses, inferWiredMode,
        isSupportedCompositor, outputToggleCommand, virtualOutputSpec,
        resolveWirelessExtendPlan, buildWayvncCommand, buildWiredPlan, disablesOutput, evaluateCapabilities
    });`,
    sandbox
);

const norm = (val) => JSON.parse(JSON.stringify(val));

const NIRI_SAMPLE = JSON.stringify({
    'HDMI-A-1': {
        name: 'HDMI-A-1',
        make: 'LG Electronics',
        model: 'LG TV SSCR2',
        modes: [
            { width: 1920, height: 1080, refresh_rate: 60000, is_preferred: true },
            { width: 3840, height: 2160, refresh_rate: 30000, is_preferred: false }
        ],
        current_mode: 0,
        logical: { x: 1366, y: 0, width: 1920, height: 1080, scale: 1.0, transform: 'Normal' }
    },
    'eDP-1': {
        name: 'eDP-1',
        make: 'BOE',
        model: '0x0C0C',
        modes: [{ width: 1366, height: 768, refresh_rate: 60004, is_preferred: true }],
        current_mode: 0,
        logical: { x: 0, y: 0, width: 1366, height: 768, scale: 1.0, transform: 'Normal' }
    }
});

const HYPR_SAMPLE = JSON.stringify([
    {
        id: 1,
        name: 'DP-2',
        make: 'Dell Inc.',
        model: 'DELL U2723QE',
        width: 3840,
        height: 2160,
        disabled: false,
        dpmsStatus: true,
        focused: false
    },
    {
        id: 0,
        name: 'eDP-1',
        make: 'BOE',
        model: '0x0BCA',
        width: 1920,
        height: 1080,
        disabled: false,
        dpmsStatus: true,
        focused: true
    },
    {
        id: 2,
        name: 'HEADLESS-CAST',
        make: 'Hyprland',
        model: 'Headless',
        width: 1280,
        height: 720,
        disabled: false,
        dpmsStatus: true,
        focused: false
    }
]);

const UMBRIEL_SAMPLE = JSON.stringify({
    event: 'outputs',
    data: [
        {
            name: 'HDMI-A-2',
            make: 'Samsung',
            model: 'QN90B',
            enabled: false,
            focused: false,
            modes: [
                { width: 1280, height: 720, current: false, preferred: false },
                { width: 1920, height: 1080, current: false, preferred: true }
            ]
        },
        {
            name: 'LVDS-1',
            make: 'AUO',
            model: 'Unknown',
            enabled: true,
            focused: true,
            modes: [{ width: 1366, height: 768, current: true, preferred: true }]
        }
    ]
});

const makeOut = (name, enabled, width = 1920, height = 1080, model = '') => ({
    name,
    make: '',
    model,
    enabled,
    focused: false,
    virtual: Plan.isHeadlessOutput(name),
    width,
    height
});

describe('Connector classification and labels', () => {
    test('detects embedded laptop panels and virtual headless outputs', () => {
        for (const c of ['eDP-1', 'LVDS-1', 'DSI-0', 'edp-2']) {
            assert.equal(Plan.isEmbeddedPanel(c), true, c);
            assert.equal(Plan.isHeadlessOutput(c), false, c);
        }
        for (const c of ['HDMI-A-1', 'DP-1', 'USB-C-1']) {
            assert.equal(Plan.isEmbeddedPanel(c), false, c);
            assert.equal(Plan.isHeadlessOutput(c), false, c);
        }
        for (const c of ['HEADLESS-1', 'HEADLESS-CAST', 'VIRTUAL-1', 'WL-CAST-0']) {
            assert.equal(Plan.isHeadlessOutput(c), true, c);
        }
    });

    test('formats human display titles and resolutions cleanly', () => {
        assert.equal(Plan.displayTitle({ name: 'eDP-1', model: '0x0C0C' }), 'eDP-1');
        assert.equal(Plan.displayTitle({ name: 'LVDS-1', model: 'Unknown' }), 'LVDS-1');
        assert.equal(Plan.displayTitle({ name: 'HDMI-A-1', model: 'LG TV SSCR2' }), 'LG TV SSCR2');
        assert.equal(Plan.displayResolution({ width: 1920, height: 1080 }), '1920×1080');
        assert.equal(Plan.displayResolution({ width: 0, height: 1080 }), '');
    });
});

describe('Multi-compositor output parsing', () => {
    test('parses Niri outputs and places embedded panel first', () => {
        const list = norm(Plan.parseNiriOutputs(NIRI_SAMPLE));
        assert.deepStrictEqual(list.map((o) => o.name), ['eDP-1', 'HDMI-A-1']);
        assert.equal(list[0].enabled, true);
        assert.equal(list[0].width, 1366);
        assert.equal(list[1].model, 'LG TV SSCR2');
        assert.equal(list[1].width, 1920);
    });

    test('parses Hyprland monitors and places headless virtual outputs last', () => {
        const list = norm(Plan.parseHyprlandMonitors(HYPR_SAMPLE));
        assert.deepStrictEqual(list.map((o) => o.name), ['eDP-1', 'DP-2', 'HEADLESS-CAST']);
        assert.equal(list[2].virtual, true);
        assert.equal(Plan.listSecondaries(list, false).length, 1);
        assert.equal(Plan.listSecondaries(list, true).length, 2);
    });

    test('parses Umbriel event payloads and disabled output preferred modes', () => {
        const list = norm(Plan.parseUmbrielOutputs(UMBRIEL_SAMPLE));
        assert.deepStrictEqual(list.map((o) => o.name), ['LVDS-1', 'HDMI-A-2']);
        assert.equal(list[0].enabled, true);
        assert.equal(list[1].enabled, false);
        assert.equal(list[1].width, 1920);
        assert.equal(list[1].height, 1080);
    });

    test('normalizeOutputs auto-dispatches for Niri, Hyprland, and Umbriel', () => {
        assert.equal(Plan.normalizeOutputs('niri', NIRI_SAMPLE).length, 2);
        assert.equal(Plan.normalizeOutputs('hyprland', HYPR_SAMPLE).length, 3);
        assert.equal(Plan.normalizeOutputs('umbriel', UMBRIEL_SAMPLE).length, 2);
        assert.deepStrictEqual(norm(Plan.normalizeOutputs('niri', '')), []);
    });
});

describe('Mirror parsing and wired mode detection', () => {
    test('extracts only fullscreen wl-mirror instances', () => {
        const pgrep = [
            '4120 wl-mirror --fullscreen-output HDMI-A-1 eDP-1',
            '4199 wl-mirror eDP-1',
            '5002 wl-mirror -F DP-2 eDP-1'
        ].join('\n');
        const mirrors = norm(Plan.parseMirrorProcesses(pgrep));
        assert.deepStrictEqual(mirrors, [
            { pid: '4120', target: 'HDMI-A-1', source: 'eDP-1' },
            { pid: '5002', target: 'DP-2', source: 'eDP-1' }
        ]);
    });

    test('infers pcOnly, duplicate, extend, and secondOnly accurately', () => {
        assert.equal(Plan.inferWiredMode([], []), '');
        assert.equal(Plan.inferWiredMode([makeOut('eDP-1', true), makeOut('HDMI-A-1', false)], []), 'pcOnly');
        assert.equal(Plan.inferWiredMode([makeOut('eDP-1', false), makeOut('HDMI-A-1', true)], []), 'secondOnly');
        assert.equal(Plan.inferWiredMode([makeOut('eDP-1', true), makeOut('HDMI-A-1', true)], []), 'extend');
        assert.equal(Plan.inferWiredMode([makeOut('eDP-1', true), makeOut('HDMI-A-1', true)], [{ pid: '99' }]), 'duplicate');
    });
});

describe('Safety invariant and multi-compositor command planning', () => {
    test('generates native output commands for Niri, Umbriel, and Hyprland', () => {
        assert.deepStrictEqual(norm(Plan.outputToggleCommand('niri', 'HDMI-A-1', true)), ['niri', 'msg', 'output', 'HDMI-A-1', 'on']);
        assert.deepStrictEqual(norm(Plan.outputToggleCommand('umbriel', 'HDMI-A-1', false)), ['umbriel', 'msg', 'output-disable', 'HDMI-A-1']);
        assert.deepStrictEqual(norm(Plan.outputToggleCommand('hyprland', 'DP-1', true)), ['hyprctl', 'keyword', 'monitor', 'DP-1,preferred,auto,1']);
        assert.deepStrictEqual(norm(Plan.outputToggleCommand('hyprland', 'DP-1', false)), ['hyprctl', 'keyword', 'monitor', 'DP-1,disable']);
    });

    test('NEVER leaves zero physical displays enabled at any intermediate step', () => {
        const compositors = ['niri', 'umbriel', 'hyprland'];
        const initialStates = [
            [makeOut('eDP-1', true), makeOut('HDMI-A-1', false), makeOut('DP-2', false)],
            [makeOut('eDP-1', false), makeOut('HDMI-A-1', true), makeOut('DP-2', false)],
            [makeOut('eDP-1', true), makeOut('HDMI-A-1', true), makeOut('DP-2', true)]
        ];

        for (const comp of compositors) {
            for (const startOutputs of initialStates) {
                for (const mode of Plan.WIRE_MODES) {
                    const state = new Map(startOutputs.map((o) => [o.name, o.enabled]));
                    const res = norm(Plan.buildWiredPlan({
                        mode,
                        compositor: comp,
                        outputs: startOutputs,
                        targetName: 'DP-2',
                        mirrors: [{ pid: '1234', source: 'eDP-1', target: 'HDMI-A-1' }]
                    }));
                    assert.equal(res.error, undefined, `${comp} ${mode}`);
                    for (const step of res.steps) {
                        if (step.action === 'enable') state.set(step.output, true);
                        if (step.action === 'disable') state.set(step.output, false);
                        const activeCount = Array.from(state.values()).filter(Boolean).length;
                        assert.ok(activeCount >= 1, `Zero displays active during ${comp} -> ${mode} at step ${JSON.stringify(step)}`);
                    }
                }
            }
        }
    });

    test('reports clear errors for missing secondary, no displays, or unsupported compositor', () => {
        assert.equal(Plan.buildWiredPlan({ mode: 'bogus', compositor: 'niri', outputs: [] }).error, 'unknownMode');
        assert.equal(Plan.buildWiredPlan({ mode: 'pcOnly', compositor: 'sway', outputs: [makeOut('eDP-1', true)] }).error, 'unsupportedCompositor');
        assert.equal(Plan.buildWiredPlan({ mode: 'pcOnly', compositor: 'niri', outputs: [] }).error, 'noDisplays');
        assert.equal(Plan.buildWiredPlan({ mode: 'extend', compositor: 'niri', outputs: [makeOut('eDP-1', true)] }).error, 'noSecondary');
    });

    test('disablesOutput detects whether the panel host screen will turn off', () => {
        const res = norm(Plan.buildWiredPlan({
            mode: 'secondOnly',
            compositor: 'niri',
            outputs: [makeOut('eDP-1', true), makeOut('HDMI-A-1', false)]
        }));
        assert.equal(Plan.disablesOutput(res.steps, 'eDP-1'), true);
        assert.equal(Plan.disablesOutput(res.steps, 'HDMI-A-1'), false);
    });
});

describe('Wireless capability matrix', () => {
    test('enables VA-API browser cast on Niri while disabling headless virtual extend', () => {
        const caps = norm(Plan.evaluateCapabilities(
            'niri',
            { 'wl-mirror': true, 'wf-recorder': true, ffmpeg: true, qrencode: true, 'wl-copy': true },
            { vaapiReady: true, lanIp: '192.168.1.50' }
        ));
        assert.equal(caps.wired.supported, true);
        assert.equal(caps.wired.duplicateReady, true);
        assert.equal(caps.browser.available, true);
        assert.equal(caps.browser.encoder, 'vaapi');
        assert.equal(caps.browser.hardwareAccelerated, true);
        assert.equal(caps.browser.qrAvailable, true);
        assert.equal(caps.miracast.available, false);
        assert.equal(caps.vnc.available, false);
        assert.equal(caps.vnc.virtualExtendSupported, false);
        assert.equal(caps.vnc.virtualReason, 'needsVkms');
    });

    test('enables virtual headless display on Hyprland and Umbriel when wayvnc is installed', () => {
        const hyprCaps = norm(Plan.evaluateCapabilities('hyprland', { wayvnc: true, grim: true }, { vaapiReady: false, lanIp: '10.0.0.8' }, []));
        assert.equal(hyprCaps.vnc.available, true);
        assert.equal(hyprCaps.vnc.virtualExtendSupported, true);
        assert.equal(hyprCaps.wirelessExtend.ready, true);
        assert.equal(hyprCaps.wirelessExtend.strategy, 'createHeadless');
        assert.equal(hyprCaps.browser.encoder, 'grim');

        const umbCaps = norm(Plan.evaluateCapabilities('umbriel', { wayvnc: true }, {}, []));
        assert.equal(umbCaps.vnc.virtualExtendSupported, true);
        assert.equal(umbCaps.wirelessExtend.strategy, 'createHeadless');
    });

    test('resolves wireless Extend across Hyprland, Umbriel, and Niri with/without vkms Virtual-1', () => {
        const hyprPlan = norm(Plan.resolveWirelessExtendPlan('hyprland', [makeOut('eDP-1', true)], 'sharp'));
        assert.equal(hyprPlan.ready, true);
        assert.equal(hyprPlan.needsCreate, true);
        assert.deepStrictEqual(hyprPlan.createCommand, ['hyprctl', 'output', 'create', 'headless', 'HEADLESS-CAST']);
        assert.deepStrictEqual(hyprPlan.configureCommand, ['hyprctl', 'keyword', 'monitor', 'HEADLESS-CAST,1920x1080@30,auto,1']);

        const niriNoVirt = norm(Plan.resolveWirelessExtendPlan('niri', [makeOut('eDP-1', true)], 'balanced'));
        assert.equal(niriNoVirt.ready, false);
        assert.equal(niriNoVirt.strategy, 'needsVkms');

        const niriWithVkms = norm(Plan.resolveWirelessExtendPlan('niri', [makeOut('eDP-1', true), makeOut('Virtual-1', true)], 'balanced'));
        assert.equal(niriWithVkms.ready, true);
        assert.equal(niriWithVkms.strategy, 'existingVirtual');
        assert.equal(niriWithVkms.outputName, 'Virtual-1');
        assert.equal(niriWithVkms.needsCreate, false);
        assert.equal(niriWithVkms.enableCommand, null);
        assert.deepStrictEqual(niriWithVkms.disableCommand, ['niri', 'msg', 'output', 'Virtual-1', 'off']);

        const niriDisabledVkms = norm(Plan.resolveWirelessExtendPlan('niri', [makeOut('eDP-1', true), makeOut('Virtual-1', false)], 'balanced'));
        assert.equal(niriDisabledVkms.ready, true);
        assert.equal(niriDisabledVkms.strategy, 'existingVirtual');
        assert.equal(niriDisabledVkms.outputName, 'Virtual-1');
        assert.deepStrictEqual(niriDisabledVkms.enableCommand, ['niri', 'msg', 'output', 'Virtual-1', 'on']);
        assert.deepStrictEqual(niriDisabledVkms.disableCommand, ['niri', 'msg', 'output', 'Virtual-1', 'off']);
    });

    test('selects wayvnc -g only for physical mirror outputs and omits -g on virtual/headless outputs', () => {
        assert.equal(Plan.isVirtualOutput('Virtual-1'), true);
        assert.equal(Plan.isVirtualOutput('HEADLESS-CAST'), true);
        assert.equal(Plan.isVirtualOutput('VIRTUAL-CAST'), true);
        assert.equal(Plan.isVirtualOutput('eDP-1'), false);

        const phys = norm(Plan.buildWayvncCommand({ output: 'eDP-1', port: 5900, virtualExtend: false, allowGpu: true }));
        assert.equal(phys.useGpu, true);
        assert.deepStrictEqual(phys.command, ['wayvnc', '--disable-input', '-f', '60', '-r', '-g', '-o', 'eDP-1', '127.0.0.1', '5900']);

        const physFallback = norm(Plan.buildWayvncCommand({ output: 'eDP-1', port: 5900, virtualExtend: false, allowGpu: false }));
        assert.equal(physFallback.useGpu, false);
        assert.deepStrictEqual(physFallback.command, ['wayvnc', '--disable-input', '-f', '60', '-r', '-o', 'eDP-1', '127.0.0.1', '5900']);

        for (const vOut of ['Virtual-1', 'HEADLESS-CAST', 'VIRTUAL-CAST']) {
            const virt = norm(Plan.buildWayvncCommand({ output: vOut, port: 5900, virtualExtend: false, allowGpu: true }));
            assert.equal(virt.useGpu, false, vOut);
            assert.equal(virt.command.includes('-g'), false, vOut);
            assert.deepStrictEqual(virt.command, ['wayvnc', '--disable-input', '-f', '60', '-r', '-o', vOut, '127.0.0.1', '5900']);
        }

        const extFlag = norm(Plan.buildWayvncCommand({ output: 'DP-1', port: 5900, virtualExtend: true, allowGpu: true }));
        assert.equal(extFlag.useGpu, false);
        assert.equal(extFlag.command.includes('-g'), false);
    });

    test('disables Miracast capability when Wi-Fi P2P is unsupported', () => {
        const caps = norm(Plan.evaluateCapabilities(
            'niri',
            { 'gnome-network-displays': true, 'wf-recorder': true },
            { vaapiReady: true, lanIp: '192.168.1.50', wifiP2p: false },
            []
        ));
        assert.equal(caps.miracast.installed, true);
        assert.equal(caps.miracast.p2pSupported, false);
        assert.equal(caps.miracast.available, false);
        assert.equal(caps.miracast.reason, 'noWifiP2p');
    });

    test('sets matching target mode on duplicate and restores auto mode on extend', () => {
        const outputs = [
            { name: 'eDP-1', enabled: true, virtual: false, width: 1366, height: 768, modes: [{ width: 1366, height: 768 }] },
            { name: 'HDMI-A-1', enabled: true, virtual: false, width: 1024, height: 768, modes: [{ width: 1024, height: 768 }, { width: 1366, height: 768 }, { width: 3840, height: 2160 }] }
        ];
        const dup = norm(Plan.buildWiredPlan({ mode: 'duplicate', compositor: 'niri', outputs, targetName: 'HDMI-A-1', mirrors: [] }));
        const modeStep = dup.steps.find(s => s.action === 'setMode');
        assert.ok(modeStep, 'expected setMode step');
        assert.deepStrictEqual(modeStep.command, ['niri', 'msg', 'output', 'HDMI-A-1', 'mode', '1366x768']);

        const ext = norm(Plan.buildWiredPlan({ mode: 'extend', compositor: 'niri', outputs, targetName: 'HDMI-A-1', mirrors: [{ pid: '999', target: 'HDMI-A-1', source: 'eDP-1' }] }));
        const resetStep = ext.steps.find(s => s.action === 'setMode');
        assert.ok(resetStep, 'expected mode auto reset step');
        assert.deepStrictEqual(resetStep.command, ['niri', 'msg', 'output', 'HDMI-A-1', 'mode', 'auto']);
    });
});

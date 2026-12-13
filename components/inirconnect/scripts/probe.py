#!/usr/bin/env python3
"""Probe ADB and KDE Connect devices plus recent local files; emit one JSON line for AndroidState."""

from concurrent.futures import ThreadPoolExecutor
import json
import os
import re
import shutil
import subprocess

ADB = shutil.which('adb') or ''
BUSCTL = shutil.which('busctl') or ''
QDBUS = shutil.which('qdbus6') or shutil.which('qdbus') or ''
KDECONNECT_CLI = shutil.which('kdeconnect-cli') or ''
KDE_SERVICE = 'org.kde.kdeconnect'


def run_cmd(argv, timeout=2.0):
    try:
        return subprocess.check_output(
            argv, stderr=subprocess.DEVNULL, text=True, timeout=timeout
        ).strip()
    except Exception:
        return ''


def parse_int(val, default=-1):
    try:
        return int(float(str(val).strip()))
    except Exception:
        return default


def parse_bool(val):
    if isinstance(val, bool):
        return val
    return str(val).strip().lower() == 'true'


def busctl_call(path, iface, method, *args, timeout=1.5):
    if not BUSCTL:
        return None
    out = run_cmd(
        [BUSCTL, '--user', '--json=short', 'call', KDE_SERVICE, path, iface, method, *args],
        timeout=timeout,
    )
    if not out:
        return None
    try:
        return json.loads(out).get('data')
    except Exception:
        return None


def busctl_props(path, iface, timeout=1.5):
    data = busctl_call(path, 'org.freedesktop.DBus.Properties', 'GetAll', 's', iface, timeout=timeout)
    if not data or not isinstance(data[0], dict):
        return {}
    result = {}
    for key, entry in data[0].items():
        if isinstance(entry, dict) and 'data' in entry:
            result[key] = entry['data']
        else:
            result[key] = entry
    return result


def qdbus_call(path, member, timeout=1.5):
    if not QDBUS:
        return ''
    return run_cmd([QDBUS, KDE_SERVICE, path, member], timeout=timeout)


# Single-round-trip lightweight ADB probe (avoids multiple sequential calls and huge dumpsys transfers)
ADB_BATCH_CMD = (
    'echo "M=$(getprop ro.product.marketname)";'
    'echo "D=$(getprop ro.product.model)";'
    'echo "DN=$(settings get global device_name 2>/dev/null)";'
    'echo "N=$(getprop gsm.network.type)";'
    "dumpsys battery 2>/dev/null | grep -E '^[[:space:]]*(level|status):' | head -n 4;"
    'wm size 2>/dev/null | tail -n 1;'
    "dumpsys telephony.registry 2>/dev/null | grep -m 4 -E 'mCallState=|mCallIncomingNumber=';"
    'cmd media_session volume --stream 3 --get 2>/dev/null | head -n 3;'
    'echo "PS=$(dumpsys media_session 2>/dev/null | grep -m 1 -oE \'PlaybackState \\{state=[0-9]+\' | grep -oE \'[0-9]+\')"'
)


def probe_one_adb(serial):
    out = run_cmd([ADB, '-s', serial, 'shell', ADB_BATCH_CMD], timeout=1.8)

    market, model, devname, net = '', '', '', ''
    lvl, chg = -1, False
    sw, sh_px = 1080, 2400
    ringing, call_num = False, ''
    vol = -1
    adb_play_state = -1

    for raw in out.splitlines():
        line = raw.strip()
        if line.startswith('M='):
            market = line[2:].strip()
        elif line.startswith('D='):
            model = line[2:].strip()
        elif line.startswith('DN='):
            val = line[3:].strip()
            if val and val != 'null':
                devname = val
        elif line.startswith('N='):
            net = line[2:].split(',')[0].strip()
        elif line.startswith('PS='):
            adb_play_state = parse_int(line[3:].strip(), -1)
        elif line.startswith('level:'):
            lvl = parse_int(line.split(':', 1)[1], -1)
        elif line.startswith('status:'):
            chg = line.split(':', 1)[1].strip() in ('2', '5')
        elif 'size:' in line:
            m = re.search(r'(\d+)x(\d+)', line)
            if m:
                sw, sh_px = int(m.group(1)), int(m.group(2))
        elif line.startswith('mCallState='):
            if line.split('=', 1)[1].strip() == '1':
                ringing = True
        elif line.startswith('mCallIncomingNumber='):
            val = line.split('=', 1)[1].strip()
            if val and val != 'null':
                call_num = val
        elif 'volume is' in line:
            m = re.search(r'volume is\s+(\d+)\s+in range\s+\[(\d+)\.\.(\d+)\]', line)
            if m:
                cur, lo, hi = int(m.group(1)), int(m.group(2)), int(m.group(3))
                if hi > lo:
                    vol = max(0, min(100, round((cur - lo) * 100 / (hi - lo))))

    name = devname or market or model or serial
    if not net or net == 'Unknown':
        net = 'Wi-Fi'
    ip = serial.split(':')[0] if ':' in serial else ''
    return {
        'id': f'adb:{serial}', 'serial': serial, 'kdeId': '', 'ip': ip,
        'name': name, 'online': True, 'batteryLevel': lvl,
        'isCharging': chg, 'networkType': net, 'signalQuality': 'Good',
        'screenWidth': sw, 'screenHeight': sh_px,
        'incomingCall': ringing, 'incomingCallCaller': call_num,
        'adbPlayState': adb_play_state,
        'mediaPlaying': adb_play_state == 3, 'mediaTitle': '', 'mediaArtist': '',
        'mediaAlbum': '', 'mediaArtUrl': '', 'mediaPlayer': '',
        'mediaPlayers': [], 'mediaVolume': vol, 'mediaLength': 0,
        'mediaPosition': 0, 'mediaCanSeek': False, 'notifications': []
    }


def signal_from_strength(cstr, online):
    if not online:
        return 'Offline'
    if cstr >= 4:
        return 'Excellent'
    if cstr == 3:
        return 'Good'
    if cstr == 2:
        return 'Fair'
    if cstr >= 0:
        return 'Weak'
    return 'Good'


def probe_kde_notification_busctl(kid, nid):
    npath = f'/modules/kdeconnect/devices/{kid}/notifications/{nid}'
    props = busctl_props(npath, 'org.kde.kdeconnect.device.notifications.notification')
    return {
        'id': nid,
        'appName': str(props.get('appName') or ''),
        'title': str(props.get('title') or ''),
        'text': str(props.get('text') or ''),
        'ticker': str(props.get('ticker') or ''),
        'replyId': str(props.get('replyId') or ''),
        'dismissable': parse_bool(props.get('dismissable', False)),
    }


def probe_kde_notification_qdbus(kid, nid):
    npath = f'/modules/kdeconnect/devices/{kid}/notifications/{nid}'
    iface = 'org.kde.kdeconnect.device.notifications.notification'
    fields = ('appName', 'title', 'text', 'ticker', 'replyId', 'dismissable')
    with ThreadPoolExecutor(max_workers=6) as pool:
        vals = list(pool.map(lambda f: qdbus_call(npath, f'{iface}.{f}'), fields))
    return {
        'id': nid,
        'appName': vals[0],
        'title': vals[1],
        'text': vals[2],
        'ticker': vals[3],
        'replyId': vals[4],
        'dismissable': vals[5] == 'true',
    }


def list_kde_devices():
    entries = []
    if BUSCTL:
        data = busctl_call('/modules/kdeconnect', 'org.kde.kdeconnect.daemon', 'devices')
        if data and isinstance(data[0], list):
            for kid in data[0]:
                kid = str(kid).strip()
                if not kid:
                    continue
                dpath = f'/modules/kdeconnect/devices/{kid}'
                props = busctl_props(dpath, 'org.kde.kdeconnect.device')
                paired = props.get('isPaired')
                if paired is None:
                    res = busctl_call(dpath, 'org.kde.kdeconnect.device', 'isPaired')
                    paired = bool(res and res[0])
                if not parse_bool(paired):
                    continue
                kname = str(props.get('name') or kid)
                reachable = props.get('isReachable')
                if reachable is None:
                    res = busctl_call(dpath, 'org.kde.kdeconnect.device', 'isReachable')
                    reachable = bool(res and res[0])
                entries.append((kid, kname, parse_bool(reachable)))
            return entries, 'busctl'

    if QDBUS:
        for kid in qdbus_call('/modules/kdeconnect', 'org.kde.kdeconnect.daemon.devices').splitlines():
            kid = kid.strip()
            if not kid:
                continue
            dpath = f'/modules/kdeconnect/devices/{kid}'
            if qdbus_call(dpath, 'org.kde.kdeconnect.device.isPaired') != 'true':
                continue
            kname = qdbus_call(dpath, 'org.kde.kdeconnect.device.name') or kid
            online = qdbus_call(dpath, 'org.kde.kdeconnect.device.isReachable') == 'true'
            entries.append((kid, kname, online))
        return entries, 'qdbus'

    if KDECONNECT_CLI:
        avail_ids = set(run_cmd([KDECONNECT_CLI, '-a', '--id-only'], timeout=3.0).splitlines())
        for line in run_cmd([KDECONNECT_CLI, '-l', '--id-name-only'], timeout=3.0).splitlines():
            if not line.strip():
                continue
            parts = line.split(' ', 1)
            kid = parts[0].strip()
            kname = parts[1].strip() if len(parts) > 1 else kid
            entries.append((kid, kname, kid in avail_ids))
    return entries, 'cli'


def probe_kde_details(kid, online, backend):
    details = {
        'ip': '', 'batteryLevel': -1, 'isCharging': False,
        'networkType': 'Wi-Fi', 'signalQuality': 'Good' if online else 'Offline',
        'mediaPlaying': False, 'mediaTitle': '', 'mediaArtist': '', 'mediaAlbum': '',
        'mediaArtUrl': '', 'mediaPlayer': '', 'mediaPlayers': [],
        'mediaVolume': -1, 'mediaLength': 0, 'mediaPosition': 0,
        'mediaCanSeek': False, 'notifications': []
    }
    if not online or backend == 'cli':
        return details

    base = f'/modules/kdeconnect/devices/{kid}'
    if backend == 'busctl':
        with ThreadPoolExecutor(max_workers=5) as pool:
            f_notifs = pool.submit(busctl_call, f'{base}/notifications', 'org.kde.kdeconnect.device.notifications', 'activeNotifications')
            f_addrs = pool.submit(busctl_call, base, 'org.kde.kdeconnect.device', 'reachableAddresses')
            f_batt = pool.submit(busctl_props, f'{base}/battery', 'org.kde.kdeconnect.device.battery')
            f_conn = pool.submit(busctl_props, f'{base}/connectivity_report', 'org.kde.kdeconnect.device.connectivity_report')
            f_mpris = pool.submit(busctl_props, f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote')

            notif_data = f_notifs.result()
            addr_data = f_addrs.result()
            batt = f_batt.result()
            conn = f_conn.result()
            mpris = f_mpris.result()

        notif_ids = [str(n).strip() for n in (notif_data[0] if notif_data and isinstance(notif_data[0], list) else []) if str(n).strip()]
        if notif_ids:
            with ThreadPoolExecutor(max_workers=min(6, len(notif_ids))) as pool:
                details['notifications'] = list(pool.map(lambda nid: probe_kde_notification_busctl(kid, nid), notif_ids))

        if addr_data and isinstance(addr_data[0], list) and addr_data[0]:
            details['ip'] = str(addr_data[0][0]).strip()
        details['batteryLevel'] = parse_int(batt.get('charge', -1), -1)
        details['isCharging'] = parse_bool(batt.get('isCharging', False))
        ctype = str(conn.get('cellularNetworkType') or '')
        if ctype and ctype != 'Unknown':
            details['networkType'] = ctype
        details['signalQuality'] = signal_from_strength(parse_int(conn.get('cellularNetworkStrength', -1), -1), online)

        mart = str(mpris.get('localAlbumArtUrl') or '')
        if mart.startswith('/'):
            mart = 'file://' + mart
        raw_players = mpris.get('playerList') or []
        mplayers = [str(p).strip() for p in raw_players if str(p).strip()] if isinstance(raw_players, list) else []
        details.update({
            'mediaPlaying': parse_bool(mpris.get('isPlaying', False)),
            'mediaTitle': str(mpris.get('title') or ''),
            'mediaArtist': str(mpris.get('artist') or ''),
            'mediaAlbum': str(mpris.get('album') or ''),
            'mediaArtUrl': mart,
            'mediaPlayer': str(mpris.get('player') or ''),
            'mediaPlayers': mplayers,
            'mediaVolume': parse_int(mpris.get('volume', -1), -1),
            'mediaLength': max(0, parse_int(mpris.get('length', 0), 0)),
            'mediaPosition': max(0, parse_int(mpris.get('position', 0), 0)),
            'mediaCanSeek': parse_bool(mpris.get('canSeek', False)),
        })
        return details

    # Fallback: parallel qdbus
    calls = [
        (f'{base}/notifications', 'org.kde.kdeconnect.device.notifications.activeNotifications'),
        (base, 'org.kde.kdeconnect.device.reachableAddresses'),
        (f'{base}/battery', 'org.kde.kdeconnect.device.battery.charge'),
        (f'{base}/battery', 'org.kde.kdeconnect.device.battery.isCharging'),
        (f'{base}/connectivity_report', 'org.kde.kdeconnect.device.connectivity_report.cellularNetworkType'),
        (f'{base}/connectivity_report', 'org.kde.kdeconnect.device.connectivity_report.cellularNetworkStrength'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.isPlaying'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.title'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.artist'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.album'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.localAlbumArtUrl'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.player'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.playerList'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.volume'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.length'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.position'),
        (f'{base}/mprisremote', 'org.kde.kdeconnect.device.mprisremote.canSeek'),
    ]
    with ThreadPoolExecutor(max_workers=6) as pool:
        res = list(pool.map(lambda c: qdbus_call(c[0], c[1]), calls))

    notif_ids = [n.strip() for n in res[0].splitlines() if n.strip()]
    if notif_ids:
        with ThreadPoolExecutor(max_workers=min(4, len(notif_ids))) as pool:
            details['notifications'] = list(pool.map(lambda nid: probe_kde_notification_qdbus(kid, nid), notif_ids))

    addrs = res[1].splitlines()
    details['ip'] = addrs[0].strip() if addrs else ''
    details['batteryLevel'] = parse_int(res[2], -1)
    details['isCharging'] = res[3] == 'true'
    if res[4] and res[4] != 'Unknown':
        details['networkType'] = res[4]
    details['signalQuality'] = signal_from_strength(parse_int(res[5], -1), online)
    mart = res[10]
    if mart.startswith('/'):
        mart = 'file://' + mart
    details.update({
        'mediaPlaying': res[6] == 'true',
        'mediaTitle': res[7],
        'mediaArtist': res[8],
        'mediaAlbum': res[9],
        'mediaArtUrl': mart,
        'mediaPlayer': res[11],
        'mediaPlayers': [p.strip() for p in res[12].splitlines() if p.strip()],
        'mediaVolume': parse_int(res[13], -1),
        'mediaLength': max(0, parse_int(res[14], 0)),
        'mediaPosition': max(0, parse_int(res[15], 0)),
        'mediaCanSeek': res[16] == 'true',
    })
    return details


def merge_kde_metadata(target, d):
    if d['networkType'] and d['networkType'] != 'Wi-Fi':
        target['networkType'] = d['networkType']
    if d['signalQuality'] and d['signalQuality'] != 'Offline':
        target['signalQuality'] = d['signalQuality']
    if d['mediaTitle'] or d['mediaPlaying'] or d['mediaPlayer']:
        adb_ps = target.get('adbPlayState', -1)
        effective_play = False if adb_ps in (0, 1, 2) else (True if adb_ps == 3 else d['mediaPlaying'])
        target['mediaPlaying'] = effective_play
        target['mediaTitle'] = d['mediaTitle'] or target.get('mediaTitle', '')
        target['mediaArtist'] = d['mediaArtist'] or target.get('mediaArtist', '')
        target['mediaAlbum'] = d['mediaAlbum'] or target.get('mediaAlbum', '')
        target['mediaArtUrl'] = d['mediaArtUrl'] or target.get('mediaArtUrl', '')
        target['mediaPlayer'] = d['mediaPlayer']
        target['mediaPlayers'] = d['mediaPlayers']
        target['mediaLength'] = d['mediaLength']
        target['mediaPosition'] = d['mediaPosition']
        target['mediaCanSeek'] = d['mediaCanSeek']
    if d['mediaVolume'] >= 0:
        target['mediaVolume'] = d['mediaVolume']
    target['notifications'] = d['notifications']


def collect_recent_files():
    recent = []
    home = os.path.expanduser('~')
    candidates = []
    for sub in ('Downloads', 'Descargas', 'Documents', 'Documentos', 'Pictures', 'Imágenes'):
        dpath = os.path.join(home, sub)
        if os.path.isdir(dpath):
            try:
                for fn in os.listdir(dpath):
                    if fn.startswith('.'):
                        continue
                    fp = os.path.join(dpath, fn)
                    if os.path.isfile(fp):
                        candidates.append((os.path.getmtime(fp), fn, fp))
            except Exception:
                pass
    candidates.sort(reverse=True)
    seen = set()
    for _, fn, fp in candidates:
        if fp in seen:
            continue
        seen.add(fp)
        recent.append({'name': fn, 'path': fp})
        if len(recent) >= 4:
            break
    return recent


def main():
    serials = []
    if ADB:
        for line in run_cmd([ADB, 'devices'], timeout=1.5).splitlines()[1:]:
            parts = line.split()
            if len(parts) >= 2 and parts[1] == 'device':
                serials.append(parts[0])
    serials.sort(key=lambda s: 1 if ':' in s else 0)

    devices = []
    adb_by_ip = {}
    if serials:
        with ThreadPoolExecutor(max_workers=min(4, len(serials))) as pool:
            for entry in pool.map(probe_one_adb, serials):
                devices.append(entry)
                if entry['ip']:
                    adb_by_ip[entry['ip']] = entry

    kde_entries, backend = list_kde_devices()
    for kid, kname, online in kde_entries:
        kd = probe_kde_details(kid, online, backend)
        kip = kd['ip']

        if kip and kip in adb_by_ip:
            m = adb_by_ip[kip]
            m['kdeId'] = kid
            if not m['name'] or m['name'] == m['serial']:
                m['name'] = kname
            if m['batteryLevel'] < 0 and kd['batteryLevel'] >= 0:
                m['batteryLevel'] = kd['batteryLevel']
                m['isCharging'] = kd['isCharging']
            merge_kde_metadata(m, kd)
            for dev in devices:
                if dev is not m and not dev['kdeId'] and dev['name'].lower() == m['name'].lower():
                    dev['kdeId'] = kid
                    if not dev['ip']:
                        dev['ip'] = kip
                    merge_kde_metadata(dev, kd)
        else:
            merged = False
            for dev in devices:
                if not dev['kdeId'] and dev['name'].lower() == kname.lower():
                    dev['kdeId'] = kid
                    if not dev['ip']:
                        dev['ip'] = kip
                    merge_kde_metadata(dev, kd)
                    merged = True
                    break
            if not merged:
                devices.append({
                    'id': f'kde:{kid}', 'serial': '', 'kdeId': kid, 'ip': kip,
                    'name': kname, 'online': online, 'batteryLevel': kd['batteryLevel'],
                    'isCharging': kd['isCharging'],
                    'networkType': kd['networkType'] if online else '—',
                    'signalQuality': kd['signalQuality'],
                    'screenWidth': 1080, 'screenHeight': 2400,
                    'incomingCall': False, 'incomingCallCaller': '',
                    'mediaPlaying': kd['mediaPlaying'], 'mediaTitle': kd['mediaTitle'],
                    'mediaArtist': kd['mediaArtist'], 'mediaAlbum': kd['mediaAlbum'],
                    'mediaArtUrl': kd['mediaArtUrl'], 'mediaPlayer': kd['mediaPlayer'],
                    'mediaPlayers': kd['mediaPlayers'], 'mediaVolume': kd['mediaVolume'],
                    'mediaLength': kd['mediaLength'], 'mediaPosition': kd['mediaPosition'],
                    'mediaCanSeek': kd['mediaCanSeek'], 'notifications': kd['notifications']
                })

    print('JSON|' + json.dumps({'devices': devices, 'recent': collect_recent_files()}))


if __name__ == '__main__':
    main()

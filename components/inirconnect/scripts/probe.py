# Every device ADB and KDE Connect see, with battery, network, media and notifications, and the newest files to
# share: one JSON line for AndroidState.
from concurrent.futures import ThreadPoolExecutor
import json, os, re, shutil, subprocess

QDBUS = shutil.which('qdbus6') or shutil.which('qdbus') or ''

def sh(cmd, timeout=2.0):
    try:
        return subprocess.check_output(cmd, shell=True, stderr=subprocess.DEVNULL, text=True, timeout=timeout).strip()
    except Exception:
        return ''

def qdbus_call(path, member):
    if not QDBUS:
        return ''
    try:
        return subprocess.check_output(
            [QDBUS, 'org.kde.kdeconnect', path, member],
            stderr=subprocess.DEVNULL, text=True, timeout=1.5
        ).strip()
    except Exception:
        return ''

def parse_int(val, default=-1):
    try:
        return int(float(str(val).strip()))
    except Exception:
        return default

# Single-round-trip lightweight ADB probe (avoids multiple sequential calls and huge dumpsys transfers)
ADB_BATCH_CMD = (
    "echo \"M=$(getprop ro.product.marketname)\";"
    "echo \"D=$(getprop ro.product.model)\";"
    "echo \"DN=$(settings get global device_name 2>/dev/null)\";"
    "echo \"N=$(getprop gsm.network.type)\";"
    "dumpsys battery 2>/dev/null | grep -E '^[[:space:]]*(level|status):' | head -n 4;"
    "wm size 2>/dev/null | tail -n 1;"
    "dumpsys telephony.registry 2>/dev/null | grep -m 4 -E 'mCallState=|mCallIncomingNumber=';"
    "cmd media_session volume --stream 3 --get 2>/dev/null | head -n 3;"
    "echo \"PS=$(dumpsys media_session 2>/dev/null | grep -m 1 -oE 'PlaybackState \\{state=[0-9]+' | grep -oE '[0-9]+')\""
)

def probe_one_adb(serial):
    try:
        out = subprocess.check_output(
            ['adb', '-s', serial, 'shell', ADB_BATCH_CMD],
            stderr=subprocess.DEVNULL, text=True, timeout=1.8
        )
    except Exception:
        out = ''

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

serials = []
for line in sh('adb devices', timeout=1.5).splitlines()[1:]:
    parts = line.split()
    if len(parts) >= 2 and parts[1] == 'device':
        serials.append(parts[0])

# Prefer USB serials first in order
serials.sort(key=lambda s: 1 if ':' in s else 0)

devices = []
adb_by_ip = {}
if serials:
    with ThreadPoolExecutor(max_workers=min(4, len(serials))) as pool:
        for entry in pool.map(probe_one_adb, serials):
            devices.append(entry)
            if entry['ip']:
                adb_by_ip[entry['ip']] = entry

kde_entries = []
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
        kde_entries.append((kid, kname, online))
else:
    avail_ids = set(sh('kdeconnect-cli -a --id-only', timeout=3.0).splitlines())
    for line in sh('kdeconnect-cli -l --id-name-only', timeout=3.0).splitlines():
        if not line.strip():
            continue
        parts = line.split(' ', 1)
        kid = parts[0].strip()
        kname = parts[1].strip() if len(parts) > 1 else kid
        kde_entries.append((kid, kname, kid in avail_ids))

for kid, kname, online in kde_entries:
    kip, lvl, chg, knet, ksig = '', -1, False, 'Wi-Fi', ('Good' if online else 'Offline')
    mplay, mtitle, martist, malbum, mart = False, '', '', '', ''
    mplayer, mplayers = '', []
    mvol, mlen, mpos, mseek = -1, 0, 0, False
    knotifs = []
    if online and QDBUS:
        notif_ids = qdbus_call(f'/modules/kdeconnect/devices/{kid}/notifications', 'org.kde.kdeconnect.device.notifications.activeNotifications').splitlines()
        for nid in notif_ids:
            nid = nid.strip()
            if not nid:
                continue
            npath = f'/modules/kdeconnect/devices/{kid}/notifications/{nid}'
            n_app = qdbus_call(npath, 'org.kde.kdeconnect.device.notifications.notification.appName')
            n_tit = qdbus_call(npath, 'org.kde.kdeconnect.device.notifications.notification.title')
            n_txt = qdbus_call(npath, 'org.kde.kdeconnect.device.notifications.notification.text')
            n_tck = qdbus_call(npath, 'org.kde.kdeconnect.device.notifications.notification.ticker')
            n_rep = qdbus_call(npath, 'org.kde.kdeconnect.device.notifications.notification.replyId')
            n_dis = qdbus_call(npath, 'org.kde.kdeconnect.device.notifications.notification.dismissable') == 'true'
            knotifs.append({'id': nid, 'appName': n_app, 'title': n_tit, 'text': n_txt, 'ticker': n_tck, 'replyId': n_rep, 'dismissable': n_dis})

        addrs = qdbus_call(f'/modules/kdeconnect/devices/{kid}', 'org.kde.kdeconnect.device.reachableAddresses').splitlines()
        kip = addrs[0].strip() if addrs else ''
        lvl = parse_int(qdbus_call(f'/modules/kdeconnect/devices/{kid}/battery', 'org.kde.kdeconnect.device.battery.charge'), -1)
        chg = qdbus_call(f'/modules/kdeconnect/devices/{kid}/battery', 'org.kde.kdeconnect.device.battery.isCharging') == 'true'
        ctype = qdbus_call(f'/modules/kdeconnect/devices/{kid}/connectivity_report', 'org.kde.kdeconnect.device.connectivity_report.cellularNetworkType')
        if ctype and ctype != 'Unknown':
            knet = ctype
        cstr = parse_int(qdbus_call(f'/modules/kdeconnect/devices/{kid}/connectivity_report', 'org.kde.kdeconnect.device.connectivity_report.cellularNetworkStrength'), -1)
        if cstr >= 4:
            ksig = 'Excellent'
        elif cstr == 3:
            ksig = 'Good'
        elif cstr == 2:
            ksig = 'Fair'
        elif cstr >= 0:
            ksig = 'Weak'

        mpath = f'/modules/kdeconnect/devices/{kid}/mprisremote'
        mplay = qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.isPlaying') == 'true'
        mtitle = qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.title')
        martist = qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.artist')
        malbum = qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.album')
        mart = qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.localAlbumArtUrl')
        if mart and mart.startswith('/'):
            mart = 'file://' + mart
        mplayer = qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.player')
        mplayers = [p.strip() for p in qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.playerList').splitlines() if p.strip()]
        mvol = parse_int(qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.volume'), -1)
        mlen = max(0, parse_int(qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.length'), 0))
        mpos = max(0, parse_int(qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.position'), 0))
        mseek = qdbus_call(mpath, 'org.kde.kdeconnect.device.mprisremote.canSeek') == 'true'

    def merge_media(target):
        if knet and knet != 'Wi-Fi':
            target['networkType'] = knet
        if ksig and ksig != 'Offline':
            target['signalQuality'] = ksig
        if mtitle or mplay or mplayer:
            adb_ps = target.get('adbPlayState', -1)
            effective_play = False if adb_ps in (0, 1, 2) else (True if adb_ps == 3 else mplay)
            target['mediaPlaying'] = effective_play
            target['mediaTitle'] = mtitle or target.get('mediaTitle', '')
            target['mediaArtist'] = martist or target.get('mediaArtist', '')
            target['mediaAlbum'] = malbum or target.get('mediaAlbum', '')
            target['mediaArtUrl'] = mart or target.get('mediaArtUrl', '')
            target['mediaPlayer'] = mplayer
            target['mediaPlayers'] = mplayers
            target['mediaLength'] = mlen
            target['mediaPosition'] = mpos
            target['mediaCanSeek'] = mseek
        if mvol >= 0:
            target['mediaVolume'] = mvol
        target['notifications'] = knotifs

    if kip and kip in adb_by_ip:
        m = adb_by_ip[kip]
        m['kdeId'] = kid
        if not m['name'] or m['name'] == m['serial']:
            m['name'] = kname
        if m['batteryLevel'] < 0 and lvl >= 0:
            m['batteryLevel'] = lvl
            m['isCharging'] = chg
        merge_media(m)
        # Also mirror KDE Connect metadata onto USB entry of the same phone
        for d in devices:
            if d is not m and not d['kdeId'] and d['name'].lower() == m['name'].lower():
                d['kdeId'] = kid
                if not d['ip']:
                    d['ip'] = kip
                merge_media(d)
    else:
        merged = False
        for d in devices:
            if not d['kdeId'] and d['name'].lower() == kname.lower():
                d['kdeId'] = kid
                if not d['ip']:
                    d['ip'] = kip
                merge_media(d)
                merged = True
                break
        if not merged:
            devices.append({
                'id': f'kde:{kid}', 'serial': '', 'kdeId': kid, 'ip': kip,
                'name': kname, 'online': online, 'batteryLevel': lvl,
                'isCharging': chg, 'networkType': knet if online else '—', 'signalQuality': ksig,
                'screenWidth': 1080, 'screenHeight': 2400,
                'incomingCall': False, 'incomingCallCaller': '',
                'mediaPlaying': mplay, 'mediaTitle': mtitle, 'mediaArtist': martist,
                'mediaAlbum': malbum, 'mediaArtUrl': mart, 'mediaPlayer': mplayer,
                'mediaPlayers': mplayers, 'mediaVolume': mvol, 'mediaLength': mlen,
                'mediaPosition': mpos, 'mediaCanSeek': mseek, 'notifications': knotifs
            })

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

print('JSON|' + json.dumps({'devices': devices, 'recent': recent}))

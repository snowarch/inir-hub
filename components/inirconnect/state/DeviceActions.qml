pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

QtObject {
    id: act

    required property var state

    property var actionProc: Process {
        id: actionProc
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim()
                if (line.length > 0)
                    act.state.statusMessage = line
            }
        }
        onExited: act.state.refresh()
    }

    property var qrProc: Process {
        id: qrProc
        command: ["python3", Plugins.path("inirconnect", "scripts/adb_qr_service.py")]
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim()
                if (line.startsWith("JSON:")) {
                    try {
                        const parsed = JSON.parse(line.slice(5))
                        act.state.qrStatus = parsed.status ?? "waiting"
                        act.state.qrMessage = parsed.message ?? ""
                        act.state.qrCode = parsed.password ?? ""
                        act.state.qrService = parsed.service ?? ""
                        if (parsed.qr_path)
                            act.state.qrImagePath = parsed.qr_path
                        act.state.qrUpdated = Date.now()
                        if (parsed.status === "connected") {
                            act.state.refresh()
                            Quickshell.execDetached([
                                "notify-send", "-a", "AndroidConnect",
                                Translation.tr("Wireless ADB connected"),
                                parsed.message ?? ""
                            ])
                        }
                    } catch (e) {}
                }
            }
        }
        onExited: {
            if (act.state.qrStatus !== "connected")
                act.state.qrStatus = "idle"
        }
    }

    property var mediaRefreshTimer: Timer {
        id: mediaRefreshTimer
        interval: 600
        repeat: false
        onTriggered: act.state.refresh()
    }

    function _runActionProc(cmd: var): void {
        actionProc.running = false
        actionProc.command = cmd
        actionProc.running = true
    }

    function runAdb(args: var): void {
        if (act.state.selectedSerial.length === 0) return
        Quickshell.execDetached(["adb", "-s", act.state.selectedSerial].concat(args))
    }

    function wakeAndUnlock(): void {
        if (act.state.selectedSerial.length > 0) {
            act.runAdb(["shell", "input keyevent KEYCODE_WAKEUP && wm dismiss-keyguard"])
            return
        }
        if (act.state.selectedKdeId.length > 0) {
            Quickshell.execDetached([
                "sh", "-c",
                'kdeconnect-cli -d "$1" --unlock >/dev/null 2>&1; kdeconnect-cli -d "$1" --ping-msg "AndroidConnect" >/dev/null 2>&1',
                "sh", act.state.selectedKdeId
            ])
            return
        }
        act.state.requireAdbOrGuide(Translation.tr("Wake and unlock"))
    }

    function sendKeyEvent(key: string): void {
        if (!act.state.requireAdbOrGuide(Translation.tr("Navigation bar"))) return
        act.runAdb(["shell", "input", "keyevent", key])
    }

    function takeScreenshot(): void {
        if (!act.state.requireAdbOrGuide(Translation.tr("Screenshot"))) return
        Quickshell.execDetached([
            "sh", "-c",
            'serial="$1"; ok_title="$2"; err_title="$3"; err_body="$4"; ' +
            'dir="${XDG_PICTURES_DIR:-$HOME/Pictures}"; mkdir -p "$dir"; ' +
            'out="$dir/android-$(date +%Y%m%d-%H%M%S).png"; ' +
            'if adb -s "$serial" exec-out screencap -p > "$out" && [ -s "$out" ]; then ' +
            '  wl-copy < "$out" 2>/dev/null || true; ' +
            '  notify-send -a "AndroidConnect" "$ok_title" "$out"; ' +
            'else ' +
            '  rm -f "$out"; notify-send -a "AndroidConnect" "$err_title" "$err_body"; ' +
            'fi',
            "sh", act.state.selectedSerial, Translation.tr("Screenshot saved and copied"),
            Translation.tr("Screenshot failed"), Translation.tr("Check ADB connection")
        ])
    }

    function toggleRecording(): void {
        if (!act.state.requireAdbOrGuide(Translation.tr("Record screen"))) return
        if (!act.state.recording) {
            act.state.recording = true
            Quickshell.execDetached([
                "sh", "-c",
                'notify-send -a "AndroidConnect" "$2" "$3"; adb -s "$1" shell screenrecord /sdcard/inir_rec.mp4',
                "sh", act.state.selectedSerial, Translation.tr("Recording screen"), Translation.tr("Press Stop when finished")
            ])
        } else {
            act.state.recording = false
            Quickshell.execDetached([
                "sh", "-c",
                'serial="$1"; saved_title="$2"; adb -s "$serial" shell pkill -INT screenrecord; sleep 1; ' +
                'dir="${XDG_VIDEOS_DIR:-$HOME/Videos}"; mkdir -p "$dir"; out="$dir/android-$(date +%Y%m%d-%H%M%S).mp4"; ' +
                'if adb -s "$serial" pull /sdcard/inir_rec.mp4 "$out" >/dev/null 2>&1; then adb -s "$serial" shell rm -f /sdcard/inir_rec.mp4; notify-send -a "AndroidConnect" "$saved_title" "$out"; fi',
                "sh", act.state.selectedSerial, Translation.tr("Recording saved")
            ])
        }
    }

    function toggleKeepAwake(): void {
        if (!act.state.requireAdbOrGuide(Translation.tr("Keep awake"))) return
        act.state.keepAwake = !act.state.keepAwake
        act.runAdb(["shell", "svc", "power", "stayon", act.state.keepAwake ? "true" : "false"])
        Quickshell.execDetached([
            "notify-send", "-a", "AndroidConnect",
            act.state.keepAwake ? Translation.tr("Keep awake: Enabled") : Translation.tr("Keep awake: Disabled"),
            act.state.deviceName
        ])
    }

    function findPhone(): void {
        Quickshell.execDetached([
            "sh", "-c",
            'id="$1"; serial="$2"; dev="$3"; ring_title="$4"; ring_body="$5"; ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ]; then ' +
            '  kdeconnect-cli -d "$id" --ring; notify-send -a "AndroidConnect" "$ring_title" "$dev"; ' +
            'elif [ -n "$serial" ]; then ' +
            '  adb -s "$serial" shell cmd notification post -S bigtext -t "AndroidConnect" "ring" "$ring_body" >/dev/null 2>&1; ' +
            'fi',
            "sh", act.state.selectedKdeId, act.state.selectedSerial, act.state.deviceName,
            Translation.tr("Ringing phone"), Translation.tr("Here is your phone!")
        ])
    }

    function browseFiles(): void {
        if (!act.state.windowed && !act.state.pinned)
            act.state.open = false
        Quickshell.execDetached([
            "sh", "-c",
            'id="$1"; mount_err="$2"; mount_hint="$3"; no_kde="$4"; no_kde_hint="$5"; ' +
            'qdb=$(command -v qdbus6 || command -v qdbus || true); [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ]; then ' +
            '  [ -n "$qdb" ] && "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/sftp" org.kde.kdeconnect.device.sftp.mountAndWait >/dev/null 2>&1 || kdeconnect-cli -d "$id" --mount >/dev/null 2>&1; ' +
            '  mp="/run/user/$(id -u)/$id/storage/emulated/0"; [ ! -d "$mp" ] && mp="/run/user/$(id -u)/$id"; ' +
            '  if [ -d "$mp" ]; then exec xdg-open "$mp"; else notify-send -a "AndroidConnect" "$mount_err" "$mount_hint"; fi; ' +
            'else notify-send -a "AndroidConnect" "$no_kde" "$no_kde_hint"; fi',
            "sh", act.state.selectedKdeId, Translation.tr("Could not mount storage"),
            Translation.tr("Enable filesystem permission in KDE Connect on your phone"),
            Translation.tr("No KDE Connect connection"), Translation.tr("Pair your phone with KDE Connect to browse its folders")
        ])
    }

    function shareFileDialog(): void {
        if (!act.state.windowed && !act.state.pinned)
            act.state.open = false
        Quickshell.execDetached([
            "sh", "-c",
            'id="$1"; serial="$2"; dev="$3"; dlg_title="$4"; sent_title="$5"; sent_body="$6"; err_title="$7"; err_body="$8"; ' +
            'files=$(kdialog --title "$dlg_title" --multiple --separate-output --getopenfilename "$HOME" 2>/dev/null); [ -z "$files" ] && exit 0; ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); count=0; IFS="\n"; ' +
            'for f in $files; do [ -e "$f" ] || continue; ' +
            '  if [ -n "$id" ]; then kdeconnect-cli -d "$id" --share "$f" && count=$((count + 1)); ' +
            '  elif [ -n "$serial" ]; then adb -s "$serial" push "$f" /sdcard/Download/ >/dev/null 2>&1 && count=$((count + 1)); fi; ' +
            'done; ' +
            'if [ "$count" -gt 0 ]; then notify-send -a "AndroidConnect" "$sent_title" "$count $sent_body $dev"; ' +
            'else notify-send -a "AndroidConnect" "$err_title" "$err_body"; fi',
            "sh", act.state.selectedKdeId, act.state.selectedSerial, act.state.deviceName,
            Translation.tr("Send file to %1").arg(act.state.deviceName), Translation.tr("File sent"),
            Translation.tr("file(s) sent to"), Translation.tr("Send failed"), Translation.tr("No device connected")
        ])
    }

    function sendFilePath(filePath: string): void {
        if (filePath.length === 0) return
        Quickshell.execDetached([
            "sh", "-c",
            'f="$1"; id="$2"; serial="$3"; dev="$4"; sent_title="$5"; adb_title="$6"; no_conn="$7"; no_conn_body="$8"; ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ]; then kdeconnect-cli -d "$id" --share "$f" && notify-send -a "AndroidConnect" "$sent_title" "$(basename "$f") -> $dev"; ' +
            'elif [ -n "$serial" ]; then adb -s "$serial" push "$f" /sdcard/Download/ >/dev/null 2>&1 && notify-send -a "AndroidConnect" "$adb_title" "$(basename "$f") -> /sdcard/Download/"; ' +
            'else notify-send -a "AndroidConnect" "$no_conn" "$no_conn_body"; fi',
            "sh", filePath, act.state.selectedKdeId, act.state.selectedSerial, act.state.deviceName,
            Translation.tr("File sent"), Translation.tr("File sent via ADB"),
            Translation.tr("Not connected"), Translation.tr("Connect your phone first")
        ])
    }

    function sendTextOrPath(val: string): void {
        if (val.length === 0) return
        Quickshell.execDetached([
            "sh", "-c",
            'v="$1"; id="$2"; serial="$3"; dev="$4"; file_title="$5"; text_title="$6"; adb_text_title="$7"; ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -e "$v" ]; then ' +
            '  if [ -n "$id" ]; then kdeconnect-cli -d "$id" --share "$v" && notify-send -a "AndroidConnect" "$file_title" "$(basename "$v") -> $dev"; ' +
            '  elif [ -n "$serial" ]; then adb -s "$serial" push "$v" /sdcard/Download/ >/dev/null 2>&1 && notify-send -a "AndroidConnect" "$file_title" "$(basename "$v") -> /sdcard/Download/"; fi; ' +
            'else ' +
            '  if [ -n "$id" ]; then kdeconnect-cli -d "$id" --share-text "$v" && notify-send -a "AndroidConnect" "$text_title" "$dev"; ' +
            '  elif [ -n "$serial" ]; then escaped=$(printf "%s" "$v" | sed "s/ /%s/g"); adb -s "$serial" shell input text "$escaped" >/dev/null 2>&1 && notify-send -a "AndroidConnect" "$adb_text_title" "$dev"; fi; ' +
            'fi',
            "sh", val, act.state.selectedKdeId, act.state.selectedSerial, act.state.deviceName,
            Translation.tr("File sent"), Translation.tr("Text/URL sent"), Translation.tr("Text sent via ADB")
        ])
    }

    function pingDevice(customMsg: string): void {
        const msg = (customMsg && customMsg.length > 0) ? customMsg : Translation.tr("Hello from AndroidConnect!")
        Quickshell.execDetached([
            "sh", "-c",
            'msg="$1"; id="$2"; serial="$3"; sent_title="$4"; adb_title="$5"; no_conn="$6"; no_conn_body="$7"; ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ]; then kdeconnect-cli -d "$id" --ping-msg "$msg"; notify-send -a "AndroidConnect" "$sent_title" "$msg"; ' +
            'elif [ -n "$serial" ]; then adb -s "$serial" shell cmd notification post -S bigtext -t "AndroidConnect" "ping" "$msg" >/dev/null 2>&1; notify-send -a "AndroidConnect" "$adb_title" "$msg"; ' +
            'else notify-send -a "AndroidConnect" "$no_conn" "$no_conn_body"; fi',
            "sh", msg, act.state.selectedKdeId, act.state.selectedSerial,
            Translation.tr("Notification sent to phone"), Translation.tr("Notification sent via ADB"),
            Translation.tr("Not connected"), Translation.tr("Connect your phone first")
        ])
    }

    function dismissNotification(publicId: string): void {
        if (!publicId || publicId.length === 0) return
        Quickshell.execDetached([
            "sh", "-c",
            'pub="$1"; id="$2"; qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ]; then ' +
            '  if [ -n "$qdb" ]; then "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications/$pub" org.kde.kdeconnect.device.notifications.notification.dismiss >/dev/null 2>&1; ' +
            '  elif command -v busctl >/dev/null 2>&1; then busctl --user call org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications/$pub" org.kde.kdeconnect.device.notifications.notification dismiss >/dev/null 2>&1; fi; ' +
            'fi',
            "sh", publicId, act.state.selectedKdeId
        ])
        Qt.callLater(act.state.refresh)
    }

    function replyNotification(publicId: string, replyId: string, message: string): void {
        const msg = String(message ?? "").trim()
        if (msg.length === 0) return
        Quickshell.execDetached([
            "sh", "-c",
            'pub="$1"; rep="$2"; msg="$3"; id="$4"; sent_title="$5"; ' +
            'qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ] && [ -n "$qdb" ]; then ' +
            '  if [ -n "$pub" ]; then ' +
            '    "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications/$pub" org.kde.kdeconnect.device.notifications.notification.sendReply "$msg" >/dev/null 2>&1 || ' +
            '    ([ -n "$rep" ] && "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications" org.kde.kdeconnect.device.notifications.sendReply "$rep" "$msg" >/dev/null 2>&1); ' +
            '  elif [ -n "$rep" ]; then ' +
            '    "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications" org.kde.kdeconnect.device.notifications.sendReply "$rep" "$msg" >/dev/null 2>&1; ' +
            '  fi; ' +
            '  notify-send -a "AndroidConnect" "$sent_title" "$msg"; ' +
            'elif [ -n "$id" ] && command -v busctl >/dev/null 2>&1; then ' +
            '  if [ -n "$pub" ]; then ' +
            '    busctl --user call org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications/$pub" org.kde.kdeconnect.device.notifications.notification sendReply s "$msg" >/dev/null 2>&1 || ' +
            '    ([ -n "$rep" ] && busctl --user call org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications" org.kde.kdeconnect.device.notifications sendReply ss "$rep" "$msg" >/dev/null 2>&1); ' +
            '  elif [ -n "$rep" ]; then ' +
            '    busctl --user call org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications" org.kde.kdeconnect.device.notifications sendReply ss "$rep" "$msg" >/dev/null 2>&1; ' +
            '  fi; ' +
            '  notify-send -a "AndroidConnect" "$sent_title" "$msg"; ' +
            'fi',
            "sh", String(publicId ?? ""), String(replyId ?? ""), msg, act.state.selectedKdeId, Translation.tr("Reply sent")
        ])
        Qt.callLater(act.state.refresh)
    }

    function openSmsApp(): void {
        if (!act.state.windowed && !act.state.pinned)
            act.state.open = false
        Quickshell.execDetached([
            "sh", "-c",
            'id="$1"; err_title="$2"; err_body="$3"; qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ] && [ -n "$qdb" ]; then ' +
            '  "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/sms" org.kde.kdeconnect.device.sms.launchApp >/dev/null 2>&1 && exit 0; ' +
            'fi; ' +
            'if command -v kdeconnect-sms >/dev/null 2>&1; then exec kdeconnect-sms; ' +
            'else notify-send -a "AndroidConnect" "$err_title" "$err_body"; fi',
            "sh", act.state.selectedKdeId, Translation.tr("SMS unavailable"), Translation.tr("Install kdeconnect-sms to view messages")
        ])
    }

    function sendRemoteText(text: string, submitEnter: bool): void {
        const val = String(text ?? "")
        if (val.length === 0 && !submitEnter) return
        Quickshell.execDetached([
            "sh", "-c",
            'txt="$1"; ent="$2"; id="$3"; serial="$4"; qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); sent=0; ' +
            'if [ -n "$id" ] && [ -n "$qdb" ]; then ' +
            '  remote=$("$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.remoteState 2>/dev/null || echo false); ' +
            '  if [ "$remote" = "true" ]; then ' +
            '    [ -n "$txt" ] && "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.sendKeyPress "$txt" >/dev/null 2>&1; ' +
            '    [ "$ent" = "1" ] && "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.sendKeyPress "" 12 >/dev/null 2>&1; ' +
            '    sent=1; ' +
            '  fi; ' +
            'fi; ' +
            'if [ "$sent" = "0" ] && [ -n "$serial" ]; then ' +
            '  if [ -n "$txt" ]; then escaped=$(printf "%s" "$txt" | sed "s/ /%s/g"); adb -s "$serial" shell input text "$escaped" >/dev/null 2>&1; fi; ' +
            '  [ "$ent" = "1" ] && adb -s "$serial" shell input keyevent KEYCODE_ENTER >/dev/null 2>&1; ' +
            'fi',
            "sh", val, submitEnter ? "1" : "0", act.state.selectedKdeId, act.state.selectedSerial
        ])
    }

    function sendRemoteBackspace(): void {
        Quickshell.execDetached([
            "sh", "-c",
            'id="$1"; serial="$2"; qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ] && [ -n "$qdb" ]; then ' +
            '  remote=$("$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.remoteState 2>/dev/null || echo false); ' +
            '  if [ "$remote" = "true" ]; then "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.sendKeyPress "" 1 >/dev/null 2>&1; exit 0; fi; ' +
            'fi; ' +
            '[ -n "$serial" ] && adb -s "$serial" shell input keyevent KEYCODE_DEL >/dev/null 2>&1',
            "sh", act.state.selectedKdeId, act.state.selectedSerial
        ])
    }

    function muteIncomingCall(): void {
        act.state.incomingCall = false
        if (act.state.selectedSerial.length > 0) {
            act.runAdb(["shell", "input", "keyevent", "KEYCODE_VOLUME_DOWN"])
            Quickshell.execDetached(["notify-send", "-a", "AndroidConnect", Translation.tr("Call muted"), act.state.deviceName])
        } else {
            Quickshell.execDetached(["notify-send", "-a", "AndroidConnect", Translation.tr("Mute call"), Translation.tr("Connect ADB to silence ringer")])
        }
    }

    function endIncomingCall(): void {
        act.state.incomingCall = false
        if (act.state.selectedSerial.length > 0)
            act.runAdb(["shell", "input", "keyevent", "KEYCODE_ENDCALL"])
    }

    function openKdeConnectApp(): void {
        if (!act.state.windowed && !act.state.pinned)
            act.state.open = false
        Quickshell.execDetached([
            "sh", "-c",
            'if command -v kdeconnect-app >/dev/null 2>&1; then exec kdeconnect-app; ' +
            'elif command -v kdeconnect-settings >/dev/null 2>&1; then exec kdeconnect-settings; ' +
            'else notify-send -a "AndroidConnect" "KDE Connect" "$1"; fi',
            "sh", Translation.tr("kdeconnect-app not found")
        ])
    }

    function sendClipboard(): void {
        Quickshell.execDetached([
            "sh", "-c",
            'id="$1"; serial="$2"; dev="$3"; empty_t="$4"; empty_b="$5"; ok_t="$6"; err_t="$7"; err_b="$8"; adb_t="$9"; no_t="${10}"; no_b="${11}"; ' +
            'clip=$(wl-paste -n 2>/dev/null); ' +
            'if [ -z "$clip" ]; then notify-send -a "AndroidConnect" "$empty_t" "$empty_b"; exit 0; fi; ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ]; then ' +
            '  if kdeconnect-cli -d "$id" --send-clipboard >/dev/null 2>&1 || kdeconnect-cli -d "$id" --share-text "$clip" >/dev/null 2>&1; then ' +
            '    notify-send -a "AndroidConnect" "$ok_t" "$dev"; ' +
            '  else notify-send -a "AndroidConnect" "$err_t" "$err_b"; fi; ' +
            'elif [ -n "$serial" ]; then ' +
            '  escaped=$(printf "%s" "$clip" | sed "s/ /%s/g"); ' +
            '  adb -s "$serial" shell input text "$escaped" >/dev/null 2>&1; ' +
            '  notify-send -a "AndroidConnect" "$adb_t" "$dev"; ' +
            'else notify-send -a "AndroidConnect" "$no_t" "$no_b"; fi',
            "sh", act.state.selectedKdeId, act.state.selectedSerial, act.state.deviceName,
            Translation.tr("Clipboard is empty"), Translation.tr("Copy text or a link first"),
            Translation.tr("Clipboard sent"), Translation.tr("Clipboard send failed"),
            Translation.tr("Check KDE Connect"), Translation.tr("Text sent via ADB"),
            Translation.tr("Not connected"), Translation.tr("Connect your phone first")
        ])
    }

    function mediaAction(cmd: string): void {
        if (cmd === "playpause") {
            act.state.mediaPlaying = !act.state.mediaPlaying
            act.state._mediaPlayHoldUntil = Date.now() + 900
        }
        Quickshell.execDetached([
            "sh", "-c",
            'cmd="$1"; id="$2"; serial="$3"; qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ] && [ -n "$qdb" ]; then ' +
            '  case "$cmd" in ' +
            '    playpause) "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.sendAction "PlayPause" >/dev/null 2>&1 ;; ' +
            '    next) "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.sendAction "Next" >/dev/null 2>&1 ;; ' +
            '    prev) "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.sendAction "Previous" >/dev/null 2>&1 ;; ' +
            '    volup) cur=$("$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.volume 2>/dev/null || echo 50); nxt=$((cur + 10)); [ "$nxt" -gt 100 ] && nxt=100; "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote volume "$nxt" >/dev/null 2>&1 ;; ' +
            '    voldown) cur=$("$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.volume 2>/dev/null || echo 50); nxt=$((cur - 10)); [ "$nxt" -lt 0 ] && nxt=0; "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote volume "$nxt" >/dev/null 2>&1 ;; ' +
            '  esac; ' +
            'fi; ' +
            'if [ -n "$serial" ]; then ' +
            '  case "$cmd" in ' +
            '    playpause) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_MEDIA_PLAY_PAUSE >/dev/null 2>&1 ;; ' +
            '    next) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_MEDIA_NEXT >/dev/null 2>&1 ;; ' +
            '    prev) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_MEDIA_PREVIOUS >/dev/null 2>&1 ;; ' +
            '    volup) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_VOLUME_UP >/dev/null 2>&1 ;; ' +
            '    voldown) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_VOLUME_DOWN >/dev/null 2>&1 ;; ' +
            '  esac; ' +
            'fi',
            "sh", cmd, act.state.selectedKdeId, act.state.selectedSerial
        ])
        mediaRefreshTimer.restart()
    }

    function setMediaVolume(pct: int): void {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)))
        act.state.mediaVolume = clamped
        if (clamped > 0) act.state._lastNonZeroVolume = clamped
        Quickshell.execDetached([
            "sh", "-c",
            'vol="$1"; id="$2"; serial="$3"; qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ] && [ -n "$qdb" ]; then ' +
            '  "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote volume "$vol" >/dev/null 2>&1; ' +
            'elif [ -n "$serial" ]; then ' +
            '  range=$(adb -s "$serial" shell cmd media_session volume --stream 3 --get 2>/dev/null | tr "[]" "  " | awk -F".." "NF>=2 {print int($2)}"); ' +
            '  [ -z "$range" ] && range=15; step=$(( (vol * range + 50) / 100 )); ' +
            '  adb -s "$serial" shell cmd media_session volume --stream 3 --set "$step" >/dev/null 2>&1; ' +
            'fi',
            "sh", String(clamped), act.state.selectedKdeId, act.state.selectedSerial
        ])
    }

    function toggleMediaMute(): void {
        if (act.state.mediaVolume > 0) {
            act.state._lastNonZeroVolume = act.state.mediaVolume
            act.setMediaVolume(0)
        } else {
            act.setMediaVolume(act.state._lastNonZeroVolume > 0 ? act.state._lastNonZeroVolume : 50)
        }
    }

    function seekMedia(ms: int): void {
        const clamped = Math.max(0, act.state.mediaLength > 0 ? Math.min(act.state.mediaLength, Math.round(ms)) : Math.round(ms))
        act.state.mediaPosition = clamped
        Quickshell.execDetached([
            "sh", "-c",
            'pos="$1"; id="$2"; qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ] && [ -n "$qdb" ]; then ' +
            '  "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote position "$pos" >/dev/null 2>&1; ' +
            'fi',
            "sh", String(clamped), act.state.selectedKdeId
        ])
    }

    function selectMediaPlayer(playerName: string): void {
        if (!playerName || playerName.length === 0) return
        act.state.mediaPlayer = playerName
        Quickshell.execDetached([
            "sh", "-c",
            'pl="$1"; id="$2"; qdb=$(command -v qdbus6 || command -v qdbus || true); ' +
            '[ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); ' +
            'if [ -n "$id" ] && [ -n "$qdb" ]; then ' +
            '  "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote player "$pl" >/dev/null 2>&1; ' +
            'fi',
            "sh", playerName, act.state.selectedKdeId
        ])
        Qt.callLater(act.state.refresh)
    }

    function startQrPairing(): void {
        qrProc.running = false
        act.state.qrStatus = "starting"
        act.state.qrMessage = Translation.tr("Generating QR code...")
        qrProc.running = true
    }

    function stopQrPairing(): void {
        qrProc.running = false
        act.state.qrStatus = "idle"
        act.state.qrMessage = ""
    }

    function pairAndConnect(ip: string, pairPort: string, code: string, connectPort: string): void {
        if (ip.length === 0 || pairPort.length === 0 || code.length === 0) {
            act.state.statusMessage = Translation.tr("Missing pairing data (IP, port or code)")
            return
        }
        const cPort = connectPort.length > 0 ? connectPort : pairPort
        act.state.statusMessage = Translation.tr("Pairing with %1:%2...").arg(ip).arg(pairPort)
        act._runActionProc([
            "sh", "-c",
            'out=$(adb pair "$1:$2" "$3" 2>&1); printf "%s\\n" "$out"; ' +
            'if printf "%s\\n" "$out" | grep -qi "success"; then ' +
            '  printf "%s\\n" "$5"; adb connect "$1:$4" 2>&1; ' +
            'fi',
            "sh", ip, pairPort, code, cPort, Translation.tr("Connecting to %1:%2...").arg(ip).arg(cPort)
        ])
    }

    function enableUsbTcpip(): void {
        act.state.statusMessage = Translation.tr("Switching ADB from USB to Wi-Fi (port 5555)...")
        const ip = act.state.deviceIp.length > 0 ? act.state.deviceIp : ""
        act._runActionProc([
            "sh", "-c",
            'adb tcpip 5555 2>&1; sleep 1; if [ -n "$1" ]; then adb connect "$1:5555" 2>&1; fi',
            "sh", ip
        ])
    }

    function pairWireless(hostPort: string, code: string): void {
        if (hostPort.length === 0 || code.length === 0) return
        act.state.statusMessage = Translation.tr("Pairing with %1...").arg(hostPort)
        act._runActionProc(["adb", "pair", hostPort, code])
    }

    function connectWireless(hostPort: string): void {
        if (hostPort.length === 0) return
        act.state.statusMessage = Translation.tr("Connecting to %1...").arg(hostPort)
        act._runActionProc(["adb", "connect", hostPort])
    }
}

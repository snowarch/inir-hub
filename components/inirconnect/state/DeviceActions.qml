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
                        act.state.qrUpdated = Date.now()
                        if (parsed.status === "connected") {
                            act.state.refresh()
                            Quickshell.execDetached([
                                "notify-send", "-a", "AndroidConnect",
                                "ADB Inalámbrico Conectado",
                                parsed.message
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

    function runAdb(args: var): void {
        if (act.state.selectedSerial.length === 0) return
        actionProc.command = ["adb", "-s", act.state.selectedSerial].concat(args)
        actionProc.running = true
    }

    function wakeAndUnlock(): void {
        if (act.state.selectedSerial.length > 0) {
            act.runAdb(["shell", "input keyevent KEYCODE_WAKEUP && wm dismiss-keyguard"])
            return
        }
        if (act.state.selectedKdeId.length > 0) {
            Quickshell.execDetached([
                "sh", "-c",
                `kdeconnect-cli -d "${act.state.selectedKdeId}" --unlock >/dev/null 2>&1; kdeconnect-cli -d "${act.state.selectedKdeId}" --ping-msg "AndroidConnect" >/dev/null 2>&1`
            ])
            return
        }
        act.state.requireAdbOrGuide("Desbloquear pantalla")
    }

    function sendKeyEvent(key: string): void {
        if (!act.state.requireAdbOrGuide("Botones de navegación")) return
        act.runAdb(["shell", "input", "keyevent", key])
    }

    function takeScreenshot(): void {
        if (!act.state.requireAdbOrGuide("Captura de pantalla")) return
        Quickshell.execDetached([
            "sh", "-c",
            `dir="\${XDG_PICTURES_DIR:-$HOME/Pictures}"; mkdir -p "$dir"; out="$dir/android-$(date +%Y%m%d-%H%M%S).png"; if adb -s "${act.state.selectedSerial}" exec-out screencap -p > "$out" && [ -s "$out" ]; then wl-copy < "$out" 2>/dev/null || true; notify-send -a "AndroidConnect" "Captura guardada y copiada" "$out"; else rm -f "$out"; notify-send -a "AndroidConnect" "Error al capturar pantalla" "Verifica la conexión ADB"; fi`
        ])
    }

    function toggleRecording(): void {
        if (!act.state.requireAdbOrGuide("Grabar pantalla")) return
        if (!act.state.recording) {
            act.state.recording = true
            Quickshell.execDetached([
                "sh", "-c",
                `notify-send -a "AndroidConnect" "Grabando pantalla" "Pulsa Detener cuando termines"; adb -s "${act.state.selectedSerial}" shell screenrecord /sdcard/inir_rec.mp4`
            ])
        } else {
            act.state.recording = false
            Quickshell.execDetached([
                "sh", "-c",
                `adb -s "${act.state.selectedSerial}" shell pkill -INT screenrecord; sleep 1; dir="\${XDG_VIDEOS_DIR:-$HOME/Videos}"; mkdir -p "$dir"; out="$dir/android-$(date +%Y%m%d-%H%M%S).mp4"; if adb -s "${act.state.selectedSerial}" pull /sdcard/inir_rec.mp4 "$out" >/dev/null 2>&1; then adb -s "${act.state.selectedSerial}" shell rm -f /sdcard/inir_rec.mp4; notify-send -a "AndroidConnect" "Grabación guardada" "$out"; fi`
            ])
        }
    }

    function toggleKeepAwake(): void {
        if (!act.state.requireAdbOrGuide("Mantener activo")) return
        act.state.keepAwake = !act.state.keepAwake
        act.runAdb(["shell", "svc", "power", "stayon", act.state.keepAwake ? "true" : "false"])
        Quickshell.execDetached([
            "notify-send", "-a", "AndroidConnect",
            act.state.keepAwake ? "Mantener activo: Activado" : "Mantener activo: Desactivado",
            act.state.deviceName
        ])
    }

    function findPhone(): void {
        Quickshell.execDetached([
            "sh", "-c",
            `id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); if [ -n "$id" ]; then kdeconnect-cli -d "$id" --ring; notify-send -a "AndroidConnect" "Haciendo sonar teléfono" "${act.state.deviceName}"; elif [ -n "${act.state.selectedSerial}" ]; then adb -s "${act.state.selectedSerial}" shell cmd notification post -S bigtext -t "AndroidConnect" "ring" "¡Aquí está tu teléfono!" >/dev/null 2>&1; fi`
        ])
    }

    function browseFiles(): void {
        if (!act.state.windowed && !act.state.pinned)
            act.state.open = false
        Quickshell.execDetached([
            "sh", "-c",
            `qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); if [ -n "$id" ]; then [ -n "$qdb" ] && "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/sftp" org.kde.kdeconnect.device.sftp.mountAndWait >/dev/null 2>&1 || kdeconnect-cli -d "$id" --mount >/dev/null 2>&1; mp="/run/user/$(id -u)/$id/storage/emulated/0"; [ ! -d "$mp" ] && mp="/run/user/$(id -u)/$id"; if [ -d "$mp" ]; then exec xdg-open "$mp"; else notify-send -a "AndroidConnect" "No se pudo montar el almacenamiento" "Activa el permiso de Archivos en la app KDE Connect de tu teléfono"; fi; else notify-send -a "AndroidConnect" "Sin conexión KDE Connect" "Vincula tu teléfono con KDE Connect para explorar sus carpetas"; fi`
        ])
    }

    function shareFileDialog(): void {
        if (!act.state.windowed && !act.state.pinned)
            act.state.open = false
        Quickshell.execDetached([
            "sh", "-c",
            `files=$(kdialog --title "Enviar archivo a ${act.state.deviceName}" --multiple --separate-output --getopenfilename "$HOME" 2>/dev/null); [ -z "$files" ] && exit 0; id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); serial="${act.state.selectedSerial}"; count=0; IFS='
'; for f in $files; do [ -e "$f" ] || continue; if [ -n "$id" ]; then kdeconnect-cli -d "$id" --share "$f"; count=$((count + 1)); elif [ -n "$serial" ]; then adb -s "$serial" push "$f" /sdcard/Download/ >/dev/null 2>&1 && count=$((count + 1)); fi; done; if [ "$count" -gt 0 ]; then notify-send -a "AndroidConnect" "Archivo enviado" "Se enviaron $count archivo(s) a ${act.state.deviceName}"; else notify-send -a "AndroidConnect" "Error al enviar" "No hay dispositivo conectado"; fi`
        ])
    }

    function sendFilePath(filePath: string): void {
        if (filePath.length === 0) return
        Quickshell.execDetached([
            "sh", "-c",
            `f="$1"; id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); serial="${act.state.selectedSerial}"; if [ -n "$id" ]; then kdeconnect-cli -d "$id" --share "$f" && notify-send -a "AndroidConnect" "Archivo enviado" "$(basename "$f") enviado a ${act.state.deviceName}"; elif [ -n "$serial" ]; then adb -s "$serial" push "$f" /sdcard/Download/ >/dev/null 2>&1 && notify-send -a "AndroidConnect" "Archivo enviado por ADB" "$(basename "$f") guardado en /sdcard/Download/"; else notify-send -a "AndroidConnect" "Sin conexión" "Conecta tu teléfono primero"; fi`,
            "sh", filePath
        ])
    }

    function sendTextOrPath(val: string): void {
        if (val.length === 0) return
        Quickshell.execDetached([
            "sh", "-c",
            `v="$1"; id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); serial="${act.state.selectedSerial}"; if [ -e "$v" ]; then if [ -n "$id" ]; then kdeconnect-cli -d "$id" --share "$v" && notify-send -a "AndroidConnect" "Archivo enviado" "$(basename "$v") enviado a ${act.state.deviceName}"; elif [ -n "$serial" ]; then adb -s "$serial" push "$v" /sdcard/Download/ >/dev/null 2>&1 && notify-send -a "AndroidConnect" "Archivo enviado" "$(basename "$v") en /sdcard/Download/"; fi; else if [ -n "$id" ]; then kdeconnect-cli -d "$id" --share-text "$v" && notify-send -a "AndroidConnect" "Texto/URL enviado" "Enviado a ${act.state.deviceName}"; elif [ -n "$serial" ]; then escaped=$(printf '%s' "$v" | sed 's/ /%s/g'); adb -s "$serial" shell input text "$escaped" >/dev/null 2>&1 && notify-send -a "AndroidConnect" "Texto enviado por ADB" "${act.state.deviceName}"; fi; fi`,
            "sh", val
        ])
    }

    function pingDevice(customMsg: string): void {
        const msg = (customMsg && customMsg.length > 0) ? customMsg : "¡Hola desde AndroidConnect!"
        Quickshell.execDetached([
            "sh", "-c",
            `id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1);
            if [ -n "$id" ]; then
                kdeconnect-cli -d "$id" --ping-msg "$1"
                notify-send -a "AndroidConnect" "Notificación enviada al teléfono" "$1"
            elif [ -n "${act.state.selectedSerial}" ]; then
                adb -s "${act.state.selectedSerial}" shell cmd notification post -S bigtext -t "AndroidConnect" "ping" "$1" >/dev/null 2>&1
                notify-send -a "AndroidConnect" "Notificación enviada por ADB" "$1"
            else
                notify-send -a "AndroidConnect" "Sin conexión" "Conecta tu teléfono primero"
            fi`,
            "sh", msg
        ])
    }

    function dismissNotification(publicId: string): void {
        if (!publicId || publicId.length === 0) return
        Quickshell.execDetached([
            "sh", "-c",
            `qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1);
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications/$1" org.kde.kdeconnect.device.notifications.notification.dismiss >/dev/null 2>&1
            fi`,
            "sh", publicId
        ])
        Qt.callLater(act.state.refresh)
    }

    function replyNotification(publicId: string, replyId: string, message: string): void {
        const msg = String(message ?? "").trim()
        if (msg.length === 0) return
        Quickshell.execDetached([
            "sh", "-c",
            `pub="$1"; rep="$2"; msg="$3"; qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1);
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                if [ -n "$pub" ]; then
                    "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications/$pub" org.kde.kdeconnect.device.notifications.notification.sendReply "$msg" >/dev/null 2>&1 || \
                    ([ -n "$rep" ] && "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications" org.kde.kdeconnect.device.notifications.sendReply "$rep" "$msg" >/dev/null 2>&1)
                elif [ -n "$rep" ]; then
                    "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/notifications" org.kde.kdeconnect.device.notifications.sendReply "$rep" "$msg" >/dev/null 2>&1
                fi
                notify-send -a "AndroidConnect" "Respuesta enviada" "$msg"
            fi`,
            "sh", String(publicId ?? ""), String(replyId ?? ""), msg
        ])
        Qt.callLater(act.state.refresh)
    }

    function openSmsApp(): void {
        if (!act.state.windowed && !act.state.pinned)
            act.state.open = false
        Quickshell.execDetached([
            "sh", "-c",
            `qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1);
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/sms" org.kde.kdeconnect.device.sms.launchApp >/dev/null 2>&1 && exit 0
            fi
            if command -v kdeconnect-sms >/dev/null 2>&1; then
                exec kdeconnect-sms
            else
                notify-send -a "AndroidConnect" "SMS no disponible" "Instala kdeconnect-sms para ver tus mensajes"
            fi`
        ])
    }

    function sendRemoteText(text: string, submitEnter: bool): void {
        const val = String(text ?? "")
        if (val.length === 0 && !submitEnter) return
        Quickshell.execDetached([
            "sh", "-c",
            `txt="$1"; ent="$2"; qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); serial="${act.state.selectedSerial}";
            sent=0
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                remote=$("$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.remoteState 2>/dev/null || echo false)
                if [ "$remote" = "true" ]; then
                    [ -n "$txt" ] && "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.sendKeyPress "$txt" >/dev/null 2>&1
                    [ "$ent" = "1" ] && "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.sendKeyPress "" 12 >/dev/null 2>&1
                    sent=1
                fi
            fi
            if [ "$sent" = "0" ] && [ -n "$serial" ]; then
                if [ -n "$txt" ]; then
                    escaped=$(printf '%s' "$txt" | sed 's/ /%s/g')
                    adb -s "$serial" shell input text "$escaped" >/dev/null 2>&1
                fi
                [ "$ent" = "1" ] && adb -s "$serial" shell input keyevent KEYCODE_ENTER >/dev/null 2>&1
            fi`,
            "sh", val, submitEnter ? "1" : "0"
        ])
    }

    function sendRemoteBackspace(): void {
        Quickshell.execDetached([
            "sh", "-c",
            `qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); serial="${act.state.selectedSerial}";
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                remote=$("$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.remoteState 2>/dev/null || echo false)
                if [ "$remote" = "true" ]; then
                    "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/remotekeyboard" org.kde.kdeconnect.device.remotekeyboard.sendKeyPress "" 1 >/dev/null 2>&1
                    exit 0
                fi
            fi
            [ -n "$serial" ] && adb -s "$serial" shell input keyevent KEYCODE_DEL >/dev/null 2>&1`
        ])
    }

    function muteIncomingCall(): void {
        act.state.incomingCall = false
        Quickshell.execDetached([
            "sh", "-c",
            `serial="${act.state.selectedSerial}";
            if [ -n "$serial" ]; then
                adb -s "$serial" shell input keyevent KEYCODE_VOLUME_DOWN >/dev/null 2>&1
                notify-send -a "AndroidConnect" "Llamada silenciada" "${act.state.deviceName}"
            else
                notify-send -a "AndroidConnect" "Silenciar llamada" "Conecta ADB para silenciar el timbre"
            fi`
        ])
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
            `if command -v kdeconnect-app >/dev/null 2>&1; then exec kdeconnect-app; elif command -v kdeconnect-settings >/dev/null 2>&1; then exec kdeconnect-settings; else notify-send -a "AndroidConnect" "KDE Connect" "No se encontró kdeconnect-app"; fi`
        ])
    }

    function sendClipboard(): void {
        Quickshell.execDetached([
            "sh", "-c",
            `clip=$(wl-paste -n 2>/dev/null); if [ -z "$clip" ]; then notify-send -a "AndroidConnect" "Portapapeles vacío" "Copia un texto o enlace primero"; exit 0; fi; id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); if [ -n "$id" ]; then if kdeconnect-cli -d "$id" --send-clipboard >/dev/null 2>&1 || kdeconnect-cli -d "$id" --share-text "$clip" >/dev/null 2>&1; then notify-send -a "AndroidConnect" "Portapapeles enviado" "Texto enviado a ${act.state.deviceName}"; else notify-send -a "AndroidConnect" "Error al enviar portapapeles" "Verifica KDE Connect"; fi; elif [ -n "${act.state.selectedSerial}" ]; then escaped=$(printf '%s' "$clip" | sed 's/ /%s/g'); adb -s "${act.state.selectedSerial}" shell input text "$escaped" >/dev/null 2>&1; notify-send -a "AndroidConnect" "Texto enviado por ADB" "${act.state.deviceName}"; else notify-send -a "AndroidConnect" "Sin conexión" "Conecta tu teléfono primero"; fi`
        ])
    }

    function mediaAction(cmd: string): void {
        if (cmd === "playpause") {
            act.state.mediaPlaying = !act.state.mediaPlaying
            act.state._mediaPlayHoldUntil = Date.now() + 900
        }
        Quickshell.execDetached([
            "sh", "-c",
            `cmd="$1"; qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); serial="${act.state.selectedSerial}";
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                case "$cmd" in
                    playpause) "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.sendAction "PlayPause" >/dev/null 2>&1 ;;
                    next) "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.sendAction "Next" >/dev/null 2>&1 ;;
                    prev) "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.sendAction "Previous" >/dev/null 2>&1 ;;
                    volup) cur=$("$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.volume 2>/dev/null || echo 50); nxt=$((cur + 10)); [ "$nxt" -gt 100 ] && nxt=100; "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote volume "$nxt" >/dev/null 2>&1 ;;
                    voldown) cur=$("$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.kde.kdeconnect.device.mprisremote.volume 2>/dev/null || echo 50); nxt=$((cur - 10)); [ "$nxt" -lt 0 ] && nxt=0; "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote volume "$nxt" >/dev/null 2>&1 ;;
                esac
            fi
            if [ -n "$serial" ]; then
                case "$cmd" in
                    playpause) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_MEDIA_PLAY_PAUSE >/dev/null 2>&1 ;;
                    next) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_MEDIA_NEXT >/dev/null 2>&1 ;;
                    prev) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_MEDIA_PREVIOUS >/dev/null 2>&1 ;;
                    volup) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_VOLUME_UP >/dev/null 2>&1 ;;
                    voldown) [ -z "$id" ] && adb -s "$serial" shell input keyevent KEYCODE_VOLUME_DOWN >/dev/null 2>&1 ;;
                esac
            fi`,
            "sh", cmd
        ])
        mediaRefreshTimer.restart()
    }

    function setMediaVolume(pct: int): void {
        const clamped = Math.max(0, Math.min(100, Math.round(pct)))
        act.state.mediaVolume = clamped
        if (clamped > 0) act.state._lastNonZeroVolume = clamped
        Quickshell.execDetached([
            "sh", "-c",
            `vol="$1"; qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1); serial="${act.state.selectedSerial}";
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote volume "$vol" >/dev/null 2>&1
            elif [ -n "$serial" ]; then
                range=$(adb -s "$serial" shell cmd media_session volume --stream 3 --get 2>/dev/null | tr '[]' '  ' | awk -F'..' 'NF>=2 {print int($2)}')
                [ -z "$range" ] && range=15
                step=$(( (vol * range + 50) / 100 ))
                adb -s "$serial" shell cmd media_session volume --stream 3 --set "$step" >/dev/null 2>&1
            fi`,
            "sh", String(clamped)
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
            `pos="$1"; qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1);
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote position "$pos" >/dev/null 2>&1
            fi`,
            "sh", String(clamped)
        ])
    }

    function selectMediaPlayer(playerName: string): void {
        if (!playerName || playerName.length === 0) return
        act.state.mediaPlayer = playerName
        Quickshell.execDetached([
            "sh", "-c",
            `pl="$1"; qdb=$(command -v qdbus6 || command -v qdbus || true); id="${act.state.selectedKdeId}"; [ -z "$id" ] && id=$(kdeconnect-cli -a --id-only 2>/dev/null | head -n1);
            if [ -n "$id" ] && [ -n "$qdb" ]; then
                "$qdb" org.kde.kdeconnect "/modules/kdeconnect/devices/$id/mprisremote" org.freedesktop.DBus.Properties.Set org.kde.kdeconnect.device.mprisremote player "$pl" >/dev/null 2>&1
            fi`,
            "sh", playerName
        ])
        Qt.callLater(act.state.refresh)
    }

    function startQrPairing(): void {
        qrProc.running = false
        act.state.qrStatus = "starting"
        act.state.qrMessage = "Generando código QR..."
        qrProc.running = true
    }

    function stopQrPairing(): void {
        qrProc.running = false
        act.state.qrStatus = "idle"
        act.state.qrMessage = ""
    }

    function pairAndConnect(ip: string, pairPort: string, code: string, connectPort: string): void {
        if (ip.length === 0 || pairPort.length === 0 || code.length === 0) {
            act.state.statusMessage = "Faltan datos de vinculación (IP, puerto o código)"
            return
        }
        const cPort = connectPort.length > 0 ? connectPort : pairPort
        act.state.statusMessage = `Vinculando con ${ip}:${pairPort}...`
        actionProc.command = [
            "sh", "-c",
            `out=$(adb pair "${ip}:${pairPort}" "${code}" 2>&1); echo "$out"; if echo "$out" | grep -qi "success"; then echo "Conectando a ${ip}:${cPort}..."; adb connect "${ip}:${cPort}"; fi`
        ]
        actionProc.running = true
    }

    function enableUsbTcpip(): void {
        act.state.statusMessage = "Cambiando ADB de USB a Wi-Fi (puerto 5555)..."
        const ip = act.state.deviceIp.length > 0 ? act.state.deviceIp : ""
        actionProc.command = [
            "sh", "-c",
            `adb tcpip 5555 2>&1; sleep 1; if [ -n "${ip}" ]; then adb connect "${ip}:5555" 2>&1; fi`
        ]
        actionProc.running = true
    }

    function pairWireless(hostPort: string, code: string): void {
        if (hostPort.length === 0 || code.length === 0) return
        act.state.statusMessage = "Vinculando con " + hostPort + "..."
        actionProc.command = ["adb", "pair", hostPort, code]
        actionProc.running = true
    }

    function connectWireless(hostPort: string): void {
        if (hostPort.length === 0) return
        act.state.statusMessage = "Conectando a " + hostPort + "..."
        actionProc.command = ["sh", "-c", "adb connect \"" + hostPort + "\" 2>&1"]
        actionProc.running = true
    }
}

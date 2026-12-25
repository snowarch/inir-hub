// The volume. Its slider ends at 100 %, scrolling goes on up to 150 %, within iNiR's own volume limit
import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

SlimSlider {
    id: root
    label: Translation.tr("Volume")
    less: root.quiet || root.value === 0 ? "volume_off" : "volume_mute"
    more: "volume_up"
    usable: Audio.ready
    value: Audio.value
    quiet: Audio.sink?.audio?.muted ?? false
    most: Math.min(1.5, Audio.ceiling ?? 1)
    lessActs: true
    onMoved: v => { if (root.quiet) Audio.toggleMute(); Audio.setSinkVolume(v) }
    onLessPressed: Audio.toggleMute()
}

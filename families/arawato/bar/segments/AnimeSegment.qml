pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services.deferred
import qs.modules.arawato.style

RowLayout {
    id: root
    property string outputName: ""
    spacing: 4

    readonly property var following: Array.from(ArawatoStyle.cfg?.anime?.following ?? []).map(n => Number(n))
    readonly property var nextEntry: {
        const list = Array.isArray(AnimeService.topAiring) ? AnimeService.topAiring : []
        if (list.length === 0) return null
        const fol = list.find(e => root.following.includes(Number(e?.id ?? -1)))
        return fol ?? list[0]
    }
    readonly property string badgeText: {
        if (!nextEntry) return "ANI"
        const ep = Number(nextEntry.nextEpisode ?? 0)
        return ep > 0 ? ("EP" + ep) : "ANI"
    }

    Text {
        text: root.badgeText
        color: root.nextEntry ? ArawatoStyle.crimson : ArawatoStyle.mute
        font.family: ArawatoStyle.fontUi
        font.pixelSize: ArawatoStyle.textSmall
        font.bold: Boolean(root.nextEntry)
    }
}

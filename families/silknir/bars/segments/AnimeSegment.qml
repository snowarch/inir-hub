pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.services.deferred
import qs.modules.silknir.core
import qs.modules.silknir.bars

// Expandable Anime Schedule capsule segment backed by deferred AnimeService.
SilkCapsule {
    id: root

    property var barSurface: null

    readonly property var following: (SilkConfig.animeFollowing ?? []).map(n => Number(n))
    readonly property var nextEntry: {
        const list = Array.isArray(AnimeService.topAiring) ? AnimeService.topAiring : []
        if (list.length === 0) return null
        const fol = list.find(e => root.following.includes(Number(e?.id ?? -1)))
        return fol ?? list[0]
    }
    readonly property string badgeText: {
        if (!root.nextEntry) return "ANI"
        const ep = Number(root.nextEntry.nextEpisode ?? 0)
        return ep > 0 ? ("EP" + ep) : "ANI"
    }

    surfaceId: "anime"
    closedWidth: 86
    openWidth: 372
    openHeight: 430
    bodySource: Qt.resolvedUrl("../../capsules/AnimeBody.qml")
    hovered: Boolean(root.barSurface && root.barSurface.pointerWithin(root.hitItem))

    Text {
        text: "live_tv"
        font.family: SilkStyle.fontIcon
        font.pixelSize: SilkStyle.typeLabel
        color: root.nextEntry ? SilkStyle.colorAmber : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: root.badgeText
        font.family: SilkStyle.fontMono
        font.pixelSize: SilkStyle.typeMeta
        color: root.nextEntry ? SilkStyle.colorSilk : SilkStyle.colorMute
        anchors.verticalCenter: parent.verticalCenter
    }
}

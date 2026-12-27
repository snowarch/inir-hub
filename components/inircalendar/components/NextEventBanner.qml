pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common.widgets
import "../state"
import "../state/date_utils.js" as DateUtils

CalPlate {
    id: root

    readonly property real d: CalendarStyle.density

    SystemClock {
        id: liveClock
        enabled: CalendarState.open
        precision: SystemClock.Minutes
    }

    readonly property var nextInfo: {
        const now = liveClock.date || new Date()
        const nowMs = now.getTime()
        const today = DateUtils.dateKey(now)
        const list = CalendarState.eventsByDay[today] ?? []
        let best = null
        let bestScore = 1e15

        for (let i = 0; i < list.length; i++) {
            const ev = list[i]
            if (!ev || ev.allDay || ev.isTask) continue
            const sDt = DateUtils.parseDateTime(ev.start)
            if (!sDt) continue
            const eDt = DateUtils.parseDateTime(ev.end) || new Date(sDt.getTime() + 3600000)
            const sMs = sDt.getTime()
            const eMs = eDt.getTime()
            if (eMs <= nowMs) continue
            const ongoing = sMs <= nowMs && eMs > nowMs
            const diffMin = ongoing ? 0 : Math.max(1, Math.ceil((sMs - nowMs) / 60000))
            const score = ongoing ? -1000000 + eMs : sMs
            if (score < bestScore) {
                bestScore = score
                best = {
                    event: ev,
                    ongoing: ongoing,
                    diffMin: diffMin,
                    meetLink: DateUtils.extractMeetingLink(ev.location, ev.description)
                }
            }
        }
        return best
    }

    readonly property string countdownText: {
        if (!root.nextInfo) return ""
        if (root.nextInfo.ongoing) return Translation.tr("Happening now")
        const m = root.nextInfo.diffMin
        if (m < 60) return Translation.tr("In %1 min").arg(m)
        const h = Math.floor(m / 60)
        const rm = m % 60
        return rm > 0 ? Translation.tr("In %1h %2m").arg(h).arg(rm) : Translation.tr("In %1h").arg(h)
    }

    visible: root.nextInfo !== null
    implicitHeight: visible ? (bannerCol.implicitHeight + Math.round(14 * root.d)) : 0
    radius: CalendarStyle.radiusTile
    color: root.nextInfo && root.nextInfo.ongoing
        ? CalendarStyle.tintFillHover(CalendarStyle.success)
        : CalendarStyle.tintFill(CalendarStyle.accent)

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.nextInfo) CalendarState.openEventPreview(root.nextInfo.event)
    }

    ColumnLayout {
        id: bannerCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Math.round(7 * root.d)
        spacing: Math.round(3 * root.d)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(5 * root.d)

            Rectangle {
                width: Math.round(7 * root.d)
                height: width
                radius: CalendarStyle.pillRadius(width)
                color: root.nextInfo && root.nextInfo.ongoing ? CalendarStyle.success : CalendarStyle.accent
            }

            StyledText {
                Layout.fillWidth: true
                text: CalendarStyle.say(root.countdownText)
                color: root.nextInfo && root.nextInfo.ongoing ? CalendarStyle.success : CalendarStyle.accent
                font.family: CalendarStyle.fontLabel
                font.pixelSize: CalendarStyle.typeCaption
                font.weight: CalendarStyle.weight(Font.Bold)
                elide: Text.ElideRight
            }

            StyledText {
                text: root.nextInfo ? DateUtils.formatTime(root.nextInfo.event.start, CalendarState.use24Hour) : ""
                color: CalendarStyle.subtext
                font.family: CalendarStyle.fontNumbers
                font.pixelSize: CalendarStyle.typeCaption
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(6 * root.d)

            StyledText {
                Layout.fillWidth: true
                text: root.nextInfo ? String(root.nextInfo.event.title || Translation.tr("(No title)")) : ""
                color: CalendarStyle.text
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeMeta
                font.weight: CalendarStyle.weight(Font.DemiBold)
                elide: Text.ElideRight
            }

            CalButton {
                visible: Boolean(root.nextInfo && root.nextInfo.meetLink.length > 0)
                primary: true
                compact: true
                icon: "videocam"
                text: Translation.tr("Join")
                onClicked: if (root.nextInfo && root.nextInfo.meetLink) Qt.openUrlExternally(root.nextInfo.meetLink)
            }
        }
    }
}

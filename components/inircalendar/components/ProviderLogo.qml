pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.widgets
import "../state"

Item {
    id: root

    property string provider: "local"
    property string fallbackIcon: "calendar_today"
    property int size: 20
    property color fallbackColor: CalendarStyle.accent

    readonly property real d: CalendarStyle.density
    readonly property string iconFile: {
        const p = String(root.provider || "").toLowerCase()
        if (p === "google") return "../assets/icons/google.svg"
        if (p === "microsoft" || p === "ms_graph") return "../assets/icons/microsoft.svg"
        if (p === "owncloud" || p === "nextcloud") return "../assets/icons/nextcloud.svg"
        if (p === "webdav" || p === "caldav") return "../assets/icons/caldav.svg"
        if (p === "ics") return "../assets/icons/ics.svg"
        return ""
    }

    implicitWidth: Math.round(root.size * root.d)
    implicitHeight: implicitWidth

    Image {
        visible: root.iconFile.length > 0
        anchors.fill: parent
        source: root.iconFile.length > 0 ? Qt.resolvedUrl(root.iconFile) : ""
        sourceSize.width: Math.max(24, Math.round(root.size * root.d * 2))
        sourceSize.height: Math.max(24, Math.round(root.size * root.d * 2))
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }

    MaterialSymbol {
        visible: root.iconFile.length === 0
        anchors.centerIn: parent
        text: root.fallbackIcon
        iconSize: Math.round(root.size * root.d)
        color: root.fallbackColor
    }
}

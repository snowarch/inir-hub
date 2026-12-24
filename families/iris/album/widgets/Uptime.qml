import QtQuick
import qs.services
import qs.modules.iris.widgets

// How long the machine has been on, and the hours of today it was.
Print {
    id: sheet
    body: Item {
        id: page
        readonly property var face: sheet.face
        Head {
            id: head
            leaf: sheet
            title: Translation.tr("Uptime")
            state: !page.face.widget.showSince ? "" : (page.face.small ? "" : page.face.sinceYesterday ? page.face.bootDay + " " : Translation.tr("Since") + " ") + IrisFaceData.clockText(page.face.boot)
        }
        Spans { id: lead; leaf: sheet; y: head.height + page.face.dp(page.face.large ? 8 : 2); parts: page.face.parts; size: page.face.small ? (page.face.parts.map(part => part.value).join("").length > 3 ? 34 : 42) : page.face.medium ? 48 : 76 }
        Pills {
            leaf: sheet
            width: parent.width
            y: lead.y + lead.height + page.face.dp(page.face.large ? 16 : 6)
            height: page.height - y
            hour: page.face.now.getHours()
            levels: Array.from({ length: 24 }, (_, hour) => hour / 24 + 1 / 24 > page.face.bootAt && hour / 24 <= page.face.nowAt ? 1 : 0)
        }
    }
}

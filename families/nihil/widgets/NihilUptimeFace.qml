pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.nihil.style

// How long the machine has been on: hours and minutes as the figure, when it started, and today's hours with the
// session drawn over them up to now. Large adds when it started, its hours today and the day of the session.
NihilWidgetFace {
    id: root

    readonly property int seconds: root.widget.sessionSeconds ?? 0
    readonly property int days: Math.floor(root.seconds / 86400)
    readonly property int hours: Math.floor(root.seconds % 86400 / 3600)
    readonly property int minutes: Math.floor(root.seconds % 3600 / 60)
    readonly property real from: root.widget.sessionFrom ?? 0
    readonly property real to: root.widget.sessionTo ?? 0
    readonly property int sessionDay: root.widget.sessionDay ?? 1
    readonly property var facts: [
        { glyph: "power", name: Translation.tr("Started"), value: String(root.widget.startedText ?? "") },
        { glyph: "calendar", name: Translation.tr("On today"), value: String(root.widget.onTodayText ?? "") },
        root.sessionDay > 1 ? { glyph: "layers", name: Translation.tr("Session day"), value: String(root.sessionDay) }
            : { glyph: "desktop", name: Translation.tr("Machine"), value: SystemInfo.hostname || SystemInfo.distroName }
    ]

    FaceHead {
        id: head
        face: root
        glyph: "bolt"
        title: Translation.tr("Uptime")
        trailing: root.small ? "" : SystemInfo.hostname
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: head.bottom
        anchors.topMargin: root.dp(root.small ? 2 : 6)
        spacing: root.dp(2)

        Row {
            spacing: root.dp(3)
            NDisplay {
                id: lead
                visible: root.days > 0
                text: root.days
                color: root.foreground
                size: root.dp(root.small ? 38 : root.medium ? 46 : 56)
            }
            NText {
                anchors.baseline: lead.baseline
                visible: root.days > 0
                leftPadding: root.dp(2)
                rightPadding: root.dp(10)
                text: Translation.tr("d")
                font.pixelSize: root.dp(15)
                font.weight: Font.DemiBold
                color: root.accent
            }
            NDisplay {
                id: hourFigure
                text: root.hours
                color: root.foreground
                size: lead.size
            }
            NText {
                anchors.baseline: hourFigure.baseline
                leftPadding: root.dp(2)
                rightPadding: root.dp(10)
                text: Translation.tr("h")
                font.pixelSize: root.dp(15)
                font.weight: Font.DemiBold
                color: root.accent
            }
            NDisplay {
                id: minuteFigure
                visible: root.days === 0 || !root.small
                text: root.minutes
                color: root.foreground
                size: lead.size
            }
            NText {
                anchors.baseline: minuteFigure.baseline
                visible: minuteFigure.visible
                leftPadding: root.dp(2)
                text: Translation.tr("min")
                font.pixelSize: root.dp(15)
                font.weight: Font.DemiBold
                color: root.accent
            }
        }
        NText {
            width: parent.width
            visible: !root.large && (root.widget.showSince ?? true)
            text: Translation.tr("Since %1").arg(root.widget.startedText ?? "")
            font.pixelSize: root.dp(13)
            color: root.foregroundSecondary
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: band.top
        anchors.bottomMargin: root.dp(18)
        visible: root.large
        spacing: root.dp(10)

        Repeater {
            model: root.large ? root.facts.filter(fact => fact.value.length > 0) : []
            delegate: Item {
                id: fact
                required property var modelData
                width: parent.width
                height: root.dp(22)
                NIcon {
                    id: factGlyph
                    anchors.verticalCenter: parent.verticalCenter
                    text: fact.modelData.glyph
                    size: root.dp(14)
                    color: root.accent
                }
                NText {
                    anchors.left: factGlyph.right
                    anchors.leftMargin: root.dp(10)
                    anchors.verticalCenter: parent.verticalCenter
                    text: fact.modelData.name
                    font.pixelSize: root.dp(13)
                    color: root.foregroundSecondary
                }
                NText {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: fact.modelData.value
                    figures: true
                    font.pixelSize: root.dp(13)
                    font.weight: Font.Medium
                    color: root.foreground
                }
            }
        }
    }

    // Today, midnight to midnight: the session lit from when it began, a dot at now.
    Column {
        id: band
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: root.dp(5)

        Item {
            width: parent.width
            height: root.dp(root.large ? 10 : 7)

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Qt.alpha(root.foreground, 0.12)
            }
            Rectangle {
                x: parent.width * root.from
                width: Math.max(height, parent.width * (root.to - root.from))
                height: parent.height
                radius: height / 2
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.alpha(root.accent, 0.45) }
                    GradientStop { position: 1; color: root.accent }
                }
            }
            Rectangle {
                x: parent.width * root.to - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: parent.height + root.dp(6)
                height: width
                radius: width / 2
                color: root.foreground
                border.width: root.dp(2)
                border.color: root.accent
            }
        }
        Item {
            width: parent.width
            height: root.dp(14)
            visible: !root.small

            Repeater {
                model: ["0", "6", "12", "18", "24"]
                delegate: NText {
                    required property string modelData
                    required property int index
                    x: Math.max(0, Math.min(parent.width - width, parent.width * index / 4 - width / 2))
                    text: modelData
                    figures: true
                    font.pixelSize: root.dp(11)
                    color: root.foregroundTertiary
                }
            }
        }
    }
}

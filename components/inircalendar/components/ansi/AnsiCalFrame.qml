pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import "../../state"

// Translucent-safe 3-band terminal box for iNiRCalendar in ANSi: uses real segmented
// top/bottom hairline rules so titles and footers break the border cleanly over blurred glass.
Item {
    id: root

    property string title: ""
    property string status: ""
    property string footer: ""
    property bool ground: false
    property color groundColor: CalendarStyle.surface
    property bool focused: false
    property int padX: 10
    property int padY: 6
    default property alias content: innerSlot.data

    readonly property string ansiFrame: String(Config.options?.ansi?.look?.frame ?? "round")
    readonly property bool bordered: root.ansiFrame !== "none"
    readonly property string titleMode: String(Config.options?.ansi?.look?.title ?? "line")
    readonly property string titleAlign: String(Config.options?.ansi?.look?.titleAlign ?? "left")
    readonly property int stroke: {
        const base = Math.max(1, Math.min(4, Math.round(Number(Config.options?.ansi?.look?.stroke ?? 0)) || 1))
        if (root.ansiFrame === "block") return Math.max(3, base + 2)
        if (root.ansiFrame === "heavy") return Math.max(2, base + 1)
        return base
    }
    readonly property color edgeColor: root.focused ? CalendarStyle.accent : CalendarStyle.border
    readonly property color headColor: root.focused ? CalendarStyle.accent : CalendarStyle.subtext
    readonly property int bandH: Math.max(16, Math.round(CalendarStyle.typeCaption * 1.4))
    readonly property int halfBand: Math.floor(root.bandH / 2)

    function dressTitle(raw: string): string {
        const s = CalendarStyle.say(raw)
        if (root.titleMode === "bracket") return `[ ${s} ]`
        if (root.titleMode === "tab") return `│${s}│`
        return s
    }

    // Background plate sitting inside the border midline
    Rectangle {
        visible: root.ground
        anchors.fill: parent
        anchors.topMargin: root.bordered ? root.halfBand : 0
        anchors.bottomMargin: root.bordered ? root.halfBand : 0
        radius: root.ansiFrame === "round" ? Math.min(CalendarStyle.radiusPanel, 6) : 0
        color: root.groundColor
    }

    // Left vertical edge
    Rectangle {
        visible: root.bordered
        x: 0
        y: root.halfBand
        width: root.stroke
        height: Math.max(0, root.height - root.bandH)
        color: root.edgeColor
    }

    // Right vertical edge
    Rectangle {
        visible: root.bordered
        x: Math.max(0, root.width - root.stroke)
        y: root.halfBand
        width: root.stroke
        height: Math.max(0, root.height - root.bandH)
        color: root.edgeColor
    }

    // Inner double-line frame hint when ansi.look.frame === "double"
    Rectangle {
        visible: root.bordered && root.ansiFrame === "double"
        anchors.fill: parent
        anchors.topMargin: root.halfBand + root.stroke + 2
        anchors.bottomMargin: root.halfBand + root.stroke + 2
        anchors.leftMargin: root.stroke + 2
        anchors.rightMargin: root.stroke + 2
        color: "transparent"
        border.width: 1
        border.color: root.edgeColor
    }

    // Top rule band: genuine split hairlines stopping around title & status
    RowLayout {
        visible: root.bordered || root.title.length > 0 || root.status.length > 0
        anchors.left: parent.left
        anchors.right: parent.right
        y: 0
        height: root.bandH
        spacing: 5

        // Left rule segment
        Rectangle {
            visible: root.bordered
            Layout.preferredWidth: root.titleAlign === "left" ? 10 : 0
            Layout.fillWidth: root.titleAlign !== "left"
            Layout.minimumWidth: 10
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: root.stroke
            color: root.edgeColor
        }

        // Optional status on left when titleAlign === "right"
        Text {
            visible: root.titleAlign === "right" && root.status.length > 0
            Layout.maximumWidth: Math.max(40, root.width * 0.35)
            elide: Text.ElideRight
            text: CalendarStyle.say(root.status)
            textFormat: Text.PlainText
            color: CalendarStyle.muted
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            renderType: Text.NativeRendering
        }

        Rectangle {
            visible: root.bordered && root.titleAlign === "right" && root.status.length > 0
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: root.stroke
            color: root.edgeColor
        }

        // Primary title tag (supports inverse highlight mode)
        Rectangle {
            visible: root.title.length > 0
            Layout.alignment: Qt.AlignVCenter
            Layout.maximumWidth: Math.max(60, root.width * 0.55)
            implicitWidth: titleText.implicitWidth + (root.titleMode === "inverse" ? 10 : 2)
            implicitHeight: root.bandH
            color: root.titleMode === "inverse" ? root.edgeColor : "transparent"

            Text {
                id: titleText
                anchors.centerIn: parent
                width: Math.min(parent.width - 2, implicitWidth)
                elide: Text.ElideRight
                text: root.dressTitle(root.title)
                textFormat: Text.PlainText
                color: root.titleMode === "inverse" ? CalendarStyle.inkOnAccentFill : root.headColor
                font.family: CalendarStyle.fontMono
                font.pixelSize: CalendarStyle.typeCaption
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }
        }

        // Middle rule segment
        Rectangle {
            visible: root.bordered
            Layout.fillWidth: true
            Layout.minimumWidth: 8
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: root.stroke
            color: root.edgeColor
        }

        // Status label on right (default & centered modes)
        Text {
            visible: root.titleAlign !== "right" && root.status.length > 0
            Layout.maximumWidth: Math.max(40, root.width * 0.42)
            elide: Text.ElideRight
            text: CalendarStyle.say(root.status)
            textFormat: Text.PlainText
            color: CalendarStyle.muted
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            renderType: Text.NativeRendering
        }

        // Right cap rule segment
        Rectangle {
            visible: root.bordered
            Layout.preferredWidth: 10
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: root.stroke
            color: root.edgeColor
        }
    }

    // Bottom rule band with centered footer hints
    RowLayout {
        visible: root.bordered || root.footer.length > 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.bandH
        spacing: 6

        Rectangle {
            visible: root.bordered
            Layout.fillWidth: true
            Layout.minimumWidth: 10
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: root.stroke
            color: root.edgeColor
        }

        Text {
            visible: root.footer.length > 0
            Layout.maximumWidth: Math.max(80, root.width - 40)
            elide: Text.ElideRight
            text: CalendarStyle.say(root.footer)
            textFormat: Text.PlainText
            color: CalendarStyle.muted
            font.family: CalendarStyle.fontMono
            font.pixelSize: CalendarStyle.typeCaption
            renderType: Text.NativeRendering
        }

        Rectangle {
            visible: root.bordered
            Layout.fillWidth: true
            Layout.minimumWidth: 10
            Layout.alignment: Qt.AlignVCenter
            implicitHeight: root.stroke
            color: root.edgeColor
        }
    }

    // Content slot inside frame borders
    Item {
        id: innerSlot
        anchors.fill: parent
        anchors.leftMargin: root.padX + (root.bordered ? root.stroke : 0)
        anchors.rightMargin: root.padX + (root.bordered ? root.stroke : 0)
        anchors.topMargin: root.bandH + root.padY
        anchors.bottomMargin: root.bandH + root.padY
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.pieces
import qs.modules.iris.state
import qs.modules.iris.dock
import qs.modules.iris.settings

Item {
    id: zones

    required property Item island
    property bool vertical: false
    property real thickness: 42
    property real heartLength: 0
    // The band the zones sit in across the bar: all of it, or a menu bar's strip.
    property real laneTop: 0
    property real lane: zones.height
    property var start: []
    property var center: []
    property var end: []
    property var absorbed: []
    property string screenName: ""
    property string clockStyle: "dateTime"
    property real clockScale: 1
    property color clockAccent: IrisStyle.secondaryAccent
    // A clear menu bar leaves its items on the wallpaper: each group reads what is under it (Lume) and takes
    // dark ink over a light one, as macOS does.
    property bool clear: false
    // Shelf (the full layout across an edge): its start and end sit on soft plates of their own, workspaces are numbered
    // slots, the focused app reads by name; the Island rises between them.
    property bool shelf: false
    // A menu bar names its app and numbers its workspaces the same way, without plates: its strip is too thin to hold them.
    property bool menuBar: false
    // What a Shelf's pieces rest on (Settings › Island › Bar): one plate per zone, one per piece, or the shelf itself.
    property string plating: "zones"
    // Each piece on a plate in its group's tone of the accent: a Shelf's, or a pod's.
    property bool tonal: false
    readonly property bool plates: zones.shelf && !zones.clear && zones.plating === "zones"
    readonly property bool seats: !zones.clear && (zones.tonal || zones.shelf && zones.plating === "pieces")
    readonly property real platePad: Math.round(3 * zones.d)
    readonly property real plateAcross: zones.seats
        ? Math.min(zones.pieceSize - 2 * Math.round(zones.d), zones.faceBox + 2 * zones.platePad)
        : Math.max(0, zones.pieceSize - 2 * Math.round(5 * zones.d))
    readonly property real seatAcross: zones.plates ? Math.min(zones.faceBox, zones.plateAcross - 2 * zones.platePad) : zones.faceBox
    readonly property real seatInset: Math.round((zones.pieceSize - zones.seatAcross) / 2)
    function seatRadius(w: real, h: real, inline: bool): real {
        const side = Math.min(w, h)
        return inline ? side / 2 : Math.min(side / 2, IrisStyle.pieceRadius(side))
    }
    readonly property bool named: (zones.shelf || zones.menuBar) && !zones.vertical
    property bool bottomEdge: false
    // How far the lane's centre moves toward the screen edge, so it sits in the middle of the body the eye sees.
    property real lift: 0
    readonly property real liftY: zones.bottomEdge ? zones.lift : -zones.lift

    readonly property real d: IrisStyle.density
    // The rail changes depth, but the controls keep the full bar's touch and glyph scale.
    readonly property bool strip: zones.lane < zones.height - 0.5
    readonly property real pieceSize: Math.round(zones.thickness)
    readonly property real faceBox: Math.min(zones.pieceSize, Math.round(32 * zones.d))
    readonly property real endInset: Math.round(10 * zones.d)
    readonly property real gap: Math.round(6 * zones.d)
    readonly property real length: zones.vertical ? zones.height : zones.width
    // The tray remains one usable piece when its individual apps would squeeze the live heart.
    readonly property bool trayApps: String(Config.options?.iris?.tray?.face ?? "apps") === "apps"
        && zones.length >= 1100 * zones.d

    function taken(kind: string): bool {
        if (zones.absorbed.includes(kind)) return false
        return IrisPieces.floats(Config.options?.iris?.bubbles, kind)
    }
    function usable(kind: string): bool {
        if (kind === "|" || IrisPieces.barOwn.some(piece => piece.id === kind)) return true
        if (kind === "workspaces") return CompositorService.isNiri && !zones.taken(kind)
        return IrisPieces.extraIds.includes(kind) && IrisPieces.available(kind) && !zones.taken(kind)
    }
    readonly property var entries: {
        const seen = []
        const out = [zones.start, zones.center, zones.end].map(list => Array.from(list ?? []).filter(kind => {
            const id = String(kind)
            if (id === "|") return true
            if (seen.includes(id) || !(zones.arranging && zones.own.some(own => own.includes(id))) && !zones.usable(IrisPieces.barKind(id))) return false
            seen.push(id)
            return true
        }).filter((kind, i, list) => kind !== "|" || (i > 0 && i < list.length - 1 && list[i - 1] !== "|")))
        if (!seen.includes("island")) out[1].unshift("island")
        return out
    }
    readonly property bool hasTime: zones.entries.some(list => list.includes("time"))

    property Item heartItem: null
    readonly property Item heartGroup: zones.heartItem?.parent ?? null
    readonly property real heartAlong: zones.heartItem && zones.heartGroup
        ? (zones.vertical ? zones.heartGroup.y + zones.heartItem.y : zones.heartGroup.x + zones.heartItem.x) : 0

    property var registry: ({})
    // Customize: a piece of the bar's own is carried along it to another place, or off it to take it away.
    property bool arranging: false
    readonly property var own: {
        Config.revision
        return zones.arranging ? IrisOptions.barZones() : [[], [], []]
    }
    function carriable(kind: string): bool { return kind !== "|" && zones.own.some(list => list.includes(kind)) }
    readonly property int editableCount: zones.own.reduce((count, list) => count + list.filter(id => id !== "island" && id !== "|").length, 0)
    readonly property real editLimit: Math.max(1, Math.floor((zones.length - zones.heartLength - 2 * zones.endInset - zones.gap * (zones.editableCount + 5)) / Math.max(1, zones.editableCount)))
    onArrangingChanged: if (!zones.arranging) zones.cancel()
    onOwnChanged: if (zones.lifted.length && !zones.carriable(zones.lifted)) zones.cancel()
    property string lifted: ""
    property Item liftedItem: null
    property point pointer
    property point grab
    readonly property var landing: zones.lifted === "" ? null : zones.landAt(zones.pointer)
    function landAt(p: point): var {
        const along = zones.vertical ? p.y : p.x
        const across = zones.vertical ? p.x : p.y
        const span = zones.vertical ? zones.width : zones.height
        if (along < -zones.pieceSize || along > zones.length + zones.pieceSize
                || across < -zones.pieceSize || across > span + zones.pieceSize)
            return { zone: -1, before: "", mark: 0 }
        const ends = [startGroup, centerGroup, endGroup].map(group => zones.vertical ? [group.y, group.y + group.height] : [group.x, group.x + group.width])
        const splitA = Math.max(zones.endInset, Math.min(zones.length / 2, (ends[0][1] + ends[1][0]) / 2))
        const splitB = Math.min(zones.length - zones.endInset, Math.max(zones.length / 2, (ends[1][1] + ends[2][0]) / 2))
        const zone = along < splitA ? 0 : along > splitB ? 2 : 1
        let before = ""
        let mark = zone === 0 ? ends[0][0] : zone === 2 ? ends[2][1] : (ends[1][0] + ends[1][1]) / 2
        for (const kind of zones.entries[zone]) {
            if (kind === zones.lifted || !zones.carriable(kind)) continue
            const item = zones.itemFor(kind)
            if (!item) continue
            const at = item.mapToItem(zones, 0, 0)
            const from = zones.vertical ? at.y : at.x
            const size = zones.vertical ? item.height : item.width
            if (along < from + size / 2) { before = kind; mark = from - zones.gap / 2; break }
            mark = from + size + zones.gap / 2
        }
        return { zone: zone, before: before, mark: Math.max(1, Math.min(zones.length - 1, mark)) }
    }
    function place(kind: string, zone: int, before: string): void {
        IrisOptions.moveBarPiece(kind, zone, before)
        if (zone < 0 && IrisState.editSelection === "bar:" + kind) IrisState.editSelection = ""
    }
    function select(kind: string): void {
        IrisState.editTarget = ""
        IrisState.editSelection = IrisState.editSelection === "bar:" + kind ? "" : "bar:" + kind
    }
    function cancel(): void {
        zones.lifted = ""
        zones.liftedItem = null
    }
    property var pendingDrop: null
    Timer {
        id: applyDrop
        interval: 0
        onTriggered: {
            const drop = zones.pendingDrop
            zones.pendingDrop = null
            if (zones.arranging && drop) zones.place(drop.kind, drop.zone, drop.before)
        }
    }
    function drop(at: point): void {
        const landing = zones.landAt(at)
        const kind = zones.lifted
        zones.cancel()
        if (kind === "island" && landing.zone < 0) return
        zones.pendingDrop = { kind: kind, zone: landing.zone, before: landing.before }
        applyDrop.restart()
    }
    function itemFor(kind: string): var {
        const item = zones.registry[kind] ?? null
        return item && item.visible ? item : null
    }

    function alongOf(group: Item): real { return zones.vertical ? group.height : group.width }
    readonly property real startEnd: zones.endInset + zones.alongOf(startGroup)
    readonly property real endStart: zones.length - zones.endInset - zones.alongOf(endGroup)
    readonly property rect startArea: Qt.rect(startGroup.x, startGroup.y, startGroup.width, startGroup.height)
    readonly property rect endArea: Qt.rect(endGroup.x, endGroup.y, endGroup.width, endGroup.height)

    component Group: Grid {
        id: group
        property var kinds: []
        property bool light: false
        readonly property var backdrop: {
            void (zones.x + zones.y + group.x + group.y + group.width + (zones.parent?.x ?? 0) + (zones.parent?.y ?? 0))
            if (!zones.clear || zones.vertical || group.width < 1) return null
            const at = group.mapToItem(zones.QsWindow.window?.contentItem, 0, 0)
            return Lume.read(zones.screenName, at.x, zones.bottomEdge ? at.y + group.height - zones.lane : at.y, group.width, zones.lane)
        }
        onBackdropChanged: group.light = group.backdrop ? Lume.lightAfter(group.backdrop.luminance, group.light, 0.30, 0.21) : false
        columns: zones.vertical ? 1 : Math.max(1, kinds.length)
        flow: zones.vertical ? Grid.TopToBottom : Grid.LeftToRight
        spacing: zones.gap
        verticalItemAlignment: Grid.AlignVCenter
        horizontalItemAlignment: Grid.AlignHCenter
        x: zones.vertical ? Math.round((zones.width - width) / 2) : 0
        y: zones.vertical ? 0 : Math.round(zones.laneTop + (zones.lane - height) / 2 + zones.liftY)
        Repeater {
            model: parent.kinds
            delegate: Loader {
                id: entry
                required property string modelData
                readonly property string kind: IrisPieces.barKind(entry.modelData)
                readonly property bool seated: entry.kind !== "divider" && entry.modelData !== "|" && entry.modelData !== "island"
                readonly property bool editable: zones.arranging && zones.carriable(entry.modelData)
                readonly property real naturalAlong: zones.vertical ? (item?.implicitHeight ?? 0) : (item?.implicitWidth ?? 0)
                readonly property bool missing: entry.editable && entry.modelData !== "island"
                    && (!zones.usable(entry.kind) || entry.naturalAlong < 1)
                readonly property bool compactEdit: entry.editable && entry.modelData !== "island" && (entry.missing || entry.naturalAlong > zones.editLimit)
                width: zones.vertical ? (entry.compactEdit ? zones.pieceSize : (item?.implicitWidth ?? 0))
                    : entry.compactEdit ? Math.min(zones.pieceSize, zones.editLimit) : (item?.implicitWidth ?? 0)
                height: zones.vertical ? (entry.compactEdit ? Math.min(zones.pieceSize, zones.editLimit) : (item?.implicitHeight ?? 0))
                    : entry.compactEdit ? zones.pieceSize : (item?.implicitHeight ?? 0)
                visible: entry.editable || ((item?.implicitWidth ?? 0) > 0.5 && (item?.implicitHeight ?? 0) > 0.5)
                Binding {
                    target: entry.item
                    property: "opacity"
                    when: entry.item !== null && entry.compactEdit
                    value: 0
                }
                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: entry.compactEdit
                    text: IrisPieces.listGlyph(entry.kind)
                    iconSize: Math.max(1, Math.min(IrisStyle.typeTitle, Math.min(entry.width, entry.height) - 4 * zones.d))
                    color: entry.missing ? IrisStyle.muted : IrisStyle.text
                }
                opacity: zones.lifted === entry.modelData ? 0.3 : 1
                Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(120); easing.type: IrisStyle.feedbackEasing } }
                Seat { entry: entry }
                Carry { entry: entry }
                sourceComponent: entry.modelData === "|" || entry.kind === "divider" ? breathEntry
                    : entry.modelData === "island" ? heartSlot
                    : entry.modelData === "workspaces" ? workspacesEntry
                    : entry.modelData === "window" ? windowEntry
                    : entry.modelData === "time" ? timeEntry
                    : entry.modelData === "traffic" ? trafficEntry
                    : entry.modelData === "dockApps" ? appsEntry
                    : ["leftPanel", "rightPanel"].includes(entry.modelData) ? panelEntry
                    : entry.modelData === "tray" && zones.trayApps ? trayEntry : pieceEntry
                Binding {
                    when: entry.item !== null && entry.item.light !== undefined
                    target: entry.item
                    property: "light"
                    value: group.light
                }
                Binding {
                    when: entry.item !== null && entry.item.backdrop !== undefined
                    target: entry.item
                    property: "backdrop"
                    value: group.backdrop
                }
                Binding {
                    target: entry.item
                    property: "enabled"
                    when: entry.item !== null && zones.arranging
                    value: false
                }
                onLoaded: {
                    entry.item.kind = entry.kind
                    if (entry.modelData === "island") zones.heartItem = entry
                    const next = Object.assign({}, zones.registry)
                    next[entry.modelData] = entry
                    zones.registry = next
                }
                Component.onDestruction: {
                    if (zones.heartItem === entry) zones.heartItem = null
                    if (zones.registry[entry.modelData] === entry) {
                        const next = Object.assign({}, zones.registry)
                        delete next[entry.modelData]
                        zones.registry = next
                    }
                }
            }
        }
    }

    component GroupPlate: Rectangle {
        id: plate
        required property Item group
        readonly property real lead: -(zones.seats ? zones.platePad : Math.round(4 * zones.d))
        readonly property real across: zones.plateAcross
        opacity: zones.plates && zones.alongOf(plate.group) > 1 ? 1 : 0
        visible: plate.opacity > 0
        x: zones.vertical ? Math.round((zones.width - plate.across) / 2) : plate.group.x + plate.lead
        y: zones.vertical ? plate.group.y + plate.lead : Math.round(plate.group.y + (plate.group.height - plate.across) / 2)
        width: zones.vertical ? plate.across : Math.max(0, plate.group.width - 2 * plate.lead)
        height: zones.vertical ? Math.max(0, plate.group.height - 2 * plate.lead) : plate.across
        radius: Math.min(width, height) / 2
        color: IrisStyle.fillQuiet
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(160); easing.type: IrisStyle.feedbackEasing } }
    }
    // A piece's own plate: in its group's tone of the accent, or the shelf's quiet fill. It runs the whole cell along
    // the bar, so seats keep one gap between them, and the piece lights the same shape on hover.
    component Seat: Rectangle {
        id: seat
        required property Loader entry
        z: -1
        opacity: (zones.seats || zones.arranging) && seat.entry.seated ? 1 : 0
        visible: seat.opacity > 0
        x: zones.vertical ? zones.seatInset : 0
        y: zones.vertical ? 0 : zones.seatInset
        width: zones.vertical ? zones.seatAcross : seat.entry.width
        height: zones.vertical ? seat.entry.height : zones.seatAcross
        radius: zones.seatRadius(width, height, seat.entry.item?.inline ?? false)
        color: zones.tonal ? IrisPieces.barTone(seat.entry.modelData) : IrisStyle.fillQuiet
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(160); easing.type: IrisStyle.feedbackEasing } }
        Behavior on color { ColorAnimation { duration: IrisStyle.duration(160); easing.type: IrisStyle.feedbackEasing } }
    }
    component Carry: MouseArea {
        id: carry
        required property Loader entry
        readonly property string kind: carry.entry.modelData
        readonly property bool held: zones.lifted === carry.kind
        z: 2
        anchors.fill: parent
        enabled: zones.arranging && zones.carriable(carry.kind)
        visible: carry.enabled
        hoverEnabled: true
        preventStealing: true
        cursorShape: carry.held ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property point from
        property bool spent: false
        onPressed: mouse => { carry.from = Qt.point(mouse.x, mouse.y); carry.spent = false }
        onPositionChanged: mouse => {
            if (!carry.pressed) return
            if (!carry.held) {
                if (carry.spent || Math.hypot(mouse.x - carry.from.x, mouse.y - carry.from.y) < Qt.styleHints.startDragDistance) return
                carry.spent = true
                zones.grab = carry.from
                zones.liftedItem = carry.entry
                zones.lifted = carry.kind
                ghost.scheduleUpdate()
            }
            zones.pointer = carry.mapToItem(zones, mouse.x, mouse.y)
        }
        onReleased: mouse => {
            if (carry.held) zones.drop(carry.mapToItem(zones, mouse.x, mouse.y))
        }
        onClicked: if (!carry.spent) zones.select(carry.kind)
        onCanceled: if (carry.held) zones.cancel()
        Accessible.role: Accessible.Button
        Accessible.name: Translation.tr("Move %1").arg(Translation.tr(IrisPieces.barLabel(carry.kind)))
        Rectangle {
            id: badge
            readonly property real side: Math.round(16 * zones.d)
            visible: carry.kind !== "island" && zones.lifted === "" && (carry.containsMouse || badgeArea.containsMouse)
            x: zones.vertical ? (zones.island.rightEdge ? 0 : Math.max(0, carry.width - badge.side))
                : Math.max(0, carry.width - badge.side)
            y: zones.vertical ? 0 : zones.bottomEdge ? 0 : Math.max(0, carry.height - badge.side)
            width: badge.side
            height: badge.side
            radius: IrisStyle.capsule(badge.side)
            color: IrisStyle.danger
            border.width: Math.max(1, Math.round(zones.d))
            border.color: IrisStyle.bodySurface
            MaterialSymbol {
                anchors.centerIn: parent
                text: "remove"
                fill: 1
                iconSize: Math.round(12 * zones.d)
                color: IrisStyle.onTint
            }
            MouseArea {
                id: badgeArea
                anchors.fill: parent
                anchors.margins: 0
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    zones.pendingDrop = { kind: carry.kind, zone: -1, before: "" }
                    applyDrop.restart()
                }
                Accessible.role: Accessible.Button
                Accessible.name: Translation.tr("Take %1 off the bar").arg(Translation.tr(IrisPieces.barLabel(carry.kind)))
            }
        }
    }
    Loader {
        id: spectrum
        readonly property string mode: String(Config.options?.iris?.bar?.spectrum ?? "off")
        active: zones.shelf && zones.visible && zones.island.playing && ["bars", "wave", "organic"].includes(mode)
            && !GameMode.visualizersSuppressed && IrisStyle.motionEnabled
        anchors.centerIn: parent
        width: zones.vertical ? zones.height : zones.width
        height: zones.lane
        rotation: zones.vertical ? 90 : 0
        sourceComponent: AudioVisualizerLayer {
            active: true
            CavaProcess { id: samples; active: spectrum.active }
            points: samples.points
            normalizationCeiling: samples.normalizationCeiling
            visualizerType: spectrum.mode
            spectrumColor: IrisStyle.visualizerTint(zones.island.artTint)
            spectrumColors: [spectrumColor, IrisStyle.secondaryAccent]
            spectrumOpacity: 0.28
            organicOpacity: spectrumOpacity
            barSpacing: zones.d * 2
            barRadius: IrisStyle.radiusChip
            pixelsPerBar: zones.d * 12
            waveMode: "line"
        }
    }

    GroupPlate { group: startGroup }
    GroupPlate { group: endGroup }

    Group {
        id: startGroup
        kinds: zones.entries[0]
        x: zones.vertical ? Math.round((zones.width - width) / 2) : zones.endInset
        y: zones.vertical ? zones.endInset : Math.round(zones.laneTop + (zones.lane - height) / 2 + zones.liftY)
    }
    Group {
        id: endGroup
        kinds: zones.entries[2]
        x: zones.vertical ? Math.round((zones.width - width) / 2) : Math.round(zones.width - zones.endInset - width)
        y: zones.vertical ? Math.round(zones.height - zones.endInset - height) : Math.round(zones.laneTop + (zones.lane - height) / 2 + zones.liftY)
    }
    Group {
        id: centerGroup
        kinds: zones.entries[1]
        readonly property real size: zones.alongOf(centerGroup)
        readonly property real along: Math.round(Math.max(zones.startEnd + 2 * zones.gap,
            Math.min(zones.endStart - 2 * zones.gap - size, (zones.length - size) / 2)))
        x: zones.vertical ? Math.round((zones.width - width) / 2) : centerGroup.along
        y: zones.vertical ? centerGroup.along : Math.round(zones.laneTop + (zones.lane - height) / 2 + zones.liftY)
    }

    Rectangle {
        id: caret
        readonly property bool shown: zones.landing !== null && zones.landing.zone >= 0
        visible: caret.shown
        z: 5
        readonly property real thin: Math.max(2, Math.round(3 * zones.d))
        x: zones.vertical ? Math.round((zones.width - zones.faceBox) / 2) : Math.round((caret.shown ? zones.landing.mark : 0) - caret.thin / 2)
        y: zones.vertical ? Math.round((caret.shown ? zones.landing.mark : 0) - caret.thin / 2)
            : Math.round(zones.laneTop + (zones.lane - zones.faceBox) / 2 + zones.liftY)
        width: zones.vertical ? zones.faceBox : caret.thin
        height: zones.vertical ? caret.thin : zones.faceBox
        radius: caret.thin / 2
        color: IrisStyle.accent
    }
    ShaderEffectSource {
        id: ghost
        visible: zones.liftedItem !== null && zones.lifted !== "island" && !zones.liftedItem.compactEdit
        z: 6
        sourceItem: ghost.visible ? zones.liftedItem?.item ?? null : null
        live: false
        hideSource: false
        width: zones.liftedItem?.width ?? 0
        height: zones.liftedItem?.height ?? 0
        x: zones.pointer.x - zones.grab.x
        y: zones.pointer.y - zones.grab.y
        opacity: zones.landing?.zone === -1 ? 0.35 : 1
    }
    Rectangle {
        visible: zones.lifted === "island" || (zones.liftedItem?.compactEdit ?? false)
        z: 6
        x: zones.pointer.x - zones.grab.x
        y: zones.pointer.y - zones.grab.y
        width: Math.max(zones.pieceSize, zones.liftedItem?.width ?? 0)
        height: Math.max(zones.pieceSize, zones.liftedItem?.height ?? 0)
        radius: IrisStyle.capsule(Math.min(width, height))
        color: IrisStyle.bodySurface
        IrisText {
            anchors.centerIn: parent
            text: Translation.tr(IrisPieces.barLabel(zones.lifted))
            width: Math.max(0, parent.width - 8 * zones.d)
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: IrisStyle.text
            font.pixelSize: IrisStyle.typeMeta
        }
    }

    component Platter: Rectangle {
        property bool lit: false
        anchors.fill: parent
        anchors.topMargin: zones.vertical ? 0 : zones.seatInset
        anchors.bottomMargin: zones.vertical ? 0 : zones.seatInset
        anchors.leftMargin: zones.vertical ? zones.seatInset : 0
        anchors.rightMargin: zones.vertical ? zones.seatInset : 0
        radius: Math.min(width, height) / 2
        property bool light: false
        color: IrisStyle.fillHoverOf(light ? IrisStyle.inkOnLight : IrisStyle.text)
        opacity: lit ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: IrisStyle.duration(120); easing.type: IrisStyle.feedbackEasing } }
    }

    // Air between what the bar carries and the pieces it took in: grouped by space, never by a box.
    Component {
        id: breathEntry
        Item {
            property string kind: ""
            implicitWidth: zones.vertical ? zones.faceBox : zones.gap * 2
            implicitHeight: zones.vertical ? zones.gap * 2 : zones.faceBox
            Rectangle {
                anchors.centerIn: parent
                visible: parent.kind === "divider"
                width: zones.vertical ? zones.faceBox * 0.55 : 1
                height: zones.vertical ? 1 : zones.faceBox * 0.55
                color: IrisStyle.hairlineStrong
            }
        }
    }

    Component {
        id: heartSlot
        Item {
            property string kind: ""
            implicitWidth: zones.vertical ? zones.thickness : zones.heartLength
            implicitHeight: zones.vertical ? zones.heartLength : zones.thickness
            IrisText {
                anchors.centerIn: parent
                visible: zones.island.heartEditingOnly
                text: Translation.tr("Island")
                color: IrisStyle.text
                font.pixelSize: IrisStyle.typeMeta
                rotation: zones.vertical ? 90 : 0
            }
        }
    }

    Component {
        id: panelEntry
        IrisIconButton {
            property string kind: ""
            property bool light: false
            foreground: light ? IrisStyle.inkOnLight : IrisStyle.text
            tooltip: Accessible.name
            materialIcon: IrisPieces.listGlyph(kind)
            implicitWidth: zones.pieceSize
            implicitHeight: zones.pieceSize
            Accessible.name: Translation.tr(IrisPieces.barLabel(kind))
            onClicked: {
                if (kind === "leftPanel") GlobalStates.toggleSidebarLeft(zones.screenName)
                else GlobalStates.toggleSidebarRight(zones.screenName)
            }
        }
    }

    Component {
        id: trafficEntry
        Item {
            id: rates
            property string kind: ""
            property bool light: false
            implicitWidth: zones.vertical ? zones.pieceSize : column.implicitWidth + 2 * Math.round(10 * zones.d)
            implicitHeight: zones.vertical ? column.implicitHeight + 2 * Math.round(8 * zones.d) : zones.pieceSize
            NetworkTraffic { id: traffic; active: rates.visible }
            TextMetrics { id: widest; font: up.font; text: zones.vertical ? "↑ 999.9M" : "↑ 999.9 MB/s" }
            component Rate: IrisText {
                width: widest.width
                horizontalAlignment: Text.AlignRight
                color: rates.light ? IrisStyle.inkOnLight : IrisStyle.text
                font.pixelSize: IrisStyle.typeFootnote
                font.features: ({ "tnum": 1 })
            }
            Column {
                id: column
                anchors.centerIn: parent
                Rate { id: up; text: "↑ " + traffic.formatRate(traffic.uploadBytesPerSecond, zones.vertical) }
                Rate { text: "↓ " + traffic.formatRate(traffic.downloadBytesPerSecond, zones.vertical) }
            }
        }
    }

    Component {
        id: appsEntry
        Flickable {
            id: apps
            property string kind: ""
            readonly property real limit: zones.length / 4
            implicitWidth: zones.vertical ? zones.pieceSize : Math.min(limit, buttons.implicitWidth)
            implicitHeight: zones.vertical ? Math.min(limit, buttons.implicitHeight) : zones.pieceSize
            contentWidth: buttons.implicitWidth
            contentHeight: buttons.implicitHeight
            clip: true
            readonly property string sortingConsumer: "irisBarApps:" + zones.screenName
            Component.onCompleted: CompositorService.setSortingConsumer(sortingConsumer, true)
            Component.onDestruction: CompositorService.setSortingConsumer(sortingConsumer, false)
            Grid {
                id: buttons
                rows: zones.vertical ? Math.max(1, appRows.count) : 1
                flow: Grid.TopToBottom
                Repeater {
                    id: appRows
                    model: IrisDockOrder.entries.filter(app => app.appId !== "SEPARATOR")
                    MouseArea {
                        id: button
                        required property var modelData
                        width: zones.pieceSize
                        height: width
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.appId
                        onClicked: IrisDockOrder.activate(modelData)
                        Rectangle {
                            anchors.fill: parent
                            radius: IrisStyle.capsule(height)
                            color: button.containsMouse ? IrisStyle.fillHover : "transparent"
                        }
                        SmartAppIcon {
                            anchors.centerIn: parent
                            icon: IrisPieces.appIcon(button.modelData.appId)
                            fallback: "application-x-executable"
                            iconSize: Math.round(zones.faceBox * 0.72)
                            width: iconSize
                            height: iconSize
                        }
                    }
                }
            }
        }
    }

    Component {
        id: pieceEntry
        Item {
            id: piece
            property string kind: ""
            property bool light: false
            property var backdrop: null
            readonly property bool inline: face.inline
            implicitWidth: zones.vertical ? zones.pieceSize : face.laneWidth
            implicitHeight: zones.pieceSize
            IrisBubbleFace {
                id: face
                anchors.fill: parent
                screenName: zones.screenName
                kind: piece.kind
                plated: true
                lane: !zones.vertical
                contentInset: Math.round((zones.pieceSize - zones.faceBox) / 2)
                plateInset: zones.seats && zones.vertical ? 0 : zones.seatInset
                plateSide: zones.seats && !zones.vertical ? 0 : zones.seatInset
                lightBackdrop: piece.light
                backdrop: piece.backdrop
                open: zones.island.pieceOpen(piece.kind, piece)
                hovered: pieceHover.hovered
                pressed: pieceTap.pressed
            }
            HoverHandler { id: pieceHover; enabled: !zones.arranging; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                id: pieceTap
                onTapped: {
                    if (IrisState.edit) {
                        IrisState.editSelection = ""
                        IrisState.editTarget = "island"
                        return
                    }
                    zones.island.activatePiece(piece.kind, piece)
                }
            }
            WheelHandler {
                enabled: piece.kind === "sound" || piece.kind === "mic"
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    const steps = zones.island.wheelSteps(event)
                    if (steps === 0) return
                    IrisState.quietLevels()
                    zones.island.stepLevel(piece.kind === "mic" ? "mic" : "volume", steps)
                }
            }
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr(IrisPieces.labelOf(piece.kind))
        }
    }

    Component {
        id: trayEntry
        Item {
            property string kind: ""
            property bool light: false
            property var backdrop: null
            implicitWidth: strip.width
            implicitHeight: strip.height
            IrisTrayStrip {
                id: strip
                cellSize: zones.pieceSize
                vertical: zones.vertical
                screenName: zones.screenName
                menuToward: zones.island.trayMenuToward
                onMenuShown: on => zones.island.trayMenus += on ? 1 : -1
            }
        }
    }

    Component {
        id: workspacesEntry
        Item {
            id: strip
            property string kind: ""
            property bool light: false
            property var backdrop: null
            readonly property color ink: strip.light ? IrisStyle.inkOnLight : IrisStyle.text
            readonly property var list: {
                const all = (NiriService.allWorkspaces ?? []).filter(ws => ws.output === zones.screenName)
                    .sort((a, b) => a.idx - b.idx)
                const windows = NiriService.windows ?? []
                const used = all.map(ws => windows.some(w => w.workspace_id === ws.id))
                return all.filter((ws, i) => ws.is_active || used[i] || i < all.length - 1)
                    .map(ws => ({ id: ws.id, active: ws.is_active, urgent: ws.is_urgent ?? false,
                        used: windows.some(w => w.workspace_id === ws.id) }))
            }
            readonly property real slot: Math.round((zones.named ? 24 : 14) * zones.d)
            readonly property real dot: Math.max(4, Math.round(6 * zones.d))
            readonly property real pad: Math.round(6 * zones.d)
            implicitWidth: strip.list.length === 0 ? 0 : zones.vertical ? zones.pieceSize : dots.implicitWidth + 2 * strip.pad
            implicitHeight: strip.list.length === 0 ? 0 : zones.vertical ? dots.implicitHeight + 2 * strip.pad : zones.pieceSize
            function step(by: int): void {
                const at = strip.list.findIndex(ws => ws.active)
                const next = strip.list[Math.max(0, Math.min(strip.list.length - 1, at + by))]
                if (next && !next.active) NiriService.switchToWorkspaceById(next.id)
            }
            property real wheel: 0
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    strip.wheel += event.angleDelta.y !== 0 ? event.angleDelta.y : event.pixelDelta.y * 4
                    const steps = Math.trunc(strip.wheel / 120)
                    if (steps === 0) return
                    strip.wheel -= steps * 120
                    strip.step(-steps)
                }
            }
            Grid {
                id: dots
                anchors.centerIn: parent
                columns: zones.vertical ? 1 : Math.max(1, strip.list.length)
                flow: zones.vertical ? Grid.TopToBottom : Grid.LeftToRight
                Repeater {
                    model: strip.list
                    delegate: Item {
                        id: space
                        required property var modelData
                        required property int index
                        readonly property real extent: space.modelData.active ? strip.slot + Math.round((zones.named ? 8 : 10) * zones.d) : strip.slot
                        readonly property int number: space.index + 1
                        width: zones.vertical ? zones.pieceSize : space.extent
                        height: zones.vertical ? space.extent : zones.pieceSize
                        Behavior on width { enabled: !zones.vertical; NumberAnimation { duration: IrisStyle.moveDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: IrisStyle.moveCurve } }
                        Behavior on height { enabled: zones.vertical; NumberAnimation { duration: IrisStyle.moveDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: IrisStyle.moveCurve } }
                        Rectangle {
                            anchors.centerIn: parent
                            readonly property real along: space.modelData.active ? space.extent - strip.slot + strip.dot : strip.dot
                            readonly property real chip: Math.round(22 * zones.d)
                            width: zones.named ? space.extent - Math.round(2 * zones.d) : zones.vertical ? strip.dot : along
                            height: zones.named ? Math.min(chip, zones.lane - Math.round(6 * zones.d)) : zones.vertical ? along : strip.dot
                            radius: height / 2
                            color: zones.named ? (space.modelData.active ? (zones.tonal ? IrisStyle.accent : IrisStyle.tintFill(IrisStyle.accent)) : spaceHover.hovered ? IrisStyle.fillHover : "transparent")
                                : space.modelData.active ? IrisStyle.markOn(IrisStyle.accent, strip.backdrop, strip.light, 3)
                                : space.modelData.urgent ? IrisStyle.markOn(IrisStyle.secondaryAccent, strip.backdrop, strip.light, 3)
                                : spaceHover.hovered ? strip.ink
                                : space.modelData.used ? (strip.light ? IrisStyle.inkOnLightMuted : IrisStyle.textSecondary)
                                : strip.light ? IrisStyle.inkOnLightFaint : IrisStyle.textTertiary
                            Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
                        }
                        IrisText {
                            visible: zones.named
                            anchors.centerIn: parent
                            text: String(space.number)
                            font.pixelSize: IrisStyle.typeMeta
                            font.weight: IrisStyle.weight(space.modelData.active ? Font.Bold : Font.DemiBold)
                            font.features: { "tnum": 1 }
                            color: space.modelData.active ? (zones.tonal ? IrisStyle.inkOnAccent : IrisStyle.markOn(IrisStyle.accent, strip.backdrop, strip.light, 4.5))
                                : space.modelData.urgent ? IrisStyle.secondaryAccent
                                : space.modelData.used || spaceHover.hovered ? IrisStyle.text : IrisStyle.textTertiary
                            Behavior on color { ColorAnimation { duration: IrisStyle.duration(140); easing.type: IrisStyle.feedbackEasing } }
                        }
                        HoverHandler { id: spaceHover; enabled: !zones.arranging; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: if (!space.modelData.active) NiriService.switchToWorkspaceById(space.modelData.id) }
                    }
                }
            }
            Accessible.role: Accessible.PageTabList
            Accessible.name: Translation.tr("Workspaces")
        }
    }

    Component {
        id: windowEntry
        Item {
            id: current
            property string kind: ""
            property bool light: false
            property var backdrop: null
            readonly property var window: {
                const ws = (NiriService.allWorkspaces ?? []).find(w => w.output === zones.screenName && w.is_active)
                if (!ws) return null
                const onWorkspace = (NiriService.windows ?? []).filter(w => w.workspace_id === ws.id)
                return onWorkspace.find(w => w.id === ws.active_window_id) ?? null
            }
            readonly property string title: String(current.window?.title ?? "")
            // The app leads by name on a shelf (a menu bar's habit); the title follows a step quieter.
            readonly property string appName: {
                const id = String(current.window?.app_id ?? "")
                const tail = id.split(".").pop() ?? id
                return tail.length === 0 ? "" : tail.charAt(0).toUpperCase() + tail.slice(1)
            }
            readonly property real iconSize: Math.round(18 * zones.d)
            readonly property real pad: Math.round(8 * zones.d)
            readonly property real maxTitle: Math.round(Math.min(280 * zones.d, zones.length * 0.22))
            implicitWidth: !current.window ? 0 : zones.vertical ? zones.pieceSize
                : current.pad * 2 + current.iconSize + (label.text.length > 0 ? Math.round(8 * zones.d) + Math.min(current.maxTitle, label.implicitWidth) : 0)
            implicitHeight: !current.window ? 0 : zones.vertical ? zones.pieceSize : zones.pieceSize
            SmartAppIcon {
                id: icon
                x: zones.vertical ? Math.round((parent.width - width) / 2) : current.pad
                anchors.verticalCenter: parent.verticalCenter
                icon: IrisPieces.appIcon(String(current.window?.app_id ?? ""))
                fallback: "application-x-executable"
                iconSize: current.iconSize
            }
            IrisText {
                id: label
                visible: !zones.vertical
                anchors.left: icon.right
                anchors.leftMargin: Math.round(8 * zones.d)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(current.maxTitle, implicitWidth)
                text: zones.named && current.appName.length > 0
                    ? current.appName + (current.title.length > 0 && current.title !== current.appName ? "  <font color=\"" + IrisStyle.textSecondary + "\">" + current.title.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</font>" : "")
                    : current.title
                textFormat: zones.named ? Text.StyledText : Text.PlainText
                color: current.light ? IrisStyle.inkOnLight : IrisStyle.text
                font.pixelSize: IrisStyle.typeLabel
                font.weight: IrisStyle.weight(zones.named ? Font.DemiBold : Font.Medium)
                elide: Text.ElideRight
            }
            Accessible.role: Accessible.StaticText
            Accessible.name: current.title
        }
    }

    Component {
        id: timeEntry
        Item {
            id: time
            property string kind: ""
            property bool light: false
            property var backdrop: null
            readonly property real pad: Math.round(10 * zones.d)
            implicitWidth: zones.vertical ? zones.pieceSize : row.implicitWidth + 2 * time.pad
            implicitHeight: zones.vertical ? column.implicitHeight + 2 * time.pad : zones.pieceSize
            Platter { lit: timeHover.hovered; light: time.light }
            Row {
                id: row
                visible: !zones.vertical
                anchors.centerIn: parent
                spacing: Math.round(8 * zones.d)
                DateMark {
                    visible: zones.clockStyle === "dateTime"
                    anchors.verticalCenter: parent.verticalCenter
                    pixelSize: IrisStyle.typeMeta * zones.clockScale
                    dayColor: IrisStyle.markOn(zones.clockAccent, time.backdrop, time.light, 4.5)
                    inkColor: time.light ? IrisStyle.inkOnLightMuted : IrisStyle.muted
                }
                IrisClock {
                    anchors.verticalCenter: parent.verticalCenter
                    pixelSize: IrisStyle.typeHeadline * zones.clockScale
                    color: time.light ? IrisStyle.inkOnLight : IrisStyle.text
                    separatorColor: IrisStyle.markOn(zones.clockAccent, time.backdrop, time.light, 3)
                }
            }
            IslandStackedClock {
                id: column
                visible: zones.vertical
                anchors.centerIn: parent
                pixelSize: IrisStyle.typeHeadline * zones.clockScale
                accent: zones.clockAccent
                showDay: zones.clockStyle === "dateTime"
            }
            HoverHandler { id: timeHover; enabled: !zones.arranging; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: zones.island.openPage("desktop", true, time) }
            Accessible.role: Accessible.Button
            Accessible.name: DateTime.timeDisplay
        }
    }
}

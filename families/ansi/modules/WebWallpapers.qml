pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ansi.style
import qs.modules.ansi.state

// Wallpapers from the web, beside the picture they would make: found by words or, with none, what each catalog has on
// top. Only what anyone can have on screen shows (Wallhaven.safeImages).
FocusScope {
    id: root
    property bool active: true
    property bool live: true
    property int listCols: 34
    property string provider: Wallhaven.pickedProviderIds[0] ?? "wallhaven"
    readonly property var sources: Array.from(Wallhaven.pickedProviderIds ?? [])
    readonly property bool moving: Wallhaven.isLive(root.provider)
    readonly property var answers: Array.from(Wallhaven.responses ?? []).filter(answer => answer && answer.provider === root.provider)
    readonly property var images: Wallhaven.safeImages(root.provider, false)
    readonly property int page: root.answers.reduce((top, answer) => Math.max(top, Number(answer.page) || 1), 0)
    readonly property int lastPage: root.answers.reduce((top, answer) => Math.max(top, Number(answer.lastPage) || 0), 0)
    readonly property bool spent: root.lastPage > 0 && root.page >= root.lastPage || root.answers.some(answer => Number(answer.page) > 1 && (answer.images ?? []).length === 0)
    readonly property bool searching: Wallhaven.runningRequests > 0
    readonly property string told: { const said = root.answers.filter(answer => answer.message); return said.length > 0 ? String(said[said.length - 1].message) : "" }
    readonly property var here: root.images[grid.currentIndex] ?? null
    property string waiting: ""
    signal worn()
    function keyOf(image: var): string { return root.provider + ":" + String(image?.id ?? "") }

    function search(page: int, fresh: bool): void {
        if (!Network.online) return
        const words = find.text.trim()
        const tags = words.length === 0 ? [] : root.moving ? [words] : words.split(/\s+/)
        const screen = root.Window.window?.screen
        const width = screen?.width ?? 1920
        const height = screen?.height ?? 1080
        if (fresh) { Wallhaven.beginSearch(); grid.currentIndex = 0; grid.positionViewAtBeginning() }
        Wallhaven.makeRequest(root.provider === "wallhaven" ? tags.concat(Wallhaven.wallhavenExclusions) : tags, false, root.moving ? 36 : Config.options?.wallhaven?.limit ?? 24, page, "111", undefined, root.provider,
            root.moving ? { mode: "any" } : { mode: "auto", width, height, ratioCode: "", aspect: width / Math.max(1, height) }, root.moving ? undefined : "toplist:1M")
    }
    function more(): void { if (!root.searching && root.page > 0 && !root.spent) root.search(root.page + 1, false) }
    function turn(by: int): void {
        const at = root.sources.indexOf(root.provider)
        root.provider = root.sources[(at + by + root.sources.length) % root.sources.length]
    }
    function use(image: var): void {
        if (!image || Wallhaven.fetchingKey.length > 0) return
        root.waiting = root.keyOf(image)
        Wallhaven.fetch({ key: root.waiting, provider: root.provider, id: String(image.id ?? ""), video: image.is_video === true, ext: String(image.file_ext ?? image.file_type ?? "").replace(/^image\//, ""),
            slug: String(image.slug ?? ""), file: String(image.file_url ?? ""), file4k: String(image.file_url_4k ?? "") }, true)
    }
    // Words still being written are searched; what was found is worn.
    function enter(): void { if (delay.running) { delay.stop(); root.search(1, true) } else root.use(root.here) }
    function key(event: var): bool {
        if (event.modifiers & Qt.ControlModifier && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) { root.turn(event.key === Qt.Key_Left ? -1 : 1); return true }
        switch (event.key) {
        case Qt.Key_Down: grid.moveCurrentIndexDown(); return true
        case Qt.Key_Up: grid.moveCurrentIndexUp(); return true
        case Qt.Key_Left: grid.moveCurrentIndexLeft(); return true
        case Qt.Key_Right: grid.moveCurrentIndexRight(); return true
        case Qt.Key_PageDown: case Qt.Key_PageUp: grid.currentIndex = Math.max(0, Math.min(grid.count - 1, grid.currentIndex + (event.key === Qt.Key_PageDown ? 6 : -6))); return true
        case Qt.Key_Return: case Qt.Key_Enter: root.enter(); return true
        }
        return false
    }
    // A catalog asked for by its name, with its words.
    function take(): bool {
        const asked = AnsiState.asked
        if (!asked || !Wallhaven.wallpaperProviderIds.includes(asked.source)) return false
        AnsiState.asked = null
        find.text = asked.words
        if (root.provider === asked.source) root.search(1, true)
        else root.provider = asked.source
        return true
    }
    Connections { target: AnsiState; function onAskedChanged(): void { Qt.callLater(root.take) } }
    onProviderChanged: root.search(1, true)
    Component.onCompleted: { if (!root.take()) root.search(1, true); find.input.forceActiveFocus() }
    Component.onDestruction: Wallhaven.clearResponses()
    Timer { id: delay; interval: 450; onTriggered: root.search(1, true) }
    Connections {
        target: Wallhaven
        function onFetched(key: string, path: string): void { if (key === root.waiting) { root.waiting = ""; Wallpapers.select(path); root.worn() } }
        function onFetchFailed(key: string): void { if (key === root.waiting) { root.waiting = ""; AnsiState.told(Translation.tr("Wallpapers"), Translation.tr("Download failed")) } }
    }

    TField {
        id: find
        width: root.listCols * Tui.cw
        placeholder: Translation.tr("Search %1").arg(Wallhaven.providerName(root.provider))
        onEdited: delay.restart()
        onEntered: root.enter()
        input.Keys.priority: Keys.BeforeItem
        input.Keys.onPressed: event => {
            const across = event.key === Qt.Key_Left || event.key === Qt.Key_Right
            if (!across || event.modifiers & Qt.ControlModifier || find.text.length === 0 || find.input.cursorPosition === find.text.length && event.key === Qt.Key_Right) event.accepted = root.key(event)
        }
    }
    GridView {
        id: grid
        y: Tui.ch * 2
        width: root.listCols * Tui.cw
        height: Math.max(1, Math.floor((parent.height - y) / cellHeight)) * cellHeight
        cellWidth: Math.floor(root.listCols / 2) * Tui.cw
        cellHeight: Tui.ch * 5
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        highlightFollowsCurrentItem: false
        cacheBuffer: Tui.ch * 10
        model: root.images
        onCurrentIndexChanged: { grid.positionViewAtIndex(grid.currentIndex, GridView.Contain); if (grid.count > 0 && grid.currentIndex >= grid.count - 4) root.more() }
        onAtYEndChanged: if (grid.atYEnd && grid.count > 0) root.more()
        delegate: THand {
            id: cell
            required property var modelData
            required property int index
            readonly property bool on: grid.currentIndex === cell.index
            readonly property bool busy: root.waiting.length > 0 && root.waiting === root.keyOf(cell.modelData)
            width: grid.cellWidth
            height: grid.cellHeight
            Accessible.role: Accessible.Button
            Accessible.name: String(cell.modelData.title ?? cell.modelData.slug ?? cell.modelData.id ?? "")
            onMoved: grid.currentIndex = cell.index
            onClicked: { grid.currentIndex = cell.index; root.use(cell.modelData) }
            CatalogImageSource { id: small; remote: String(cell.modelData.preview_url ?? cell.modelData.sample_url ?? "") }
            Rectangle { anchors.fill: thumb; color: Tui.track }
            Rectangle { x: thumb.x - 3; width: 3; y: thumb.y; height: thumb.height; visible: cell.on; color: Tui.accent }
            TPicture {
                id: thumb
                x: Tui.cw
                width: parent.width - Tui.cw * 2
                height: parent.height - Tui.ch
                source: small.resolved
                grain: 0.5
                answers: false
                clear: cell.on
            }
            TText { y: thumb.height - Tui.ch; x: Tui.cw * 2; visible: cell.modelData.is_video === true; say: "|>"; color: Tui.accent; font.bold: true }
            TGauge { visible: cell.busy; x: Tui.cw; y: thumb.height - Tui.ch; width: Tui.snapW(thumb.width); value: Math.max(0.04, Wallhaven.fetchProgress) }
        }
    }
    TText {
        anchors.centerIn: grid
        width: grid.width - Tui.cw * 2
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        visible: root.images.length === 0
        label: true
        say: !Network.online ? Translation.tr("No connection") : root.searching ? Translation.tr("Searching…") : root.told.length > 0 ? root.told : Translation.tr("Nothing like that")
        color: Tui.dim
    }
    CatalogImageSource { id: large; remote: rested.image ? String(rested.image.sample_url ?? rested.image.preview_url ?? "") : "" }
    Timer { id: rested; property var image: null; interval: 120; onTriggered: { rested.image = root.here; settled.steady = false; settled.restart() } }
    Timer { id: settled; property bool steady: false; interval: 420; onTriggered: steady = true }
    onHereChanged: rested.restart()
    TPicture {
        x: (root.listCols + 2) * Tui.cw
        width: root.width - x
        height: (Tui.rows(root.height) - 2) * Tui.ch
        source: large.resolved
        clear: settled.steady
    }
    TText {
        x: (root.listCols + 2) * Tui.cw
        y: (Tui.rows(root.height) - 1) * Tui.ch
        width: root.width - x - Tui.cw * 22
        say: root.here ? [String(root.here.title ?? root.here.slug ?? root.here.id ?? ""), root.here.width ? root.here.width + "x" + root.here.height : ""].filter(part => part).join("  ") : ""
        color: Tui.soft
    }
    TButton {
        anchors.right: parent.right
        y: (Tui.rows(root.height) - 1) * Tui.ch
        focusable: false
        enabled: root.here !== null && root.waiting.length === 0
        label: root.waiting.length > 0 ? Math.round(Wallhaven.fetchProgress * 100) + "%" : Translation.tr("Wear it")
        onClicked: root.use(root.here)
    }
}

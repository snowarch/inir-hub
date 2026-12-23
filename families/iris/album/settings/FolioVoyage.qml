pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.iris.prism.core

// A cover on its way between Home's card and its page's head: one drawing that changes place and size, over a page that
// already stands complete under it. It takes no input, and another page or reduced motion ends it at once.
Item {
    id: root
    property string chapter: ""
    property rect from
    property rect to
    property real fromRadius: 0
    property real toRadius: 0
    property bool homeward: false
    // The page opens on a picture of its own: the drawing melts into it, or rises out of it on the way back.
    property bool dissolves: false
    property real t: 0
    readonly property bool travelling: root.chapter.length > 0
    readonly property bool outward: root.travelling && !root.homeward
    // Where it lands: (chapter, homeward) => { place, radius, dissolves } once the page is laid out, or null.
    property var landing: null
    clip: true

    function frame(item: Item): rect { return item ? item.mapToItem(root, 0, 0, item.width, item.height) : Qt.rect(0, 0, 0, 0) }
    function seen(place: rect): bool { return place.width > 0 && place.y < root.height && place.y + place.height > 0 }
    function depart(chapter: string, place: rect, radius: real, homeward: bool, dissolves: bool): void {
        root.cancel()
        if (!PrismTheme.motion || !root.seen(place)) return
        root.from = place
        root.to = place
        root.fromRadius = radius
        root.homeward = homeward
        root.dissolves = dissolves
        root.t = 0
        root.chapter = chapter
        aim.restart()
    }
    function cancel(): void {
        aim.stop()
        way.stop()
        root.chapter = ""
    }
    // The page is laid out in the frame it arrives: only then is its place known.
    Timer {
        id: aim
        interval: 16
        onTriggered: {
            const end = root.landing ? root.landing(root.chapter, root.homeward) : null
            if (!end || !root.seen(end.place)) { root.cancel(); return }
            root.to = end.place
            root.toRadius = end.radius
            root.dissolves = root.dissolves || end.dissolves
            way.restart()
        }
    }
    NumberAnimation { id: way; target: root; property: "t"; from: 0; to: 1; duration: PrismTheme.ms(480); easing.type: Easing.OutQuint; onFinished: root.cancel() }

    function between(a: real, b: real): real { return a + (b - a) * root.t }
    Loader {
        active: root.travelling
        sourceComponent: FolioSectionArt {
            chapter: root.chapter
            x: Math.round(root.between(root.from.x, root.to.x))
            y: Math.round(root.between(root.from.y, root.to.y))
            width: Math.round(root.between(root.from.width, root.to.width))
            height: Math.round(root.between(root.from.height, root.to.height))
            radius: root.between(root.fromRadius, root.toRadius)
            opacity: !root.dissolves ? 1 : Math.min(1, 1.3 * (root.homeward ? root.t : 1 - root.t))
        }
    }
}

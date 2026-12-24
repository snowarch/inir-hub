import QtQuick
import QtTest
import "../niriStrip.js" as Strip

// Run with: QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input components/zen-surface/tests/tst_strip.qml
// The expected numbers are those of Niri 26.04 on a 2560x1440 screen with a 62 px bar at the top and 25 px gaps.
TestCase {
    name: "NiriStrip"

    readonly property var look: ({ gap: 25, center: "never", centerSingle: true,
        area: { x: 0, y: 62, w: 2560, h: 1378 }, screen: { w: 2560, h: 1440 } })
    readonly property real full: 2510
    readonly property real half: 1242.5

    function win(id: int, column: int, width: real, height: var, row: var): var {
        return { id: id, is_floating: false, layout: { pos_in_scrolling_layout: [column, row ?? 1], tile_size: [width, height ?? 1328] } }
    }
    function run(steps: var, options: var): var {
        const use = Object.assign({}, look, options ?? {})
        let state = null, columns = []
        for (const step of steps) {
            columns = Strip.columnsOf(step[0], use)
            state = Strip.advance(state, columns, step[1], use)
        }
        return { state: state, at: Strip.place(columns, state, use) }
    }

    function test_oneFullColumn() {
        const made = run([[[win(1, 1, full)], 1]])
        compare(made.at[1].x, 25)
        compare(made.at[1].y, 87)
        verify(made.state.known)
    }
    function test_loneHalfColumnIsCentred() {
        compare(run([[[win(1, 1, half)], 1]]).at[1].x, (2560 - half) / 2)
        compare(run([[[win(1, 1, half)], 1]], { centerSingle: false }).at[1].x, 25)
    }
    function test_focusMovesBetweenHalfAndFull() {
        const both = [win(1, 1, half), win(2, 2, full)]
        const right = run([[both, 2]])
        compare(right.at[2].x, 25)
        verify(right.state.known)
        const left = run([[both, 2], [both, 1]])
        compare(left.at[1].x, 25)
        compare(left.at[2].x, 25 + half + 25)
        verify(left.state.known)
    }
    function test_visibleNeighbourDoesNotScroll() {
        const three = [win(1, 1, half), win(2, 2, half), win(3, 3, half)]
        const made = run([[three, 1], [three, 3], [three, 2]])
        compare(made.at[2].x, 25)
        compare(made.at[3].x, 25 + half + 25)
    }
    function test_floatingFocusKeepsTheView() {
        const both = [win(1, 1, half), win(2, 2, full)]
        compare(run([[both, 2], [both, 99]]).at[2].x, 25)
    }
    function test_middleOfALongStripIsNotKnown() {
        const four = [1, 2, 3, 4].map(id => win(id, id, half))
        verify(!run([[four, 3]]).state.known)
        verify(run([[four, 1], [four, 3]]).state.known)
    }
    function test_closingRestoresTheView() {
        const two = [win(1, 1, half), win(2, 2, half)]
        const made = run([[two, 1], [two, 2], [two.concat([win(3, 3, half)]), 3], [two, 2]])
        compare(made.at[1].x, 25)
        compare(made.at[2].x, 25 + half + 25)
    }
    function test_rowsStackUnderTheBar() {
        const made = run([[[win(1, 1, full, 651.5, 1), win(2, 1, full, 651.5, 2)], 2]])
        compare(made.at[1].y, 87)
        compare(made.at[2].y, 87 + 651.5 + 25)
    }
    function test_maximizedAndFullscreen() {
        const wide = run([[[win(1, 1, 2560, 1378)], 1]])
        compare(wide.at[1].x, 0)
        compare(wide.at[1].y, 62)
        const over = run([[[win(1, 1, 2560, 1440)], 1]])
        compare(over.at[1].x, 0)
        compare(over.at[1].y, 0)
    }
    function test_centreAlways() {
        const both = [win(1, 1, half), win(2, 2, half)]
        compare(run([[both, 2]], { center: "always" }).at[2].x, (2560 - half) / 2)
    }
    function test_barAtTheSide() {
        const side = { area: { x: 62, y: 0, w: 2498, h: 1440 } }
        const made = run([[[win(1, 1, 2448, 1390)], 1]], side)
        compare(made.at[1].x, 87)
        compare(made.at[1].y, 25)
    }

    // What Niri 26.04 says of a floating window at rest, while the mouse carries it, and once it is let go.
    function test_floatingWindowStandsWhereNiriSays() {
        const floating = at => ({ id: 4, is_floating: true, layout: { pos_in_scrolling_layout: null, tile_size: [1100, 900],
            window_size: [1100, 900], tile_pos_in_workspace_view: at, window_offset_in_tile: [2, 3] } })
        compare(Strip.stand(floating([909, 162]), undefined, null), { x: 911, y: 165, w: 1100, h: 900 })
        compare(Strip.stand(floating(null), undefined, null), null)
    }
    function test_tiledWindowWaitsForACertainView() {
        const tiled = { id: 1, is_floating: false, layout: { window_size: [1242, 1328], tile_pos_in_workspace_view: null } }
        const place = { x: 25, y: 87, w: 1242, h: 1328 }
        compare(Strip.stand(tiled, place, { known: true }), { x: 25, y: 87, w: 1242, h: 1328 })
        compare(Strip.stand(tiled, place, { known: false }), null)
    }

    function test_coversWhatStandsUnderIt() {
        const at = { x: 100, y: 100, w: 400, h: 300 }
        const tile = { x: 450, y: 0, w: 800, h: 900 }, aside = { x: 500, y: 0, w: 800, h: 900 }
        verify(!Strip.covers(1, at, [{ id: 1, floating: true, at: at }], 1))
        verify(Strip.covers(1, at, [{ id: 2, floating: false, at: tile }], 1))
        verify(!Strip.covers(1, at, [{ id: 2, floating: false, at: aside }], 1))
        // Not certain where it is: rather Niri's glass than none.
        verify(Strip.covers(1, at, [{ id: 2, floating: false, at: null }], 1))
        // A floating window that has the focus is above, a tiled one never is.
        verify(!Strip.covers(1, at, [{ id: 2, floating: true, at: tile }], 2))
        verify(Strip.covers(1, at, [{ id: 2, floating: false, at: tile }], 2))
        verify(Strip.covers(1, at, [{ id: 2, floating: true, at: tile }], 1))
    }
    function test_panesThatCanStayInTheOverview() {
        const screen = { w: 1000, h: 600 }, at = (x, y, w, h) => ({ x: x, y: y, w: w, h: h })
        const wide = Strip.shareable([{ id: 1, at: at(0, 40, 500, 560) }, { id: 2, at: at(500, 40, 500, 560) },
            { id: 3, at: at(1, 40, 500, 560) }, { id: 4, at: at(200, 40, 500, 560) }, { id: 5, at: at(800, 40, 500, 560) }, { id: 6, at: null }], screen)
        compare(wide.kept, [1, 2, 3])
        compare(wide.drawn.map(spot => spot.id), [1, 2])
    }
    function test_theRoomTheBarsTakeIsNirisWord() {
        compare(Strip.settle(0, 60, 100, false), { near: 40, far: 60 })
        compare(Strip.settle(50, 0, 120, true), { near: 50, far: 70 })
        compare(Strip.settle(50, 10, 0, false), { near: 0, far: 0 })
        compare(Strip.settle(50, 10, -1, false), { near: 50, far: 10 })
    }
    function test_aDesktopOverThePanesIsSeen() {
        const list = names => JSON.stringify(names.map(name => ({ namespace: "quickshell:" + name, output: "A", layer: "Bottom" })))
        verify(Strip.under(list(["zen-surface", "background"]), "A"))
        verify(Strip.under(list(["zen-surface", "wBackground"]), "A"))
        verify(!Strip.under(list(["background", "zen-surface"]), "A"))
        verify(!Strip.under(list(["zen-surface", "background"]), "B"))
        verify(!Strip.under("", "A"))
    }
}

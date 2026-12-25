import QtQuick
import QtTest
import "../defaults.js" as Defaults
import "../zenSheet.js" as Sheet

TestCase {
    name: "Defaults"

    QtObject { id: look; property real veil: 0; property string page: "clear"; property bool tabs: false }
    readonly property bool altered: Defaults.changed(look, Defaults.look, ["veil", "page", "tabs"])

    function test_aSettingGoesBack() {
        verify(!altered)
        look.veil = 0.6; look.tabs = true
        verify(altered)
        const then = Defaults.taken(look, ["veil", "tabs"])
        Defaults.put(look, Defaults.look, ["veil"])
        compare(look.veil, 0); compare(look.tabs, true); verify(altered)
        Defaults.put(look, Defaults.look, ["tabs"])
        verify(!altered)
        Defaults.put(look, then, Object.keys(then))
        compare(look.veil, 0.6); compare(look.tabs, true)
        Defaults.put(look, Defaults.look, ["veil", "tabs"])
    }
    function test_listsAreComparedByWhatIsInThem() {
        const lists = { apps: ["zen"] }
        verify(!Defaults.changed({ apps: ["zen"] }, lists, ["apps"]))
        verify(Defaults.changed({ apps: ["zen", "foot"] }, lists, ["apps"]))
        const holder = { apps: [] }
        Defaults.put(holder, lists, ["apps"])
        holder.apps.push("foot")
        compare(lists.apps.length, 1)
    }
    function test_theDefaultsMakeASheet() {
        const css = Sheet.text(Defaults.look)
        verify(!css.includes("undefined") && !css.includes("NaN") && !css.includes("::before") && !css.includes("scale"))
    }
}

import QtQuick
import QtTest
import "../niriRule.js" as Rule

// Run with: QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input components/zen-surface/tests/tst_rule.qml
TestCase {
    name: "NiriRule"

    readonly property var tint: ({ r: 0, g: 0.2, b: 1, a: 0.45 })
    readonly property var highlight: ({ r: 1, g: 1, b: 1 })
    function win(app: string, title: string, floating: bool): var { return { app: app, title: title, floating: floating } }
    function made(windows: var, others: var, material: int): string { return Rule.text(windows, others, tint, highlight, material) }

    function test_appsAreMatchedByTheirWholeName() {
        const text = made([win("zen", "a", true), win("org.gnome.Nautilus", "b", true)], [], 6)
        verify(text.includes('match app-id=r#"^zen$"# is-floating=true'))
        verify(text.includes('match app-id=r#"^org\\.gnome\\.Nautilus$"# is-floating=true'))
        verify(text.includes('color "#0033ff73"')) // literal: the rule's own text
    }
    function test_nothingToDoMakesNoRule() {
        verify(!made([], [win("zen", "a", true)], 0).includes("window-rule"))
        verify(!made([win('a"# }', "a", true)], [], 0).includes("window-rule"))
    }
    function test_titlesTellWindowsOfOneAppApart() {
        const pip = win("zen", "Picture-in-Picture (1)", true)
        verify(made([pip], [win("zen", "Page", true)], 0).includes('title=r#"^Picture-in-Picture \\(1\\)$"#'))
        verify(!made([pip], [win("zen", "Page", false)], 0).includes("title="))
        verify(!made([pip], [win("foot", "Page", true)], 0).includes("title="))
    }
    function test_aTiledWindowGetsTheWallpaperOnly() {
        verify(made([win("zen", "a", false)], [], 0).includes("xray true"))
        verify(made([win("zen", "a", true)], [], 0).includes("xray false"))
    }
    function test_panesSeenThroughOtherWindows() {
        const still = Rule.text([], [win("zen", "a", true)], tint, highlight, 0, ["zen", "foot"])
        verify(still.includes('match app-id=r#"^zen$"#\n    match app-id=r#"^foot$"#\n'))
        verify(still.includes("blur false; xray true"))
        verify(still.includes("layer-rule"))
        // Dragged, no window behind is to come into sight either.
        verify(!Rule.text([win("zen", "a", true)], [], tint, highlight, 0, ["zen"]).includes("blur true; xray false"))
        verify(!made([win("zen", "a", true)], [], 0).includes("layer-rule"))
    }
    function test_everyMaterialHasALookOfItsOwn() {
        const texts = [0, 1, 2, 3, 4, 5, 6].map(material => made([win("zen", "a", true)], [], material))
        compare(new Set(texts).size, 7)
    }
    function test_onlyALiveLineCounts() {
        const line = 'include optional=true "~/.local/share/inir/plugins/zen-surface/niri.kdl"'
        verify(Rule.included("layout {}\n" + line + "\n"))
        verify(!Rule.included("layout {}\n// " + line + "\n"))
        verify(!Rule.included('include "other.kdl"\n'))
    }
    function test_liquidIsBlurredLightly() {
        const liquid = Rule.text([win("zen", "a", false)], [], tint, highlight, 5, ["zen"])
        verify(liquid.includes("blur true; xray true") && liquid.includes("blur { passes 2; offset 1; }"))
        verify(!Rule.text([win("zen", "a", false)], [], tint, highlight, 1, ["zen"]).includes("passes"))
        verify(!Rule.text([], [win("zen", "a", false)], tint, highlight, 5, ["zen"]).includes("passes"))
    }
}

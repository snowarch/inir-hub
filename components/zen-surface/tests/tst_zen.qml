import QtQuick
import QtTest
import "../zenFiles.js" as Zen
import "../zenSheet.js" as Sheet

TestCase {
    name: "ZenFiles"
    readonly property string url: "file:///home/a/zen-surface/zen.css"

    function test_profile() {
        compare(Zen.profileOf("[Profile0]\nPath=a b\nDefault=1\n[Profile1]\nPath=c\n"), "a b")
        compare(Zen.profileOf("[Profile0]\nPath=x\nDefault=1\n\n[InstallAB]\nDefault=own (release)\nLocked=1\n"), "own (release)")
        compare(Zen.profileOf("[Profile0]\nPath=only\n"), "only")
        compare(Zen.profileOf(""), "")
    }
    function test_theirOwnPrefsStay() {
        const own = 'user_pref("a", 1);\nuser_pref("b", "x")'
        const on = Zen.prefsWith(own, Zen.names, "on")
        verify(on.startsWith(own + "\n"))
        compare(Zen.lacking(on), [])
        compare(Zen.prefsWith(on, Zen.names, "on"), on)
        compare(Zen.prefsWith(on, [], "off"), own + "\n")
        compare(Zen.withoutBlock(on + 'user_pref("c", 2);\n'), own + '\nuser_pref("c", 2);\n')
    }
    function test_onlyWhatWasOtherwiseIsGivenBack() {
        const had = 'user_pref("zen.widget.linux.transparency", true);\n'
        const gave = Zen.lacking(had)
        verify(!gave.includes("zen.widget.linux.transparency"))
        verify(gave.includes("zen.view.grey-out-inactive-windows"))
        const off = Zen.prefsWith(Zen.prefsWith(had, Zen.names, "on"), gave, "off")
        verify(off.startsWith(had))
        verify(off.includes('user_pref("browser.tabs.allow_transparent_browser", false);'))
        verify(off.includes('user_pref("zen.view.grey-out-inactive-windows", true);'))
    }
    function test_sheet() {
        const own = "#a { color: red; } /* theirs */\n"
        const on = Zen.sheetWith(own, url)
        verify(on.startsWith("@import url(\"" + url + "\")"))
        compare(Zen.sheetWith(on, url), on)
        compare(Zen.sheetWith(on, ""), own)
        compare(Zen.sheetWith("", ""), "")
        verify(Zen.sheetWith('@charset "UTF-8";\n' + own, url).startsWith('@charset "UTF-8";\n@import'))
        compare(Zen.sheetWith('@import url("other.css");\n', ""), '@import url("other.css");\n')
    }

    readonly property var plain: ({ veil: 0.35, colour: "", page: "clear", shadow: false, sidebar: true, glance: true,
        pictureWhen: "off", picture: "", logoStyle: "off", logo: "", compact: "zen", tabs: false, address: false, swipe: false, pace: "smooth" })
    function made(change: var): string { return Sheet.text(Object.assign({}, plain, change)) }

    function test_whatIsOffIsNotWritten() {
        const css = made({})
        verify(css.includes("--zen-transparent-browser-background: transparent"))
        for (const part of ["::before", "zen-empty-tab", "zen-compact-mode", "transition: scale"]) verify(!css.includes(part), part)
        verify(!made({ page: "zen" }).includes("--zen-transparent-browser-background"))
        verify(made({ colour: "#102030", veil: 0.5 }).includes("rgb(16 32 48 / 0.50)")) // literal: a test's own value, never drawn
    }
    function test_everyPart() {
        verify(made({ pictureWhen: "full", picture: "/a b.png", pictureBlur: 3 }).includes('@media (display-mode: fullscreen) {\n#main-window::before'))
        verify(made({ pictureWhen: "always", picture: "/a b.png" }).includes('url("file:///a%20b.png")'))
        verify(!made({ pictureWhen: "always", picture: "" }).includes("::before"))
        verify(made({ logoStyle: "turned", logo: "https://a.b/c.png", logoSize: 80, logoOpacity: 1 }).includes("invert(1)"))
        verify(made({ compact: "push", compactWidth: 200 }).includes("translate: -210px"))
        verify(made({ compact: "mask", compactWidth: 200 }).includes("to left, transparent 210px"))
        verify(made({ tabs: true }).includes("deck-selected"))
        verify(made({ swipe: true, pace: "none of these" }).includes("0.25s"))
        const all = made({ pictureWhen: "full", picture: "/a", logoStyle: "turned", logo: "/a", compact: "mask", tabs: true, address: true, swipe: true })
        compare(all.split("{").length, all.split("}").length)
        verify(!all.includes("NaN") && !all.includes("undefined"))
    }
    function test_theAddressBar() {
        verify(!made({}).includes("urlbar"))
        const css = made({ bar: true, barVeil: 0.25, barFade: true, barFadeBy: 1 })
        verify(css.includes("rgb(15 16 19 / 0.25)") && css.includes("underlay") && css.includes("blur(14.0px) opacity(0.30)"))
        // Over a page that is left alone it is as clear, and the page is blurred behind it, in its shape. At the top it has a blur of its own.
        const still = made({ bar: true, barVeil: 0.25, barFade: false, barFadeBy: 1, address: true })
        verify(still.includes("backdrop-filter: blur") && still.includes("rgb(15 16 19 / 0.25)") && still.includes("feGaussianBlur") && still.includes("-moz-element(#urlbar)") && !still.includes("{ filter: blur"))
        verify(!made({ bar: false, address: true }).includes("feGaussianBlur"))
        // One address for each filter: nothing in it ends the string it stands in.
        for (const url of still.match(/url\("data:[^"]*"\)/g)) verify(/#f"\)$/.test(url) && !/[<>\s]/.test(url))
        verify(still.includes("scale: 1.1"))
    }
    function test_nothingGetsOutOfAnAddress() {
        compare(Sheet.address("javascript:x"), "")
        compare(Sheet.address("pictures/a.png"), "")
        const url = Sheet.address('/a") } * { display: none')
        verify(!/["()]/.test(url))
        compare(Sheet.address("https://a.b/c%20d.png?raw=true"), "https://a.b/c%20d.png?raw=true")
    }
    function test_transparentZensSettingsAreTakenOver() {
        compare(Sheet.fromMod('user_pref("a", 1);\n'), null)
        const look = Sheet.fromMod(['user_pref("mod.sameerasw.zen_bg_color_enabled", true);',
            'user_pref("mod.sameerasw.zen_transparency_color", "#0F101359");', 'user_pref("mod.sameerasw_zen_light_tint", "2");', // literal: a test's own value, never drawn
            'user_pref("mod.sameerasw.zen_bg_img_enabled", true);', `user_pref("mod.sameerasw.zen_bg_img", "url('https://a.b/c.jpeg?raw=true')");`,
            'user_pref("mod.sameerasw.zen_bg_blur", "3px");', 'user_pref("mod.sameerasw.zen_tab_switch_anim", true);',
            'user_pref("mod.sameerasw_zen_animations", "1");', 'user_pref("mod.sameerasw.zen_no_shadow", true);'].join("\n"))
        compare(look.colour, "#0F1013"); compare(look.veil, 0.35); compare(look.page, "clear") // literal: a test's own value, never drawn
        compare(look.pictureWhen, "full"); compare(look.picture, "https://a.b/c.jpeg?raw=true"); compare(look.pictureBlur, 3)
        compare(look.tabs, true); compare(look.swipe, false); compare(look.pace, "smooth"); compare(look.shadow, false)
    }
    function test_greyWhenNotInUse() {
        verify(Zen.prefsWith("", Zen.names, "on", true).includes('grey-out-inactive-windows", true'))
        verify(Zen.prefsWith("", Zen.names, "on", false).includes('grey-out-inactive-windows", false'))
    }
}

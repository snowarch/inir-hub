import QtQuick
import qs.modules.ansi.style
import qs.modules.ansi.bar

// What ANSi hands the base as its part `style`: its tokens for shared surfaces, and the room its status lines take.
QtObject {
    readonly property QtObject style: TuiShared {}
    function insets(screen: var): var {
        const output = screen?.name ?? ""
        return { left: 0, right: 0, top: AnsiBars.kept("top", output), bottom: AnsiBars.kept("bottom", output) }
    }
}

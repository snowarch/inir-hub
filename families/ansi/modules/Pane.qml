import QtQuick
import qs.modules.ansi.style

// What every module is: a room of cells that knows whether the keys are on it and whether anyone is looking.
Item {
    id: root
    property string moduleId: ""
    property bool active: false     // the keys are here
    property bool live: true        // on show
    property bool desk: false       // on the desktop, with no keys
    property bool beside: false     // other panes stand beside it, and Tab goes to them
    // The desktop widget it stands in, whose own options it follows.
    property var widget: null
    function pick(key: string, fallback: var): var { return root.widget ? root.widget._readConfigKey(key) ?? fallback : fallback }
    property string title: ""       // instead of the module's own
    property string status: ""
    property bool rawStatus: false  // the status is not the shell's own words
    property string hints: ""
    property bool pressable: false  // its hints do what they say
    function hinted(words: string): void {}
    // Rows it needs when it stands alone beside the bar; 0 is what Modules.js says.
    property int wants: 0
    readonly property int cols: Tui.cols(root.width)
    readonly property int rows: Tui.rows(root.height)
    signal letGo()                  // a field gives the keys back
    signal done()                   // whatever holds it can close
    function key(event: var): bool { return false }

    // Said in the middle when there is nothing to show.
    property string empty: ""
    property var emptyArt: []
    // What puts it right, as a button under those words (Enter does it too).
    property string cure: ""
    readonly property bool ailing: root.empty.length > 0 && root.cure.length > 0 && !root.desk
    signal cured()
    Column {
        anchors.centerIn: parent
        visible: root.empty.length > 0
        width: root.width
        Repeater {
            model: root.empty.length > 0 && root.rows >= root.emptyArt.length + 4 && root.cols >= 24 ? root.emptyArt : []
            TText { required property string modelData; width: parent.width; horizontalAlignment: Text.AlignHCenter; say: modelData; color: Tui.line }
        }
        Item { width: 1; height: Tui.ch; visible: root.emptyArt.length > 0 }
        TText { width: parent.width; horizontalAlignment: Text.AlignHCenter; label: true; say: root.empty; color: Tui.dim; wrapMode: Text.WordWrap; maximumLineCount: 3 }
        Item { width: 1; height: Tui.ch; visible: root.ailing }
        TButton { anchors.horizontalCenter: parent.horizontalCenter; visible: root.ailing; focusable: false; on: root.active; label: root.cure; onClicked: root.cured() }
    }
}

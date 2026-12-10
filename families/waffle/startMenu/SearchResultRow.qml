import QtQuick
import QtQuick.Layouts
import qs
import qs.modules.common
import qs.modules.waffle.looks

LButton {
    id: root

    property var entry
    property bool firstEntry: false
    readonly property int iconSize: Config.options?.waffles?.bar?.searchIconSize ?? 24
    readonly property int glyphSize: root.firstEntry ? Math.round(root.iconSize * 1.5) : root.iconSize

    kind: "subtle"
    square: false
    implicitHeight: Math.max(Lattice.rowHeight, Math.max(root.glyphSize, words.implicitHeight) + (root.firstEntry ? Lattice.space4 : Lattice.space3) * 2)
    Accessible.name: root.entry?.name ?? ""
    onClicked: root.execute()

    function execute(): void {
        GlobalStates.searchOpen = false
        root.entry?.execute?.()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Lattice.space4
        anchors.rightMargin: Lattice.space4
        spacing: Lattice.space4

        SearchEntryIcon {
            entry: root.entry
            iconSize: root.glyphSize
        }

        ColumnLayout {
            id: words
            Layout.fillWidth: true
            spacing: 0

            LText {
                Layout.fillWidth: true
                text: root.entry?.name ?? ""
                kind: root.firstEntry ? "bodyLarge" : "body"
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
            LText {
                Layout.fillWidth: true
                visible: root.firstEntry
                text: root.entry?.type ?? ""
                kind: "caption"
                color: Lattice.textSecondary
            }
        }
    }
}

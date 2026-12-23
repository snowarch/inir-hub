pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.modules.iris.style
import qs.modules.iris.components
import qs.modules.iris.prism.core
import qs.modules.iris.prism.model
import qs.modules.iris.prism.controls

Column {
    id: root
    property var places: []
    signal open(var place)
    spacing: 0

    PrismText {
        bottomPadding: PrismTheme.dp(10)
        text: Translation.tr("Places")
        font.pixelSize: PrismTheme.dp(16)
        font.weight: Font.DemiBold
    }

    Flow {
        id: grid
        width: root.width
        spacing: PrismTheme.dp(8)
        readonly property int columns: Math.max(2, Math.floor((width + spacing) / (PrismTheme.dp(220) + spacing)))
        readonly property real tileWidth: Math.floor((width - (columns - 1) * spacing) / columns)

        Repeater {
            model: root.places
            delegate: Item {
                id: tile
                required property var modelData
                required property int index
                readonly property bool isPage: String(tile.modelData.group ?? "").length === 0
                width: grid.tileWidth
                height: PrismTheme.dp(56)

                FolioSlab {
                    anchors.fill: parent
                    radius: PrismTheme.rowRadius
                    pointed: press.containsMouse
                    pressed: press.pressed
                }
                PrismGlyph {
                    id: thumb
                    x: PrismTheme.dp(14)
                    anchors.verticalCenter: parent.verticalCenter
                    width: PrismTheme.dp(24)
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.modelData.glyph
                    filled: true
                    iconSize: PrismTheme.dp(20)
                    color: IrisTone.spark
                }
                Column {
                    anchors.left: thumb.right
                    anchors.leftMargin: PrismTheme.dp(12)
                    anchors.right: arrow.left
                    anchors.rightMargin: PrismTheme.dp(8)
                    anchors.verticalCenter: parent.verticalCenter
                    PrismText {
                        width: parent.width
                        text: Translation.tr(tile.modelData.name)
                        elide: Text.ElideRight
                        font.pixelSize: PrismTheme.body
                        font.weight: Font.DemiBold
                    }
                    // A page says it is one; a group says the page it sits in.
                    PrismText {
                        width: parent.width
                        text: tile.isPage ? Translation.tr("Page") : Translation.tr(PrismModel.page(tile.modelData.page).name)
                        elide: Text.ElideRight
                        color: IrisTone.spark
                        font.pixelSize: PrismTheme.small
                    }
                }
                // The first place is what Enter opens: its arrow stands at rest, the others' come with the pointer.
                PrismGlyph {
                    id: arrow
                    anchors.right: parent.right
                    anchors.rightMargin: PrismTheme.dp(18)
                    anchors.verticalCenter: parent.verticalCenter
                    text: tile.index === 0 && !press.containsMouse ? "keyboard_return" : "arrow_forward"
                    iconSize: PrismTheme.dp(16)
                    color: press.containsMouse ? PrismTheme.ink : PrismTheme.ink2
                    opacity: tile.index === 0 || press.containsMouse ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: PrismTheme.ms(160); easing.type: Easing.OutCubic } }
                }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Link
                    Accessible.name: Translation.tr(tile.modelData.name)
                    onClicked: root.open(tile.modelData)
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.nihil.style

// The accents as swatches, drawn to stand over a picture: white is the text colour, the wallpaper accent shows the
// picture it comes from. With the keys, Left and Right move the choice.
Item {
    id: root

    required property var host

    readonly property string chosen: NihilStyle.accentName
    readonly property var accents: [
        { id: "white", word: Translation.tr("White") },
        { id: "blue", word: Translation.tr("Blue") },
        { id: "green", word: Translation.tr("Green") },
        { id: "orange", word: Translation.tr("Orange") },
        { id: "yellow", word: Translation.tr("Yellow") },
        { id: "wallpaper", word: Translation.tr("From the wallpaper") }
    ]
    readonly property int at: root.accents.findIndex(item => item.id === root.chosen)
    function step(by: int): void {
        const next = root.accents[NihilStyle.clamp(root.at + by, 0, root.accents.length - 1)]
        if (next && next.id !== root.chosen) root.host.write("look.accent", next.id)
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Keys.onLeftPressed: root.step(-1)
    Keys.onRightPressed: root.step(1)
    Accessible.role: Accessible.List
    Accessible.name: Translation.tr("Accent")

    Row {
        id: row
        spacing: NihilStyle.s(10)

        Repeater {
            model: root.accents

            MouseArea {
                id: swatch
                required property var modelData
                readonly property bool here: root.chosen === swatch.modelData.id
                readonly property string colour: NihilStyle.accents[swatch.modelData.id] ?? ""

                width: NihilStyle.s(34)
                height: width
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.RadioButton
                Accessible.name: swatch.modelData.word
                Accessible.checked: swatch.here
                onClicked: root.host.write("look.accent", swatch.modelData.id)

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: swatch.here ? 2 : 0
                    border.color: NihilStyle.pictureInk
                }
                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: swatch.here ? NihilStyle.s(4) : swatch.containsMouse ? NihilStyle.s(1) : NihilStyle.s(2)
                    radius: width / 2
                    color: swatch.colour || NihilStyle.pictureInk
                    Behavior on anchors.margins { NumberAnimation { duration: NihilStyle.durationShort } }
                    Image {
                        anchors.fill: parent
                        visible: swatch.modelData.id === "wallpaper"
                        source: visible ? Wallpapers.effectiveWallpaperUrl : ""
                        sourceSize: Qt.size(64, 64)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
            }
        }
    }
    NFocusRing { gap: NihilStyle.s(5); round: height / 2 }
}

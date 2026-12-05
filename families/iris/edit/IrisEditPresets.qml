pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.components

// Saved desktops in the edit panel: each one a picture of the desktop it brings back (this wallpaper, its widgets where
// they stood, each as it looks), worn with a click, Undo takes it back. The person's own are renamed and removed in place.
ListView {
    id: root

    property string outputName: ""
    property real screenWidth: 1920
    property real screenHeight: 1080
    // url(key): a widget's picture (WidgetPortraits).
    property var pictureOf: null
    readonly property real d: IrisStyle.density
    readonly property real pictureWidth: Math.round(106 * root.d)
    readonly property real pictureHeight: Math.round(root.pictureWidth * Math.max(0.4, Math.min(0.8, root.screenHeight / Math.max(1, root.screenWidth))))
    readonly property string worn: { Config.revision; return DesktopPresets.wornId() }
    property string naming: ""

    clip: true
    spacing: Math.round(6 * root.d)
    bottomMargin: Math.round(12 * root.d)
    boundsBehavior: Flickable.StopAtBounds
    model: ScriptModel { values: DesktopPresets.presets.concat(DesktopPresets.factory); objectProp: "id" }

    header: ColumnLayout {
        width: root.width
        spacing: Math.round(8 * root.d)
        IrisChip {
            Layout.fillWidth: true
            glyph: "add"
            label: Translation.tr("Save this desktop")
            emphasized: true
            onClicked: {
                root.naming = DesktopPresets.save("")
                root.positionViewAtBeginning()
            }
        }
        IrisText {
            Layout.fillWidth: true
            Layout.bottomMargin: Math.round(8 * root.d)
            text: Translation.tr("Save how this desktop looks and wear it again whenever you like.")
            color: IrisStyle.textSecondary
            font.pixelSize: IrisStyle.typeMeta
            wrapMode: Text.WordWrap
        }
    }

    delegate: Rectangle {
        id: preset
        required property var modelData
        readonly property bool worn: root.worn === preset.modelData.id
        readonly property bool own: !DesktopPresets.isFactory(preset.modelData.id)
        readonly property var places: DesktopPresets.placesOn(preset.modelData.id, root.outputName)
        readonly property real inset: Math.round(6 * root.d)
        width: root.width
        height: Math.max(root.pictureHeight + 2 * inset, words.implicitHeight + 2 * inset)
        radius: IrisStyle.radiusTile
        color: wearArea.containsMouse || wearArea.activeFocus ? IrisStyle.fillHover
            : preset.worn ? IrisStyle.tintFill(IrisStyle.accent) : IrisStyle.fillQuiet
        border.width: wearArea.activeFocus ? 1 : 0
        border.color: IrisStyle.accent

        MouseArea {
            id: wearArea
            anchors.fill: parent
            visible: !nameInput.visible
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: Translation.tr("Wear %1").arg(preset.modelData.name)
            Accessible.onPressAction: DesktopPresets.wear(preset.modelData.id)
            Keys.onReturnPressed: DesktopPresets.wear(preset.modelData.id)
            Keys.onSpacePressed: DesktopPresets.wear(preset.modelData.id)
            onClicked: DesktopPresets.wear(preset.modelData.id)
        }

        ClippingRectangle {
            id: picture
            x: preset.inset
            anchors.verticalCenter: parent.verticalCenter
            width: root.pictureWidth
            height: root.pictureHeight
            radius: IrisStyle.concentric(IrisStyle.radiusTile, preset.inset, IrisStyle.radiusRow)
            color: IrisStyle.surfaceHighOpaque

            // The current wallpaper is context, not part of a saved preset.
            IrisImage {
                anchors.fill: parent
                source: Wallpapers.stillUrlFor(String(Wallpapers.effectiveWallpaperPath ?? ""))
            }
            Repeater {
                model: preset.places
                delegate: Item {
                    id: place
                    required property var modelData
                    readonly property string url: root.pictureOf ? root.pictureOf(place.modelData.key) : ""
                    readonly property real k: picture.width / Math.max(1, root.screenWidth)
                    readonly property real share: place.modelData.size === "small" ? 0.75 : place.modelData.size === "large" ? 1.4 : 1
                    x: Math.round(place.modelData.x * picture.width)
                    y: Math.round(place.modelData.y * picture.height)
                    width: shot.painted ? Math.max(4, Math.round(shot.implicitWidth * place.k)) : Math.round(picture.width * 0.12 * place.share)
                    height: shot.painted ? Math.max(4, Math.round(shot.implicitHeight * place.k)) : Math.round(picture.height * 0.16 * place.share)
                    // Its own picture at the scale of the desktop; a plate while it has none.
                    Image {
                        id: shot
                        anchors.fill: parent
                        source: place.url
                        asynchronous: true
                        retainWhileLoading: true
                        smooth: true
                        mipmap: true
                        fillMode: Image.PreserveAspectFit
                        visible: shot.painted
                        property bool painted: false
                        Component.onCompleted: shot.painted = shot.status === Image.Ready
                        onStatusChanged: {
                            if (shot.status === Image.Ready) shot.painted = true
                            else if (shot.status === Image.Null || shot.status === Image.Error) shot.painted = false
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: !shot.painted
                        radius: Math.round(3 * root.d) // iris-literal: a widget in miniature, at the preview's scale
                        color: IrisStyle.fill
                        border.width: 1
                        border.color: IrisStyle.hairline
                    }
                }
            }
        }

        RowLayout {
            id: keys
            anchors.right: parent.right
            anchors.rightMargin: preset.inset
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(2 * root.d)
            visible: !nameInput.visible
            MaterialSymbol {
                visible: preset.worn
                text: "check_circle"
                iconSize: Math.round(18 * root.d)
                color: IrisStyle.accent
            }
            IrisIconButton {
                visible: preset.own
                implicitWidth: Math.round(28 * root.d)
                implicitHeight: implicitWidth
                materialIcon: "edit"
                iconSize: Math.round(16 * root.d)
                Accessible.name: Translation.tr("Rename")
                tooltip: Accessible.name
                onClicked: root.naming = preset.modelData.id
            }
            IrisIconButton {
                visible: preset.own
                implicitWidth: Math.round(28 * root.d)
                implicitHeight: implicitWidth
                materialIcon: "delete"
                iconSize: Math.round(16 * root.d)
                Accessible.name: Translation.tr("Remove %1").arg(preset.modelData.name)
                tooltip: Accessible.name
                onClicked: DesktopPresets.remove(preset.modelData.id)
            }
        }

        IrisText {
            id: words
            anchors.left: picture.right
            anchors.leftMargin: Math.round(10 * root.d)
            anchors.right: keys.left
            anchors.rightMargin: preset.inset
            anchors.verticalCenter: parent.verticalCenter
            visible: !nameInput.visible
            text: preset.modelData.name
            color: preset.worn ? IrisStyle.accent : IrisStyle.text
            font.pixelSize: IrisStyle.typeLabel
            font.weight: IrisStyle.weight(Font.DemiBold)
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
        TextInput {
            id: nameInput
            anchors.left: words.left
            anchors.right: parent.right
            anchors.rightMargin: Math.round(10 * root.d)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.naming === preset.modelData.id
            color: IrisStyle.text
            selectionColor: IrisStyle.accent
            selectedTextColor: IrisStyle.inkOnAccent
            font.family: IrisStyle.fontMain
            font.pixelSize: IrisStyle.typeMeta
            font.weight: IrisStyle.weight(Font.DemiBold)
            clip: true
            Accessible.name: Translation.tr("Rename")
            property bool hadFocus: false
            function begin(): void {
                if (!visible) return
                text = preset.modelData.name
                forceActiveFocus()
                selectAll()
            }
            function commit(): void {
                root.naming = ""
                DesktopPresets.rename(preset.modelData.id, text)
            }
            Component.onCompleted: if (visible) Qt.callLater(nameInput.begin)
            onVisibleChanged: {
                if (visible) Qt.callLater(nameInput.begin)
                else hadFocus = false
            }
            onAccepted: commit()
            onActiveFocusChanged: {
                if (activeFocus) hadFocus = true
                else if (visible && hadFocus) commit()
            }
            Keys.onEscapePressed: event => { root.naming = ""; event.accepted = true }
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.bottom
                anchors.topMargin: Math.round(2 * root.d)
                height: 1
                color: IrisStyle.accent
            }
        }
    }

}

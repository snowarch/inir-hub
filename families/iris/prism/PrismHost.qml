import QtQuick
import qs.modules.iris.style

// Settings' body for the window around it: Prism's, or Album's when iRiS wears that face. By its file, so the face that
// is not worn is never loaded.
FocusScope {
    id: root
    property bool active: true
    property bool windowed: false
    property Item backdrop: null
    property point screenAt: Qt.point(0, 0)
    signal closeRequested()
    signal minimizeRequested()
    signal growRequested()

    Loader {
        id: body
        anchors.fill: parent
        focus: true
        source: IrisDesign.wears("settings") ? "../album/settings/FolioPanel.qml" : "PrismPanel.qml"
        onLoaded: body.item.focus = true
    }
    Binding { target: body.item; property: "active"; value: root.active }
    Binding { target: body.item; property: "windowed"; value: root.windowed }
    Binding { target: body.item; property: "backdrop"; value: root.backdrop }
    Binding { target: body.item; property: "screenAt"; value: root.screenAt }
    Binding { target: body.item; property: "visible"; value: root.active || !root.windowed && root.opacity > 0 }
    Connections {
        target: body.item
        ignoreUnknownSignals: true
        function onCloseRequested(): void { root.closeRequested() }
        function onMinimizeRequested(): void { root.minimizeRequested() }
        function onGrowRequested(): void { root.growRequested() }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.waffle.looks

Scope {
    id: root
    required property var screen
    property bool open: false
    property point at: Qt.point(0, 0)
    property var model: []
    function showAt(x: real, y: real): void { root.at = Qt.point(x, y); root.open = true }

    LazyLoader {
        active: root.open
        component: PanelWindow {
            id: window
            screen: root.screen
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell:waffle-desktop-menu"
            WlrLayershell.keyboardFocus: PolkitService.active ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            color: "transparent"
            Shortcut { sequence: "Escape"; onActivated: root.open = false }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: root.open = false }
            WPane {
                id: pane
                readonly property int margin: Looks.dp(10)
                width: implicitWidth
                height: implicitHeight
                x: Math.max(margin, Math.min(root.at.x, window.width - width - margin))
                y: Math.max(margin, root.at.y + height + margin <= window.height ? root.at.y : root.at.y - height)
                followWindow: true
                screenX: x
                screenY: y
                screenWidth: window.width
                screenHeight: window.height
                contentItem: Rectangle {
                    implicitWidth: Looks.dp(250)
                    implicitHeight: menuColumn.implicitHeight + Looks.dp(12)
                    color: Looks.colors.bg0Opaque
                    ColumnLayout {
                        id: menuColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Looks.dp(6)
                        spacing: Looks.dp(2)
                        Repeater {
                            model: root.model
                            delegate: Loader {
                                id: row
                                required property var modelData
                                Layout.fillWidth: true
                                sourceComponent: row.modelData.type === "separator" ? divider : action
                                Component {
                                    id: divider
                                    Rectangle { implicitHeight: 1; color: Looks.settings.cardStroke }
                                }
                                Component {
                                    id: action
                                    WButton {
                                        implicitHeight: Looks.dp(36)
                                        text: row.modelData.text
                                        icon.name: row.modelData.iconName
                                        forceShowIcon: true
                                        colBackground: "transparent"
                                        colBackgroundHover: Looks.settings.tileHover
                                        colBackgroundActive: Looks.settings.tilePressed
                                        onClicked: {
                                            root.open = false
                                            row.modelData.action()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

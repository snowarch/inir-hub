pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

// Draw the actual button face ourselves so alternate shell styles cannot
// replace it with a transparent plate while retaining on-primary text.
Button {
    id: root
    property string caption: ""
    property string iconName: ""
    property bool selected: false
    property var theme: null
    property color accent: theme ? theme.water : Appearance.colors.colPrimary
    function opaque(value: color): color { return Qt.rgba(value.r, value.g, value.b, 1) }
    readonly property color surface: opaque(theme ? theme.controlBase : Appearance.colors.colLayer2Base)
    readonly property color primary: opaque(root.theme && root.variant === "segment" ? root.theme.water : root.accent)
    readonly property color baseInk: opaque(theme ? theme.ink : Appearance.m3colors.m3onSurface)
    property string variant: "normal" // segment, navigation, quiet, destructive
    function tinted(strength: real): color { return ColorUtils.mix(root.surface, root.primary, 1 - strength) }
    readonly property bool prominent: root.selected || root.variant === "destructive"
    readonly property color faceColor: !root.enabled ? root.surface : root.down ? root.tinted(0.31) : root.prominent
        ? root.tinted(root.hovered ? 0.24 : 0.16)
        : root.hovered ? root.tinted(0.075) : root.surface
    readonly property color foreground: ColorUtils.ensureReadable(root.variant === "destructive" ? root.primary : root.baseInk, root.faceColor, 4.5)
    readonly property color outline: ColorUtils.ensureReadable(root.primary, root.faceColor, 3.0)
    implicitWidth: Math.max(38, row.implicitWidth + (root.variant === "segment" ? 18 : 16))
    implicitHeight: Math.max(34, row.implicitHeight + 10)
    padding: 0
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    autoRepeat: false
    // Qt can receive paired autorepeat release/press events on some backends.
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: event => { event.accepted = event.isAutoRepeat && [Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter].includes(event.key) }
    Keys.onReleased: event => { event.accepted = event.isAutoRepeat && [Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter].includes(event.key) }
    opacity: root.enabled ? 1 : 0.55
    Accessible.name: root.caption
    background: Rectangle {
        color: root.faceColor
        radius: root.variant === "segment" || root.variant === "navigation" ? Appearance.rounding.normal : Appearance.rounding.small
        border.width: root.visualFocus ? 2 : root.variant === "segment" && !root.prominent && !root.hovered && !root.down ? 0 : 1
        border.color: root.visualFocus ? ColorUtils.ensureReadable(root.opaque(root.theme ? root.theme.water : Appearance.colors.colPrimary), root.faceColor, 3.0)
            : root.prominent || root.down ? root.outline : ColorUtils.mix(root.faceColor, root.baseInk, 0.87)
    }
    contentItem: Item {
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 5
            MaterialSymbol {
                visible: root.iconName.length > 0
                text: root.iconName
                iconSize: Appearance.font.pixelSize.large
                color: root.variant === "quiet" && root.accent !== root.primary ? root.primary : root.foreground
                anchors.verticalCenter: parent.verticalCenter
            }
            StyledText {
                visible: root.caption.length > 0
                text: root.caption
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.small
                font.family: Appearance.font.family.reading
                font.weight: root.prominent ? Font.DemiBold : Font.Normal
                color: root.foreground
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}

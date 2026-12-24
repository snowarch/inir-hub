import QtQuick
import qs.services
import qs.modules.nihil.style
import "defaults.js" as Defaults

// The way back to the default for `keys` of `holder`. There only while one of them is otherwise.
NButton {
    id: root

    property var holder: null
    property var base: Defaults.look
    property var keys: []
    property string name: ""

    visible: Defaults.changed(root.holder, root.base, root.keys)
    width: NihilStyle.s(22)
    height: NihilStyle.s(22)
    icon: "restart_alt"
    iconSize: NihilStyle.s(15)
    tone: "transparent"
    ink: NihilStyle.textSecondary
    Accessible.name: Translation.tr("Back to the default: %1").arg(root.name)
    onClicked: Defaults.put(root.holder, root.base, root.keys)
}

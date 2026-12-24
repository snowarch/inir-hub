import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "defaults.js" as Defaults

// The way back to the default for `keys` of `holder`. There only while one of them is otherwise.
Press {
    id: root

    property var holder: null
    property var base: Defaults.look
    property var keys: []
    property string name: ""

    visible: Defaults.changed(root.holder, root.base, root.keys)
    width: Math.round(22 * FamilyStyle.density)
    height: Math.round(22 * FamilyStyle.density)
    icon: "restart_alt"
    iconSize: Math.round(15 * FamilyStyle.density)
    bare: true
    ink: FamilyStyle.textSecondary
    Accessible.name: Translation.tr("Back to the default: %1").arg(root.name)
    onClicked: Defaults.put(root.holder, root.base, root.keys)
}

import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.services

AndroidQuickToggleButton {
    id: root

    name: Translation.tr("VPN")
    statusText: Vpn.summary
    toggled: Vpn.connected
    buttonIcon: Vpn.connected ? "vpn_lock" : "vpn_key_off"
    // With nothing to connect a press opens the list, which says so.
    mainAction: () => Vpn.available ? Vpn.toggle() : root.openMenu()
    altAction: () => root.openMenu()
    Component.onCompleted: Vpn.refresh()

    StyledToolTip { text: Translation.tr("VPN") + " · " + Vpn.summary }
}

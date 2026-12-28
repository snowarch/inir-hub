import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.services

QuickToggleButton {
    id: root

    toggled: Vpn.connected
    buttonIcon: Vpn.connected ? "vpn_lock" : "vpn_key_off"
    // With nothing to connect a press opens the list, which says so.
    onClicked: Vpn.available ? Vpn.toggle() : root.altAction?.()
    Component.onCompleted: Vpn.refresh()

    StyledToolTip { text: Translation.tr("VPN") + " · " + Vpn.summary }
}

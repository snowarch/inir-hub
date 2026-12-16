pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.silknir.core
import qs.modules.silknir.frame

// Critical panels entrypoint for SiLKNiR.
// Instantiates SilkVerbs (which activates SilkState) and SilkFrame (which activates SilkConfig).
Item {
    id: root

    SilkVerbs {}
    SilkFrame {}
}

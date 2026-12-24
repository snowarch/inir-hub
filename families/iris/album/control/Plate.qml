import QtQuick
import qs.modules.iris.style

// The plate a group of controls stands on (`controlPlate`): Album's card, at the host's own corner.
Rectangle {
    property Item host: null
    radius: host?.radius ?? IrisStyle.radiusTile
    color: IrisTone.card
}

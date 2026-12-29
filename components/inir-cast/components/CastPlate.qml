pragma ComponentBehavior: Bound

import QtQuick
import "../state"

// Clean elevated/tinted container plate driven strictly by CastStyle tokens.
Rectangle {
    id: plate

    property bool highlighted: false

    radius: CastStyle.radiusCard
    color: CastStyle.fill
    border.width: 1
    border.color: plate.highlighted ? CastStyle.accent : (CastStyle.isAnsi ? CastStyle.hairlineStrong : CastStyle.border)

    Behavior on color { ColorAnimation { duration: CastStyle.feedbackDuration } }
    Behavior on border.color { ColorAnimation { duration: CastStyle.feedbackDuration } }
}

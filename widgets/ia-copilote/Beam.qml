pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common.functions

// Prism's light: a thin line in the accent down the side of the live answer, fading as it goes.
Rectangle {
    id: beam

    required property var w

    implicitWidth: Math.max(2, Math.round(2 * beam.w.scaleFactor))
    radius: width / 2
    gradient: Gradient {
        GradientStop { position: 0.0; color: beam.w.colAccent }
        GradientStop { position: 1.0; color: ColorUtils.applyAlpha(beam.w.colAccent, 0) }
    }
}

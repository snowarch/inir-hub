import QtQuick
import qs.modules.common
import qs.modules.nihil.style

// NiHiL: its seven materials, as its panel wears them.
FamilyLook {
    materials: ["smoke", "frost", "fluted", "prism", "glass", "liquid", "blur"]
    bar: materials.includes(NihilStyle.material) ? NihilStyle.material : "smoke"
    base: NihilStyle.glassBase
    ink: NihilStyle.text
    light: !NihilStyle.dark
    opacity: NihilStyle.glassOpacity
    highlight: NihilStyle.highlightTint
    // It tells of its panel, not of a dock that is always there.
    slackX: Config.options?.nihil?.dock?.position === "right" ? "right" : "left"
    slackY: "bottom"
    face: "NihilFace.qml"
    edge: ""
}

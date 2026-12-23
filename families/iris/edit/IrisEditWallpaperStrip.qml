import qs.modules.shared.background.edit
import qs.modules.common.functions
import qs.modules.iris.style

EditWallpaperStrip {
    density: IrisStyle.density
    thumbCorner: IrisStyle.radiusChip
    feedbackEasing: IrisStyle.feedbackEasing
    durationFor: value => IrisStyle.duration(value)
    pressScaleFor: value => IrisStyle.pressScale(value)
    palette: ({
        accent: IrisStyle.accent,
        inkOnAccent: IrisStyle.inkOnAccent,
        // Its keys stand on the page beside the pictures, so they are the page's.
        onMedia: IrisStyle.text,
        onMediaFill: IrisStyle.hairline,
        onMediaTertiary: IrisStyle.textTertiary,
        veil: IrisStyle.pageGlass,
        veilStrong: ColorUtils.mix(IrisStyle.text, IrisStyle.pageGlass, 0.1)
    })
}

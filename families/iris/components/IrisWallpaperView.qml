pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common.widgets
import qs.modules.iris.style
import qs.modules.iris.background
import qs.modules.iris.field

EffectiveWallpaperView {
    id: root
    property bool reuseBackdrop: false
    readonly property Item sharedBackdrop: root.active && root.reuseBackdrop && root.glyphBackdrop && (root.wearsGlyphs || root.wearsGrade)
        ? IrisGlassBackdrops.find(root.QsWindow.contentItem ?? null, null) : null
    sharedTexture: root.sharedBackdrop?.ready && root.sharedBackdrop.screen?.name === root.screen?.name
        ? root.sharedBackdrop.clearTexture : null
    revealDuration: IrisStyle.revealDuration
    mipmapped: IrisStyle.liquidGlass
    gradeComponent: IrisStyle.afterglowWallpaper ? afterglowGrade : IrisStyle.leakWallpaper ? leakGrade : null
    Component {
        id: afterglowGrade
        IrisAfterglowWallpaper {
            source: root.pictureItem
            textureSize: root.decodeSize
        }
    }
    Component {
        id: leakGrade
        IrisLeakWallpaper {
            source: root.pictureItem
            develops: false
            textureSize: root.decodeSize
        }
    }
}

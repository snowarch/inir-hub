import qs.modules.iris.components
import qs.modules.iris.style
import qs.modules.iris.prism.core

// Something the page does, in Prism's own measure (FolioActBase).
FolioActBase {
    d: PrismTheme.density * PrismTheme.fine
    radius: PrismTheme.rowRadius
    ink: PrismTheme.ink
    inkQuiet: PrismTheme.ink2
    tint: IrisTone.spark
    textSize: PrismTheme.row
}

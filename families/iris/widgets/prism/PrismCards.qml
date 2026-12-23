pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.shared.background.widgets

PrismFolder {
    id: root
    tabGlyph: DesktopWidgetRegistry.glyph(root.widget.configEntryName)
    tabText: DesktopWidgetRegistry.displayName(root.widget.configEntryName)
    readonly property real deckInset: root.paneTop
}

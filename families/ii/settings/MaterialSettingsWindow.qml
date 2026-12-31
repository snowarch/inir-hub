pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.ii.settings
import qs.modules.common
import qs.modules.common.widgets

// Material Settings in its own window (settingsUi.overlayMode off). Same body as the overlay.
SettingsWindow {
    id: root

    title: "Settings — iNiR"
    minimumWidth: 760
    minimumHeight: 520
    width: 1240
    height: 820
    // a plain window gets no blur behind it: glass styles stand on the surface they tint, opaque
    color: SettingsMaterialPreset.glass ? (SettingsMaterialPreset.dark ? Appearance.m3colors.m3surface : Appearance.m3colors.m3surfaceContainer)
        : SettingsMaterialPreset.windowColor
    onAsked: (page, section) => {
        const number = parseInt(page)
        chrome.openPage(!isNaN(number) ? number : chrome.pages.findIndex(entry => entry.key === page), section)
    }

    SettingsChrome {
        id: chrome
        anchors.fill: parent
        focus: true
        windowed: true
        onCloseRequested: root.close()
        onOverlayRequested: page => root.toOverlay(page)
    }
}

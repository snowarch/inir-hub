pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.shared.lock
import qs.modules.silknir.core

// Safe lockSurface entry point for SiLKNiR (registered via plugin.json parts.lockSurface).
// Never replaces Lock.qml; defaults to the shared LockSurface when SilkConfig.customLock is false
// and automatically falls back to LockSurface if SilkLockView fails to load.
FocusScope {
    id: root

    required property LockContext context
    property string screenName: ""
    property bool leaving: false
    property int recedeDuration: 0

    focus: true

    readonly property bool useCustom: SilkConfig.customLock && customLockLoader.status !== Loader.Error

    Loader {
        id: defaultLockLoader
        anchors.fill: parent
        active: !root.useCustom
        focus: !root.useCustom
        sourceComponent: LockSurface {
            context: root.context
        }
        onLoaded: if (item) item.forceActiveFocus()
    }

    Loader {
        id: customLockLoader
        anchors.fill: parent
        active: SilkConfig.customLock
        focus: root.useCustom

        function syncSource(): void {
            if (customLockLoader.active)
                customLockLoader.setSource(Qt.resolvedUrl("SilkLockView.qml"), { context: root.context })
            else
                customLockLoader.source = ""
        }

        Component.onCompleted: customLockLoader.syncSource()
        onActiveChanged: customLockLoader.syncSource()
        onLoaded: if (item) item.forceActiveFocus()

        Binding {
            target: customLockLoader.item
            when: customLockLoader.item !== null && "screenName" in customLockLoader.item
            property: "screenName"
            value: root.screenName
        }
        Binding {
            target: customLockLoader.item
            when: customLockLoader.item !== null && "leaving" in customLockLoader.item
            property: "leaving"
            value: root.leaving
        }
        Binding {
            target: customLockLoader.item
            when: customLockLoader.item !== null && "recedeDuration" in customLockLoader.item
            property: "recedeDuration"
            value: root.recedeDuration
        }
    }
}

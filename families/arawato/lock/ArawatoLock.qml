pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.shared.lock
import qs.modules.arawato.style

// Safe lockSurface entry point for aRaWaTo (registered via plugin.json parts.lockSurface).
// Falls back to the shared iNiR LockSurface automatically if TUI lock is disabled or fails to load.
FocusScope {
    id: root

    required property LockContext context
    property string screenName: ""
    property bool leaving: false
    property int recedeDuration: 0

    focus: true

    readonly property bool tuiLockWanted: {
        void ArawatoConfig.revision
        return ArawatoConfig.options?.lock?.enabled ?? true
    }
    readonly property bool useTuiLock: root.tuiLockWanted && tuiLockLoader.status !== Loader.Error

    Loader {
        id: defaultLockLoader
        anchors.fill: parent
        active: !root.useTuiLock
        focus: !root.useTuiLock
        sourceComponent: LockSurface {
            context: root.context
        }
        onLoaded: if (item) item.forceActiveFocus()
    }

    Loader {
        id: tuiLockLoader
        anchors.fill: parent
        active: root.tuiLockWanted
        focus: root.useTuiLock

        function syncSource(): void {
            if (tuiLockLoader.active)
                tuiLockLoader.setSource(Qt.resolvedUrl("ArawatoLockView.qml"), { context: root.context })
            else
                tuiLockLoader.source = ""
        }

        Component.onCompleted: tuiLockLoader.syncSource()
        onActiveChanged: tuiLockLoader.syncSource()
        onLoaded: if (item) item.forceActiveFocus()

        Binding {
            target: tuiLockLoader.item
            when: tuiLockLoader.item !== null && "screenName" in tuiLockLoader.item
            property: "screenName"
            value: root.screenName
        }
        Binding {
            target: tuiLockLoader.item
            when: tuiLockLoader.item !== null && "leaving" in tuiLockLoader.item
            property: "leaving"
            value: root.leaving
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.modules.arawato.state

Singleton {
    id: root

    property var _consumers: []

    readonly property real memoryUsed: ResourceUsage.memoryUsed
    readonly property real memoryTotal: ResourceUsage.memoryTotal
    readonly property real memoryUsedPercentage: ResourceUsage.memoryUsedPercentage
    readonly property string memoryUsedGbText: (Math.max(0, memoryUsed) / (1024 * 1024)).toFixed(1) + "G"

    function acquire(consumer: var): void {
        if (!consumer || !ArawatoState.worn)
            return
        if (!root._consumers.includes(consumer))
            root._consumers = root._consumers.concat([consumer])
        ResourceUsage.keepAlive(consumer)
    }

    function release(consumer: var): void {
        if (!consumer)
            return
        root._consumers = root._consumers.filter(item => item !== consumer)
        ResourceUsage.releaseKeepAlive(consumer)
    }

    function releaseAll(): void {
        const current = root._consumers.slice()
        root._consumers = []
        for (let i = 0; i < current.length; i++)
            ResourceUsage.releaseKeepAlive(current[i])
    }

    Connections {
        target: ArawatoState
        function onWornChanged(): void {
            if (!ArawatoState.worn)
                root.releaseAll()
        }
    }
}

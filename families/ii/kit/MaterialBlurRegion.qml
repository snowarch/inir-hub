pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// A list of actual painted plates. Reuse Region objects as delegates come and go.
Region {
    id: root
    property var surfaces: []
    property var pool: []
    property Component piece: Component {
        Region { radius: item?.radius ?? 0 }
    }
    function sync(): void {
        while (pool.length < surfaces.length) {
            const region = piece.createObject(root)
            regions.push(region)
            pool.push(region)
        }
        for (let i = 0; i < pool.length; i++)
            pool[i].item = surfaces[i] ?? null
    }
    onSurfacesChanged: sync()
    Component.onCompleted: sync()
}

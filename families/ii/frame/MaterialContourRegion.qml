pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "Contour.js" as Contour

// Region children are reused, as in the shell's other dynamic blur fields.
Region {
    id: root
    property Item contour: null
    property point origin: Qt.point(0,0)
    property int clipWidth: 0
    property int clipHeight: 0
    property bool enabled: false
    readonly property var runs: root.enabled && root.contour
        ? Contour.runs(root.contour.width,root.contour.height,root.contour.outline,origin.x,origin.y,clipWidth,clipHeight) : []
    property var pool: []
    property Component rectangle: Component { Region {} }

    function sync(): void {
        const values=root.runs
        while (root.pool.length<values.length) {
            const item=root.rectangle.createObject(root)
            root.regions.push(item)
            root.pool.push(item)
        }
        for(let i=0;i<root.pool.length;i++) {
            const r=root.pool[i], v=values[i]
            r.x=v?.x ?? 0
            r.y=v?.y ?? 0
            r.width=v?.width ?? 0
            r.height=v?.height ?? 0
        }
    }
    onRunsChanged: sync()
    Component.onCompleted: sync()
}

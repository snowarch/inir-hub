import QtQuick
import qs.modules.iris.album.kit

// The day as its twenty-four hours, a column of dots each: how much of one was used is how high it burns, the hour that
// runs is the brightest. `levels` are 0 to 1, by hour.
AlbumMeter {
    id: root
    required property var leaf
    property int hour: -1
    columns: true
    now: root.hour
    tint: root.leaf.spark
    hot: root.leaf.ink
    rest: Qt.alpha(root.leaf.ink, 0.14) // iris-literal: a dot of an hour not used
}

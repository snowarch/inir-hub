import QtQuick

// An option that is a level: `key` of `holder`, told in percent or in `unit`.
OptionPart {
    id: root

    required property string key
    property real from: 0
    property real to: 1
    property real step: 0.05
    property string unit: ""
    readonly property real level: root.holder?.[root.key] ?? root.from

    keys: [root.key]
    value: root.unit.length > 0 ? Math.round(root.level) + " " + root.unit : Math.round(root.level * 100) + " %"
    Slide {
        width: parent.width
        name: root.label
        from: root.from
        to: root.to
        stepSize: root.step
        value: root.level
        onMoved: value => root.holder[root.key] = value
    }
}

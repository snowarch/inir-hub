import QtQuick

// An option that is one of a few: `key` of `holder`, and `options` as Pick has them.
OptionPart {
    id: root

    required property string key
    property alias options: pick.options

    keys: [root.key]
    Pick {
        id: pick
        width: parent.width
        accessibleName: root.label
        current: root.holder?.[root.key]
        onPicked: value => root.holder[root.key] = value
    }
}

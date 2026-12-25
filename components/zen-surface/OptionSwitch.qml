import QtQuick

// An option that is on or off: `key` of `holder`.
OptionPart {
    id: root

    required property string key

    keys: [root.key]
    aside: Turn {
        name: root.label
        on: root.holder?.[root.key] ?? false
        onToggled: root.holder[root.key] = !root.holder[root.key]
    }
}

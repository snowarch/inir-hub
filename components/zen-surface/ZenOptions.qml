pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "zenSheet.js" as Sheet

// How Zen's window looks on the glass: `look` is Panel's zenLook, and zenSheet.js makes the style sheet of it.
Column {
    id: root

    required property var look

    spacing: Math.round(22 * FamilyStyle.density)

    function percent(share: real): string { return Math.round(share * 100) + " %" }

    // A choice of a few, over the width of the pane.
    component Choice: Pick {
        required property string key
        width: parent.width
        current: root.look[key]
        onPicked: value => root.look[key] = value
    }
    component Range: Item {
        id: range
        required property string key
        required property string name
        property real from: 0
        property real to: 1
        property real step: 0.05
        property string unit: ""
        width: parent.width
        height: Math.max(Math.round(44 * FamilyStyle.density), title.implicitHeight + slide.implicitHeight + Math.round(4 * FamilyStyle.density))
        Words { id: title; text: range.name; font.pixelSize: FamilyStyle.typeMeta; color: FamilyStyle.textSecondary }
        ResetButton {
            x: title.implicitWidth + Math.round(6 * FamilyStyle.density)
            anchors.verticalCenter: title.verticalCenter
            holder: root.look
            keys: [range.key]
            name: range.name
        }
        Words {
            anchors.right: parent.right
            text: range.unit.length > 0 ? Math.round(root.look[range.key]) + " " + range.unit : root.percent(root.look[range.key])
            font.pixelSize: FamilyStyle.typeMeta
            color: FamilyStyle.textSecondary
        }
        Slide {
            id: slide
            width: parent.width
            anchors.bottom: parent.bottom
            name: range.name
            from: range.from
            to: range.to
            stepSize: range.step
            value: root.look[range.key]
            onMoved: value => root.look[range.key] = value
        }
    }
    component Flags: Flow {
        id: flags
        // [{ key, label }]
        required property var items
        width: parent.width
        spacing: Math.round(8 * FamilyStyle.density)
        Repeater {
            model: flags.items
            Press {
                required property var modelData
                label: modelData.label
                highlighted: root.look[modelData.key]
                Accessible.role: Accessible.CheckBox
                Accessible.checked: highlighted
                onClicked: root.look[modelData.key] = !root.look[modelData.key]
            }
        }
    }
    component Address: Entry {
        required property string key
        width: parent.width
        value: root.look[key]
        placeholder: Translation.tr("A file's path or a web address")
        accepts: text => text.length === 0 || Sheet.address(text).length > 0
        onEdited: text => { if (text.length === 0) root.look[key] = "" }
        onCommitted: text => root.look[key] = text.trim()
    }

    OptionPart {
        width: parent.width
        label: Translation.tr("Zen's window")
        holder: root.look
        keys: ["colour", "veil", "sidebar", "glance", "shadow", "dim"]
        detail: Translation.tr("A thin colour over the glass. At 0 Zen is as clear as the bar; more makes it denser. Empty is a neutral tone.")
        Column {
            width: parent.width
            spacing: Math.round(10 * FamilyStyle.density)
            Entry {
                width: parent.width
                value: root.look.colour
                placeholder: "#0F1013" // literal: an example of what to type
                accepts: text => text.length === 0 || Sheet.isColour(text.trim())
                onEdited: text => { if (text.length === 0) root.look.colour = "" }
                onCommitted: text => root.look.colour = text.trim().toUpperCase()
            }
            Range { key: "veil"; name: Translation.tr("How dense") }
            Flags {
                items: [
                    { key: "sidebar", label: Translation.tr("Clear bookmarks and history") },
                    { key: "glance", label: Translation.tr("Clear Glance") },
                    { key: "shadow", label: Translation.tr("Shadow around the page") },
                    { key: "dim", label: Translation.tr("Grey when not in use") }
                ]
            }
        }
    }
    OptionPart {
        width: parent.width
        label: Translation.tr("Under the page")
        holder: root.look
        keys: ["page"]
        detail: Translation.tr("Zen puts a pale mist under pages that have no background. See-through takes it away, darker turns it round.")
        Choice {
            key: "page"
            accessibleName: Translation.tr("Under the page")
            options: [
                { value: "clear", label: Translation.tr("See-through") },
                { value: "flip", label: Translation.tr("Darker") },
                { value: "zen", label: Translation.tr("Zen's mist") }
            ]
        }
    }
    OptionPart {
        width: parent.width
        label: Translation.tr("Search and address bar")
        holder: root.look
        keys: ["bar", "barVeil", "barFade", "barFadeBy", "address"]
        detail: Translation.tr("The bar that opens over the page. On glass, the page is blurred right behind the bar and stays as it is around it.")
        Column {
            width: parent.width
            spacing: Math.round(10 * FamilyStyle.density)
            Flags {
                items: [
                    { key: "bar", label: Translation.tr("On glass") },
                    { key: "barFade", label: Translation.tr("The page fades") },
                    { key: "address", label: Translation.tr("The page grows") }
                ]
            }
            Range { visible: root.look.bar; key: "barVeil"; name: Translation.tr("How dense") }
            Range { visible: root.look.barFade; key: "barFadeBy"; name: Translation.tr("How much the page fades"); from: 0.05 }
        }
    }
    OptionPart {
        width: parent.width
        label: Translation.tr("Picture behind Zen")
        holder: root.look
        keys: ["pictureWhen", "picture", "pictureOpacity", "pictureBlur"]
        detail: Translation.tr("It covers the glass.")
        Column {
            width: parent.width
            spacing: Math.round(10 * FamilyStyle.density)
            Choice {
                key: "pictureWhen"
                accessibleName: Translation.tr("Picture behind Zen")
                options: [
                    { value: "off", label: Translation.tr("Off") },
                    { value: "full", label: Translation.tr("In full screen") },
                    { value: "always", label: Translation.tr("Always") }
                ]
            }
            Column {
                width: parent.width
                visible: root.look.pictureWhen !== "off"
                spacing: Math.round(10 * FamilyStyle.density)
                Address { key: "picture" }
                Range { key: "pictureOpacity"; name: Translation.tr("Opacity") }
                Range { key: "pictureBlur"; name: Translation.tr("Blur"); to: 60; step: 1; unit: "px" }
            }
        }
    }
    OptionPart {
        width: parent.width
        label: Translation.tr("Logo on an empty tab")
        holder: root.look
        keys: ["logoStyle", "logo", "logoSize", "logoOpacity"]
        Column {
            width: parent.width
            spacing: Math.round(10 * FamilyStyle.density)
            Choice {
                key: "logoStyle"
                accessibleName: Translation.tr("Logo on an empty tab")
                options: [
                    { value: "off", label: Translation.tr("Off") },
                    { value: "plain", label: Translation.tr("As it is") },
                    { value: "grey", label: Translation.tr("Grey") },
                    { value: "turned", label: Translation.tr("Grey, by scheme") }
                ]
            }
            Column {
                width: parent.width
                visible: root.look.logoStyle !== "off"
                spacing: Math.round(10 * FamilyStyle.density)
                Address { key: "logo" }
                Range { key: "logoSize"; name: Translation.tr("Size"); from: 20; to: 600; step: 10; unit: "px" }
                Range { key: "logoOpacity"; name: Translation.tr("Opacity") }
            }
        }
    }
    OptionPart {
        width: parent.width
        label: Translation.tr("Compact sidebar")
        holder: root.look
        keys: ["compact", "compactWidth"]
        detail: Translation.tr("In Zen's compact mode the sidebar comes over the page. Clear, it can push the page aside or cut it off there.")
        Column {
            width: parent.width
            spacing: Math.round(10 * FamilyStyle.density)
            Choice {
                key: "compact"
                accessibleName: Translation.tr("Compact sidebar")
                options: [
                    { value: "zen", label: Translation.tr("As in Zen") },
                    { value: "push", label: Translation.tr("Push") },
                    { value: "mask", label: Translation.tr("Cut") }
                ]
            }
            Range { visible: root.look.compact !== "zen"; key: "compactWidth"; name: Translation.tr("Width"); from: 80; to: 400; step: 5; unit: "px" }
        }
    }
    OptionPart {
        width: parent.width
        label: Translation.tr("Movement in Zen")
        holder: root.look
        keys: ["tabs", "swipe", "pace"]
        Column {
            width: parent.width
            spacing: Math.round(10 * FamilyStyle.density)
            Flags {
                items: [
                    { key: "tabs", label: Translation.tr("Changing tabs") },
                    { key: "swipe", label: Translation.tr("Swiping back and forward") }
                ]
            }
            Choice {
                visible: root.look.tabs || root.look.address || root.look.swipe
                key: "pace"
                accessibleName: Translation.tr("Pace")
                options: [
                    { value: "quick", label: Translation.tr("Quick") },
                    { value: "smooth", label: Translation.tr("Smooth") },
                    { value: "slow", label: Translation.tr("Slow") },
                    { value: "spring", label: Translation.tr("Springy") }
                ]
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.modules.common
import "zenSheet.js" as Sheet

// How Zen's window looks on the glass, one `page` of it at a time: `look` is Panel's zenLook, and zenSheet.js makes the
// style sheet of it. An option that only counts once another is on is there from then.
Column {
    id: root

    required property var look
    // zen, bar or extras
    required property string page

    spacing: Math.round(12 * FamilyStyle.density)

    component Address: OptionPart {
        id: address
        required property string key
        holder: root.look
        keys: [address.key]
        Entry {
            width: parent.width
            value: root.look[address.key]
            placeholder: Translation.tr("A file's path or a web address")
            accepts: text => text.length === 0 || Sheet.address(text).length > 0
            onEdited: text => { if (text.length === 0) root.look[address.key] = "" }
            onCommitted: text => root.look[address.key] = text.trim()
        }
    }

    OptionCard {
        visible: root.page === "zen"
        OptionRange {
            holder: root.look
            key: "veil"
            label: Translation.tr("Colour over the glass")
            detail: Translation.tr("At 0 Zen is as clear as the bar.")
        }
        OptionPart {
            visible: root.look.veil > 0
            label: Translation.tr("Which colour")
            detail: Translation.tr("Empty is a neutral tone.")
            holder: root.look
            keys: ["colour"]
            Entry {
                width: parent.width
                value: root.look.colour
                placeholder: "#0F1013" // literal: an example of what to type
                accepts: text => text.length === 0 || Sheet.isColour(text.trim())
                onEdited: text => { if (text.length === 0) root.look.colour = "" }
                onCommitted: text => root.look.colour = text.trim().toUpperCase()
            }
        }
        OptionPick {
            holder: root.look
            key: "page"
            label: Translation.tr("Under the page")
            detail: Translation.tr("What shows under a page that has no background of its own.")
            options: [
                { value: "clear", label: Translation.tr("See-through") },
                { value: "flip", label: Translation.tr("Darker") },
                { value: "zen", label: Translation.tr("Zen's mist") }
            ]
        }
    }
    OptionCard {
        visible: root.page === "zen"
        OptionSwitch { holder: root.look; key: "sidebar"; label: Translation.tr("Clear bookmarks and history") }
        OptionSwitch { holder: root.look; key: "glance"; label: Translation.tr("Clear Glance"); detail: Translation.tr("The small window a link opens in.") }
        OptionSwitch { holder: root.look; key: "shadow"; label: Translation.tr("Shadow around the page") }
        OptionSwitch { holder: root.look; key: "dim"; label: Translation.tr("Grey when not in use") }
    }

    OptionCard {
        visible: root.page === "bar"
        OptionSwitch {
            holder: root.look
            key: "bar"
            label: Translation.tr("On glass")
            detail: Translation.tr("The page is blurred right behind the bar.")
        }
        OptionRange { visible: root.look.bar; holder: root.look; key: "barVeil"; label: Translation.tr("How dense") }
    }
    OptionCard {
        visible: root.page === "bar"
        OptionSwitch {
            holder: root.look
            key: "barFade"
            label: Translation.tr("The page fades")
            detail: Translation.tr("While the bar is open.")
        }
        OptionRange { visible: root.look.barFade; holder: root.look; key: "barFadeBy"; label: Translation.tr("How much the page fades"); from: 0.05 }
    }

    OptionCard {
        visible: root.page === "extras"
        OptionPick {
            holder: root.look
            key: "pictureWhen"
            label: Translation.tr("Picture behind Zen")
            detail: Translation.tr("It covers the glass.")
            options: [
                { value: "off", label: Translation.tr("Off") },
                { value: "full", label: Translation.tr("In full screen") },
                { value: "always", label: Translation.tr("Always") }
            ]
        }
        Address { visible: root.look.pictureWhen !== "off"; key: "picture"; label: Translation.tr("Picture") }
        OptionRange { visible: root.look.pictureWhen !== "off"; holder: root.look; key: "pictureOpacity"; label: Translation.tr("Opacity") }
        OptionRange { visible: root.look.pictureWhen !== "off"; holder: root.look; key: "pictureBlur"; label: Translation.tr("Blur"); to: 60; step: 1; unit: "px" }
    }
    OptionCard {
        visible: root.page === "extras"
        OptionPick {
            holder: root.look
            key: "logoStyle"
            label: Translation.tr("Logo on an empty tab")
            options: [
                { value: "off", label: Translation.tr("Off") },
                { value: "plain", label: Translation.tr("As it is") },
                { value: "grey", label: Translation.tr("Grey") },
                { value: "turned", label: Translation.tr("By scheme") }
            ]
        }
        Address { visible: root.look.logoStyle !== "off"; key: "logo"; label: Translation.tr("Logo") }
        OptionRange { visible: root.look.logoStyle !== "off"; holder: root.look; key: "logoSize"; label: Translation.tr("Size"); from: 20; to: 600; step: 10; unit: "px" }
        OptionRange { visible: root.look.logoStyle !== "off"; holder: root.look; key: "logoOpacity"; label: Translation.tr("Opacity") }
    }
    OptionCard {
        visible: root.page === "extras"
        OptionPick {
            holder: root.look
            key: "compact"
            label: Translation.tr("Compact sidebar")
            detail: Translation.tr("What it does to the page when it comes over it.")
            options: [
                { value: "zen", label: Translation.tr("As in Zen") },
                { value: "push", label: Translation.tr("Push") },
                { value: "mask", label: Translation.tr("Cut") }
            ]
        }
        OptionRange { visible: root.look.compact !== "zen"; holder: root.look; key: "compactWidth"; label: Translation.tr("Width"); from: 80; to: 400; step: 5; unit: "px" }
    }
    OptionCard {
        visible: root.page === "extras"
        OptionSwitch { holder: root.look; key: "tabs"; label: Translation.tr("Movement when tabs change") }
        OptionSwitch { holder: root.look; key: "swipe"; label: Translation.tr("Movement when going back and forward") }
        OptionSwitch { holder: root.look; key: "address"; label: Translation.tr("The page grows when the address bar opens") }
        OptionPick {
            visible: root.look.tabs || root.look.address || root.look.swipe
            holder: root.look
            key: "pace"
            label: Translation.tr("Pace")
            options: [
                { value: "quick", label: Translation.tr("Quick") },
                { value: "smooth", label: Translation.tr("Smooth") },
                { value: "slow", label: Translation.tr("Slow") },
                { value: "spring", label: Translation.tr("Springy") }
            ]
        }
    }
}

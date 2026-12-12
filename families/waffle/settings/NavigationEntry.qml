// SPDX-FileCopyrightText: 2026 Brando Giuffrida
// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted for Waffle from vela-desktop/vela settings/qml/NavigationEntry.qml (c010b92).

import QtQuick
import qs.modules.waffle.looks
import qs.services

Rectangle {
    id: entry
    property string title
    property string icon
    property bool selected: false
    property bool expanded: true
    signal activated()

    implicitHeight: Lattice.s(36)
    radius: Lattice.liquid ? height / 2 : Lattice.radiusControl
    color: entryMouse.pressed ? Lattice.subtlePressed
        : selected || entryMouse.containsMouse ? Lattice.subtleHover : "transparent"
    Behavior on color { ColorAnimation { duration: Lattice.quick } }
    activeFocusOnTab: true
    Accessible.role: Accessible.Link
    Accessible.name: title
    Accessible.selected: selected
    Accessible.onPressAction: activated()
    Keys.onReturnPressed: activated()
    Keys.onEnterPressed: activated()
    Keys.onSpacePressed: activated()
    LFocusRing { shown: entry.activeFocus && !entryMouse.containsMouse }
    Rectangle {
        objectName: "selectionBar"
        visible: entry.selected
        anchors.verticalCenter: parent.verticalCenter
        width: Lattice.s(3)
        height: Lattice.s(entryMouse.pressed ? 10 : 16)
        radius: width / 2
        color: Lattice.accent
    }
    FluentIcon {
        x: entry.expanded ? Lattice.space5 : (entry.width - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: Lattice.iconSize
        icon: entry.icon
        filled: entry.selected
        color: entry.selected ? Lattice.accent : Lattice.text
    }
    LText {
        x: Lattice.s(48)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, entry.width - x - Lattice.space3)
        visible: entry.expanded
        text: entry.title
    }
    MouseArea {
        id: entryMouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: entry.activated()
    }
    LToolTip {
        text: entry.title
        extraVisibleCondition: !entry.expanded && entryMouse.containsMouse
    }
}

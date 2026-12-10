import QtQuick
import qs.services
import qs.services.deferred
import qs.modules.common
import qs.modules.waffle.looks

Item {
    id: root

    property real horizontalPadding: Lattice.space7
    property real verticalPadding: Lattice.space6
    readonly property alias input: field.input
    signal accepted()

    function forceFocus(): void { field.take() }

    implicitWidth: field.implicitWidth + root.horizontalPadding * 2
    implicitHeight: field.height + root.verticalPadding * 2
    focus: true
    Component.onCompleted: root.forceFocus()

    Behavior on horizontalPadding {
        enabled: Config.options.waffles?.tweaks?.smootherSearchBar ?? false
        NumberAnimation { duration: Lattice.calm; easing.type: Easing.BezierSpline; easing.bezierCurve: Lattice.decelerate }
    }
    Behavior on verticalPadding {
        enabled: Config.options.waffles?.tweaks?.smootherSearchBar ?? false
        NumberAnimation { duration: Lattice.calm; easing.type: Easing.BezierSpline; easing.bezierCurve: Lattice.decelerate }
    }

    LField {
        id: field
        x: root.horizontalPadding
        width: root.width - root.horizontalPadding * 2
        height: Lattice.rowHeight
        anchors.verticalCenter: parent.verticalCenter
        focus: true
        glyph: "search"
        placeholder: Translation.tr("Search for apps")
        value: LauncherSearch.query
        onEdited: text => LauncherSearch.query = text
        onEntered: root.accepted()
    }
}

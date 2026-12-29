pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets
import "../state"
import "ansi"

Item {
    id: root

    property bool open: false
    property bool windowed: true
    readonly property real d: CalendarStyle.density
    readonly property bool showSidebar: CalendarState.sidebarVisible && root.width >= Math.round(740 * root.d)

    readonly property url activeViewUrl: {
        if (CalendarState.activeView === "year") return Qt.resolvedUrl("YearView.qml")
        if (CalendarState.activeView === "week") return Qt.resolvedUrl("WeekView.qml")
        if (CalendarState.activeView === "day") return Qt.resolvedUrl("DayView.qml")
        if (CalendarState.activeView === "agenda") return Qt.resolvedUrl("AgendaView.qml")
        if (CalendarState.activeView === "tasks") return Qt.resolvedUrl("TasksView.qml")
        return Qt.resolvedUrl("MonthView.qml")
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.open
        onActivated: {
            if (CalendarState.contextOpen) CalendarState.contextOpen = false
            else if (CalendarState.quickAddOpen) CalendarState.quickAddOpen = false
            else if (CalendarState.previewOpen) CalendarState.previewOpen = false
            else if (CalendarState.editorOpen) CalendarState.editorOpen = false
            else if (CalendarState.accountsOpen) CalendarState.accountsOpen = false
            else if (CalendarState.dayPopoverOpen) CalendarState.dayPopoverOpen = false
            else if (CalendarState.searchQuery.length > 0) CalendarState.searchQuery = ""
            else CalendarState.open = false
        }
    }

    Shortcut {
        sequence: "Ctrl+K"
        enabled: root.open && !CalendarState.editorOpen && !CalendarState.accountsOpen
        onActivated: CalendarState.quickAddOpen = !CalendarState.quickAddOpen
    }

    Shortcut {
        sequence: "Ctrl+Z"
        enabled: root.open && !CalendarState.editorOpen && !CalendarState.quickAddOpen && CalendarState.lastUndo !== null
        onActivated: CalendarState.performUndo()
    }

    Shortcut {
        sequence: "Ctrl+N"
        enabled: root.open && !CalendarState.editorOpen
        onActivated: CalendarState.openNewEvent(CalendarState.selectedDateKey, 9)
    }

    Shortcut {
        sequence: "Ctrl+F"
        enabled: root.open
        onActivated: {
            CalendarState.sidebarVisible = true
            sidebar.focusSearch()
        }
    }

    Shortcut {
        sequence: "Ctrl+Shift+T"
        enabled: root.open && !CalendarState.editorOpen
        onActivated: CalendarState.openNewTask(CalendarState.selectedDateKey)
    }

    Shortcut {
        sequence: "Ctrl+R"
        enabled: root.open
        onActivated: CalendarState.refreshAll()
    }

    Shortcut {
        sequence: "Alt+Left"
        enabled: root.open && !CalendarState.editorOpen && !CalendarState.accountsOpen
        onActivated: CalendarState.stepPeriod(-1)
    }

    Shortcut {
        sequence: "Alt+Right"
        enabled: root.open && !CalendarState.editorOpen && !CalendarState.accountsOpen
        onActivated: CalendarState.stepPeriod(1)
    }

    Repeater {
        model: root.open ? ["year", "month", "week", "day", "agenda", "tasks"] : []
        delegate: Item {
            required property string modelData
            required property int index
            Shortcut {
                sequence: `Alt+${index + 1}`
                onActivated: CalendarState.setView(modelData)
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Math.round(10 * root.d)

        CalendarHeader {
            Layout.fillWidth: true
            windowed: root.windowed
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: CalendarStyle.hairline
            opacity: 0.65
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Math.round(root.showSidebar ? (CalendarStyle.isAnsi ? 8 : 12) * root.d : 0)

            // Smooth collapsible sidebar container
            Item {
                id: sidebarWrap
                Layout.fillHeight: true
                Layout.preferredWidth: root.showSidebar ? (CalendarStyle.isAnsi ? sidebar.implicitWidth + 18 : sidebar.implicitWidth) : 0
                Layout.minimumWidth: 0
                clip: true
                visible: root.showSidebar || width > 0.5
                opacity: root.showSidebar ? 1.0 : 0.0

                Behavior on Layout.preferredWidth {
                    enabled: CalendarStyle.motionEnabled
                    NumberAnimation { duration: CalendarStyle.revealDuration; easing.type: Easing.OutCubic }
                }
                Behavior on opacity {
                    enabled: CalendarStyle.motionEnabled
                    NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: Easing.OutCubic }
                }

                AnsiCalFrame {
                    visible: CalendarStyle.isAnsi
                    anchors.fill: parent
                    title: Translation.tr("Calendars")
                    status: CalendarState.totalCloudAccounts > 0 ? String(CalendarState.totalCloudAccounts) : ""
                    padX: 6
                    padY: 4
                }

                CalendarSidebar {
                    id: sidebar
                    x: CalendarStyle.isAnsi ? 9 : 0
                    y: CalendarStyle.isAnsi ? 18 : 0
                    width: CalendarStyle.isAnsi ? Math.max(0, parent.width - 18) : implicitWidth
                    height: CalendarStyle.isAnsi ? Math.max(0, parent.height - 32) : parent.height
                }
            }

            Rectangle {
                visible: !CalendarStyle.isAnsi && sidebarWrap.visible
                Layout.fillHeight: true
                implicitWidth: 1
                color: CalendarStyle.hairline
                opacity: root.showSidebar ? 0.6 : 0.0
                Behavior on opacity {
                    enabled: CalendarStyle.motionEnabled
                    NumberAnimation { duration: CalendarStyle.feedbackDuration }
                }
            }

            // Animated main view canvas
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                AnsiCalFrame {
                    visible: CalendarStyle.isAnsi
                    anchors.fill: parent
                    title: CalendarState.activeView
                    status: CalendarState.selectedDateKey
                    focused: true
                    padX: 6
                    padY: 4
                }

                Loader {
                    id: viewLoader
                    anchors.fill: parent
                    anchors.leftMargin: CalendarStyle.isAnsi ? 10 : 0
                    anchors.rightMargin: CalendarStyle.isAnsi ? 10 : 0
                    anchors.topMargin: CalendarStyle.isAnsi ? 20 : 0
                    anchors.bottomMargin: CalendarStyle.isAnsi ? 14 : 0
                    source: root.activeViewUrl
                    opacity: 1.0

                    transform: Translate {
                        id: viewShift
                        y: 0
                    }

                    onLoaded: {
                        if (CalendarStyle.motionEnabled) {
                            viewEnterAnim.restart()
                        }
                    }

                    ParallelAnimation {
                        id: viewEnterAnim
                        NumberAnimation {
                            target: viewLoader
                            property: "opacity"
                            from: 0.0
                            to: 1.0
                            duration: CalendarStyle.revealDuration
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: viewShift
                            property: "y"
                            from: Math.round(10 * root.d)
                            to: 0
                            duration: CalendarStyle.revealDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: CalendarState.dayPopoverOpen
        source: Qt.resolvedUrl("DayPopoverSheet.qml")
    }

    Loader {
        anchors.fill: parent
        active: CalendarState.previewOpen
        source: Qt.resolvedUrl("EventPreviewSheet.qml")
    }

    Loader {
        anchors.fill: parent
        active: CalendarState.editorOpen
        source: Qt.resolvedUrl("EventEditorSheet.qml")
    }

    Loader {
        anchors.fill: parent
        active: CalendarState.accountsOpen
        source: Qt.resolvedUrl("AccountsSheet.qml")
    }

    Loader {
        anchors.fill: parent
        z: 90
        active: CalendarState.quickAddOpen
        source: Qt.resolvedUrl("QuickAddSheet.qml")
    }

    Loader {
        anchors.fill: parent
        z: 95
        active: CalendarState.contextOpen
        source: Qt.resolvedUrl("EventContextMenu.qml")
    }

    // Animated floating toast bar
    CalPlate {
        id: toastPill
        readonly property bool shown: CalendarState.toastMessage.length > 0
        readonly property real maxPillW: Math.max(Math.round(240 * root.d), root.width - Math.round(48 * root.d))
        visible: toastPill.shown || opacity > 0.01
        opacity: toastPill.shown ? 1.0 : 0.0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: toastPill.shown ? Math.round(14 * root.d) : Math.round(4 * root.d)
        z: 99
        clip: true
        radius: CalendarStyle.radiusTile
        color: CalendarState.toastIsError ? CalendarStyle.tintFillHover(CalendarStyle.danger) : CalendarStyle.surface
        implicitWidth: Math.min(toastPill.maxPillW, toastRow.implicitWidth + Math.round(28 * root.d))
        implicitHeight: Math.max(Math.round(38 * root.d), toastText.implicitHeight + Math.round(16 * root.d))

        Behavior on opacity {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: Easing.OutCubic }
        }
        Behavior on anchors.bottomMargin {
            enabled: CalendarStyle.motionEnabled
            NumberAnimation { duration: CalendarStyle.feedbackDuration; easing.type: Easing.OutCubic }
        }

        RowLayout {
            id: toastRow
            anchors.fill: parent
            anchors.leftMargin: Math.round(14 * root.d)
            anchors.rightMargin: Math.round(14 * root.d)
            spacing: Math.round(8 * root.d)

            MaterialSymbol {
                text: CalendarState.toastIsError ? "error" : "check_circle"
                iconSize: Math.round(17 * root.d)
                color: CalendarState.toastIsError ? CalendarStyle.danger : CalendarStyle.success
            }

            StyledText {
                id: toastText
                Layout.fillWidth: true
                Layout.maximumWidth: Math.max(Math.round(140 * root.d), toastPill.maxPillW - Math.round(90 * root.d))
                text: String(CalendarState.toastMessage || "").replace(/\s+/g, " ").trim()
                color: CalendarStyle.text
                font.family: CalendarStyle.fontMain
                font.pixelSize: CalendarStyle.typeMeta
                font.weight: CalendarStyle.weight(Font.Medium)
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            CalButton {
                visible: CalendarState.lastUndo !== null && !CalendarState.toastIsError
                compact: true
                icon: "undo"
                text: Translation.tr("Undo")
                onClicked: CalendarState.performUndo()
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.shared.background.widgets
import qs.modules.nihil.style

// NiHiL's face on the shared widget shelf: its glass, ink and type, pills for the pages and kinds, a search field and
// the widget settings key. Widgets are found by the start of a word in their name, keywords or kind.
QtObject {
    id: face

    readonly property real d: NihilStyle.s(1)
    readonly property color ink: NihilStyle.text
    readonly property color subtext: NihilStyle.textSecondary
    readonly property color muted: NihilStyle.textTertiary
    readonly property color accent: NihilStyle.accent
    readonly property color inkOnAccent: NihilStyle.accentText
    readonly property color fillQuiet: NihilStyle.fill
    readonly property color fillActive: NihilStyle.fillHover
    readonly property color raised: NihilStyle.fillPressed
    readonly property color hairline: NihilStyle.border
    readonly property color hairlineStrong: NihilStyle.outline
    readonly property color danger: NihilStyle.danger
    readonly property string fontMain: NihilStyle.fontFamily
    readonly property real typeMeta: NihilStyle.textCaption
    readonly property real typeBody: NihilStyle.textSmall
    readonly property real plateRadius: NihilStyle.radiusCard
    readonly property var morphCurve: [0.2, 0, 0, 1, 1, 1]
    readonly property int feedbackEasing: Easing.OutCubic
    function duration(ms: int): int { return ms }
    function pressScale(s: real): real { return s }
    function weight(w: int): int { return w }

    function nameOf(key: string): string { return DesktopWidgetRegistry.has(key) ? Translation.tr(DesktopWidgetRegistry.nameOf(key)) : key }

    function fold(text: string): string { return String(text ?? "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "") }
    function prepare(entry: var): var {
        entry.folded = face.fold(entry.name + " " + entry.english)
        entry.tokens = face.fold([entry.name, entry.english, entry.words].join(" ")).split(/[^a-z0-9]+/).filter(t => t.length > 0)
        return entry
    }
    function score(query: string, entry: var): real {
        const words = face.fold(query).split(/[^a-z0-9]+/).filter(w => w.length > 0)
        if (words.length === 0) return 0
        let sum = 0
        for (const word of words) {
            let best = 0
            if (entry.folded.startsWith(word)) best = 3
            else if (entry.tokens.some(t => t.startsWith(word))) best = 2
            else if (entry.folded.indexOf(word) >= 0) best = 1
            if (best === 0) return 0
            sum += best
        }
        return sum / words.length
    }

    readonly property var pages: [
        { value: "widgets", label: Translation.tr("Widgets") },
        { value: "presets", label: Translation.tr("Presets") }
    ]
    property var shelf: null
    function pageOf(page: string): Component { return null }

    readonly property Component head: Component {
        Item {
            id: head
            property var shelf: null
            function focusSearch(): void { search.take() }
            function dropSearch(): void { search.focus = false; head.forceActiveFocus() }

            component Pill: NButton {
                property bool chosen: false
                implicitHeight: NihilStyle.s(30)
                radius: height / 2
                tone: "transparent"
                highlighted: chosen
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: NihilStyle.s(4)
                Repeater {
                    model: head.shelf?.pages ?? []
                    delegate: Pill {
                        required property var modelData
                        label: modelData.label
                        chosen: head.shelf?.page === modelData.value
                        onClicked: head.shelf.goTo(modelData.value)
                    }
                }
                Rectangle {
                    visible: (head.shelf?.onWidgets ?? false) && (head.shelf?.categories?.length ?? 0) > 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: NihilStyle.s(18)
                    color: NihilStyle.border
                }
                Repeater {
                    model: (head.shelf?.onWidgets ?? false) && (head.shelf?.categories?.length ?? 0) > 2 ? head.shelf.categories : []
                    delegate: Pill {
                        required property var modelData
                        label: modelData.label
                        chosen: head.shelf?.category === modelData.value
                        onClicked: head.shelf.pick(modelData.value)
                    }
                }
            }

            NText {
                anchors.right: settingsKey.left
                anchors.rightMargin: NihilStyle.s(12)
                anchors.verticalCenter: parent.verticalCenter
                visible: !(head.shelf?.onWidgets ?? true)
                text: DesktopEditHistory.notice
                font.pixelSize: NihilStyle.textCaption
                color: NihilStyle.textSecondary
            }

            NField {
                id: search
                visible: head.shelf?.onWidgets ?? true
                anchors.right: settingsKey.left
                anchors.rightMargin: NihilStyle.s(8)
                anchors.verticalCenter: parent.verticalCenter
                width: NihilStyle.s(260)
                glyph: "search"
                clearable: true
                placeholder: Translation.tr("Search widgets")
                value: GlobalStates.widgetSearchText
                onEdited: text => GlobalStates.widgetSearchText = text
                onTypingChanged: if (head.shelf) head.shelf.searchFocused = search.typing
                onStepped: by => head.shelf.move(by)
                onEntered: head.shelf.takeHighlighted()
                Keys.onEscapePressed: head.shelf.escapeSearch()
                Accessible.name: Translation.tr("Search widgets")
            }

            NButton {
                id: settingsKey
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "tune"
                tone: "transparent"
                radius: height / 2
                Accessible.name: Translation.tr("Widget settings")
                onClicked: { GlobalStates.setWidgetEditMode(false); GlobalStates.openSettingsAt("widgets") }
            }
        }
    }
}

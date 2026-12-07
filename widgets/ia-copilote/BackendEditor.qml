pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

Rectangle {
    id: root

    signal closed()

    property var copilotService: null
    property color surfaceInk: Appearance.colors.colText
    property color colAccent: Appearance.colors.colPrimary
    property color colError: Appearance.colors.colError
    property color colSuccess: Appearance.colors.colSuccess
    property real scaleFactor: 1.0
    property int fontSmallerPx: Appearance.font?.pixelSize?.smaller || 11
    // The style's look, from the widget: its family and how round its corners are.
    property string pageFamily: Appearance.font.family.main
    property real pageRound: 1
    property color overlayBackground: (Appearance.inirEverywhere && Appearance.inir?.colLayer2) ? Appearance.inir.colLayer2 : (Appearance.colors.colLayer2)

    color: root.overlayBackground
    border.width: 0
    radius: (Math.round(8 * root.scaleFactor)) * root.pageRound
    clip: true

    // Edit/add form mode
    property bool isFormOpen: false
    property bool isEditing: false
    property string formId: ""
    property string formName: ""
    property string formType: "lmstudio"
    property string formUrl: "http://127.0.0.1:1234"
    property string formApiKey: ""
    property bool formEnabled: true

    function openAddForm(): void {
        formId = ""
        formName = Translation.tr("New Backend")
        formType = "lmstudio"
        formUrl = "http://127.0.0.1:1234"
        formApiKey = ""
        formEnabled = true
        isEditing = false
        isFormOpen = true
    }

    function openEditForm(backend: var): void {
        if (!backend) return
        formId = backend.id || ""
        formName = backend.name || ""
        formType = backend.type || "lmstudio"
        formUrl = backend.url || ""
        formApiKey = backend.apiKey || ""
        formEnabled = backend.enabled !== false
        isEditing = true
        isFormOpen = true
    }

    function defaultUrlForType(t: string): string {
        switch (t) {
        case "ollama": return "http://127.0.0.1:11434"
        case "openai-compatible": return "https://api.openai.com"
        case "custom": return "http://127.0.0.1:8000"
        case "lmstudio":
        default: return "http://127.0.0.1:1234"
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(10 * root.scaleFactor)
        spacing: Math.round(8 * root.scaleFactor)

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            MaterialSymbol {
                visible: root.isFormOpen
                text: "dns"
                iconSize: Math.round(16 * root.scaleFactor)
                color: root.colAccent
            }

            StyledText {
                font.family: root.pageFamily
                visible: root.isFormOpen
                text: root.isFormOpen
                    ? (root.isEditing ? Translation.tr("Edit Backend") : Translation.tr("Add Backend"))
                    : Translation.tr("LLM Backends Management")
                font.weight: Font.Bold
                font.pixelSize: Math.round(root.fontSmallerPx * 0.95 * root.scaleFactor)
                color: root.surfaceInk
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: !root.isFormOpen
                implicitWidth: Math.round(22 * root.scaleFactor)
                implicitHeight: Math.round(22 * root.scaleFactor)
                radius: (4) * root.pageRound
                color: ColorUtils.applyAlpha(root.surfaceInk, testAllHover.hovered ? 0.2 : 0.08)
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "refresh"
                    iconSize: 13
                    color: root.surfaceInk
                }
                HoverHandler { id: testAllHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.copilotService.testAllBackends() }
            }

            Rectangle {
                visible: root.isFormOpen
                implicitWidth: Math.round(22 * root.scaleFactor)
                implicitHeight: Math.round(22 * root.scaleFactor)
                radius: (4) * root.pageRound
                color: ColorUtils.applyAlpha(root.surfaceInk, closeHover.hovered ? 0.25 : 0.08)
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "close"
                    iconSize: 13
                    color: root.surfaceInk
                }
                HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        if (root.isFormOpen) root.isFormOpen = false
                        else root.closed()
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: ColorUtils.applyAlpha(root.surfaceInk, 0.12)
        }

        // VIEW 1: EDIT / ADD FORM
        Flickable {
            id: formFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.isFormOpen
            contentWidth: width
            contentHeight: formCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; implicitWidth: 4 }

            ColumnLayout {
                id: formCol
                width: formFlick.width
                spacing: Math.round(6 * root.scaleFactor)

                // Name
                StyledText {
                    font.family: root.pageFamily
                    text: Translation.tr("Backend name:")
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.8)
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(26 * root.scaleFactor)
                    radius: (4) * root.pageRound
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(root.surfaceInk, 0.2)
                    TextInput {
                        font.family: root.pageFamily
                        anchors.fill: parent
                        anchors.margins: 4
                        text: root.formName
                        color: root.surfaceInk
                        font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 1.1)
                        verticalAlignment: TextInput.AlignVCenter
                        onTextChanged: root.formName = text
                    }
                }

                // Type
                StyledText {
                    font.family: root.pageFamily
                    text: Translation.tr("Server type:")
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.8)
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: [
                            { id: "lmstudio", label: "LM Studio" },
                            { id: "ollama", label: "Ollama" },
                            { id: "openai-compatible", label: "OpenAI" },
                            { id: "custom", label: Translation.tr("Custom") },
                            { id: "openwebui", label: "OpenWebUI" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isPicked: root.formType === modelData.id
                            implicitHeight: Math.round(22 * root.scaleFactor)
                            implicitWidth: typeLabel.implicitWidth + 12
                            radius: (4) * root.pageRound
                            color: isPicked ? ColorUtils.applyAlpha(root.colAccent, 0.3) : ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                            border.width: 1
                            border.color: isPicked ? root.colAccent : ColorUtils.applyAlpha(root.surfaceInk, 0.15)
                            StyledText {
                                font.family: root.pageFamily
                                id: typeLabel
                                anchors.centerIn: parent
                                text: modelData.label
                                font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 0.9)
                                font.weight: isPicked ? Font.Bold : Font.Normal
                                color: isPicked ? root.colAccent : root.surfaceInk
                            }
                            TapHandler {
                                onTapped: {
                                    const oldDef = root.defaultUrlForType(root.formType)
                                    root.formType = modelData.id
                                    if (root.formUrl === "" || root.formUrl === oldDef) {
                                        root.formUrl = root.defaultUrlForType(modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }

                // URL
                StyledText {
                    font.family: root.pageFamily
                    text: Translation.tr("Server URL (always editable):")
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.8)
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(26 * root.scaleFactor)
                    radius: (4) * root.pageRound
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(root.surfaceInk, 0.2)
                    TextInput {
                        font.family: root.pageFamily
                        anchors.fill: parent
                        anchors.margins: 4
                        text: root.formUrl
                        color: root.surfaceInk
                        font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 1.1)
                        verticalAlignment: TextInput.AlignVCenter
                        onTextChanged: root.formUrl = text
                    }
                }

                // API Key
                StyledText {
                    font.family: root.pageFamily
                    text: Translation.tr("API Key (optional):")
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.8)
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(26 * root.scaleFactor)
                    radius: (4) * root.pageRound
                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                    border.width: 1
                    border.color: ColorUtils.applyAlpha(root.surfaceInk, 0.2)
                    TextInput {
                        font.family: root.pageFamily
                        anchors.fill: parent
                        anchors.margins: 4
                        text: root.formApiKey
                        color: root.surfaceInk
                        font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 1.1)
                        echoMode: TextInput.Password
                        verticalAlignment: TextInput.AlignVCenter
                        onTextChanged: root.formApiKey = text
                    }
                }

                // Enabled toggle
                RowLayout {
                    Layout.fillWidth: true
                    StyledText {
                        font.family: root.pageFamily
                        text: Translation.tr("Enable this backend")
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: root.surfaceInk
                    }
                    Item { Layout.fillWidth: true }
                    Switch {
                        checked: root.formEnabled
                        onToggled: root.formEnabled = checked
                    }
                }

                Item { Layout.fillHeight: true }

                // Form actions
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Math.round(28 * root.scaleFactor)
                        radius: (4) * root.pageRound
                        color: ColorUtils.applyAlpha(root.surfaceInk, 0.1)
                        StyledText {
                            font.family: root.pageFamily
                            anchors.centerIn: parent
                            text: Translation.tr("Cancel")
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            color: root.surfaceInk
                        }
                        TapHandler { onTapped: root.isFormOpen = false }
                    }

                    Rectangle {
                        id: btnSave
                        Layout.fillWidth: true
                        implicitHeight: Math.round(28 * root.scaleFactor)
                        radius: (4) * root.pageRound
                        readonly property bool canSave: root.formName.trim().length > 0 && root.formUrl.trim().length > 0
                        color: btnSave.canSave ? ColorUtils.applyAlpha(root.colAccent, 0.3) : ColorUtils.applyAlpha(root.surfaceInk, 0.06)
                        border.width: 1
                        border.color: btnSave.canSave ? root.colAccent : "transparent"

                        StyledText {
                            font.family: root.pageFamily
                            anchors.centerIn: parent
                            text: root.isEditing ? Translation.tr("Save") : Translation.tr("Create")
                            font.weight: Font.Bold
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            color: btnSave.canSave ? root.colAccent : ColorUtils.applyAlpha(root.surfaceInk, 0.4)
                        }
                        TapHandler {
                            onTapped: {
                                if (!btnSave.canSave) return
                                if (root.isEditing) {
                                    root.copilotService.updateBackend(root.formId, {
                                        name: root.formName,
                                        type: root.formType,
                                        url: root.formUrl,
                                        apiKey: root.formApiKey,
                                        enabled: root.formEnabled
                                    })
                                } else {
                                    root.copilotService.addBackend(
                                        root.formName,
                                        root.formType,
                                        root.formUrl,
                                        root.formApiKey,
                                        root.formEnabled
                                    )
                                }
                                root.isFormOpen = false
                            }
                        }
                    }
                }
            }
        }

        // VIEW 2: BACKEND LIST
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.isFormOpen
            spacing: Math.round(6 * root.scaleFactor)

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: backendColList.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded; implicitWidth: 4 }

                ColumnLayout {
                    id: backendColList
                    width: parent.width
                    spacing: Math.round(6 * root.scaleFactor)

                    Repeater {
                        model: root.copilotService.backends
                        delegate: Rectangle {
                            id: backendRow
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: Math.round(52 * root.scaleFactor)
                            radius: (6) * root.pageRound
                            readonly property bool isActive: root.copilotService.activeBackendId === modelData.id
                            readonly property var statusObj: root.copilotService.backendStatuses[modelData.id] || { online: false, checking: false, statusText: Translation.tr("Not tested") }

                            color: isActive
                                ? ColorUtils.applyAlpha(root.colAccent, 0.15)
                                : ColorUtils.applyAlpha(root.surfaceInk, rowHover.hovered ? 0.08 : 0.04)
                            border.width: isActive ? 1.5 : 1
                            border.color: isActive ? root.colAccent : ColorUtils.applyAlpha(root.surfaceInk, 0.12)

                            HoverHandler { id: rowHover }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: Math.round(6 * root.scaleFactor)
                                spacing: Math.round(6 * root.scaleFactor)

                                // Active selection area (Radio + Name + URL)
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: Math.round(6 * root.scaleFactor)

                                        // Active selection radio
                                        Rectangle {
                                            implicitWidth: 16
                                            implicitHeight: 16
                                            radius: (8) * root.pageRound
                                            color: "transparent"
                                            border.width: 1.5
                                            border.color: isActive ? root.colAccent : ColorUtils.applyAlpha(root.surfaceInk, 0.4)
                                            Rectangle {
                                                anchors.centerIn: parent
                                                visible: isActive
                                                implicitWidth: 8
                                                implicitHeight: 8
                                                radius: (4) * root.pageRound
                                                color: root.colAccent
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            RowLayout {
                                                spacing: 4
                                                StyledText {
                                                    font.family: root.pageFamily
                                                    text: backendRow.modelData.name || "Backend"
                                                    font.weight: isActive ? Font.Bold : Font.DemiBold
                                                    font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 1.1)
                                                    color: isActive ? root.colAccent : root.surfaceInk
                                                    elide: Text.ElideRight
                                                }

                                                // Type badge
                                                Rectangle {
                                                    implicitHeight: 14
                                                    implicitWidth: typeBadgeTxt.implicitWidth + 6
                                                    radius: (3) * root.pageRound
                                                    color: ColorUtils.applyAlpha(root.surfaceInk, 0.12)
                                                    StyledText {
                                                        font.family: root.pageFamily
                                                        id: typeBadgeTxt
                                                        anchors.centerIn: parent
                                                        text: (backendRow.modelData.type || "custom").toUpperCase()
                                                        font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 0.8)
                                                        color: ColorUtils.applyAlpha(root.surfaceInk, 0.7)
                                                    }
                                                }
                                            }

                                            StyledText {
                                                font.family: root.pageFamily
                                                Layout.fillWidth: true
                                                text: backendRow.modelData.url || ""
                                                font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 0.9)
                                                color: ColorUtils.applyAlpha(root.surfaceInk, 0.6)
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    HoverHandler { id: selHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        gesturePolicy: TapHandler.WithinBounds
                                        onTapped: root.copilotService.setActiveBackend(backendRow.modelData.id)
                                    }
                                }

                                // Status dot
                                Rectangle {
                                    implicitHeight: 18
                                    implicitWidth: statusTxt.implicitWidth + 12
                                    radius: (9) * root.pageRound
                                    color: backendRow.statusObj.online
                                        ? ColorUtils.applyAlpha(root.colSuccess, 0.2)
                                        : ColorUtils.applyAlpha(root.colError, 0.2)
                                    StyledText {
                                        font.family: root.pageFamily
                                        id: statusTxt
                                        anchors.centerIn: parent
                                        text: backendRow.statusObj.statusText || (backendRow.statusObj.online ? Translation.tr("Online") : Translation.tr("Offline"))
                                        font.pixelSize: Math.round(Appearance.font.pixelSize.smallest * 0.8)
                                        font.weight: Font.DemiBold
                                        color: backendRow.statusObj.online ? root.colSuccess : root.colError
                                    }
                                    HoverHandler { id: stPillHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        gesturePolicy: TapHandler.WithinBounds
                                        onTapped: root.copilotService.testBackend(backendRow.modelData.id)
                                    }
                                }

                                // Test button
                                Rectangle {
                                    implicitWidth: 22
                                    implicitHeight: 22
                                    radius: (4) * root.pageRound
                                    color: ColorUtils.applyAlpha(root.surfaceInk, testBtnHov.hovered ? 0.22 : 0.08)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "wifi_find"
                                        iconSize: 13
                                        color: root.surfaceInk
                                    }
                                    HoverHandler { id: testBtnHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        gesturePolicy: TapHandler.WithinBounds
                                        onTapped: root.copilotService.testBackend(backendRow.modelData.id)
                                    }
                                }

                                // Edit button
                                Rectangle {
                                    implicitWidth: 22
                                    implicitHeight: 22
                                    radius: (4) * root.pageRound
                                    color: ColorUtils.applyAlpha(root.surfaceInk, editBtnHov.hovered ? 0.22 : 0.08)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "edit"
                                        iconSize: 13
                                        color: root.surfaceInk
                                    }
                                    HoverHandler { id: editBtnHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        gesturePolicy: TapHandler.WithinBounds
                                        onTapped: root.openEditForm(backendRow.modelData)
                                    }
                                }

                                // Delete button
                                Rectangle {
                                    visible: root.copilotService.backends.length > 1
                                    implicitWidth: 22
                                    implicitHeight: 22
                                    radius: (4) * root.pageRound
                                    color: ColorUtils.applyAlpha(root.colError, delBtnHov.hovered ? 0.35 : 0.15)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "delete"
                                        iconSize: 13
                                        color: root.colError
                                    }
                                    HoverHandler { id: delBtnHov; cursorShape: Qt.PointingHandCursor }
                                    TapHandler {
                                        gesturePolicy: TapHandler.WithinBounds
                                        onTapped: root.copilotService.removeBackend(backendRow.modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Add backend button
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.round(28 * root.scaleFactor)
                radius: (4) * root.pageRound
                color: ColorUtils.applyAlpha(root.colAccent, addHover.hovered ? 0.3 : 0.18)
                border.width: 1
                border.color: root.colAccent

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    MaterialSymbol { text: "add"; iconSize: 14; color: root.colAccent }
                    StyledText {
                        font.family: root.pageFamily
                        text: Translation.tr("Add new backend")
                        font.weight: Font.DemiBold
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        color: root.colAccent
                    }
                }
                HoverHandler { id: addHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.openAddForm() }
            }
        }
    }
}

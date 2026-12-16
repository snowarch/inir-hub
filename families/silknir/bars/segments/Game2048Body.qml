pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common.functions
import qs.modules.silknir.core
import "Game2048Logic.js" as Game

// Keyboard-first 2048 mini-game popup styled with SilkStyle tokens (0% idle CPU).
FocusScope {
    id: root

    focus: true
    implicitWidth: 300
    implicitHeight: 396

    property var targetScreen: null
    property var board: Game.newBoard()
    property var prevBoard: null
    property int score: 0
    property int prevScore: 0
    property bool won: false
    property bool keepPlaying: false
    property bool gameOver: false

    Component.onCompleted: root.forceActiveFocus()

    function resetGame(): void {
        root.board = Game.newBoard()
        root.prevBoard = null
        root.score = 0
        root.prevScore = 0
        root.won = false
        root.keepPlaying = false
        root.gameOver = false
        root.forceActiveFocus()
    }

    function undoMove(): void {
        if (!root.prevBoard) return
        root.board = root.prevBoard
        root.score = root.prevScore
        root.prevBoard = null
        root.gameOver = false
        root.won = !root.keepPlaying && Game.hasWon(root.board)
        root.forceActiveFocus()
    }

    function applyMove(dir: string): void {
        if (root.gameOver || (root.won && !root.keepPlaying)) return
        const res = Game.move(root.board, dir)
        if (!res.moved) return
        root.prevBoard = root.board
        root.prevScore = root.score
        root.board = res.board
        root.score = root.score + res.gained
        if (root.score > SilkConfig.game2048BestScore) {
            SilkConfig.setGame2048BestScore(root.score)
        }
        if (!root.keepPlaying && Game.hasWon(res.board)) {
            root.won = true
        }
        root.gameOver = !Game.canMove(res.board)
    }

    function tileBg(val: int): color {
        if (val <= 0) return SilkStyle.fillQuiet
        if (val === 2) return ColorUtils.mix(SilkStyle.colorPanelBase, SilkStyle.colorSilk, 0.88)
        if (val === 4) return ColorUtils.mix(SilkStyle.colorPanelBase, SilkStyle.colorBone, 0.78)
        if (val === 8) return ColorUtils.mix(SilkStyle.colorPanelBase, SilkStyle.colorSlate, 0.42)
        if (val === 16) return ColorUtils.mix(SilkStyle.colorPanelBase, SilkStyle.colorMoss, 0.38)
        if (val === 32) return ColorUtils.mix(SilkStyle.colorPanelBase, SilkStyle.colorOchre, 0.34)
        if (val === 64) return ColorUtils.mix(SilkStyle.colorPanelBase, SilkStyle.colorCrimsonDeep, 0.28)
        if (val === 128) return ColorUtils.mix(SilkStyle.colorPanelBase, SilkStyle.colorCrimson, 0.26)
        if (val === 256) return ColorUtils.mix(SilkStyle.colorPanelBase, SilkStyle.colorCitadel, 0.24)
        if (val === 512) return ColorUtils.mix(SilkStyle.colorAmber, SilkStyle.colorCrimson, 0.45)
        if (val === 1024) return ColorUtils.mix(SilkStyle.colorAmber, SilkStyle.colorOchre, 0.72)
        return SilkStyle.colorAmber
    }

    function tileBorder(val: int): color {
        if (val <= 0) return ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.14)
        if (val >= 512) return ColorUtils.applyAlpha(SilkStyle.colorAmber, 0.85)
        if (val >= 64) return ColorUtils.applyAlpha(SilkStyle.colorCrimson, 0.65)
        return SilkStyle.hairlineStrong
    }

    function tileTextColor(val: int): color {
        if (val >= 2048) return SilkStyle.inkOnAccent
        if (val >= 8) return SilkStyle.colorSilk
        return SilkStyle.colorBone
    }

    function tileFontSize(val: int): int {
        if (val >= 1024) return SilkStyle.typeMeta
        if (val >= 128) return SilkStyle.typeLabel
        return SilkStyle.typeTitle
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_A) {
            root.applyMove("left")
            event.accepted = true
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_D) {
            root.applyMove("right")
            event.accepted = true
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_W) {
            root.applyMove("up")
            event.accepted = true
        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_S) {
            root.applyMove("down")
            event.accepted = true
        } else if (event.key === Qt.Key_R) {
            root.resetGame()
            event.accepted = true
        } else if (event.key === Qt.Key_U) {
            root.undoMove()
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            SilkState.closeAll()
            event.accepted = true
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: SilkStyle.spaceSmall
        spacing: SilkStyle.spaceSmall

        // Header: title + SCORE/BEST + UNDO/NEW
        RowLayout {
            Layout.fillWidth: true
            spacing: SilkStyle.spaceSmall

            Text {
                text: "2048"
                font.family: SilkStyle.fontDisplay
                font.pixelSize: SilkStyle.typeTitle
                font.weight: Font.Bold
                color: SilkStyle.colorAmber
                Layout.alignment: Qt.AlignVCenter
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: 64
                implicitHeight: 34
                radius: SilkStyle.radiusChip
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.hairlineStrong

                Column {
                    anchors.centerIn: parent
                    spacing: 1
                    Text {
                        text: "SCORE"
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorMute
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                    Text {
                        text: String(root.score)
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMeta
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
            }

            Rectangle {
                implicitWidth: 64
                implicitHeight: 34
                radius: SilkStyle.radiusChip
                color: SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.hairlineStrong

                Column {
                    anchors.centerIn: parent
                    spacing: 1
                    Text {
                        text: "BEST"
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMicro
                        color: SilkStyle.colorAmber
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                    Text {
                        text: String(SilkConfig.game2048BestScore)
                        font.family: SilkStyle.fontMono
                        font.pixelSize: SilkStyle.typeMeta
                        font.weight: Font.DemiBold
                        color: SilkStyle.colorSilk
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: SilkStyle.spaceSmall

            Item { Layout.fillWidth: true }

            Rectangle {
                implicitWidth: 66
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: undoArea.containsMouse && root.prevBoard ? SilkStyle.fillHover : SilkStyle.fillQuiet
                border.width: 1
                border.color: root.prevBoard ? SilkStyle.hairlineStrong : ColorUtils.applyAlpha(SilkStyle.colorSilk, 0.12)
                opacity: root.prevBoard ? 1.0 : 0.45

                Text {
                    anchors.centerIn: parent
                    text: "UNDO (U)"
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    color: SilkStyle.colorBone
                }

                MouseArea {
                    id: undoArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: Boolean(root.prevBoard)
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.undoMove()
                }
            }

            Rectangle {
                implicitWidth: 62
                implicitHeight: 24
                radius: SilkStyle.radiusChip
                color: newArea.containsMouse ? SilkStyle.fillActive : SilkStyle.fillQuiet
                border.width: 1
                border.color: SilkStyle.colorAmber

                Text {
                    anchors.centerIn: parent
                    text: "NEW (R)"
                    font.family: SilkStyle.fontMono
                    font.pixelSize: SilkStyle.typeMicro
                    font.weight: Font.DemiBold
                    color: SilkStyle.colorSilk
                }

                MouseArea {
                    id: newArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.resetGame()
                }
            }
        }

        // 4x4 Board
        Rectangle {
            id: boardFrame
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 276
            implicitHeight: 276
            radius: SilkStyle.radiusCard
            color: SilkStyle.surface
            border.width: 1
            border.color: SilkStyle.hairlineStrong

            Grid {
                anchors.centerIn: parent
                columns: 4
                rows: 4
                spacing: 6

                Repeater {
                    model: 16
                    delegate: Rectangle {
                        required property int index
                        readonly property int val: root.board && index < root.board.length ? root.board[index] : 0

                        width: 60
                        height: 60
                        radius: SilkStyle.radiusChip
                        color: root.tileBg(val)
                        border.width: 1
                        border.color: root.tileBorder(val)

                        Text {
                            anchors.centerIn: parent
                            text: parent.val > 0 ? String(parent.val) : ""
                            font.family: SilkStyle.fontMono
                            font.pixelSize: root.tileFontSize(parent.val)
                            font.weight: Font.Bold
                            color: root.tileTextColor(parent.val)
                        }
                    }
                }
            }

            // Mouse / touchpad swipe support
            MouseArea {
                anchors.fill: parent
                property real startX: 0
                property real startY: 0
                onPressed: mouse => {
                    root.forceActiveFocus()
                    startX = mouse.x
                    startY = mouse.y
                }
                onReleased: mouse => {
                    const dx = mouse.x - startX
                    const dy = mouse.y - startY
                    if (Math.abs(dx) < 24 && Math.abs(dy) < 24) return
                    if (Math.abs(dx) >= Math.abs(dy)) {
                        root.applyMove(dx > 0 ? "right" : "left")
                    } else {
                        root.applyMove(dy > 0 ? "down" : "up")
                    }
                }
            }

            // Win / Game Over overlay banner
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                visible: (root.won && !root.keepPlaying) || root.gameOver
                color: SilkStyle.veilStrong
                border.width: 1
                border.color: root.gameOver ? SilkStyle.colorCrimson : SilkStyle.colorAmber

                Column {
                    anchors.centerIn: parent
                    spacing: SilkStyle.spaceMedium

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.gameOver ? "GAME OVER" : "2048 REACHED"
                        font.family: SilkStyle.fontDisplay
                        font.pixelSize: SilkStyle.typeTitle
                        font.weight: Font.Bold
                        color: root.gameOver ? SilkStyle.colorCrimson : SilkStyle.colorAmber
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: SilkStyle.spaceSmall

                        Rectangle {
                            visible: root.won && !root.keepPlaying && !root.gameOver
                            width: 88
                            height: 28
                            radius: SilkStyle.radiusChip
                            color: SilkStyle.fillActive
                            border.width: 1
                            border.color: SilkStyle.colorAmber

                            Text {
                                anchors.centerIn: parent
                                text: "CONTINUE"
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeMicro
                                font.weight: Font.DemiBold
                                color: SilkStyle.colorSilk
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.keepPlaying = true
                                    root.forceActiveFocus()
                                }
                            }
                        }

                        Rectangle {
                            width: 88
                            height: 28
                            radius: SilkStyle.radiusChip
                            color: SilkStyle.fillHover
                            border.width: 1
                            border.color: SilkStyle.hairlineStrong

                            Text {
                                anchors.centerIn: parent
                                text: "NEW GAME"
                                font.family: SilkStyle.fontMono
                                font.pixelSize: SilkStyle.typeMicro
                                font.weight: Font.DemiBold
                                color: SilkStyle.colorSilk
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.resetGame()
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Arrows / WASD · U undo · R new · Esc close"
            font.family: SilkStyle.fontMono
            font.pixelSize: SilkStyle.typeMicro
            color: SilkStyle.colorMute
        }
    }
}

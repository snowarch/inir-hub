.pragma library

var SIZE = 4

function cloneBoard(board) {
    var out = []
    for (var i = 0; i < SIZE * SIZE; i++) {
        out.push(board && i < board.length ? (board[i] | 0) : 0)
    }
    return out
}

function emptyCells(board) {
    var out = []
    for (var i = 0; i < SIZE * SIZE; i++) {
        if ((board[i] | 0) === 0) out.push(i)
    }
    return out
}

function spawnTile(board) {
    var next = cloneBoard(board)
    var empties = emptyCells(next)
    if (empties.length === 0) return next
    var pick = empties[Math.floor(Math.random() * empties.length)]
    next[pick] = Math.random() < 0.9 ? 2 : 4
    return next
}

function newBoard() {
    var empty = []
    for (var i = 0; i < SIZE * SIZE; i++) empty.push(0)
    return spawnTile(spawnTile(empty))
}

function _slideLine(line) {
    var compact = []
    for (var i = 0; i < line.length; i++) {
        if (line[i] !== 0) compact.push(line[i])
    }
    var merged = []
    var gained = 0
    for (var j = 0; j < compact.length; j++) {
        if (j + 1 < compact.length && compact[j] === compact[j + 1]) {
            var val = compact[j] * 2
            merged.push(val)
            gained += val
            j++
        } else {
            merged.push(compact[j])
        }
    }
    while (merged.length < SIZE) merged.push(0)
    return { line: merged, gained: gained }
}

function move(board, dir) {
    var src = cloneBoard(board)
    var next = cloneBoard(board)
    var totalGained = 0
    var moved = false

    for (var i = 0; i < SIZE; i++) {
        var line = []
        for (var j = 0; j < SIZE; j++) {
            var idx = 0
            if (dir === "left") idx = i * SIZE + j
            else if (dir === "right") idx = i * SIZE + (SIZE - 1 - j)
            else if (dir === "up") idx = j * SIZE + i
            else if (dir === "down") idx = (SIZE - 1 - j) * SIZE + i
            else return { board: src, moved: false, gained: 0 }
            line.push(src[idx])
        }
        var res = _slideLine(line)
        totalGained += res.gained
        for (var k = 0; k < SIZE; k++) {
            var outIdx = 0
            if (dir === "left") outIdx = i * SIZE + k
            else if (dir === "right") outIdx = i * SIZE + (SIZE - 1 - k)
            else if (dir === "up") outIdx = k * SIZE + i
            else outIdx = (SIZE - 1 - k) * SIZE + i
            if (next[outIdx] !== res.line[k]) moved = true
            next[outIdx] = res.line[k]
        }
    }

    if (moved) next = spawnTile(next)
    return { board: next, moved: moved, gained: totalGained }
}

function canMove(board) {
    if (!board || board.length < SIZE * SIZE) return false
    for (var r = 0; r < SIZE; r++) {
        for (var c = 0; c < SIZE; c++) {
            var v = board[r * SIZE + c] | 0
            if (v === 0) return true
            if (c + 1 < SIZE && v === (board[r * SIZE + (c + 1)] | 0)) return true
            if (r + 1 < SIZE && v === (board[(r + 1) * SIZE + c] | 0)) return true
        }
    }
    return false
}

function hasWon(board) {
    if (!board) return false
    for (var i = 0; i < board.length; i++) {
        if ((board[i] | 0) >= 2048) return true
    }
    return false
}

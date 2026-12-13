.pragma library

function pad2(n) {
    return n < 10 ? ("0" + n) : String(n)
}

function dateKey(d) {
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
}

function todayDate() {
    var now = new Date()
    return new Date(now.getFullYear(), now.getMonth(), now.getDate())
}

function parseDateKey(key) {
    if (!key || typeof key !== "string") return todayDate()
    var part = key.substring(0, 10).split("-")
    if (part.length !== 3) return todayDate()
    var y = parseInt(part[0], 10)
    var m = parseInt(part[1], 10)
    var d = parseInt(part[2], 10)
    if (isNaN(y) || isNaN(m) || isNaN(d)) return todayDate()
    return new Date(y, m - 1, d)
}

function parseDateTime(iso) {
    if (!iso || typeof iso !== "string") return null
    var raw = iso.trim()
    if (raw.length === 10) {
        return parseDateKey(raw)
    }
    var m = raw.match(/^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2}))?/)
    if (!m) {
        var fallback = new Date(raw)
        return isNaN(fallback.getTime()) ? null : fallback
    }
    return new Date(
        parseInt(m[1], 10),
        parseInt(m[2], 10) - 1,
        parseInt(m[3], 10),
        parseInt(m[4], 10),
        parseInt(m[5], 10),
        m[6] ? parseInt(m[6], 10) : 0
    )
}

function addDays(date, days) {
    return new Date(date.getFullYear(), date.getMonth(), date.getDate() + days)
}

function addMonths(date, delta) {
    var targetMonth = date.getMonth() + delta
    var y = date.getFullYear() + Math.floor(targetMonth / 12)
    var m = ((targetMonth % 12) + 12) % 12
    var maxDay = new Date(y, m + 1, 0).getDate()
    return new Date(y, m, Math.min(date.getDate(), maxDay))
}

function startOfWeek(date, weekStartsMonday) {
    var dow = date.getDay()
    var offset = weekStartsMonday ? ((dow + 6) % 7) : dow
    return addDays(date, -offset)
}

function buildMonthGrid(year, monthIndex, weekStartsMonday, todayKeyOverride) {
    var first = new Date(year, monthIndex, 1)
    var start = startOfWeek(first, weekStartsMonday)
    var todayStr = (todayKeyOverride && todayKeyOverride.length >= 10) ? todayKeyOverride : dateKey(todayDate())
    var cells = []
    for (var i = 0; i < 42; i++) {
        var cur = addDays(start, i)
        var k = dateKey(cur)
        cells.push({
            key: k,
            year: cur.getFullYear(),
            month: cur.getMonth(),
            day: cur.getDate(),
            inMonth: cur.getMonth() === monthIndex,
            isToday: k === todayStr,
            weekday: cur.getDay()
        })
    }
    return cells
}

function buildWeekDays(anchorDate, weekStartsMonday, todayKeyOverride) {
    var start = startOfWeek(anchorDate, weekStartsMonday)
    var todayStr = (todayKeyOverride && todayKeyOverride.length >= 10) ? todayKeyOverride : dateKey(todayDate())
    var out = []
    for (var i = 0; i < 7; i++) {
        var cur = addDays(start, i)
        var k = dateKey(cur)
        out.push({
            key: k,
            year: cur.getFullYear(),
            month: cur.getMonth(),
            day: cur.getDate(),
            weekday: cur.getDay(),
            isToday: k === todayStr
        })
    }
    return out
}

function formatTime(iso, use24Hour) {
    var dt = parseDateTime(iso)
    if (!dt) return ""
    var h = dt.getHours()
    var m = dt.getMinutes()
    if (use24Hour) {
        return pad2(h) + ":" + pad2(m)
    }
    var suffix = h >= 12 ? "PM" : "AM"
    var h12 = h % 12
    if (h12 === 0) h12 = 12
    return h12 + ":" + pad2(m) + " " + suffix
}

function formatHourLabel(hour, use24Hour) {
    if (use24Hour) return pad2(hour) + ":00"
    if (hour === 0) return "12 AM"
    if (hour < 12) return hour + " AM"
    if (hour === 12) return "12 PM"
    return (hour - 12) + " PM"
}

function formatIsoTimePart(iso) {
    var dt = parseDateTime(iso)
    if (!dt) return "09:00"
    return pad2(dt.getHours()) + ":" + pad2(dt.getMinutes())
}

function minutesFromMidnight(iso) {
    var dt = parseDateTime(iso)
    if (!dt) return 0
    return dt.getHours() * 60 + dt.getMinutes()
}

function eventSpansDay(ev, dayKeyStr) {
    if (!ev || !ev.start) return false
    var sKey = String(ev.start).substring(0, 10)
    var eKey = ev.end ? String(ev.end).substring(0, 10) : sKey
    if (ev.allDay) {
        var sDate = parseDateKey(sKey)
        var eDate = parseDateKey(eKey)
        var inclusiveEnd = eDate > sDate ? addDays(eDate, -1) : sDate
        var target = parseDateKey(dayKeyStr)
        return target >= sDate && target <= inclusiveEnd
    }
    return dayKeyStr >= sKey && dayKeyStr <= eKey
}

function buildDateIndex(events) {
    var index = {}
    if (!events || !events.length) return index
    for (var i = 0; i < events.length; i++) {
        var ev = events[i]
        if (!ev || !ev.start) continue
        var sKey = String(ev.start).substring(0, 10)
        var eKey = ev.end ? String(ev.end).substring(0, 10) : sKey
        var sDate = parseDateKey(sKey)
        var eDate = parseDateKey(eKey)
        var endInclusive = ev.allDay && eDate > sDate ? addDays(eDate, -1) : eDate
        var cursor = sDate
        var guard = 0
        while (cursor <= endInclusive && guard < 62) {
            var k = dateKey(cursor)
            if (!index[k]) index[k] = []
            index[k].push(ev)
            cursor = addDays(cursor, 1)
            guard++
        }
    }
    return index
}

function _capitalize(s) {
    if (!s || s.length === 0) return ""
    return s.charAt(0).toUpperCase() + s.slice(1)
}

function monthNames(locale) {
    var loc = locale || Qt.locale()
    var names = []
    for (var m = 0; m < 12; m++) {
        var s = loc.monthName(m, 0)
        names.push(_capitalize(s || String(m + 1)))
    }
    return names
}

function weekdayShortNames(weekStartsMonday, locale) {
    var loc = locale || Qt.locale()
    var names = []
    for (var i = 0; i < 7; i++) {
        var qtDay = weekStartsMonday ? (i + 1) : (i === 0 ? 7 : i)
        var s = loc.dayName(qtDay, 1)
        s = (s || String(i)).replace(/\.$/, "")
        names.push(_capitalize(s))
    }
    return names
}

function weekdayNarrowNames(weekStartsMonday, locale) {
    var shorts = weekdayShortNames(weekStartsMonday, locale)
    var out = []
    for (var i = 0; i < shorts.length; i++) {
        out.push(shorts[i].substring(0, 2))
    }
    return out
}

function formatFullDate(date, locale) {
    var loc = locale || Qt.locale()
    return _capitalize(loc.toString(date, "dddd, d MMMM yyyy"))
}

function extractMeetingLink(location, description) {
    var combined = String(location || "") + " " + String(description || "")
    var patterns = [
        /https?:\/\/meet\.google\.com\/[a-z0-9-]+/i,
        /https?:\/\/[a-z0-9.-]*zoom\.us\/[jw]\/[^\s<>")]+/i,
        /https?:\/\/teams\.microsoft\.com\/l\/meetup-join\/[^\s<>")]+/i,
        /https?:\/\/teams\.live\.com\/meet\/[^\s<>")]+/i,
        /https?:\/\/meet\.jit\.si\/[^\s<>")]+/i,
        /https?:\/\/[a-z0-9.-]*webex\.com\/[^\s<>")]+/i,
        /https?:\/\/discord\.gg\/[^\s<>")]+/i
    ]
    for (var i = 0; i < patterns.length; i++) {
        var m = combined.match(patterns[i])
        if (m && m[0]) return m[0]
    }
    return ""
}

function minsToHHMM(totalMin) {
    var clamped = Math.max(0, Math.min(23 * 60 + 59, Math.round(totalMin)))
    return pad2(Math.floor(clamped / 60)) + ":" + pad2(clamped % 60)
}

function shiftEventToDay(ev, targetDayKey) {
    if (!ev || !targetDayKey || targetDayKey.length < 10) return null
    var origStartKey = String(ev.start || "").substring(0, 10)
    if (origStartKey === targetDayKey) return null
    var origS = parseDateKey(origStartKey)
    var newS = parseDateKey(targetDayKey)
    var diffDays = Math.round((newS.getTime() - origS.getTime()) / 86400000)
    if (diffDays === 0) return null
    var origEndKey = String(ev.end || ev.start || origStartKey).substring(0, 10)
    var newEndKey = dateKey(addDays(parseDateKey(origEndKey), diffDays))
    if (ev.allDay) {
        return { start: targetDayKey, end: newEndKey }
    }
    var sTime = formatIsoTimePart(ev.start)
    var eTime = formatIsoTimePart(ev.end || ev.start)
    return {
        start: targetDayKey + "T" + sTime + ":00",
        end: newEndKey + "T" + eTime + ":00"
    }
}

// Compute side-by-side column positions for overlapping timed events (Google Calendar style)
function layoutTimedEvents(events) {
    if (!events || events.length === 0) return []
    var items = []
    for (var i = 0; i < events.length; i++) {
        var ev = events[i]
        var s = minutesFromMidnight(ev.start)
        var rawE = minutesFromMidnight(ev.end)
        var dur = Math.max(30, rawE > s ? (rawE - s) : 60)
        items.push({ event: ev, startMin: s, endMin: s + dur, durMin: dur, col: 0, colCount: 1 })
    }
    items.sort(function(a, b) {
        if (a.startMin !== b.startMin) return a.startMin - b.startMin
        return b.durMin - a.durMin
    })

    // Partition into connected overlap clusters
    var cluster = []
    var clusterEnd = -1
    function finalizeCluster(list) {
        if (list.length === 0) return
        var colEnds = []
        for (var j = 0; j < list.length; j++) {
            var it = list[j]
            var placed = -1
            for (var c = 0; c < colEnds.length; c++) {
                if (colEnds[c] <= it.startMin) {
                    placed = c
                    break
                }
            }
            if (placed === -1) {
                placed = colEnds.length
                colEnds.push(it.endMin)
            } else {
                colEnds[placed] = it.endMin
            }
            it.col = placed
        }
        var totalCols = Math.max(1, colEnds.length)
        for (var k = 0; k < list.length; k++) {
            list[k].colCount = totalCols
        }
    }

    for (var m = 0; m < items.length; m++) {
        var cur = items[m]
        if (cluster.length > 0 && cur.startMin >= clusterEnd) {
            finalizeCluster(cluster)
            cluster = []
            clusterEnd = -1
        }
        cluster.push(cur)
        if (cur.endMin > clusterEnd) clusterEnd = cur.endMin
    }
    finalizeCluster(cluster)
    return items
}

// Natural-language quick event/task parser (ES + EN)
function parseQuickInput(rawText, baseDate) {
    var text = String(rawText || "").trim()
    if (!text) return null
    var ref = baseDate ? new Date(baseDate.getFullYear(), baseDate.getMonth(), baseDate.getDate()) : todayDate()
    var isTask = false

    // Optional task prefix: "tarea: ..." or "task: ..." or "todo: ..."
    var taskMatch = text.match(/^(?:tarea|task|todo)\s*[:\-]\s*(.+)$/i)
    if (taskMatch) {
        isTask = true
        text = taskMatch[1].trim()
    }

    var targetDate = new Date(ref.getFullYear(), ref.getMonth(), ref.getDate())
    var dateMatched = false

    function stripToken(regex) {
        var m = text.match(regex)
        if (!m) return null
        text = (text.slice(0, m.index) + " " + text.slice(m.index + m[0].length)).replace(/\s+/g, " ").trim()
        return m
    }

    // 1. Explicit date YYYY-MM-DD or DD/MM(/YYYY)
    var isoM = stripToken(/\b(20\d{2})-(\d{1,2})-(\d{1,2})\b/)
    if (isoM) {
        targetDate = new Date(parseInt(isoM[1], 10), parseInt(isoM[2], 10) - 1, parseInt(isoM[3], 10))
        dateMatched = true
    } else {
        var dmyM = stripToken(/\b(\d{1,2})\/(\d{1,2})(?:\/(20\d{2}))?\b/)
        if (dmyM) {
            var y = dmyM[3] ? parseInt(dmyM[3], 10) : ref.getFullYear()
            targetDate = new Date(y, parseInt(dmyM[2], 10) - 1, parseInt(dmyM[1], 10))
            dateMatched = true
        }
    }

    // 2. Relative days (ES & EN)
    if (!dateMatched) {
        if (stripToken(/\b(?:pasado\s+mañana|pasado\s+manana|day\s+after\s+tomorrow)\b/i)) {
            targetDate = addDays(ref, 2)
            dateMatched = true
        } else if (stripToken(/\b(?:mañana|manana|tomorrow|tmrw)\b/i)) {
            targetDate = addDays(ref, 1)
            dateMatched = true
        } else if (stripToken(/\b(?:hoy|today)\b/i)) {
            targetDate = ref
            dateMatched = true
        }
    }

    // 3. Weekday names (ES & EN) -> next occurrence
    if (!dateMatched) {
        var dayMap = {
            domingo: 0, dom: 0, sunday: 0, sun: 0,
            lunes: 1, lun: 1, monday: 1, mon: 1,
            martes: 2, mar: 2, tuesday: 2, tue: 2,
            miercoles: 3, "miércoles": 3, mie: 3, wednesday: 3, wed: 3,
            jueves: 4, jue: 4, thursday: 4, thu: 4,
            viernes: 5, vie: 5, friday: 5, fri: 5,
            sabado: 6, "sábado": 6, sab: 6, saturday: 6, sat: 6
        }
        var wdM = stripToken(/\b(?:el\s+|next\s+|on\s+)?(domingo|dom|sunday|sun|lunes|lun|monday|mon|martes|mar|tuesday|tue|mi[eé]rcoles|mie|wednesday|wed|jueves|jue|thursday|thu|viernes|vie|friday|fri|s[aá]bado|sab|saturday|sat)\b/i)
        if (wdM) {
            var k = wdM[1].toLowerCase()
            if (dayMap[k] !== undefined) {
                var diff = (dayMap[k] - ref.getDay() + 7) % 7
                if (diff === 0) diff = 7
                targetDate = addDays(ref, diff)
                dateMatched = true
            }
        }
    }

    // 4. Duration (e.g. "30m", "45min", "1h", "1.5h", "2h30m")
    var durMin = 60
    var durM = stripToken(/\b(?:por\s+|for\s+)?(\d+(?:\.\d+)?)\s*(?:h|hr|hrs|hora|horas)\s*(?:(\d+)\s*(?:m|min|mins))?\b/i)
    if (durM) {
        durMin = Math.round(parseFloat(durM[1]) * 60) + (durM[2] ? parseInt(durM[2], 10) : 0)
    } else {
        var minM = stripToken(/\b(?:por\s+|for\s+)?(\d{1,3})\s*(?:m|min|mins|minutos)\b/i)
        if (minM) durMin = Math.max(15, parseInt(minM[1], 10))
    }
    durMin = Math.max(15, Math.min(12 * 60, durMin))

    // 5. Time (e.g. "15:30", "3:30pm", "3pm", "a las 10", "at 9")
    var startMin = -1
    var t12 = stripToken(/\b(?:a\s+las\s+|at\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b/i)
    if (t12) {
        var hh = parseInt(t12[1], 10) % 12
        if (t12[3].toLowerCase() === "pm") hh += 12
        var mm = t12[2] ? parseInt(t12[2], 10) : 0
        if (hh >= 0 && hh <= 23 && mm >= 0 && mm <= 59) startMin = hh * 60 + mm
    } else {
        var t24 = stripToken(/\b(?:a\s+las\s+|at\s+)?([01]?\d|2[0-3]):([0-5]\d)\b/i)
        if (t24) {
            startMin = parseInt(t24[1], 10) * 60 + parseInt(t24[2], 10)
        } else {
            var tBare = stripToken(/\b(?:a\s+las|at)\s+([01]?\d|2[0-3])\b/i)
            if (tBare) startMin = parseInt(tBare[1], 10) * 60
        }
    }

    var allDay = startMin < 0
    var sKey = dateKey(targetDate)
    var sTime = allDay ? "09:00" : minsToHHMM(startMin)
    var eTime = allDay ? "10:00" : minsToHHMM(Math.min(23 * 60 + 55, startMin + durMin))
    var cleanTitle = text.replace(/^[-:,\s]+|[-:,\s]+$/g, "")

    return {
        isTask: isTask,
        title: cleanTitle || rawText.trim(),
        dateKey: sKey,
        allDay: allDay,
        startTime: sTime,
        endTime: eTime,
        durationMinutes: durMin
    }
}

function formatDayAgendaText(dayKeyStr, dayEvents, dayTasks, use24Hour, locale) {
    var dt = parseDateKey(dayKeyStr)
    var header = formatFullDate(dt, locale) || dayKeyStr
    var lines = ["📅 " + header]
    var evs = (dayEvents || []).filter(function(e) { return !e.isTask })
    if (evs.length > 0) {
        lines.push("")
        for (var i = 0; i < evs.length; i++) {
            var ev = evs[i]
            var when = ev.allDay ? "All day" : (formatTime(ev.start, use24Hour) + "–" + formatTime(ev.end, use24Hour))
            var loc = ev.location ? (" (" + ev.location + ")") : ""
            lines.push("• " + when + " — " + (ev.title || "(No title)") + loc)
        }
    }
    var tks = dayTasks || []
    if (tks.length > 0) {
        lines.push("")
        for (var j = 0; j < tks.length; j++) {
            var tk = tks[j]
            var mark = tk.completed ? "[x] " : "[ ] "
            var tStr = tk.dueTime ? (tk.dueTime + " ") : ""
            lines.push(mark + tStr + (tk.title || "(No title)"))
        }
    }
    if (evs.length === 0 && tks.length === 0) {
        lines.push("—")
    }
    return lines.join("\n")
}

function taskToCalendarEvent(tk, index, defaultListName, defaultTitle) {
    var due = String(tk.dueDate || "")
    if (due.length < 10) return null
    var dTime = String(tk.dueTime || "")
    var hasTime = dTime.length >= 4
    var endTime = dTime
    if (hasTime) {
        var tp = dTime.split(":")
        var hh = Math.min(23, (parseInt(tp[0], 10) || 9) + 1)
        endTime = pad2(hh) + ":" + (tp[1] || "00")
    }
    return {
        id: "task:" + String(tk.id || index),
        masterId: String(tk.id || ""),
        isTask: true,
        taskObj: tk,
        completed: Boolean(tk.completed),
        priority: String(tk.priority || "normal"),
        calendarId: String(tk.listId || "tlist_local"),
        calendarName: String(tk.listName || defaultListName),
        provider: String(tk.provider || "local"),
        writable: Boolean(tk.writable),
        title: String(tk.title || defaultTitle),
        description: String(tk.notes || ""),
        location: "",
        start: hasTime ? (due + "T" + dTime + ":00") : due,
        end: hasTime ? (due + "T" + endTime + ":00") : due,
        allDay: !hasTime,
        color: String(tk.color || ""),
        recurrence: "none",
        recurrenceUntil: "",
        reminderMinutes: 0
    }
}

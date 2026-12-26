.pragma library

// Calendar dates are local dates; noon avoids midnight/DST ambiguity.
function key(date) {
    return date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0") + "-" + String(date.getDate()).padStart(2, "0")
}
function date(value) {
    const parts = String(value).split("-").map(Number)
    return new Date(parts[0], parts[1] - 1, parts[2], 12)
}
function shift(value, delta) {
    const d = date(value)
    d.setDate(d.getDate() + delta)
    return key(d)
}
function monthStart(value) {
    const d = date(value)
    return key(new Date(d.getFullYear(), d.getMonth(), 1, 12))
}
function moveMonth(value, delta) {
    const d = date(value)
    return key(new Date(d.getFullYear(), d.getMonth() + delta, 1, 12))
}
function entries(days, value) {
    return Array.isArray(days[value]) ? days[value] : []
}
function total(days, value) {
    return entries(days, value).reduce((sum, entry) => sum + (Number(entry.ml) || 0), 0)
}
function series(days, end, size) {
    return Array.from({ length: size }, (_, i) => {
        const day = shift(end, i - size + 1)
        return { day, ml: total(days, day) }
    })
}
function stats(values, goal) {
    const total = values.reduce((sum, v) => sum + v.ml, 0)
    return {
        total,
        average: Math.round(total / Math.max(1, values.length)),
        logged: values.filter(v => v.ml > 0).length,
        completed: values.filter(v => v.ml >= goal).length
    }
}
function streak(days, today, goal) {
    let day = today
    if (total(days, day) < goal)
        day = shift(day, -1)
    let count = 0
    // At most the number of stored dates; avoids a loop over unbounded time.
    for (let i = 0; i < Object.keys(days).length && total(days, day) >= goal; i++) {
        count++
        day = shift(day, -1)
    }
    return count
}
function rolling(days, values) {
    return values.map(value => ({
        day: value.day,
        ml: Math.round(series(days, value.day, 7).reduce((sum, v) => sum + v.ml, 0) / 7)
    }))
}
function slots(days, values) {
    const amounts = [0, 0, 0, 0]
    let invalid = 0
    for (const value of values) {
        for (const entry of entries(days, value.day)) {
            const match = /T(\d{2}):[0-5]\d/.exec(String(entry.time))
            const hour = match ? Number(match[1]) : -1
            if (hour < 0 || hour > 23) {
                invalid++
                continue
            }
            amounts[Math.floor(hour / 6)] += Number(entry.ml) || 0
        }
    }
    return { amounts, invalid, total: amounts.reduce((sum, ml) => sum + ml, 0) }
}
function monthGrid(value, days, today) {
    const first = monthStart(value)
    const weekday = (date(first).getDay() + 6) % 7
    return Array.from({ length: 42 }, (_, i) => {
        const day = shift(first, i - weekday)
        return { day, ml: total(days, day), inMonth: day.slice(0, 7) === first.slice(0, 7), future: day > today }
    })
}
function amount(ml, locale) {
    if (ml < 1000) return ml + " ml"
    const digits = ml % 1000 === 0 ? 0 : ml % 100 === 0 ? 1 : ml % 10 === 0 ? 2 : 3
    return (ml / 1000).toLocaleString(locale, "f", digits) + " L"
}
function dateLabel(value, locale, short) {
    const d = date(value)
    const format = locale.dateFormat(1) // QLocale::ShortFormat
    // Keep the compact chart label readable while preserving regional order.
    const monthFirst = format.indexOf("M") < format.indexOf("d")
    return Qt.formatDate(d, short ? (monthFirst ? "MM/dd" : "dd/MM") : format)
}
function timeLabel(value) {
    const match = /T(\d\d:[0-5]\d)/.exec(String(value))
    return match ? match[1] : "—"
}

// Keep ordinary values legible when exceptional readings would distort the chart.
// This affects the plot only, never numerical totals or recorded entries.
function chartCeiling(values, goal) {
    const base = Math.max(1, goal)
    return Math.max(base, ...values.filter(v => v.ml <= base * 3).map(v => v.ml))
}
function capped(values, ceiling) {
    return values.some(value => value.ml > ceiling)
}

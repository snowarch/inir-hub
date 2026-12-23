.pragma library

// Group only observed names, not executable identities. A name can be shared.
function build(rows, query, filter, byActivity, expanded) {
    const needle = String(query || "").trim().toLowerCase()
    const groups = ({})
    for (const row of rows) {
        const text = [row.process, row.pid, row.local, row.remote, row.protocol].join(" ").toLowerCase()
        if (needle && !text.includes(needle)) continue
        if (filter === "TCP" && row.protocol !== "TCP") continue
        if (filter === "UDP" && row.protocol !== "UDP") continue
        if (filter === "local" && row.scope !== "local") continue
        if (filter === "external" && row.scope !== "external") continue
        const known = Boolean(row.pid) && row.process !== "Unknown process"
        const key = known ? "name:" + row.process.toLowerCase() : "unknown:" + (row.cookie || row.local + "|" + row.remote + "|" + row.protocol)
        if (!groups[key]) groups[key] = { kind: "group", key: key, name: row.process, members: [], activity: 0, measured: false, incomplete: false }
        const group = groups[key]
        group.members.push(row)
        if (row.rxRate !== null && row.rxRate !== undefined) { group.activity += row.rxRate; group.measured = true }
        if (row.txRate !== null && row.txRate !== undefined) { group.activity += row.txRate; group.measured = true }
        if (row.rxRate === null || row.rxRate === undefined || row.txRate === null || row.txRate === undefined) group.incomplete = true
    }
    const sorted = Object.values(groups).sort((a, b) => {
        if (byActivity && a.activity !== b.activity) return b.activity - a.activity
        return a.name.localeCompare(b.name) || a.key.localeCompare(b.key)
    })
    const result = []
    for (const group of sorted) {
        group.members.sort((a, b) => {
            const aRate = (a.rxRate || 0) + (a.txRate || 0)
            const bRate = (b.rxRate || 0) + (b.txRate || 0)
            return (byActivity ? bRate - aRate : 0) || String(a.remote).localeCompare(String(b.remote))
        })
        if (group.members.length === 1) {
            result.push(Object.assign({}, group.members[0], { kind: "connection" }))
        } else {
            group.count = group.members.length
            group.expanded = Boolean(expanded[group.key])
            result.push(group)
            if (group.expanded) {
                for (const row of group.members) result.push(Object.assign({}, row, { kind: "connection", grouped: true }))
            }
        }
    }
    return result
}

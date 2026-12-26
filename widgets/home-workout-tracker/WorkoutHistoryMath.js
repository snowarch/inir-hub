.pragma library

const exercises = ["pushups", "crunches", "squats", "plank"]
function labelKey(id) {
    return ({pushups:"Push-ups", crunches:"Crunches", squats:"Squats", plank:"Plank", bridge:"Glute bridge"})[id] ?? id
}
function icon(id) {
    return ({pushups:"fitness_center",crunches:"exercise",squats:"directions_run",plank:"timer",bridge:"accessibility_new"})[id] ?? "fitness_center"
}
// Catalogue is authoritative. Legacy built-ins and orphaned journal IDs remain accessible.
function catalogue(items,journal) {
    const output=[], ids=new Set()
    function add(item) {
        if (!item || typeof item.id!=="string" || !item.id || ids.has(item.id)) return
        ids.add(item.id)
        output.push({id:item.id,name:String(item.name||item.id),custom:item.custom===true,icon:String(item.icon||"fitness_center"),unit:item.unit==="seconds"?"seconds":"reps"})
    }
    if (Array.isArray(items)) items.forEach(add)
    if (!output.length) exercises.forEach(id=>add({id,name:labelKey(id),icon:icon(id),unit:id==="plank"?"seconds":"reps"}))
    Object.values(journal||{}).forEach(rows=>{
        if (!Array.isArray(rows)) return
        rows.forEach(row=>{
            if (!row || typeof row.exercise!=="string" || ids.has(row.exercise)) return
            const id=row.exercise
            add({id,name:typeof row.name==="string"&&row.name.length?row.name:labelKey(id),custom:id.startsWith("custom-"),icon:icon(id),unit:row.unit==="seconds"||id==="plank"?"seconds":"reps"})
        })
    })
    return output
}
function key(date) { return date.getFullYear()+"-"+String(date.getMonth()+1).padStart(2,"0")+"-"+String(date.getDate()).padStart(2,"0") }
function shift(value, delta) {
    const [y,m,d]=value.split("-").map(Number), date=new Date(y,m-1,d,12);
    date.setDate(date.getDate()+delta); return key(date)
}
function entries(journal, day, id) { return (Array.isArray(journal?.[day]) ? journal[day] : []).filter(v => v.exercise === id && Number.isFinite(Number(v.amount)) && Number(v.amount)>0) }
function total(journal, day, id) { return entries(journal, day,id).reduce((sum,row) => sum + Number(row.amount),0) }
function series(journal,end,count,id) { return Array.from({length:count},(_,index)=>{const day=shift(end,index-count+1); return {day,amount:total(journal,day,id)}}) }
function stats(values,goal) { return { total:values.reduce((sum,row)=>sum+row.amount,0), logged:values.filter(row=>row.amount>0).length, goalDays:goal>0 ? values.filter(row=>row.amount>=goal).length : 0 } }
function dateLabel(day,locale,short=false) {
    const [y,m,d]=day.split("-").map(Number), date=new Date(y,m-1,d,12)
    const format=locale.dateFormat(1)
    return Qt.formatDate(date,short?(format.indexOf("M")<format.indexOf("d")?"MM/dd":"dd/MM"):format)
}
function timeLabel(value) { const match=/T([012]\d:[0-5]\d)/.exec(String(value));return match?match[1]:"—" }

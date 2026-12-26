.pragma library
// Manual Vivid palette seed colors, selected explicitly; native theme is the default in HomeWorkout.qml.
var exercises = [
    {id:"pushups",name:"Push-ups",icon:"fitness_center",goal:20,step:1,accent:"#82AAFF",unit:"reps"}, // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
    {id:"crunches",name:"Crunches",icon:"exercise",goal:20,step:1,accent:"#c792ea",unit:"reps"}, // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
    {id:"squats",name:"Squats",icon:"directions_run",goal:30,step:1,accent:"#f5b879",unit:"reps"}, // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
    {id:"plank",name:"Plank",icon:"timer",goal:60,step:5,accent:"#65cce7",unit:"seconds"}, // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
]
function byId(id){return exercises.find(e=>e.id===id) ?? exercises[0]}
function total(days,day,id){return (days[day] ?? []).filter(e=>e.exercise===id).reduce((sum,e)=>sum+Number(e.amount),0)}

function cleanName(value) {
    var name=String(value ?? "").trim().replace(/ +/g," ")
    if (typeof name.normalize==="function") name=name.normalize("NFC")
    return name
}
function validName(value) {
    const name=cleanName(value)
    return name.length>=1 && name.length<=40 && !/[<>\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e\u2060-\u206f\ufeff]/.test(String(value))
}
function validCustomId(id) { return /^custom-[A-Za-z0-9][A-Za-z0-9-]{0,56}$/.test(id) }
function validUnit(unit) { return unit==="reps" || unit==="seconds" }
function maxForUnit(unit) { return unit==="seconds" ? 3600 : 1000 }
function customItem(record) {
    const colors=["#69c9e6","#c792ea","#f5b879","#65d2a3","#82aaff"] // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
    const hash=record.id.split("").reduce((sum,c)=>sum+c.charCodeAt(0),0)
    return {id:record.id,name:record.name,icon:record.unit==="seconds"?"timer":"fitness_center",
        unit:record.unit,goal:record.goal,step:record.step,shown:record.shown,archived:record.archived===true,custom:true,accent:colors[hash%colors.length]}
}
function validRecord(r) {
    return r && validCustomId(r.id) && validName(r.name) && validUnit(r.unit)
        && Number.isInteger(r.goal) && r.goal>=1 && r.goal<=maxForUnit(r.unit)
        && Number.isInteger(r.step) && r.step>=1 && r.step<=maxForUnit(r.unit) && typeof r.shown==="boolean" && (r.archived===undefined || typeof r.archived==="boolean")
}
function parseCatalogue(value) {
    try {
        const a=JSON.parse(String(value ?? "[]"))
        if (!Array.isArray(a) || a.some(r=>!validRecord(r)) || new Set(a.map(r=>r.id)).size!==a.length) throw Error()
        return {ok:true,items:a.map(r=>({id:r.id,name:cleanName(r.name),unit:r.unit,goal:r.goal,step:r.step,shown:r.shown,archived:r.archived===true}))}
    } catch (_) { return {ok:false,items:[]} }
}
function recordOf(e) { return {id:e.id,name:e.name,unit:e.unit,goal:e.goal,step:e.step,shown:e.shown,archived:e.archived===true} }
function mergeCatalogue(records,registry) {
    const known=[]
    for (const original of records) {
        const r=Object.assign({},original), meta=registry[r.id]
        if (meta) { r.name=meta.name; r.unit=meta.unit; r.goal=Math.min(r.goal,maxForUnit(r.unit)); r.step=Math.min(r.step,maxForUnit(r.unit)) }
        known.push(r)
    }
    for (const id of Object.keys(registry)) {
        const m=registry[id]
        if (validCustomId(id) && validName(m.name) && validUnit(m.unit) && !known.some(e=>e.id===id))
            known.push({id:id,name:m.name,unit:m.unit,goal:m.unit==="seconds"?60:20,step:m.unit==="seconds"?5:1,shown:false,archived:false})
    }
    return known.map(customItem)
}

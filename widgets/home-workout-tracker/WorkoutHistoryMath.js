.pragma library

const exercises = ["pushups", "crunches", "squats", "plank"]
const es = {
    "Workout history": "Historial de entrenamiento", "Home exercise · Your activity": "Ejercicio en casa · Tu actividad",
    "Close": "Cerrar", "Exercise": "Ejercicio", "Push-ups": "Flexiones", "Crunches": "Abdominales", "Squats": "Sentadillas", "Plank": "Plancha", "Glute bridge": "Puente de glúteos",
    "7 days": "7 días", "30 days": "30 días", "Today": "Hoy", "Previous period": "Periodo anterior", "Next period": "Siguiente periodo",
    "Total": "Total", "Daily average": "Media diaria", "Goal days": "Días de meta", "Days logged": "Días registrados",
    "Daily activity": "Actividad diaria", "Select a day to see your sets.": "Selecciona un día para consultar tus series.", "Current goal": "Meta actual",
    "No sets in this period": "No hay series en este periodo", "Selected day": "Día seleccionado", "No sets on this day": "No hay series este día",
    "Sets": "Series", "reps": "rep.", "sec": "s", "Goal": "Meta", "Recorded": "Registrado", "Completed": "Completado"
}
function tr(text, lang) { return lang === "es" ? (es[text] ?? text) : text }
function label(id, lang) {
    const labels = {pushups:"Push-ups", crunches:"Crunches", squats:"Squats", plank:"Plank", bridge:"Glute bridge"}
    return tr(labels[id] ?? id,lang)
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
        output.push({id:item.id,en:String(item.en||item.es||item.id),es:String(item.es||item.en||item.id),icon:String(item.icon||"fitness_center"),unit:item.unit==="seconds"?"seconds":"reps"})
    }
    if (Array.isArray(items)) items.forEach(add)
    if (!output.length) exercises.forEach(id=>add({id,en:label(id,"en"),es:label(id,"es"),icon:icon(id),unit:id==="plank"?"seconds":"reps"}))
    Object.values(journal||{}).forEach(rows=>{
        if (!Array.isArray(rows)) return
        rows.forEach(row=>{
            if (!row || typeof row.exercise!=="string" || ids.has(row.exercise)) return
            const id=row.exercise
            add({id,en:typeof row.name==="string"&&row.name.length?row.name:label(id,"en"),es:typeof row.name==="string"&&row.name.length?row.name:label(id,"es"),icon:icon(id),unit:row.unit==="seconds"||id==="plank"?"seconds":"reps"})
        })
    })
    return output
}
function display(item,lang) { return item?(lang==="es"?item.es:item.en):"—" }
function unitAmount(n,unit,lang) { return Math.round(n)+" "+tr(unit==="seconds"?"sec":"reps",lang) }
function key(date) { return date.getFullYear()+"-"+String(date.getMonth()+1).padStart(2,"0")+"-"+String(date.getDate()).padStart(2,"0") }
function shift(value, delta) {
    const [y,m,d]=value.split("-").map(Number), date=new Date(y,m-1,d,12);
    date.setDate(date.getDate()+delta); return key(date)
}
function entries(journal, day, id) { return (Array.isArray(journal?.[day]) ? journal[day] : []).filter(v => v.exercise === id && Number.isFinite(Number(v.amount)) && Number(v.amount)>0) }
function total(journal, day, id) { return entries(journal, day,id).reduce((sum,row) => sum + Number(row.amount),0) }
function series(journal,end,count,id) { return Array.from({length:count},(_,index)=>{const day=shift(end,index-count+1); return {day,amount:total(journal,day,id)}}) }
function stats(values,goal) { return { total:values.reduce((sum,row)=>sum+row.amount,0), logged:values.filter(row=>row.amount>0).length, goalDays:goal>0 ? values.filter(row=>row.amount>=goal).length : 0 } }
function amount(n,id,lang) { return Math.round(n) + " " + tr(id === "plank" ? "sec" : "reps",lang) }
function dateLabel(day,lang,short=false) { const [y,m,d]=day.split("-");return (lang==="es"?d+"/"+m:m+"/"+d)+(short?"":"/"+y) }
function timeLabel(value) { const match=/T([012]\d:[0-5]\d)/.exec(String(value));return match?match[1]:"—" }

.pragma library
// Manual Vivid palette seed colors, selected explicitly; native theme is the default in HomeWorkout.qml.
var exercises = [
    {id:"pushups",en:"Push-ups",es:"Flexiones",icon:"fitness_center",goal:20,step:1,accent:"#82AAFF",unit:"reps"}, // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
    {id:"crunches",en:"Crunches",es:"Abdominales",icon:"exercise",goal:20,step:1,accent:"#c792ea",unit:"reps"}, // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
    {id:"squats",en:"Squats",es:"Sentadillas",icon:"directions_run",goal:30,step:1,accent:"#f5b879",unit:"reps"}, // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
    {id:"plank",en:"Plank",es:"Plancha",icon:"timer",goal:60,step:5,accent:"#65cce7",unit:"seconds"}, // literal: explicit Vivid palette seed, selected only in optional manual palette and adapted for contrast
]
var spanish = {
    "Home workout":"Entreno en casa","History":"Historial","Settings":"Ajustes","Close settings":"Cerrar ajustes",
    "Today":"Hoy","Daily targets":"Metas diarias","Exercise":"Ejercicio","Log":"Registrar","Undo":"Deshacer",
    "Goal reached":"Meta alcanzada","Select an exercise":"Elige un ejercicio","Loading…":"Cargando…",
    "Saving…":"Guardando…","Journal unavailable":"Historial no disponible","Could not save":"No se pudo guardar",
    "Repeat ignored":"Pulsación repetida","Logging limit reached":"Límite técnico alcanzado","Settings for":"Ajustes de",
    "Personal goal":"Meta personal","Custom amount":"Cantidad personalizada","Amount per tap":"Cantidad por pulsación","Language":"Idioma","Rep":"rep",
    "reps":"rep","sets":"series","set":"serie","Done":"Listo","No sets yet":"Sin series aún",
    "Technical logging limits only. Targets are personal and editable.":"Límites técnicos de registro. Metas personales y editables.",
    "Decrease":"Reducir","Increase":"Aumentar","seconds":"segundos","Edit target":"Editar meta",
    "Show on home":"Mostrar en inicio","Tap an exercise to edit its amounts":"Pulsa un ejercicio para editar sus cantidades",
    "Show":"Mostrar","Hide":"Ocultar","No exercises shown":"No hay ejercicios visibles",
    "Choose exercises in Settings. Your history and targets stay saved.":"Elige ejercicios en Ajustes. Tus metas y el historial se conservan.",
    "Add exercise":"Añadir ejercicio","New exercise":"Nuevo ejercicio","Exercise name":"Nombre del ejercicio",
    "Unit":"Unidad","Repetitions":"Repeticiones","Seconds":"Segundos","Cancel":"Cancelar","Create":"Crear",
    "Invalid name (1–40 characters)":"Nombre no válido (1–40 caracteres)","This name already exists":"Ya existe ese nombre",
    "Check the amount":"Revisa la cantidad","Maximum 30 custom exercises":"Máximo 30 ejercicios personalizados",
    "Catalogue unavailable":"Catálogo no disponible","Custom exercise":"Ejercicio personalizado","Scroll for more":"Desplázate para ver más",
    "Show now":"Mostrar ahora","Name and unit stay fixed to preserve history.":"El nombre y la unidad se conservan para proteger el historial.","Name and unit are kept in history.":"Nombre y unidad se guardan en el historial.",
    "Manage exercises":"Gestionar ejercicios","Manage":"Gestionar","Active":"Activos","Archived":"Archivados",
    "No active exercises":"No hay ejercicios activos","Archive":"Archivar","Restore":"Restaurar",
    "Delete exercise":"Eliminar ejercicio","Delete permanently":"Eliminar definitivamente","Back":"Volver",
    "No archived exercises":"No hay ejercicios archivados","Archive exercise?":"¿Archivar ejercicio?",
    "Remove exercise?":"¿Eliminar ejercicio?","Permanently delete exercise?":"¿Eliminar definitivamente?",
    "It will leave the home card and active list. Your records and targets will remain; restore it from Archived.":"Se retirará de inicio y de la lista activa. Conserva los registros y metas; puedes restaurarlo desde Archivados.",
    "This custom exercise has no records. Its definition and targets will be removed.":"Este ejercicio personalizado no tiene registros. Se eliminarán su definición y sus metas.",
    "All records for this exercise, its definition and targets will be removed. This cannot be undone.":"Se eliminarán todos los registros de este ejercicio, su definición y sus metas. No se puede deshacer.",
    "Records to delete":"Registros que se eliminarán","Deleting…":"Eliminando…","Exercise removed":"Ejercicio eliminado",
    "Records changed. Cancel and review again.":"Los registros cambiaron. Cancela y revisa de nuevo.",
    "Could not delete exercise":"No se pudo eliminar el ejercicio","Archived exercise":"Ejercicio archivado",
    "Archive or restore exercises without losing history.":"Archiva o restaura ejercicios sin perder historial.",
    "No active exercises. Add or restore one.":"No hay ejercicios activos. Añade o restaura uno."
}
function tr(s,language){return language === "es" ? (spanish[s] ?? s) : s}
function byId(id){return exercises.find(e=>e.id===id) ?? exercises[0]}
function total(days,day,id){return (days[day] ?? []).filter(e=>e.exercise===id).reduce((sum,e)=>sum+Number(e.amount),0)}
function unit(id,language){return id==="plank" ? "s" : tr("reps",language)}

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
    return {id:record.id,en:record.name,es:record.name,name:record.name,icon:record.unit==="seconds"?"timer":"fitness_center",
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

# Home workout tracker

A native iNiR desktop widget for logging home exercises in repetitions or seconds. It keeps records locally, with no account, network access, medical recommendations or external service.

## Quick start

- Select an exercise and tap an amount to log one set. Undo removes the latest set of that exercise today.
- In Settings, show or hide exercises, set personal goals and the amount per tap, or add a custom exercise (repetitions or seconds).
- Manage lets you archive/restore exercises without losing their goals or history. Empty custom exercises can be removed after confirmation; a recorded custom exercise must be archived before separate permanent deletion.
- History offers 7/30-day totals, per-day series, average and goal days for one exercise. Goals shown in history are the **current** personal goals, not a reconstruction of past targets.
- Language follows iNiR automatically; choose the native theme or optional Vivid accent palette. Long lists scroll; the card adjusts to the number of visible exercises.

Default examples are push-ups, crunches, squats and plank (seconds). Add up to 30 custom exercises. Names and units are stable to preserve history; goals, increments and visibility remain editable.

## Español

Selecciona un ejercicio y pulsa una cantidad para registrar una serie. **Deshacer** retira la última serie del ejercicio seleccionado de hoy. En Ajustes puedes mostrar/ocultar ejercicios, editar meta y cantidad por pulsación, añadir ejercicios propios y elegir repeticiones o segundos.

**Gestionar** permite archivar y restaurar sin borrar datos. Un ejercicio personalizado vacío se puede eliminar tras confirmar; si tiene registros, se archiva primero y el borrado definitivo requiere otra confirmación que indica cuántas series se eliminarán. Los ejercicios base no admiten borrado definitivo.

**Historial** muestra 7/30 días, media, días de meta y las series del día elegido. Usa la meta personal actual, no metas históricas. El idioma sigue el de iNiR (traducciones en inglés y español); el diseño se adapta al tema de iNiR y al número de ejercicios visibles.

## Data and compatibility

- Material desktop widget for iNiR 3.2.1 or later; Python 3 standard library only. No package installation, network requests or elevation.
- Private journal: `Directories.stateUserPath/home-workout-tracker/journal.json` (schema v1). The built-in IDs are `pushups`, `crunches`, `squats`, `plank`; the former `bridge` ID is readable only for legacy journal compatibility; custom IDs have a stable `custom-` prefix. Custom metadata stores the name and unit, even after undo. The shared widget configuration stores the catalogue, targets, amounts, visibility and archive flags, independent of output. Resetting appearance does not reset exercise data.
- Writes are serialized with a file lock and atomic replacement. Missing reads do not create files; malformed or future-version journals are not overwritten. Duplicate request IDs prevent duplicate writes. Deletion validates an explicit custom ID, confirmation and the expected record count under the lock; a stale count fails instead of deleting a changed selection.
- Technical safeguards (not activity recommendations): 100 records/day, 5000 combined reps/day, 14400 seconds/day; 1–1000 reps or 1–3600 seconds per record.
- All source, tests and preview are free of personal records; the preview uses only generated sample records.
- This package has its own ID and journal. It does not import, migrate or overwrite another widget's data. Removing the package leaves its local journal.

## Development

```sh
python3 -B -m unittest discover -s tests -v
```

QML entry: `HomeWorkout.qml`; interface: `WorkoutCard.qml`, `WorkoutSettings.qml`, `WorkoutButton.qml`, `WorkoutHistory.qml`; data and history helpers: `WorkoutData.js`, `WorkoutHistoryMath.js`; local persistence: `workout_store.py`.

MIT (see LICENSE). iNiR, Quickshell, Qt and system fonts are separate dependencies and are not bundled. AI-assisted implementation and testing.

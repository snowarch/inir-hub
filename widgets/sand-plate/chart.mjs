// The drawing's map, made off the shell's own thread so nothing on screen waits for it.
import { chart } from "sand.mjs"

WorkerScript.onMessage = job => {
    const map = chart(job.drawing, job.columns, job.rows)
    WorkerScript.sendMessage({ id: job.id, share: map.share, picture: map.picture })
}

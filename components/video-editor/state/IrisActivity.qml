// SPDX-License-Identifier: GPL-3.0-only
pragma ComponentBehavior: Bound
import QtQml
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    property string jobId: ""
    property bool live: false
    property real lastProgress: -1
    property real lastSentAt: 0
    property string lastDetail: ""
    property int serial: 0
    property var queue: []
    property bool sending: false
    property string closingId: ""
    readonly property real throttleMs: 500
    readonly property real progressStep: 0.06

    function clean(value): string {
        return String(value ?? "").replace(/,/g, " ").replace(/[\u0000-\u001f\u007f]/g, " ")
            .replace(/\s+/g, " ").trim();
    }
    function send(id, action, value): void {
        if (id === "") return;
        root.queue.push({ id: id, action: action, value: root.clean(value) || "-" });
        root.pump();
    }
    function pump(): void {
        if (root.sending) return;
        if (root.queue.length === 0) { root.sending = false; root.closingId = ""; return; }
        const next = root.queue.shift();
        root.sending = true;
        command.command = ["inir", "iris", "activity", next.action, next.id, next.value];
        command.running = true;
    }
    function glyphFor(format): string {
        return format === "gif" ? "gif" : format === "mp3" ? "audio_file" : "movie";
    }
    function tintFor(format): string {
        return format === "gif" ? "indigo" : format === "mp3" ? "teal" : "purple";
    }
    function start(format, title, detail): void {
        if (root.live) {
            root.closingId = root.jobId;
            root.send(root.jobId, "dismiss", "-");
        }
        root.jobId = "video-editor-" + Date.now().toString(36) + "-" + (++root.serial).toString(36);
        root.live = true;
        root.lastProgress = -1;
        root.lastSentAt = 0;
        root.lastDetail = root.clean(detail);
        root.send(root.jobId, "start", title);
        root.send(root.jobId, "tint", root.tintFor(format));
        root.send(root.jobId, "glyph", root.glyphFor(format));
        if (root.lastDetail !== "") root.send(root.jobId, "detail", root.lastDetail);
    }
    function note(detail): void {
        if (!root.live) return;
        const next = root.clean(detail);
        if (next === "" || next === root.lastDetail) return;
        root.lastDetail = next;
        root.send(root.jobId, "detail", next);
    }
    function progress(value): void {
        if (!root.live) return;
        const current = Math.max(0, Math.min(1, Number(value) || 0));
        const now = Date.now();
        if (current === root.lastProgress) return;
        if (now - root.lastSentAt < root.throttleMs && current - root.lastProgress < root.progressStep && current < 1) return;
        root.lastProgress = current;
        root.lastSentAt = now;
        root.send(root.jobId, "progress", String(Math.round(current * 1000) / 1000));
    }
    function finish(detail): void {
        if (!root.live) return;
        root.send(root.jobId, "end", detail);
        root.closingId = root.jobId;
        root.live = false;
        root.jobId = "";
    }
    function dismiss(): void {
        if (!root.live) return;
        root.send(root.jobId, "dismiss", "-");
        root.closingId = root.jobId;
        root.live = false;
        root.jobId = "";
    }
    property Process command: Process {
        onExited: {
            root.sending = false;
            root.pump();
        }
    }
    Component.onDestruction: {
        if (root.jobId === "" && root.closingId === "") return;
        root.queue = [];
        command.running = false;
        if (root.jobId !== "") Quickshell.execDetached(["inir", "iris", "activity", "dismiss", root.jobId, "-"]);
        if (root.closingId !== "" && root.closingId !== root.jobId)
            Quickshell.execDetached(["inir", "iris", "activity", "dismiss", root.closingId, "-"]);
    }
}

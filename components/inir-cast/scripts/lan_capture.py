#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Capture pipelines (H.264 VA-API fMP4, MJPEG fallback, on-demand MPEG-TS) for iNiR Cast."""

from __future__ import annotations

from collections import deque
import glob
import os
import shutil
import signal
import struct
import subprocess
import threading
import time


def find_vaapi_node(requested: str) -> str:
    if requested == "none":
        return ""
    if requested and os.access(requested, os.R_OK | os.W_OK):
        return requested
    for node in sorted(glob.glob("/dev/dri/renderD*")):
        if os.access(node, os.R_OK | os.W_OK):
            return node
    return ""


def preset_bitrate(width: int, fps: int) -> str:
    if width == 0:
        return "8M"
    if width >= 1920:
        return "6M"
    return "2M" if fps <= 18 else "4M"


def kill_procs(procs: list[subprocess.Popen[bytes]]) -> None:
    for proc in procs:
        if proc.poll() is None:
            try:
                os.killpg(proc.pid, signal.SIGTERM)
            except OSError:
                proc.terminate()
    deadline = time.monotonic() + 0.7
    for proc in procs:
        try:
            proc.wait(timeout=max(0.05, deadline - time.monotonic()))
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                proc.kill()


def extract_avc_codec(moov: bytes) -> str:
    idx = moov.find(b"avcC")
    if idx >= 0 and idx + 8 <= len(moov):
        return f"avc1.{moov[idx + 5]:02X}{moov[idx + 6]:02X}{moov[idx + 7]:02X}"
    return "avc1.42E01F"


def mdat_has_idr(mdat_box: bytes) -> bool:
    pos, limit = 8, len(mdat_box)
    while pos + 5 <= limit:
        nal_len = struct.unpack(">I", mdat_box[pos : pos + 4])[0]
        if nal_len <= 0 or pos + 4 + nal_len > limit:
            break
        if (mdat_box[pos + 4] & 0x1F) == 5:
            return True
        pos += 4 + nal_len
    return False


class _ClientQueue:
    def __init__(self, maxlen: int = 8) -> None:
        self.cond = threading.Condition()
        self.queue: deque[bytes] = deque()
        self.maxlen = maxlen
        self.need_keyframe = True
        self.closed = False

    def push(self, fragment: bytes, is_key: bool) -> None:
        with self.cond:
            if self.closed:
                return
            if self.need_keyframe:
                if not is_key:
                    return
                self.need_keyframe = False
            elif len(self.queue) >= self.maxlen:
                self.queue.clear()
                if not is_key:
                    self.need_keyframe = True
                    return
            self.queue.append(fragment)
            self.cond.notify()

    def pop(self, timeout: float = 2.0) -> bytes | None:
        with self.cond:
            if not self.queue and not self.closed:
                self.cond.wait(timeout=timeout)
            return None if (self.closed or not self.queue) else self.queue.popleft()

    def close(self) -> None:
        with self.cond:
            self.closed = True
            self.queue.clear()
            self.cond.notify_all()


class StreamHub:
    def __init__(self, output: str, width: int, fps: int, quality: int, vaapi_arg: str) -> None:
        self.output = output
        self.width = width
        self.fps = max(5, min(60, fps))
        self.quality = quality
        self.vaapi_arg = vaapi_arg
        self.stopping = False
        self.encoder_label = "starting"

        self.mp4_cond = threading.Condition()
        self.init_segment = b""
        self.codec = "avc1.42E01F"
        self.latest_key_fragment = b""
        self.mp4_failed = False
        self.mp4_clients: set[_ClientQueue] = set()

        self.mjpg_cond = threading.Condition()
        self.latest_jpeg = b""
        self.jpeg_seq = 0
        self.mjpg_clients = 0
        self._mjpg_thread: threading.Thread | None = None
        self.failed = threading.Event()
        self._mjpg_stop = threading.Event()

        self._lock = threading.Lock()
        self._mp4_procs: list[subprocess.Popen[bytes]] = []
        self._mjpg_procs: list[subprocess.Popen[bytes]] = []
        self._ts_procs: set[subprocess.Popen[bytes]] = set()
        self._total_clients = 0

    def set_procs(self, is_mp4: bool, procs: list[subprocess.Popen[bytes]]) -> None:
        with self._lock:
            if self.stopping:
                kill_procs(procs)
            elif is_mp4:
                self._mp4_procs = list(procs)
            else:
                self._mjpg_procs = list(procs)

    def stop_procs(self, is_mp4: bool) -> None:
        with self._lock:
            procs = list(self._mp4_procs if is_mp4 else self._mjpg_procs)
            if is_mp4:
                self._mp4_procs = []
            else:
                self._mjpg_procs = []
        kill_procs(procs)

    def register_ts_procs(self, procs: list[subprocess.Popen[bytes]]) -> None:
        with self._lock:
            if self.stopping:
                kill_procs(procs)
                return
            self._ts_procs.update(procs)

    def unregister_ts_procs(self, procs: list[subprocess.Popen[bytes]]) -> None:
        with self._lock:
            for p in procs:
                self._ts_procs.discard(p)
        kill_procs(procs)

    def set_init_segment(self, init_bytes: bytes) -> None:
        with self.mp4_cond:
            self.init_segment = init_bytes
            self.codec = extract_avc_codec(init_bytes)
            self.latest_key_fragment = b""
            self.mp4_cond.notify_all()

    def publish_fragment(self, fragment: bytes, is_key: bool) -> None:
        with self.mp4_cond:
            if is_key:
                self.latest_key_fragment = fragment
            clients = list(self.mp4_clients)
        for cq in clients:
            cq.push(fragment, is_key)

    def subscribe_mp4(self) -> tuple[_ClientQueue, int]:
        cq = _ClientQueue(maxlen=8)
        with self.mp4_cond:
            if self.latest_key_fragment:
                cq.push(self.latest_key_fragment, True)
            self.mp4_clients.add(cq)
            self._total_clients += 1
            return cq, self._total_clients

    def unsubscribe_mp4(self, cq: _ClientQueue) -> int:
        cq.close()
        with self.mp4_cond:
            self.mp4_clients.discard(cq)
            self._total_clients = max(0, self._total_clients - 1)
            return self._total_clients

    def publish_jpeg(self, jpeg_bytes: bytes) -> None:
        if jpeg_bytes:
            with self.mjpg_cond:
                self.latest_jpeg = jpeg_bytes
                self.jpeg_seq += 1
                self.mjpg_cond.notify_all()

    def join_mjpg(self) -> int:
        with self.mjpg_cond:
            self.mjpg_clients += 1
            self._total_clients += 1
            if self._mjpg_thread is None or not self._mjpg_thread.is_alive():
                self._mjpg_stop.clear()
                self._mjpg_thread = threading.Thread(target=self._mjpg_worker, daemon=True)
                self._mjpg_thread.start()
            return self._total_clients

    def leave_mjpg(self) -> int:
        with self.mjpg_cond:
            self.mjpg_clients = max(0, self.mjpg_clients - 1)
            self._total_clients = max(0, self._total_clients - 1)
            if self.mjpg_clients == 0:
                self._mjpg_stop.set()
                self.stop_procs(False)
            return self._total_clients

    def bump_clients(self, delta: int) -> int:
        with self.mp4_cond:
            self._total_clients = max(0, self._total_clients + delta)
            return self._total_clients

    def stop(self) -> None:
        self.stopping = True
        self._mjpg_stop.set()
        with self.mp4_cond:
            for cq in list(self.mp4_clients):
                cq.close()
            self.mp4_clients.clear()
            self.mp4_cond.notify_all()
        with self.mjpg_cond:
            self.mjpg_cond.notify_all()
        self.stop_procs(True)
        self.stop_procs(False)
        with self._lock:
            ts_list = list(self._ts_procs)
            self._ts_procs.clear()
        kill_procs(ts_list)

    def _mjpg_worker(self) -> None:
        try:
            self._capture_mjpg()
        except (OSError, subprocess.SubprocessError):
            pass
        finally:
            if not self.stopping and not self._mjpg_stop.is_set():
                self.failed.set()

    def _capture_mjpg(self) -> None:
        vaapi_node = find_vaapi_node(self.vaapi_arg)
        q = min(75, max(55, self.quality))
        if shutil.which("wf-recorder") and not (self.mp4_failed and shutil.which("grim")):
            cmd = ["wf-recorder", "-D"] + (["-o", self.output] if self.output else [])
            if vaapi_node:
                filt = f"scale_vaapi=w={self.width}:h=-2:format=nv12" if self.width > 0 else "scale_vaapi=format=nv12"
                cmd.extend(["-d", vaapi_node, "-c", "mjpeg_vaapi", "-F", filt, "-p", f"global_quality={q}"])
            else:
                cmd.extend(["-c", "mjpeg", "-x", "yuvj420p", "-p", "qscale=7"])
                if self.width > 0:
                    cmd.extend(["-F", f"scale={self.width}:-2"])
            cmd.extend(["-r", str(min(25, self.fps)), "-m", "mjpeg", "-f", "pipe:1"])
            proc = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, start_new_session=True)
            self.set_procs(False, [proc])
            try:
                _pump_mjpeg(proc.stdout, self)
            finally:
                self.stop_procs(False)
        elif shutil.which("grim"):
            interval = 1.0 / max(1, min(10, self.fps))
            cmd = ["grim", "-t", "jpeg", "-q", str(q)] + (["-o", self.output] if self.output else []) + ["-"]
            while not self.stopping and not self._mjpg_stop.is_set():
                t0 = time.monotonic()
                res = subprocess.run(cmd, capture_output=True, timeout=2.0, check=False)
                if res.returncode == 0 and res.stdout.startswith(b"\xff\xd8"):
                    self.publish_jpeg(res.stdout)
                else:
                    return
                rem = interval - (time.monotonic() - t0)
                if rem > 0 and not self.stopping and not self._mjpg_stop.is_set():
                    time.sleep(rem)


def _wf_h264_cmd(hub: StreamHub, use_vaapi: bool, vaapi_node: str) -> list[str]:
    bitrate = preset_bitrate(hub.width, hub.fps)
    gop = str(min(15, hub.fps))
    wf_cmd = ["wf-recorder", "-D"] + (["-o", hub.output] if hub.output else [])
    if use_vaapi and vaapi_node:
        filt = f"scale_vaapi=w={hub.width}:h=-2:format=nv12" if hub.width > 0 else "scale_vaapi=format=nv12"
        wf_cmd.extend(["-d", vaapi_node, "-c", "h264_vaapi", "-F", filt, "-b", "0", "-r", str(hub.fps), "-p", f"g={gop}", "-p", "profile=constrained_baseline", "-p", f"b={bitrate}", "-m", "matroska", "-f", "pipe:1"])
    else:
        wf_cmd.extend(["-c", "libx264", "-x", "yuv420p", "-b", "0", "-r", str(hub.fps), "-p", "preset=ultrafast", "-p", "tune=zerolatency", "-p", "profile=baseline", "-p", f"g={gop}", "-p", f"b={bitrate}", "-m", "matroska", "-f", "pipe:1"])
        if hub.width > 0:
            wf_cmd.extend(["-F", f"scale={hub.width}:-2"])
    return wf_cmd


def spawn_mpegts_pipeline(hub: StreamHub) -> tuple[list[subprocess.Popen[bytes]], object] | None:
    """Starts an on-demand H.264 -> MPEG-TS pipeline for a single DLNA client."""
    if not (shutil.which("wf-recorder") and shutil.which("ffmpeg")):
        return None
    vaapi_node = find_vaapi_node(hub.vaapi_arg)
    wf_cmd = _wf_h264_cmd(hub, bool(vaapi_node), vaapi_node)
    ff_cmd = [
        "ffmpeg", "-hide_banner", "-loglevel", "error", "-fflags", "+nobuffer",
        "-flags", "low_delay", "-f", "matroska", "-i", "pipe:0", "-c:v", "copy",
        "-bsf:v", "h264_mp4toannexb", "-f", "mpegts", "-mpegts_flags", "resend_headers", "pipe:1",
    ]
    p_wf = subprocess.Popen(wf_cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, start_new_session=True)
    p_ff = subprocess.Popen(ff_cmd, stdin=p_wf.stdout, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, start_new_session=True)
    if p_wf.stdout:
        p_wf.stdout.close()
    procs = [p_wf, p_ff]
    hub.register_ts_procs(procs)
    return procs, p_ff.stdout


def _pump_mjpeg(stream: object, hub: StreamHub) -> None:
    buf = bytearray()
    read_fn = getattr(stream, "read", None)
    while read_fn and not hub.stopping and not hub._mjpg_stop.is_set():
        chunk = read_fn(65536)
        if not chunk:
            break
        buf.extend(chunk)
        latest: bytes | None = None
        while True:
            soi = buf.find(b"\xff\xd8")
            if soi < 0:
                if len(buf) > 2:
                    del buf[:-2]
                break
            if soi > 0:
                del buf[:soi]
            eoi = buf.find(b"\xff\xd9", 2)
            if eoi < 0:
                if len(buf) > 4 * 1024 * 1024:
                    buf.clear()
                break
            latest = bytes(buf[: eoi + 2])
            del buf[: eoi + 2]
        if latest:
            hub.publish_jpeg(latest)


def _pump_fmp4(stream: object, hub: StreamHub) -> int:
    buf, ftyp_box, pending_moof, fragments = bytearray(), b"", b"", 0
    read_fn = getattr(stream, "read", None)
    while read_fn and not hub.stopping:
        chunk = read_fn(65536)
        if not chunk:
            break
        buf.extend(chunk)
        while len(buf) >= 8:
            size = struct.unpack(">I", buf[0:4])[0]
            if size < 8:
                buf.clear()
                break
            if len(buf) < size:
                break
            box_type, box = bytes(buf[4:8]), bytes(buf[:size])
            del buf[:size]
            if box_type == b"ftyp":
                ftyp_box = box
            elif box_type == b"moov" and ftyp_box:
                hub.set_init_segment(ftyp_box + box)
            elif box_type == b"moof":
                pending_moof = box
            elif box_type == b"mdat" and pending_moof:
                hub.publish_fragment(pending_moof + box, mdat_has_idr(box))
                pending_moof = b""
                fragments += 1
    return fragments


def run_h264_pipeline(hub: StreamHub, use_vaapi: bool, vaapi_node: str) -> int:
    wf_cmd = _wf_h264_cmd(hub, use_vaapi, vaapi_node)
    ff_cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-fflags", "+nobuffer", "-flags", "low_delay", "-f", "matroska", "-i", "pipe:0", "-c:v", "copy", "-f", "mp4", "-movflags", "+frag_keyframe+empty_moov+default_base_moof+frag_every_frame", "-flush_packets", "1", "pipe:1"]
    p_wf = subprocess.Popen(wf_cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, start_new_session=True)
    hub.set_procs(True, [p_wf])
    p_ff = subprocess.Popen(ff_cmd, stdin=p_wf.stdout, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0, start_new_session=True)
    if p_wf.stdout:
        p_wf.stdout.close()
    hub.set_procs(True, [p_wf, p_ff])
    try:
        return _pump_fmp4(p_ff.stdout, hub)
    finally:
        hub.stop_procs(True)


def mp4_worker(hub: StreamHub, base_status: dict[str, object], emit_fn: object) -> None:
    vaapi_node = find_vaapi_node(hub.vaapi_arg)
    tiers: list[tuple[str, bool]] = []
    if shutil.which("wf-recorder") and shutil.which("ffmpeg"):
        if vaapi_node:
            tiers.append(("vaapi", True))
        tiers.append(("h264-cpu", False))
    for label, use_vaapi in tiers:
        if hub.stopping:
            return
        hub.encoder_label = label
        emit_fn({**base_status, "state": "running", "encoder": label, "clients": hub._total_clients})  # type: ignore[operator]
        if run_h264_pipeline(hub, use_vaapi, vaapi_node) > 0 and not hub.stopping:
            time.sleep(0.2)
    if not hub.stopping:
        if not shutil.which("grim") and tiers:
            raise OSError("No working video encoder")
        hub.encoder_label = "mjpeg"
        with hub.mp4_cond:
            hub.mp4_failed = True
            hub.mp4_cond.notify_all()
        emit_fn({**base_status, "state": "running", "encoder": "mjpeg", "clients": hub._total_clients})  # type: ignore[operator]

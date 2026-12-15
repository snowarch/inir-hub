#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Unit coverage for tolerant ffprobe metadata and recorder finalization races."""
import json
import os
import tempfile
import time
import unittest
from pathlib import Path
from unittest.mock import patch
from video_probe import BackendError, probe_metadata, probe_video


class SequenceRunner:
    def __init__(self, *results):
        self.results = list(results)
        self.calls = 0

    def run(self, command, timeout=120):
        self.calls += 1
        result = self.results.pop(0)
        if isinstance(result, Exception):
            raise result
        return json.dumps(result)


def metadata(video=None, fmt=None, streams=None):
    video = video or {"codec_type": "video", "codec_name": "hevc", "width": 1920,
                      "height": 1080, "avg_frame_rate": "60000/1001"}
    return {"streams": streams or [video], "format": fmt or {"format_name": "matroska,webm"}}


class ProbeTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix='video-editor-probe-')
        self.addCleanup(self.temporary.cleanup)
        self.path = Path(self.temporary.name) / 'recording.mkv'
        self.path.write_bytes(b'media')

    def test_duration_from_stream_ticks_and_matroska_tag(self):
        stream = {"codec_type": "video", "codec_name": "hevc", "width": 1920, "height": 1080,
                  "duration_ts": 90000, "time_base": "1/60000", "avg_frame_rate": "0/0",
                  "r_frame_rate": "60/1"}
        data = metadata(video=stream, fmt={"format_name": "matroska,webm"})
        result = probe_metadata(self.path, data)
        self.assertAlmostEqual(result['duration'], 1.5)
        self.assertAlmostEqual(result['video']['duration'], 1.5)
        self.assertAlmostEqual(result['video']['fps'], 60)
        data = metadata(fmt={"format_name": "matroska,webm", "tags": {"DURATION": "00:00:02.250000000"}})
        self.assertAlmostEqual(probe_metadata(self.path, data)['duration'], 2.25)

    def test_attached_cover_art_is_not_the_video_track(self):
        cover = {"codec_type": "video", "codec_name": "mjpeg", "width": 600, "height": 800,
                 "disposition": {"attached_pic": 1}}
        video = {"codec_type": "video", "codec_name": "h264", "width": 1280, "height": 720,
                 "duration": "3", "r_frame_rate": "30/1"}
        result = probe_metadata(self.path, metadata(streams=[cover, video]))
        self.assertEqual((result['video']['codec'], result['video']['width']), ('h264', 1280))

    def test_probe_retries_a_recording_that_is_still_finalizing(self):
        good = metadata(video={"codec_type": "video", "codec_name": "h264", "width": 1280,
                               "height": 720, "duration": "2", "r_frame_rate": "30/1"})
        runner = SequenceRunner(BackendError("command_failed", "moov atom not found"), good)
        with patch('video_probe.time.sleep'):
            result = probe_video(str(self.path), runner)
        self.assertEqual(result['video']['width'], 1280)
        self.assertEqual(runner.calls, 2)

    def test_recent_and_old_bad_files_get_distinct_errors(self):
        bad = BackendError("command_failed", "Invalid data found when processing input")
        recent = SequenceRunner(bad, bad)
        with patch('video_probe.time.sleep'), self.assertRaises(BackendError) as failure:
            probe_video(str(self.path), recent, attempts=2)
        self.assertEqual(failure.exception.code, 'video_not_ready')
        old = time.time() - 60
        os.utime(self.path, (old, old))
        stale = SequenceRunner(bad, bad)
        with patch('video_probe.time.sleep'), self.assertRaises(BackendError) as failure:
            probe_video(str(self.path), stale, attempts=2)
        self.assertEqual(failure.exception.code, 'invalid_video')


if __name__ == '__main__':
    unittest.main()

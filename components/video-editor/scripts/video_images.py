#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Timeline thumbnails and original-frame JPEG snapshots."""
import hashlib
from pathlib import Path
from video_export import publish, temporary_output
from video_probe import BackendError, cache_root, local_path, number, probe_video


def save_frame(source, position, output, runner, thumbnail=False):
    temporary = temporary_output(output)
    try:
        command = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-nostdin', '-y',
                   '-ss', f'{position:.6f}', '-i', str(source), '-frames:v', '1']
        if thumbnail:
            command.extend(['-vf', 'scale=1280:-2'])
        runner.run(command + ['-q:v', '2', str(temporary)])
        if not temporary.stat().st_size:
            raise BackendError('empty_output')
        # Only the plugin's own cache frames may be refreshed in place.
        publish(temporary, output, replace=thumbnail)
    finally:
        temporary.unlink(missing_ok=True)


def thumbnail_positions(metadata, count):
    video = metadata.get('video') if isinstance(metadata.get('video'), dict) else {}
    duration = number(video.get('duration')) or number(metadata.get('duration'))
    fps = number(video.get('fps')) or 30
    # Container duration can include an audio tail, and a seek landing exactly
    # on the final timestamp may decode no frame. Stay safely inside the video.
    last_frame = max(0, duration - max(0.05, 2 / max(1, fps)))
    return [last_frame * index / max(1, count - 1) for index in range(count)]


def provided_metadata(raw, source):
    value = raw.get('metadata')
    if not isinstance(value, dict) or value.get('path') != str(source):
        return None
    video = value.get('video')
    if not isinstance(video, dict) or number(value.get('duration')) <= 0:
        return None
    if number(video.get('width')) < 2 or number(video.get('height')) < 2:
        return None
    return value


def save_thumbnail(source, position, output, runner):
    positions = [position]
    if position > 0:
        positions.extend(max(0, position - offset) for offset in (0.08, 0.18, 0.35, 0.7))
    tried = set()
    for candidate in positions:
        candidate = round(candidate, 6)
        if candidate in tried:
            continue
        tried.add(candidate)
        try:
            save_frame(source, candidate, output, runner, thumbnail=True)
            return True
        except BackendError as error:
            if error.code in ('missing_dependency', 'command_timeout'):
                break
    return False


def thumbnails(raw, runner):
    source = local_path(raw.get('input'))
    metadata = provided_metadata(raw, source) or probe_video(str(source), runner)
    source = Path(metadata['path'])
    identity = f"{source}:{source.stat().st_mtime_ns}:{metadata['size']}"
    directory = cache_root() / 'thumbnails' / hashlib.sha256(identity.encode()).hexdigest()[:24]
    directory.mkdir(parents=True, exist_ok=True)
    count = 8  # The original editor's thumbnail count.
    failed = 0
    for index, position in enumerate(thumbnail_positions(metadata, count)):
        output = directory / f'frame-{index}.jpg'
        if not output.is_file() or not output.stat().st_size:
            if not save_thumbnail(source, position, output, runner):
                failed += 1
                continue
        runner.emit({'event': 'thumbnail', 'index': index, 'path': str(output), 'url': output.as_uri()})
    runner.emit({'event': 'thumbnails_finished', 'count': count, 'failed': failed})


def snapshot(raw, runner):
    metadata = probe_video(raw.get('input'), runner)
    source = Path(metadata['path'])
    last_frame = metadata['duration'] - 1 / max(1, metadata['video']['fps'])
    position = max(0, min(number(raw.get('positionSeconds')), last_frame))
    directory = Path(raw.get('outputDir') or Path.home() / 'Pictures').expanduser().resolve()
    directory.mkdir(parents=True, exist_ok=True)
    stamp = f'{int(position // 60):02d}m{int(position % 60):02d}s{int(position % 1 * 100):02d}'
    stem = f'{source.stem}_snapshot_{stamp}'
    output = directory / f'{stem}.jpg'
    index = 1
    while output.exists():
        output = directory / f'{stem}_{index}.jpg'
        index += 1
    save_frame(source, position, output, runner)
    runner.emit({'ok': True, 'event': 'snapshot_done', 'path': str(output)})

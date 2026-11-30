#!/usr/bin/env python3
"""Image Wheel helper. Prints one JSON object on stdout, errors on stderr.

  image_wheel.py run <format> [--copy]   converts the image files on the clipboard
                                         (--copy first presses Ctrl+C in the focused file manager)
  image_wheel.py convert <format> FILE…  writes FILE.<format> beside each file, never over one
"""
import json
import os
import shutil
import subprocess
import sys
import time
from urllib.parse import unquote, urlparse

IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".avif", ".gif", ".bmp", ".tif", ".tiff", ".heic", ".jxl"}
FORMATS = {"png": ".png", "jpg": ".jpg", "webp": ".webp", "avif": ".avif"}


def fail(message):
    print(message, file=sys.stderr)
    sys.exit(1)


def parse_uri_list(text):
    """Local image paths from a text/uri-list."""
    paths = []
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        uri = urlparse(line)
        if uri.scheme != "file":
            continue
        path = unquote(uri.path)
        if os.path.splitext(path)[1].lower() in IMAGE_EXTENSIONS:
            paths.append(path)
    return paths


def output_path(source, fmt):
    """source with the new extension; a free name (-1, -2…) when that file exists."""
    base = os.path.splitext(source)[0]
    ext = FORMATS[fmt]
    candidate = base + ext
    n = 1
    while os.path.exists(candidate):
        candidate = f"{base}-{n}{ext}"
        n += 1
    return candidate


def grab(copy):
    if not shutil.which("wl-paste") or not shutil.which("wl-copy"):
        fail("wl-clipboard is missing: install wl-clipboard")
    if copy:
        if not shutil.which("wtype"):
            fail("wtype is missing: install wtype")
        # Cleared first, so a Ctrl+C that did not land never converts whatever was copied before.
        subprocess.run(["wl-copy", "--clear"], timeout=3, check=False)
        time.sleep(0.15)  # the wheel is gone and the file manager has its focus back
        subprocess.run(["wtype", "-M", "ctrl", "c", "-m", "ctrl"], timeout=3, check=False)
        for _ in range(10):  # the file manager needs a moment to own the clipboard
            time.sleep(0.05)
            if subprocess.run(["wl-paste", "--list-types"], capture_output=True, text=True,
                              timeout=3).stdout.strip():
                break
    try:
        result = subprocess.run(["wl-paste", "--no-newline", "--type", "text/uri-list"],
                                capture_output=True, text=True, timeout=3)
    except subprocess.TimeoutExpired:
        fail("The clipboard did not answer")
    paths = parse_uri_list(result.stdout) if result.returncode == 0 else []
    return [p for p in paths if os.path.isfile(p)]


def converter():
    for name in ("magick", "convert"):  # convert: ImageMagick 6 on Debian and Ubuntu
        found = shutil.which(name)
        if found:
            return found
    fail("ImageMagick is missing: install imagemagick")


def convert(fmt, sources):
    if fmt not in FORMATS:
        fail(f"Unknown format: {fmt}")
    tool = converter()
    done, failed = [], []
    for source in sources:
        if not os.path.isfile(source):
            failed.append({"path": source, "error": "not a file"})
            continue
        target = output_path(source, fmt)
        # JPEG has no transparency: lay it on white; [0] keeps only the first frame of an animation
        args = [tool, source + "[0]", "-background", "white", "-flatten", target] if fmt == "jpg" \
            else [tool, source, target]
        try:
            result = subprocess.run(args, capture_output=True, text=True, timeout=180)
        except subprocess.TimeoutExpired:
            failed.append({"path": source, "error": "took too long"})
            continue
        if result.returncode == 0 and os.path.isfile(target):
            done.append(target)
        else:
            failed.append({"path": source, "error": result.stderr.strip()[-300:] or "conversion failed"})
    print(json.dumps({"done": done, "failed": failed}))
    sys.exit(0 if done else 1)


def main(argv):
    if len(argv) >= 2 and argv[0] == "run":
        files = grab("--copy" in argv[2:])
        if not files:
            fail("No image selected: select images in your file manager first")
        convert(argv[1], files)
    elif len(argv) >= 3 and argv[0] == "convert":
        convert(argv[1], argv[2:])
    else:
        fail(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])

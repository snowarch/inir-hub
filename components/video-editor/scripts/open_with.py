#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Desktop-entry launcher: open a passed video, or toggle an empty editor."""
import os
import sys


def editor_command(arguments):
    paths = [argument for argument in arguments if argument]
    if paths:
        return ["inir", "video-editor", "openFile", paths[0]]
    return ["inir", "video-editor", "toggle"]


def main(argv):
    command = editor_command(argv)
    try:
        os.execvp(command[0], command)
    except OSError as error:
        print(f"video-editor launcher: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

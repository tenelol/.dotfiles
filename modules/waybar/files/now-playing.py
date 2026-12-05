"""waybar's now playing, as the OmniShell bar shows it on macOS
(modules/omniwm/files/shell/tener/widgets/status): while a song plays, its
title drifts left to right through a fixed window, again and again.

Prints one JSON line per frame for a waybar custom module; an empty text hides
the module. Monospace cells stand in for OmniShell's points, so CJK characters
take two.
"""

import json
import subprocess
import sys
import threading
import time
import unicodedata

WIDTH = 28  # cells, about OmniShell's 200 points
STEP = 0.2  # seconds per cell, about its 30 points a second
ICON = "\U000f075a"  # nf-md-music, before the window as OmniShell's note

state = {"text": None}
changed = threading.Event()


def follow():
    """Keep `state` on the playing song, from playerctl's own change events."""
    command = ["playerctl", "--follow", "metadata", "--format", "{{status}}\t{{title}}\t{{artist}}"]
    while True:
        with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True) as process:
            for line in process.stdout:
                status, _, rest = line.rstrip("\n").partition("\t")
                title, _, artist = rest.partition("\t")
                text = None
                if status == "Playing" and title:
                    text = f"{title} — {artist}" if artist else title
                state["text"] = text
                changed.set()
        # playerctl exits when its player goes away; start again for the next.
        state["text"] = None
        changed.set()
        time.sleep(2)


def cells(text):
    """The text as (character, width) pairs."""
    return [(char, 2 if unicodedata.east_asian_width(char) in "WF" else 1) for char in text]


def frame(chars, offset):
    """WIDTH cells of the window with the text starting `offset` cells in."""
    row = [" "] * WIDTH
    column = offset
    for char, width in chars:
        if 0 <= column and column + width <= WIDTH:
            row[column] = char
            if width == 2:
                row[column + 1] = ""
        column += width
    return "".join(row)


def emit(text, tooltip):
    print(json.dumps({"text": text, "tooltip": tooltip, "class": "playing" if text else ""}), flush=True)


def main():
    threading.Thread(target=follow, daemon=True).start()
    while True:
        # Cleared before the read: a change after it sets the event again.
        changed.clear()
        text = state["text"]
        if not text:
            emit("", "")
            changed.wait()
            continue
        chars = cells(text)
        length = sum(width for _, width in chars)
        # From just out of sight on the left to just out of sight on the right.
        for offset in range(-length, WIDTH + 1):
            if changed.is_set():
                break
            emit(f"{ICON}  {frame(chars, offset)}", text)
            time.sleep(STEP)


if __name__ == "__main__":
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        sys.exit(0)

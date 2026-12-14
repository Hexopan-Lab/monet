#!/usr/bin/env python3
"""Render the README screenshots in docs/images/.

The frames come from Monet's own renderer, drawing a scripted session (see
`demo` in src/ui/mod.rs) that uses only documentation-range addresses,
so no real host, peer or process ever appears in an image.

Needs Google Chrome or Chromium (set CHROME to its path if it is not found)
and Pillow:  python3 scripts/screenshots.py
"""
import html
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "images"
# File name, view, columns x rows, extra environment for the preview.
SHOTS = [
    ("overview", "Overview", "120x36", {}),
    ("links", "Links", "120x22", {}),
    ("sockets", "Sockets", "120x28", {}),
    ("system", "System", "120x22", {}),
    ("flows", "Flows", "120x22", {}),
    ("flow-detail", "Flows", "120x12", {"MONET_PREVIEW_DETAIL": "1"}),
    ("analytics", "Analytics", "120x32", {}),
    ("latency", "Latency", "120x41", {}),
    ("events", "Events", "120x24", {}),
    ("help", "Overview", "120x36", {"MONET_PREVIEW_HELP": "1"}),
    ("compact", "Overview", "64x20", {}),
]
CELL_H = 17
SGR = re.compile(r"\x1b\[([0-9;]*)m")
PAGE = """<!doctype html><meta charset="utf-8"><style>
html, body {{ margin: 0; background: transparent; }}
body {{ padding: 12px; }}
.window {{ display: inline-block; background: rgb(5,7,14); border: 1px solid rgb(44,54,90); border-radius: 11px; overflow: hidden; }}
.bar {{ height: 30px; background: rgb(10,14,27); display: flex; align-items: center; padding: 0 12px;
  font: 12px -apple-system, "Segoe UI", sans-serif; color: rgb(118,128,166); }}
.dot {{ width: 11px; height: 11px; border-radius: 50%; margin-right: 7px; }}
.title {{ flex: 1; text-align: center; margin-right: 54px; }}
.screen {{ padding: 8px 10px 10px; font: 14px/{cell}px Menlo, "DejaVu Sans Mono", monospace; }}
.row {{ height: {cell}px; white-space: pre; overflow: hidden; }}
.row span {{ display: inline-block; width: 1ch; height: {cell}px; text-align: center; vertical-align: top; }}
b {{ font-weight: bold; }}
{styles}
</style><div class="window"><div class="bar">
<div class="dot" style="background:#ff5f57"></div><div class="dot" style="background:#febc2e"></div><div class="dot" style="background:#28c840"></div>
<div class="title">monet</div></div><div class="screen">{rows}</div></div>"""


def chrome():
    candidates = [
        os.environ.get("CHROME"),
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        "/Applications/Chromium.app/Contents/MacOS/Chromium",
        shutil.which("google-chrome"), shutil.which("chromium"), shutil.which("chromium-browser"),
    ]
    for candidate in candidates:
        if candidate and Path(candidate).exists():
            return candidate
    sys.exit("Chrome or Chromium not found; set CHROME to its path.")


def frames(size, extra):
    env = dict(os.environ, MONET_PREVIEW_DEMO="1", MONET_PREVIEW_COLOR="1", MONET_PREVIEW=size, **extra)
    output = subprocess.check_output(
        ["cargo", "test", "--offline", "--locked", "--quiet", "preview", "--", "--ignored", "--nocapture"],
        cwd=ROOT, env=env, stderr=subprocess.DEVNULL,
    ).decode()
    # Each frame follows a "── View 120x36" heading on a line of its own.
    parts = re.split(r"^── (\w+) \d+x\d+\n", output, flags=re.MULTILINE)
    return {view: body.split("\x1b[J")[0] for view, body in zip(parts[1::2], parts[2::2])}


def cells(frame):
    """Rows of (character, foreground, background, bold)."""
    rows = []
    for line in frame.split("\x1b[K\r\n"):
        line = line.replace("\x1b[K", "")
        fg, bg, bold = (220, 226, 242), (5, 7, 14), False
        row, position = [], 0
        for match in SGR.finditer(line):
            row.extend((ch, fg, bg, bold) for ch in line[position:match.start()])
            position = match.end()
            codes = [int(code or 0) for code in match.group(1).split(";")]
            index = 0
            while index < len(codes):
                code = codes[index]
                if code == 0:
                    fg, bg, bold = (220, 226, 242), (5, 7, 14), False
                elif code == 1:
                    bold = True
                elif code in (38, 48) and codes[index + 1:index + 2] == [2]:
                    color = tuple(codes[index + 2:index + 5])
                    fg, bg = (color, bg) if code == 38 else (fg, color)
                    index += 4
                index += 1
        row.extend((ch, fg, bg, bold) for ch in line[position:])
        rows.append(row)
    return rows


def page(rows):
    classes = {}
    out = []
    for row in rows:
        parts = []
        for ch, fg, bg, bold in row:
            name = classes.setdefault((fg, bg), f"c{len(classes)}")
            text = html.escape(ch)
            parts.append(f'<span class="{name}">{"<b>" + text + "</b>" if bold else text}</span>')
        out.append(f'<div class="row">{"".join(parts)}</div>')
    styles = "\n".join(
        f".{name} {{ color: rgb{fg}; background: rgb{bg}; }}" for (fg, bg), name in classes.items()
    )
    return PAGE.format(cell=CELL_H, styles=styles, rows="".join(out))


def main():
    browser = chrome()
    OUT.mkdir(parents=True, exist_ok=True)
    cache = {}
    with tempfile.TemporaryDirectory() as work:
        for name, view, size, extra in SHOTS:
            key = (size, tuple(sorted(extra.items())))
            if key not in cache:
                cache[key] = frames(size, extra)
            rows = cells(cache[key][view])
            source = Path(work) / f"{name}.html"
            source.write_text(page(rows), encoding="utf-8")
            shot = Path(work) / f"{name}.png"
            columns, lines = (int(n) for n in size.split("x"))
            subprocess.run([
                browser, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
                f"--user-data-dir={work}/profile", "--force-device-scale-factor=2",
                "--default-background-color=00000000",
                f"--window-size={columns * 9 + 120},{lines * CELL_H + 140}",
                f"--screenshot={shot}", source.as_uri(),
            ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            image = Image.open(shot).convert("RGBA")
            image = image.crop(image.getchannel("A").getbbox())
            image.save(OUT / f"{name}.png", optimize=True)
            print(f"docs/images/{name}.png  {image.width}x{image.height}")


if __name__ == "__main__":
    main()

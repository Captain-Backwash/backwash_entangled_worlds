#!/usr/bin/env python3
"""Generates the jester hat sprite sheet from the player's animation sheet.

The hat gets its own sheet with roomier frames than the player's, because the
horns stick out past the 12x19 player frames. For every player frame we find the
face and draw the hat around it, so the hat follows the head in each animation.

The colors here are markers: noita_proxy swaps them for the player's choice, see
`replace_jester_colors` in player_cosmetics.rs.

Needs Pillow. Usage: python scripts/make_jester_hat.py
"""

import math
import re
from pathlib import Path

from PIL import Image

PLAYER = Path(__file__).resolve().parent.parent / "quant.ew/files/system/player"
FACE = (38, 32, 35)
PAD_LEFT, PAD_TOP, PAD_RIGHT = 6, 7, 6
PLAYER_OFFSET = (6, 14)

COLORS = {
    "L": (255, 0, 0, 255),  # left horn
    "l": (128, 0, 0, 255),  # left horn, shaded
    "R": (0, 0, 255, 255),  # right horn
    "r": (0, 0, 128, 255),  # right horn, shaded
    "o": (255, 206, 98, 255),  # bell
}

# HAT_ORIGIN is the cell of the drawing that lands on the face's top left pixel.
HAT = [
    "..LL...RR..",
    ".LLLL.RRRR.",
    "lL.LLLRR.Rr",
    "l..lLLRr..r",
    "o..LLLRRR.o",
]
HAT_ORIGIN = (5, 5)


def find_face(frame):
    """Top left of the topmost dark blob. Boots are dark too, but are lower."""
    pixels = frame.load()
    for y in range(frame.height):
        row = [x for x in range(frame.width) if is_face(pixels[x, y])]
        if row:
            below = [x for x in range(frame.width) if y + 1 < frame.height and is_face(pixels[x, y + 1])]
            return min(row + below), y
    return None


def horn_sway(name, frame, count):
    """How many pixels the tips of the left and right horn hang lower (or higher) than usual."""
    bias, swing, cycles = 0, 1, 1
    if name in ("walk", "run", "burn", "walk_backwards", "walk_crouched", "run_crouched", "walk_backwards_crouched"):
        swing, cycles = 2, 2  # one bounce for each step
    elif name in ("jump_fall", "fly_idle", "fly_move"):
        bias = -1  # air pushes them up
    elif name in ("jump_up", "land"):
        bias = 1
    phase = 2 * math.pi * cycles * frame / count
    # The right horn trails behind, so that they don't look like one stiff piece.
    return bias + swing * math.sin(phase), bias + swing * math.sin(phase - 1.2)


def is_face(pixel):
    return pixel[3] > 0 and all(abs(a - b) <= 6 for a, b in zip(pixel, FACE))


def main():
    player = Image.open(PLAYER / "unmodified.png").convert("RGBA")
    xml = (PLAYER / "unmodified.xml").read_text()
    animations = [dict(re.findall(r'(\w+)="([^"]*)"', tag)) for tag in re.findall(r"<RectAnimation(.*?)>", xml, re.S)]

    rows = {}  # animation name -> (y in our sheet, frames)
    height = width = 0
    for anim in animations:
        x0, y0, w, h, count, per_row = (
            int(anim[k]) for k in ("pos_x", "pos_y", "frame_width", "frame_height", "frame_count", "frames_per_row")
        )
        assert count <= per_row, anim["name"]
        frames = [player.crop((x0 + i * w, y0, x0 + (i + 1) * w, y0 + h)) for i in range(count)]
        rows[anim["name"]] = (height, frames)
        height += h + PAD_TOP + 1
        width = max(width, count * (w + PAD_LEFT + PAD_RIGHT))

    sheet = Image.new("RGBA", (width, height))
    for name, (y, frames) in rows.items():
        for i, frame in enumerate(frames):
            w = frame.width
            sway = horn_sway(name, i, len(frames))
            face = find_face(frame)
            if face is None:
                continue
            left = i * (w + PAD_LEFT + PAD_RIGHT)
            for dy, line in enumerate(HAT):
                for dx, char in enumerate(line):
                    px = PAD_LEFT + face[0] + dx - HAT_ORIGIN[0]
                    py = PAD_TOP + face[1] + dy - HAT_ORIGIN[1]
                    # Horns bend: tips move the most, the middle of the hat stays in place.
                    from_middle = dx - HAT_ORIGIN[0]
                    py += round(sway[from_middle > 0] * abs(from_middle) / HAT_ORIGIN[0])
                    if char != "." and 0 <= px < w + PAD_LEFT + PAD_RIGHT and 0 <= py < frame.height + PAD_TOP:
                        sheet.putpixel((left + px, y + py), COLORS[char])
    sheet.save(PLAYER / "jester_hat.png", optimize=True)

    out = [
        "<Sprite",
        '    filename="MARKER_JESTER_PNG"',
        f'    offset_x="{PLAYER_OFFSET[0] + PAD_LEFT}"',
        f'    offset_y="{PLAYER_OFFSET[1] + PAD_TOP}"',
        '    default_animation="stand"',
        "    >",
    ]
    for anim in animations:
        y, frames = rows[anim["name"]]
        anim |= {
            "pos_x": 0,
            "pos_y": y,
            "frame_width": frames[0].width + PAD_LEFT + PAD_RIGHT,
            "frame_height": frames[0].height + PAD_TOP,
            "frames_per_row": anim["frame_count"],
        }
        out += ["    <RectAnimation"] + [f'        {k}="{v}"' for k, v in anim.items()] + ["    ></RectAnimation>"]
    (PLAYER / "jester_hat.xml").write_text("\n".join(out + ["</Sprite>", ""]))


if __name__ == "__main__":
    main()

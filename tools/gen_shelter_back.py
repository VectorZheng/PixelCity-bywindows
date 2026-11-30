#!/usr/bin/env python3
"""Derives the back-facing variant of the near-side bus shelter bench.

The authored shelter sprite (assets/shenzhen-shelter.png) draws the bench from
the front: the backrest faces the road (up-screen) and the seat protrudes
towards the viewer. The metro-side shelter stands on the near sidewalk with the
carriageway BEHIND it, so its bench must read as seen from behind -- the people
seated there are already painted from the back (see City._draw_seated_back).

This script keeps the whole shelter identical and only rewrites the bench patch:
the seat plank is removed (it is hidden from behind), the backrest is repainted
as its shaded rear face with a lit top rail and a metal cross rail underneath,
and the bench legs stay untouched.

Run:  python3 tools/gen_shelter_back.py
Out:  assets/shenzhen-shelter-back.png
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "shenzhen-shelter.png"
DST = ROOT / "assets" / "shenzhen-shelter-back.png"

# Bench geometry inside the authored sprite (image pixels).
BENCH_X0, BENCH_X1 = 240, 1023
TOP_EDGE = (533, 542)      # lit top rail seen from above/behind
BACK_FACE = (542, 656)     # rear face of the backrest (slats)
SEAT = (656, 700)          # seat plank + shadow under it: not visible from behind
RAIL = (661, 686)          # metal cross rail drawn instead
SHADOW = (656, 661)        # dark seam under the backrest
LEGS_TOP = 700


def luminance(rgb: np.ndarray) -> np.ndarray:
    return rgb[:, :, 0] * 0.299 + rgb[:, :, 1] * 0.587 + rgb[:, :, 2] * 0.114


def main() -> None:
    src = np.array(Image.open(SRC).convert("RGBA"), dtype=np.float32)
    out = src.copy()
    x0, x1 = BENCH_X0, BENCH_X1
    spread = src[:, :, :3].max(axis=2) - src[:, :, :3].min(axis=2)
    dark_metal = (luminance(src[:, :, :3]) < 72.0) & (spread < 24.0)

    # 1. Rear face: shift the authored slat band up by 4 px and shade it (the
    #    back of a bench sits in its own shadow), keeping the slat gaps.
    shift = 4
    top, bottom = BACK_FACE
    band = src[top - 2:bottom - 2, x0:x1, :].copy()      # authored slats, 2 px taller
    shade = 0.70
    band[:, :, :3] *= shade
    band[:, :, :3] += np.array([2.0, 2.5, 4.0], dtype=np.float32)   # cool shadow tint
    out[top:bottom, x0:x1, :] = band

    # 2. Lit top rail: the camera sits slightly above the bench, so its top
    #    surface catches the light as a thin warm strip.
    edge_top, edge_bottom = TOP_EDGE
    rows = edge_bottom - edge_top
    for i in range(rows):
        t = i / max(rows - 1, 1)
        color = np.array([234.0, 178.0, 126.0]) * (1.0 - 0.12 * t) + np.array([104.0, 68.0, 42.0]) * (0.12 * t)
        out[edge_top + i, x0:x1, :3] = color
        out[edge_top + i, x0:x1, 3] = 255.0
    # Dark seam where the top rail meets the shaded rear face.
    out[edge_bottom - 1, x0:x1, :3] *= 0.55

    # 3. Hide the seat plank completely; from behind only the bench frame shows.
    out[SEAT[0]:SEAT[1], x0:x1, 3] = 0.0
    out[SHADOW[0]:SHADOW[1], x0:x1, :3] = np.array([34.0, 30.0, 28.0])
    out[SHADOW[0]:SHADOW[1], x0:x1, 3] = 255.0

    # 4. Metal cross rail under the backrest, bolted to the legs.
    rail_top, rail_bottom = RAIL
    for y in range(rail_top, rail_bottom):
        t = (y - rail_top) / max(rail_bottom - rail_top - 1, 1)
        color = np.array([126.0, 122.0, 128.0]) * (1.0 - t) + np.array([56.0, 54.0, 60.0]) * t
        out[y, x0:x1, :3] = color
        out[y, x0:x1, 3] = 255.0
    out[rail_bottom - 2:rail_bottom, x0:x1, :3] *= 0.62          # soft bottom edge
    out[rail_top:rail_top + 2, x0:x1, :3] = np.array([150.0, 146.0, 152.0])   # lit top edge
    # Bolts along the rail.
    for bx in range(x0 + 26, x1 - 12, 118):
        cy = (rail_top + rail_bottom) // 2
        out[cy - 5:cy + 5, bx - 5:bx + 5, :3] = np.array([92.0, 88.0, 94.0])
        out[cy - 3:cy + 3, bx - 3:bx + 3, :3] = np.array([152.0, 148.0, 154.0])
        out[cy - 1:cy + 2, bx - 1:bx + 2, :3] = np.array([186.0, 182.0, 188.0])

    # 5. Restore every dark metal pixel (end frames, section dividers, brackets):
    #    the frame is identical from either side and must survive the repaint.
    patch = out[TOP_EDGE[0]:LEGS_TOP, x0:x1, :]
    mask = dark_metal[TOP_EDGE[0]:LEGS_TOP, x0:x1]
    patch[mask] = src[TOP_EDGE[0]:LEGS_TOP, x0:x1, :][mask]

    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(DST)
    print(f"wrote {DST} ({DST.stat().st_size} bytes)")


if __name__ == "__main__":
    main()

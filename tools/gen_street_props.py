#!/usr/bin/env python3
"""Author the near-sidewalk street props at 3x, the way the vehicle fleet is made.

The scene paints at 1 scene pixel = 1 screen pixel; these sprites are drawn at
3x and downsampled by the renderer (Art.smooth), which keeps the crates, spokes
and storefront lettering crisp instead of the chunky look of live primitives.

Outputs:
  assets/street/shared-bikes.png   3 bikes, one cell each: 78 x 66 (3x of 26 x 22)
  assets/street/kiosk.png          convenience kiosk:       240 x 180 (3x of 80 x 60)

Run:
  python3 tools/gen_street_props.py            # write the sprites
  python3 tools/gen_street_props.py --preview  # also dump 8x previews
"""

import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "street")
PREVIEW_DIR = os.path.join(ROOT, ".tools", "propcheck")

S = 3          # texture pixels per scene pixel
SS = 2         # supersampling factor on top of S
F = S * SS     # scene pixel -> authoring pixel


# ---------------------------------------------------------------- PIL helpers

def scene_canvas(w, h):
    img = Image.new("RGBA", (int(w * F), int(h * F)), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def finish(img, w, h):
    return img.resize((int(w * S), int(h * S)), Image.LANCZOS)


def P(x, y):
    return (x * F, y * F)


def rgb(value, alpha=255):
    if isinstance(value, tuple):
        return (value[0], value[1], value[2], alpha)
    return (value[0], value[1], value[2], alpha)


def shade(c, factor, alpha=255):
    return (max(0, min(255, int(c[0] * factor))),
            max(0, min(255, int(c[1] * factor))),
            max(0, min(255, int(c[2] * factor))), alpha)


def mix(a, b, t, alpha=255):
    return (int(a[0] + (b[0] - a[0]) * t), int(a[1] + (b[1] - a[1]) * t),
            int(a[2] + (b[2] - a[2]) * t), alpha)


def dot(d, p, r, color, alpha=255):
    x, y = P(*p)
    rr = max(0.6, r * F)
    d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=rgb(color, alpha))


def line(d, a, b, w, color, alpha=255):
    """Round-capped line in scene coordinates."""
    x1, y1 = P(*a)
    x2, y2 = P(*b)
    ww = max(1.0, w * F)
    d.line([x1, y1, x2, y2], fill=rgb(color, alpha), width=int(round(ww)))
    rr = ww * 0.5
    for (cx, cy) in ((x1, y1), (x2, y2)):
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=rgb(color, alpha))


def poly(d, points, color, alpha=255):
    d.polygon([P(x, y) for (x, y) in points], fill=rgb(color, alpha))


def outline_poly(d, points, w, color, alpha=255):
    for i in range(len(points)):
        line(d, points[i], points[(i + 1) % len(points)], w, color, alpha)


def rect(d, x0, y0, x1, y1, color, alpha=255):
    d.rectangle([P(x0, y0), P(x1, y1)], fill=rgb(color, alpha))


def outline_rect(d, x0, y0, x1, y1, w, color, alpha=255):
    outline_poly(d, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], w, color, alpha)


def ellipse(d, cx, cy, rx, ry, color, alpha=255):
    d.ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=rgb(color, alpha))


def ring(d, cx, cy, rx, ry, w, color, alpha=255):
    x, y = P(cx, cy)
    d.ellipse([x - rx * F, y - ry * F, x + rx * F, y + ry * F],
              outline=rgb(color, alpha), width=max(1, int(round(w * F))))


def arc(d, cx, cy, r, start, end, w, color, alpha=255):
    x, y = P(cx, cy)
    d.arc([x - r * F, y - r * F, x + r * F, y + r * F],
          start=start, end=end, fill=rgb(color, alpha),
          width=max(1, int(round(w * F))))


def rrect(d, x0, y0, x1, y1, radius, color, alpha=255):
    d.rounded_rectangle([P(x0, y0), P(x1, y1)], radius=radius * F,
                        fill=rgb(color, alpha))


def vgrad(d, x0, y0, x1, y1, top, bottom, alpha_top=255, alpha_bottom=255):
    """Vertical gradient in scene coordinates (cheap, band based)."""
    steps = max(2, int((y1 - y0) * F))
    for i in range(steps):
        t = i / float(steps - 1)
        y = y0 + (y1 - y0) * (i / float(steps))
        yy = y + (y1 - y0) / steps
        d.rectangle([P(x0, y), (x1 * F, yy * F + 0.5)],
                    fill=mix(top, bottom, t, int(alpha_top + (alpha_bottom - alpha_top) * t)))


def text(d, xy, value, font, color, anchor="la", alpha=255):
    d.text(P(*xy), value, font=font, fill=rgb(color, alpha), anchor=anchor)


def load_font(path, size_scene):
    try:
        return ImageFont.truetype(path, int(round(size_scene * F)))
    except OSError:
        return ImageFont.load_default()


def cjk_font(size_scene, bold=True):
    candidates = [
        "/System/Library/Fonts/STHeiti Medium.ttc",
        "/System/Library/Fonts/STHeiti Light.ttc",
        "/System/Library/Fonts/Hiragino Sans GB.ttc",
        "/System/Library/Fonts/Supplemental/Songti.ttc",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, int(round(size_scene * F)))
            except OSError:
                continue
    return ImageFont.load_default()


# ----------------------------------------------------------------- shared bike

BIKE_CELL_W = 26.0
BIKE_CELL_H = 22.0


def bike_paint(name):
    if name == "meituan":
        return {
            "frame": (246, 198, 20),
            "frame_dark": (198, 152, 8),
            "fender": (246, 198, 20),
            "basket": (34, 37, 42),
            "basket_rim": (58, 62, 68),
            "mark": (245, 205, 30),
            "hub": (110, 118, 126),
        }
    if name == "hello":
        return {
            "frame": (238, 244, 246),
            "frame_dark": (26, 186, 190),
            "fender": (232, 240, 242),
            "basket": (238, 242, 244),
            "basket_rim": (26, 186, 190),
            "mark": (26, 186, 190),
            "hub": (120, 128, 134),
        }
    return {
        "frame": (44, 126, 240),
        "frame_dark": (26, 86, 190),
        "fender": (44, 126, 240),
        "basket": (222, 228, 232),
        "basket_rim": (44, 126, 240),
        "mark": (250, 250, 252),
        "hub": (118, 126, 134),
    }


def wheel(img, d, cx, cy, paint, ground_tone):
    r_tire = 5.5
    r_rim = 4.25
    # tyre: dark rubber ring with a lighter top edge so it does not read as a hole
    ring(d, cx, cy, r_tire, r_tire, 1.45, (21, 23, 26))
    ring(d, cx, cy, r_tire - 0.35, r_tire - 0.35, 0.45, (58, 62, 68), 120)
    ring(d, cx, cy, r_rim, r_rim, 0.62, (154, 162, 170))
    # spokes
    for i in range(9):
        a = math.pi * 2.0 * i / 9.0 + 0.35
        line(d, (cx + math.cos(a) * 0.95, cy + math.sin(a) * 0.95),
             (cx + math.cos(a) * (r_rim - 0.45), cy + math.sin(a) * (r_rim - 0.45)),
             0.26, (205, 212, 218), 165)
    dot(d, (cx, cy), 0.95, (96, 104, 112))
    dot(d, (cx, cy), 0.5, (168, 176, 184))
    # tread dashes and a brake calliper at the rim
    for i in range(10):
        a = math.pi * 2.0 * i / 10.0
        line(d, (cx + math.cos(a) * (r_tire - 0.75), cy + math.sin(a) * (r_tire - 0.75)),
             (cx + math.cos(a) * (r_tire - 0.15), cy + math.sin(a) * (r_tire - 0.15)),
             0.22, (48, 52, 58), 190)
    rect(d, cx - 0.35, cy - r_rim - 0.5, cx + 0.35, cy - r_rim + 0.35, (196, 202, 208), 200)
    # contact shadow under the rubber
    ellipse(d, cx, cy + r_tire - 0.1, 3.0, 0.55, ground_tone, 26)


def draw_bike(canvas_w, canvas_h, paint_name):
    img, d = scene_canvas(canvas_w, canvas_h)
    paint = bike_paint(paint_name)
    frame = paint["frame"]
    frame_dark = paint["frame_dark"]
    fender = paint["fender"]

    ground = canvas_h - 1.0
    hub_y = ground - 5.5
    rear = (5.6, hub_y)
    front = (20.4, hub_y)
    bb = (10.9, hub_y - 1.8)
    seat = (9.6, ground - 15.9)
    head_top = (18.7, ground - 15.5)
    head_bot = (19.6, ground - 12.5)
    saddle_y = ground - 16.2

    # fenders first: they sit behind the frame and above the tyres
    arc(d, rear[0], rear[1], 6.25, 186, 352, 1.25, fender)
    arc(d, rear[0], rear[1], 6.25, 186, 352, 0.34, shade(fender, 1.22), 165)
    arc(d, front[0], front[1], 6.25, 196, 348, 1.25, fender)
    arc(d, front[0], front[1], 6.25, 196, 348, 0.34, shade(fender, 1.22), 165)
    # mudguard stays
    line(d, (rear[0] + 4.6, rear[1] - 3.9), rear, 0.34, shade(fender, 0.62))
    line(d, (front[0] - 4.4, front[1] - 4.2), front, 0.34, shade(fender, 0.62))

    wheel(img, d, rear[0], rear[1], paint, (60, 60, 66))
    wheel(img, d, front[0], front[1], paint, (60, 60, 66))

    # frame: outlines first, then the painted tubes with a top highlight
    tubes = [
        (bb, seat, 1.5),                       # seat tube
        (seat, head_top, 1.35),                # top tube
        (bb, head_top, 1.6),                   # down tube
        (head_top, head_bot, 1.75),            # head tube
        (head_bot, front, 1.05),               # fork
        (bb, rear, 0.95),                      # chain stay
        (seat, rear, 0.95),                    # seat stay
    ]
    for a, b, w in tubes:
        line(d, a, b, w + 0.5, shade(frame, 0.55), 170)
    for a, b, w in tubes:
        line(d, a, b, w, frame)
    for a, b, w in tubes:
        off = 0.34
        line(d, (a[0], a[1] - off), (b[0], b[1] - off), max(0.24, w * 0.30), shade(frame, 1.28), 120)
    # lower half of the tubes gets a touch of dirt, like a parked shared bike
    line(d, bb, (bb[0] + 0.2, bb[1] - 0.2), 2.0, shade(frame, 0.86), 60)

    # chainring + crank + pedal (small: it hides behind the frame triangle)
    ellipse(d, bb[0] + 0.4, bb[1] + 0.7, 1.55, 1.55, shade(frame_dark, 0.82), 205)
    ring(d, bb[0] + 0.4, bb[1] + 0.7, 1.55, 1.55, 0.3, (34, 37, 42), 200)
    ring(d, bb[0] + 0.4, bb[1] + 0.7, 0.9, 0.9, 0.26, (168, 176, 184), 140)
    line(d, bb, (bb[0] + 1.6, bb[1] + 2.0), 0.55, (58, 62, 68))
    rect(d, bb[0] + 1.1, bb[1] + 2.2, bb[0] + 2.6, bb[1] + 2.9, (36, 39, 44))
    line(d, bb, (bb[0] - 1.2, bb[1] - 1.4), 0.5, (58, 62, 68), 190)
    # chain
    line(d, (bb[0] - 0.6, bb[1] + 2.4), (rear[0] + 0.2, rear[1] + 1.2), 0.3, (46, 49, 54), 170)

    # saddle
    rrect(d, 7.5, saddle_y - 0.5, 11.9, saddle_y + 1.1, 0.7, (32, 35, 40))
    rrect(d, 7.8, saddle_y - 0.4, 11.4, saddle_y + 0.3, 0.4, (62, 67, 74), 200)
    line(d, (9.9, saddle_y + 1.0), (9.8, seat[1]), 0.7, (90, 96, 104))

    # handlebar and stem
    line(d, head_top, (18.9, ground - 16.6), 0.85, (48, 52, 58))
    line(d, (17.2, ground - 16.9), (20.9, ground - 17.0), 0.85, (48, 52, 58))
    rrect(d, 16.8, ground - 17.5, 18.0, ground - 16.3, 0.5, (26, 28, 33))
    rrect(d, 20.2, ground - 17.5, 21.4, ground - 16.3, 0.5, (26, 28, 33))
    dot(d, (17.4, ground - 17.0), 0.32, (74, 79, 86))
    # bell
    ellipse(d, 19.8, ground - 17.4, 0.62, 0.5, (206, 210, 216))
    ellipse(d, 19.65, ground - 17.55, 0.28, 0.24, (246, 248, 250), 220)

    # front basket: bracket, dark wire body, rim, brand patch
    basket_x0, basket_x1 = 20.2, 25.6
    basket_y0, basket_y1 = ground - 16.2, ground - 10.8
    line(d, (19.6, ground - 13.6), (basket_x0 + 0.4, ground - 13.4), 0.55, (58, 62, 68))
    rrect(d, basket_x0, basket_y0, basket_x1, basket_y1, 0.6, (30, 33, 38), 196)
    for gx in range(6):
        xx = basket_x0 + 0.5 + gx * 0.93
        line(d, (xx, basket_y0 + 0.35), (xx, basket_y1 - 0.3), 0.28, (96, 102, 110), 175)
    for gy in range(5):
        yy = basket_y0 + 0.5 + gy * 1.0
        line(d, (basket_x0 + 0.35, yy), (basket_x1 - 0.35, yy), 0.26, (92, 98, 106), 170)
    outline_rect(d, basket_x0, basket_y0, basket_x1, basket_y1, 0.55, (66, 71, 78), 220)
    rect(d, basket_x0 + 0.4, basket_y0 - 0.5, basket_x1 - 0.4, basket_y0 + 0.15, (86, 92, 100), 210)
    rect(d, basket_x0 + 1.7, basket_y0 + 1.5, basket_x0 + 4.5, basket_y0 + 3.3, paint["mark"], 235)

    # rear rack, lock and kickstand
    line(d, (6.1, ground - 8.0), (9.4, ground - 8.3), 0.55, (58, 62, 68), 220)
    line(d, (6.3, ground - 8.0), (rear[0] + 0.2, rear[1] - 4.4), 0.4, (58, 62, 68), 190)
    rect(d, 6.2, ground - 7.4, 8.2, ground - 5.9, (28, 31, 36), 235)
    rect(d, 6.5, ground - 7.2, 7.9, ground - 6.9, (96, 104, 112), 200)
    dot(d, (7.9, ground - 6.4), 0.32, (232, 196, 60), 235)
    line(d, (8.7, ground - 6.2), (7.2, ground - 0.2), 0.55, (150, 158, 166))
    line(d, (7.0, ground - 0.2), (8.1, ground - 0.2), 0.5, (120, 128, 136))

    return finish(img, canvas_w, canvas_h)


def build_bikes():
    cell_w, cell_h = BIKE_CELL_W, BIKE_CELL_H
    sheet = Image.new("RGBA", (int(cell_w * S) * 3, int(cell_h * S)), (0, 0, 0, 0))
    for i, name in enumerate(["meituan", "hello", "qingju"]):
        cell = draw_bike(cell_w, cell_h, name)
        sheet.paste(cell, (int(cell_w * S) * i, 0))
    path = os.path.join(OUT_DIR, "shared-bikes.png")
    sheet.save(path)
    print("wrote", path, sheet.size)
    return sheet


# ------------------------------------------------------------ convenience shop

KIOSK_W = 80.0
KIOSK_H = 60.0


def build_kiosk():
    w, h = KIOSK_W, KIOSK_H
    img, d = scene_canvas(w, h)
    ground = h - 0.4

    wall = (216, 207, 189)
    wall_side = (192, 182, 164)
    green = (20, 78, 62)
    green_dark = (12, 52, 40)
    cream = (250, 244, 230)
    glass = (23, 37, 45)

    # ---- ground shadow, then the shell -------------------------------------------------
    ellipse(d, w * 0.5, ground - 0.2, 32.0, 1.6, (0, 0, 0), 46)
    rect(d, 1.6, 16.0, 78.4, ground, wall)
    rect(d, 70.6, 16.0, 78.4, ground, wall_side)
    line(d, (70.6, 16.0), (70.6, ground), 0.45, shade(wall, 0.76), 170)
    rect(d, 1.6, 16.0, 2.3, ground, shade(wall, 1.10))
    for sy in (33.0, 47.0):
        line(d, (1.6, sy), (70.6, sy), 0.32, shade(wall, 0.87), 120)
    # skirting board along the paving
    rect(d, 1.6, ground - 5.2, 78.4, ground - 4.2, shade(wall, 0.82))
    vgrad(d, 1.6, ground - 1.6, 78.4, ground, (108, 100, 88), (74, 69, 60), 80, 190)

    # ---- roof slab, condensers and the drain pipe --------------------------------------
    rect(d, 0.8, 0.8, 79.2, 5.2, (58, 65, 72))
    rect(d, 0.8, 0.8, 79.2, 1.8, (98, 108, 116))
    rect(d, 0.8, 5.2, 79.2, 6.2, (38, 44, 50))
    rect(d, 28.0, 2.0, 46.0, 5.0, (80, 88, 96))
    for gx in range(7):
        line(d, (29.0 + gx * 2.3, 2.4), (30.8 + gx * 2.3, 2.4), 0.28, (122, 130, 138), 170)
    ring(d, 37.0, 3.5, 1.15, 1.15, 0.3, (58, 64, 70), 220)
    rect(d, 66.0, 2.2, 72.0, 5.0, (72, 80, 88))
    for vy in range(2):
        line(d, (66.8, 3.0 + vy * 1.2), (71.2, 3.0 + vy * 1.2), 0.28, (56, 62, 68), 200)
    line(d, (74.4, 5.6), (74.4, ground - 5.4), 0.55, (146, 138, 124), 190)
    line(d, (74.8, 5.6), (74.8, ground - 5.4), 0.25, (188, 180, 166), 120)

    # ---- fascia sign -------------------------------------------------------------------
    vgrad(d, 1.6, 6.2, 78.4, 15.0, green, green_dark)
    rect(d, 1.6, 6.2, 78.4, 6.9, (40, 116, 92))
    rect(d, 1.6, 14.4, 78.4, 15.2, (198, 170, 76))
    rect(d, 1.6, 15.2, 78.4, 15.9, (82, 70, 38), 160)
    # lettering: white-on-green with a subtle warm outline so it survives the
    # 1/3 downsample instead of turning into a grey smear
    for dx in (-0.22, 0.22):
        for dy in (-0.18, 0.18):
            text(d, (6.4 + dx, 10.8 + dy), "便利店", cjk_font(7.8), (16, 44, 36), anchor="lm")
    text(d, (6.4, 10.8), "便利店", cjk_font(7.8), (252, 246, 232), anchor="lm")
    text(d, (31.2, 10.6), "冷饮·热食", cjk_font(3.2), (196, 230, 206), anchor="lm")
    rrect(d, 57.2, 7.2, 75.4, 14.2, 0.9, (236, 190, 50))
    text(d, (66.3, 10.9), "24H", load_font("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 5.2),
         (38, 34, 20), anchor="mm")

    # ---- awning over the shopfront ------------------------------------------------------
    aw_y0, aw_y1 = 16.2, 21.8
    for i in range(13):
        x0 = 1.2 + i * 4.6
        x1 = min(x0 + 4.6, 55.6)
        if x1 <= x0:
            break
        col = (196, 68, 58) if i % 2 == 0 else (242, 231, 213)
        poly(d, [(x0, aw_y0), (x1, aw_y0), (x1, aw_y1), (x0, aw_y1)], col)
        ellipse(d, (x0 + x1) * 0.5, aw_y1, (x1 - x0) * 0.5, 0.95, col)
        rect(d, x0, aw_y0, x1, aw_y0 + 0.3, shade(col, 1.1), 160)
    line(d, (1.2, aw_y0 - 0.25), (55.6, aw_y0 - 0.25), 0.55, (126, 116, 102), 200)
    vgrad(d, 1.6, 22.4, 55.0, 25.4, (0, 0, 0), (0, 0, 0), 52, 0)
    # bracket arms that hold the awning
    for ax in (2.4, 27.6, 54.4):
        line(d, (ax, aw_y1 - 0.6), (ax + 1.6, aw_y1 + 2.6), 0.4, (120, 112, 98), 200)

    # ---- display window -----------------------------------------------------------------
    wx0, wx1, wy0, wy1 = 5.0, 52.6, 24.2, 47.4
    rrect(d, wx0 - 1.2, wy0 - 1.2, wx1 + 1.2, wy1 + 1.2, 0.7, (150, 154, 152))
    rect(d, wx0, wy0, wx1, wy1, (31, 48, 56))
    vgrad(d, wx0, wy0, wx1, wy0 + 6.0, (66, 84, 92), (31, 48, 56), 205, 40)
    vgrad(d, wx0, wy1 - 6.0, wx1, wy1, (0, 0, 0), (0, 0, 0), 0, 90)
    for lx in (13.0, 27.0, 41.0):
        rect(d, lx - 2.0, wy0 + 1.0, lx + 2.0, wy0 + 1.7, (255, 247, 218), 215)

    # fridge with drinks on the left
    fx0, fx1 = wx0 + 0.5, wx0 + 8.2
    rrect(d, fx0, wy0 + 0.5, fx1, wy1 - 0.5, 0.4, (216, 228, 232), 235)
    rect(d, fx0 + 0.5, wy0 + 1.1, fx1 - 0.5, wy1 - 1.1, (56, 88, 100), 240)
    for row in range(4):
        yy = wy0 + 4.2 + row * 4.5
        line(d, (fx0 + 0.7, yy), (fx1 - 0.7, yy), 0.28, (152, 178, 188), 190)
        for b in range(3):
            bx = fx0 + 1.1 + b * 2.3
            rect(d, bx, yy - 2.7, bx + 1.6, yy, (118, 194, 212) if (b + row) % 2 else (234, 240, 242), 230)
            rect(d, bx + 0.2, yy - 2.5, bx + 0.6, yy - 1.4, (252, 252, 252), 190)
    rect(d, fx1 - 1.2, wy0 + 2.8, fx1 - 0.75, wy1 - 3.0, (238, 242, 244), 220)
    rect(d, fx1 - 0.5, wy0 + 0.5, fx1 + 0.4, wy1 - 0.5, (178, 192, 198), 200)
    text(d, ((fx0 + fx1) * 0.5, wy0 + 2.9), "冰", cjk_font(2.4), (228, 246, 252), anchor="mm")

    # three shelf rows with drinks, snacks and price tags
    sx0 = fx1 + 1.2
    for row in range(3):
        sy = wy0 + 6.0 + row * 6.4
        rect(d, sx0, sy, wx1 - 0.6, sy + 0.5, (98, 106, 102), 215)
        rect(d, sx0, sy + 0.5, wx1 - 0.6, sy + 0.85, (0, 0, 0), 80)
        bx = sx0 + 0.5
        slot = 0
        while bx < wx1 - 1.4:
            kind = (slot * 7 + row * 5) % 6
            body = [(196, 92, 82), (86, 126, 176), (212, 178, 96), (104, 156, 116),
                    (226, 226, 218), (146, 106, 156)][kind]
            wide = 1.5 if kind in (1, 5) else 1.05
            tall = [2.6, 3.1, 2.2, 2.8, 3.0, 2.4][kind]
            gap = 0.55 if slot % 3 else 1.15
            rect(d, bx, sy - tall, bx + wide, sy, body, 238)
            rect(d, bx, sy - tall, bx + wide, sy - tall + 0.35, shade(body, 0.7), 225)
            rect(d, bx + 0.2, sy - tall + 0.45, bx + 0.45, sy - 0.6, shade(body, 1.28), 160)
            if kind == 0:
                rect(d, bx + 0.25, sy - tall * 0.55, bx + wide - 0.25, sy - tall * 0.25, (250, 246, 236), 190)
            # a second can stacked on top now and then
            if slot % 4 == 1:
                rect(d, bx + 0.1, sy - tall - 1.35, bx + wide - 0.1, sy - tall - 0.1,
                     shade(body, 1.08), 232)
                rect(d, bx + 0.1, sy - tall - 1.35, bx + wide - 0.1, sy - tall - 1.05,
                     shade(body, 0.74), 220)
            bx += wide + gap
            slot += 1
        for i in range(7):
            tx = sx0 + 0.6 + i * 4.2
            if tx + 2.0 > wx1 - 1.0:
                break
            rect(d, tx, sy + 0.6, tx + 2.0, sy + 1.5, (250, 222, 96) if i % 2 == 0 else (248, 248, 242), 238)
            line(d, (tx + 0.25, sy + 1.0), (tx + 1.7, sy + 1.0), 0.2, (66, 66, 66), 220)

    # hanging snack strip under the ceiling
    for i in range(9):
        hx = sx0 + 0.9 + i * 3.4
        line(d, (hx, wy0 + 2.2), (hx, wy0 + 4.0), 0.22, (150, 150, 150), 150)
        rect(d, hx - 0.75, wy0 + 4.0, hx + 0.75, wy0 + 5.3,
             (228, 178, 78) if i % 3 else (200, 88, 74), 210)

    # oden corner: stainless counter, steaming pot with skewers, price card
    rect(d, 41.8, wy1 - 6.4, 51.8, wy1 - 2.6, (96, 100, 102), 240)
    rect(d, 41.8, wy1 - 6.4, 51.8, wy1 - 5.9, (152, 158, 160), 235)
    rrect(d, 42.8, wy1 - 8.0, 50.6, wy1 - 3.2, 0.6, (156, 162, 166), 245)
    rrect(d, 43.1, wy1 - 7.7, 50.3, wy1 - 3.5, 0.6, (74, 86, 92), 240)
    rrect(d, 43.3, wy1 - 7.5, 50.1, wy1 - 3.8, 0.6, (196, 122, 50), 238)
    ellipse(d, 46.7, wy1 - 7.5, 3.2, 0.7, (226, 158, 84), 230)
    for s in range(4):
        sx = 44.2 + s * 1.7
        line(d, (sx, wy1 - 7.4), (sx - 0.25, wy1 - 8.7), 0.2, (238, 232, 218), 165)
        dot(d, (sx - 0.3, wy1 - 8.9), 0.32, (222, 176, 108), 210)
    for s in range(3):
        sx = 44.6 + s * 1.8
        line(d, (sx, wy1 - 9.4), (sx + 0.25, wy1 - 10.6), 0.18, (246, 242, 232), 110)
    ellipse(d, 46.7, wy1 - 6.0, 3.6, 1.1, (255, 200, 130), 30)
    rect(d, 32.6, wy1 + 0.9, 41.6, wy1 + 3.4, (250, 246, 232), 232)
    text(d, (33.4, wy1 + 2.15), "关东煮 8元", cjk_font(1.7), (170, 52, 42), anchor="lm")
    # QR payment sticker on the wall between the window and the door
    qx, qy = 53.4, 31.0
    rect(d, qx, qy, qx + 0.1, qy + 0.1, (0, 0, 0), 0)
    qx, qy = 52.9, 30.6
    rect(d, qx, qy, qx + 1.4, qy + 1.4, (246, 246, 242), 230)

    # glass reflections (subtle: the interior must stay readable)
    refl = Image.new("RGBA", img.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(refl)
    poly(rd, [(wx0 + 2.0, wy1), (wx0 + 8.6, wy0), (wx0 + 11.4, wy0), (wx0 + 4.8, wy1)], (255, 255, 255), 16)
    poly(rd, [(wx0 + 14.6, wy1), (wx0 + 21.2, wy0), (wx0 + 22.4, wy0), (wx0 + 15.8, wy1)], (255, 255, 255), 9)
    img.alpha_composite(refl)
    d = ImageDraw.Draw(img)
    outline_rect(d, wx0, wy0, wx1, wy1, 0.7, (128, 132, 130))
    line(d, ((wx0 + wx1) * 0.5, wy0), ((wx0 + wx1) * 0.5, wy1), 0.45, (134, 138, 136), 170)

    # ---- sliding door --------------------------------------------------------------------
    dx0, dx1, dy0, dy1 = 54.6, 69.8, 24.2, ground - 0.9
    rrect(d, dx0 - 1.0, dy0 - 1.1, dx1 + 1.0, dy1 + 0.5, 0.5, (156, 162, 164))
    rect(d, dx0, dy0, dx1, dy1, (28, 44, 52))
    vgrad(d, dx0, dy0, dx1, dy1 - 9.0, (44, 62, 70), (22, 36, 44), 232, 205)
    # a hint of the shop interior instead of a flat dark pane
    rect(d, dx0 + 1.0, dy0 + 9.0, dx1 - 1.0, dy0 + 12.4, (54, 70, 76), 150)
    vgrad(d, dx0 + 1.0, dy1 - 2.6, dx1 - 1.0, dy1 - 0.8, (255, 226, 172), (255, 226, 172), 14, 26)
    poly(d, [(dx0 + 3.6, dy1), (dx0 + 7.2, dy0), (dx0 + 8.6, dy0), (dx0 + 5.0, dy1)], (255, 255, 255), 9)
    outline_rect(d, dx0, dy0, dx1, dy1, 0.5, (178, 184, 186))
    line(d, ((dx0 + dx1) * 0.5, dy0), ((dx0 + dx1) * 0.5, dy1), 0.4, (170, 176, 178), 190)
    line(d, (dx0 + 12.2, dy0 + 5.4), (dx0 + 12.2, dy0 + 14.6), 0.55, (214, 220, 222), 225)
    # 营业中 sign hung behind the glass
    rect(d, dx0 + 1.6, dy0 + 4.2, dx0 + 8.4, dy0 + 7.6, (250, 236, 176), 225)
    text(d, (dx0 + 5.0, dy0 + 5.9), "营业中", cjk_font(1.9), (150, 60, 46), anchor="mm")
    text(d, ((dx0 + dx1) * 0.5 + 6.4, dy0 + 16.6), "推", cjk_font(2.4), (242, 246, 248), anchor="mm")
    rect(d, dx0, dy1 - 0.5, dx1, dy1 + 0.4, (88, 84, 78), 190)
    rect(d, dx0 + 0.6, dy1 + 0.4, dx1 - 0.6, dy1 + 1.2, (66, 62, 58), 225)
    # small step stone
    rect(d, dx0 + 1.4, ground - 1.1, dx1 - 1.4, ground + 0.2, (150, 144, 132), 200)

    # ---- right column: menu poster, deposit box, air vent --------------------------------
    px0, px1 = 71.6, 77.6
    rrect(d, px0, 19.4, px1, 34.6, 0.4, (240, 238, 228))
    rect(d, px0 + 0.25, 19.7, px1 - 0.25, 22.4, (198, 66, 58))
    text(d, ((px0 + px1) * 0.5, 21.1), "热食", cjk_font(2.3), cream, anchor="mm")
    for ly in range(6):
        line(d, (px0 + 0.9, 24.0 + ly * 1.7), (px1 - 0.9, 24.0 + ly * 1.7), 0.26, (126, 122, 112), 190)
    rect(d, px0 + 0.6, 25.4, px0 + 5.0, 26.3, (228, 142, 74), 220)
    rect(d, 72.4, 36.4, 76.6, 41.0, (112, 118, 120))
    text(d, (74.5, 38.7), "回收", cjk_font(1.8), (228, 232, 234), anchor="mm")
    ellipse(d, 74.5, 42.2, 1.2, 0.6, (40, 40, 44), 120)

    # ---- boxes, folding sign, delivery crates --------------------------------------------
    for i, (cx, col) in enumerate([(4.4, (188, 74, 62)), (11.4, (216, 160, 62))]):
        rect(d, cx, ground - 7.2, cx + 6.6, ground - 0.9, col)
        rect(d, cx, ground - 7.2, cx + 6.6, ground - 6.4, shade(col, 1.24))
        rect(d, cx + 0.4, ground - 4.4, cx + 6.2, ground - 3.8, (250, 248, 238), 200)
        rect(d, cx + 1.1, ground - 3.4, cx + 5.4, ground - 3.0, shade(col, 0.68), 210)
        line(d, (cx + 0.6, ground - 5.6), (cx + 6.0, ground - 5.6), 0.22, shade(col, 0.8), 180)
    poly(d, [(69.4, ground - 9.6), (72.6, ground - 9.6), (72.2, ground - 1.0), (70.0, ground - 1.0)], (58, 64, 68))
    line(d, (71.0, ground - 8.8), (71.0, ground - 1.6), 0.28, (214, 220, 222), 170)
    text(d, (71.1, ground - 5.4), "今日", cjk_font(1.7), (232, 226, 214), anchor="mm")

    # ---- lingering warm light on the paving ---------------------------------------------
    spill = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(spill)
    ellipse(sd, (wx0 + wx1) * 0.5, ground + 0.3, 26.0, 3.2, (255, 226, 168), 42)
    ellipse(sd, (dx0 + dx1) * 0.5, ground + 0.5, 8.6, 2.2, (255, 224, 164), 34)
    spill = spill.filter(ImageFilter.GaussianBlur(radius=1.5 * F))
    img.alpha_composite(spill)

    out = finish(img, w, h)
    path = os.path.join(OUT_DIR, "kiosk.png")
    out.save(path)
    print("wrote", path, out.size)
    return out


def write_previews(bikes, kiosk):
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    for name, img in (("bikes", bikes), ("kiosk", kiosk)):
        bg = Image.new("RGBA", img.size, (150, 148, 142, 255))
        bg.alpha_composite(img)
        big = bg.resize((img.width * 6, img.height * 6), Image.NEAREST)
        big.convert("RGB").save(os.path.join(PREVIEW_DIR, name + "_6x.png"))
    # a strip showing the row as the scene draws it (26 px step, 3x -> 78)
    step = int(BIKE_CELL_W * S)
    strip_w = step * 7 + 12
    strip = Image.new("RGBA", (strip_w, bikes.height + 26), (140, 138, 132, 255))
    for i in range(7):
        strip.alpha_composite(bikes.crop((step * (i % 3), 0, step * (i % 3) + step, bikes.height)),
                              (6 + i * step, 8))
    strip.resize((strip.width * 5, strip.height * 5), Image.NEAREST).convert("RGB").save(
        os.path.join(PREVIEW_DIR, "bike_row_5x.png"))
    print("previews in", PREVIEW_DIR)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    bikes = build_bikes()
    kiosk = build_kiosk()
    if "--preview" in sys.argv:
        write_previews(bikes, kiosk)


if __name__ == "__main__":
    main()

"""Generate high-detail 2x pixel-art South China park trees (assets/park/park-trees.png).

Drawn at 2 texels per scene pixel (matching gen_real_people.py and gen_park_people.py)
with volumetric 5-tone leaf clusters, gnarled buttress roots, visible interior boughs,
aerial banyan roots, November blooming Shenzhen silk-floss blossoms (美丽异木棉),
layered camphor pads, and feathered tropical palms, finished with a crisp 1px dark
botanical pixel contour.

Layout: 4 columns x 1 row, cell 136 x 124 px (68 x 62 scene px), root ground line y = 118:
  Col 0: Grand Lingnan Banyan (岭南古榕树, with buttress & aerial roots)
  Col 1: Blooming Pink Silk-Floss Tree (深圳11月美丽异木棉)
  Col 2: Tiered Park Camphor Tree (层次香樟树)
  Col 3: Twin Tropical King Palms (热带大王椰双株簇)

Run from project root:  python3 tools/gen_park_trees.py
"""
import sys
sys.dont_write_bytecode = True
from math import cos, sin, pi, sqrt
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CW, CH = 136, 124
ROOT_Y = 118


def C(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def pixel_outline(img, outline_rgba):
    arr = np.asarray(img).copy()
    alpha = arr[..., 3] > 128
    pad = np.pad(alpha, 1, mode="constant", constant_values=False)
    dilated = (
        pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    )
    ring = dilated & (~alpha)
    # Keep bottom root contact clean (don't draw outline below ROOT_Y + 1)
    ring[ROOT_Y + 2:, :] = False
    arr[ring] = outline_rgba
    return Image.fromarray(arr, "RGBA")


def paint_leaf_cluster(arr, cx, cy, rx, ry, palette, seed=0):
    """Paint an organic scalloped pixel-art foliage puff with directional top-left sunlight."""
    h, w, _ = arr.shape
    c_deep, c_shade, c_mid, c_lit, c_hi = palette
    y0 = max(2, int(cy - ry - 5))
    y1 = min(h - 4, int(cy + ry + 5))
    x0 = max(2, int(cx - rx - 6))
    x1 = min(w - 2, int(cx + rx + 6))
    yy, xx = np.mgrid[y0:y1, x0:x1]
    dx = (xx - cx) / float(rx)
    dy = (yy - cy) / float(ry)
    ang = np.arctan2(dy, dx)
    # Organic multi-lobe leaf silhouette (scalloped 2px-friendly bumps, never a smooth oval)
    scallop = (
        0.13 * np.sin(ang * 5.0 + seed * 1.7)
        + 0.08 * np.cos(ang * 9.0 - seed * 2.3)
        + 0.05 * np.sin(xx * 0.55 + yy * 0.45 + seed)
    )
    # Flatten bottom slightly like real tree branch pads
    bottom_flat = np.where(dy > 0.25, (dy - 0.25) * 0.22, 0.0)
    dist = dx * dx + dy * dy + bottom_flat - scallop
    inside = dist < 1.0

    # Directional sunlight from upper-left (-0.55, -0.75) + micro leaf-clump texture
    clump = (
        0.18 * np.sin(np.floor(xx / 2.0) * 1.9 + np.floor(yy / 2.0) * 1.3 + seed)
        + 0.12 * np.cos(np.floor(xx / 3.0) * 2.7 - np.floor(yy / 2.0) * 2.1)
    )
    light = -dx * 0.46 - dy * 0.68 + clump
    # Inner rim shadow at bottom edge of each cluster gives strong 3D layering between puffs!
    rim_dark = (dist > 0.72) & (dy > 0.15)

    sub = arr[y0:y1, x0:x1]
    for mask, col in [
        (inside, c_mid),
        (inside & (light < -0.16), c_shade),
        (inside & ((light < -0.44) | rim_dark), c_deep),
        (inside & (light > 0.22) & (~rim_dark), c_lit),
        (inside & (light > 0.54) & (dy < 0.05) & (~rim_dark), c_hi),
    ]:
        sub[mask] = col


def draw_bark_trunk(d, pts_left, pts_right, c_mid, c_lit, c_dark, rng):
    poly = list(pts_left) + list(reversed(pts_right))
    d.polygon(poly, fill=c_mid)
    # Lit left bark edge (2-3 px wide)
    lit_poly = list(pts_left) + [(x + 3.2, y) for x, y in reversed(pts_left)]
    d.polygon(lit_poly, fill=c_lit)
    # Shaded right bark face (3-4 px wide)
    sh_poly = [(x - 3.6, y) for x, y in pts_right] + list(reversed(pts_right))
    d.polygon(sh_poly, fill=c_dark)
    # Vertical bark fissures
    y_min = int(min(p[1] for p in poly)) + 4
    y_max = int(max(p[1] for p in poly)) - 2
    for y in range(y_min, y_max, 5):
        lx = np.interp(y, [p[1] for p in pts_left], [p[0] for p in pts_left])
        rx = np.interp(y, [p[1] for p in pts_right], [p[0] for p in pts_right])
        if rx - lx > 5:
            fx = int(lx + (rx - lx) * rng.uniform(0.32, 0.72))
            d.rectangle([fx, y, fx + 1, min(y + 3, y_max)], fill=c_dark)


def build_banyan(rng):
    """Col 0: Grand Lingnan Banyan (岭南古榕树)."""
    img = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 68

    bark_mid = C("634a38")
    bark_lit = C("82644c")
    bark_dark = C("423024")
    bark_deep = C("2e2118")

    # Back aerial roots (榕树气根) hanging softly from side limbs
    for ax, ay0, ay1 in [(40, 62, 98), (45, 65, 92), (91, 60, 96), (96, 64, 102), (56, 68, 104)]:
        d.line([(ax, ay0), (ax + (1 if ax < cx else -1), ay1)], fill=bark_dark, width=1)

    # Primary spreading boughs (drawn before front leaf domes so they peek through canopy gaps!)
    boughs = [
        [(cx - 4, 78), (44, 58), (28, 50)],
        [(cx - 2, 72), (54, 46), (44, 34)],
        [(cx + 2, 72), (82, 48), (96, 36)],
        [(cx + 5, 78), (94, 60), (110, 52)],
    ]
    for b in boughs:
        d.line(b, fill=bark_dark, width=6)
        d.line([(x - 1, y - 1) for x, y in b], fill=bark_mid, width=3)
        d.line([(x - 1, y - 2) for x, y in b], fill=bark_lit, width=1)

    # Flared buttress trunk (板根古干)
    left_edge = [(cx - 6, 70), (cx - 6, 86), (cx - 8, 102), (cx - 14, 114), (cx - 18, ROOT_Y)]
    right_edge = [(cx + 6, 70), (cx + 7, 86), (cx + 9, 102), (cx + 15, 114), (cx + 19, ROOT_Y)]
    draw_bark_trunk(d, left_edge, right_edge, bark_mid, bark_lit, bark_dark, rng)
    # Central root ridge
    d.polygon([(cx - 2, 94), (cx + 1, 94), (cx + 4, ROOT_Y), (cx - 5, ROOT_Y)], fill=bark_deep)
    d.line([(cx - 3, 95), (cx - 5, ROOT_Y - 1)], fill=bark_lit, width=1)

    arr = np.asarray(img).copy()
    pal_back = (C("18361f"), C("214829"), C("2f6334"), C("468040"), C("5d9b4d"))
    pal_front = (C("1d3f24"), C("2b5c31"), C("41803e"), C("63a64e"), C("89c964"))

    # Back-layer shadow leaf domes
    paint_leaf_cluster(arr, 32, 56, 22, 14, pal_back, seed=1)
    paint_leaf_cluster(arr, 104, 58, 22, 14, pal_back, seed=2)
    paint_leaf_cluster(arr, 68, 63, 30, 14, pal_back, seed=3)
    paint_leaf_cluster(arr, 46, 39, 24, 15, pal_back, seed=4)
    paint_leaf_cluster(arr, 90, 41, 24, 15, pal_back, seed=5)

    # Front-layer sunlit volumetric leaf crowns
    paint_leaf_cluster(arr, 28, 50, 18, 12, pal_front, seed=6)
    paint_leaf_cluster(arr, 106, 51, 19, 12, pal_front, seed=7)
    paint_leaf_cluster(arr, 49, 48, 21, 13, pal_front, seed=8)
    paint_leaf_cluster(arr, 87, 49, 21, 13, pal_front, seed=9)
    paint_leaf_cluster(arr, 67, 29, 27, 16, pal_front, seed=10)
    paint_leaf_cluster(arr, 54, 34, 19, 12, pal_front, seed=11)

    out = pixel_outline(Image.fromarray(arr, "RGBA"), C("142619"))
    return out


def build_silk_floss(rng):
    """Col 1: Shenzhen November Blooming Pink Silk-Floss Tree (美丽异木棉)."""
    img = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 68

    bark_mid = C("756b5e")
    bark_lit = C("948879")
    bark_dark = C("524a40")

    for b in [
        [(cx - 2, 74), (44, 52), (32, 44)],
        [(cx, 68), (64, 40), (58, 28)],
        [(cx + 2, 72), (90, 50), (102, 42)],
    ]:
        d.line(b, fill=bark_dark, width=5)
        d.line([(x - 1, y - 1) for x, y in b], fill=bark_lit, width=2)

    # Characteristic slightly swollen bottle-trunk of Ceiba speciosa
    left_edge = [(cx - 4, 68), (cx - 6, 86), (cx - 7, 100), (cx - 6, 110), (cx - 10, ROOT_Y)]
    right_edge = [(cx + 4, 68), (cx + 6, 86), (cx + 7, 100), (cx + 6, 110), (cx + 10, ROOT_Y)]
    draw_bark_trunk(d, left_edge, right_edge, bark_mid, bark_lit, bark_dark, rng)

    arr = np.asarray(img).copy()
    pal_leaf = (C("1e4026"), C("2d5e34"), C("438242"), C("62a352"), C("82bf66"))
    pal_pink_back = (C("6e263d"), C("963856"), C("bf5274"), C("de7696"), C("f2a2bc"))
    pal_pink_front = (C("7d2c46"), C("ab4264"), C("d66084"), C("f08ca9"), C("ffd1df"))

    # Lush green inner foliage base
    paint_leaf_cluster(arr, 42, 56, 20, 13, pal_leaf, seed=21)
    paint_leaf_cluster(arr, 92, 57, 20, 13, pal_leaf, seed=22)
    paint_leaf_cluster(arr, 68, 58, 26, 13, pal_leaf, seed=23)

    # Billowing pink blossom clouds on top & outer boughs
    paint_leaf_cluster(arr, 34, 48, 17, 12, pal_pink_back, seed=24)
    paint_leaf_cluster(arr, 100, 49, 17, 12, pal_pink_back, seed=25)
    paint_leaf_cluster(arr, 52, 36, 21, 14, pal_pink_front, seed=26)
    paint_leaf_cluster(arr, 84, 38, 21, 14, pal_pink_front, seed=27)
    paint_leaf_cluster(arr, 68, 27, 22, 14, pal_pink_front, seed=28)
    paint_leaf_cluster(arr, 66, 47, 19, 11, pal_pink_front, seed=29)

    out = pixel_outline(Image.fromarray(arr, "RGBA"), C("261822"))
    od = ImageDraw.Draw(out)
    # A few fallen pink petals on the grass around the trunk!
    for px_x, px_y in [(cx - 18, ROOT_Y - 1), (cx - 12, ROOT_Y), (cx + 14, ROOT_Y - 1), (cx + 21, ROOT_Y)]:
        od.rectangle([px_x, px_y, px_x + 2, px_y + 1], fill=C("f08ca9"))
    return out


def build_camphor(rng):
    """Col 2: Layered Park Camphor Tree (层次香樟树)."""
    img = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 68

    bark_mid = C("594535")
    bark_lit = C("785f4a")
    bark_dark = C("3b2c21")

    for b in [
        [(cx - 2, 78), (42, 60), (30, 54)],
        [(cx, 74), (62, 46), (56, 32)],
        [(cx + 2, 76), (92, 56), (104, 50)],
    ]:
        d.line(b, fill=bark_dark, width=5)
        d.line([(x - 1, y - 1) for x, y in b], fill=bark_lit, width=2)

    left_edge = [(cx - 4, 72), (cx - 5, 92), (cx - 7, 108), (cx - 11, ROOT_Y)]
    right_edge = [(cx + 4, 72), (cx + 5, 92), (cx + 7, 108), (cx + 12, ROOT_Y)]
    draw_bark_trunk(d, left_edge, right_edge, bark_mid, bark_lit, bark_dark, rng)

    arr = np.asarray(img).copy()
    pal_shade = (C("193821"), C("25522c"), C("397339"), C("529448"), C("6fb058"))
    pal_bright = (C("1f4226"), C("2f6333"), C("498c42"), C("6db353"), C("96d66c"))

    # Three distinct airy cloud-tiers with visible branch structure between lower & upper pads
    paint_leaf_cluster(arr, 34, 58, 19, 11, pal_shade, seed=41)
    paint_leaf_cluster(arr, 100, 57, 19, 11, pal_shade, seed=42)
    paint_leaf_cluster(arr, 68, 62, 22, 10, pal_shade, seed=43)

    paint_leaf_cluster(arr, 46, 44, 21, 12, pal_bright, seed=44)
    paint_leaf_cluster(arr, 88, 45, 21, 12, pal_bright, seed=45)
    paint_leaf_cluster(arr, 66, 30, 24, 14, pal_bright, seed=46)

    out = pixel_outline(Image.fromarray(arr, "RGBA"), C("15291a"))
    return out


def draw_palm_frond(d, tx, ty, angle_rad, length, droop, cols):
    c_dark, c_mid, c_lit, c_hi = cols
    pts_spine = []
    for s in range(0, length + 1):
        f = s / float(length)
        x = tx + cos(angle_rad) * s
        y = ty + sin(angle_rad) * s * 0.62 + (f * f) * droop
        pts_spine.append((x, y))
        # Pinnate leaflets hanging down/out from the frond rib
        if s >= 3 and s % 2 == 0:
            leaf_len = (1.0 - abs(f - 0.45) * 1.35) * 8.5
            leaf_len = max(2.2, leaf_len)
            nx = -sin(angle_rad) * 0.35
            ny = abs(cos(angle_rad)) * 0.85 + 0.35
            lx = x + nx * leaf_len
            ly = y + ny * leaf_len
            lcol = c_mid if (s // 2) % 2 == 0 else c_dark
            if f < 0.65 and sin(angle_rad) < 0.1:
                lcol = c_lit if (s // 2) % 2 == 0 else c_mid
            d.line([(x, y), (lx, ly)], fill=lcol, width=2)
    # Bright sunlit upper spine rib
    for i in range(len(pts_spine) - 1):
        col = c_hi if i < len(pts_spine) * 0.55 else c_lit
        d.line([pts_spine[i], pts_spine[i + 1]], fill=col, width=2)


def build_single_palm(d, base_x, top_x, top_y, scale_frond):
    # Ringed grey-tan columnar palm trunk
    for y in range(top_y + 10, ROOT_Y + 1):
        t = (y - (top_y + 10)) / float(max(1, ROOT_Y - (top_y + 10)))
        cx = top_x + (base_x - top_x) * (t ** 1.35)
        hw = 2.4 + 2.2 * (t ** 1.6)
        ring = (y % 5 == 0)
        c_m = C("6e6659") if ring else C("877e6f")
        c_l = C("8a8172") if ring else C("a69c8b")
        c_s = C("4d473e") if ring else C("5e574c")
        d.rectangle([cx - hw, y, cx + hw, y + 1], fill=c_m)
        d.rectangle([cx - hw, y, cx - hw + 1.6, y + 1], fill=c_l)
        d.rectangle([cx + hw - 1.6, y, cx + hw, y + 1], fill=c_s)

    # Glossy green crownshaft (翠绿叶鞘)
    for y in range(top_y, top_y + 11):
        t = (y - top_y) / 10.0
        cx = top_x
        hw = 3.0 - 0.5 * t
        d.rectangle([cx - hw, y, cx + hw, y + 1], fill=C("4b8c42"))
        d.rectangle([cx - hw, y, cx - hw + 1.4, y + 1], fill=C("70b559"))
        d.rectangle([cx + hw - 1.2, y, cx + hw, y + 1], fill=C("2f612b"))

    # Coconuts / golden seed cluster at base of fronds
    for ox, oy in [(-2.5, 1.5), (2.2, 1.8), (0.0, 2.5)]:
        d.ellipse([top_x + ox - 2, top_y + oy - 2, top_x + ox + 2, top_y + oy + 2], fill=C("9c6d38"))

    shade_cols = (C("1e4726"), C("2d6332"), C("438240"), C("5ca150"))
    sun_cols = (C("29592f"), C("3f7d3d"), C("66ab50"), C("92d16b"))

    # Back drooping fronds
    for ang, ln, dr in [
        (-2.68, int(33 * scale_frond), 15 * scale_frond),
        (-0.46, int(33 * scale_frond), 15 * scale_frond),
        (-2.15, int(28 * scale_frond), 9 * scale_frond),
        (-0.98, int(28 * scale_frond), 9 * scale_frond),
    ]:
        draw_palm_frond(d, top_x, top_y, ang, ln, dr, shade_cols)

    # Front sunlit arching fronds
    for ang, ln, dr in [
        (-2.95, int(37 * scale_frond), 17 * scale_frond),
        (-0.19, int(37 * scale_frond), 17 * scale_frond),
        (-2.40, int(34 * scale_frond), 11 * scale_frond),
        (-0.74, int(34 * scale_frond), 11 * scale_frond),
        (-1.84, int(26 * scale_frond), 6 * scale_frond),
        (-1.30, int(26 * scale_frond), 6 * scale_frond),
    ]:
        draw_palm_frond(d, top_x, top_y, ang, ln, dr, sun_cols)


def build_palms():
    """Col 3: Twin Tropical King Palms (主副双株热带大王椰)."""
    img = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Companion shorter palm slightly to the right-back
    build_single_palm(d, base_x=80, top_x=88, top_y=48, scale_frond=0.76)
    # Tall primary palm curving gracefully left-upward
    build_single_palm(d, base_x=62, top_x=54, top_y=24, scale_frond=1.0)
    out = pixel_outline(img, C("172b1c"))
    return out


def main():
    rng = np.random.default_rng(20261129)
    trees = [
        build_banyan(rng),
        build_silk_floss(rng),
        build_camphor(rng),
        build_palms(),
    ]
    sheet = Image.new("RGBA", (CW * len(trees), CH), (0, 0, 0, 0))
    for i, t in enumerate(trees):
        sheet.paste(t, (i * CW, 0))
    out_dir = ROOT / "assets" / "park"
    out_dir.mkdir(parents=True, exist_ok=True)
    out_path = out_dir / "park-trees.png"
    sheet.save(out_path, optimize=True)
    print("wrote", out_path, sheet.size)


if __name__ == "__main__":
    main()

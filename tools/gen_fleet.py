"""Generate the private-car fleet for the Shenzhen street.

  assets/vehicles/fleet/sedan_blue.png          Mercedes-style 3-box sedan   (assets/car.png)
  assets/vehicles/fleet/sedan_white.png         ... repainted variants
  assets/vehicles/fleet/sedan_compact_*.png     compact sedan               (assets/city-vehicles.png)
  assets/vehicles/fleet/sport_*.png             Xiaomi SU7 sport sedan      (assets/su7-yellow.png)
  assets/vehicles/fleet/suv_*.png               Xiaomi YU7 crossover SUV    (assets/yu7-green.png)
  assets/vehicles/fleet/taxi_taxi.png           SU7 e-taxi (sky blue, roof sign drawn by city.gd)
  assets/vehicles/fleet/mpv_*.png               hand-drawn business MPV  (GL8 proportions)
  assets/vehicles/fleet/mini_*.png              hand-drawn kei EV        (MINI EV proportions)

Every PNG is pre-cropped: the source rectangle is the whole image, and the image is
drawn at 3 texture pixels per scene pixel.  scripts/vehicle_art.gd owns the matching
scene metrics (len / h / wheel placement) -- keep the numbers in sync with LATIN specs
below and with scripts/vehicle_art.gd.

Recolour pipeline (same idea as tools/gen_vehicles.py): only the body paint hue range is
replaced, wheel disks are protected so rims / calipers / tyres survive, shading is carried
by luminance relative to the body median.  Alpha is untouched.

Run from the project root:  python tools/gen_fleet.py
Optional preview sheet:      python tools/gen_fleet.py --preview
"""
import sys

sys.dont_write_bytecode = True
from math import cos, sin, pi
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "vehicles" / "fleet"
PREVIEW = ROOT / ".tools" / "veh_inspect"
TEX_SCALE = 3                       # texture px per scene px

# Scene metrics are the single source of truth shared with scripts/vehicle_art.gd:
#   len / h    : body rect size in scene px (h = len / source aspect)
#   wheel_x    : two wheel centres as a fraction of the body rect (rear, front)
#   wheel_y    : wheel centre height as a fraction of h (0 = top)
#   wheel_r    : tyre radius as a fraction of h
#   src        : (file, [x, y, w, h]) crop inside the source canvas
SOURCE_TYPES = {
    "sedan": dict(
        name="私家轿车（奔驰 C 级）",
        src=("car.png", [57, 34, 2066, 678]),
        length=88.0, h=28.9, tex=(264, 87),
        wheel_x=[0.228, 0.826], wheel_y=0.729, wheel_r=0.238,
        hue=(205, 280), sat=0.15, protect=1.10, belt=0.34,
        paints=["blue", "white", "black", "silver"],
    ),
    "sedan_compact": dict(
        name="紧凑轿车（大众朗逸）",
        src=("city-vehicles.png", [1293, 326, 864, 309]),
        length=79.0, h=28.3, tex=(237, 85),
        wheel_x=[0.206, 0.789], wheel_y=0.780, wheel_r=0.214,
        hue=(178, 244), sat=0.12, protect=1.14, belt=0.34,
        paints=["cyan", "white", "silver", "red"],
    ),
    "sport": dict(
        name="运动轿车（小米 SU7）",
        src=("su7-yellow.png", [33, 49, 2106, 654]),
        length=91.0, h=28.3, tex=(273, 85),
        wheel_x=[0.202, 0.817], wheel_y=0.740, wheel_r=0.246,
        hue=(28, 64), sat=0.15, protect=1.08, belt=0.38,
        paints=["yellow", "red", "white", "black", "silver"],
    ),
    "suv": dict(
        name="跨界 SUV（小米 YU7）",
        src=("yu7-green.png", [24, 64, 1941, 695]),
        length=88.0, h=31.5, tex=(264, 94),
        wheel_x=[0.223, 0.815], wheel_y=0.683, wheel_r=0.270,
        hue=(136, 182), sat=0.14, protect=1.06, belt=0.36,
        paints=["green", "white", "black", "silver"],
    ),
    "taxi": dict(
        name="比亚迪纯电出租车",
        src=("su7-yellow.png", [33, 49, 2106, 654]),
        length=91.0, h=28.3, tex=(273, 85),
        wheel_x=[0.202, 0.817], wheel_y=0.740, wheel_r=0.246,
        hue=(28, 64), sat=0.15, protect=1.08, belt=0.38,
        taxi_sign=True,
        paints=["taxi"],
    ),
}

# name: (base colour, highlight colour, shading contrast); "keep" leaves the source paint
PAINTS = {
    "blue": ("2A4C8C", "c9d9ee", 1.00),
    "white": ("E6E8EA", "FFFFFF", 0.55),
    "black": ("262A31", "B4BCC7", 0.95),
    "silver": ("AFB4BB", "F2F4F7", 0.80),
    "red": ("B3262E", "F09A9A", 0.95),
    "cyan": ("4FB1CF", "DFF4FB", 0.85),
    "yellow": ("EFC623", "FFF4C2", 0.85),
    "green": ("1E6B45", "9AD8B4", 0.95),
    "taxi": ("2E9FE6", "E8F6FF", 1.00),
}

HAND_TYPES = {
    "mpv": dict(
        name="商务车（别克 GL8）",
        length=94.0, h=33.0, tex=(282, 99),
        wheel_x=[0.205, 0.795], wheel_y=0.810, wheel_r=0.190,
        paints={
            "pearl": ("E8EAEC", "FFFFFF", "9AA1A8"),
            "black": ("23262B", "7E8894", "14161A"),
            "silver": ("B7BCC2", "F2F4F6", "7C8288"),
            "gold": ("C8B48C", "F4EBD8", "8D7C5E"),
        },
    ),
    "mini": dict(
        name="微型车（五菱宏光 MINI）",
        length=54.0, h=27.5, tex=(162, 82),
        wheel_x=[0.195, 0.805], wheel_y=0.805, wheel_r=0.195,
        paints={
            "pink": ("F2B8C6", "FDE3EA", "C98595"),
            "mint": ("A9D8C4", "E4F5EC", "7FA893"),
            "white": ("EDEFF1", "FFFFFF", "B9BFC6"),
            "skyblue": ("9DC6E4", "E2F1FB", "7A9FB8"),
        },
    ),
}


# ---------------------------------------------------------------------------- colour maths
def C(hex_str):
    """#rrggbb -> (r, g, b) tuple."""
    h = hex_str.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hsv(rgb):
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    return h, s, mx


def paint_mask(arr, hue_range, sat_min, spec):
    """Soft mask of body paint pixels; wheel disks are protected so rims survive."""
    h, w = arr.shape[0], arr.shape[1]
    rgb, a = arr[..., :3] / 255.0, arr[..., 3]
    hh, ss, vv = hsv(rgb)
    lo, hi_ = hue_range
    if lo < hi_:
        hue_ok = (hh > lo) & (hh < hi_)
    else:                                   # wrap-around range (e.g. 340..20)
        hue_ok = (hh > lo) | (hh < hi_)
    hue_ok &= (vv > 0.10) & (a > 0)
    yy, xx = np.mgrid[0:h, 0:w]
    cx_list = [spec["wheel_x"][0] * w, spec["wheel_x"][1] * w]
    cy = spec["wheel_y"] * h
    r = spec["wheel_r"] * h * spec["protect"]
    for cx in cx_list:
        hue_ok &= (xx - cx) ** 2 + (yy - cy) ** 2 > r ** 2
    # only genuinely saturated paint pixels, feathered near the low-sat edge
    weight = np.clip((ss - max(sat_min - 0.05, 0.02)) / 0.12, 0, 1) * hue_ok
    return weight


def recolour(arr, base, hi, contrast, weight):
    """Repaint the body: luminance below the panel median darkens the base colour,
    luminance above it blends toward the highlight colour."""
    rgb = arr[..., :3].astype(np.float64) / 255.0
    L = rgb @ np.array([0.299, 0.587, 0.114])
    core = weight >= 1
    if core.sum() < 50:
        core = weight > 0.5
    if core.sum() < 50:                     # nearly monochrome source: fine as-is
        out = np.where((weight > 0)[..., None], np.array(base) / 255.0, rgb)
        res = arr.copy()
        res[..., :3] = np.clip(np.round(out * 255), 0, 255).astype(np.uint8)
        return res
    lmed = np.percentile(L[core], 75)
    lmax = np.percentile(L[core], 99.5)
    k = L / max(lmed, 1e-6)
    base_f = np.array(base) / 255.0
    hi_f = np.array(hi) / 255.0
    dark = 1.0 - (1.0 - np.minimum(k, 1.0)) * contrast
    t = np.clip((k - 1.0) / max(lmax / max(lmed, 1e-6) - 1.0, 1e-6), 0, 1) ** 2
    new = np.where((k <= 1.0)[..., None], base_f * dark[..., None], base_f + (hi_f - base_f) * t[..., None] * 0.85)
    out = rgb * (1 - weight[..., None]) + new * weight[..., None]
    res = arr.copy()
    res[..., :3] = np.clip(np.round(out * 255), 0, 255).astype(np.uint8)
    return res


def reflection_weight(arr, spec):
    """Specular sunset reflections baked into the source bodywork (warm / violet
    streaks over the doors and fenders) do not belong to any paint: repaint them
    with the body colour instead of leaving bright patches on e.g. a black car."""
    h, w = arr.shape[0], arr.shape[1]
    rgb, a = arr[..., :3] / 255.0, arr[..., 3]
    hh, ss, vv = hsv(rgb)
    warm = ((hh > 330) | (hh < 52) | ((hh > 286) & (hh < 332))) & (ss > 0.26) & (vv > 0.15)
    yy, xx = np.mgrid[0:h, 0:w]
    # body panels only: below the greenhouse, inside the fenders, away from the lamps
    body_band = (yy > spec.get("belt", 0.44) * h) & (yy < 0.965 * h)
    body_band &= (xx > 0.10 * w) & (xx < 0.90 * w)
    cx_list = [spec["wheel_x"][0] * w, spec["wheel_x"][1] * w]
    cy = spec["wheel_y"] * h
    r = spec["wheel_r"] * h * spec["protect"]
    for cx in cx_list:
        body_band &= (xx - cx) ** 2 + (yy - cy) ** 2 > r ** 2
    return warm & body_band & (a > 0)


def pale_reflection_weight(arr, spec):
    """Pale body tint left over from the source's sunset shading (low-saturation
    blue / violet washes on the doors).  These pixels are bodywork too, so they take
    the new paint instead of leaving a coloured film on a white or black car."""
    h, w = arr.shape[0], arr.shape[1]
    rgb, a = arr[..., :3] / 255.0, arr[..., 3]
    hh, ss, vv = hsv(rgb)
    yy, xx = np.mgrid[0:h, 0:w]
    band = (yy > spec.get("belt", 0.44) * h) & (yy < 0.97 * h)
    band &= (xx > 0.10 * w) & (xx < 0.90 * w)
    cx_list = [spec["wheel_x"][0] * w, spec["wheel_x"][1] * w]
    cy = spec["wheel_y"] * h
    r = spec["wheel_r"] * h * spec["protect"]
    for cx in cx_list:
        band &= (xx - cx) ** 2 + (yy - cy) ** 2 > r ** 2
    return band & (a > 0) & (ss > 0.14) & (vv > 0.12)


def premul_resize(img_rgba, size):
    """Resize an RGBA image without dark halos (premultiplied alpha)."""
    a = np.asarray(img_rgba, np.float64)
    alpha = a[..., 3:4] / 255.0
    chans = [Image.fromarray(np.clip(a[..., i] * alpha[..., 0], 0, 255).astype(np.uint8), "L").resize(size, Image.LANCZOS)
             for i in range(3)]
    al = Image.fromarray(np.clip(alpha[..., 0] * 255, 0, 255).astype(np.uint8), "L").resize(size, Image.LANCZOS)
    af = np.asarray(al, np.float64) / 255.0
    out = np.zeros((size[1], size[0], 4), np.float64)
    for i, ch in enumerate(chans):
        out[..., i] = np.asarray(ch, np.float64) / np.maximum(af, 1e-4)
    out[..., 3] = af * 255.0
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def tex_size(spec):
    return spec["tex"]


# ---------------------------------------------------------------------------- source types
def build_source_type(kind, spec):
    path = ROOT / "assets" / spec["src"][0]
    src = np.asarray(Image.open(path).convert("RGBA"))
    x, y, w, h = spec["src"][1]
    crop = src[y:y + h, x:x + w].copy()
    weight = paint_mask(crop, spec["hue"], spec["sat"], spec)
    refl = reflection_weight(crop, spec)
    weight = np.maximum(weight, np.where(refl & (weight < 0.25), 0.92, 0.0))
    pale = pale_reflection_weight(crop, spec) & (weight < 0.70)
    weight = np.maximum(weight, np.where(pale, 0.92, 0.0))
    size = tex_size(spec)
    stats = {
        "opaque": int((crop[..., 3] > 0).sum()),
        "painted": int((weight > 0).sum()),
        "full": int((weight >= 1).sum()),
    }
    print(f"{kind:14s} crop {w}x{h} -> {size[0]}x{size[1]}  painted {100 * stats['painted'] / stats['opaque']:.1f}%")
    for colour in spec["paints"]:
        if colour == "keep":
            res = crop
        else:
            base, hi, contrast = PAINTS[colour]
            res = recolour(crop, C(base), C(hi), contrast, weight)
        img = premul_resize(Image.fromarray(res, "RGBA"), size)
        img.save(OUT / f"{kind}_{colour}.png", optimize=True)
    return stats


# ---------------------------------------------------------------------------- hand-drawn art
SS = 6          # drawing supersample inside the hand-drawn canvas


def _px(x, y, W, H):
    return (x * W, y * H)


def _mix(c0, c1, t):
    return tuple(int(round(c0[i] + (c1[i] - c0[i]) * t)) for i in range(3))


def _body_uv(y, paint, hi, shade):
    """Vertical body shading: lighter top, base in the middle, shaded rocker."""
    if y < 0.30:
        t = max(0.0, (0.30 - y) / 0.30)
        return _mix(paint, hi, 0.42 * t ** 1.3)
    if y < 0.55:
        return paint
    t = min(1.0, (y - 0.55) / 0.42)
    return _mix(paint, shade, 0.55 * t ** 1.15)


def _shade_body(img, mask_rgba, paint, hi, shade):
    """Apply the vertical body gradient only where the mask is opaque."""
    arr = np.asarray(img, np.float64)
    alpha = np.asarray(mask_rgba, np.float64)[..., 3:4] / 255.0
    H = arr.shape[0]
    rows = np.arange(H, dtype=np.float64) / max(H - 1, 1)
    col = np.zeros((H, 3), np.float64)
    for i, y in enumerate(rows):
        col[i] = _body_uv(y, paint, hi, shade)
    base = np.broadcast_to(col[:, None, :], (arr.shape[0], arr.shape[1], 3))
    out = np.zeros_like(arr)
    out[..., :3] = base
    out[..., 3] = 255.0
    over = arr.copy()
    over[..., :3] = over[..., :3] * alpha + out[..., :3] * (1 - alpha)
    return Image.fromarray(np.clip(over, 0, 255).astype(np.uint8), "RGBA")


def _soft_glass(W, H):
    """Dark glass sheet with a top-to-bottom gradient, used as fill for window shapes."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    arr = np.zeros((H, W, 4), np.float64)
    for y in range(H):
        t = y / max(H - 1, 1)
        r = 46 + 26 * (1 - t)
        g = 54 + 30 * (1 - t)
        b = 66 + 34 * (1 - t)
        arr[y, :, 0] = r
        arr[y, :, 1] = g
        arr[y, :, 2] = b
        arr[y, :, 3] = 255
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def _noise_layer(size, amount=6, seed=7):
    rng = np.random.default_rng(seed)
    arr = np.zeros((size[1], size[0], 4), np.uint8)
    n = rng.integers(0, amount, size=(size[1], size[0]))
    arr[..., 0] = n
    arr[..., 1] = n
    arr[..., 2] = n
    arr[..., 3] = 255
    return Image.fromarray(arr, "RGBA")


def _wheel(d, cx, cy, r, tyre=(30, 33, 38), rim=(132, 140, 150), spokes=5):
    """Baked wheel, drawn at the same place the rotating overlay will cover it."""
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(0, 0, 0, 255))
    d.ellipse([cx - r * 0.985, cy - r * 0.985, cx + r * 0.985, cy + r * 0.985], fill=tyre + (255,))
    d.ellipse([cx - r * 0.72, cy - r * 0.72, cx + r * 0.72, cy + r * 0.72], fill=(46, 51, 58, 255))
    d.ellipse([cx - r * 0.58, cy - r * 0.58, cx + r * 0.58, cy + r * 0.58], fill=rim + (255,))
    d.arc([cx - r * 0.575, cy - r * 0.575, cx + r * 0.575, cy + r * 0.575], 200, 345, fill=(196, 204, 214, 235),
          width=max(2, int(r * 0.08)))
    step = 2 * pi / spokes
    for k in range(spokes):
        a = k * step - 0.35
        x0, y0 = cx + cos(a) * r * 0.15, cy + sin(a) * r * 0.15
        x1, y1 = cx + cos(a) * r * 0.60, cy + sin(a) * r * 0.60
        d.line([(x0, y0), (x1, y1)], fill=(42, 47, 54, 255), width=max(2, int(r * 0.15)))
        d.line([(x0, y0 - max(1, r * 0.045)), (x1, y1 - max(1, r * 0.045))], fill=(174, 182, 192, 210),
               width=max(1, int(r * 0.045)))
    d.ellipse([cx - r * 0.17, cy - r * 0.17, cx + r * 0.17, cy + r * 0.17], fill=(168, 176, 186, 255))
    d.ellipse([cx - r * 0.09, cy - r * 0.09, cx + r * 0.09, cy + r * 0.09], fill=(92, 100, 110, 255))
    d.arc([cx - r * 0.985, cy - r * 0.985, cx + r * 0.985, cy + r * 0.985], 200, 340, fill=(84, 90, 98, 255),
          width=max(2, int(r * 0.10)))


def draw_mpv(paint_hex, hi_hex, shade_hex):
    """One 6x-resolution business MPV (GL8 proportions, facing right)."""
    spec = HAND_TYPES["mpv"]
    W, H = int(spec["length"] * SS), int(spec["h"] * SS)
    paint, hi, shade = C(paint_hex), C(hi_hex), C(shade_hex)
    glass = _soft_glass(W, H)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    # ---- silhouette (x: 0 rear -> 1 front, y: 0 roof -> 1 ground)
    sil = [
        (0.030, 0.965), (0.024, 0.905), (0.022, 0.780), (0.024, 0.600), (0.028, 0.470),
        (0.040, 0.330), (0.058, 0.190), (0.082, 0.108), (0.120, 0.072), (0.185, 0.055),
        (0.300, 0.046), (0.470, 0.042), (0.610, 0.044), (0.700, 0.050), (0.762, 0.066),
        (0.805, 0.128), (0.842, 0.228), (0.872, 0.330), (0.900, 0.398), (0.928, 0.442),
        (0.955, 0.478), (0.978, 0.510), (0.992, 0.560), (0.999, 0.640), (1.000, 0.800),
        (0.994, 0.885), (0.980, 0.938), (0.955, 0.975), (0.918, 0.992), (0.060, 0.995),
    ]
    poly = [_px(x, y, W, H) for x, y in sil]
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    body = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(body).polygon(poly, fill=paint + (255,))
    body = _shade_body(body, body, paint, hi, shade)
    img = Image.composite(body, img, mask)
    d = ImageDraw.Draw(img)

    def clip_poly(pts, fill):
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(layer).polygon([_px(x, y, W, H) for x, y in pts], fill=fill)
        return Image.composite(layer, Image.new("RGBA", (W, H), (0, 0, 0, 0)), mask)

    # ---- rocker / lower body shade + wheel-arch shadows
    banner = clip_poly([(0.03, 0.905), (0.97, 0.905), (0.97, 1.0), (0.03, 1.0)], (24, 27, 31, 190))
    img = Image.alpha_composite(img, banner)
    d = ImageDraw.Draw(img)
    for fx in spec["wheel_x"]:
        cx, cy = fx * W, spec["wheel_y"] * H
        r = spec["wheel_r"] * H * 1.24
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(26, 29, 33, 255))
        d.arc([cx - r * 0.99, cy - r * 0.99, cx + r * 0.99, cy + r * 0.99], 195, 345, fill=(0, 0, 0, 90),
              width=max(2, int(r * 0.10)))

    # ---- windows: dark glass band with blacked-out pillars
    win = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wd = ImageDraw.Draw(win)
    belt = 0.372
    rear_q = [(0.088, 0.150), (0.196, 0.108), (0.196, belt), (0.070, belt)]
    sliding = [(0.218, 0.104), (0.500, 0.082), (0.500, belt), (0.218, belt)]
    front = [(0.522, 0.082), (0.688, 0.092), (0.706, belt), (0.522, belt)]
    winds = [(0.716, 0.100), (0.772, 0.140), (0.858, 0.386), (0.798, 0.368), (0.712, 0.180)]
    for pts in (rear_q, sliding, front, winds):
        wd.polygon([_px(x, y, W, H) for x, y in pts], fill=(255, 255, 255, 255))
    glass_layer = Image.composite(glass, Image.new("RGBA", (W, H), (0, 0, 0, 0)), win)
    img = Image.alpha_composite(img, glass_layer)
    # glass reflections
    gl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    gd.polygon([_px(0.262, 0.105, W, H), _px(0.340, 0.098, W, H), _px(0.300, belt - 0.01, W, H),
                _px(0.238, belt - 0.01, W, H)], fill=(150, 178, 198, 46))
    gd.polygon([_px(0.540, 0.088, W, H), _px(0.606, 0.090, W, H), _px(0.580, belt - 0.01, W, H),
                _px(0.520, belt - 0.01, W, H)], fill=(150, 178, 198, 34))
    gd.polygon([_px(0.742, 0.106, W, H), _px(0.776, 0.140, W, H), _px(0.828, 0.352, W, H),
                _px(0.792, 0.352, W, H)], fill=(160, 186, 206, 44))
    img = Image.alpha_composite(img, gl.filter(ImageFilter.GaussianBlur(W * 0.004)))
    d = ImageDraw.Draw(img)
    # pillars
    pw = max(3, int(W * 0.011))
    for x0, x1 in ((0.196, 0.218), (0.500, 0.522)):
        d.rectangle([x0 * W, 0.062 * H, x1 * W, belt * H], fill=(20, 23, 28, 255))
    d.line([(0.700 * W, 0.092 * H), (0.716 * W, belt * H)], fill=(20, 23, 28, 255), width=pw)
    # chrome beltline
    d.rectangle([0.062 * W, belt * H, 0.885 * W, belt * H + max(2, H * 0.010)], fill=(214, 220, 226, 255))
    img = Image.alpha_composite(img, clip_poly([(0.06, belt + 0.006), (0.885, belt + 0.006),
                                                 (0.885, belt + 0.030), (0.06, belt + 0.030)], (10, 12, 15, 70)))
    d = ImageDraw.Draw(img)

    # ---- wheels (baked at the overlay position)
    for fx in spec["wheel_x"]:
        _wheel(d, fx * W, spec["wheel_y"] * H, spec["wheel_r"] * H)

    # ---- body panel details
    seam = (150, 158, 166, 120)
    for x in (0.218, 0.500, 0.700):
        d.line([(x * W, belt * H), (x * W, 0.885 * H)], fill=seam, width=max(2, int(W * 0.0035)))
    # sliding-door rail + handles
    d.line([(0.140 * W, 0.408 * H), (0.470 * W, 0.408 * H)], fill=(70, 76, 82, 150), width=max(2, int(H * 0.010)))
    for hx in (0.285, 0.575, 0.655):
        d.rounded_rectangle([(hx - 0.020) * W, 0.432 * H, (hx + 0.020) * W, 0.452 * H],
                            radius=H * 0.006, fill=(118, 124, 130, 235))
    # shoulder crease + lower door crease
    d.line([(0.05 * W, 0.455 * H), (0.94 * W, 0.478 * H)], fill=(255, 255, 255, 46), width=max(2, int(H * 0.014)))
    d.line([(0.06 * W, 0.860 * H), (0.95 * W, 0.860 * H)], fill=(0, 0, 0, 60), width=max(2, int(H * 0.012)))
    # mirror
    d.polygon([_px(0.728, 0.392, W, H), _px(0.776, 0.384, W, H), _px(0.766, 0.436, W, H),
               _px(0.732, 0.436, W, H)], fill=(28, 31, 36, 255))
    d.polygon([_px(0.744, 0.398, W, H), _px(0.768, 0.394, W, H), _px(0.762, 0.424, W, H),
               _px(0.746, 0.426, W, H)], fill=(96, 116, 132, 200))
    # headlight + grille + bumper intake
    d.polygon([_px(0.948, 0.505, W, H), _px(0.996, 0.538, W, H), _px(0.997, 0.602, W, H),
               _px(0.936, 0.580, W, H), _px(0.926, 0.535, W, H)], fill=(246, 249, 252, 255))
    d.polygon([_px(0.956, 0.515, W, H), _px(0.991, 0.541, W, H), _px(0.992, 0.562, W, H),
               _px(0.948, 0.531, W, H)], fill=(255, 255, 255, 235))
    d.line([(0.906 * W, 0.522 * H), (0.945 * W, 0.522 * H)], fill=(255, 246, 214, 220), width=max(2, int(H * 0.009)))
    d.rectangle([0.930 * W, 0.600 * H, 0.998 * W, 0.680 * H], fill=(24, 27, 32, 255))
    for gx in (0.945, 0.968, 0.990):
        d.line([(gx * W, 0.608 * H), (gx * W, 0.672 * H)], fill=(150, 156, 162, 150), width=max(2, int(W * 0.002)))
    d.rectangle([0.935 * W, 0.712 * H, 0.998 * W, 0.772 * H], fill=(18, 21, 25, 255))
    d.rectangle([0.945 * W, 0.842 * H, 0.996 * W, 0.878 * H], fill=(210, 196, 140, 255))
    d.rectangle([0.948 * W, 0.846 * H, 0.990 * W, 0.866 * H], fill=(70, 80, 92, 255))
    # taillight (vertical GL8-style) + rear bumper details
    d.rounded_rectangle([0.020 * W, 0.330 * H, 0.052 * W, 0.560 * H], radius=W * 0.006, fill=(196, 38, 34, 255))
    d.rounded_rectangle([0.026 * W, 0.352 * H, 0.044 * W, 0.528 * H], radius=W * 0.004, fill=(240, 96, 84, 255))
    d.rectangle([0.018 * W, 0.640 * H, 0.060 * W, 0.690 * H], fill=(120, 44, 40, 220))
    d.rectangle([0.030 * W, 0.800 * H, 0.088 * W, 0.835 * H], fill=(30, 34, 39, 255))
    # roof highlight + antenna
    d.line([(0.10 * W, 0.072 * H), (0.70 * W, 0.058 * H)], fill=(255, 255, 255, 70), width=max(2, int(H * 0.016)))
    d.rectangle([0.128 * W, 0.010 * H, 0.148 * W, 0.058 * H], fill=(40, 44, 50, 255))
    # silhouette outline
    edge = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(edge).polygon(poly, outline=(14, 16, 20, 255), width=max(2, W // 320))
    img = Image.alpha_composite(img, edge)
    # trim every detail back to the silhouette (lamps / trim may overhang the outline)
    img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", (W, H), 0), mask))
    return img


def draw_mini(paint_hex, hi_hex, shade_hex):
    """One 6x-resolution kei EV (MINI EV proportions, facing right)."""
    spec = HAND_TYPES["mini"]
    W, H = int(spec["length"] * SS), int(spec["h"] * SS)
    paint, hi, shade = C(paint_hex), C(hi_hex), C(shade_hex)
    glass = _soft_glass(W, H)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sil = [
        (0.048, 0.965), (0.040, 0.900), (0.038, 0.640), (0.044, 0.300), (0.058, 0.190),
        (0.085, 0.110), (0.135, 0.070), (0.220, 0.055), (0.420, 0.048), (0.600, 0.050),
        (0.700, 0.062), (0.760, 0.095), (0.812, 0.180), (0.855, 0.290), (0.880, 0.372),
        (0.905, 0.412), (0.940, 0.452), (0.968, 0.492), (0.986, 0.545), (0.997, 0.650),
        (0.999, 0.800), (0.993, 0.885), (0.978, 0.940), (0.950, 0.978), (0.912, 0.993),
        (0.080, 0.995),
    ]
    poly = [_px(x, y, W, H) for x, y in sil]
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    body = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(body).polygon(poly, fill=paint + (255,))
    body = _shade_body(body, body, paint, hi, shade)
    img = Image.composite(body, img, mask)

    def clip_poly(pts, fill):
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(layer).polygon([_px(x, y, W, H) for x, y in pts], fill=fill)
        return Image.composite(layer, Image.new("RGBA", (W, H), (0, 0, 0, 0)), mask)

    img = Image.alpha_composite(img, clip_poly([(0.03, 0.905), (0.97, 0.905), (0.97, 1.0), (0.03, 1.0)],
                                               (26, 29, 33, 175)))
    d = ImageDraw.Draw(img)
    for fx in spec["wheel_x"]:
        cx, cy = fx * W, spec["wheel_y"] * H
        r = spec["wheel_r"] * H * 1.20
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(27, 30, 34, 255))

    # windows: tall glasshouse, black A/B/C pillars
    belt = 0.425
    win = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wd = ImageDraw.Draw(win)
    door_win = [(0.120, 0.155), (0.395, 0.105), (0.395, belt), (0.112, belt)]
    rear_win = [(0.070, 0.300), (0.104, 0.170), (0.104, belt), (0.060, belt)]
    wind = [(0.432, 0.100), (0.612, 0.096), (0.712, belt), (0.420, belt)]
    for pts in (rear_win, door_win, wind):
        wd.polygon([_px(x, y, W, H) for x, y in pts], fill=(255, 255, 255, 255))
    img = Image.alpha_composite(img, Image.composite(glass, Image.new("RGBA", (W, H), (0, 0, 0, 0)), win))
    gl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    gd.polygon([_px(0.160, 0.150, W, H), _px(0.250, 0.132, W, H), _px(0.214, belt - 0.008, W, H),
                _px(0.146, belt - 0.008, W, H)], fill=(152, 180, 200, 52))
    gd.polygon([_px(0.470, 0.108, W, H), _px(0.540, 0.106, W, H), _px(0.560, belt - 0.008, W, H),
                _px(0.452, belt - 0.008, W, H)], fill=(152, 180, 200, 38))
    img = Image.alpha_composite(img, gl.filter(ImageFilter.GaussianBlur(W * 0.004)))
    d = ImageDraw.Draw(img)
    pw = max(3, int(W * 0.016))
    for x0, x1 in ((0.395, 0.420), (0.096, 0.124)):
        d.rectangle([x0 * W, 0.075 * H, x1 * W, belt * H], fill=(20, 23, 28, 255))
    d.line([(0.712 * W, 0.085 * H), (0.726 * W, belt * H)], fill=(20, 23, 28, 255), width=pw)
    # body-colour A-pillar edge / roof band stays body colour (MINI EV look)
    d.rectangle([0.055 * W, belt * H, 0.900 * W, belt * H + max(2, H * 0.012)], fill=(228, 232, 236, 220))

    for fx in spec["wheel_x"]:
        _wheel(d, fx * W, spec["wheel_y"] * H, spec["wheel_r"] * H, rim=(126, 134, 144))

    # panel / detail work
    seam = (148, 156, 164, 120)
    d.line([(0.398 * W, belt * H), (0.398 * W, 0.882 * H)], fill=seam, width=max(2, int(W * 0.005)))
    d.line([(0.712 * W, belt * H), (0.712 * W, 0.862 * H)], fill=seam, width=max(2, int(W * 0.005)))
    d.rounded_rectangle([0.300 * W, 0.470 * H, 0.352 * W, 0.500 * H], radius=H * 0.008, fill=(120, 126, 132, 235))
    # black door mirror
    d.polygon([_px(0.700, 0.440, W, H), _px(0.742, 0.432, W, H), _px(0.736, 0.486, W, H),
               _px(0.704, 0.486, W, H)], fill=(26, 29, 34, 255))
    # headlight (rectangular), grille, bumpers
    d.rounded_rectangle([0.950 * W, 0.512 * H, 0.997 * W, 0.592 * H], radius=W * 0.012, fill=(248, 250, 252, 255))
    d.rounded_rectangle([0.958 * W, 0.524 * H, 0.992 * W, 0.556 * H], radius=W * 0.007, fill=(255, 255, 255, 235))
    d.rounded_rectangle([0.952 * W, 0.598 * H, 0.998 * W, 0.648 * H], radius=W * 0.008, fill=(64, 70, 78, 255))
    d.line([(0.960 * W, 0.614 * H), (0.992 * W, 0.614 * H)], fill=(150, 156, 164, 200), width=max(1, int(H * 0.010)))
    d.line([(0.960 * W, 0.628 * H), (0.992 * W, 0.628 * H)], fill=(150, 156, 164, 200), width=max(1, int(H * 0.010)))
    d.rectangle([0.936 * W, 0.716 * H, 0.994 * W, 0.782 * H], fill=(20, 23, 27, 255))
    d.rectangle([0.040 * W, 0.330 * H, 0.078 * W, 0.560 * H], fill=(196, 42, 38, 255))
    d.rectangle([0.048 * W, 0.352 * H, 0.070 * W, 0.528 * H], fill=(240, 100, 88, 255))
    d.rectangle([0.024 * W, 0.700 * H, 0.058 * W, 0.775 * H], fill=(24, 27, 31, 255))
    # roof highlight + tiny roof antenna
    d.line([(0.140 * W, 0.078 * H), (0.690 * W, 0.066 * H)], fill=(255, 255, 255, 80), width=max(2, int(H * 0.020)))
    d.rectangle([0.100 * W, 0.020 * H, 0.118 * W, 0.062 * H], fill=(40, 44, 50, 255))
    edge = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(edge).polygon(poly, outline=(14, 16, 20, 255), width=max(2, W // 300))
    img = Image.alpha_composite(img, edge)
    img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", (W, H), 0), mask))
    return img


def build_hand_type(kind, spec):
    fn = draw_mpv if kind == "mpv" else draw_mini
    size = tex_size(spec)
    for colour, (paint, hi, shade) in spec["paints"].items():
        big = fn(paint, hi, shade)
        img = premul_resize(big, size)
        img.save(OUT / f"{kind}_{colour}.png", optimize=True)
    print(f"{kind:14s} hand-drawn -> {size[0]}x{size[1]}  paints={list(spec['paints'])}")


# ---------------------------------------------------------------------------- preview sheet
LANE_BG = (58, 62, 70)
SCENE_SCALE = 5


def build_preview():
    try:
        PREVIEW.mkdir(parents=True, exist_ok=True)
        out = ROOT / "assets" / "vehicles" / "fleet"
        rows = 0
        for kind in list(SOURCE_TYPES) + list(HAND_TYPES):
            spec = SOURCE_TYPES.get(kind) or HAND_TYPES.get(kind)
            rows += len(spec["paints"]) if kind not in SOURCE_TYPES else len(spec["paints"])
        sheet = Image.new("RGBA", (1700, 40 + 150 * len(list(SOURCE_TYPES) + list(HAND_TYPES)) * 2), LANE_BG + (255,))
        y = 12
        for kind in list(SOURCE_TYPES) + list(HAND_TYPES):
            spec = SOURCE_TYPES.get(kind) or HAND_TYPES.get(kind)
            colours = list(spec["paints"].keys()) if kind in HAND_TYPES else spec["paints"]
            strip = Image.new("RGBA", (1700, 132), LANE_BG + (255,))
            x = 12
            for colour in colours:
                path = out / f"{kind}_{colour}.png"
                tex = Image.open(path).convert("RGBA")
                scene = premul_resize(tex, (round(spec["length"]), round(spec["h"])))
                big = scene.resize((scene.width * SCENE_SCALE, scene.height * SCENE_SCALE), Image.NEAREST)
                strip.alpha_composite(big, (x, 12 + (132 - 24 - big.height) // 2))
                x += big.width + 24
            sheet.alpha_composite(strip, (0, y))
            y += 136
        sheet.convert("RGB").save(PREVIEW / "fleet_preview.png")
        print(f"preview -> {PREVIEW / 'fleet_preview.png'}")
    except Exception as exc:  # preview is optional convenience only
        print("preview skipped:", exc)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    print(f"fleet -> {OUT}")
    total = 0
    for kind, spec in SOURCE_TYPES.items():
        build_source_type(kind, spec)
        total += len(spec["paints"])
    for kind, spec in HAND_TYPES.items():
        build_hand_type(kind, spec)
        total += len(spec["paints"])
    print(f"{total} textures written")
    if "--preview" in sys.argv:
        build_preview()


if __name__ == "__main__":
    main()

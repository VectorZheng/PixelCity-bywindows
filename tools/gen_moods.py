"""Generate crisp 3x pixel-art overhead expression bubbles (assets/people-real/mood-bubbles.png).

Replaces the rough flat-rectangle mood boxes with detailed, rounded pixel-art
thought/speech bubbles containing 3D-shaded pixel expressions, rosy cheeks,
specular eye catchlights, and animated themed micro-icons (heart, music note,
sparkles, coffee steam, zZ, transit badge, crystal raindrop).

Layout: 8 columns (moods) x 2 rows (animation frames), cell 48 x 52 px:
  Col 0: 开心 (Happy + twinkling 4-point star)
  Col 1: 你好 (Friendly wink/smile + bobbing ruby heart)
  Col 2: 悠闲 (Serene arch eyes + swaying emerald eighth-note)
  Col 3: 期待 (Starry bright eyes + twin golden sparkles)
  Col 4: 放松 (Warm content smile + steaming mini cup)
  Col 5: 休息 (Peaceful sleepy face + floating pastel zZ)
  Col 6: 乘车 / 出站 (Brisk commuter expression + metro arrow badge)
  Col 7: 下雨 / 避雨 (Cute worried face + glossy 3D raindrop)

Run from project root:  python3 tools/gen_moods.py
"""
import sys
sys.dont_write_bytecode = True
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
CW, CH = 48, 52


def C(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def put(arr, x, y, col):
    if 0 <= x < arr.shape[1] and 0 <= y < arr.shape[0]:
        arr[y, x] = col


def rect(arr, x0, y0, w, h, col):
    x1, y1 = max(0, int(x0 + w)), max(0, int(y0 + h))
    x0, y0 = max(0, int(x0)), max(0, int(y0))
    arr[y0:y1, x0:x1] = col


def draw_bubble_frame(arr):
    """Rounded pixel-art speech bubble with drop shadow, warm bevel & pointed tail."""
    border = C("3e3546")
    fill = C("fffaf0")
    hi = C("ffffff")
    bevel = C("efe3cf")
    shadow = C("161a28", 72)

    # Rounded bubble body: x in [5..42], y in [4..40] (38 x 37)
    def in_round_box(x, y, x0, y0, x1, y1, r):
        if x < x0 or x > x1 or y < y0 or y > y1:
            return False
        cx = x0 + r if x < x0 + r else (x1 - r if x > x1 - r else x)
        cy = y0 + r if y < y0 + r else (y1 - r if y > y1 - r else y)
        return (x - cx) ** 2 + (y - cy) ** 2 <= (r + 0.35) ** 2

    # Soft drop shadow offset (+1, +2)
    for y in range(6, 45):
        for x in range(6, 45):
            if in_round_box(x - 1, y - 2, 5, 4, 42, 40, 7):
                put(arr, x, y, shadow)
    for ty in range(41, 48):
        hw = max(0, 5 - (ty - 41))
        for tx in range(24 - hw + 1, 24 + hw + 2):
            put(arr, tx, ty + 1, shadow)

    # Outer border
    for y in range(3, 42):
        for x in range(4, 44):
            if in_round_box(x, y, 4, 3, 43, 41, 8):
                put(arr, x, y, border)

    # Inner cream fill + top white highlight + bottom warm bevel
    for y in range(5, 40):
        for x in range(6, 42):
            if in_round_box(x, y, 6, 5, 41, 39, 6):
                col = hi if y <= 7 else (bevel if y >= 37 else fill)
                put(arr, x, y, col)

    # Cute pointed speech tail centered at x=24, y=40..46
    for dy in range(0, 7):
        y = 40 + dy
        hw = max(0, 5 - dy)
        for x in range(24 - hw - 1, 24 + hw + 2):
            if abs(x - 24) >= hw:
                put(arr, x, y, border)
            else:
                put(arr, x, y, bevel if dy >= 4 else fill)
    put(arr, 24, 47, border)


def draw_face_disc(arr, cx=22, cy=23, r=11):
    """3D shaded golden-peach emoji disc with crisp dark-amber rim & specular shine."""
    rim = C("8a5328")
    base = C("ffd45e")
    lit = C("ffe588")
    spec = C("fff6c8")
    shade = C("f2b63d")
    blush = C("f58288")

    for y in range(cy - r - 1, cy + r + 2):
        for x in range(cx - r - 1, cx + r + 2):
            d2 = (x - cx) ** 2 + (y - cy) ** 2
            if d2 <= (r + 0.45) ** 2:
                if d2 >= (r - 0.75) ** 2:
                    put(arr, x, y, rim)
                else:
                    nx = (x - cx) / float(r)
                    ny = (y - cy) / float(r)
                    l = -nx * 0.45 - ny * 0.65
                    col = spec if (l > 0.62 and d2 > (r * 0.35) ** 2) else (lit if l > 0.22 else (shade if l < -0.28 else base))
                    put(arr, x, y, col)

    # Soft rosy pixel cheeks (unless overridden)
    for bx in (cx - 7, cx + 6):
        rect(arr, bx - 1, cy + 2, 3, 2, blush)


def draw_arch_eye(arr, ex, ey):
    ink = C("4a2c2a")
    for dx, dy in [(-2, 1), (-1, 0), (0, -1), (1, 0), (2, 1)]:
        put(arr, ex + dx, ey + dy, ink)
        if dy == -1:
            put(arr, ex + dx, ey + dy + 1, ink)


def draw_sparkle_eye(arr, ex, ey, big=False):
    ink = C("3e2424")
    hi = C("ffffff")
    h = 4 if big else 3
    rect(arr, ex - 1, ey - 1, 3, h, ink)
    put(arr, ex - 1, ey - 1, hi)
    if big:
        put(arr, ex + 1, ey + 1, C("ffd97d"))


def draw_open_smile(arr, cx, cy):
    ink = C("4a2c2a")
    mouth = C("d95b66")
    tongue = C("f58c94")
    for dx in range(-4, 5):
        put(arr, cx + dx, cy + 3, ink)
    for y_off, hw in [(4, 4), (5, 3), (6, 2)]:
        for dx in range(-hw, hw + 1):
            if abs(dx) == hw:
                put(arr, cx + dx, cy + y_off, ink)
            else:
                put(arr, cx + dx, cy + y_off, tongue if y_off >= 5 else mouth)
    for dx in range(-2, 3):
        put(arr, cx + dx, cy + 7, ink)


def draw_soft_smile(arr, cx, cy):
    ink = C("4a2c2a")
    for dx, dy in [(-3, 3), (-2, 4), (-1, 5), (0, 5), (1, 5), (2, 4), (3, 3)]:
        put(arr, cx + dx, cy + dy, ink)


def draw_star(arr, sx, sy, big, col_main, col_core):
    put(arr, sx, sy, col_core)
    arm = 3 if big else 2
    for d in range(1, arm + 1):
        for dx, dy in [(-d, 0), (d, 0), (0, -d), (0, d)]:
            put(arr, sx + dx, sy + dy, col_main)
    if big:
        for dx, dy in [(-1, -1), (1, -1), (-1, 1), (1, 1)]:
            put(arr, sx + dx, sy + dy, col_core)


def draw_heart(arr, hx, hy):
    outline = C("8c2238")
    red = C("eb4b68")
    hi = C("ffa6b8")
    pattern = [
        " .##.##. ",
        ".#######.",
        "#########",
        "#########",
        ".#######.",
        " .#####. ",
        "  .###.  ",
        "   .#.   ",
    ]
    h_map = [[0] * 9 for _ in range(8)]
    for r, row in enumerate(pattern):
        for c, ch in enumerate(row):
            if ch == "#":
                h_map[r][c] = 1
    for r in range(8):
        for c in range(9):
            if h_map[r][c]:
                edge = any(
                    not (0 <= r + dr < 8 and 0 <= c + dc < 9 and h_map[r + dr][c + dc])
                    for dr, dc in [(-1, 0), (1, 0), (0, -1), (0, 1)]
                )
                put(arr, hx - 4 + c, hy - 4 + r, outline if edge else red)
    put(arr, hx - 2, hy - 2, hi)
    put(arr, hx - 1, hy - 2, hi)


def draw_music_note(arr, nx, ny):
    col = C("287d56")
    dark = C("194f36")
    # Note head + stem + flag
    rect(arr, nx - 2, ny + 3, 4, 3, col)
    put(arr, nx - 2, ny + 3, C("6fd4a0"))
    rect(arr, nx + 1, ny - 4, 2, 8, dark)
    for i, dy in enumerate([0, 1, 2]):
        put(arr, nx + 3 + i // 2, ny - 3 + dy, col)


def draw_raindrop(arr, rx, ry):
    edge = C("245885")
    body = C("5cb3eb")
    hi = C("d8f3ff")
    widths = [0, 1, 1, 2, 3, 3, 4, 4, 3, 2]
    for dy, hw in enumerate(widths):
        y = ry - 4 + dy
        for dx in range(-hw, hw + 1):
            is_edge = abs(dx) == hw or dy == 0 or dy == len(widths) - 1
            put(arr, rx + dx, y, edge if is_edge else body)
    put(arr, rx - 1, ry + 1, hi)
    put(arr, rx - 1, ry + 2, hi)


def render_cell(col_idx, frame):
    arr = np.zeros((CH, CW, 4), np.uint8)
    draw_bubble_frame(arr)
    cx, cy = 21, 23

    if col_idx == 0:
        # 开心: Happy ^ ^ arch eyes + open rosy smile + twinkling golden star
        draw_face_disc(arr, cx, cy, 11)
        draw_arch_eye(arr, cx - 4, cy - 2)
        draw_arch_eye(arr, cx + 4, cy - 2)
        draw_open_smile(arr, cx, cy)
        draw_star(arr, 36, 11 - frame, frame == 0, C("f59e2d"), C("fff3b0"))

    elif col_idx == 1:
        # 你好: Friendly greeting + winking eye on frame 1 + floating ruby heart
        draw_face_disc(arr, cx - 1, cy + 1, 10)
        draw_sparkle_eye(arr, cx - 5, cy - 1, False)
        if frame == 0:
            draw_sparkle_eye(arr, cx + 3, cy - 1, False)
        else:
            draw_arch_eye(arr, cx + 3, cy)
        draw_open_smile(arr, cx - 1, cy)
        draw_heart(arr, 36, 13 - frame * 2)

    elif col_idx == 2:
        # 悠闲: Serene closed eyes + soft smile + swaying emerald music note
        draw_face_disc(arr, cx - 1, cy + 1, 10)
        ink = C("4a2c2a")
        for ex in (cx - 5, cx + 3):
            for dx, dy in [(-2, -1), (-1, 0), (0, 0), (1, 0), (2, -1)]:
                put(arr, ex + dx, cy + dy, ink)
        draw_soft_smile(arr, cx - 1, cy)
        draw_music_note(arr, 36, 13 - frame)

    elif col_idx == 3:
        # 期待: Big starry eyes + eager smile + twin sparkles
        draw_face_disc(arr, cx, cy, 11)
        draw_sparkle_eye(arr, cx - 4, cy - 2, True)
        draw_sparkle_eye(arr, cx + 4, cy - 2, True)
        draw_soft_smile(arr, cx, cy)
        draw_star(arr, 36, 11, frame == 1, C("f5a623"), C("fff8c4"))
        draw_star(arr, 11, 12, frame == 0, C("f5a623"), C("fff8c4"))

    elif col_idx == 4:
        # 放松: Warm relaxed smile + cute steaming cup
        draw_face_disc(arr, cx - 2, cy + 1, 10)
        draw_arch_eye(arr, cx - 6, cy - 1)
        draw_arch_eye(arr, cx + 2, cy - 1)
        draw_soft_smile(arr, cx - 2, cy)
        # Mini porcelain cup at bottom-right of bubble
        rect(arr, 32, 23, 7, 6, C("5a463c"))
        rect(arr, 33, 24, 5, 4, C("f5f7f8"))
        rect(arr, 33, 24, 5, 1, C("8ab87a"))
        put(arr, 39, 25, C("5a463c"))
        put(arr, 39, 26, C("5a463c"))
        # Rising steam pixel curl
        put(arr, 35 + frame, 20 - frame, C("9fb8c4"))
        put(arr, 36 - frame, 17 - frame, C("b8cdd6"))

    elif col_idx == 5:
        # 休息: Peaceful sleepy eyes + tiny pastel zZ
        draw_face_disc(arr, cx - 1, cy + 1, 10)
        ink = C("4a2c2a")
        for ex in (cx - 5, cx + 3):
            for dx, dy in [(-2, 0), (-1, 1), (0, 1), (1, 1), (2, 0)]:
                put(arr, ex + dx, cy + dy - 1, ink)
        rect(arr, cx - 2, cy + 4, 3, 2, C("d96b74"))
        # Pixel 'z' and 'Z' in indigo-blue
        zcol = C("4b6cb7")
        zx, zy = 33, 14 - frame
        for dx in range(5):
            put(arr, zx + dx, zy, zcol)
            put(arr, zx + dx, zy + 4, zcol)
            put(arr, zx + (4 - dx), zy + dx, zcol)

    elif col_idx == 6:
        # 乘车 / 出站: Brisk focused commuter + cyan metro badge
        draw_face_disc(arr, cx - 1, cy + 1, 10)
        draw_sparkle_eye(arr, cx - 5, cy - 1, False)
        draw_sparkle_eye(arr, cx + 3, cy - 1, False)
        draw_soft_smile(arr, cx - 1, cy)
        # Mini cyan transit pill badge
        rect(arr, 31, 10 - frame, 9, 7, C("0088c2"))
        rect(arr, 32, 11 - frame, 7, 3, C("e8f8ff"))
        put(arr, 33, 15 - frame, C("ffd25a"))
        put(arr, 37, 15 - frame, C("ffd25a"))

    else:
        # 下雨 / 避雨: Cute troubled brows + wavy mouth + glossy 3D crystal raindrop
        draw_face_disc(arr, cx - 1, cy + 1, 10)
        # Replace pink cheeks with cool pale tint
        for bx in (cx - 8, cx + 5):
            rect(arr, bx - 1, cy + 3, 3, 2, C("f2c252"))
        ink = C("4a2c2a")
        # Worried eyebrows
        put(arr, cx - 7, cy - 3, ink); put(arr, cx - 6, cy - 4, ink); put(arr, cx - 5, cy - 4, ink)
        put(arr, cx + 5, cy - 3, ink); put(arr, cx + 4, cy - 4, ink); put(arr, cx + 3, cy - 4, ink)
        draw_sparkle_eye(arr, cx - 5, cy - 1, False)
        draw_sparkle_eye(arr, cx + 3, cy - 1, False)
        # Cute wavy troubled mouth
        for dx, dy in [(-3, 5), (-2, 4), (-1, 4), (0, 5), (1, 4), (2, 5)]:
            put(arr, cx - 1 + dx, cy + dy, ink)
        draw_raindrop(arr, 36, 13 + frame)

    return Image.fromarray(arr, "RGBA")


def main():
    sheet = Image.new("RGBA", (CW * 8, CH * 2), (0, 0, 0, 0))
    for r in range(2):
        for c in range(8):
            sheet.paste(render_cell(c, r), (c * CW, r * CH))
    out_dir = ROOT / "assets" / "people-real"
    out_dir.mkdir(parents=True, exist_ok=True)
    out_path = out_dir / "mood-bubbles.png"
    sheet.save(out_path, optimize=True)
    print("wrote", out_path, sheet.size)


if __name__ == "__main__":
    main()

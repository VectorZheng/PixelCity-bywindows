"""Generate 2x pixel-art sprites for the 21:00-02:00 Shenzhen Night BBQ Cart.

Outputs:
  assets/park/bbq-tricycle.png   4 frames x 2 rows, cell 136x96 (faces LEFT, i.e.
                                 entering from the right; flipped when leaving right)
                                 row 0: Boss riding loaded BBQ tricycle (4 wheel frames)
                                 row 1: Parked BBQ cart (frames 0..3 = unload stages
                                        from full cargo to active glowing charcoal grill)
  assets/park/bbq-boss.png       8 frames x 2 rows, cell 54x72 (faces RIGHT)
                                 row 0: 8-frame walk cycle in BBQ apron
                                 row 1: 8 action frames:
                                        0 idle/chat, 1 carry folded table,
                                        2 carry plastic stools, 3 fan coals,
                                        4 grill & season, 5 flip skewers,
                                        6 serve tray walk A, 7 serve tray walk B

Run from project root:  python3 tools/gen_bbq.py
"""
import sys
sys.dont_write_bytecode = True
from math import cos, sin, radians, pi
from pathlib import Path
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_real_people import (C, shade, limb, leg, arm, head, torso, lower_garment,
                             outline, SKIN, CELL_W, CELL_H, FRAMES, HIP_Y, CX)

ROOT = Path(__file__).resolve().parents[1]
TW, TH = 136, 96


def draw_spoked_wheel(d, cx, cy, r, ang):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=C("23272e"))
    d.ellipse([cx - r + 2.5, cy - r + 2.5, cx + r - 2.5, cy + r - 2.5], fill=C("8d96a0"))
    for k in (0, 60, 120):
        a = radians(ang + k)
        dx, dy = cos(a) * (r - 3.0), sin(a) * (r - 3.0)
        d.line([(cx - dx, cy - dy), (cx + dx, cy + dy)], fill=C("cfd6dc"), width=1)
    d.ellipse([cx - 2.2, cy - 2.2, cx + 2.2, cy + 2.2], fill=C("3e4650"))


def draw_tricycle_cell(riding, f):
    """Faces LEFT (front wheel on left x=24, rear cargo grill box on right x=56..126)."""
    img = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bob = (0, 1, 0, 0)[f] if riding else 0
    ang = f * 28 if riding else 15
    gy = 88  # wheel ground y (2x scene px -> 44 scene px)

    # Wheels: front wheel x=24, rear cargo wheel x=102 (plus far rear wheel peek x=94)
    if not riding:
        d.ellipse([86, gy - 17, 102, gy - 1], fill=C("1d2026"))
    draw_spoked_wheel(d, 24, gy - 9, 9, ang)
    draw_spoked_wheel(d, 100, gy - 9, 9, ang)
    # Mudguards
    d.arc([13, gy - 20, 35, gy - 2], 180, 350, fill=C("3d4854"), width=2)
    d.arc([89, gy - 20, 111, gy - 2], 185, 355, fill=C("3d4854"), width=2)

    # Steel tricycle frame, front fork, handlebars & headlight (facing left!)
    d.line([(24, gy - 9), (33, 52 + bob)], fill=C("5c6773"), width=3)          # front fork
    d.line([(33, 52 + bob), (37, 46 + bob)], fill=C("2c3238"), width=2)        # handlebar stem
    d.ellipse([26, 53 + bob, 31, 58 + bob], fill=C("333a42"))                  # headlamp shell
    d.rectangle([25, 54 + bob, 27, 57 + bob], fill=C("fff2be") if riding else C("9ea6ad"))
    # Lower chassis beam connecting front to rear flatbed
    d.polygon([(31, 62 + bob), (56, 74 + bob), (56, 78 + bob), (29, 66 + bob)], fill=C("3a4450"))
    d.rectangle([42, 74 + bob, 126, 79 + bob], fill=C("2f3742"))               # flatbed chassis
    d.rectangle([42, 60 + bob, 52, 63 + bob], fill=C("252930"))                # rider saddle

    # Rear cargo box + stainless-steel charcoal BBQ trough (x=55..128)
    d.rectangle([55, 50 + bob, 127, 75 + bob], fill=C("b8c2ca"))               # brushed steel body
    d.rectangle([55, 50 + bob, 127, 54 + bob], fill=C("dfe5ea"))               # steel top lip
    d.rectangle([55, 67 + bob, 127, 75 + bob], fill=C("8d97a0"))               # lower cabinet
    d.line([(79, 55 + bob), (79, 74 + bob)], fill=C("68727b"), width=1)
    d.line([(103, 55 + bob), (103, 74 + bob)], fill=C("68727b"), width=1)

    # Overhead canopy posts & retro warm signboard on the cart
    d.line([(58, 20 + bob), (58, 50 + bob)], fill=C("4b545e"), width=2)
    d.line([(124, 20 + bob), (124, 50 + bob)], fill=C("4b545e"), width=2)
    d.polygon([(53, 22 + bob), (59, 15 + bob), (123, 15 + bob), (129, 22 + bob)], fill=C("a8382e"))
    for sx in range(55, 126, 8):
        d.rectangle([sx, 22 + bob, sx + 4, 25 + bob], fill=C("f2e6cf"))
        d.rectangle([sx + 4, 22 + bob, min(128, sx + 8), 25 + bob], fill=C("8f2c24"))

    if riding:
        # Stacked cargo while riding in/out: folded wood tables, red/blue stools, rolled umbrella, poles
        d.rectangle([62, 42 + bob, 98, 49 + bob], fill=C("a67846"))            # folded wood tables
        d.line([(62, 45 + bob), (98, 45 + bob)], fill=C("78532d"), width=1)
        # Stacked plastic stools (red & blue)
        for sy_off, col in ((34, C("cf3e36")), (38, C("2b6cb0"))):
            d.rectangle([102, sy_off + bob, 118, sy_off + 4 + bob], fill=col)
        # Rolled parasol + bamboo light poles strapped on top
        d.polygon([(60, 34 + bob), (114, 31 + bob), (114, 35 + bob), (60, 38 + bob)], fill=C("e8dec8"))
        d.line([(56, 30 + bob), (126, 28 + bob)], fill=C("8c6b42"), width=2)

        # Rider Boss seated on saddle pedaling left!
        skin = SKIN[2]
        hip = (48, 58 + bob)
        ped_a = radians(f * 90)
        knee = (40 + cos(ped_a) * 2.5, 65 + sin(ped_a) * 2.0 + bob)
        foot = (39 + cos(ped_a) * 3.0, 76 + sin(ped_a) * 2.5 + bob)
        limb(d, hip, knee, 5, C("2d333d"))
        limb(d, knee, foot, 4, C("2d333d"))
        d.rectangle([foot[0] - 4, foot[1] - 1, foot[0] + 2, foot[1] + 2], fill=C("1e2024"))
        # Torso leaning slightly left toward handlebars, brown BBQ apron
        sh = (44, 39 + bob)
        d.polygon([(44, 58 + bob), (52, 58 + bob), (49, 39 + bob), (41, 39 + bob)], fill=C("444b54"))
        d.polygon([(43, 57 + bob), (49, 57 + bob), (47, 42 + bob), (42, 42 + bob)], fill=C("7c4a32"))
        # Head facing left!
        hx, ht = 42, 27 + bob
        d.ellipse([hx - 4.5, ht, hx + 4.5, ht + 9.5], fill=skin)
        d.point([(hx - 5, ht + 5)], fill=skin)                                 # nose left
        d.point([(hx - 2.5, ht + 4)], fill=(34, 30, 34))                       # eye
        d.chord([hx - 4.6, ht - 1.0, hx + 4.8, ht + 6.8], 180, 360, fill=C("262224"))
        d.rectangle([hx - 4.8, ht + 2.0, hx + 4.8, ht + 3.4], fill=C("c8443c"))  # chef headband
        # Arm reaching handlebars
        limb(d, (43, 42 + bob), (39, 47 + bob), 4, C("444b54"))
        limb(d, (39, 47 + bob), (36, 46 + bob), 3, skin)
    else:
        # Parked stages f = 0..3: cargo progressively unloaded until active charcoal grill!
        if f == 0:
            d.rectangle([62, 42, 98, 49], fill=C("a67846"))
            d.rectangle([102, 36, 118, 44], fill=C("cf3e36"))
            d.polygon([(60, 34), (114, 32), (114, 36), (60, 38)], fill=C("e8dec8"))
        elif f == 1:
            d.rectangle([62, 43, 96, 49], fill=C("a67846"))
            d.rectangle([102, 38, 118, 46], fill=C("2b6cb0"))
        elif f == 2:
            d.rectangle([102, 41, 118, 49], fill=C("cf3e36"))
        else:
            # Active glowing charcoal bed, skewers on grill & spice jars!
            d.rectangle([60, 47, 108, 51], fill=C("2c2624"))                   # charcoal trough
            for cx_e in range(63, 105, 5):
                d.rectangle([cx_e, 48, cx_e + 3, 50], fill=C("ff6226") if (cx_e % 2 == 0) else C("ffae38"))
            # Skewers resting across the grill
            for sx in range(64, 104, 4):
                d.line([(sx, 45), (sx + 1, 48)], fill=C("c98246"), width=1)
            # Spice shaker jars & oil brush tin on right end of cart
            d.rectangle([112, 43, 116, 49], fill=C("d95038"))
            d.rectangle([117, 44, 121, 49], fill=C("e6b84c"))
            d.rectangle([122, 45, 125, 49], fill=C("9aa4ad"))
            # Warm lit lantern hanging from canopy corner
            d.ellipse([56, 26, 62, 33], fill=C("ffbe4f"))

    return outline(img)


def draw_boss_frame(row, f):
    look = dict(
        hair="short", hc="black", skin=2, top="polo", tc=C("444b54"),
        apron=C("7c4a32"), legs="pants", lc=C("2b313c"), shoes=C("1e2024"),
    )
    look["skin_c"] = SKIN[2]
    img = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    if row == 0:
        # Standard 8-frame walk cycle in BBQ apron + red sweatband
        p = 2 * pi * f / FRAMES
        thigh_a, thigh_b = 16.5 * cos(p), -16.5 * cos(p)
        knee_a = 6 + 32 * max(0.0, -sin(p))
        knee_b = 6 + 32 * max(0.0, sin(p))
        bob = -1.1 * (1 - abs(cos(p)))
        hip = (CX, HIP_Y + bob)
        sy = hip[1] - 21
        ht = sy - 12
        arm(d, (CX - 0.5, sy + 2), -0.75 * thigh_b, -14, shade(look["tc"], 0.75), shade(look["skin_c"], 0.85), look)
        leg(d, (hip[0] - 0.5, hip[1]), thigh_b, knee_b, shade(look["lc"], 0.72), shade(look["shoes"], 0.75), look, False)
        leg(d, hip, thigh_a, knee_a, look["lc"], look["shoes"], look, True)
        lower_garment(d, CX, hip[1], look)
        torso(d, CX, sy, hip[1], look, p)
        head(d, CX + 0.5, ht, look)
        d.rectangle([CX - 4.3, ht + 2.0, CX + 5.1, ht + 3.4], fill=C("c8443c"))
        arm(d, (CX + 0.5, sy + 2), -0.75 * thigh_a, -16, look["tc"], look["skin_c"], look)
        return outline(img)

    # Row 1: 8 specialized action frames!
    walking_tray = f in (6, 7)
    p = (0.0 if f == 6 else pi) if walking_tray else pi / 2
    thigh_a = (13.0 if f == 6 else -13.0) if walking_tray else 2.0
    thigh_b = -thigh_a
    knee_a = (20.0 if f == 7 else 6.0) if walking_tray else 4.0
    knee_b = (20.0 if f == 6 else 6.0) if walking_tray else 4.0
    hip = (CX, HIP_Y)
    sy = hip[1] - 21
    ht = sy - 12
    skin = look["skin_c"]

    # Far arm
    if f in (4, 5):
        arm(d, (CX - 0.5, sy + 2), 46, 36, shade(look["tc"], 0.75), shade(skin, 0.85), look)
    elif walking_tray:
        arm(d, (CX - 0.5, sy + 2), 36, 54, shade(look["tc"], 0.75), shade(skin, 0.85), look)
    else:
        arm(d, (CX - 0.5, sy + 2), 12, 24, shade(look["tc"], 0.75), shade(skin, 0.85), look)

    leg(d, (hip[0] - 0.5, hip[1]), thigh_b, knee_b, shade(look["lc"], 0.72), shade(look["shoes"], 0.75), look, False)
    leg(d, hip, thigh_a, knee_a, look["lc"], look["shoes"], look, True)
    lower_garment(d, CX, hip[1], look)
    torso(d, CX, sy, hip[1], look, p)
    head(d, CX + 0.5, ht, look)
    d.rectangle([CX - 4.3, ht + 2.0, CX + 5.1, ht + 3.4], fill=C("c8443c"))

    sh = (CX + 0.5, sy + 2)
    if f == 0:
        # Greeting / taking order
        arm(d, sh, 32, 48, look["tc"], skin, look)
    elif f == 1:
        # Carrying folded wooden table
        hand = arm(d, sh, 42, 45, look["tc"], skin, look)
        d.rectangle([hand[0] - 3, hand[1] - 8, hand[0] + 10, hand[1] + 5], fill=C("a87a48"))
        d.line([(hand[0] - 3, hand[1] - 2), (hand[0] + 10, hand[1] - 2)], fill=C("75512b"), width=1)
    elif f == 2:
        # Carrying stacked red & blue plastic stools
        hand = arm(d, sh, 38, 48, look["tc"], skin, look)
        d.rectangle([hand[0] - 1, hand[1] - 7, hand[0] + 9, hand[1] - 2], fill=C("cf3e36"))
        d.rectangle([hand[0] - 1, hand[1] - 2, hand[0] + 9, hand[1] + 3], fill=C("2b6cb0"))
    elif f == 3:
        # Fanning charcoal grill with round woven fan
        hand = arm(d, sh, 52, 28, look["tc"], skin, look)
        d.ellipse([hand[0] + 1, hand[1] - 4, hand[0] + 10, hand[1] + 5], fill=C("dfc282"))
        d.line([hand, (hand[0] + 4, hand[1] + 1)], fill=C("7a542e"), width=1)
    elif f == 4:
        # Grilling & shaking spice tin over skewers
        hand = arm(d, sh, 55, 22, look["tc"], skin, look)
        for k in (-1, 0, 1):
            d.line([hand, (hand[0] + 9, hand[1] + 1 + k * 2)], fill=C("c8ccd2"), width=1)
            d.rectangle([hand[0] + 4, hand[1] + k * 2, hand[0] + 7, hand[1] + 1 + k * 2], fill=C("b85a2e"))
    elif f == 5:
        # Flipping skewers upward (raised wrist + gleaming rotated skewers!)
        hand = arm(d, sh, 76, 18, look["tc"], skin, look)
        for k in (-1, 0, 1):
            d.line([hand, (hand[0] + 9, hand[1] - 4 + k * 2)], fill=C("eef2f6"), width=1)
            d.rectangle([hand[0] + 4, hand[1] - 3 + k * 2, hand[0] + 7, hand[1] - 2 + k * 2], fill=C("d96e34"))
    else:
        # Carrying metal tray piled with grilled skewers & green beer bottle!
        hand = arm(d, sh, 44, 48, look["tc"], skin, look)
        tx, ty = hand[0] - 2, hand[1] - 2
        d.rectangle([tx, ty, tx + 14, ty + 2], fill=C("cfd6dc"))               # stainless tray
        d.rectangle([tx + 2, ty - 3, tx + 9, ty], fill=C("c46232"))            # sizzling skewers pile
        d.rectangle([tx + 10, ty - 6, tx + 13, ty], fill=C("2f7a48"))          # green beer bottle

    return outline(img)


def main():
    out = ROOT / "assets" / "park"
    out.mkdir(parents=True, exist_ok=True)
    tri = Image.new("RGBA", (TW * 4, TH * 2), (0, 0, 0, 0))
    for r in range(2):
        for f in range(4):
            tri.paste(draw_tricycle_cell(r == 0, f), (f * TW, r * TH))
    tri.save(out / "bbq-tricycle.png", optimize=True)
    print("wrote", out / "bbq-tricycle.png")

    boss = Image.new("RGBA", (CELL_W * 8, CELL_H * 2), (0, 0, 0, 0))
    for r in range(2):
        for f in range(8):
            boss.paste(draw_boss_frame(r, f), (f * CELL_W, r * CELL_H))
    boss.save(out / "bbq-boss.png", optimize=True)
    print("wrote", out / "bbq-boss.png")


if __name__ == "__main__":
    main()

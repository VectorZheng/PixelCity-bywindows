"""Generate pedestrian-quality 2x pixel-art sprites for park lawn activities.

Reuses the exact limb/head/torso/shade/outline pixel-art pipeline of
tools/gen_real_people.py so basketball players, frisbee players, and lawn
picnickers share the same 3D volume, anatomy, clothing shading, and crisp 1px
dark contour as street pedestrians.

Outputs:
  assets/park/basketball-sheet.png   6 frames x 3 rows, cell 54x72 (feet y=68)
                                     row 0: Red PG #7 (headband)
                                     row 1: White SG #11 (shooter)
                                     row 2: Blue Defender #23
  assets/park/frisbee-sheet.png      6 frames x 2 rows, cell 54x72 (feet y=68)
                                     row 0: Orange sport tee + red cap boy
                                     row 1: Sky-blue tee + ponytail girl
  assets/park/picnic-sheet.png       4 frames x 4 rows, cell 54x56 (seat y=52)
                                     4 seated/reclining picnickers with props

Run from project root:  python3 tools/gen_park_people.py
"""
import sys
sys.dont_write_bytecode = True
from math import cos, sin, radians, pi
from pathlib import Path
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_real_people import C, shade, limb, head, outline, SKIN, HAIR

ROOT = Path(__file__).resolve().parents[1]
CW, CH = 54, 72


def athletic_leg(d, hip, thigh_deg, knee_deg, shorts_c, skin_c, shoe_c, stripe_c, near):
    k = 1.0 if near else 0.76
    sc = shade(shorts_c, k)
    sk = shade(skin_c, 0.96 if near else 0.80)
    sh = shade(shoe_c, k)
    t = radians(thigh_deg)
    knee = (hip[0] + sin(t) * 14.5, hip[1] + cos(t) * 14.5)
    s = radians(thigh_deg - knee_deg)
    ankle = (knee[0] + sin(s) * 14.0, knee[1] + cos(s) * 14.0)
    # Athletic shorts down to 70% of thigh, bare calf + crew sock + high-top sneaker
    short_end = (hip[0] + (knee[0] - hip[0]) * 0.72, hip[1] + (knee[1] - hip[1]) * 0.72)
    limb(d, hip, short_end, 6, sc)
    if stripe_c and near:
        d.line([hip, short_end], fill=stripe_c, width=1)
    limb(d, short_end, knee, 5, sk)
    limb(d, knee, ankle, 4, sk)
    sock_top = (ankle[0] + (knee[0] - ankle[0]) * 0.24, ankle[1] + (knee[1] - ankle[1]) * 0.24)
    limb(d, sock_top, ankle, 4, shade((242, 242, 240), k))
    toe = (ankle[0] + 5.5, ankle[1] + 1.5)
    d.polygon([
        (ankle[0] - 2.6, ankle[1] - 2.2), (ankle[0] + 1.8, ankle[1] - 2.2),
        (toe[0], toe[1] - 0.8), (toe[0], toe[1] + 1.4), (ankle[0] - 2.6, ankle[1] + 1.6),
    ], fill=sh)
    if stripe_c:
        d.line([(ankle[0] - 1.5, ankle[1]), (ankle[0] + 2.5, ankle[1] + 0.5)], fill=shade(stripe_c, k), width=1)
    return ankle


def athletic_arm(d, shoulder, upper_deg, fore_deg, skin_c, jersey_c, sleeveless, near):
    k = 1.0 if near else 0.78
    sk = shade(skin_c, k)
    jc = shade(jersey_c, k)
    a = radians(upper_deg)
    elbow = (shoulder[0] + sin(a) * 10.0, shoulder[1] + cos(a) * 10.0)
    b = radians(upper_deg + fore_deg)
    hand = (elbow[0] + sin(b) * 9.5, elbow[1] + cos(b) * 9.5)
    if not sleeveless:
        mid = (shoulder[0] + (elbow[0] - shoulder[0]) * 0.55, shoulder[1] + (elbow[1] - shoulder[1]) * 0.55)
        limb(d, shoulder, mid, 4, jc)
        limb(d, mid, elbow, 4, sk)
    else:
        limb(d, shoulder, elbow, 4, sk)
    limb(d, elbow, hand, 3, sk)
    d.ellipse([hand[0] - 1.6, hand[1] - 1.6, hand[0] + 1.6, hand[1] + 1.6], fill=sk)
    return hand


def jersey_torso(d, cx, sy, hy, jersey_c, shorts_c, trim_c, lean_px=0.0):
    top_x = cx + lean_px
    # Shorts hip block
    d.polygon([(cx - 4.8, hy - 3), (cx + 4.8, hy - 3), (cx + 5.0, hy + 4), (cx - 4.8, hy + 4)], fill=shorts_c)
    # 3D shaded jersey torso (darker back strip + lit front chest + trim collar/stripe)
    poly = [(top_x - 4.8, sy), (top_x + 4.8, sy), (cx + 4.6, hy - 1), (cx - 4.6, hy - 1)]
    d.polygon(poly, fill=jersey_c)
    back_poly = [(top_x - 4.8, sy), (top_x - 2.0, sy), (cx - 2.0, hy - 1), (cx - 4.6, hy - 1)]
    d.polygon(back_poly, fill=shade(jersey_c, 0.76))
    hi_poly = [(top_x + 1.8, sy + 1), (top_x + 4.3, sy + 1), (cx + 4.1, hy - 2), (cx + 1.8, hy - 2)]
    d.polygon(hi_poly, fill=shade(jersey_c, 1.12))
    if trim_c:
        # Neck trim + side panel stripe + jersey chest mark
        d.line([(top_x - 2.2, sy), (top_x + 2.8, sy + 1)], fill=trim_c, width=1)
        d.line([(top_x + 0.5, sy + 2), (cx + 0.3, hy - 2)], fill=trim_c, width=1)
        d.rectangle([top_x + 1.5, sy + 5, top_x + 3.5, sy + 10], fill=trim_c)


def sport_cap(d, cx, top, cap_c):
    d.chord([cx - 5.2, top - 1.5, cx + 4.8, top + 6.0], 175, 365, fill=cap_c)
    d.polygon([(cx + 2.5, top + 1.8), (cx + 7.5, top + 2.6), (cx + 7.2, top + 3.8), (cx + 2.2, top + 3.2)], fill=shade(cap_c, 0.82))


def draw_sport_actor(spec, pose):
    img = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin = SKIN[spec["skin"]]
    look = {"skin_c": skin, "hc": spec["hc"], "hair": spec["hair"], "glasses": spec.get("glasses", False)}

    crouch = pose.get("crouch", 0.0)
    lift = pose.get("lift", 0.0)
    lean = pose.get("lean", 0.0)
    hip = (25.0, 38.0 + crouch - lift)
    sy = hip[1] - 20.5 + crouch * 0.25
    head_top = sy - 11.8

    # Far arm & far leg
    fa = pose["far_arm"]
    fl = pose["far_leg"]
    athletic_arm(d, (24.5 + lean, sy + 2.0), fa[0], fa[1], skin, spec["jersey"], spec["sleeveless"], False)
    athletic_leg(d, (hip[0] - 0.6, hip[1]), fl[0], fl[1], spec["shorts"], skin, spec["shoes"], spec.get("trim"), False)

    # Near leg & torso
    nl = pose["near_leg"]
    athletic_leg(d, hip, nl[0], nl[1], spec["shorts"], skin, spec["shoes"], spec.get("trim"), True)
    jersey_torso(d, hip[0], sy, hip[1], spec["jersey"], spec["shorts"], spec.get("trim"), lean)

    # Head + headband / cap
    hx = hip[0] + lean + 0.6
    head(d, hx, head_top, look)
    if spec.get("headband"):
        d.rectangle([hx - 4.8, head_top + 1.8, hx + 4.6, head_top + 3.2], fill=spec["headband"])
    if spec.get("cap"):
        sport_cap(d, hx, head_top, spec["cap"])

    # Near arm
    na = pose["near_arm"]
    athletic_arm(d, (25.5 + lean, sy + 2.0), na[0], na[1], skin, spec["jersey"], spec["sleeveless"], True)
    return outline(img)


def build_basketball():
    players = [
        # Row 0: Red Point Guard #7
        dict(skin=2, hc="black", hair="short", jersey=C("c83e37"), shorts=C("222b3a"),
             trim=C("f2c66d"), shoes=C("f2eee6"), headband=C("f4f0e6"), sleeveless=True),
        # Row 1: White Shooting Guard #11
        dict(skin=1, hc="dark", hair="neat", jersey=C("ede8dc"), shorts=C("2c3646"),
             trim=C("346888"), shoes=C("eaeef2"), sleeveless=True),
        # Row 2: Blue Defender #23
        dict(skin=3, hc="black", hair="buzz", jersey=C("28588c"), shorts=C("1d293a"),
             trim=C("7cb8ea"), shoes=C("262d38"), sleeveless=True),
    ]
    pg_poses = [
        # 0: low dribble crouch
        dict(crouch=3.5, lean=2.5, near_leg=(22, 34), far_leg=(-16, 22), near_arm=(28, 36), far_arm=(-18, 42)),
        # 1: dribble drive A
        dict(crouch=2.2, lean=2.2, near_leg=(26, 24), far_leg=(-22, 32), near_arm=(18, 52), far_arm=(-24, 34)),
        # 2: dribble drive B
        dict(crouch=2.2, lean=2.2, near_leg=(-20, 30), far_leg=(25, 22), near_arm=(32, 24), far_arm=(16, 38)),
        # 3: two-hand chest pass
        dict(crouch=2.0, lean=2.8, near_leg=(20, 22), far_leg=(-18, 18), near_arm=(78, 12), far_arm=(72, 14)),
        # 4: jog A
        dict(crouch=0.5, lean=1.0, near_leg=(18, 16), far_leg=(-18, 28), near_arm=(-16, 38), far_arm=(20, 34)),
        # 5: jog B
        dict(crouch=0.5, lean=1.0, near_leg=(-18, 28), far_leg=(18, 16), near_arm=(20, 34), far_arm=(-16, 38)),
    ]
    sg_poses = [
        # 0: catch-ready crouch
        dict(crouch=2.8, lean=1.4, near_leg=(14, 24), far_leg=(-12, 22), near_arm=(48, 42), far_arm=(40, 44)),
        # 1: deep gather before jumper
        dict(crouch=4.2, lean=0.8, near_leg=(18, 36), far_leg=(-14, 32), near_arm=(72, 68), far_arm=(64, 62)),
        # 2: peak jump-shot release!
        dict(crouch=0.0, lift=4.5, lean=-0.6, near_leg=(8, 8), far_leg=(-6, 10), near_arm=(148, -12), far_arm=(118, 18)),
        # 3: follow-through landing
        dict(crouch=1.2, lean=0.4, near_leg=(8, 14), far_leg=(-8, 14), near_arm=(122, 10), far_arm=(85, 22)),
        # 4: cut run A
        dict(crouch=0.8, lean=1.4, near_leg=(22, 18), far_leg=(-20, 30), near_arm=(-20, 42), far_arm=(24, 36)),
        # 5: cut run B
        dict(crouch=0.8, lean=1.4, near_leg=(-20, 30), far_leg=(22, 18), near_arm=(24, 36), far_arm=(-20, 42)),
    ]
    def_poses = [
        # 0: defensive slide A (hand up contesting)
        dict(crouch=3.8, lean=1.6, near_leg=(24, 32), far_leg=(-22, 28), near_arm=(112, 20), far_arm=(-28, 30)),
        # 1: defensive slide B
        dict(crouch=3.4, lean=1.6, near_leg=(14, 26), far_leg=(-14, 26), near_arm=(96, 26), far_arm=(-20, 34)),
        # 2: airborne shot-block contest!
        dict(crouch=0.0, lift=4.2, lean=1.4, near_leg=(14, 12), far_leg=(-12, 16), near_arm=(158, -6), far_arm=(40, 28)),
        # 3: box-out / rebound ready
        dict(crouch=2.5, lean=0.8, near_leg=(16, 22), far_leg=(-16, 22), near_arm=(68, 38), far_arm=(-30, 32)),
        # 4: recovery jog A
        dict(crouch=0.6, lean=1.0, near_leg=(18, 16), far_leg=(-18, 26), near_arm=(-16, 36), far_arm=(18, 34)),
        # 5: recovery jog B
        dict(crouch=0.6, lean=1.0, near_leg=(-18, 26), far_leg=(18, 16), near_arm=(18, 34), far_arm=(-16, 36)),
    ]
    all_poses = [pg_poses, sg_poses, def_poses]
    sheet = Image.new("RGBA", (CW * 6, CH * 3), (0, 0, 0, 0))
    for r, spec in enumerate(players):
        for f, pose in enumerate(all_poses[r]):
            sheet.paste(draw_sport_actor(spec, pose), (f * CW, r * CH))
    out = ROOT / "assets" / "park"
    out.mkdir(parents=True, exist_ok=True)
    sheet.save(out / "basketball-sheet.png", optimize=True)
    print("wrote", out / "basketball-sheet.png")


def build_frisbee():
    players = [
        dict(skin=1, hc="black", hair="short", jersey=C("e88d38"), shorts=C("2c394a"),
             trim=C("f6efe2"), shoes=C("f0ece4"), cap=C("c8443c"), sleeveless=False),
        dict(skin=0, hc="dark", hair="ponytail", jersey=C("489ec6"), shorts=C("2e3c4e"),
             trim=C("f2f4f6"), shoes=C("f2f0ea"), sleeveless=False),
    ]
    poses = [
        # 0: coiled backhand wind-up
        dict(crouch=2.2, lean=-1.0, near_leg=(16, 20), far_leg=(-16, 18), near_arm=(-38, 68), far_arm=(22, 34)),
        # 1: whip backhand release
        dict(crouch=1.2, lean=2.4, near_leg=(24, 18), far_leg=(-20, 22), near_arm=(88, 6), far_arm=(-26, 28)),
        # 2: tracking sprint A
        dict(crouch=0.8, lean=1.8, near_leg=(24, 20), far_leg=(-22, 32), near_arm=(48, 36), far_arm=(-24, 38)),
        # 3: tracking sprint B
        dict(crouch=0.8, lean=1.8, near_leg=(-22, 32), far_leg=(24, 20), near_arm=(32, 42), far_arm=(52, 32)),
        # 4: leaping two-handed catch!
        dict(crouch=0.0, lift=4.4, lean=2.0, near_leg=(16, 22), far_leg=(-18, 28), near_arm=(108, 12), far_arm=(98, 16)),
        # 5: relaxed hold
        dict(crouch=0.6, lean=0.4, near_leg=(8, 10), far_leg=(-8, 10), near_arm=(42, 38), far_arm=(-10, 24)),
    ]
    sheet = Image.new("RGBA", (CW * 6, CH * 2), (0, 0, 0, 0))
    for r, spec in enumerate(players):
        for f, pose in enumerate(poses):
            sheet.paste(draw_sport_actor(spec, pose), (f * CW, r * CH))
    out = ROOT / "assets" / "park"
    out.mkdir(parents=True, exist_ok=True)
    sheet.save(out / "frisbee-sheet.png", optimize=True)
    print("wrote", out / "frisbee-sheet.png")


PW, PH = 54, 56


def draw_picnic_actor(row, f):
    img = Image.new("RGBA", (PW, PH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    gy = 51.0  # blanket contact line
    bob = (0.0, -0.6, 0.0, 0.4)[f]

    if row == 0:
        # Sage-green cardigan woman seated with folded legs, holding iced coffee / snack
        skin = SKIN[0]
        top_c, pants_c, shoe_c = C("6c967d"), C("3c4e66"), C("f0ece2")
        look = {"skin_c": skin, "hc": "brown", "hair": "long"}
        # Folded legs on blanket
        limb(d, (23, gy - 4), (34, gy - 3), 6, shade(pants_c, 0.85))
        limb(d, (34, gy - 3), (27, gy - 1), 5, pants_c)
        d.ellipse([24, gy - 3, 29, gy], fill=shoe_c)
        # Torso
        sy = gy - 23 + bob
        d.polygon([(20, sy), (29, sy), (29, gy - 4), (19, gy - 4)], fill=top_c)
        d.polygon([(19, sy), (22, sy), (22, gy - 4), (19, gy - 4)], fill=shade(top_c, 0.78))
        d.rectangle([24, sy + 1, 27, gy - 5], fill=C("f4efe4"))  # inner white tee
        head(d, 24.5, sy - 11.5, look)
        # Raising latte cup on frames 1 & 2
        lift = 5.0 if f in (1, 2) else 0.0
        hand = (32, sy + 9 - lift)
        limb(d, (26, sy + 3), (29, sy + 10 - lift * 0.4), 4, top_c)
        limb(d, (29, sy + 10 - lift * 0.4), hand, 3, skin)
        d.rectangle([hand[0] - 1, hand[1] - 4, hand[0] + 2, hand[1] + 1], fill=C("f6f2ea"))
        d.rectangle([hand[0] - 1, hand[1] - 2, hand[0] + 2, hand[1]], fill=C("b58254"))
    elif row == 1:
        # Denim shirt guy seated cross-legged, cheering / chatting
        skin = SKIN[1]
        top_c, pants_c, shoe_c = C("4c7298"), C("b8a282"), C("42362e")
        look = {"skin_c": skin, "hc": "black", "hair": "messy"}
        limb(d, (21, gy - 4), (33, gy - 5), 6, pants_c)
        limb(d, (33, gy - 5), (24, gy - 1), 5, shade(pants_c, 0.88))
        d.ellipse([32, gy - 3, 37, gy], fill=shoe_c)
        sy = gy - 24 + bob
        d.polygon([(19.5, sy), (29.5, sy), (29, gy - 4), (19.5, gy - 4)], fill=top_c)
        d.polygon([(19.5, sy), (22.5, sy), (22, gy - 4), (19.5, gy - 4)], fill=shade(top_c, 0.76))
        head(d, 25.0, sy - 11.5, look)
        raise_y = 6.0 if f == 2 else (2.5 if f == 1 else 0.0)
        hand = (33.5, sy + 9 - raise_y)
        limb(d, (26, sy + 3), (29.5, sy + 10 - raise_y * 0.4), 4, top_c)
        limb(d, (29.5, sy + 10 - raise_y * 0.4), hand, 3, skin)
        d.rectangle([hand[0] - 1, hand[1] - 4, hand[0] + 2, hand[1] + 1], fill=C("e8a63c"))
    elif row == 2:
        # Cream blouse + straw sun-hat girl reclining slightly & reading a book
        skin = SKIN[0]
        top_c, skirt_c = C("f0e6d2"), C("c97b68")
        look = {"skin_c": skin, "hc": "dark", "hair": "bob"}
        # Supporting back arm
        limb(d, (20, gy - 19), (15, gy - 2), 3, skin)
        # Extended skirt & ankles
        d.polygon([(20, gy - 6), (35, gy - 5), (38, gy - 1), (19, gy - 1)], fill=skirt_c)
        d.polygon([(20, gy - 6), (34, gy - 6), (34, gy - 4), (20, gy - 4)], fill=shade(skirt_c, 1.10))
        limb(d, (35, gy - 3), (41, gy - 2), 3, skin)
        d.ellipse([40, gy - 4, 44, gy - 1], fill=C("d8b894"))
        sy = gy - 22 + bob * 0.6
        d.polygon([(19, sy), (28, sy + 1), (29, gy - 5), (20, gy - 5)], fill=top_c)
        d.polygon([(19, sy), (22, sy), (22, gy - 5), (20, gy - 5)], fill=shade(top_c, 0.84))
        head(d, 24.5, sy - 11.0, look)
        # Straw sun hat!
        d.ellipse([17.5, sy - 10.5, 31.5, sy - 7.5], fill=C("dfc286"))
        d.chord([19.8, sy - 13.5, 29.0, sy - 8.2], 180, 360, fill=C("e8ce96"))
        d.line([(20, sy - 9.2), (28.8, sy - 9.2)], fill=C("b8483c"), width=1)
        # Holding open book
        turn = -1.0 if f == 3 else 0.0
        limb(d, (26, sy + 4), (31, sy + 10 + turn), 3, skin)
        d.polygon([(30, sy + 7 + turn), (36, sy + 5 + turn), (36, sy + 11 + turn), (30, sy + 12 + turn)], fill=C("faf6ec"))
        d.line([(30, sy + 12 + turn), (36, sy + 11 + turn)], fill=C("2f5d8a"), width=1)
    else:
        # Mustard polo guy seated strumming an acoustic guitar!
        skin = SKIN[2]
        top_c, pants_c = C("d89e3c"), C("344458")
        look = {"skin_c": skin, "hc": "black", "hair": "short"}
        limb(d, (22, gy - 4), (34, gy - 4), 6, pants_c)
        limb(d, (34, gy - 4), (27, gy - 1), 5, shade(pants_c, 0.85))
        sy = gy - 24 + bob
        d.polygon([(19.5, sy), (29, sy), (29, gy - 4), (19.5, gy - 4)], fill=top_c)
        d.polygon([(19.5, sy), (22.5, sy), (22.5, gy - 4), (19.5, gy - 4)], fill=shade(top_c, 0.78))
        head(d, 24.8, sy - 11.5, look)
        # Acoustic wooden guitar body + neck
        d.ellipse([23, sy + 7, 33, sy + 16], fill=C("b8763c"))
        d.ellipse([27, sy + 9, 30, sy + 13], fill=C("3a2618"))
        d.line([(31, sy + 10), (41, sy + 5)], fill=C("6e4626"), width=2)
        strum = (f % 2) * 2.0
        limb(d, (25, sy + 3), (28, sy + 10 + strum), 3, skin)
        limb(d, (27, sy + 3), (36, sy + 7), 3, shade(skin, 0.9))

    return outline(img)


def build_picnic():
    sheet = Image.new("RGBA", (PW * 4, PH * 4), (0, 0, 0, 0))
    for r in range(4):
        for f in range(4):
            sheet.paste(draw_picnic_actor(r, f), (f * PW, r * PH))
    out = ROOT / "assets" / "park"
    out.mkdir(parents=True, exist_ok=True)
    sheet.save(out / "picnic-sheet.png", optimize=True)
    print("wrote", out / "picnic-sheet.png")


if __name__ == "__main__":
    build_basketball()
    build_frisbee()
    build_picnic()

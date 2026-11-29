"""Procedurally generate the 24-character background crowd (路人) for Shenzhen street.

Groups (6 sheets x 4 rows = 24 characters, cell 54x72, 8 walk frames + stand sheet):
  - "formal"  (8 looks, sheets 0..1): business suits, blazers, dress shirts, ties,
              pencil skirts, briefcases & laptop bags — dominant in morning rush!
  - "casual"  (8 looks, sheets 2..3): tees, hoodies, cardigans, dresses, polos,
              sportswear, trench coat, elderly walker — dominant after morning rush!
  - "student" (4 looks, sheet 4): Shenzhen blue-and-white school uniform students
  - "night"   (4 looks, sheet 5): Meituan & Eleme riders, night-shift worker & guard

Run from project root:  python3 tools/gen_crowd.py
"""
import json
import sys
sys.dont_write_bytecode = True
from math import cos, sin, radians, pi
from pathlib import Path
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_real_people import (C, shade, limb, leg, arm, head, torso, lower_garment, bag,
                             outline, SKIN, CELL_W, CELL_H, FRAMES, HIP_Y, THIGH, SHIN, CX)

ROOT = Path(__file__).resolve().parents[1]
WHITE = C("f4f4f2")
ROYAL = C("2350c0")
MEITUAN = C("FFD100")
ELEME = C("0A8CFF")

CROWD = [
    # --- Sheet 0: formal (0..3) ---
    ("formal", "藏青全套西装男，白衬衫红领带，手提公文包",
     dict(hair="neat", hc="black", skin=1, top="suit", tc=C("222c46"), inner=C("f2f4f6"), tie=C("a83232"),
          legs="pants", lc=C("20283e"), shoes=C("1a191e"), bag="briefcase", bagc=C("382922"))),
    ("formal", "炭黑西装男，浅蓝衬衫蓝领带，戴眼镜，斜挎电脑包",
     dict(hair="short", hc="black", skin=2, top="suit", tc=C("24272e"), inner=C("d4e4f4"), tie=C("2b5da8"),
          legs="pants", lc=C("22252c"), shoes=C("18181c"), glasses=True, bag="laptop", bagc=C("4e525a"))),
    ("formal", "深灰西装外套男，白衬衫蓝色工牌，手拿美式咖啡",
     dict(hair="neat", hc="dark", skin=0, top="suit", tc=C("444952"), inner=C("f4f4f2"),
          legs="pants", lc=C("2c3038"), shoes=C("221e20"), lanyard=C("2b7fd0"), hold="coffee")),
    ("formal", "黑色职业西装女，浅蓝内搭黑西裤，盘发，斜挎电脑包",
     dict(hair="bun", hc="black", skin=0, top="suit", tc=C("1f2229"), inner=C("cfe2f4"),
          legs="pants", lc=C("22252d"), shoes=C("1e1b1d"), bag="laptop", bagc=C("7c5e48"))),
    # --- Sheet 1: formal (4..7) ---
    ("formal", "藏青西装套裙女，白内搭铅笔裙，波波头，手提包",
     dict(hair="bob", hc="black", skin=0, top="suit", tc=C("27334f"), inner=C("f4f3ef"),
          legs="skirt", pencil=True, lc=C("252f48"), shoes=C("1e1a1c"), badge=C("00a2e2"), bag="handbag", bagc=C("6a4630"))),
    ("formal", "深灰西装外套女，白内搭黑西裤，马尾，边走边看手机",
     dict(hair="ponytail", hc="black", skin=1, top="suit", tc=C("4c5059"), inner=C("f4f4f2"),
          legs="pants", lc=C("202228"), shoes=C("2a2224"), hold="phone")),
    ("formal", "挺括白衬衫男，黑西裤领带，蓝色工牌，双肩电脑包",
     dict(hair="short", hc="black", skin=1, top="shirt", tc=C("f2f3f1"), tie=C("294a80"),
          legs="pants", lc=C("252a36"), shoes=C("1e1c20"), lanyard=C("2b7fd0"), bag="backpack", bagc=C("26282e"))),
    ("formal", "浅蓝正装衬衫女，深灰铅笔裙，长发，手拿咖啡",
     dict(hair="long", hc="dark", skin=0, top="shirt", tc=C("cfe2f4"),
          legs="skirt", pencil=True, lc=C("383b44"), shoes=C("231e22"), lanyard=C("d23c3c"), hold="coffee")),
    # --- Sheet 2: casual (8..11) ---
    ("casual", "白色宽松T恤男，浅蓝牛仔裤，帆布鞋，休闲双肩包",
     dict(hair="messy", hc="black", skin=1, top="tee", tc=C("f0efe9"),
          legs="pants", lc=C("55789e"), shoes=C("eae8e2"), bag="backpack", bagc=C("46627a"))),
    ("casual", "薄荷绿连帽卫衣男，卡其休闲裤，运动鞋，戴耳机",
     dict(hair="short", hc="dark", skin=0, top="hoodie", tc=C("6fa896"),
          legs="cargo", lc=C("b59e7c"), shoes=C("eceae4"), headphones=True)),
    ("casual", "鹅黄休闲开衫女，米白阔腿裤，小白鞋，帆布托特包",
     dict(hair="long", hc="brown", skin=0, top="cardigan", tc=C("e8c96e"),
          legs="wide", lc=C("dfd9cc"), shoes=C("f2f0ea"), bag="tote", bagc=C("d8ccb6"))),
    ("casual", "珊瑚粉针织衫女，浅灰百褶长裙，平底鞋，小挎包",
     dict(hair="bob", hc="dark", skin=0, top="blouse", tc=C("e4938c"),
          legs="skirt_long", lc=C("c6c4be"), shoes=C("3a2f2d"), bag="sling", bagc=C("7a5642"))),
    # --- Sheet 3: casual (12..15) ---
    ("casual", "海魂蓝休闲POLO男，灰休闲裤，运动鞋，边走边刷手机",
     dict(hair="short", hc="black", skin=2, top="polo", tc=C("3b648c"),
          legs="pants", lc=C("686d75"), shoes=C("e6e6e2"), hold="phone")),
    ("casual", "运动装路人，珊瑚橙速干T恤，黑运动短裤，白跑鞋",
     dict(hair="ponytail", hc="brown", skin=1, top="tee", tc=C("f0705a"),
          legs="shorts", lc=C("1f2026"), shoes=C("f2f2f2"), socks=True)),
    ("casual", "浅卡其休闲夹克男，深蓝牛仔裤，手拿冰咖啡",
     dict(hair="messy", hc="dark", skin=1, top="jacket", tc=C("bfa888"),
          legs="pants", lc=C("364963"), shoes=C("42342b"), hold="coffee")),
    ("casual", "白发老人，微驼背慢步，咖色休闲夹克灰裤",
     dict(hair="grey", hc="grey", skin=3, top="jacket", tc=C("8a7660"),
          legs="pants", lc=C("5a5a60"), shoes=C("2a2522"), amp=10.5, hunch=2)),
    # --- Sheet 4: student (16..19) ---
    ("student", "深圳校服男生，白蓝拉链运动校服，大书包",
     dict(hair="short", hc="black", skin=1, top="jacket", tc=WHITE, sleeve=ROYAL, zip=True, collar=ROYAL,
          legs="pants", lc=ROYAL, pant_stripe=WHITE, shoes=C("f6f6f4"), bag="bigpack", bagc=C("1f2a44"))),
    ("student", "深圳校服女生，马尾，白蓝校服运动套装，大书包",
     dict(hair="ponytail", hc="black", skin=0, top="jacket", tc=WHITE, sleeve=ROYAL, zip=True, collar=ROYAL,
          legs="pants", lc=ROYAL, pant_stripe=WHITE, shoes=C("f6f6f4"), bag="bigpack", bagc=C("d98aa0"))),
    ("student", "深圳校服男生，短发，白蓝校服，灰色大书包，看手机",
     dict(hair="messy", hc="black", skin=2, top="jacket", tc=WHITE, sleeve=ROYAL, zip=True, collar=ROYAL,
          legs="pants", lc=ROYAL, pant_stripe=WHITE, shoes=C("f6f6f4"), bag="bigpack", bagc=C("6c7078"), hold="phone")),
    ("student", "深圳校服女生，马尾，白蓝校服，藏青大书包",
     dict(hair="ponytail", hc="dark", skin=1, top="jacket", tc=WHITE, sleeve=ROYAL, zip=True, collar=ROYAL,
          legs="pants", lc=ROYAL, pant_stripe=WHITE, shoes=C("f6f6f4"), bag="bigpack", bagc=C("2c3e6e"))),
    # --- Sheet 5: night (20..23) ---
    ("night", "美团外卖骑手（步行），黄色工衣和头盔，提保温外卖袋",
     dict(hair="short", hc="black", skin=3, top="jacket", tc=MEITUAN, reflect=True, helmet=MEITUAN,
          legs="pants", lc=C("2a2b30"), shoes=C("2a2a2e"), bag="foodbag", bagc=MEITUAN)),
    ("night", "饿了么外卖骑手（步行），蓝色工衣和头盔，提保温外卖袋",
     dict(hair="short", hc="black", skin=2, top="jacket", tc=ELEME, reflect=True, helmet=ELEME,
          legs="pants", lc=C("262932"), shoes=C("26282e"), bag="foodbag", bagc=ELEME)),
    ("night", "夜班技术员，深色连帽卫衣，深色长裤，斜挎包",
     dict(hair="short", hc="black", skin=2, top="hoodie", tc=C("2c2f37"),
          legs="pants", lc=C("3a3c42"), shoes=C("4a4a50"), bag="sling", bagc=C("1c1c20"), headphones=True)),
    ("night", "夜班巡逻保安，深藏青制服反光条，深色长裤",
     dict(hair="neat", hc="black", skin=3, top="jacket", tc=C("233044"), reflect=True,
          legs="pants", lc=C("1e2636"), shoes=C("1a1c20"))),
]


def joints(hip, thigh_deg, knee_deg):
    t = radians(thigh_deg)
    knee = (hip[0] + sin(t) * THIGH, hip[1] + cos(t) * THIGH)
    s = radians(thigh_deg - knee_deg)
    return knee, (knee[0] + sin(s) * SHIN, knee[1] + cos(s) * SHIN)


def leg2(d, hip, thigh_deg, knee_deg, colour, shoe, look, near):
    ankle = leg(d, hip, thigh_deg, knee_deg, colour, shoe, look, near)
    if look.get("pant_stripe"):
        knee, ankle = joints(hip, thigh_deg, knee_deg)
        sc = look["pant_stripe"] if near else shade(look["pant_stripe"], 0.78)
        d.line([(hip[0], hip[1] + 1), knee, (ankle[0], ankle[1] - 2)], fill=sc, width=1)
    return ankle


def arm2(d, shoulder, deg, elbow_deg, colour, skin, look):
    return arm(d, shoulder, deg, elbow_deg, colour, skin, look)


def big_pack(d, cx, sy, hy, c):
    d.rounded_rectangle([cx - 13, sy, cx - 3.5, hy + 1], radius=3, fill=c)
    d.rectangle([cx - 13, sy + 9, cx - 11.5, hy - 1], fill=shade(c, 0.72))
    d.line([(cx - 10, sy - 1), (cx - 7, sy - 1)], fill=shade(c, 0.6), width=1)
    d.line([(cx - 12, sy + 6), (cx - 5, sy + 6)], fill=shade(c, 1.25), width=1)


def crowd_torso_extras(d, cx, sy, hy, look):
    c = look["tc"]
    front = cx + 4.5
    if look.get("zip"):
        d.line([(front - 0.5, sy + 2), (front, hy + 1)], fill=shade(c, 0.72), width=1)
        d.rectangle([cx - 2, sy - 1, cx + 3.5, sy], fill=look.get("collar", shade(c, 0.8)))
        d.rectangle([cx - 4, hy, front, hy + 1.5], fill=look.get("collar", shade(c, 0.8)))
    if look.get("reflect"):
        d.rectangle([cx - 4.5, sy + 10, front + 0.5, sy + 11], fill=C("c9ccd2"))
    if look.get("hunch"):
        d.ellipse([cx - 6.5, sy - 1.5, cx + 1, sy + 6], fill=c)
        d.rectangle([cx - 6, sy + 2, cx - 4.5, sy + 6], fill=shade(c, 0.78))


def helmet(d, cx, top, c):
    d.chord([cx - 5.8, top - 2.2, cx + 5.4, top + 8.5], 160, 380, fill=c)
    d.rectangle([cx - 5.6, top + 2, cx - 2, top + 6.5], fill=c)
    d.rectangle([cx + 1.5, top + 2.5, cx + 5.5, top + 4.5], fill=C("2a3038"))
    d.line([(cx - 4, top - 1), (cx + 2, top - 1.5)], fill=shade(c, 1.12), width=1)
    d.line([(cx + 0.5, top + 8), (cx + 2.5, top + 10)], fill=C("2a2a2e"), width=1)


def held(d, look, hand):
    x, y = hand
    if look.get("hold") == "coffee":
        d.rectangle([x - 1, y - 5, x + 2, y + 1], fill=C("f4f1ea"))
        d.rectangle([x - 1, y - 3, x + 2, y - 1], fill=C("8a5a38"))
        d.rectangle([x - 1.5, y - 6, x + 2.5, y - 5.5], fill=C("3a2e2a"))
    elif look.get("hold") == "phone":
        d.rectangle([x - 0.5, y - 4, x + 1.5, y], fill=C("1c1e24"))
        d.point([(x + 1, y - 3)], fill=C("8fb8e0"))
    d.ellipse([x - 1.5, y - 1, x + 1.5, y + 2], fill=look["skin_c"])


def crowd_bag(d, cx, sy, hy, look, hand, phase):
    kind, c = look.get("bag"), look.get("bagc", (40, 40, 40))
    if kind == "laptop":
        sway = 0.8 * sin(phase)
        d.line([(cx + 2, sy), (cx - 2 + sway, hy - 4)], fill=shade(c, 0.7), width=1)
        d.rectangle([cx - 8 + sway, hy - 4, cx + 3 + sway, hy + 3], fill=c)
        d.line([(cx - 8 + sway, hy - 3), (cx + 3 + sway, hy - 3)], fill=shade(c, 0.72), width=1)
    elif kind == "foodbag":
        x, y = hand
        d.line([(x - 2, y), (x, y - 1), (x + 2, y)], fill=C("3a3a3a"), width=1)
        d.rectangle([x - 5, y + 1, x + 5, y + 10], fill=shade(c, 0.94))
        d.rectangle([x - 5, y + 1, x + 5, y + 2], fill=C("2a2a2e"))
        d.rectangle([x - 5, y + 9, x + 5, y + 10], fill=shade(c, 0.7))
        d.rectangle([x - 2, y + 4, x + 2, y + 6], fill=C("2a2a2e"))


def frame(look, f, stand=False):
    img = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    p = 2 * pi * f / FRAMES
    amp = look.get("amp", 17.0)
    hunch = look.get("hunch", 0)
    thigh_a, thigh_b = amp * cos(p), -amp * cos(p)
    k = amp / 17.0
    knee_a = 6 + 34 * k * max(0.0, -sin(p))
    knee_b = 6 + 34 * k * max(0.0, sin(p))
    bob = -1.2 * k * (1 - abs(cos(p)))
    if stand:
        p = pi / 2
        thigh_a, thigh_b, knee_a, knee_b, bob = 1.5, -1.5, 3.0, 3.0, 0.0
    hip = (CX, HIP_Y + bob)
    shoulder_y = hip[1] - 21 + hunch * 0.5
    head_top = shoulder_y - 12 + hunch * 0.5
    skin = look["skin_c"]
    sleeve = look.get("sleeve", look["tc"])
    swing = 0.8 if not hunch else 0.5
    arm2(d, (CX - 0.5, shoulder_y + 2), -swing * thigh_b, -14, shade(sleeve, 0.72), shade(skin, 0.85), look)
    leg2(d, (hip[0] - 0.5, hip[1]), thigh_b, knee_b, shade(look["lc"], 0.72), shade(look["shoes"], 0.75), look, False)
    if look.get("bag") == "backpack": bag(d, CX, shoulder_y, hip[1], look, None)
    if look.get("bag") == "bigpack": big_pack(d, CX, shoulder_y, hip[1], look["bagc"])
    leg2(d, hip, thigh_a, knee_a, look["lc"], look["shoes"], look, True)
    if look.get("pencil"):
        d.polygon([(CX - 5, hip[1] - 2), (CX + 4.5, hip[1] - 2), (CX + 5, hip[1] + 11), (CX - 5, hip[1] + 11)], fill=look["lc"])
        d.line([(CX + 1, hip[1] + 7), (CX + 1, hip[1] + 11)], fill=shade(look["lc"], 0.7), width=1)
    else:
        lower_garment(d, CX, hip[1], look)
    torso(d, CX, shoulder_y, hip[1], look, p)
    crowd_torso_extras(d, CX, shoulder_y, hip[1], look)
    if look.get("bag") == "sling": bag(d, CX, shoulder_y, hip[1], look, None)
    if look.get("bag") == "laptop": crowd_bag(d, CX, shoulder_y, hip[1], look, None, p)
    head(d, CX + 0.5 + hunch, head_top, look)
    if look.get("helmet"): helmet(d, CX + 0.5 + hunch, head_top, look["helmet"])
    shoulder = (CX + 0.5, shoulder_y + 2)
    if look.get("hold") == "coffee":
        hand = arm2(d, shoulder, 6 - 0.15 * thigh_a, 82, sleeve, skin, look)
        held(d, look, hand)
    elif look.get("hold") == "phone":
        hand = arm2(d, shoulder, 4, 128, sleeve, skin, look)
        held(d, look, hand)
    else:
        hand = arm2(d, shoulder, -swing * thigh_a, -16, sleeve, skin, look)
    if look.get("bag") in ("handbag", "tote", "briefcase"): bag(d, CX, shoulder_y, hip[1], look, hand)
    if look.get("bag") == "foodbag": crowd_bag(d, CX, shoulder_y, hip[1], look, hand, p)
    return outline(img)


def build():
    out = ROOT / "assets" / "people-real"
    out.mkdir(parents=True, exist_ok=True)
    meta = []
    sheet_count = len(CROWD) // 4
    for sheet in range(sheet_count):
        img = Image.new("RGBA", (CELL_W * FRAMES, CELL_H * 4), (0, 0, 0, 0))
        stand = Image.new("RGBA", (CELL_W, CELL_H * 4), (0, 0, 0, 0))
        for row in range(4):
            i = sheet * 4 + row
            kind, desc, base = CROWD[i]
            look = dict(base)
            look["skin_c"] = SKIN[look["skin"]]
            for f in range(FRAMES):
                img.paste(frame(look, f), (f * CELL_W, row * CELL_H))
            stand.paste(frame(look, 0, stand=True), (0, row * CELL_H))
            meta.append({"sheet": sheet, "row": row, "kind": kind, "desc": desc})
        img.save(out / f"crowd-walk-{sheet}.png", optimize=True)
        stand.save(out / f"crowd-stand-{sheet}.png", optimize=True)
        print("wrote", out / f"crowd-walk-{sheet}.png")
    (out / "crowd.json").write_text(json.dumps(meta, ensure_ascii=False, indent=1), encoding="utf-8")
    print("wrote", out / "crowd.json", len(meta), "characters")


if __name__ == "__main__":
    build()

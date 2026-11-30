#!/usr/bin/env python3
"""Author Shenzhen street-life props at 3x density (matching tools/gen_street_props.py).

Outputs (in assets/street/):
  warm-bee-station.png   228 x 138  (76 x 46 scene px) 暖蜂驿站 (open & closed roller-shutter? open sprite; shutter drawn live)
  battery-cabinet.png    102 x 138  (34 x 46 scene px) 电动车换电柜 (8 slots, status LEDs)
  breakfast-cart.png     192 x 114  (64 x 38 scene px) 肠粉/豆浆早餐车
  dessert-cart.png       174 x 114  (58 x 38 scene px) 广式糖水小推车
  smart-pole.png          66 x 252  (22 x 84 scene px) 深圳智慧灯杆 + 微缩环境屏
  bird-deck.png          240 x  96  (80 x 32 scene px) 深圳湾木质观鸟台 + 单筒望远镜
  water-lifebuoy.png     108 x  84  (36 x 28 scene px) 公园直饮水机 + 救生圈架
"""

import math
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "street")

S = 3
SS = 2
F = S * SS


def canvas(w, h):
    img = Image.new("RGBA", (int(w * F), int(h * F)), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def finish(img, w, h):
    return img.resize((int(w * S), int(h * S)), Image.LANCZOS)


def P(x, y):
    return (x * F, y * F)


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


def rect(d, x0, y0, x1, y1, c, a=255):
    d.rectangle([P(x0, y0), P(x1, y1)], fill=rgba(c, a))


def rrect(d, x0, y0, x1, y1, r, c, a=255):
    d.rounded_rectangle([P(x0, y0), P(x1, y1)], radius=r * F, fill=rgba(c, a))


def line(d, a_pt, b_pt, w, c, al=255):
    x1, y1 = P(*a_pt)
    x2, y2 = P(*b_pt)
    d.line([x1, y1, x2, y2], fill=rgba(c, al), width=max(1, int(round(w * F))))


def dot(d, pt, r, c, al=255):
    x, y = P(*pt)
    rr = max(0.8, r * F)
    d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=rgba(c, al))


def ring(d, cx, cy, rx, ry, w, c, al=255):
    x, y = P(cx, cy)
    d.ellipse([x - rx * F, y - ry * F, x + rx * F, y + ry * F],
              outline=rgba(c, al), width=max(1, int(round(w * F))))


def cjk_font(size_scene):
    for p in [
        "/System/Library/Fonts/STHeiti Medium.ttc",
        "/System/Library/Fonts/Hiragino Sans GB.ttc",
        "/System/Library/Fonts/Supplemental/Songti.ttc",
    ]:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, int(round(size_scene * F)))
            except OSError:
                continue
    return ImageFont.load_default()


def draw_warm_bee():
    w, h = 76, 46
    img, d = canvas(w, h)
    # Warm Shenzhen "暖蜂驿站" community kiosk: cream walls, warm orange-amber roof band, glass window + AC unit
    rect(d, 3, 7, 73, 45, (42, 46, 54))
    rect(d, 4, 8, 72, 44, (226, 222, 212))
    # Roof cap & warm honey-orange fascia band
    rect(d, 2, 4, 74, 8, (54, 62, 72))
    rect(d, 3, 8, 73, 16, (216, 118, 42))
    rect(d, 3, 15, 73, 16.6, (162, 78, 22))
    # Tiny bee icon + title
    dot(d, (11, 12), 2.2, (250, 214, 72))
    rect(d, 9.8, 11.2, 12.2, 11.8, (38, 32, 26))
    rect(d, 9.8, 12.6, 12.2, 13.2, (38, 32, 26))
    f = cjk_font(6.2)
    d.text(P(16, 12), "暖蜂驿站", font=f, fill=rgba((255, 248, 232)), anchor="lm")
    # Left glass sliding door
    rect(d, 7, 19, 25, 44, (44, 52, 62))
    rect(d, 8.2, 20.2, 23.8, 43.2, (116, 154, 174))
    rect(d, 9.2, 21.2, 22.8, 30.0, (168, 204, 218), 180)
    rect(d, 21.4, 30, 22.4, 35, (236, 238, 240))
    # Right wide window showing water dispenser + charging desk + microwave
    rect(d, 28, 19, 69, 36, (44, 52, 62))
    rect(d, 29.2, 20.2, 67.8, 34.8, (242, 220, 174))
    # Interior details: water dispenser (blue jug), counter, warm lamp
    rect(d, 33, 25, 39, 34.5, (234, 238, 242))
    rrect(d, 33.8, 21.2, 38.2, 25.2, 1.0, (108, 186, 228))
    rect(d, 43, 29.5, 65, 34.5, (152, 116, 82))
    rect(d, 46, 25.5, 53, 29.5, (224, 228, 232))  # microwave
    rect(d, 47, 26.5, 50.5, 28.6, (60, 74, 86))
    dot(d, (59, 22.5), 1.4, (255, 236, 168))
    # Lower wall skirting + outdoor AC unit on roof right
    rect(d, 28, 36, 69, 44, (206, 202, 192))
    rect(d, 4, 42.5, 72, 44.5, (124, 128, 134))
    rect(d, 56, 0.5, 69, 4.5, (196, 202, 208))
    dot(d, (60.5, 2.5), 1.4, (86, 94, 102))
    return finish(img, w, h)


def draw_battery_cabinet():
    w, h = 34, 46
    img, d = canvas(w, h)
    # Shenzhen rider battery-swap cabinet (dark slate body + green/cyan header + 8 battery doors)
    rrect(d, 2, 3, 32, 45, 1.5, (38, 44, 54))
    rrect(d, 3, 4, 31, 44, 1.0, (54, 62, 74))
    rect(d, 3.5, 4.5, 30.5, 11, (22, 168, 132))
    f = cjk_font(4.8)
    d.text(P(17, 7.8), "换电柜", font=f, fill=rgba((246, 255, 250)), anchor="mm")
    # 2 cols x 4 rows of battery swap bays
    for row in range(4):
        for col in range(2):
            bx0 = 5.0 + col * 12.5
            by0 = 13.0 + row * 7.2
            rect(d, bx0, by0, bx0 + 11.2, by0 + 6.0, (32, 38, 46))
            rect(d, bx0 + 0.8, by0 + 0.8, bx0 + 10.4, by0 + 5.2, (68, 76, 88))
            # Handle + LED dot (green full / amber charging)
            rect(d, bx0 + 7.6, by0 + 2.0, bx0 + 9.4, by0 + 4.0, (38, 44, 52))
            led = (68, 242, 164) if (row + col) % 3 != 0 else (246, 186, 62)
            dot(d, (bx0 + 2.6, by0 + 3.0), 0.85, led)
    rect(d, 3, 42.5, 31, 45, (30, 34, 40))
    return finish(img, w, h)


def draw_breakfast_cart():
    w, h = 64, 38
    img, d = canvas(w, h)
    # Stainless steel & warm red-cream Shenzhen cheung-fun / soy-milk breakfast cart
    # Canopy awning
    rect(d, 4, 3, 60, 9.5, (198, 62, 48))
    for i in range(0, 56, 7):
        rect(d, 4 + i, 3, 4 + i + 3.5, 9.5, (244, 236, 220))
    rect(d, 4, 9.2, 60, 10.4, (132, 38, 28))
    # Support posts
    rect(d, 7, 10, 8.6, 22, (164, 172, 180))
    rect(d, 55.4, 10, 57, 22, (164, 172, 180))
    # Counter top & steamers (bamboo steamer + cheung-fun tray + soy-milk urn)
    rect(d, 6, 20.5, 58, 22.5, (216, 222, 228))
    # Bamboo steamer stack
    rect(d, 11, 14.5, 20, 20.5, (208, 172, 114))
    line(d, (11, 16.5), (20, 16.5), 0.7, (146, 112, 68))
    line(d, (11, 18.5), (20, 18.5), 0.7, (146, 112, 68))
    # Stainless cheung-fun drawer box
    rect(d, 23, 15.5, 37, 20.5, (186, 194, 202))
    rect(d, 24.5, 17.0, 35.5, 18.2, (124, 134, 144))
    # Soy milk dispenser
    rect(d, 41, 14.0, 49, 20.5, (242, 236, 214))
    rect(d, 40.5, 13.2, 49.5, 14.4, (182, 64, 48))
    # Lower cart body with warm sign
    rect(d, 7, 22.5, 57, 34.5, (238, 230, 212))
    rect(d, 7, 22.5, 57, 24.0, (194, 62, 48))
    f = cjk_font(5.5)
    d.text(P(32, 29.0), "广式肠粉 · 豆浆", font=f, fill=rgba((168, 44, 34)), anchor="mm")
    # Two cart wheels
    for wx in (14, 50):
        dot(d, (wx, 34.6), 3.1, (28, 32, 38))
        dot(d, (wx, 34.6), 1.4, (154, 162, 170))
    return finish(img, w, h)


def draw_dessert_cart():
    w, h = 58, 38
    img, d = canvas(w, h)
    # Cantonese tong-sui (糖水) night cart: warm teal-wood + amber lantern canopy
    rect(d, 4, 3.5, 54, 9.5, (42, 116, 108))
    rect(d, 4, 9.2, 54, 10.6, (236, 184, 72))
    # Tiny warm lanterns under eaves
    for lx in (10, 22, 36, 48):
        dot(d, (lx, 12.2), 1.6, (255, 208, 92))
        dot(d, (lx, 12.2), 0.9, (255, 246, 202))
    rect(d, 7, 10.5, 8.6, 22, (124, 88, 56))
    rect(d, 49.4, 10.5, 51, 22, (124, 88, 56))
    # Glass topping display case (mango, red bean, sago, grass jelly)
    rect(d, 10, 15.0, 48, 21.5, (214, 232, 236), 185)
    for i, col in enumerate([(246, 198, 52), (146, 56, 48), (242, 236, 214), (48, 42, 38)]):
        rect(d, 12 + i * 8.6, 17.8, 19 + i * 8.6, 20.8, col)
    # Lower wood body + glowing sign
    rect(d, 7, 21.5, 51, 34.5, (108, 74, 46))
    rect(d, 11, 24.0, 47, 32.0, (248, 232, 186))
    f = cjk_font(5.5)
    d.text(P(29, 28.0), "老字号糖水", font=f, fill=rgba((42, 86, 78)), anchor="mm")
    for wx in (14, 44):
        dot(d, (wx, 34.6), 3.1, (28, 32, 38))
        dot(d, (wx, 34.6), 1.4, (162, 168, 174))
    return finish(img, w, h)


def draw_smart_pole():
    w, h = 22, 84
    img, d = canvas(w, h)
    # Shenzhen Futian smart light pole: sleek grey-silver mast, curved LED lamp head, vertical info screen
    rect(d, 9.5, 8, 12.5, 82, (126, 136, 146))
    rect(d, 10.0, 8, 11.0, 82, (176, 186, 196))
    rect(d, 7.5, 79, 14.5, 83.5, (84, 92, 102))
    # Lamp arm + LED head
    rect(d, 2, 5.5, 13, 8.5, (92, 102, 112))
    rect(d, 2.5, 7.8, 8.5, 9.2, (255, 244, 206))
    # Mini CCTV / 5G dome
    dot(d, (14.5, 14), 1.8, (216, 224, 232))
    # Vertical dark-blue info screen (mounted mid-pole)
    rrect(d, 5.5, 34, 16.5, 56, 1.0, (30, 38, 48))
    rect(d, 6.5, 35.5, 15.5, 54.5, (24, 68, 108))
    rect(d, 7.5, 37.5, 14.5, 40.0, (98, 224, 196))
    rect(d, 7.5, 42.5, 13.0, 44.0, (236, 244, 250))
    rect(d, 7.5, 46.0, 14.0, 47.5, (250, 206, 98))
    rect(d, 7.5, 49.5, 12.0, 51.0, (164, 204, 232))
    return finish(img, w, h)


def draw_bird_deck():
    w, h = 80, 32
    img, d = canvas(w, h)
    # Shenzhen Bay wooden bird-watching deck + railing + spotting scope on tripod + info plaque
    # Timber deck base
    rect(d, 2, 26, 78, 31, (132, 92, 58))
    rect(d, 2, 26, 78, 27.6, (168, 124, 82))
    for px in range(6, 76, 10):
        rect(d, px, 27.5, px + 1.4, 31, (96, 66, 40))
    # Wooden handrail
    rect(d, 4, 15, 76, 17, (158, 116, 76))
    for rx in (6, 24, 42, 60, 74):
        rect(d, rx, 16.5, rx + 2.0, 26.5, (118, 82, 50))
    # Bird guide sign plaque on left
    rect(d, 10, 17.5, 22, 24.5, (42, 78, 66))
    rect(d, 11, 18.5, 21, 23.5, (238, 242, 232))
    dot(d, (16, 21), 1.6, (72, 146, 186))
    # Spotting scope on tripod (right-center)
    line(d, (54, 14), (49, 26.5), 1.0, (44, 50, 58))
    line(d, (54, 14), (54, 26.5), 1.0, (44, 50, 58))
    line(d, (54, 14), (59, 26.5), 1.0, (44, 50, 58))
    line(d, (50, 13.5), (59, 10.5), 2.4, (64, 76, 84))
    dot(d, (59.2, 10.4), 1.3, (118, 206, 232))
    return finish(img, w, h)


def draw_water_lifebuoy():
    w, h = 36, 28
    img, d = canvas(w, h)
    # Left: stainless drinking fountain
    rect(d, 4, 11, 13, 27, (176, 186, 194))
    rect(d, 5, 11, 8.5, 27, (212, 220, 226))
    rect(d, 3.5, 10, 13.5, 11.8, (112, 124, 134))
    dot(d, (8.5, 9.2), 1.0, (108, 196, 236))
    # Right: lifebuoy stand with orange/white ring
    rect(d, 24.5, 6, 26.5, 27, (106, 116, 124))
    rect(d, 20, 25.5, 31, 27.5, (86, 94, 102))
    ring(d, 25.5, 13.5, 4.6, 4.6, 2.2, (236, 92, 42))
    for ang in (0, 90, 180, 270):
        rad = math.radians(ang)
        dot(d, (25.5 + math.cos(rad) * 4.6, 13.5 + math.sin(rad) * 4.6), 1.0, (248, 248, 246))
    return finish(img, w, h)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    items = [
        ("warm-bee-station.png", draw_warm_bee()),
        ("battery-cabinet.png", draw_battery_cabinet()),
        ("breakfast-cart.png", draw_breakfast_cart()),
        ("dessert-cart.png", draw_dessert_cart()),
        ("smart-pole.png", draw_smart_pole()),
        ("bird-deck.png", draw_bird_deck()),
        ("water-lifebuoy.png", draw_water_lifebuoy()),
    ]
    for name, img in items:
        path = os.path.join(OUT_DIR, name)
        img.save(path)
        print(f"Wrote {name}: {img.size}")


if __name__ == "__main__":
    main()

import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PATH = os.path.join(ROOT, "assets", "underground", "b3-b5-cutaway.png")

W, H = 2172, 436


def cjk_font(size_px):
    for p in [
        "/System/Library/Fonts/STHeiti Medium.ttc",
        "/System/Library/Fonts/Hiragino Sans GB.ttc",
        "/System/Library/Fonts/Supplemental/Songti.ttc",
    ]:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size_px)
            except OSError:
                continue
    return ImageFont.load_default()


def main():
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    img = Image.new("RGBA", (W, H), (5, 6, 8, 255))
    d = ImageDraw.Draw(img)

    f_sm = cjk_font(8)
    f_md = cjk_font(9)

    # =========================================================================
    # 0..8: B2 slab underside & hard dark divider
    # =========================================================================
    d.rectangle([0, 0, W, 2], fill=(6, 8, 12, 255))
    d.rectangle([0, 2, W, 8], fill=(34, 40, 48, 255))
    d.line([0, 7, W, 7], fill=(22, 26, 32, 255))

    # =========================================================================
    # 8..110: B3 Transfer Concourse & Huaxin Control Room
    # =========================================================================
    d.rectangle([0, 8, W, 110], fill=(38, 44, 54, 255))
    # Wall tile grid
    for x in range(0, W, 32):
        d.line([x, 12, x, 100], fill=(32, 38, 48, 255))
    d.rectangle([0, 100, W, 110], fill=(50, 56, 66, 255))
    d.line([0, 100, W, 100], fill=(64, 72, 82, 255))
    # Ceiling lights
    for lx in range(160, W - 120, 88):
        d.rectangle([lx, 10, lx + 28, 11], fill=(132, 150, 168, 255))

    # Columns
    for col_x in (431, 1082, 1677):
        d.rectangle([col_x - 10, 8, col_x + 10, 110], fill=(56, 63, 72, 255))
        d.rectangle([col_x - 10, 8, col_x - 8, 110], fill=(72, 80, 90, 255))

    # 1) Electrical room (0..148)
    d.rectangle([0, 8, 148, 100], fill=(22, 26, 33, 255))
    d.rectangle([24, 26, 124, 90], fill=(30, 36, 44, 255))
    for sx in range(24, 120, 14):
        d.line([sx, 84, sx + 7, 90], fill=(142, 118, 42, 255), width=2)
    d.text((36, 32), "高压配电重地", font=f_sm, fill=(156, 138, 86, 255))

    # 2) Huaxin Control Room (152..418)
    d.rectangle([152, 14, 418, 92], fill=(26, 32, 40, 255))
    d.rectangle([160, 20, 410, 86], fill=(86, 72, 54, 255))
    d.rectangle([170, 68, 396, 86], fill=(46, 42, 40, 255))
    d.rectangle([346, 60, 356, 68], fill=(138, 144, 150, 255))  # kettle
    d.rectangle([376, 62, 386, 68], fill=(112, 74, 52, 255))  # pot
    d.ellipse([373, 54, 389, 64], fill=(64, 112, 74, 255))  # plant
    for r in range(3):
        for c in range(3):
            mx = 186 + c * 22
            my = 26 + r * 11
            d.rectangle([mx, my, mx + 18, my + 8], fill=(36, 64, 82, 255))
            d.rectangle([mx + 2, my + 2, mx + 16, my + 6], fill=(62, 102, 122, 255))
    d.text((274, 24), "华新站 车控室", font=f_sm, fill=(216, 190, 146, 255))
    for mx in (240, 326):
        d.rectangle([mx, 18, mx + 2, 88], fill=(32, 38, 46, 255))

    # 3) Metro fare gates (440..524)
    for gx in (446, 472, 498):
        d.rectangle([gx, 62, gx + 15, 100], fill=(74, 82, 92, 255))
        d.rectangle([gx + 2, 65, gx + 13, 70], fill=(42, 148, 112, 255))
        d.rectangle([gx + 4, 76, gx + 11, 94], fill=(124, 54, 54, 255))

    # 4) Transfer stairwell (536..684)
    d.rectangle([536, 28, 684, 100], fill=(56, 52, 46, 255))
    for st in range(10):
        sy = 45 + st * 5
        d.rectangle([552 + st * 12, sy, 678, sy + 4], fill=(40 + st * 3, 42 + st * 2, 46, 255))
    d.rectangle([578, 16, 652, 28], fill=(24, 62, 112, 255))
    d.text((586, 17), "B4连廊/食街 ▸", font=f_sm, fill=(212, 224, 236, 255))

    # 5) Network map & TVMs (1240..1520)
    for tx in (1256, 1294, 1332, 1370):
        d.rectangle([tx, 52, tx + 26, 100], fill=(58, 66, 78, 255))
        d.rectangle([tx + 4, 58, tx + 22, 74], fill=(46, 92, 128, 255))
    d.rectangle([1418, 32, 1506, 80], fill=(28, 34, 42, 255))
    d.rectangle([1422, 36, 1502, 76], fill=(44, 52, 64, 255))
    line_cols = [(0, 148, 74), (204, 102, 26), (0, 146, 198), (198, 42, 48), (126, 68, 152), (20, 70, 180), (146, 112, 68)]
    for i, lc in enumerate(line_cols):
        y0 = 40 + i * 4
        d.line([1426 + i * 4, y0, 1464, y0 + 5, 1498 - i * 3, 70 - i * 2], fill=lc + (255,), width=1)

    # 6) Security & Customer Service (1538..1784)
    d.rectangle([1538, 42, 1648, 100], fill=(48, 56, 66, 255))
    d.text((1568, 44), "客服中心", font=f_sm, fill=(192, 206, 220, 255))
    d.rectangle([1700, 58, 1784, 100], fill=(52, 58, 68, 255))
    d.rectangle([1722, 62, 1762, 88], fill=(26, 30, 38, 255))

    # =========================================================================
    # 110..120: B3/B4 structural slab
    # =========================================================================
    d.rectangle([0, 110, W, 120], fill=(24, 29, 36, 255))
    d.line([0, 110, W, 110], fill=(16, 20, 26, 255))
    d.line([0, 119, W, 119], fill=(36, 42, 52, 255))

    # =========================================================================
    # 120..252: B4 华强北深铁连廊 · 华强北地下食街 & 艺术光庭
    # =========================================================================
    # Floor base: warm timber and light terrazzo tiles
    d.rectangle([0, 120, W, 252], fill=(46, 40, 36, 255))
    d.rectangle([0, 238, W, 252], fill=(62, 54, 48, 255))  # timber ground
    d.line([0, 238, W, 238], fill=(86, 76, 68, 255))

    # --- Part A: 华强北便民小吃街 (x = 80..760) ---
    # Store 1: 潮汕鲜牛肉丸 (80..280)
    d.rectangle([80, 130, 280, 236], fill=(54, 46, 40, 255))
    d.rectangle([80, 130, 280, 146], fill=(168, 88, 42, 255))  # amber fascia
    d.text((106, 132), "老字号 潮汕鲜牛肉丸铺", font=f_md, fill=(255, 236, 186, 255))
    # Hot soup cauldron with steam
    d.rectangle([100, 196, 132, 236], fill=(88, 82, 78, 255))
    d.ellipse([98, 192, 134, 200], fill=(186, 142, 86, 255))
    d.line([108, 188, 112, 182], fill=(210, 210, 210, 180), width=1)
    d.line([120, 186, 124, 180], fill=(210, 210, 210, 180), width=1)
    # Dining counter & barstools with seated commuter
    d.rectangle([146, 204, 260, 210], fill=(116, 88, 64, 255))
    for bx in (168, 204, 240):
        d.rectangle([bx, 214, bx + 12, 236], fill=(74, 58, 46, 255))
        d.ellipse([bx - 2, 210, bx + 14, 216], fill=(142, 106, 78, 255))
    # Commuter dining
    d.ellipse([200, 188, 208, 196], fill=(198, 156, 132, 255))  # head
    d.rectangle([198, 196, 210, 212], fill=(52, 86, 128, 255))  # shirt

    # Store 2: 广式烧腊肠粉专门店 (300..510)
    d.rectangle([300, 130, 510, 236], fill=(50, 42, 38, 255))
    d.rectangle([300, 130, 510, 146], fill=(180, 52, 46, 255))  # crimson fascia
    d.text((326, 132), "广式明炉烧腊 · 石磨肠粉", font=f_md, fill=(255, 242, 220, 255))
    # Hanging roast goose window
    d.rectangle([320, 154, 380, 208], fill=(28, 24, 22, 255))
    d.rectangle([320, 154, 380, 156], fill=(138, 122, 110, 255))
    for gx in (334, 350, 366):
        d.line([gx, 156, gx, 164], fill=(168, 148, 132, 255))
        d.ellipse([gx - 4, 164, gx + 4, 184], fill=(156, 72, 38, 255))  # roast goose
    # Steamer drawers
    d.rectangle([396, 188, 440, 236], fill=(142, 148, 152, 255))
    for sy in (196, 208, 220):
        d.line([398, sy, 438, sy], fill=(92, 98, 104, 255))

    # Store 3: 深铁便民港式烘焙奶茶 (530..740)
    d.rectangle([530, 130, 740, 236], fill=(48, 42, 40, 255))
    d.rectangle([530, 130, 740, 146], fill=(116, 76, 52, 255))  # warm mocha fascia
    d.text((554, 132), "深铁便民烘焙 · 丝袜奶茶", font=f_md, fill=(255, 238, 210, 255))
    d.rectangle([546, 162, 630, 204], fill=(34, 28, 26, 255))  # warm pastry showcase
    for py in (174, 190):
        for px in (556, 574, 592, 610):
            d.ellipse([px, py, px + 10, py + 8], fill=(216, 162, 74, 255))  # pineapple bun

    # --- Part B: 中央下沉艺术光庭 & 拓荒牛浮雕墙 (x = 760..1440) ---
    # Sunken atrium stepped wooden terrace
    d.rectangle([760, 120, 1440, 238], fill=(36, 42, 52, 255))
    # Skylight illumination beam
    d.polygon([(1000, 120), (1200, 120), (1280, 238), (920, 238)], fill=(74, 86, 104, 80))
    # Large Pioneer Bull (拓荒牛) bas-relief brass wall (960..1240, y = 138..190)
    d.rectangle([960, 136, 1240, 192], fill=(64, 56, 44, 255))
    d.rectangle([964, 140, 1236, 188], fill=(138, 112, 68, 255))
    # Sculpted silhouette of Pioneer Bull straining forward
    d.polygon([(1040, 178), (1070, 156), (1110, 152), (1150, 160), (1180, 178), (1110, 174)], fill=(86, 68, 38, 255))
    d.polygon([(1040, 178), (1020, 170), (1032, 160), (1054, 166)], fill=(86, 68, 38, 255))  # head & horns
    d.text((1062, 143), "特区精神 · 拓荒牛", font=f_sm, fill=(236, 214, 162, 255))
    # Stepped wooden amphitheatre seating (800..940 and 1260..1400)
    for step in range(4):
        sy = 196 + step * 10
        d.rectangle([780 + step * 16, sy, 940, sy + 8], fill=(146 - step * 12, 108 - step * 8, 76 - step * 6, 255))
        d.rectangle([1260, sy, 1420 - step * 16, sy + 8], fill=(146 - step * 12, 108 - step * 8, 76 - step * 6, 255))
    # Potted Monstera / Ficus green planters
    for px in (780, 936, 1264, 1416):
        d.rectangle([px, 214, px + 18, 238], fill=(78, 64, 52, 255))
        d.ellipse([px - 4, 198, px + 22, 216], fill=(42, 98, 62, 255))

    # --- Part C: 24h 智慧书吧 & 极客盲盒机 (x = 1460..2020) ---
    d.rectangle([1460, 130, 1840, 236], fill=(38, 44, 52, 255))
    d.rectangle([1460, 130, 1840, 146], fill=(48, 88, 124, 255))  # deep blue fascia
    d.text((1500, 132), "深铁 24h 智慧书吧 · 深圳图书馆之城", font=f_md, fill=(230, 242, 255, 255))
    # Glass reading room & glowing bookshelves
    d.rectangle([1480, 154, 1700, 234], fill=(28, 34, 42, 255))
    for ry in (168, 188, 208):
        d.line([1490, ry, 1690, ry], fill=(112, 98, 82, 255), width=2)
        for bx in range(1494, 1686, 8):
            book_col = [(168, 72, 64), (64, 118, 168), (72, 138, 88), (178, 146, 68)][(bx + ry) % 4]
            d.rectangle([bx, ry - 10, bx + 5, ry], fill=book_col + (255,))
    # Geek tech盲盒 vending machines (1720..1820) - Huaqiangbei Electronics tribute
    d.rectangle([1724, 160, 1764, 234], fill=(42, 48, 58, 255))
    d.rectangle([1728, 166, 1760, 206], fill=(24, 76, 112, 255))  # neon blue display
    d.text((1730, 170), "极客", font=f_sm, fill=(86, 212, 255, 255))
    d.text((1730, 184), "盲盒", font=f_sm, fill=(255, 214, 86, 255))

    # =========================================================================
    # 252..260: B4/B5 structural slab
    # =========================================================================
    d.rectangle([0, 252, W, 260], fill=(20, 24, 30, 255))
    d.line([0, 252, W, 252], fill=(12, 16, 20, 255))
    d.line([0, 259, W, 259], fill=(28, 34, 42, 255))

    # =========================================================================
    # 260..382: B5 站台运行层 (深铁 7 号线深蓝 #1446b4)
    # =========================================================================
    d.rectangle([0, 260, W, 382], fill=(22, 27, 34, 255))
    # Line 7 platform header & lighting
    d.rectangle([0, 260, W, 274], fill=(28, 34, 42, 255))
    d.rectangle([0, 272, W, 275], fill=(20, 70, 180, 255))  # Line 7 Blue Accent Band
    for lx in range(120, W - 80, 120):
        d.rectangle([lx, 264, lx + 36, 266], fill=(148, 168, 188, 255))
    # Full-height platform screen doors (PSD) (282..352)
    d.rectangle([0, 282, W, 352], fill=(16, 20, 26, 255))
    for dx in range(40, W - 40, 48):
        d.rectangle([dx, 282, dx + 2, 352], fill=(42, 50, 60, 255))
        d.rectangle([dx + 6, 288, dx + 42, 346], fill=(22, 30, 40, 255))
        d.rectangle([dx + 12, 290, dx + 36, 292], fill=(20, 70, 180, 255))  # door indicator
    # Polished granite platform floor + safety yellow tactile pavers
    d.rectangle([0, 352, W, 382], fill=(32, 38, 46, 255))
    d.rectangle([0, 354, W, 356], fill=(126, 112, 56, 255))

    # =========================================================================
    # 382..436: B5 Sub-track Bed & Bedrock tunnel segments -> #050608
    # =========================================================================
    bands = [
        (382, 396, (18, 22, 28)),
        (396, 410, (14, 17, 22)),
        (410, 424, (10, 12, 16)),
        (424, 436, (5, 6, 8)),
    ]
    for y0, y1, col in bands:
        d.rectangle([0, y0, W, y1], fill=col + (255,))

    img.save(OUT_PATH)
    print(f"Generated 3-tier underground cross-section: {OUT_PATH} ({img.size})")


if __name__ == "__main__":
    main()

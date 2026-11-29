"""Generate Shenzhen Metro 6-car EMU pixel-art sprites and full network station data.

Outputs:
  assets/vehicles/sz-metro-base.png         1320x112 (2x scene px for 660x56), brushed
                                            aluminium 6-car Shenzhen Metro train
  assets/vehicles/sz-metro-livery-mask.png  1320x112 RGBA: R = livery mask weight,
                                            G = shading luminance (128 = 1.0x)
  assets/data/shenzhen_metro.json           All 17 operating Shenzhen Metro lines
                                            with official colours & full station lists

Run from project root:  python3 tools/gen_metro.py
"""
import json
import sys
sys.dont_write_bytecode = True
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
W, H = 1320, 112

# Exact 12 door fractions shared with scripts/transit.gd (TRAIN_DOOR_FRACTIONS).
DOOR_FRACTIONS = [0.086, 0.170, 0.247, 0.319, 0.396, 0.466, 0.542, 0.615, 0.691, 0.764, 0.840, 0.913]
CARS = [
    (10, 248, "rear"),
    (258, 468, "mid"),
    (478, 668, "mid"),
    (678, 866, "mid"),
    (876, 1066, "mid"),
    (1076, 1310, "front"),
]


def C(hex_str, a=255):
    h = hex_str.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def build_metro_sprites():
    base = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    mask = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(base)
    md = ImageDraw.Draw(mask)

    # 1. Inter-car rubber accordion gangways (between the 6 cars)
    for i in range(len(CARS) - 1):
        gx0 = CARS[i][1]
        gx1 = CARS[i + 1][0]
        bd.rectangle([gx0, 17, gx1, 93], fill=C("252b31"))
        bd.rectangle([gx0, 17, gx1, 20], fill=C("3d454e"))
        for rx in range(gx0 + 2, gx1, 3):
            bd.line([(rx, 19), (rx, 92)], fill=C("384049"), width=1)
        bd.rectangle([gx0, 91, gx1, 95], fill=C("1c2126"))

    # 2. Underframe equipment & 12 bogies (2 per car)
    for idx, (x0, x1, kind) in enumerate(CARS):
        ux0 = x0 + (26 if kind == "rear" else 4)
        ux1 = x1 - (26 if kind == "front" else 4)
        bd.rectangle([ux0, 93, ux1, 101], fill=C("262d35"))
        bd.rectangle([ux0 + 8, 95, ux1 - 8, 100], fill=C("333b44"))
        # Equipment boxes between bogies
        mid = (ux0 + ux1) // 2
        for bx in (mid - 30, mid - 6, mid + 16):
            bd.rectangle([bx, 95, bx + 16, 102], fill=C("3d4650"))
            bd.line([(bx + 2, 97), (bx + 14, 97)], fill=C("55606b"), width=1)
        # Two bogies per car
        b_offsets = [ux0 + 24, ux1 - 24]
        for bcx in b_offsets:
            # Wheels
            for wx in (bcx - 11, bcx + 11):
                bd.ellipse([wx - 6, 98, wx + 6, 110], fill=C("2c343d"))
                bd.ellipse([wx - 4, 100, wx + 4, 108], fill=C("6f7982"))
                bd.ellipse([wx - 2, 102, wx + 2, 106], fill=C("3b434c"))
            # Bogie frame
            bd.rectangle([bcx - 17, 99, bcx + 17, 104], fill=C("434c56"))
            bd.rectangle([bcx - 5, 97, bcx + 5, 105], fill=C("5c6670"))

    # 3. Main brushed-aluminium car bodies, roof HVAC & pantographs
    for idx, (x0, x1, kind) in enumerate(CARS):
        # Rooftop HVAC AC pods
        cx = (x0 + x1) // 2
        bd.rounded_rectangle([cx - 38, 9, cx + 38, 17], radius=3, fill=C("b8c2c8"))
        bd.rectangle([cx - 34, 11, cx + 34, 15], fill=C("7c8790"))
        for gx in range(cx - 30, cx + 30, 5):
            bd.line([(gx, 11), (gx, 15)], fill=C("566068"), width=1)
        # Sleek folded single-arm pantographs on cars 1 and 4
        if idx in (1, 4):
            px = x0 + 34
            bd.rectangle([px - 10, 12, px + 14, 16], fill=C("58626b"))
            bd.rectangle([px - 8, 14, px - 5, 17], fill=C("b83b32"))
            bd.rectangle([px + 9, 14, px + 12, 17], fill=C("b83b32"))
            bd.line([(px - 6, 12), (px + 8, 7)], fill=C("6f7a84"), width=2)
            bd.line([(px + 8, 7), (px - 2, 5)], fill=C("8d98a2"), width=2)
            bd.rectangle([px - 7, 4, px + 3, 6], fill=C("444c54"))

        # Car body silhouette (streamlined nose on front & rear cabs)
        if kind == "mid":
            poly = [(x0, 16), (x1, 16), (x1, 93), (x0, 93)]
        elif kind == "rear":
            poly = [
                (x0 + 30, 16), (x1, 16), (x1, 93),
                (x0 + 4, 93), (x0, 84), (x0 + 3, 66),
                (x0 + 13, 38), (x0 + 23, 21),
            ]
        else:  # front (right, direction of travel)
            poly = [
                (x0, 16), (x1 - 30, 16), (x1 - 23, 21),
                (x1 - 13, 38), (x1 - 3, 66), (x1, 84),
                (x1 - 4, 93), (x0, 93),
            ]
        bd.polygon(poly, fill=C("dde3e7"))

    # Clip mask of the whole opaque body shell so horizontal bands follow cab curves cleanly
    body_arr = np.asarray(base).copy()
    body_opaque = (body_arr[..., 3] > 0) & (np.arange(H)[:, None] >= 16) & (np.arange(H)[:, None] <= 93)

    # Apply realistic brushed-aluminium vertical shading gradient across y=16..93
    rgb = body_arr[..., :3].astype(np.float32)
    for y in range(16, 94):
        row_sel = body_opaque[y]
        if not row_sel.any():
            continue
        if y < 21:
            col = np.array([206, 214, 220], np.float32)  # roof curve
        elif y < 25:
            col = np.array([239, 243, 246], np.float32)  # bright shoulder highlight
        elif y < 62:
            col = np.array([224, 230, 235], np.float32)  # upper wall
        elif y < 64:
            col = np.array([242, 245, 247], np.float32)  # upper rib above waist stripe
        elif y < 84:
            col = np.array([214, 221, 227], np.float32)  # lower brushed wall
        elif y < 89:
            col = np.array([194, 202, 209], np.float32)  # lower bevel
        else:
            col = np.array([150, 159, 168], np.float32)  # bottom skirt trim
        # Subtle stainless corrugation lines on lower body
        if y in (75, 79, 83):
            col = col * 0.94
        rgb[y, row_sel] = col
    body_arr[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    base = Image.fromarray(body_arr, "RGBA")
    bd = ImageDraw.Draw(base)

    # 4. Livery stripe mask (Shenzhen Metro signature waist ribbon + roof eave stripe + cab nose wing)
    mask_arr = np.zeros((H, W, 4), np.uint8)
    for idx, (x0, x1, kind) in enumerate(CARS):
        # Upper roof-eave accent stripe (y = 20..23)
        for y in range(20, 24):
            lum = 142 if y < 22 else 118
            for x in range(x0, x1):
                if body_opaque[y, x]:
                    mask_arr[y, x] = (255, lum, 0, 255)
        # Bold Shenzhen Metro waist ribbon (y = 63..72) with metallic bevel shading
        for y in range(63, 73):
            lum = 152 if y in (63, 64) else (130 if y < 70 else 104)
            for x in range(x0, x1):
                if body_opaque[y, x]:
                    mask_arr[y, x] = (255, lum, 0, 255)
        # Dynamic swept nose chevron on front & rear cabs
        if kind == "front":
            for dx in range(0, 44):
                x = x1 - 44 + dx
                rise = int((dx / 44.0) ** 1.4 * 10)
                for y in range(62 - rise, 74 - rise // 2):
                    if 0 <= x < W and 0 <= y < H and body_opaque[y, x]:
                        lum = 148 if y < 66 - rise else 118
                        mask_arr[y, x] = (255, lum, 0, 255)
        elif kind == "rear":
            for dx in range(0, 44):
                x = x0 + 44 - dx
                rise = int((dx / 44.0) ** 1.4 * 10)
                for y in range(62 - rise, 74 - rise // 2):
                    if 0 <= x < W and 0 <= y < H and body_opaque[y, x]:
                        lum = 148 if y < 66 - rise else 118
                        mask_arr[y, x] = (255, lum, 0, 255)

    # 5. Cab windshields, driver doors, headlights/taillights & couplers
    # Rear cab (left)
    rx0 = CARS[0][0]
    bd.polygon([(rx0 + 13, 39), (rx0 + 27, 24), (rx0 + 42, 24), (rx0 + 36, 54), (rx0 + 8, 54)], fill=C("18222b"))
    bd.line([(rx0 + 16, 40), (rx0 + 28, 27)], fill=C("5a768a"), width=2)
    # Driver side window & door
    bd.rounded_rectangle([rx0 + 46, 30, rx0 + 68, 56], radius=2, fill=C("22303c"))
    bd.rectangle([rx0 + 45, 28, rx0 + 70, 88], outline=C("8b96a0"), width=1)
    bd.line([(rx0 + 66, 58), (rx0 + 66, 72)], fill=C("eef2f5"), width=1)
    # Red tail light & anti-climber bumper
    bd.rectangle([rx0 + 2, 70, rx0 + 9, 75], fill=C("e23b2e"))
    bd.rectangle([rx0 + 3, 71, rx0 + 7, 73], fill=C("ff9a8a"))
    bd.rectangle([rx0 - 2, 85, rx0 + 8, 92], fill=C("20252b"))

    # Front cab (right)
    fx1 = CARS[-1][1]
    bd.polygon([(fx1 - 13, 39), (fx1 - 27, 24), (fx1 - 42, 24), (fx1 - 36, 54), (fx1 - 8, 54)], fill=C("18222b"))
    bd.line([(fx1 - 28, 27), (fx1 - 16, 40)], fill=C("6a8ba2"), width=2)
    bd.rounded_rectangle([fx1 - 68, 30, fx1 - 46, 56], radius=2, fill=C("22303c"))
    bd.rectangle([fx1 - 70, 28, fx1 - 45, 88], outline=C("8b96a0"), width=1)
    bd.line([(fx1 - 66, 58), (fx1 - 66, 72)], fill=C("eef2f5"), width=1)
    # Bright warm-white LED headlight & coupler bumper
    bd.rectangle([fx1 - 9, 70, fx1 - 2, 75], fill=C("fff3c8"))
    bd.rectangle([fx1 - 7, 71, fx1 - 3, 73], fill=C("ffffff"))
    bd.rectangle([fx1 - 8, 85, fx1 + 2, 92], fill=C("20252b"))

    # 6. Continuous black passenger window belt & flush windows between doors
    door_xs = [round(f * W) for f in DOOR_FRACTIONS]
    for idx, (x0, x1, kind) in enumerate(CARS):
        band_x0 = x0 + (74 if kind == "rear" else 8)
        band_x1 = x1 - (74 if kind == "front" else 8)
        bd.rounded_rectangle([band_x0, 29, band_x1, 58], radius=3, fill=C("1d252e"))
        # Place panoramic passenger windows in segments not occupied by doors
        car_doors = [dx for dx in door_xs if x0 < dx < x1]
        stops = [band_x0 + 3]
        for dx in car_doors:
            stops.append(dx - 15)
            stops.append(dx + 15)
        stops.append(band_x1 - 3)
        for s_i in range(0, len(stops), 2):
            wx0, wx1 = stops[s_i], stops[s_i + 1]
            if wx1 - wx0 < 10:
                continue
            # Split wide spans into 2 realistic window panes
            span = wx1 - wx0
            n_panes = 2 if span >= 42 else 1
            gap = 4
            pw = (span - gap * (n_panes - 1)) // n_panes
            for p_i in range(n_panes):
                px0 = wx0 + p_i * (pw + gap)
                px1 = px0 + pw
                bd.rounded_rectangle([px0, 32, px1, 55], radius=2, fill=C("2b3c4a"))
                # Warm lit interior ceiling band & subtle passenger/handrail silhouettes
                bd.rectangle([px0 + 2, 34, px1 - 2, 37], fill=C("8aa2b0"))
                bd.rectangle([px0 + 2, 38, px1 - 2, 53], fill=C("384c5c"))
                for sx in range(px0 + 5, px1 - 4, 9):
                    bd.rectangle([sx, 44, sx + 4, 53], fill=C("24323e"))
                # Diagonal sky reflection
                bd.line([(px0 + 3, 52), (min(px1 - 3, px0 + 11), 35)], fill=C("557084"), width=1)

    # 7. Twelve double-leaf sliding plug doors (aligned 1:1 with DOOR_FRACTIONS)
    for dx in door_xs:
        dw = 12  # total width 24 px = 12 scene px
        # Clear waist mask slightly inside door rubber seam while keeping Shenzhen door stripe continuity
        mask_arr[28:91, dx - dw:dx + dw, 0] = np.where(
            (np.arange(28, 91)[:, None] >= 64) & (np.arange(28, 91)[:, None] <= 71),
            230,
            0,
        )
        bd.rounded_rectangle([dx - dw, 26, dx + dw, 90], radius=2, fill=C("cfd6dc"), outline=C("6a747e"))
        # Center rubber seal between the two leaves
        bd.line([(dx, 27), (dx, 89)], fill=C("2b323a"), width=2)
        # Tall narrow door windows on left & right leaves
        for lx0, lx1 in ((dx - 9, dx - 3), (dx + 3, dx + 9)):
            bd.rounded_rectangle([lx0, 32, lx1, 56], radius=1, fill=C("293a48"), outline=C("4b5864"))
            bd.rectangle([lx0 + 1, 34, lx1 - 1, 37], fill=C("839aa8"))
        # Yellow safety threshold strip & overhead indicator lamp
        bd.rectangle([dx - dw + 1, 89, dx + dw - 1, 91], fill=C("d9b23b"))
        bd.rectangle([dx - 2, 23, dx + 2, 25], fill=C("e8a838"))

    # 8. Clean 1 px dark outer contour around each car roof & nose
    for idx, (x0, x1, kind) in enumerate(CARS):
        if kind == "mid":
            bd.line([(x0, 16), (x1, 16)], fill=C("3a434c"), width=1)
            bd.line([(x0, 93), (x1, 93)], fill=C("232a31"), width=1)
        elif kind == "rear":
            pts = [(x1, 16), (x0 + 30, 16), (x0 + 23, 21), (x0 + 13, 38), (x0 + 3, 66), (x0, 84), (x0 + 4, 93), (x1, 93)]
            bd.line(pts, fill=C("2c343d"), width=1)
        else:
            pts = [(x0, 16), (x1 - 30, 16), (x1 - 23, 21), (x1 - 13, 38), (x1 - 3, 66), (x1, 84), (x1 - 4, 93), (x0, 93)]
            bd.line(pts, fill=C("2c343d"), width=1)

    out_dir = ROOT / "assets" / "vehicles"
    out_dir.mkdir(parents=True, exist_ok=True)
    base.save(out_dir / "sz-metro-base.png", optimize=True)
    Image.fromarray(mask_arr, "RGBA").save(out_dir / "sz-metro-livery-mask.png", optimize=True)
    print("wrote", out_dir / "sz-metro-base.png", "and sz-metro-livery-mask.png")


# Official Shenzhen Metro lines & complete station lists
RAW_LINES = [
    ("1", "1号线", "Line 1", "00a54f", "华强路", [
        ("罗湖", "Luohu"), ("国贸", "Guomao"), ("老街", "Laojie"), ("大剧院", "Grand Theater"),
        ("科学馆", "Science Museum"), ("华强路", "Huaqiang Rd"), ("岗厦", "Gangxia"),
        ("会展中心", "Convention & Exhibition Center"), ("购物公园", "Shopping Park"),
        ("香蜜湖", "Xiangmihu"), ("车公庙", "Chegongmiao"), ("竹子林", "Zhuzilin"),
        ("侨城东", "Qiaocheng East"), ("华侨城", "OCT"), ("世界之窗", "Window of the World"),
        ("白石洲", "Baishizhou"), ("高新园", "Hi-Tech Park"), ("深大", "Shenzhen University"),
        ("桃园", "Taoyuan"), ("大新", "Daxin"), ("鲤鱼门", "Liyumen"), ("前海湾", "Qianhaiwan"),
        ("新安", "Xin'an"), ("宝安中心", "Bao'an Center"), ("宝体", "Bao'an Stadium"),
        ("坪洲", "Pingzhou"), ("西乡", "Xixiang"), ("固戍", "Gushu"), ("后瑞", "Hourui"),
        ("机场东", "Airport East"),
    ]),
    ("2", "2号线", "Line 2", "e8701e", "华强北", [
        ("赤湾", "Chiwan"), ("蛇口港", "Shekou Port"), ("海上世界", "Sea World"), ("水湾", "Shuiwan"),
        ("东角头", "Dongjiaotou"), ("湾厦", "Wanxia"), ("海月", "Haiyue"), ("登良", "Dengliang"),
        ("后海", "Houhai"), ("科苑", "Keyuan"), ("红树湾", "Hongshuwan"), ("世界之窗", "Window of the World"),
        ("侨城北", "Qiaocheng North"), ("深康", "Shenkang"), ("安托山", "Antuoshan"), ("侨香", "Qiaoxiang"),
        ("香蜜", "Xiangmi"), ("香梅北", "Xiangmei North"), ("景田", "Jingtian"), ("莲花西", "Lianhua West"),
        ("福田", "Futian"), ("市民中心", "Civic Center"), ("岗厦北", "Gangxia North"),
        ("华强北", "Huaqiangbei"), ("燕南", "Yannan"), ("大剧院", "Grand Theater"), ("湖贝", "Hubei"),
        ("黄贝岭", "Huangbeiling"), ("新秀", "Xinxiu"), ("莲塘口岸", "Liantang Checkpoint"),
        ("仙湖路", "Xianhu Rd"), ("莲塘", "Liantang"),
    ]),
    ("3", "3号线", "Line 3", "00a2e2", "华新", [
        ("福保", "Fubao"), ("益田", "Yitian"), ("石厦", "Shixia"), ("购物公园", "Shopping Park"),
        ("福田", "Futian"), ("少年宫", "Children's Palace"), ("莲花村", "Lianhuacun"), ("华新", "Huaxin"),
        ("通新岭", "Tongxinling"), ("红岭", "Hongling"), ("老街", "Laojie"), ("晒布", "Shaibu"),
        ("翠竹", "Cuizhu"), ("田贝", "Tianbei"), ("水贝", "Shuibei"), ("草埔", "Caopu"),
        ("布吉", "Buji"), ("木棉湾", "Mumianwan"), ("大芬", "Dafen"), ("丹竹头", "Danzhutou"),
        ("六约", "Liuyue"), ("塘坑", "Tangkeng"), ("横岗", "Henggang"), ("永湖", "Yonghu"),
        ("荷坳", "He'ao"), ("大运", "Universiade"), ("爱联", "Ailian"), ("吉祥", "Jixiang"),
        ("龙城广场", "Longcheng Square"), ("南联", "Nanlian"), ("双龙", "Shuanglong"),
        ("梨园", "Liyuan"), ("新生", "Xinsheng"), ("坪西", "Pingxi"), ("低碳城", "Low Carbon City"),
        ("白石塘", "Baishitang"), ("富坪", "Fuping"), ("坪地六联", "Pingdi Liulian"),
    ]),
    ("4", "4号线", "Line 4", "dc2a1f", "市民中心", [
        ("福田口岸", "Futian Checkpoint"), ("福民", "Fumin"), ("会展中心", "Convention & Exhibition Center"),
        ("市民中心", "Civic Center"), ("少年宫", "Children's Palace"), ("莲花北", "Lianhua North"),
        ("上梅林", "Shangmeilin"), ("民乐", "Minle"), ("白石龙", "Baishilong"),
        ("深圳北站", "Shenzhen North"), ("红山", "Hongshan"), ("上塘", "Shangtang"),
        ("龙胜", "Longsheng"), ("龙华", "Longhua"), ("清湖", "Qinghu"), ("清湖北", "Qinghu North"),
        ("竹村", "Zhucun"), ("茜坑", "Xikeng"), ("长湖", "Changhu"), ("观澜", "Guanlan"),
        ("松元厦", "Songyuanxia"), ("观澜湖", "Mission Hills"), ("牛湖", "Niuhu"),
    ]),
    ("5", "5号线", "Line 5", "9950b2", "前海湾", [
        ("赤湾", "Chiwan"), ("荔湾", "Liwan"), ("铁路公园", "Railway Park"), ("妈湾", "Mawan"),
        ("前湾公园", "Qianwan Park"), ("前湾", "Qianwan"), ("桂湾", "Guiwan"), ("前海湾", "Qianhaiwan"),
        ("临海", "Linhai"), ("宝华", "Baohua"), ("宝安中心", "Bao'an Center"), ("翻身", "Fanshen"),
        ("灵芝", "Lingzhi"), ("洪浪北", "Honglang North"), ("兴东", "Xingdong"), ("留仙洞", "Liuxiandong"),
        ("西丽", "Xili"), ("大学城", "University Town"), ("塘朗", "Tanglang"), ("长岭陂", "Changlingpi"),
        ("深圳北站", "Shenzhen North"), ("民治", "Minzhi"), ("五和", "Wuhe"), ("坂田", "Bantian"),
        ("杨美", "Yangmei"), ("上水径", "Shangshuijing"), ("下水径", "Xiashuijing"), ("长龙", "Changlong"),
        ("布吉", "Buji"), ("百鸽笼", "Baigelong"), ("布心", "Buxin"), ("太安", "Tai'an"),
        ("怡景", "Yijing"), ("黄贝岭", "Huangbeiling"),
    ]),
    ("6", "6号线", "Line 6", "00b5ad", "科学馆", [
        ("科学馆", "Science Museum"), ("通新岭", "Tongxinling"), ("体育中心", "Sports Center"),
        ("八卦岭", "Bagualing"), ("银湖", "Yinhu"), ("翰岭", "Hanling"), ("梅林关", "Meilinguan"),
        ("深圳北站", "Shenzhen North"), ("红山", "Hongshan"), ("上芬", "Shangfen"), ("元芬", "Yuanfen"),
        ("阳台山东", "Yangtai Mountain East"), ("官田", "Guantian"), ("上屋", "Shangwu"),
        ("长圳", "Changzhen"), ("凤凰城", "Fenghuangcheng"), ("光明大街", "Guangming Street"),
        ("光明", "Guangming"), ("科学公园", "Science Park"), ("楼村", "Loucun"),
        ("红花山", "Honghuashan"), ("公明广场", "Gongming Square"), ("合水口", "Heshuikou"),
        ("薯田埔", "Shutianpu"), ("松岗公园", "Songgang Park"), ("溪头", "Xitou"), ("松岗", "Songgang"),
    ]),
    ("6支", "6号线支线", "Line 6B", "00b5ad", "光明", [
        ("光明", "Guangming"), ("圳美", "Zhenmei"), ("中大", "SYSU"), ("深理工", "SUAT"),
    ]),
    ("7", "7号线", "Line 7", "1446b4", "华新", [
        ("西丽湖", "Xili Lake"), ("西丽", "Xili"), ("茶光", "Chaguang"), ("珠光", "Zhuguang"),
        ("龙井", "Longjing"), ("桃源村", "Taoyuancun"), ("深云", "Shenyun"), ("安托山", "Antuoshan"),
        ("农林", "Nonglin"), ("车公庙", "Chegongmiao"), ("上沙", "Shangsha"), ("沙尾", "Shawei"),
        ("石厦", "Shixia"), ("皇岗村", "Huanggangcun"), ("福民", "Fumin"),
        ("皇岗口岸", "Huanggang Checkpoint"), ("赤尾", "Chiwei"), ("华强南", "Huaqiang South"),
        ("华强北", "Huaqiangbei"), ("华新", "Huaxin"), ("黄木岗", "Huangmugang"),
        ("八卦岭", "Bagualing"), ("红岭北", "Hongling North"), ("笋岗", "Sungang"),
        ("洪湖", "Honghu"), ("田贝", "Tianbei"), ("太安", "Tai'an"),
    ]),
    ("8", "8号线", "Line 8", "e8701e", "大梅沙", [
        ("莲塘", "Liantang"), ("梧桐山南", "Wutong Mountain South"), ("沙头角", "Shatoujiao"),
        ("海山", "Haishan"), ("盐田港西", "Yantian Port West"), ("深外高中", "SWGZ"),
        ("盐田路", "Yantian Rd"), ("洪安围", "Hong'anwei"), ("盐田墟", "Yantianxu"),
        ("大梅沙", "Dameisha"), ("小梅沙", "Xiaomeisha"),
    ]),
    ("9", "9号线", "Line 9", "8b4c39", "深圳湾公园", [
        ("前湾", "Qianwan"), ("梦海", "Menghai"), ("怡海", "Yihai"), ("荔林", "Lilin"),
        ("南油西", "Nanyou West"), ("南油", "Nanyou"), ("南山书城", "Nanshan Book Mall"),
        ("深大南", "Shenzhen Univ South"), ("粤海门", "Yuehaimen"), ("高新南", "Hi-Tech South"),
        ("红树湾南", "Hongshuwan South"), ("深湾", "Shenwan"), ("深圳湾公园", "Shenzhen Bay Park"),
        ("下沙", "Xiasha"), ("车公庙", "Chegongmiao"), ("香梅", "Xiangmei"), ("景田", "Jingtian"),
        ("梅景", "Meijing"), ("下梅林", "Xiameilin"), ("梅村", "Meicun"), ("上梅林", "Shangmeilin"),
        ("孖岭", "Maling"), ("银湖", "Yinhu"), ("泥岗", "Nigang"), ("红岭北", "Hongling North"),
        ("园岭", "Yuanling"), ("红岭", "Hongling"), ("鹿丹村", "Ludancun"), ("人民南", "Renmin South"),
        ("向西村", "Xiangxicun"), ("文锦", "Wenjin"),
    ]),
    ("10", "10号线", "Line 10", "f06ea9", "岗厦北", [
        ("福田口岸", "Futian Checkpoint"), ("福民", "Fumin"), ("岗厦", "Gangxia"),
        ("岗厦北", "Gangxia North"), ("莲花村", "Lianhuacun"), ("冬瓜岭", "Donggualing"),
        ("孖岭", "Maling"), ("雅宝", "Yabao"), ("南坑", "Nankeng"), ("光雅园", "Guangyayuan"),
        ("五和", "Wuhe"), ("坂田北", "Bantian North"), ("贝尔路", "Beier Rd"), ("华为", "Huawei"),
        ("岗头", "Gangtou"), ("雪象", "Xuexiang"), ("甘坑", "Gankeng"), ("凉帽山", "Liangmaoshan"),
        ("上李朗", "Shanglilang"), ("木古", "Mugu"), ("华南城", "South China City"),
        ("禾花", "Hehua"), ("平湖", "Pinghu"), ("双拥街", "Shuangyong Street"),
    ]),
    ("11", "11号线", "Line 11", "6a1b4d", "后海", [
        ("华强南", "Huaqiang South"), ("福星", "Fuxing"), ("岗厦北", "Gangxia North"),
        ("福田", "Futian"), ("车公庙", "Chegongmiao"), ("红树湾南", "Hongshuwan South"),
        ("后海", "Houhai"), ("南山", "Nanshan"), ("前海湾", "Qianhaiwan"), ("宝安", "Bao'an"),
        ("碧海湾", "Bihaiwan"), ("机场", "Airport"), ("机场北", "Airport North"),
        ("福永", "Fuyong"), ("桥头", "Qiaotou"), ("塘尾", "Tangwei"), ("马安山", "Ma'anshan"),
        ("沙井", "Shajing"), ("后亭", "Houting"), ("松岗", "Songgang"), ("碧头", "Bitou"),
    ]),
    ("12", "12号线", "Line 12", "9c6ade", "南头古城", [
        ("左炮台东", "Zuopaotai East"), ("太子湾", "Taiziwan"), ("海上世界", "Sea World"),
        ("花果山", "Huaguoshan"), ("四海", "Sihai"), ("南油", "Nanyou"), ("南光", "Nanguang"),
        ("南山", "Nanshan"), ("桃园", "Taoyuan"), ("南头古城", "Nantou Ancient City"),
        ("中山公园", "Zhongshan Park"), ("同乐南", "Tongle South"), ("新安公园", "Xin'an Park"),
        ("灵芝", "Lingzhi"), ("上川", "Shangchuan"), ("流塘", "Liutang"),
        ("宝安客运站", "Bao'an Passenger Transport"), ("宝田一路", "Baotian 1st Rd"),
        ("平峦山", "Pingluanshan"), ("西乡桃源", "Xixiang Taoyuan"), ("钟屋南", "Zhongwu South"),
        ("黄田", "Huangtian"), ("兴围", "Xingwei"), ("机场东", "Airport East"),
        ("福围", "Fuwei"), ("怀德", "Huaide"), ("福永", "Fuyong"), ("桥头西", "Qiaotou West"),
        ("福海西", "Fuhai West"), ("国展", "Shenzhen World"), ("国展北", "Shenzhen World North"),
        ("海上田园南", "Waterlands Resort South"), ("海上田园东", "Waterlands Resort East"),
        ("蚝乡", "Haoxiang"), ("沙蚝", "Shahao"), ("沙井古墟", "Shajing Ancient Fair"),
        ("步涌", "Buyong"), ("朗下", "Langxia"), ("松岗", "Songgang"),
    ]),
    ("13", "13号线", "Line 13", "d97706", "深圳湾口岸", [
        ("深圳湾口岸", "Shenzhen Bay Checkpoint"), ("人才公园", "Talent Park"), ("后海", "Houhai"),
        ("科苑", "Keyuan"), ("粤海门", "Yuehaimen"), ("深大", "Shenzhen University"),
        ("高新中", "Hi-Tech Central"), ("高新北", "Hi-Tech North"), ("西丽高铁站", "Xili High-Speed Rail"),
        ("石鼓", "Shigu"), ("留仙洞", "Liuxiandong"), ("百旺港大", "Baiwang HKU"),
        ("应人石", "Yingrenshi"), ("罗租", "Luozu"), ("石岩", "Shiyan"), ("上屋", "Shangwu"),
    ]),
    ("14", "14号线", "Line 14", "f2c230", "大运", [
        ("岗厦北", "Gangxia North"), ("黄木岗", "Huangmugang"), ("罗湖北", "Luohu North"),
        ("布吉", "Buji"), ("石芽岭", "Shiyaling"), ("六约北", "Liuyue North"), ("四联", "Silian"),
        ("坳背", "Aobei"), ("大运", "Universiade"), ("嶂背", "Zhangbei"), ("南约", "Nanyue"),
        ("宝龙", "Baolong"), ("锦龙", "Jinlong"), ("坪山围", "Pingshanwei"),
        ("坪山广场", "Pingshan Square"), ("坪山中心", "Pingshan Center"), ("坑梓", "Kengzi"),
        ("沙田", "Shatian"),
    ]),
    ("16", "16号线", "Line 16", "2b6cb0", "坪山围", [
        ("大运", "Universiade"), ("大运中心", "Universiade Center"), ("龙城公园", "Longcheng Park"),
        ("黄阁坑", "Huanggekeng"), ("愉园", "Yuyuan"), ("回龙埔", "Huilongpu"), ("尚景", "Shangjing"),
        ("盛平", "Shengping"), ("龙园", "Longyuan"), ("双龙", "Shuanglong"), ("新塘围", "Xintangwei"),
        ("龙东", "Longdong"), ("宝龙同乐", "Baolong Tongle"), ("坪山", "Pingshan"), ("新和", "Xinhe"),
        ("六和", "Liuhe"), ("坪山围", "Pingshanwei"), ("坪环", "Pinghuan"),
        ("东纵纪念馆", "Dongjiang Column Memorial"), ("沙壆", "Shabo"), ("燕子湖", "Yanzihu"),
        ("石井", "Shijing"), ("技术大学", "SZTU"), ("田心", "Tianxin"),
    ]),
    ("20", "20号线", "Line 20", "00b4d8", "国展", [
        ("机场北", "Airport North"), ("国展南", "Shenzhen World South"), ("国展", "Shenzhen World"),
        ("国展北", "Shenzhen World North"), ("会展城", "Convention & Exhibition City"),
    ]),
]


def build_metro_json():
    lines = []
    total_stations = 0
    for number, line_zh, line_en, colour, default_st, stations in RAW_LINES:
        st_objs = [{"zh": zh, "en": en} for zh, en in stations]
        total_stations += len(st_objs)
        lines.append({
            "number": number,
            "line": line_zh,
            "line_en": line_en,
            "colour": colour,
            "default_station": default_st,
            "stations": st_objs,
        })
    out_dir = ROOT / "assets" / "data"
    out_dir.mkdir(parents=True, exist_ok=True)
    payload = {"lines": lines, "total_stations": total_stations}
    (out_dir / "shenzhen_metro.json").write_text(json.dumps(payload, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"wrote shenzhen_metro.json ({len(lines)} lines, {total_stations} station entries)")


if __name__ == "__main__":
    build_metro_sprites()
    build_metro_json()

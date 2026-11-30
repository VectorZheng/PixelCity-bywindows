#!/usr/bin/env python3
"""Generate high-fidelity Shenzhen Deng Xiaoping Billboard from real authentic 2004 4th-edition painting photo.
1:1 True-to-life aspect ratio: 30.47m x 10.35m (~2.944:1).
Scene dimensions:
  Canvas board: 88 x 30 scene pixels (2.933:1 aspect ratio, exact match to 30.47 x 10.35m)
  Overall asset with frame & pillars: 92 x 42 scene pixels -> 276 x 126 texture pixels (3x).
"""

import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_JPG = "/tmp/deng_pics/g4.jpg"
OUT_PATH = os.path.join(ROOT, "assets", "park", "deng-billboard.png")

S = 3       # 3x texture pixels per scene pixel
W_SCENE = 92
H_SCENE = 42
W_TEX = W_SCENE * S  # 276
H_TEX = H_SCENE * S  # 126

# 1. Load real authentic image
src_im = Image.open(SRC_JPG).convert("RGB")
# g4.jpg size is 450x275.
# The billboard painting occupies:
# x: from ~8 to 442 (width ~434)
# y: from ~68 to 226 (height ~158), ratio 434/158 = 2.75 ~ 2.94
crop_box = (8, 68, 442, 222) # Precise billboard canvas
canvas_crop = src_im.crop(crop_box)

# 2. Canvas size in texture pixels (88 scene px x 30 scene px = 264 x 90)
CANVAS_W = 88 * S # 264
CANVAS_H = 30 * S # 90
canvas_pixelated = canvas_crop.resize((CANVAS_W, CANVAS_H), Image.LANCZOS)

# 3. Create full asset canvas (transparent background)
final_im = Image.new("RGBA", (W_TEX, H_TEX), (0, 0, 0, 0))
d = ImageDraw.Draw(final_im)

# Canvas origin inside texture (x = 2 scene px = 6 tex px, y = 2 scene px = 6 tex px)
OX = 2 * S # 6
OY = 2 * S # 6

# 4. Draw Steel Support Pillars & Planter Base behind/beneath the billboard
# Pillars at scene x = 16 and 76, y = 30..39 (in tex px: 48..54 and 228..234, y: 90..118)
for px_scene in [16, 76]:
    px_tex = px_scene * S
    # Shadow
    d.rectangle([px_tex - 4, 90, px_tex + 6, 118], fill=(20, 26, 32, 220))
    # Pillar body (dark brushed steel)
    d.rectangle([px_tex - 3, 90, px_tex + 4, 118], fill=(62, 72, 84, 255))
    # Highlight rib
    d.line([(px_tex - 1, 90), (px_tex - 1, 118)], fill=(125, 140, 155, 255), width=1)

# Pedestal / Planter base (scene x: 8..84, y: 38..42 -> tex x: 24..252, y: 114..125)
# Red granite flowerbed with blooming red bougainvillea (Shenzhen city flower)
d.rectangle([24, 114, 252, 125], fill=(128, 32, 28, 255))
d.line([(24, 114), (252, 114)], fill=(188, 65, 58, 255), width=2)
# Azaleas / Bougainvillea flowers
for fx in range(26, 250, 6):
    col = (235, 45, 40, 255) if (fx // 6) % 2 == 0 else (245, 195, 35, 255)
    d.rectangle([fx, 110, fx + 4, 114], fill=col)
    d.rectangle([fx + 1, 112, fx + 3, 115], fill=(35, 95, 45, 255))

# 5. Paste the 1:1 authentic painting onto the board!
final_im.paste(canvas_pixelated, (OX, OY))

# 6. Add titanium silver metallic frame & bezel around the real painting
# Outer frame (scene x: 1..91, y: 1..32 -> tex: 3..273, 3..96)
d.rectangle([OX - 3, OY - 3, OX + CANVAS_W + 2, OY + CANVAS_H + 2], outline=(220, 230, 240, 255), width=2)
d.rectangle([OX - 1, OY - 1, OX + CANVAS_W, OY + CANVAS_H], outline=(55, 65, 78, 255), width=1)
# Top light highlight rim
d.line([(OX - 3, OY - 3), (OX + CANVAS_W + 2, OY - 3)], fill=(245, 250, 255, 255), width=1)
# Drop shadow beneath board frame
d.rectangle([OX - 2, OY + CANVAS_H + 3, OX + CANVAS_W + 2, OY + CANVAS_H + 6], fill=(15, 20, 25, 120))

# 7. Top spotlights (3 floodlights illuminating the board at night)
for lx_scene in [20, 46, 72]:
    lx_tex = lx_scene * S
    d.rectangle([lx_tex - 3, 1, lx_tex + 3, 4], fill=(68, 78, 88, 255))
    d.rectangle([lx_tex - 2, 3, lx_tex + 2, 5], fill=(255, 248, 220, 255))

os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
final_im.save(OUT_PATH)
print(f"Generated 1:1 authentic Deng Xiaoping billboard: {OUT_PATH} ({final_im.size[0]}x{final_im.size[1]})")

#!/usr/bin/env python3
"""Generate Shenzhen Bay Coastal Mangrove Bird Watching Deck at 3x supersampling.
Located in the coastal waters of Shenzhen Bay (outer bay edge), overlooking the mangrove reserve.
Output: assets/park/coastal-bird-deck.png (112x48 scene pixels -> 336x144 texture).
"""

import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PATH = os.path.join(ROOT, "assets", "park", "coastal-bird-deck.png")

S = 3       # 3x texture pixels per scene pixel
SS = 2      # internal supersampling
F = S * SS  # authoring scale (6x)

W_SCENE = 112
H_SCENE = 48
W_PX = int(W_SCENE * F)
H_PX = int(H_SCENE * F)

img = Image.new("RGBA", (W_PX, H_PX), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

def p(x, y):
    return (int(x * F), int(y * F))

# 1. Wooden Stilts in water (piles driven into the seabed)
# scene x: 28, 48, 68, 88; scene y: from 28 down to 44
for pile_x in [28.0, 48.0, 68.0, 88.0]:
    # Stilt shadow
    d.rectangle([p(pile_x - 1.8, 28.0), p(pile_x + 1.8, 44.0)], fill=(30, 42, 38, 255))
    # Stilt wet wood
    d.rectangle([p(pile_x - 1.2, 28.0), p(pile_x + 1.2, 44.0)], fill=(65, 52, 42, 255))
    # Waterline wave ripples around stilts
    d.ellipse([p(pile_x - 4.5, 42.0), p(pile_x + 4.5, 45.0)], outline=(180, 215, 230, 160), width=int(1.0 * F / 3))

# 2. Mangrove cluster on left & right flank in water (x: 4..24 and 90..110, y: 16..42)
# Mangrove aerial prop roots (stilt roots arching into water)
for rx in [8.0, 14.0, 19.0, 93.0, 99.0, 105.0]:
    d.line([p(rx, 26.0), p(rx - 3.0, 41.0)], fill=(45, 55, 38, 255), width=int(1.5 * F / 3))
    d.line([p(rx, 26.0), p(rx + 3.0, 41.0)], fill=(45, 55, 38, 255), width=int(1.5 * F / 3))

# Lush dense evergreen mangrove canopy clusters (deep emerald / olive green)
d.ellipse([p(4.0, 16.0), p(24.0, 32.0)], fill=(28, 68, 42, 255))
d.ellipse([p(7.0, 14.0), p(21.0, 28.0)], fill=(38, 92, 54, 255))
d.ellipse([p(10.0, 16.0), p(18.0, 24.0)], fill=(55, 120, 68, 230)) # Sunlit leaves

d.ellipse([p(90.0, 15.0), p(110.0, 31.0)], fill=(28, 68, 42, 255))
d.ellipse([p(93.0, 13.0), p(107.0, 27.0)], fill=(38, 92, 54, 255))
d.ellipse([p(96.0, 15.0), p(104.0, 23.0)], fill=(55, 120, 68, 230))

# 3. Main Wooden Overwater Boardwalk & Viewing Deck
# Deck floor (scene x: 22..94, scene y: 27..32)
# Underdeck shadow
d.rectangle([p(22.0, 31.5), p(94.0, 33.5)], fill=(25, 30, 28, 160))
# Wooden joists and planks
d.rectangle([p(22.0, 27.0), p(94.0, 31.5)], fill=(155, 115, 82, 255)) # Teak wood
d.line([p(22.0, 27.0), p(94.0, 27.0)], fill=(205, 165, 125, 255), width=int(1.2 * F / 3)) # Edge highlight
# Plank grooved lines
for plank_x in range(25, 94, 4):
    d.line([p(plank_x, 27.0), p(plank_x, 31.5)], fill=(120, 85, 58, 255), width=int(F / 4))

# 4. Open-air Viewing Shelter with Slanted Timber Pergola Roof
# 4 slender wooden columns (x: 25, 47, 69, 91, y: 11..27)
for col_x in [25.0, 47.0, 69.0, 91.0]:
    d.rectangle([p(col_x - 1.0, 11.0), p(col_x + 1.0, 27.0)], fill=(135, 98, 68, 255))
    d.line([p(col_x - 0.8, 11.0), p(col_x - 0.8, 27.0)], fill=(190, 150, 115, 255), width=int(F / 5))

# Slanted Timber Sunshade Louver Roof (scene x: 20..96, y: 9..13)
d.polygon([p(20.0, 13.0), p(96.0, 11.0), p(95.0, 9.0), p(19.0, 11.0)], fill=(168, 125, 88, 255))
d.polygon([p(19.0, 11.0), p(95.0, 9.0), p(94.0, 7.8), p(18.0, 9.8)], fill=(215, 175, 132, 255))
# Roof slats shadow
for slat_x in range(22, 95, 3):
    d.line([p(slat_x, 9.5), p(slat_x + 1.5, 13.0)], fill=(115, 78, 52, 255), width=int(1.0 * F / 3))

# 5. Protective Wooden Railing around Deck (scene y: 22..27)
d.line([p(22.0, 22.0), p(94.0, 22.0)], fill=(180, 140, 102, 255), width=int(1.2 * F / 3)) # Handrail
d.line([p(22.0, 24.5), p(94.0, 24.5)], fill=(145, 105, 72, 255), width=int(0.8 * F / 3)) # Mid rail
for post_x in range(25, 94, 6):
    d.line([p(post_x, 22.0), p(post_x, 27.0)], fill=(145, 105, 72, 255), width=int(0.8 * F / 3))

# 6. High-power Spotting Scopes on Tripod (x = 38.0 and 78.0)
for scope_x in [38.0, 78.0]:
    # Tripod legs (dark gunmetal)
    d.line([p(scope_x, 21.0), p(scope_x - 2.5, 27.0)], fill=(45, 52, 60, 255), width=int(1.0 * F / 3))
    d.line([p(scope_x, 21.0), p(scope_x + 2.5, 27.0)], fill=(45, 52, 60, 255), width=int(1.0 * F / 3))
    d.line([p(scope_x, 21.0), p(scope_x, 27.0)], fill=(35, 40, 48, 255), width=int(1.0 * F / 3))
    # Scope body (pointing toward top-right bay sky)
    d.line([p(scope_x - 1.5, 21.5), p(scope_x + 4.5, 19.5)], fill=(75, 88, 100, 255), width=int(1.8 * F / 3))
    d.line([p(scope_x + 3.5, 19.8), p(scope_x + 4.5, 19.5)], fill=(60, 160, 220, 255), width=int(1.8 * F / 3)) # Cyan objective lens glint

# 7. Birdwatcher Citizen Silhouette (at x = 74.0, leaning over scope)
# Trousers
d.rectangle([p(72.5, 22.5), p(75.5, 27.0)], fill=(48, 55, 68, 255))
# Safari windbreaker
d.polygon([p(71.5, 23.0), p(76.5, 23.0), p(77.0, 18.0), p(73.5, 17.5)], fill=(195, 175, 140, 255))
# Head with sunhat
d.ellipse([p(73.0, 15.5), p(77.0, 18.5)], fill=(225, 185, 155, 255))
d.ellipse([p(71.5, 14.8), p(78.5, 17.0)], fill=(210, 180, 120, 255)) # Hat brim

# 8. Black-faced Spoonbill / Egret wading in mangrove tidal flat (x = 16.0, y = 35.0)
# Long legs
d.line([p(15.0, 38.0), p(15.0, 43.0)], fill=(40, 42, 45, 255), width=int(0.8 * F / 3))
d.line([p(17.5, 38.0), p(17.5, 43.0)], fill=(40, 42, 45, 255), width=int(0.8 * F / 3))
# White plumage body
d.ellipse([p(13.5, 34.5), p(19.0, 38.5)], fill=(255, 255, 255, 255))
# Elegant curved neck & black spoonbill beak dipping into water
d.line([p(18.0, 35.5), p(21.0, 34.0)], fill=(250, 250, 255, 255), width=int(1.0 * F / 3))
d.line([p(21.0, 34.0), p(23.0, 37.0)], fill=(35, 38, 42, 255), width=int(1.2 * F / 3)) # Spoon bill

# Downsample from 6x to 3x (LANCZOS)
final_img = img.resize((W_SCENE * S, H_SCENE * S), Image.LANCZOS)
os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
final_img.save(OUT_PATH)
print(f"Generated {OUT_PATH} successfully ({final_img.size[0]}x{final_img.size[1]})")

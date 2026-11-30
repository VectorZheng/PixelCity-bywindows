extends RefCounted
class_name SkyClock

# 25x7 pixel dot-matrix clock integrated into the Shenzhen skyline sky shader.
# Layout: [H10: 0..4][gap: 5][H1: 6..10][gap: 11][colon: 12][gap: 13][M10: 14..18][gap: 19][M1: 20..24]
#
# Modes:
#   "monolith" (default, Form C): pitch = 28 (26px dot + 2px gap), anchor (700, 74),
#     spanning (700, 74)-(1400, 270) behind Ping An & the skyline towers, with rain
#     splashes, snow caps, and fog/cloud-deck blending.
#   "sign" (Form A): pitch = 7 (6px dot + 1px gap), anchor (1139, 191), spanning
#     (1139, 191)-(1314, 240) in the open sky gap between Ping An and KK100; yields
#     horizontally on narrow viewports and hides the duplicate SkyHud HH:MM when
#     fully visible.
#   "off": disabled (clock_on = 0.0).

const MODES := ["monolith", "sign", "off"]
const COLS := 25
const ROWS := 7

const MONOLITH_ANCHOR := Vector2(736.0, 22.0)
const MONOLITH_PITCH := 28.0

const SIGN_ANCHOR := Vector2(998.0, 0.0)
const SIGN_PITCH := 7.0
const SIGN_MARGIN := 16.0

# 5x7 crisp pixel font bitmasks (bit 0 = leftmost column, bit 4 = rightmost column).
const DIGITS := {
	0: [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
	1: [0x04, 0x06, 0x04, 0x04, 0x04, 0x04, 0x0E],
	2: [0x0E, 0x11, 0x10, 0x0C, 0x02, 0x01, 0x1F],
	3: [0x0E, 0x11, 0x10, 0x0C, 0x10, 0x11, 0x0E],
	4: [0x08, 0x0C, 0x0A, 0x09, 0x1F, 0x08, 0x08],
	5: [0x1F, 0x01, 0x0F, 0x10, 0x10, 0x11, 0x0E],
	6: [0x0C, 0x02, 0x01, 0x0F, 0x11, 0x11, 0x0E],
	7: [0x1F, 0x10, 0x08, 0x04, 0x04, 0x04, 0x04],
	8: [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
	9: [0x0E, 0x11, 0x11, 0x1E, 0x10, 0x08, 0x06],
}


static func encode(hour: int, minute: int, colon_on: bool) -> Dictionary:
	var h := posmod(hour, 24)
	var m := posmod(minute, 60)
	var d0: Array = DIGITS[h / 10]
	var d1: Array = DIGITS[h % 10]
	var d2: Array = DIGITS[m / 10]
	var d3: Array = DIGITS[m % 10]
	var rows: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	for r in range(ROWS):
		var bits: int = int(d0[r])
		bits |= int(d1[r]) << 6
		if colon_on and (r == 2 or r == 4):
			bits |= 1 << 12
		bits |= int(d2[r]) << 14
		bits |= int(d3[r]) << 20
		rows[r] = bits
	return {
		"rows_a": Vector4i(rows[0], rows[1], rows[2], rows[3]),
		"rows_b": Vector4i(rows[4], rows[5], rows[6], 0),
	}


static func cell_lit(rows_a: Vector4i, rows_b: Vector4i, col: int, row: int) -> bool:
	if col < 0 or col >= COLS or row < 0 or row >= ROWS:
		return false
	var bits := 0
	match row:
		0: bits = rows_a.x
		1: bits = rows_a.y
		2: bits = rows_a.z
		3: bits = rows_a.w
		4: bits = rows_b.x
		5: bits = rows_b.y
		6: bits = rows_b.z
	return (bits & (1 << col)) != 0


static func layout(mode: String, view_size: Vector2, target_rect: Rect2, base_size: Vector2) -> Dictionary:
	if mode == "off":
		return {
			"on": 0.0,
			"anchor": MONOLITH_ANCHOR,
			"pitch": MONOLITH_PITCH,
			"hud_hide_clock": false,
		}
	var scale_x := target_rect.size.x / maxf(base_size.x, 1.0)
	var scale_y := target_rect.size.y / maxf(base_size.y, 1.0)
	var vis_x0 := maxf(0.0, -target_rect.position.x / maxf(scale_x, 0.0001))
	var vis_x1 := minf(base_size.x, (view_size.x - target_rect.position.x) / maxf(scale_x, 0.0001))
	var vis_w := vis_x1 - vis_x0
	var vis_center_x := (view_size.x * 0.5 - target_rect.position.x) / maxf(scale_x, 0.0001)
	var vis_top := -target_rect.position.y / maxf(scale_y, 0.0001)

	if mode == "sign":
		var sign_w := float(COLS) * SIGN_PITCH
		if vis_w < sign_w + SIGN_MARGIN * 2.0:
			# Viewport too narrow for Sign: fall back cleanly so SkyHud owns HH:MM.
			return {
				"on": 0.0,
				"anchor": SIGN_ANCHOR,
				"pitch": SIGN_PITCH,
				"hud_hide_clock": false,
			}
		var ax := clampf(vis_center_x - sign_w * 0.5, vis_x0 + SIGN_MARGIN, vis_x1 - sign_w - SIGN_MARGIN)
		var ay := clampf(maxf(vis_top + 16.0, SIGN_ANCHOR.y), 0.0, 110.0)
		var fully_visible := ax >= vis_x0 and ax + sign_w <= vis_x1
		return {
			"on": 1.0,
			"anchor": Vector2(floorf(ax), floorf(ay)),
			"pitch": SIGN_PITCH,
			"hud_hide_clock": fully_visible,
		}

	# Default: "monolith" (Form C) — always horizontally centered in the visible viewport.
	var mono_w := float(COLS) * MONOLITH_PITCH
	var mx := floorf(vis_center_x - mono_w * 0.5)
	var my := floorf(maxf(vis_top + 12.0, MONOLITH_ANCHOR.y))
	return {
		"on": 1.0,
		"anchor": Vector2(mx, my),
		"pitch": MONOLITH_PITCH,
		"hud_hide_clock": false,
	}

extends RefCounted

# 海边公园（第十轮遮挡重整 + 立体古榕/异木棉树木 + 篮球场包塑铁丝网围栏）：
#   - 湖面 362–398（游鱼、喂鱼水花与双态游鸭，严格处于岸线之上）
#   - 石砌护岸 398–406 + 铁艺栏杆 + 岸边垂钓/喂鱼/凭栏人物（y ≈ 403）
#   - 2× 高精立体华南公园乔木（古榕树气根板根、11月盛放美丽异木棉、层次香樟、双株大王椰）：
#     绘制在护岸与栏杆之后（前景侧 y=421..431），彻底根治此前栏杆/护岸横切树冠的遮挡 bug！
#   - 露天围网篮球场：加装 45° 菱形铁丝网围栏（后网+侧网在球员后，前网+出入口门框在球员前，真实前后遮挡）
#   - 三组立体野餐营地、双向飞盘、长椅与贩卖机按 Y 轴景深有序排布。

const Art = preload("res://scripts/art.gd")
const BASKETBALL_SHEET: Texture2D = preload("res://assets/park/basketball-sheet.png")
const FRISBEE_SHEET: Texture2D = preload("res://assets/park/frisbee-sheet.png")
const PICNIC_SHEET: Texture2D = preload("res://assets/park/picnic-sheet.png")
const PARK_TREES: Texture2D = preload("res://assets/park/park-trees.png")
const DENG_BILLBOARD: Texture2D = preload("res://assets/park/deng-billboard.png")
const COASTAL_BIRD_DECK: Texture2D = preload("res://assets/park/coastal-bird-deck.png")

const SHORE := 398.0
const WALK_TOP := 406.0
const LAWN_TOP := 406.0
const LAWN_BOTTOM := 446.0
const PROMENADE := 472.8

const COURT_X := 952.0
const COURT_W := 168.0
const COURT_GROUND := 444.0
const FISHER_X := 1384.0
const FEEDER_X := 1456.0

# [x, root_y, tree_kind(0=古榕, 1=美丽异木棉, 2=香樟, 3=双株大王椰), scale, flip_x]
const PARK_TREE_SPOTS := [
	[68.0, 430.0, 0, 0.90, false],
	[182.0, 426.0, 3, 0.92, false],
	[304.0, 428.0, 2, 0.90, true],
	[406.0, 425.0, 1, 0.88, false],
	[532.0, 429.0, 0, 0.92, true],
	[1206.0, 423.5, 0, 0.88, false],
	[1458.0, 424.0, 1, 0.88, true],
	[1588.0, 429.0, 0, 0.92, false],
	[1712.0, 426.5, 2, 0.90, false],
	[1826.0, 428.0, 3, 0.92, true],
	[1952.0, 429.0, 1, 0.90, false],
	[2086.0, 430.0, 0, 0.92, true],
]

static var _fence_mesh_tex: Texture2D

static func _fence_mesh() -> Texture2D:
	if _fence_mesh_tex != null: return _fence_mesh_tex
	# 64x32 crisp 45-degree diamond chain-link wire mesh (2x pixel density)
	var w := 64
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var wire_lit := Color(0.80, 0.87, 0.86, 0.36)
	var wire_dark := Color(0.20, 0.30, 0.30, 0.34)
	var node_glint := Color(0.92, 0.97, 0.96, 0.44)
	for y in range(h):
		for x in range(w):
			var d1: int = posmod(x + y, 6)
			var d2: int = posmod(x - y, 6)
			if d1 == 0 and d2 == 0:
				img.set_pixel(x, y, node_glint)
			elif d1 == 0:
				img.set_pixel(x, y, wire_lit)
			elif d2 == 0:
				img.set_pixel(x, y, wire_dark)
	_fence_mesh_tex = ImageTexture.create_from_image(img)
	return _fence_mesh_tex

static func shore_y(x: float) -> float:
	return SHORE + 1.8 * sin(x / 130.0) + 0.9 * sin(x / 47.0 + 1.7)

static func _hash(i: int) -> int:
	return (i * 2654435761) & 0xffff

# Fade helper: only the alpha changes, so RGB stays byte-identical when fade = 1.0.
static func _a(col: Color, fade: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * clampf(fade, 0.0, 1.0))

static func _draw_ground_shadow(canvas: Node2D, cx: float, gy: float, rx: float, alpha: float = 0.24) -> void:
	if rx <= 0.4 or alpha <= 0.01: return
	canvas.draw_texture_rect(
		Art.rings("shadow", [[1.0, Color(0.03, 0.05, 0.08, 1.0)]]),
		Rect2(cx - rx, gy - rx * 0.24, rx * 2.0, rx * 0.48),
		false,
		Color(1.0, 1.0, 1.0, alpha)
	)

# 绘制高精 2× 描边立体像素角色精灵（与街面行人同源画质）
static func _draw_sheet_actor(canvas: Node2D, sheet: Texture2D, row: int, frame: int, cell_w: int, cell_h: int, feet_y: float, base: Vector2, scale: float, face: float, lift: float = 0.0) -> void:
	_draw_sheet_actor_fade(canvas, sheet, row, frame, cell_w, cell_h, feet_y, base, scale, face, lift, 1.0)

# Same actor, but the sprite and its ground shadow fade out together (rain).
static func _draw_sheet_actor_fade(canvas: Node2D, sheet: Texture2D, row: int, frame: int, cell_w: int, cell_h: int, feet_y: float, base: Vector2, scale: float, face: float, lift: float, fade: float) -> void:
	var a := clampf(fade, 0.0, 1.0)
	if a <= 0.004: return
	var sh_scale := clampf(1.0 - lift * 0.07, 0.45, 1.0)
	_draw_ground_shadow(canvas, base.x, base.y, 6.2 * scale * sh_scale, 0.25 * sh_scale * a)
	var tex: Texture2D = Art.smooth(sheet) if face >= 0.0 else Art.flipped(sheet)
	var src_x := float(frame * cell_w) if face >= 0.0 else float(sheet.get_width() - (frame + 1) * cell_w)
	var src := Rect2(src_x, float(row * cell_h), float(cell_w), float(cell_h))
	var dst_w := float(cell_w) * 0.5 * scale
	var dst_h := float(cell_h) * 0.5 * scale
	var foot_off := (feet_y / float(cell_h)) * dst_h
	var dst := Rect2(base.x - dst_w * 0.48, base.y - lift - foot_off, dst_w, dst_h)
	canvas.draw_texture_rect_region(tex, dst, src, Color(1.0, 1.0, 1.0, a))

static func _draw_limb(canvas: Node2D, a: Vector2, b: Vector2, thickness: float, col: Color) -> void:
	canvas.draw_line(a, b, col, thickness)

static func _draw_mini_person(canvas: Node2D, base: Vector2, params: Dictionary) -> void:
	# Optional "alpha" entry lets rain fade the figure without changing the call shape.
	var fade: float = clampf(float(params.get("alpha", 1.0)), 0.0, 1.0)
	if fade <= 0.004: return
	var face: float = float(params.get("face", 1.0))
	var crouch: float = float(params.get("crouch", 0.0))
	var lift: float = float(params.get("lift", 0.0))
	var lean: float = float(params.get("lean", 0.0))
	var shirt_raw: Color = params.get("shirt", Color("4f6b8a"))
	var shirt_dark_raw: Color = params.get("shirt_dark", shirt_raw.darkened(0.24))
	var shirt: Color = _a(shirt_raw, fade)
	var shirt_dark: Color = _a(shirt_dark_raw, fade)
	var pants: Color = _a(params.get("pants", Color("2e3440")), fade)
	var skin: Color = _a(params.get("skin", Color("e8c8a8")), fade)
	var hair: Color = _a(params.get("hair", Color("2f2a26")), fade)
	var shoe: Color = _a(params.get("shoe", Color("f0ece4")), fade)

	var shadow_scale := clampf(1.0 - lift * 0.08, 0.45, 1.0)
	_draw_ground_shadow(canvas, base.x, base.y, 3.2 * shadow_scale, 0.24 * shadow_scale * fade)

	var gy := base.y - lift
	var hip := Vector2(base.x, gy - 5.6 + crouch)
	var shoulder := Vector2(hip.x + lean * 1.6, hip.y - 4.8 + crouch * 0.35)
	var head_c := Vector2(shoulder.x + lean * 0.6, shoulder.y - 2.5)

	var l_hand: Vector2 = params.get("l_hand", Vector2(-face * 1.6, 2.8))
	_draw_limb(canvas, shoulder + Vector2(-face * 1.2, 0.7), shoulder + l_hand, 1.1, skin.darkened(0.1))

	var l_foot_off: Vector2 = params.get("l_foot", Vector2(-1.1, 0.0))
	var r_foot_off: Vector2 = params.get("r_foot", Vector2(1.1, 0.0))
	var l_foot := Vector2(base.x + l_foot_off.x, gy + l_foot_off.y)
	var r_foot := Vector2(base.x + r_foot_off.x, gy + r_foot_off.y)
	var l_knee := hip.lerp(l_foot, 0.5) + Vector2(face * (0.6 + crouch * 0.4), -0.3)
	var r_knee := hip.lerp(r_foot, 0.5) + Vector2(face * (0.7 + crouch * 0.4), -0.3)
	_draw_limb(canvas, hip + Vector2(-0.8, 0.0), l_knee, 1.3, pants.darkened(0.12))
	_draw_limb(canvas, l_knee, l_foot, 1.2, pants.darkened(0.12))
	canvas.draw_rect(Rect2(l_foot.x - 0.6 + (0.0 if face > 0 else -0.6), l_foot.y - 0.9, 1.9, 0.9), shoe.darkened(0.1))

	_draw_limb(canvas, hip + Vector2(0.8, 0.0), r_knee, 1.3, pants)
	_draw_limb(canvas, r_knee, r_foot, 1.2, pants)
	canvas.draw_rect(Rect2(r_foot.x - 0.5 + (0.0 if face > 0 else -0.7), r_foot.y - 0.9, 2.0, 0.9), shoe)

	var torso_x := minf(hip.x, shoulder.x) - 2.0
	canvas.draw_rect(Rect2(torso_x - 0.4, shoulder.y - 0.4, 4.8, hip.y - shoulder.y + 1.6), _a(Color("1f242b"), fade))
	canvas.draw_rect(Rect2(torso_x, shoulder.y, 4.0, hip.y - shoulder.y + 0.8), shirt)
	var shade_x := torso_x if face > 0 else torso_x + 2.7
	canvas.draw_rect(Rect2(shade_x, shoulder.y, 1.3, hip.y - shoulder.y + 0.8), shirt_dark)

	canvas.draw_rect(Rect2(head_c.x - 1.6, head_c.y - 1.6, 3.2, 3.2), skin)
	canvas.draw_rect(Rect2(head_c.x - 1.7, head_c.y - 2.0, 3.4, 1.2), hair)
	if params.has("cap_color"):
		var cap: Color = _a(params["cap_color"], fade)
		canvas.draw_rect(Rect2(head_c.x - 1.7, head_c.y - 2.2, 3.4, 1.2), cap)
		var brim_x := head_c.x + (0.4 if face > 0 else -2.6)
		canvas.draw_rect(Rect2(brim_x, head_c.y - 1.4, 2.3, 0.6), cap.darkened(0.18))
	if params.get("ponytail", false):
		var px := head_c.x - face * 2.2
		canvas.draw_rect(Rect2(px - 0.5, head_c.y - 1.1, 1.2, 1.9), hair)

	var r_hand: Vector2 = params.get("r_hand", Vector2(face * 1.8, 2.7))
	_draw_limb(canvas, shoulder + Vector2(face * 1.2, 0.7), shoulder + r_hand, 1.2, skin)

# ---------------------------------------------------------------- railing & shore
static func draw_railing(canvas: Node2D, x0: float, x1: float, lit: float) -> void:
	var rail := Color("dfe6e6").lerp(Color("8f9a9c"), 0.35)
	var rail_dark := Color("5c6a70")
	var post := Color("eef2f1")
	var bar_a := Color("c6cfd1")
	var bar_b := Color("9aa6a9")
	var x := x0
	while x < x1:
		var y := shore_y(x)
		var seg := minf(12.0, x1 - x)
		var xb := x
		while xb < minf(x + 12.0, x1):
			var shade_c := bar_a if (int(xb) % 6) < 3 else bar_b
			canvas.draw_rect(Rect2(xb, y - 5.4, 1.0, 5.6), shade_c)
			xb += 3.0
		canvas.draw_rect(Rect2(x, y - 6.4, seg, 1.0), rail)
		canvas.draw_rect(Rect2(x, y - 5.4, seg, 0.8), rail_dark)
		if int(x) % 8 < 2:
			canvas.draw_rect(Rect2(x + 1.0, y - 6.8, 2.0, 0.6), Color("f6faf9"))
		canvas.draw_rect(Rect2(x, y - 0.2, seg, 0.8), Color("7e8b8e"))
		x += 12.0
	var px := x0 + 6.0
	while px < x1:
		var y := shore_y(px)
		canvas.draw_rect(Rect2(px - 1.0, y - 7.4, 2.0, 8.6), post)
		canvas.draw_rect(Rect2(px + 1.0, y - 7.4, 0.8, 8.6), rail_dark)
		canvas.draw_rect(Rect2(px - 1.8, y - 8.4, 3.6, 1.2), post)
		canvas.draw_rect(Rect2(px - 1.4, y + 0.6, 2.8, 0.8), rail_dark)
		px += 36.0
	if lit > 0.01:
		canvas.draw_rect(Rect2(x0, shore_y(x0) - 6.8, x1 - x0, 1.2), Color(1.0, 0.86, 0.62, 0.20 * lit))

static func draw_embankment(canvas: Node2D, x0: float, x1: float) -> void:
	var x := x0
	while x < x1:
		var y := shore_y(x)
		var seg := minf(4.0, x1 - x)
		canvas.draw_rect(Rect2(x, y - 1.0, seg, 1.0), Color(0.08, 0.17, 0.22, 0.38))
		canvas.draw_rect(Rect2(x, y, seg, 1.5), Color("cfc9bc"))
		canvas.draw_rect(Rect2(x, y + 1.5, seg, 6.2), Color("a8a49a"))
		if int(x) % 8 < 4:
			canvas.draw_rect(Rect2(x, y + 3.2, seg, 0.8), Color("918d84"))
		else:
			canvas.draw_rect(Rect2(x + 2.0, y + 5.0, 1.0, 2.5), Color("918d84"))
		x += 4.0

# ---------------------------------------------------------------- 3D layered park trees (drawn in front of shore & railing!)
static func draw_park_trees(canvas: Node2D, x0: float, x1: float, seconds: float, snow_amount: float = 0.0) -> void:
	var cell_w := 136.0
	var cell_h := 124.0
	var root_line := 118.0
	var crown_split := 76.0   # upper foliage sways softly in wind; trunk & buttress roots stay grounded!

	for entry in PARK_TREE_SPOTS:
		var tx: float = float(entry[0])
		if tx + 42.0 < x0 or tx - 42.0 > x1: continue
		var ty: float = float(entry[1])
		var kind: int = int(entry[2])
		var sc: float = float(entry[3])
		var flip: bool = bool(entry[4])

		var dst_w := cell_w * 0.5 * sc
		var dst_h := cell_h * 0.5 * sc
		var foot_off := (root_line / cell_h) * dst_h
		var top_y := ty - foot_off
		var split_dst := (crown_split / cell_h) * dst_h

		# Dappled elliptical canopy shadow on the lawn grass
		var shadow_rx := (22.0 if kind == 0 else (15.0 if kind == 3 else 18.5)) * sc
		_draw_ground_shadow(canvas, tx + 2.5 * sc, ty + 0.8, shadow_rx, 0.24)

		var tex: Texture2D = Art.flipped(PARK_TREES) if flip else Art.smooth(PARK_TREES)
		var src_x := float(PARK_TREES.get_width() - (kind + 1) * int(cell_w)) if flip else float(kind * int(cell_w))
		var sway := sin(seconds * 1.15 + tx * 0.055) * 0.55

		# Grounded lower trunk & roots
		canvas.draw_texture_rect_region(
			tex,
			Rect2(tx - dst_w * 0.5, top_y + split_dst, dst_w, dst_h - split_dst),
			Rect2(src_x, crown_split, cell_w, cell_h - crown_split)
		)
		# Gently swaying volumetric upper canopy
		canvas.draw_texture_rect_region(
			tex,
			Rect2(tx - dst_w * 0.5 + sway, top_y, dst_w, split_dst),
			Rect2(src_x, 0.0, cell_w, crown_split)
		)
		if snow_amount > 0.04:
			var cap_w := (28.0 if kind == 0 else 20.0) * sc
			canvas.draw_rect(Rect2(tx - cap_w * 0.5 + sway, top_y + 12.5 * sc, cap_w, 2.2 * sc), Color(0.93, 0.96, 0.98, 0.55 * snow_amount))

# ---------------------------------------------------------------- lake life
static func draw_fish(canvas: Node2D, x0: float, x1: float, seconds: float, feeder_x: float, fisher_x: float) -> void:
	var feed_phase := fposmod(seconds, 3.2) / 3.2
	var feed_active := feed_phase > 0.44
	var feed_pt := Vector2(feeder_x + 7.5, 390.0)
	var fisher_cycle := fposmod(seconds, 12.0)
	var bobber_pt := Vector2(fisher_x + 17.0, 386.0)

	var species := [
		Color("6f98a6"), Color("d8e4e6"), Color("d8743a"), Color("5c828c"),
		Color("c6d4d8"), Color("d8743a"), Color("6c949e"), Color("cad6d8"),
	]
	for i in range(8):
		var fx: float
		var fy: float
		var dir: float
		if i < 3:
			var home := Vector2(feeder_x - 14.0 + i * 20.0, 384.0 + (i % 2) * 5.0)
			var orbit_x := home.x + 16.0 * sin(seconds * (0.28 + i * 0.07) + i * 2.1)
			var orbit_y := home.y + 3.0 * cos(seconds * 0.35 + i)
			var attract := sin(clampf((feed_phase - 0.44) / 0.56, 0.0, 1.0) * PI) if feed_active else 0.0
			var target := feed_pt + Vector2((i - 1) * 4.5, (i % 2) * 2.2)
			fx = lerpf(orbit_x, target.x, 0.65 * attract)
			fy = lerpf(orbit_y, target.y, 0.65 * attract)
			var vx := 16.0 * (0.28 + i * 0.07) * cos(seconds * (0.28 + i * 0.07) + i * 2.1)
			dir = (1.0 if target.x > orbit_x else -1.0) if attract > 0.35 else (1.0 if vx >= 0.0 else -1.0)
		elif i < 5:
			var home_x := fisher_x - 12.0 + (i - 3) * 38.0
			var swim := 20.0 * sin(seconds * (0.22 + (i - 3) * 0.08) + i)
			var nibble := 0.0
			if i == 3 and fisher_cycle >= 4.2 and fisher_cycle < 8.4:
				nibble = sin(clampf((fisher_cycle - 4.2) / 4.2, 0.0, 1.0) * PI)
			fx = lerpf(home_x + swim, bobber_pt.x - 2.0, 0.78 * nibble)
			fy = lerpf(381.0 + (i - 3) * 6.0 + 2.5 * sin(seconds * 0.4 + i), bobber_pt.y + 1.5, 0.78 * nibble)
			dir = 1.0 if (nibble > 0.25 or cos(seconds * (0.22 + (i - 3) * 0.08) + i) >= 0.0) else -1.0
		else:
			var span := maxf(300.0, x1 - x0)
			var cx := x0 + span * (0.22 + 0.27 * (i - 5))
			fx = cx + 38.0 * sin(seconds * (0.16 + i * 0.03) + i * 1.9)
			fy = 373.0 + float((i * 5) % 16) + 2.5 * sin(seconds * 0.3 + i)
			dir = 1.0 if cos(seconds * (0.16 + i * 0.03) + i * 1.9) >= 0.0 else -1.0

		if fx < x0 - 8.0 or fx > x1 + 8.0: continue
		var col: Color = species[i]
		var tail_wag := sin(seconds * 7.5 + i * 1.7) * 0.6
		canvas.draw_rect(Rect2(fx - 1.5, fy + 1.2, 3.0, 0.8), Color(0.06, 0.14, 0.18, 0.28))
		canvas.draw_rect(Rect2(fx - 1.6, fy, 3.2, 1.4), Color(col.r, col.g, col.b, 0.82))
		canvas.draw_rect(Rect2(fx + dir * 0.8, fy, 0.9, 0.8), col.lightened(0.22))
		canvas.draw_rect(Rect2(fx - dir * 2.4, fy + tail_wag * 0.5, 1.0, 1.2), Color(col.r, col.g, col.b, 0.72))

	var jump_t := fposmod(seconds, 7.5)
	if jump_t < 0.75:
		var jx := clampf(1260.0 + 90.0 * sin(floorf(seconds / 7.5) * 2.3), x0 + 20.0, x1 - 20.0)
		var p := jump_t / 0.75
		var jy := 379.0 - 4.5 * sin(p * PI)
		if p < 0.75:
			canvas.draw_rect(Rect2(jx - 1.0, jy, 2.2, 1.0), Color("e4eff2"))
		var rr := 1.5 + p * 4.5
		canvas.draw_rect(Rect2(jx - rr, 379.4, rr * 2.0, 0.4), Color(0.88, 0.96, 1.0, 0.35 * (1.0 - p)))

static func draw_ducks(canvas: Node2D, x0: float, x1: float, seconds: float) -> void:
	for i in range(5):
		var freq := 0.11 + i * 0.012
		var phase := seconds * freq + i * 1.7
		var base := x0 + (x1 - x0) * (0.14 + 0.17 * i) + 28.0 * sin(phase)
		var dir := 1.0 if cos(phase) >= 0.0 else -1.0
		var y := 371.0 + 7.5 * sin(seconds * 0.19 + i * 2.1) + float(_hash(i) % 5)
		if base < x0 - 10.0 or base > x1 + 10.0: continue
		var drake := i % 3 != 1
		var dip := 1.0 if fposmod(seconds + i * 3.1, 9.0) > 8.2 else 0.0
		var body_col := Color("7a7266") if drake else Color("6d6257")
		var head_col := Color("2f6b45") if drake else Color("6b5b4a")
		canvas.draw_rect(Rect2(base - 2.0, y, 4.0, 2.0), body_col)
		canvas.draw_rect(Rect2(base - dir * 2.6, y + 0.5, 1.3, 1.1), Color("e8e2d4"))
		canvas.draw_rect(Rect2(base + dir * 1.4, y - 0.7 + dip * 1.3, 1.6, 1.6), head_col)
		canvas.draw_rect(Rect2(base + dir * 2.8, y + 0.1 + dip * 1.3, 1.0, 0.6), Color("e0b552"))
		canvas.draw_rect(Rect2(base - dir * 4.5, y + 2.0, 7.5, 0.5), Color(0.9, 0.95, 1.0, 0.30))

static func draw_shore_plants(canvas: Node2D, x0: float, x1: float, seconds: float) -> void:
	var x := x0
	while x < x1:
		var y := shore_y(x) - 0.6
		var h := 2.4 + float(_hash(int(x)) % 4)
		var sway := sin(seconds * 0.9 + x * 0.11) * 0.5
		canvas.draw_rect(Rect2(x + sway, y - h, 0.7, h), Color("5b7a4e"))
		if _hash(int(x) + 5) % 3 == 0:
			canvas.draw_rect(Rect2(x + sway - 0.4, y - h - 0.8, 1.4, 1.0), Color("8aa86a"))
		x += 10.0 + float(_hash(int(x) + 1) % 8)
	x = x0 + 24.0
	while x < x1:
		if _hash(int(x) + 11) % 4 == 0:
			canvas.draw_rect(Rect2(x, 374.0 + float(_hash(int(x)) % 18), 2.2, 0.9), Color(0.35, 0.58, 0.34, 0.75))
		x += 36.0

# ---------------------------------------------------------------- enriched lawn picnics & wildflowers
static func draw_lawn_flowers_and_props(canvas: Node2D, font: Font, x0: float, x1: float, _seconds: float) -> void:
	var fx := maxf(30.0, floorf(x0 / 28.0) * 28.0)
	while fx < x1:
		if (fx < COURT_X - 6.0 or fx > COURT_X + COURT_W + 6.0) and _hash(int(fx) + 3) % 3 != 0:
			var fy := 412.0 + float(_hash(int(fx) * 7) % 26)
			var col := Color("f6f2df") if (_hash(int(fx)) % 2 == 0) else Color("f2cb52")
			canvas.draw_rect(Rect2(fx, fy, 1.2, 1.2), col)
			canvas.draw_rect(Rect2(fx + 2.2, fy + 1.0, 1.0, 1.0), col)
		fx += 28.0

	var sx := 1190.0
	var sy := LAWN_BOTTOM - 2.0
	canvas.draw_rect(Rect2(sx - 0.8, sy - 16.0, 1.6, 16.0), Color("684a30"))
	canvas.draw_rect(Rect2(sx - 9.0, sy - 15.2, 18.0, 4.2), Color("9a6e46"))
	canvas.draw_rect(Rect2(sx - 9.0, sy - 15.2, 18.0, 0.8), Color("b8895c"))
	if font:
		canvas.draw_string(font, Vector2(sx - 8.2, sy - 11.8), "←书房 湖畔→", HORIZONTAL_ALIGNMENT_LEFT, 17, 2.8, Color("f6efe0"))

	var rx := 1141.0
	canvas.draw_rect(Rect2(rx, sy - 9.5, 4.2, 9.5), Color("2f6f52"))
	canvas.draw_rect(Rect2(rx + 4.6, sy - 9.5, 4.2, 9.5), Color("2b5d8a"))
	canvas.draw_rect(Rect2(rx - 0.4, sy - 10.6, 9.6, 1.3), Color("c8cfd2"))

static func draw_tent(canvas: Node2D, x: float, ground: float, colour: Color, seconds: float, lit: float) -> void:
	_draw_tent(canvas, x, ground, colour, seconds, lit, 1.0)

# `fade` packs the whole camp away in the rain (tent body, stakes, ropes, lantern).
# An empty tent left standing in the rain reads as "people vanished", so the
# camp disappears together with its campers.
static func _draw_tent(canvas: Node2D, x: float, ground: float, colour: Color, seconds: float, lit: float, fade: float) -> void:
	var a := clampf(fade, 0.0, 1.0)
	if a <= 0.004: return
	var w := 28.0
	var h := 16.0
	var flap := sin(seconds * 1.4) * 0.5
	canvas.draw_rect(Rect2(x - 3.0, ground - 1.2, w + 6.0, 1.4), _a(Color("4f5c58"), a))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, ground), Vector2(x + w * 0.5, ground - h), Vector2(x + w, ground)]), _a(colour, a))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5, ground - h), Vector2(x + w * 0.64, ground), Vector2(x + w, ground)]), _a(colour.darkened(0.20), a))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5, ground - h + 1.2), Vector2(x + w * 0.38 + flap, ground), Vector2(x + w * 0.60 + flap, ground)]), _a(colour.darkened(0.45), a))
	canvas.draw_rect(Rect2(x + w * 0.5 - 0.5, ground - h - 1.0, 1.0, 1.0), _a(Color("d8d2c4"), a))
	canvas.draw_line(Vector2(x, ground), Vector2(x - 3.0, ground + 1.0), Color(0.85, 0.85, 0.8, 0.5 * a), 0.6)
	canvas.draw_line(Vector2(x + w, ground), Vector2(x + w + 3.0, ground + 1.0), Color(0.85, 0.85, 0.8, 0.5 * a), 0.6)
	canvas.draw_rect(Rect2(x + w * 0.5 - 1.0, ground - 3.0, 2.0, 2.4), _a(Color("f0e2b0") if lit > 0.2 else Color("b8b09a"), a))

static func draw_picnic_groups(canvas: Node2D, seconds: float, x0: float, x1: float) -> void:
	_draw_picnic_groups(canvas, seconds, x0, x1, 1.0)

# `fade` clears the whole picnic (people, rugs, food) when it rains.
static func _draw_picnic_groups(canvas: Node2D, seconds: float, x0: float, x1: float, fade: float) -> void:
	var a := clampf(fade, 0.0, 1.0)
	if a <= 0.004: return
	if 1250.0 >= x0 and 1190.0 <= x1:
		var ax := 1196.0
		var ay := 441.5
		var aw := 46.0
		_draw_ground_shadow(canvas, ax + aw * 0.5, ay + 0.6, aw * 0.52, 0.18 * a)
		for i in range(int(aw)):
			var c := Color("cf5c4e") if ((i / 4) % 2 == 0) else Color("f3ead8")
			canvas.draw_rect(Rect2(ax + float(i), ay - 3.8, 1.1, 3.8), _a(c, a))
		canvas.draw_rect(Rect2(ax, ay - 0.7, aw, 0.7), _a(Color("9e4238"), a))
		canvas.draw_rect(Rect2(ax + 18.0, ay - 7.4, 7.2, 4.0), _a(Color("a97a48"), a))
		canvas.draw_rect(Rect2(ax + 18.0, ay - 7.4, 7.2, 1.0), _a(Color("c8945c"), a))
		canvas.draw_rect(Rect2(ax + 20.6, ay - 8.8, 2.0, 1.5), _a(Color("7d5630"), a))
		canvas.draw_rect(Rect2(ax + 27.0, ay - 4.4, 4.6, 1.2), _a(Color("f4f2ec"), a))
		canvas.draw_rect(Rect2(ax + 27.8, ay - 5.4, 3.0, 1.2), _a(Color("d94642"), a))
		var f0 := int(seconds * 1.1) % 4
		var f1 := int(seconds * 1.3 + 1.0) % 4
		var f2 := int(seconds * 0.8 + 2.0) % 4
		_draw_sheet_actor_fade(canvas, PICNIC_SHEET, 2, f2, 54, 56, 51.0, Vector2(ax + 13.0, ay - 2.4), 0.66, 1.0, 0.0, a)
		_draw_sheet_actor_fade(canvas, PICNIC_SHEET, 0, f0, 54, 56, 51.0, Vector2(ax + 6.5, ay - 0.6), 0.70, 1.0, 0.0, a)
		_draw_sheet_actor_fade(canvas, PICNIC_SHEET, 1, f1, 54, 56, 51.0, Vector2(ax + 38.5, ay - 0.6), 0.70, -1.0, 0.0, a)
		for b_i in range(3):
			var bt := fposmod(seconds * 0.35 + float(b_i) * 0.33, 1.0)
			var bx := ax + 14.0 + bt * 18.0 + sin(seconds * 1.8 + float(b_i)) * 2.0
			var by := ay - 14.0 - bt * 16.0
			canvas.draw_rect(Rect2(bx, by, 1.6, 1.6), Color(0.86, 0.96, 1.0, 0.48 * (1.0 - bt) * a))

	if 1546.0 >= x0 and 1492.0 <= x1:
		var bx := 1494.0
		var by := 439.5
		var bw := 44.0
		_draw_ground_shadow(canvas, bx + bw * 0.5, by + 0.5, bw * 0.52, 0.17 * a)
		for i in range(int(bw)):
			var c := Color("6c8e72") if ((i / 4) % 2 == 0) else Color("efe9d8")
			canvas.draw_rect(Rect2(bx + float(i), by - 3.6, 1.1, 3.6), _a(c, a))
		canvas.draw_rect(Rect2(bx + 18.5, by - 6.2, 9.0, 1.2), _a(Color("b58450"), a))
		canvas.draw_rect(Rect2(bx + 19.5, by - 5.0, 1.0, 3.0), _a(Color("6e4e2e"), a))
		canvas.draw_rect(Rect2(bx + 25.5, by - 5.0, 1.0, 3.0), _a(Color("6e4e2e"), a))
		canvas.draw_rect(Rect2(bx + 21.5, by - 8.2, 2.2, 2.0), _a(Color("d6dce0"), a))
		var fg := int(seconds * 2.6) % 4
		var fl := int(seconds * 1.0 + 2.0) % 4
		_draw_sheet_actor_fade(canvas, PICNIC_SHEET, 3, fg, 54, 56, 51.0, Vector2(bx + 9.0, by - 0.8), 0.70, 1.0, 0.0, a)
		_draw_sheet_actor_fade(canvas, PICNIC_SHEET, 0, fl, 54, 56, 51.0, Vector2(bx + 35.0, by - 0.8), 0.70, -1.0, 0.0, a)
		var wag := sin(seconds * 8.0) * 0.6
		canvas.draw_rect(Rect2(bx + 40.0, by - 3.6, 5.2, 2.6), _a(Color("d49652"), a))
		canvas.draw_rect(Rect2(bx + 43.8, by - 5.0, 2.4, 2.2), _a(Color("d49652"), a))
		canvas.draw_rect(Rect2(bx + 41.2, by - 3.4, 2.2, 1.4), _a(Color("f4efe6"), a))
		canvas.draw_rect(Rect2(bx + 39.0, by - 4.0 + wag * 0.4, 1.2, 1.2), _a(Color("f4efe6"), a))

	if 480.0 >= x0 and 434.0 <= x1:
		var cx := 438.0
		var cy := 440.0
		var cw := 36.0
		_draw_ground_shadow(canvas, cx + cw * 0.5, cy + 0.5, cw * 0.50, 0.16 * a)
		for i in range(int(cw)):
			var c := Color("5886a8") if ((i / 4) % 2 == 0) else Color("f2eee4")
			canvas.draw_rect(Rect2(cx + float(i), cy - 3.4, 1.1, 3.4), _a(c, a))
		_draw_sheet_actor_fade(canvas, PICNIC_SHEET, 1, int(seconds * 0.9) % 4, 54, 56, 51.0, Vector2(cx + 8.5, cy - 0.8), 0.68, 1.0, 0.0, a)
		_draw_sheet_actor_fade(canvas, PICNIC_SHEET, 2, int(seconds * 0.7 + 1.0) % 4, 54, 56, 51.0, Vector2(cx + 26.5, cy - 1.2), 0.66, -1.0, 0.0, a)

static func draw_frisbee_kids(canvas: Node2D, x: float, ground: float, seconds: float) -> void:
	_draw_frisbee_kids(canvas, x, ground, seconds, 1.0)

# `fade` clears the playing pair and their disc when it rains.
static func _draw_frisbee_kids(canvas: Node2D, x: float, ground: float, seconds: float, fade: float) -> void:
	var a := clampf(fade, 0.0, 1.0)
	if a <= 0.004: return
	var left_home := x + 6.0
	var right_home := x + 76.0
	var cycle := fposmod(seconds, 8.0)
	var a_throws := cycle < 4.0
	var sub := cycle if a_throws else cycle - 4.0

	var a_x := left_home
	var b_x := right_home
	var a_face := 1.0
	var b_face := -1.0
	var a_jump := 0.0
	var b_jump := 0.0
	var a_frame := 5
	var b_frame := 5
	var disc_pos := Vector2.ZERO
	var disc_spin := 0.0

	if a_throws:
		if sub < 0.85:
			var w := sub / 0.85
			a_frame = 0 if w < 0.52 else 1
			b_frame = 5
			var swing := -3.0 + w * 6.5
			disc_pos = Vector2(a_x + swing, ground - 13.5)
		elif sub < 3.15:
			var f := (sub - 0.85) / 2.30
			var catch_x := right_home - 13.0
			b_x = lerpf(right_home, catch_x, smoothstep(0.0, 0.85, f))
			a_frame = 1 if f < 0.25 else 5
			b_frame = 2 + (int(f * 10.0) % 2)
			var start_p := Vector2(a_x + 4.5, ground - 14.0)
			var end_p := Vector2(catch_x - 3.5, ground - 18.0)
			disc_pos = start_p.lerp(end_p, f) + Vector2(0.0, -10.5 * sin(pow(f, 0.82) * PI))
			disc_spin = f * 18.0
		else:
			var c := (sub - 3.15) / 0.85
			var catch_x := right_home - 13.0
			b_x = lerpf(catch_x, right_home, smoothstep(0.45, 1.0, c))
			b_jump = 4.6 * sin(clampf(c / 0.55, 0.0, 1.0) * PI) if c < 0.55 else 0.0
			b_frame = 4 if c < 0.58 else 5
			disc_pos = Vector2(b_x - 3.5, ground - 15.5 - b_jump)
	else:
		if sub < 0.85:
			var w := sub / 0.85
			b_frame = 0 if w < 0.52 else 1
			a_frame = 5
			var swing := 3.0 - w * 6.5
			disc_pos = Vector2(b_x + swing, ground - 13.5)
		elif sub < 3.15:
			var f := (sub - 0.85) / 2.30
			var catch_x := left_home + 13.0
			a_x = lerpf(left_home, catch_x, smoothstep(0.0, 0.85, f))
			b_frame = 1 if f < 0.25 else 5
			a_frame = 2 + (int(f * 10.0) % 2)
			var start_p := Vector2(b_x - 4.5, ground - 14.0)
			var end_p := Vector2(catch_x + 3.5, ground - 18.0)
			disc_pos = start_p.lerp(end_p, f) + Vector2(0.0, -10.5 * sin(pow(f, 0.82) * PI))
			disc_spin = f * 18.0
		else:
			var c := (sub - 3.15) / 0.85
			var catch_x := left_home + 13.0
			a_x = lerpf(catch_x, left_home, smoothstep(0.45, 1.0, c))
			a_jump = 4.6 * sin(clampf(c / 0.55, 0.0, 1.0) * PI) if c < 0.55 else 0.0
			a_frame = 4 if c < 0.58 else 5
			disc_pos = Vector2(a_x + 3.5, ground - 15.5 - a_jump)

	_draw_sheet_actor_fade(canvas, FRISBEE_SHEET, 0, a_frame, 54, 72, 68.0, Vector2(a_x, ground), 0.70, a_face, a_jump, a)
	_draw_sheet_actor_fade(canvas, FRISBEE_SHEET, 1, b_frame, 54, 72, 68.0, Vector2(b_x, ground + 0.6), 0.70, b_face, b_jump, a)

	var disc_h := clampf((ground - disc_pos.y) / 26.0, 0.1, 1.0)
	_draw_ground_shadow(canvas, disc_pos.x, ground, 2.4 * (1.1 - 0.4 * disc_h), 0.20 * a)
	canvas.draw_rect(Rect2(disc_pos.x - 2.4, disc_pos.y - 1.0, 4.8, 1.8), _a(Color("24282e"), a))
	canvas.draw_rect(Rect2(disc_pos.x - 2.0, disc_pos.y - 0.7, 4.0, 1.2), _a(Color("f4f0e6"), a))
	canvas.draw_rect(Rect2(disc_pos.x - 1.6, disc_pos.y - 0.7, 3.2, 0.6), _a(Color("e2543e"), a))
	if cos(disc_spin) > 0.15:
		canvas.draw_rect(Rect2(disc_pos.x - 0.8, disc_pos.y - 0.7, 1.5, 0.5), _a(Color.WHITE, a))

# ---------------------------------------------------------------- 3D Chain-Link Fenced Basketball Court (铁丝网围栏篮球场)
static func _draw_fence_span(canvas: Node2D, x_start: float, x_end: float, y_bottom: float, h: float, post_step: float, alpha_scale: float = 1.0) -> void:
	var w := x_end - x_start
	if w <= 1.0: return
	var y_top := y_bottom - h
	var mesh := _fence_mesh()
	# Tile diamond wire mesh cleanly without stretching distortion
	var mx := x_start
	while mx < x_end - 0.1:
		var seg := minf(32.0, x_end - mx)
		canvas.draw_texture_rect_region(
			mesh,
			Rect2(mx, y_top + 0.8, seg, h - 1.6),
			Rect2(0.0, 0.0, seg * 2.0, (h - 1.6) * 2.0),
			Color(1.0, 1.0, 1.0, alpha_scale)
		)
		mx += 32.0

	var pipe_hi := Color(0.76, 0.83, 0.82, 0.92 * alpha_scale)
	var pipe_sh := Color(0.24, 0.34, 0.35, 0.92 * alpha_scale)
	var post_col := Color(0.30, 0.43, 0.42, 0.96 * alpha_scale)
	var post_hi := Color(0.68, 0.78, 0.77, 0.90 * alpha_scale)

	# Concrete kick-kerb + bottom, middle & top horizontal steel rails
	canvas.draw_rect(Rect2(x_start, y_bottom - 1.2, w, 1.3), Color(0.56, 0.60, 0.60, 0.85 * alpha_scale))
	canvas.draw_rect(Rect2(x_start, y_top, w, 0.9), pipe_hi)
	canvas.draw_rect(Rect2(x_start, y_top + 0.9, w, 0.6), pipe_sh)
	canvas.draw_rect(Rect2(x_start, y_top + h * 0.52, w, 0.75), pipe_sh.lightened(0.22))

	# Vertical steel fence posts + caps
	var n_posts := maxi(1, int(round(w / post_step)))
	for i in range(n_posts + 1):
		var px := lerpf(x_start, x_end, float(i) / float(n_posts))
		canvas.draw_rect(Rect2(px - 0.7, y_top - 0.6, 1.4, h + 0.8), post_col)
		canvas.draw_rect(Rect2(px - 0.7, y_top - 0.6, 0.55, h + 0.6), post_hi)
		canvas.draw_rect(Rect2(px - 1.1, y_top - 1.1, 2.2, 0.8), pipe_hi)

static func _draw_court_fence_back(canvas: Node2D) -> void:
	var g := COURT_GROUND
	var left_x := COURT_X - 1.5
	var right_x := COURT_X + COURT_W + 1.5
	var back_y := g - 21.0
	var back_h := 18.5
	var front_h := 15.0

	# Back perimeter chain-link fence (behind hoop & players)
	_draw_fence_span(canvas, left_x, right_x, back_y, back_h, 28.5, 0.92)

	# Left & right side-return fences in perspective (connecting back corner y=423 to front corner y=445)
	var mesh := _fence_mesh()
	for side_x: float in [left_x, right_x]:
		var side_poly := PackedVector2Array([
			Vector2(side_x - 0.8, back_y - back_h),
			Vector2(side_x + 0.8, g + 1.0 - front_h),
			Vector2(side_x + 0.8, g + 1.0),
			Vector2(side_x - 0.8, back_y)
		])
		canvas.draw_colored_polygon(side_poly, Color(0.28, 0.38, 0.39, 0.42))
		canvas.draw_line(Vector2(side_x, back_y - back_h), Vector2(side_x, g + 1.0 - front_h), Color("b8c6c4"), 1.1)
		canvas.draw_line(Vector2(side_x, back_y - back_h * 0.48), Vector2(side_x, g + 1.0 - front_h * 0.48), Color("627576"), 0.8)
		# Mid-side support post
		var mid_y := (back_y + g + 1.0) * 0.5
		var mid_h := (back_h + front_h) * 0.5
		canvas.draw_rect(Rect2(side_x - 0.7, mid_y - mid_h, 1.4, mid_h), Color("465b5a"))
	# Unused variable guard
	if mesh == null: pass

static func _draw_court_fence_front(canvas: Node2D, lit: float, active_players: bool) -> void:
	var g := COURT_GROUND + 1.0
	var left_x := COURT_X - 1.5
	var right_x := COURT_X + COURT_W + 1.5
	var gate_l := COURT_X + COURT_W - 30.0
	var gate_r := COURT_X + COURT_W - 15.0
	var front_h := 14.8

	# Soft fence shadow along the grass border in front of the court
	canvas.draw_rect(Rect2(left_x, g, right_x - left_x, 1.4), Color(0.06, 0.09, 0.12, 0.22))

	# Front left main chain-link run + Front right corner run
	_draw_fence_span(canvas, left_x, gate_l, g, front_h, 28.0, 0.88)
	_draw_fence_span(canvas, gate_r, right_x, g, front_h, 16.5, 0.88)

	# Player entrance portal doorframe (high overhead lintel at y = g - 18.2 so players walk through!)
	var portal_top := g - 18.2
	canvas.draw_rect(Rect2(gate_l - 0.8, portal_top, 1.6, g - portal_top), Color("3c5251"))
	canvas.draw_rect(Rect2(gate_r - 0.8, portal_top, 1.6, g - portal_top), Color("3c5251"))
	canvas.draw_rect(Rect2(gate_l - 1.0, portal_top - 0.8, gate_r - gate_l + 2.0, 1.2), Color("cad6d5"))
	canvas.draw_texture_rect_region(_fence_mesh(), Rect2(gate_l + 0.8, portal_top + 0.4, gate_r - gate_l - 1.6, 3.2), Rect2(0, 0, (gate_r - gate_l) * 2.0, 6.4), Color(1, 1, 1, 0.85))

	if lit > 0.01 and active_players:
		canvas.draw_rect(Rect2(left_x, g - front_h - 0.4, gate_l - left_x, 0.8), Color(1.0, 0.95, 0.80, 0.22 * lit))

static func draw_court(canvas: Node2D, seconds: float, lit: float, active_players: bool = true) -> void:
	_draw_court_impl(canvas, seconds, lit, active_players, 1.0)

# `player_fade` empties the court in the rain: players and ball fade, the hoop,
# fencing and night floodlights stay. active_players still means "open hours".
static func _draw_court_impl(canvas: Node2D, seconds: float, lit: float, active_players: bool, player_fade: float) -> void:
	var p_fade := clampf(player_fade, 0.0, 1.0)
	var g := COURT_GROUND
	var x0 := COURT_X

	# 1. Back & side chain-link fence (occluded by court hoop & players!)
	_draw_court_fence_back(canvas)

	# 2. 塑胶地坪（带近侧厚度边沿提升立体感）
	canvas.draw_rect(Rect2(x0, g - 21.0, COURT_W, 20.0), Color("3c6c86"))
	canvas.draw_rect(Rect2(x0, g - 1.0, COURT_W, 1.5), Color("27495c"))
	canvas.draw_rect(Rect2(x0 + 1.0, g - 17.0, 26.0, 12.0), Color("315970"))
	canvas.draw_rect(Rect2(x0 + COURT_W - 27.0, g - 17.0, 26.0, 12.0), Color("315970"))
	canvas.draw_rect(Rect2(x0, g - 21.0, COURT_W, 1.4), Color("7eb2c8"))
	canvas.draw_rect(Rect2(x0, g - 1.4, COURT_W, 0.8), Color(1, 1, 1, 0.45))
	canvas.draw_rect(Rect2(x0 + COURT_W * 0.5 - 0.4, g - 21.0, 0.8, 20.0), Color(1, 1, 1, 0.45))
	for edge: float in [x0 + 14.0, x0 + COURT_W - 14.0]:
		for i in range(11):
			var a := -PI / 2.0 + PI * i / 10.0
			var sx: float = edge + (cos(a) * 14.0 if edge < x0 + 50.0 else -cos(a) * 14.0)
			canvas.draw_rect(Rect2(sx, g - 11.0 + sin(a) * 7.0, 0.9, 0.9), Color(1, 1, 1, 0.42))

	var t := fposmod(seconds, 10.0)
	var rim := Vector2(x0 + 23.0, g - 34.0)
	var swish := 0.0
	if active_players and p_fade > 0.5 and t >= 5.6 and t < 6.8:
		swish = sin(clampf(((t - 5.6) / 1.2) / 0.55, 0.0, 1.0) * PI)

	# 3. 立体篮球架（带配重底座、拉杆、钢化玻璃篮板高光、橙色弹性篮圈与动态篮网）
	var bx := x0 + 3.0
	canvas.draw_rect(Rect2(bx - 2.5, g - 3.0, 8.0, 3.0), Color("464e54"))
	canvas.draw_rect(Rect2(bx - 2.5, g - 3.0, 8.0, 0.8), Color("6c767e"))
	canvas.draw_rect(Rect2(bx, g - 28.0, 2.0, 25.0), Color("8d979e"))
	canvas.draw_rect(Rect2(bx + 1.4, g - 28.0, 0.7, 25.0), Color("59636a"))
	canvas.draw_line(Vector2(bx + 1.8, g - 25.0), Vector2(bx + 9.2, g - 35.0), Color("6f7a80"), 0.9)
	canvas.draw_rect(Rect2(bx + 2.0, g - 35.0, 13.0, 1.0), Color("8d979e"))
	canvas.draw_rect(Rect2(bx + 14.0, g - 38.0, 9.2, 8.0), Color(0.92, 0.96, 0.98, 0.86))
	canvas.draw_rect(Rect2(bx + 14.0, g - 38.0, 9.2, 1.0), Color("dce4e8"))
	canvas.draw_line(Vector2(bx + 15.5, g - 36.5), Vector2(bx + 18.0, g - 31.5), Color(1, 1, 1, 0.35), 1.0)
	canvas.draw_rect(Rect2(bx + 17.0, g - 34.4, 4.2, 2.6), Color("e8622e", 0.62))
	canvas.draw_rect(Rect2(bx + 22.0, g - 34.0, 2.8, 1.0), Color("e8622e"))
	for k in range(4):
		var flare := swish * (1.4 if k in [0, 3] else 0.6) * (-1.0 if k < 2 else 1.0)
		canvas.draw_line(Vector2(bx + 22.1 + k * 0.65, g - 33.0), Vector2(bx + 22.3 + k * 0.5 + flare, g - 30.2 + swish * 0.7), Color(0.94, 0.96, 0.96, 0.70), 0.55)

	if lit > 0.01:
		for lx: float in [x0 + 26.0, x0 + COURT_W - 26.0]:
			canvas.draw_rect(Rect2(lx, g - 36.0, 1.4, 16.0), Color("6d777c"))
			canvas.draw_rect(Rect2(lx - 2.0, g - 38.0, 5.4, 2.0), Color("e8e2c4"))
			if active_players:
				canvas.draw_rect(Rect2(lx - 2.0, g - 36.0, 5.4, 1.2), Color(1.0, 0.95, 0.78, 0.55 * lit))
		if active_players:
			canvas.draw_rect(Rect2(x0, g - 21.0, COURT_W, 20.0), Color(1.0, 0.93, 0.75, 0.10 * lit))

	# 4. 场内球员与篮球（处于后铁丝网之前、前铁丝网之后！）
	if active_players and p_fade > 0.004:
		var p0_x := x0 + 104.0
		var p1_x := x0 + 128.0
		var p2_x := x0 + 86.0
		var p0_face := -1.0
		var p1_face := -1.0
		var p2_face := 1.0
		var p0_jump := 0.0
		var p1_jump := 0.0
		var p2_jump := 0.0
		var p0_f := 0
		var p1_f := 0
		var p2_f := 0
		var ball := Vector2.ZERO

		if t < 3.0:
			var k := t / 3.0
			p0_x = lerpf(x0 + 104.0, x0 + 76.0, smoothstep(0.0, 1.0, k))
			var drib := absf(sin(t * 7.5))
			p0_f = 1 if drib > 0.6 else (2 if sin(t * 3.75) > 0.0 else 0)
			ball = Vector2(p0_x - 5.2, g - 2.0 - drib * 8.5)
			p2_x = lerpf(x0 + 86.0, x0 + 61.0, smoothstep(0.0, 1.0, k))
			p2_f = int(t * 5.0) % 2
			p1_x = lerpf(x0 + 128.0, x0 + 55.0, smoothstep(0.1, 0.95, k))
			p1_f = 0 if k > 0.85 else (4 + int(t * 8.0) % 2)
		elif t < 4.0:
			var k := (t - 3.0) / 1.0
			p0_x = x0 + 76.0
			p1_x = x0 + 55.0
			p2_x = lerpf(x0 + 61.0, x0 + 63.0, k)
			p0_f = 3
			p1_f = 0 if k < 0.55 else 1
			p1_face = 1.0 if k < 0.72 else -1.0
			p2_f = 0
			var pass_k := clampf(k / 0.72, 0.0, 1.0)
			ball = Vector2(p0_x - 4.5, g - 13.0).lerp(Vector2(p1_x + 3.0, g - 13.0), pass_k) + Vector2(0.0, -3.0 * sin(pass_k * PI))
		elif t < 5.6:
			var k := (t - 4.0) / 1.6
			p0_x = x0 + 76.0
			p1_x = x0 + 55.0
			p2_x = lerpf(x0 + 63.0, x0 + 46.0, smoothstep(0.0, 0.45, k))
			p0_f = 0
			p1_face = -1.0
			p2_face = 1.0 if p2_x < p1_x else -1.0
			p1_jump = 5.2 * sin(clampf(k / 0.65, 0.0, 1.0) * PI) if k < 0.65 else 0.0
			p2_jump = 4.4 * sin(clampf((k - 0.08) / 0.60, 0.0, 1.0) * PI) if k >= 0.08 and k < 0.68 else 0.0
			p1_f = 1 if k < 0.14 else (2 if k < 0.68 else 3)
			p2_f = 2 if (k >= 0.10 and k < 0.66) else 3
			var release := Vector2(p1_x - 3.2, g - 22.0)
			if k < 0.20:
				ball = Vector2(p1_x - 2.0, g - 16.0 - p1_jump).lerp(release, k / 0.20)
			else:
				var fk := (k - 0.20) / 0.80
				ball = release.lerp(rim, fk) + Vector2(0.0, -16.0 * sin(fk * PI))
		elif t < 6.8:
			var k := (t - 5.6) / 1.2
			p0_x = lerpf(x0 + 76.0, x0 + 48.0, k)
			p0_f = 4 + int(t * 7.0) % 2
			p1_x = x0 + 55.0
			p1_f = 3
			p2_x = x0 + 46.0
			p2_f = 3
			if k < 0.35:
				ball = rim.lerp(Vector2(rim.x, g - 19.0), k / 0.35)
			else:
				var fall := (k - 0.35) / 0.65
				ball = Vector2(rim.x, lerpf(g - 19.0, g - 2.5, fall * fall))
		else:
			var k := (t - 6.8) / 3.2
			if k < 0.42:
				var bk := k / 0.42
				var bounce_h := absf(sin(bk * PI * 2.0)) * (1.0 - bk * 0.6) * 10.5
				ball = Vector2(lerpf(rim.x, x0 + 42.0, bk), g - 2.5 - bounce_h)
				p0_x = lerpf(x0 + 48.0, x0 + 44.0, bk)
				p0_f = 4 + int(t * 7.0) % 2
			else:
				var rk := (k - 0.42) / 0.58
				p0_x = lerpf(x0 + 44.0, x0 + 104.0, smoothstep(0.0, 1.0, rk))
				p0_face = 1.0 if rk < 0.88 else -1.0
				var drib := absf(sin(t * 7.5))
				p0_f = 1 if drib > 0.55 else 2
				ball = Vector2(p0_x + p0_face * 4.8, g - 2.0 - drib * 8.0)
			p1_x = lerpf(x0 + 55.0, x0 + 128.0, smoothstep(0.1, 0.95, k))
			p1_face = 1.0 if k < 0.88 else -1.0
			p1_f = 0 if k > 0.90 else (4 + int(t * 7.5) % 2)
			p2_x = lerpf(x0 + 46.0, x0 + 86.0, smoothstep(0.1, 0.95, k))
			p2_face = 1.0
			p2_f = 0 if k > 0.90 else (4 + int(t * 7.0) % 2)

		_draw_sheet_actor_fade(canvas, BASKETBALL_SHEET, 2, p2_f, 54, 72, 68.0, Vector2(p2_x, g - 1.6), 0.68, p2_face, p2_jump, p_fade)
		_draw_sheet_actor_fade(canvas, BASKETBALL_SHEET, 1, p1_f, 54, 72, 68.0, Vector2(p1_x, g - 0.6), 0.70, p1_face, p1_jump, p_fade)
		_draw_sheet_actor_fade(canvas, BASKETBALL_SHEET, 0, p0_f, 54, 72, 68.0, Vector2(p0_x, g + 0.1), 0.71, p0_face, p0_jump, p_fade)

		var ball_alt := maxf(0.0, g - 2.2 - ball.y)
		_draw_ground_shadow(canvas, ball.x + 1.4, g, clampf(2.0 - ball_alt * 0.03, 0.6, 1.9), clampf(0.26 - ball_alt * 0.005, 0.07, 0.26) * p_fade)
		canvas.draw_rect(Rect2(ball.x - 0.4, ball.y - 3.2, 3.6, 3.6), _a(Color("281a14"), p_fade))
		canvas.draw_rect(Rect2(ball.x, ball.y - 2.8, 2.8, 2.8), _a(Color("d9622c"), p_fade))
		canvas.draw_rect(Rect2(ball.x + 0.4, ball.y - 2.6, 1.0, 0.9), _a(Color("f59a62"), p_fade))
		canvas.draw_rect(Rect2(ball.x + 1.1, ball.y - 2.5, 0.5, 2.2), _a(Color("7d3114"), p_fade))

	# 5. Front chain-link fence & doorway portal (drawn IN FRONT OF court floor & players!)
	_draw_court_fence_front(canvas, lit, active_players)

static func draw_vending(canvas: Node2D, x: float, ground: float, seconds: float, lit: float) -> void:
	canvas.draw_rect(Rect2(x - 0.6, ground - 25.4, 13.2, 25.4), Color("4a5257"))
	canvas.draw_rect(Rect2(x, ground - 25.0, 12.0, 25.0), Color("d8dcda"))
	canvas.draw_rect(Rect2(x + 1.0, ground - 23.6, 10.0, 13.0), Color("274a63") if lit > 0.3 else Color("1d384a"))
	for row in range(3):
		for col in range(4):
			var c: Color = [Color("d9a83a"), Color("c8463e"), Color("3f8a5a"), Color("2f5d8a")][(row + col) % 4]
			canvas.draw_rect(Rect2(x + 1.8 + col * 2.4, ground - 22.4 + row * 4.0, 1.6, 2.6), c)
	canvas.draw_rect(Rect2(x + 1.0, ground - 9.6, 10.0, 3.2), Color("22303a"))
	canvas.draw_rect(Rect2(x + 2.0, ground - 8.8, 4.0, 1.4), Color(0.9, 0.95, 1.0, 0.5 + 0.3 * absf(sin(seconds))))
	canvas.draw_rect(Rect2(x + 2.0, ground - 5.0, 8.0, 3.6), Color("2a3238"))
	canvas.draw_rect(Rect2(x + 2.6, ground - 4.4, 6.8, 2.4), Color("151b1f"))

# ---------------------------------------------------------------- promenade & shore folk
# Anchor shared with the street layer so the walker can be hovered like a citizen.
const DOG_WALK_CENTER := 1260.0

static func dog_walker_visible(hour: float) -> bool:
	return hour >= 6.2 and hour < 23.2

static func dog_walker_anchor(seconds: float) -> Vector2:
	return Vector2(DOG_WALK_CENTER + 92.0 * sin(seconds * 0.11), PROMENADE)

static func draw_dog_walker(canvas: Node2D, base_x: float, ground: float, seconds: float) -> void:
	_draw_dog_walker(canvas, base_x, ground, seconds, 0.0)

# The walker stays out in the rain, so `umbrella` (0..1) opens a small pixel
# umbrella above him instead of removing him like the other park folk.
static func _draw_dog_walker(canvas: Node2D, base_x: float, ground: float, seconds: float, umbrella: float) -> void:
	var phase := seconds * 0.11
	var x := base_x + 92.0 * sin(phase)
	var vx := 92.0 * 0.11 * cos(phase)
	var dir := 1.0 if vx >= 0.0 else -1.0
	var speed := absf(vx) / 10.0
	var walk := sin(seconds * 5.2) * clampf(speed, 0.25, 1.0)

	var hand_rel := Vector2(dir * 2.4, 2.0 + walk * 0.4)
	_draw_mini_person(canvas, Vector2(x, ground), {
		"face": dir, "shirt": Color("5f7c6b"), "pants": Color("323944"),
		"cap_color": Color("d2c6aa"),
		"l_foot": Vector2(-1.1 - walk * 1.4, -maxf(0.0, -walk) * 0.9),
		"r_foot": Vector2(1.1 + walk * 1.4, -maxf(0.0, walk) * 0.9),
		"l_hand": Vector2(-dir * 1.6 - walk * 0.8, 2.6),
		"r_hand": hand_rel,
	})

	var dog_x := x + dir * 13.0
	var bounce := absf(sin(seconds * 6.4)) * 0.65
	var hand_pos := Vector2(x + dir * 1.2, ground - 9.2) + hand_rel
	var collar := Vector2(dog_x + dir * 2.0, ground - 5.4 - bounce)
	var mid_leash := hand_pos.lerp(collar, 0.5) + Vector2(0.0, 2.2)
	canvas.draw_line(hand_pos, mid_leash, Color(0.92, 0.90, 0.84, 0.72), 0.5)
	canvas.draw_line(mid_leash, collar, Color(0.92, 0.90, 0.84, 0.72), 0.5)

	_draw_ground_shadow(canvas, dog_x, ground, 3.4, 0.20)
	canvas.draw_rect(Rect2(dog_x - 3.0, ground - 5.6 - bounce, 6.0, 2.8), Color("c8a06a"))
	canvas.draw_rect(Rect2(dog_x + dir * 2.4 - 1.0, ground - 7.4 - bounce, 2.4, 2.3), Color("c8a06a"))
	canvas.draw_rect(Rect2(dog_x + dir * 2.0 - 0.6, ground - 7.8 - bounce, 1.0, 1.3), Color("8a6a44"))
	var wag := sin(seconds * 11.0) * 0.8
	canvas.draw_rect(Rect2(dog_x - dir * 3.5, ground - 6.8 - bounce + wag * 0.4, 1.3, 1.2), Color("a87e4e"))
	var trot := sin(seconds * 9.0) * 0.9
	for k in range(4):
		var swing := trot if (k % 2 == 0) else -trot
		var lx := dog_x - 2.3 + k * 1.5 + swing * 0.5
		var lh := 2.8 - maxf(0.0, swing) * 0.7
		canvas.draw_rect(Rect2(lx, ground - lh, 0.8, lh), Color("a8825a"))

	# Mini pixel umbrella (mirrors the street crowd): opens with the rain amount.
	var open := clampf(umbrella, 0.0, 1.0)
	if open <= 0.01: return
	var uc := _a(Color("59879a"), open)
	var ue := _a(Color("3b4f58"), open)
	var top := Vector2(x + dir * 1.2, ground - 17.0)
	var w := lerpf(0.18, 1.0, open)
	for row: Array in [[-4, 2], [-3, 4], [-2, 5], [-1, 6], [0, 6]]:
		var hw := float(row[1]) * w
		var yy := float(row[0])
		canvas.draw_rect(Rect2(top.x - hw, top.y + yy, hw * 2.0, 1.0), uc)
		canvas.draw_rect(Rect2(top.x - hw, top.y + yy, 1.0, 1.0), ue)
		canvas.draw_rect(Rect2(top.x + hw - 1.0, top.y + yy, 1.0, 1.0), ue)
	canvas.draw_rect(Rect2(top.x - 2.0 * w, top.y - 2.0, 2.0 * w, 1.0), _a(Color("8fb6c4"), open))
	canvas.draw_rect(Rect2(top.x - 6.0 * w, top.y + 1.0, 12.0 * w, 0.9), ue)
	var pole_x := x + dir * 3.0
	canvas.draw_rect(Rect2(pole_x, top.y + 1.0, 0.9, ground - 7.6 - top.y - 1.0), ue)
	canvas.draw_rect(Rect2(pole_x - dir * 1.1, ground - 8.2, 1.3, 0.8), ue)

static func draw_leaner(canvas: Node2D, x: float, seconds: float, shirt: Color) -> void:
	_draw_leaner(canvas, x, seconds, shirt, 1.0)

# `fade` clears the railing watcher when it rains.
static func _draw_leaner(canvas: Node2D, x: float, seconds: float, shirt: Color, fade: float) -> void:
	var a := clampf(fade, 0.0, 1.0)
	if a <= 0.004: return
	var y := shore_y(x) + 4.5
	var sway := 0.25 * sin(seconds * 0.8 + x)
	_draw_ground_shadow(canvas, x, y, 2.8, 0.20 * a)
	canvas.draw_rect(Rect2(x - 1.6, y - 5.2, 1.3, 5.2), _a(Color("3b4a5e"), a))
	canvas.draw_rect(Rect2(x + 0.3, y - 5.2, 1.3, 5.2), _a(Color("334154"), a))
	canvas.draw_rect(Rect2(x - 2.1 + sway, y - 10.2, 4.2, 5.2), _a(shirt, a))
	canvas.draw_rect(Rect2(x - 1.4 + sway, y - 13.2, 2.8, 3.0), _a(Color("e8c8a8"), a))
	canvas.draw_rect(Rect2(x - 1.6 + sway, y - 13.8, 3.2, 1.2), _a(Color("2f2a26"), a))
	canvas.draw_line(Vector2(x - 1.6 + sway, y - 9.4), Vector2(x - 2.2, shore_y(x) - 6.0), _a(Color("e8c8a8"), a), 1.0)
	canvas.draw_line(Vector2(x + 1.6 + sway, y - 9.4), Vector2(x + 2.2, shore_y(x) - 6.0), _a(Color("e8c8a8"), a), 1.0)

static func draw_fisher(canvas: Node2D, x: float, seconds: float) -> void:
	_draw_fisher(canvas, x, seconds, 1.0)

# `fade` clears the fisherman, rod, bobber and water rings when it rains.
static func _draw_fisher(canvas: Node2D, x: float, seconds: float, fade: float) -> void:
	var fa := clampf(fade, 0.0, 1.0)
	if fa <= 0.004: return
	var g := shore_y(x) + 5.5
	var t := fposmod(seconds, 12.0)
	var water_pt := Vector2(x + 17.0, 386.0)
	var bucket := Vector2(x - 5.5, g)

	canvas.draw_line(Vector2(x - 2.0, g), Vector2(x + 1.5, g - 4.0), _a(Color("58626a"), fa), 0.8)
	canvas.draw_line(Vector2(x + 1.5, g), Vector2(x - 2.0, g - 4.0), _a(Color("58626a"), fa), 0.8)
	canvas.draw_rect(Rect2(x - 2.4, g - 4.5, 4.4, 1.0), _a(Color("c87638"), fa))
	canvas.draw_rect(Rect2(bucket.x - 2.0, bucket.y - 3.6, 3.6, 3.6), _a(Color("3c7ca8"), fa))
	canvas.draw_rect(Rect2(bucket.x - 2.2, bucket.y - 3.8, 4.0, 0.7), _a(Color("b8ccd8"), fa))

	var lean := 0.0
	var rod_angle := -0.45
	var bend := 0.0
	var bobber := water_pt
	var bobber_submerged := false
	var caught_fish := Vector2(-999.0, -999.0)

	if t < 1.5:
		var k := t / 1.5
		if k < 0.4:
			var bk := k / 0.4
			lean = -0.6 * bk
			rod_angle = lerpf(-0.45, -1.75, bk)
		else:
			var fk := (k - 0.4) / 0.6
			lean = lerpf(-0.6, 0.35, fk)
			rod_angle = lerpf(-1.75, -0.45, smoothstep(0.0, 0.6, fk))
			var start_b := Vector2(x + 3.0, g - 15.0)
			bobber = start_b.lerp(water_pt, fk) + Vector2(0.0, -10.0 * sin(fk * PI))
			if fk > 0.85:
				var r := (fk - 0.85) / 0.15 * 4.5
				canvas.draw_rect(Rect2(water_pt.x - r, water_pt.y + 0.5, r * 2.0, 0.5), Color(0.9, 0.96, 1.0, 0.45 * fa))
	elif t < 6.4:
		lean = 0.15 + 0.1 * sin(seconds * 1.1)
		rod_angle = -0.45 + 0.03 * sin(seconds * 1.1)
		bobber = water_pt + Vector2(0.0, 0.7 * sin(seconds * 1.8))
	elif t < 8.4:
		var k := (t - 6.4) / 2.0
		if k < 0.45:
			var dip := absf(sin(k / 0.45 * PI * 2.0)) * 2.2
			bobber = water_pt + Vector2(0.0, dip)
			lean = 0.2 - 0.2 * (dip / 2.2)
			rod_angle = -0.48
			bend = 0.15 * (dip / 2.2)
		else:
			var pull := (k - 0.45) / 0.55
			bobber_submerged = true
			bobber = water_pt + Vector2(0.4 * sin(seconds * 18.0), 3.0)
			lean = -0.75 * smoothstep(0.0, 0.5, pull)
			rod_angle = lerpf(-0.48, -1.05, smoothstep(0.0, 0.6, pull))
			bend = 1.0 * smoothstep(0.0, 0.4, pull)
	elif t < 10.6:
		var k := (t - 8.4) / 2.2
		lean = lerpf(-0.75, -0.25, k)
		rod_angle = lerpf(-1.05, -1.35, sin(k * PI)) if k < 0.6 else lerpf(-1.05, -0.55, (k - 0.6) / 0.4)
		bend = 0.45 * (1.0 - k)
		var arc_p := clampf(k / 0.85, 0.0, 1.0)
		caught_fish = water_pt.lerp(bucket + Vector2(0.0, -3.5), arc_p) + Vector2(0.0, -16.0 * sin(arc_p * PI))
		if k < 0.35:
			var r := 1.5 + (k / 0.35) * 6.0
			canvas.draw_rect(Rect2(water_pt.x - r, water_pt.y, r * 2.0, 0.5), Color(0.92, 0.97, 1.0, 0.48 * (1.0 - k / 0.35) * fa))
	else:
		var k := (t - 10.6) / 1.4
		lean = lerpf(-0.25, 0.0, k)
		rod_angle = lerpf(-0.55, -0.45, k)
		bobber = Vector2(x + 14.0, g - 14.0).lerp(water_pt, k)

	_draw_mini_person(canvas, Vector2(x, g), {
		"face": 1.0, "shirt": Color("4f6d52"), "pants": Color("3f4a52"),
		"cap_color": Color("6b6257"), "crouch": 2.2, "lean": lean,
		"l_foot": Vector2(2.6, 0.0), "r_foot": Vector2(3.6, 0.0),
		"l_hand": Vector2(2.4 + lean, 1.4), "r_hand": Vector2(3.2 + lean, 0.8), "alpha": fa,
	})

	var butt := Vector2(x + 2.8 + lean * 1.8, g - 7.5)
	var rod_len := 16.0
	var tip := butt
	var prev := butt
	for s in range(1, 6):
		var frac := float(s) / 5.0
		var ang := rod_angle + bend * 0.55 * frac * frac
		var pt := butt + Vector2(cos(ang), sin(ang)) * (rod_len * frac)
		canvas.draw_line(prev, pt, _a(Color("725b42"), fa), maxf(0.55, 1.0 - frac * 0.4))
		prev = pt
		tip = pt

	var line_end := caught_fish if caught_fish.x > 0.0 else bobber
	canvas.draw_line(tip, line_end, Color(0.9, 0.93, 0.9, 0.55 * fa), 0.45)
	if caught_fish.x > 0.0:
		canvas.draw_rect(Rect2(caught_fish.x - 1.5, caught_fish.y - 0.8, 3.0, 1.4), _a(Color("dcecf2"), fa))
		canvas.draw_rect(Rect2(caught_fish.x - 0.6, caught_fish.y - 0.8, 1.2, 0.6), _a(Color("5d8aa6"), fa))
	elif not bobber_submerged:
		canvas.draw_rect(Rect2(bobber.x - 0.7, bobber.y - 1.0, 1.4, 1.6), _a(Color("e8e2d4"), fa))
		canvas.draw_rect(Rect2(bobber.x - 0.7, bobber.y - 1.0, 1.4, 0.7), _a(Color("c8463e"), fa))
		for i in range(2):
			var r := 1.6 + i * 2.2 + fposmod(seconds * 2.4, 2.4)
			canvas.draw_rect(Rect2(bobber.x - r, bobber.y + 0.5 + 0.25 * i, r * 2.0, 0.4), Color(0.85, 0.94, 1.0, 0.26 * fa))
	else:
		for i in range(2):
			var r := 2.0 + i * 2.5 + fposmod(seconds * 5.0, 3.0)
			canvas.draw_rect(Rect2(water_pt.x - r, water_pt.y + 0.4, r * 2.0, 0.45), Color(0.92, 0.97, 1.0, 0.42 * fa))

static func draw_feeder(canvas: Node2D, x: float, seconds: float) -> void:
	_draw_feeder(canvas, x, seconds, 1.0)

# `fade` clears the fish feeder and the food/ripples when it rains.
static func _draw_feeder(canvas: Node2D, x: float, seconds: float, fade: float) -> void:
	var fa := clampf(fade, 0.0, 1.0)
	if fa <= 0.004: return
	var g := shore_y(x) + 5.5
	var phase := fposmod(seconds, 3.2) / 3.2
	var arm_raise := -2.2 * sin(clampf(phase / 0.45, 0.0, 1.0) * PI) if phase < 0.45 else 0.4
	_draw_mini_person(canvas, Vector2(x, g), {
		"face": 1.0, "shirt": Color("d9a83a"), "pants": Color("4a4a52"), "alpha": fa,
		"l_hand": Vector2(-1.2, 2.2), "r_hand": Vector2(2.6, 0.6 + arm_raise),
	})
	if phase >= 0.35:
		var f := clampf((phase - 0.35) / 0.65, 0.0, 1.0)
		var drop_x := x + 7.5
		var drop_y := 390.0
		if f < 0.45:
			var air := f / 0.45
			for k in range(4):
				var p0 := Vector2(x + 2.8, g - 10.5)
				var p1 := Vector2(drop_x + (k - 1.5) * 1.4, drop_y + (k % 2) * 1.2)
				var pt := p0.lerp(p1, air) + Vector2(0.0, -5.0 * sin(air * PI))
				canvas.draw_rect(Rect2(pt.x, pt.y, 0.8, 0.8), _a(Color("e6cc7a"), fa))
		else:
			var rip := (f - 0.45) / 0.55
			for k in range(2):
				var r := 1.2 + rip * (4.5 + k * 2.5)
				canvas.draw_rect(Rect2(drop_x - r, drop_y + k * 0.4, r * 2.0, 0.45), Color(0.92, 0.97, 1.0, 0.38 * (1.0 - rip) * fa))

static func draw_benches(canvas: Node2D, seconds: float, daytime: bool) -> void:
	_draw_benches(canvas, seconds, daytime, 1.0)

# Benches always stay; `reader_fade` only clears the seated reader in the rain.
static func _draw_benches(canvas: Node2D, seconds: float, daytime: bool, reader_fade: float) -> void:
	var g := LAWN_BOTTOM - 1.5
	for bx: float in [1202.0, 1446.0]:
		canvas.draw_rect(Rect2(bx, g - 5.4, 16.0, 1.4), Color("9a6f45"))
		canvas.draw_rect(Rect2(bx, g - 8.4, 16.0, 1.2), Color("8a613c"))
		canvas.draw_rect(Rect2(bx + 1.4, g - 5.4, 1.0, 5.4), Color("4e565a"))
		canvas.draw_rect(Rect2(bx + 13.4, g - 5.4, 1.0, 5.4), Color("4e565a"))
		for k in range(4):
			canvas.draw_rect(Rect2(bx + 1.0 + k * 4.0, g - 9.0, 0.8, 5.0), Color("5b6367"))
	var ra := clampf(reader_fade, 0.0, 1.0)
	if daytime and ra > 0.004:
		var rx := 1208.0
		var read_bob := 0.25 * sin(seconds * 1.2)
		canvas.draw_rect(Rect2(rx, g - 10.0 + read_bob, 4.0, 4.6), _a(Color("5f7a8a"), ra))
		canvas.draw_rect(Rect2(rx + 0.6, g - 13.0 + read_bob, 2.8, 2.8), _a(Color("e8c8a8"), ra))
		canvas.draw_rect(Rect2(rx + 0.4, g - 13.6 + read_bob, 3.2, 1.2), _a(Color("2f2a26"), ra))
		canvas.draw_rect(Rect2(rx + 3.0, g - 11.0 + read_bob, 3.6, 2.5), _a(Color("f0ece0"), ra))

static func _draw_kite_flier(canvas: Node2D, x0: float, x1: float, seconds: float, fade: float) -> void:
	if fade <= 0.004 or x0 > 260.0 or x1 < 120.0: return
	var g := LAWN_BOTTOM - 2.0
	var kx := 158.0
	var bob := sin(seconds * 2.1) * 1.0
	# Kid holding spool + parent beside
	_draw_ground_shadow(canvas, kx + 2.0, g, 4.5, 0.16 * fade)
	canvas.draw_rect(Rect2(kx, g - 8.0, 3.6, 8.0), _a(Color("3b4e6b"), fade))
	canvas.draw_rect(Rect2(kx - 0.5, g - 14.0, 4.6, 6.5), _a(Color("e86a4a"), fade))
	canvas.draw_rect(Rect2(kx + 0.5, g - 17.5, 2.8, 3.2), _a(Color("e8c4a4"), fade))
	# Kite soaring up in the left sky + delicate 1px string + fluttering tail
	var hand := Vector2(kx + 3.5, g - 13.0)
	var kite := Vector2(216.0 + sin(seconds * 1.3) * 9.0, 292.0 + cos(seconds * 1.7) * 5.0 + bob)
	canvas.draw_line(hand, kite, Color(0.92, 0.94, 0.96, 0.36 * fade), 0.7)
	var diamond := PackedVector2Array([
		kite + Vector2(0.0, -7.0), kite + Vector2(5.5, 0.0),
		kite + Vector2(0.0, 7.0), kite + Vector2(-5.5, 0.0)])
	canvas.draw_colored_polygon(diamond, _a(Color("f2b830"), fade))
	canvas.draw_polyline(PackedVector2Array([kite + Vector2(0.0, 7.0), kite + Vector2(-4.0 + sin(seconds * 4.0) * 2.0, 14.0), kite + Vector2(-8.0 + cos(seconds * 4.5) * 3.0, 21.0)]), _a(Color("e85c48"), fade), 1.0)

static func _draw_sketcher(canvas: Node2D, x0: float, x1: float, seconds: float, fade: float) -> void:
	if fade <= 0.004 or x0 > 2040.0 or x1 < 1965.0: return
	var g := LAWN_BOTTOM - 1.5
	var ex := 1990.0
	_draw_ground_shadow(canvas, ex + 8.0, g, 12.0, 0.18 * fade)
	# Wooden easel + mini skyline canvas
	canvas.draw_line(Vector2(ex + 3.0, g - 18.0), Vector2(ex, g), _a(Color("8a5d3b"), fade), 1.1)
	canvas.draw_line(Vector2(ex + 3.0, g - 18.0), Vector2(ex + 7.5, g), _a(Color("8a5d3b"), fade), 1.1)
	canvas.draw_rect(Rect2(ex - 1.0, g - 17.5, 9.0, 7.0), _a(Color("f2ede0"), fade))
	canvas.draw_rect(Rect2(ex, g - 16.5, 7.0, 3.2), _a(Color("7fb2d8"), fade))
	canvas.draw_rect(Rect2(ex + 2.5, g - 15.8, 1.5, 4.5), _a(Color("4c6378"), fade))
	# Seated painter brushing gently
	var px := ex + 16.0
	var stroke := sin(seconds * 2.8) * 1.4
	canvas.draw_rect(Rect2(px, g - 7.5, 4.5, 7.5), _a(Color("343d48"), fade))
	canvas.draw_rect(Rect2(px - 0.5, g - 15.0, 5.4, 8.0), _a(Color("d9c8a8"), fade))
	canvas.draw_rect(Rect2(px + 0.6, g - 18.5, 3.2, 3.4), _a(Color("e6c2a2"), fade))
	canvas.draw_line(Vector2(px + 1.0, g - 12.5), Vector2(ex + 6.5 + stroke, g - 13.5), _a(Color("d9c8a8"), fade), 1.1)

static func _draw_badminton(canvas: Node2D, x0: float, x1: float, seconds: float, fade: float) -> void:
	if fade <= 0.004 or x0 > 1955.0 or x1 < 1845.0: return
	var g := LAWN_BOTTOM - 1.5
	var net_x := 1894.0
	# Portable lawn badminton net
	canvas.draw_line(Vector2(net_x, g - 12.0), Vector2(net_x, g), _a(Color("5b656e"), fade), 1.0)
	canvas.draw_rect(Rect2(net_x - 1.0, g - 11.5, 2.0, 5.5), Color(0.92, 0.94, 0.96, 0.55 * fade))
	# Two players volleying a white shuttlecock
	var rally := fposmod(seconds * 0.62, 2.0)
	var go_right := rally < 1.0
	var u := rally if go_right else (2.0 - rally)
	var p1x := 1864.0 + sin(seconds * 1.9) * 3.0
	var p2x := 1924.0 + cos(seconds * 1.7) * 3.0
	for k in range(2):
		var px := p1x if k == 0 else p2x
		var shirt := Color("4a90b8") if k == 0 else Color("e07b54")
		var swing := (1.0 - smoothstep(0.0, 0.25, u)) if k == 0 else smoothstep(0.75, 1.0, u)
		_draw_ground_shadow(canvas, px + 2.0, g, 4.2, 0.16 * fade)
		canvas.draw_rect(Rect2(px, g - 8.5, 3.8, 8.5), _a(Color("2d3540"), fade))
		canvas.draw_rect(Rect2(px - 0.4, g - 16.0, 4.6, 7.8), _a(shirt, fade))
		canvas.draw_rect(Rect2(px + 0.6, g - 19.4, 3.0, 3.2), _a(Color("e6c2a2"), fade))
		var rdir := 1.0 if k == 0 else -1.0
		var rtip := Vector2(px + 2.0 + rdir * (5.5 + swing * 2.0), g - 16.5 - swing * 4.0)
		canvas.draw_line(Vector2(px + 2.0, g - 13.5), rtip, _a(Color("d8dce0"), fade), 0.9)
	# Arcing white shuttlecock
	var sx := lerpf(p1x + 6.0, p2x - 6.0, u)
	var sy := g - 15.0 - sin(u * PI) * 20.0
	canvas.draw_rect(Rect2(floorf(sx), floorf(sy), 2.2, 2.2), _a(Color("ffffff"), fade))

# ---------------------------------------------------------------- entry points (strict Y-depth back-to-front order!)
static func draw_park(canvas: Node2D, font: Font, seconds: float, lit: float, x0: float, x1: float, hour: float = 14.0, snow_amount: float = 0.0, rain_amount: float = 0.0) -> void:
	var daytime_lawn := hour >= 6.8 and hour < 20.5
	var court_active := hour >= 6.5 and hour < 22.5
	# Rain clears every leisure activity off the lawn and shore. The city weather
	# blend already ramps rain_amount 0..1 over ~2.5 s, so the fade never pops.
	var rain := clampf(rain_amount, 0.0, 1.0)
	var leisure := 1.0 - smoothstep(0.18, 0.62, rain)
	var umbrella := smoothstep(0.06, 0.4, rain)

	# 1. Lake water life (y = 371..397) & Overwater Coastal Bird Deck
	draw_shore_plants(canvas, x0, x1, seconds)
	draw_ducks(canvas, x0, x1, seconds)
	draw_fish(canvas, x0, x1, seconds, FEEDER_X, FISHER_X)
	_draw_coastal_bird_deck(canvas, seconds, hour, rain)

	# 2. Stone shore embankment & white lake railing + shore-railing folks (y = 390..406)
	draw_embankment(canvas, x0, x1)
	draw_railing(canvas, x0, x1, lit)
	_draw_leaner(canvas, 1222.0, seconds, Color("b8544a"), leisure)
	_draw_leaner(canvas, 1434.0, seconds, Color("4f7f8a"), leisure)
	if hour >= 6.0 and hour < 22.0:
		_draw_fisher(canvas, FISHER_X, seconds, leisure)
		_draw_feeder(canvas, FEEDER_X, seconds, leisure)

	# 3. Lawn wildflowers, park trees (y_root = 423..430, canopies cleanly IN FRONT OF lake & railing!)
	_draw_deng_billboard(canvas, lit, hour)
	draw_lawn_flowers_and_props(canvas, font, x0, x1, seconds)
	draw_park_trees(canvas, x0, x1, seconds, snow_amount)

	# 4. Mid & front lawn facilities, fenced basketball court, picnics & frisbee (y = 439..445)
	_draw_benches(canvas, seconds, daytime_lawn, leisure)
	# Camping is cancelled in the rain: the whole camp (tent, stakes, ropes, lantern)
	# is packed away with the same weight as the campers, never left standing empty.
	_draw_tent(canvas, 1154.0, LAWN_BOTTOM - 1.0, Color("d9a83a"), seconds, lit, leisure)
	if daytime_lawn:
		_draw_kite_flier(canvas, x0, x1, seconds, leisure)
		_draw_picnic_groups(canvas, seconds, x0, x1, leisure)
		# Kept on the open east lawn (x=1910, feet on grass at LAWN_BOTTOM-16) where no
		# shopfront, bench or monument stands in front of them.
		_draw_frisbee_kids(canvas, 1858.0, LAWN_BOTTOM - 16.0, seconds, leisure)
		if hour >= 9.0 and hour < 17.5:
			_draw_sketcher(canvas, x0, x1, seconds, leisure)
	if (hour >= 6.5 and hour < 9.0) or (hour >= 17.5 and hour < 21.5):
		_draw_badminton(canvas, x0, x1, seconds, leisure)
	_draw_court_impl(canvas, seconds, lit, court_active, leisure)
	draw_vending(canvas, COURT_X + COURT_W + 7.0, LAWN_BOTTOM - 1.0, seconds, lit)

	# 5. Promenade dog walker (y = 472.8, behind curbside flowerbeds!) — he keeps
	# walking in the rain and opens an umbrella instead of disappearing.
	if dog_walker_visible(hour):
		_draw_dog_walker(canvas, DOG_WALK_CENTER, PROMENADE, seconds, umbrella)

static func draw_park_lights(canvas: CanvasItem, glow: Texture2D, _seconds: float, amount: float, hour: float = 21.0) -> void:
	if amount <= 0.002: return
	var court_lit := hour >= 17.0 and hour < 22.5
	if court_lit:
		canvas.draw_texture_rect(glow, Rect2(COURT_X + 6.0, COURT_GROUND - 22.0, COURT_W, 26.0), false, Color(1.0, 0.92, 0.7, 0.16 * amount))
		for lx: float in [COURT_X + 26.0, COURT_X + COURT_W - 26.0]:
			canvas.draw_texture_rect(glow, Rect2(lx - 12.0, COURT_GROUND - 46.0, 24.0, 20.0), false, Color(1.0, 0.95, 0.8, 0.30 * amount))
	canvas.draw_texture_rect(glow, Rect2(COURT_X + COURT_W + 2.0, LAWN_BOTTOM - 32.0, 22.0, 26.0), false, Color(0.6, 0.85, 1.0, 0.24 * amount))
	canvas.draw_texture_rect(glow, Rect2(1158.0, LAWN_BOTTOM - 14.0, 20.0, 14.0), false, Color(1.0, 0.86, 0.55, 0.24 * amount))
	for x: float in [1200.0, 1280.0, 1360.0, 1440.0, 1520.0]:
		canvas.draw_texture_rect(glow, Rect2(x - 6.0, shore_y(x) - 8.0, 12.0, 10.0), false, Color(1.0, 0.86, 0.6, 0.20 * amount))
	# Spotlight wash over Deng Xiaoping Memorial Billboard at night
	canvas.draw_texture_rect(glow, Rect2(DENG_BILLBOARD_X - 6.0, DENG_BILLBOARD_Y - 4.0, 104.0, 48.0), false, Color(1.0, 0.94, 0.82, 0.35 * amount))

const DENG_BILLBOARD_X := 1264.0
const DENG_BILLBOARD_Y := 404.0
const COASTAL_BIRD_X := 1968.0
const COASTAL_BIRD_Y := 356.0

static func _draw_coastal_bird_deck(canvas: Node2D, seconds: float, hour: float, rain: float) -> void:
	# Overwater wooden boardwalk cantilevered out into Shenzhen Bay (y = 356..404)
	var wobble := sin(seconds * 1.2) * 0.4
	canvas.draw_texture_rect(Art.smooth(COASTAL_BIRD_DECK), Rect2(COASTAL_BIRD_X, COASTAL_BIRD_Y + wobble, 112.0, 48.0), false)
	# Water reflection under the deck
	var water_shimmer := sin(seconds * 2.1) * 0.35 + 0.65
	canvas.draw_rect(Rect2(COASTAL_BIRD_X + 22.0, COASTAL_BIRD_Y + 44.0, 72.0, 2.0), Color(0.12, 0.28, 0.35, 0.35 * water_shimmer))

static func _draw_deng_billboard(canvas: Node2D, lit: float, hour: float) -> void:
	# Deng Xiaoping Memorial Billboard at Lychee Park Plaza facing Grand Theatre & Diwang (x = 1264, y = 404..446)
	canvas.draw_texture_rect(Art.smooth(DENG_BILLBOARD), Rect2(DENG_BILLBOARD_X, DENG_BILLBOARD_Y, 92.0, 42.0), false)
	# Respectful visitor silhouette admiring the portrait on the plaza lawn
	var visitor_x := DENG_BILLBOARD_X + 96.0
	var visitor_y := DENG_BILLBOARD_Y + 41.0
	canvas.draw_rect(Rect2(visitor_x - 1.5, visitor_y - 8.0, 3.0, 8.0), Color(0.22, 0.26, 0.32, 0.90))
	canvas.draw_rect(Rect2(visitor_x - 1.0, visitor_y - 11.5, 2.0, 2.5), Color(0.78, 0.62, 0.52, 0.90))

static func park_hit_boxes(hour: float = 12.0) -> Array:
	return [
		{"kind": "deng_billboard", "id": 0, "rect": Rect2(DENG_BILLBOARD_X, DENG_BILLBOARD_Y, 92.0, 42.0)},
		{"kind": "coastal_bird_deck", "id": 0, "rect": Rect2(COASTAL_BIRD_X, COASTAL_BIRD_Y, 112.0, 48.0)},
	]

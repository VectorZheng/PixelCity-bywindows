extends RefCounted
class_name Underground

# Fit-mode underground cross-section below B2 Huaxin platform (y = 724..1134):
#   B3 (732..806): Huaxin Station Control Room (值班室), fare gates, transfer
#     stairwell, convenience store, Shenzhen culture mosaic wall, TVMs + 17-line
#     network map, customer service & security scanner.
#   B4 (818..930): Deep transfer platform (Line 7 blue at Huaxin; follows
#     MetroLine colour for other stations) with periodic passing train.
#   B5 (930..1134): Ventilation shafts + 6-band stepped fade to dark #050608.
#
# Isolation guarantee: gated strictly on visible scene depth below y = 724.5.
# In panorama / fill / sky modes, visible_depth() == 0 so zero pixels are drawn.

const CUTAWAY_TEX: Texture2D = preload("res://assets/underground/b3-b5-cutaway.png")
const MetroLine = preload("res://scripts/metro_line.gd")

const TOP_Y := 723.5
const TEX_W := 2172.0
const TEX_H := 436.0
const LINE7_BLUE := Color("1446b4")


static func visible_depth(view_size: Vector2, target_rect: Rect2, base_size: Vector2) -> float:
	var scale_y := target_rect.size.y / maxf(base_size.y, 1.0)
	if scale_y <= 0.0001:
		return 0.0
	var bottom_scene_y := (view_size.y - target_rect.position.y) / scale_y
	return maxf(0.0, bottom_scene_y - base_size.y)


static func draw_cutaway(canvas: Node2D, font: Font, seconds: float, station_light: float, view_size: Vector2, target_rect: Rect2, base_size: Vector2) -> float:
	var depth := visible_depth(view_size, target_rect, base_size)
	if depth <= 0.5:
		return 0.0
	var draw_h := minf(depth + 2.0, TEX_H)
	# Base lighting: B3-B5 stays dimmed below ground; control room retains >= 55% even after hours.
	var hall_mod := lerpf(0.32, 1.0, clampf(station_light, 0.0, 1.0))
	canvas.draw_texture_rect_region(
		CUTAWAY_TEX,
		Rect2(0.0, TOP_Y, TEX_W, draw_h),
		Rect2(0.0, 0.0, TEX_W, draw_h),
		Color(hall_mod, hall_mod, hall_mod, 1.0))
	# If ultra-tall 4:3 window exceeds 410 scene px below 724, fill remainder with exact bottom dark tone.
	if depth > TEX_H - 1.0:
		canvas.draw_rect(Rect2(0.0, TOP_Y + TEX_H - 1.0, TEX_W, depth - TEX_H + 6.0), Color(0.02, 0.025, 0.03, 1.0))

	# 1. Control Room (值班室 x = 150..430, y = 738..798): stays lit >= 55% 24/7!
	if depth >= 20.0:
		var cr_lit := lerpf(0.55, 1.0, clampf(station_light, 0.0, 1.0))
		# Warm window backlight
		canvas.draw_rect(Rect2(160.0, TOP_Y + 20.0, 250.0, 48.0), Color(1.0, 0.80, 0.52, 0.14 * cr_lit))
		# Operator silhouette gently shifting posture every ~20s
		var shift_x := 2.0 if int(seconds / 20.0) % 2 == 1 else 0.0
		var ox := 284.0 + shift_x
		var oy := TOP_Y + 52.0
		canvas.draw_rect(Rect2(ox - 5.0, oy - 12.0, 10.0, 12.0), Color(0.18, 0.22, 0.28, 0.92))
		canvas.draw_rect(Rect2(ox - 3.0, oy - 17.0, 6.0, 5.0), Color(0.76, 0.60, 0.50, 0.92))
		# 3x3 CCTV monitor grid: 1 cell flickers softly to show live feeds
		var blink_idx := int(seconds * 1.4) % 9
		var bx := 186.0 + float(blink_idx % 3) * 22.0
		var by := TOP_Y + 24.0 + float(blink_idx / 3) * 9.0
		canvas.draw_rect(Rect2(bx + 2.0, by + 2.0, 14.0, 3.0), Color(0.42, 0.78, 0.92, 0.55 * cr_lit))
		# Security scanner luggage moving smoothly along conveyor belt (x = 1704..1780)
		var bag_x := 1706.0 + fposmod(seconds * 8.0, 68.0)
		canvas.draw_rect(Rect2(floorf(bag_x), TOP_Y + 57.0, 8.0, 5.0), Color(0.32, 0.36, 0.42, 0.9 * hall_mod))

	# 2. B3 Transfer concourse: 3 low-brightness pedestrian silhouettes strolling across
	if depth >= 68.0 and station_light > 0.2:
		for i in range(3):
			var dir := 1.0 if i % 2 == 0 else -1.0
			var span := 1280.0
			var px := 460.0 + fposmod(seconds * (14.0 + float(i) * 3.0) * dir + float(i) * 410.0, span)
			var py := TOP_Y + 72.0
			var bob := 1.0 if int(seconds * 4.5 + float(i)) % 2 == 1 else 0.0
			var sil := Color(0.22, 0.27, 0.34, 0.75 * hall_mod)
			canvas.draw_rect(Rect2(floorf(px), py - 14.0 + bob, 4.0, 14.0), sil)
			canvas.draw_rect(Rect2(floorf(px + 0.5), py - 18.0 + bob, 3.0, 3.5), sil)

	# 3. B4 华强北深铁连廊 · 华强北地下食街 & 艺术光庭 (y_local = 120..252, TOP_Y + 120..252)
	if depth >= 130.0:
		# Food street fascia glow (x = 80..740)
		canvas.draw_rect(Rect2(80.0, TOP_Y + 130.0, 200.0, 16.0), Color(1.0, 0.72, 0.38, 0.12 * hall_mod))
		canvas.draw_rect(Rect2(300.0, TOP_Y + 130.0, 210.0, 16.0), Color(1.0, 0.42, 0.36, 0.12 * hall_mod))
		canvas.draw_rect(Rect2(530.0, TOP_Y + 130.0, 210.0, 16.0), Color(1.0, 0.82, 0.52, 0.10 * hall_mod))
		# Hot steam cauldron soft pulsing (x = 100..132, TOP_Y + 180..200)
		var steam_pulse := sin(seconds * 3.2) * 0.5 + 0.5
		canvas.draw_rect(Rect2(104.0, TOP_Y + 182.0, 20.0, 10.0), Color(0.92, 0.90, 0.85, (0.12 + 0.08 * steam_pulse) * hall_mod))
		# Central Sunken Atrium skylight lighting beam (x = 920..1280)
		canvas.draw_rect(Rect2(960.0, TOP_Y + 136.0, 280.0, 56.0), Color(1.0, 0.88, 0.62, 0.15 * hall_mod))
		# 24h Smart Library interior soft ivory glow (x = 1480..1700)
		canvas.draw_rect(Rect2(1480.0, TOP_Y + 154.0, 220.0, 80.0), Color(0.88, 0.94, 1.0, 0.14 * hall_mod))
		# Commuters strolling across B4 Promenade
		for j in range(2):
			var dir4 := -1.0 if j == 0 else 1.0
			var px4 := 220.0 + fposmod(seconds * (16.0 + float(j) * 4.0) * dir4 + float(j) * 620.0, 1600.0)
			var py4 := TOP_Y + 238.0
			var bob4 := 1.0 if int(seconds * 4.5 + float(j)) % 2 == 1 else 0.0
			var sil4 := Color(0.24, 0.28, 0.35, 0.82 * hall_mod)
			canvas.draw_rect(Rect2(floorf(px4), py4 - 15.0 + bob4, 4.0, 15.0), sil4)
			canvas.draw_rect(Rect2(floorf(px4 + 0.5), py4 - 19.0 + bob4, 3.0, 3.5), sil4)

	# 4. B5 站台运行层 (深铁 7 号线深蓝 #1446b4, y_local = 260..382, TOP_Y + 260..382)
	if depth >= 270.0:
		var is_huaxin := MetroLine.station() == "华新"
		var b5_col := LINE7_BLUE if is_huaxin else MetroLine.colour()
		var b5_label := "7号线 往太安 / 往西丽湖" if is_huaxin else ("%s 深埋换乘站台" % MetroLine.line())
		# Subtle line-colour header ribbon above B5 PSD glass
		canvas.draw_rect(Rect2(0.0, TOP_Y + 272.0, TEX_W, 4.0), Color(b5_col.r, b5_col.g, b5_col.b, 0.72 * hall_mod))
		# Hanging transfer sign
		canvas.draw_rect(Rect2(1010.0, TOP_Y + 263.0, 168.0, 14.0), Color(0.08, 0.11, 0.16, 0.92 * hall_mod))
		canvas.draw_rect(Rect2(1012.0, TOP_Y + 265.0, 5.0, 10.0), Color(b5_col.r, b5_col.g, b5_col.b, 0.92 * hall_mod))
		if font:
			canvas.draw_string(font, Vector2(1022.0, TOP_Y + 273.5), b5_label, HORIZONTAL_ALIGNMENT_LEFT, 150.0, 8, Color(0.82, 0.88, 0.94, 0.92 * hall_mod))
		# Periodic passing B5 Line 7 train behind PSD glass (every ~85s, staggered from B2 Line 3)
		var t_phase := fposmod(seconds + 45.0, 85.0)
		if t_phase < 18.0 and station_light > 0.2:
			var u := t_phase / 18.0
			var tx := lerpf(-520.0, TEX_W + 60.0, u)
			canvas.draw_rect(Rect2(tx, TOP_Y + 286.0, 480.0, 62.0), Color(0.24, 0.28, 0.35, 0.62 * hall_mod))
			canvas.draw_rect(Rect2(tx, TOP_Y + 314.0, 480.0, 4.0), Color(b5_col.r, b5_col.g, b5_col.b, 0.88 * hall_mod))
			for wx in range(16, 460, 32):
				canvas.draw_rect(Rect2(tx + float(wx), TOP_Y + 296.0, 18.0, 12.0), Color(0.92, 0.90, 0.78, 0.38 * hall_mod))

	# 5. B5 Sub-track Bedrock seepage drip (every 8s)
	if depth >= 390.0:
		var drop_u := fposmod(seconds, 8.0)
		if drop_u < 1.2:
			var dy := TOP_Y + 396.0 + (drop_u / 1.2) * (drop_u / 1.2) * 36.0
			canvas.draw_rect(Rect2(662.0, floorf(dy), 1.5, 2.5), Color(0.48, 0.62, 0.74, 0.45))

	return depth


static func underground_hit_boxes(view_size: Vector2, target_rect: Rect2, base_size: Vector2) -> Array[Dictionary]:
	var boxes: Array[Dictionary] = []
	var depth := visible_depth(view_size, target_rect, base_size)
	if depth <= 10.0:
		return boxes

	# B3 Control Room
	if depth >= 30.0:
		boxes.append({"kind": "control_room", "id": 0, "rect": Rect2(152.0, TOP_Y + 14.0, 266.0, 78.0)})
	# B4 Food Street
	if depth >= 150.0:
		boxes.append({"kind": "food_street", "id": 0, "rect": Rect2(80.0, TOP_Y + 130.0, 660.0, 108.0)})
		boxes.append({"kind": "art_atrium", "id": 0, "rect": Rect2(760.0, TOP_Y + 120.0, 680.0, 118.0)})
		boxes.append({"kind": "smart_library", "id": 0, "rect": Rect2(1460.0, TOP_Y + 130.0, 380.0, 108.0)})
	# B5 Line 7 Platform
	if depth >= 280.0:
		boxes.append({"kind": "line7_platform", "id": 0, "rect": Rect2(80.0, TOP_Y + 260.0, 1800.0, 92.0)})
	return boxes

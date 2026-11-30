extends RefCounted

# Street furniture for the near sidewalk and the far promenade.
#
# The painted backdrop only carried the road and the paving, so the right half
# of the corridor (x = 1200..2172) read as empty next to the dense left end
# (subway entrance + escalator + bus stop). These pieces give that half the same
# rhythm without adding simulation: a bike-sharing row, a back-lit convenience
# kiosk, benches facing the water, bins and a vending machine.
#
# Everything here is drawn BEFORE the Y-sorted walkers, so pedestrians always
# pass in front of it, exactly like the curbside planters.

const Art = preload("res://scripts/art.gd")

const BIKE_ROW_X := 1234.0
const BIKE_COUNT := 7
const BIKE_STEP := 26.0
const BIKE_FOOT_Y := 550.6
const BIKE_COLOURS: Array[Color] = [Color("f0c33c"), Color("25c8c8"), Color("2f6fe4")]

# Second painted bay right beside the subway entrance (x = 452 + shift) so
# cyclists can ride in, park their share bike, and walk straight into Huaxin.
const METRO_BAY_X := 452.0
const METRO_BIKE_COUNT := 5
const METRO_BIKE_STEP := 26.0
# 0 = empty, 1 = reserved by an incoming cyclist, 2 = parked in bay.
static var _metro_slots: Array[int] = [2, 2, 0, 0, 0]
static var _metro_designs: Array[int] = [0, 1, 2, 0, 1]

const NEAR_FOOT_Y := 549.6
const NEAR_BENCH_X := 1440.0
const BIN_X := 1578.0
const KIOSK_X := 1636.0
const KIOSK_W := 80.0

# Authored at 3x by tools/gen_street_props.py and downsampled by Art.smooth,
# the same density trick the vehicle fleet uses, so spokes, shelves and the
# shop lettering survive instead of turning into live primitives blobs.
const BIKE_ART: Texture2D = preload("res://assets/street/shared-bikes.png")
const KIOSK_ART: Texture2D = preload("res://assets/street/kiosk.png")
const WARM_BEE_ART: Texture2D = preload("res://assets/street/warm-bee-station.png")
const BATTERY_ART: Texture2D = preload("res://assets/street/battery-cabinet.png")
const BREAKFAST_ART: Texture2D = preload("res://assets/street/breakfast-cart.png")
const DESSERT_ART: Texture2D = preload("res://assets/street/dessert-cart.png")
const SMART_POLE_ART: Texture2D = preload("res://assets/street/smart-pole.png")
const BIRD_DECK_ART: Texture2D = preload("res://assets/street/bird-deck.png")
const WATER_LIFEBUOY_ART: Texture2D = preload("res://assets/street/water-lifebuoy.png")

const BREAKFAST_X := 620.0
const WARM_BEE_X := 1732.0
const BATTERY_X := 1824.0
const DESSERT_X := 1910.0
const SMART_POLE_X := 2124.0
const CHESS_X := 330.0
const WATER_LIFEBUOY_X := 434.0
const BIRD_DECK_X := 1958.0

const BIKE_SCENE := Vector2(26.0, 22.0)
const BIKE_ART_STEP := 78.0
const BIKE_ART_H := 66.0
const KIOSK_SCENE := Vector2(80.0, 60.0)

# The promenade benches sit by the railing (water at y < 446) and face the water,
# so they are seen from behind; y = 468 keeps walkers (feet y ~= 473) in front.
const FAR_FOOT_Y := 468.4
const FAR_BENCH_A := 1548.0
const FAR_BENCH_B := 1706.0
const FAR_BIN_X := 1642.0
const FAR_VENDING_X := 1838.0

# The bench from assets/shenzhen-shelter-back.png (see tools/gen_shelter_back.py):
# the back-facing variant the near bus shelter uses. Bench occupies image
# x 240..1023, y 538..784 and maps to 81 x 25.5 scene pixels.
const BENCH_SOURCE := Rect2(240, 538, 783, 246)
const BENCH_SIZE := Vector2(81, 25.5)


static func metro_slot_x(slot: int, shift: float = 0.0) -> float:
	return METRO_BAY_X + shift + METRO_BIKE_STEP * float(clampi(slot, 0, METRO_BIKE_COUNT - 1))


static func claim_free_metro_slot() -> int:
	for i in range(METRO_BIKE_COUNT):
		if _metro_slots[i] == 0:
			_metro_slots[i] = 1
			return i
	# If the bay is full of parked bikes, recycle one parked slot so cyclists keep arriving.
	for i in range(METRO_BIKE_COUNT):
		if _metro_slots[i] == 2:
			_metro_slots[i] = 1
			return i
	return -1


static func park_metro_slot(slot: int, design: int) -> void:
	if slot < 0 or slot >= METRO_BIKE_COUNT: return
	_metro_slots[slot] = 2
	_metro_designs[slot] = posmod(design, 3)


static func release_metro_slot(slot: int) -> void:
	if slot < 0 or slot >= METRO_BIKE_COUNT: return
	_metro_slots[slot] = 0


static func metro_parked_count() -> int:
	var n := 0
	for s in _metro_slots:
		if s == 2: n += 1
	return n


static func _breakfast_fits(shift: float) -> bool:
	return 415.0 + shift + 16.0 < BREAKFAST_X


static func draw_near_side(canvas: Node2D, font: Font, bench_back: Texture2D, seconds: float, shift: float = 0.0, hour: float = 12.0, rain: float = 0.0) -> void:
	_metro_bike_bay(canvas, seconds, shift)
	if _breakfast_fits(shift):
		_breakfast_cart(canvas, seconds, hour, rain)
	_bike_row(canvas, seconds)
	_bench(canvas, bench_back, NEAR_BENCH_X, NEAR_FOOT_Y, 1.0)
	_bin(canvas, BIN_X, NEAR_FOOT_Y, 1.0)
	_kiosk(canvas, font, seconds)
	_warm_bee_station(canvas, seconds, hour)
	_battery_cabinet(canvas, seconds)
	_dessert_cart(canvas, seconds, hour, rain)
	_smart_pole(canvas, seconds)


static func draw_far_promenade(canvas: Node2D, font: Font, bench_back: Texture2D, seconds: float, hour: float = 12.0, rain: float = 0.0) -> void:
	# These benches sit by the promenade railing and face the sea (Shenzhen Bay),
	# so the viewer sees them from behind (bench_back), enjoying the coastal breeze.
	_tai_chi_corner(canvas, seconds, hour, rain)
	_chess_table(canvas, seconds, hour, rain)
	_water_lifebuoy(canvas)
	_bench(canvas, bench_back, FAR_BENCH_A, FAR_FOOT_Y, 0.82)
	_bench(canvas, bench_back, FAR_BENCH_B, FAR_FOOT_Y, 0.82)
	_bin(canvas, FAR_BIN_X, FAR_FOOT_Y, 0.84)
	_vending(canvas, FAR_VENDING_X, FAR_FOOT_Y, 0.84, seconds)


static func draw_migratory_birds(canvas: Node2D, seconds: float, hour: float, rain: float) -> void:
	if rain > 0.25: return
	var active := (hour >= 6.0 and hour < 9.5) or (hour >= 16.0 and hour < 19.2)
	if not active: return
	# Loose V-formation of Shenzhen Bay egrets gliding slowly across the right bay sky.
	var base_x := 2190.0 - fposmod(seconds * 11.0, 560.0)
	var base_y := 338.0 + sin(seconds * 0.45) * 4.0
	for i in range(6):
		var side := -1.0 if i % 2 == 0 else 1.0
		var rank := float((i + 1) / 2)
		var bx := base_x + rank * 15.0 + float(i) * 3.0
		if bx < 1620.0 or bx > 2170.0: continue
		var by := base_y + side * rank * 4.5 + sin(seconds * 1.4 + float(i) * 0.9) * 1.5
		var flap := sin(seconds * 6.0 + float(i) * 1.1)
		var wy := -1.4 if flap > 0.15 else (1.2 if flap < -0.25 else 0.0)
		var col := Color(0.95, 0.97, 0.99, 0.88)
		canvas.draw_rect(Rect2(floorf(bx), floorf(by), 2.5, 1.0), col)
		canvas.draw_rect(Rect2(floorf(bx - 1.5), floorf(by + wy), 1.5, 1.0), col)
		canvas.draw_rect(Rect2(floorf(bx + 2.5), floorf(by + wy), 1.5, 1.0), col)


static func hit_boxes(shift: float = 0.0, hour: float = 12.0, rain: float = 0.0) -> Array:
	var out: Array = [
		{"kind": "bike_share_metro", "id": 0, "rect": Rect2(METRO_BAY_X + shift - 6.0, BIKE_FOOT_Y - 26.0, METRO_BIKE_STEP * METRO_BIKE_COUNT + 6.0, 27.0)},
		{"kind": "bike_share", "id": 0, "rect": Rect2(BIKE_ROW_X - 6.0, BIKE_FOOT_Y - 26.0, BIKE_STEP * BIKE_COUNT + 6.0, 27.0)},
		{"kind": "kiosk", "id": 0, "rect": Rect2(KIOSK_X - 1.0, NEAR_FOOT_Y - KIOSK_SCENE.y - 1.0, KIOSK_SCENE.x + 2.0, KIOSK_SCENE.y + 2.0)},
		{"kind": "warm_bee", "id": 0, "rect": Rect2(WARM_BEE_X, NEAR_FOOT_Y - 46.0, 76.0, 46.0)},
		{"kind": "battery_cabinet", "id": 0, "rect": Rect2(BATTERY_X, NEAR_FOOT_Y - 46.0, 34.0, 46.0)},
		{"kind": "smart_pole", "id": 0, "rect": Rect2(SMART_POLE_X, NEAR_FOOT_Y - 84.0, 22.0, 84.0)},
	]
	if _breakfast_fits(shift):
		out.append({"kind": "breakfast_cart", "id": 0, "rect": Rect2(BREAKFAST_X, NEAR_FOOT_Y - 38.0, 64.0, 38.0)})
	if hour >= 18.0 and hour < 23.5 and rain < 0.45:
		out.append({"kind": "dessert_cart", "id": 0, "rect": Rect2(DESSERT_X, NEAR_FOOT_Y - 38.0, 58.0, 38.0)})
	return out


static func far_hit_boxes(hour: float = 12.0, rain: float = 0.0) -> Array:
	var out: Array = [
		{"kind": "water_lifebuoy", "id": 0, "rect": Rect2(WATER_LIFEBUOY_X, FAR_FOOT_Y - 28.0, 36.0, 28.0)},
		{"kind": "vending", "id": 0, "rect": Rect2(FAR_VENDING_X - 2.0, FAR_FOOT_Y - 26.0, 21.0, 27.0)},
		{"kind": "promenade_bench", "id": 0, "rect": Rect2(FAR_BENCH_A - 2.0, FAR_FOOT_Y - 22.0, 71.0, 23.0)},
		{"kind": "promenade_bench", "id": 1, "rect": Rect2(FAR_BENCH_B - 2.0, FAR_FOOT_Y - 22.0, 71.0, 23.0)},
	]
	if hour >= 14.0 and hour < 18.0 and rain < 0.35:
		out.append({"kind": "chess_table", "id": 0, "rect": Rect2(CHESS_X - 4.0, FAR_FOOT_Y - 26.0, 56.0, 27.0)})
	return out


# --- shared bits -------------------------------------------------------------

static func _ground_shadow(canvas: Node2D, center_x: float, foot_y: float, rx: float, ry: float, alpha: float = 0.20) -> void:
	var points := PackedVector2Array()
	for i in range(17):
		var angle := TAU * float(i) / 16.0
		points.append(Vector2(center_x + cos(angle) * rx, foot_y + sin(angle) * ry))
	canvas.draw_colored_polygon(points, Color(0.05, 0.07, 0.09, alpha))


static func _bench(canvas: Node2D, bench: Texture2D, x: float, foot_y: float, scale: float) -> void:
	var size := BENCH_SIZE * scale
	_ground_shadow(canvas, x + size.x * 0.5, foot_y, size.x * 0.52, 2.4 * scale, 0.22)
	canvas.draw_texture_rect_region(Art.smooth(bench), Rect2(x, foot_y - size.y, size.x, size.y), BENCH_SOURCE)


static func _bin(canvas: Node2D, x: float, foot_y: float, scale: float) -> void:
	var w := 13.0 * scale
	var h := 17.0 * scale
	_ground_shadow(canvas, x + w * 0.5, foot_y, w * 0.62, 2.0 * scale)
	canvas.draw_rect(Rect2(x, foot_y - h, w, h), Color("5b6560"))
	canvas.draw_rect(Rect2(x, foot_y - h, w * 0.42, h), Color("6d7871"))
	# Lid, mouth and the band that keeps litter out.
	canvas.draw_rect(Rect2(x - 0.8, foot_y - h - 3.0 * scale, w + 1.6, 3.0 * scale), Color("3c4541"))
	canvas.draw_rect(Rect2(x + w * 0.24, foot_y - h - 1.6 * scale, w * 0.52, 1.6 * scale), Color("242b28"))
	canvas.draw_rect(Rect2(x, foot_y - h * 0.52, w, 1.0 * scale), Color("4a534f"))
	canvas.draw_line(Vector2(x + 0.6, foot_y - h), Vector2(x + 0.6, foot_y), Color("7d877f"), 0.5)


# --- bike sharing row --------------------------------------------------------

static func _metro_bike_bay(canvas: Node2D, seconds: float, shift: float) -> void:
	var x0 := METRO_BAY_X + shift
	var rail_y := BIKE_FOOT_Y + 1.4
	var rail_x1 := x0 + METRO_BIKE_STEP * float(METRO_BIKE_COUNT - 1) + BIKE_SCENE.x - 1.0
	canvas.draw_line(Vector2(x0 - 7.0, rail_y), Vector2(rail_x1, rail_y),
		Color(0.93, 0.96, 0.97, 0.50), 0.9)
	for end_x in [x0 - 7.0, rail_x1]:
		canvas.draw_line(Vector2(end_x, rail_y - 2.6), Vector2(end_x, rail_y),
			Color(0.93, 0.96, 0.97, 0.50), 0.9)
	for i in range(METRO_BIKE_COUNT):
		if _metro_slots[i] != 2: continue
		var design := _metro_designs[i] % 3
		var x := x0 + METRO_BIKE_STEP * float(i)
		_ground_shadow(canvas, x + BIKE_SCENE.x * 0.5, BIKE_FOOT_Y - 0.2, 11.0, 1.7, 0.20)
		canvas.draw_texture_rect_region(
			Art.smooth(BIKE_ART),
			Rect2(x, BIKE_FOOT_Y - BIKE_SCENE.y, BIKE_SCENE.x, BIKE_SCENE.y),
			Rect2(BIKE_ART_STEP * float(design), 0.0, BIKE_ART_STEP, BIKE_ART_H))
		var blink := 0.5 + 0.5 * sin(seconds * 1.7 + float(i) * 2.1 + 1.2)
		if blink > 0.35:
			canvas.draw_circle(Vector2(x + 7.9, BIKE_FOOT_Y - 6.4), 0.75,
				Color(0.42, 0.95, 0.78, 0.30 + 0.55 * blink))


static func draw_riding_bike(canvas: Node2D, x: float, foot_y: float, design: int, wheel_angle: float, lock_blink: float = 0.0, dir: int = -1) -> void:
	var d := posmod(design, 3)
	_ground_shadow(canvas, x + BIKE_SCENE.x * 0.5, foot_y - 0.2, 11.5, 1.8, 0.22)
	var tex: Texture2D = Art.smooth(BIKE_ART) if dir >= 0 else Art.flipped(BIKE_ART)
	var src_x := BIKE_ART_STEP * float(d) if dir >= 0 else float(BIKE_ART.get_width()) - BIKE_ART_STEP * float(d + 1)
	canvas.draw_texture_rect_region(
		tex,
		Rect2(x, foot_y - BIKE_SCENE.y, BIKE_SCENE.x, BIKE_SCENE.y),
		Rect2(src_x, 0.0, BIKE_ART_STEP, BIKE_ART_H))
	# Rotating spokes on both wheels (hubs at x=5.6 and 20.4, y=foot_y-6.5).
	if wheel_angle > 0.001:
		var spin := wheel_angle * float(dir)
		for hub_dx in [5.6, 20.4]:
			var hc := Vector2(x + hub_dx, foot_y - 6.5)
			for k in range(2):
				var ang := spin + float(k) * (PI * 0.5)
				var spoke := Vector2(cos(ang), sin(ang)) * 3.2
				canvas.draw_line(hc - spoke, hc + spoke, Color(0.86, 0.90, 0.92, 0.50), 0.75)
	if lock_blink > 0.1:
		var lock_dx := 7.9 if dir >= 0 else (BIKE_SCENE.x - 7.9)
		canvas.draw_circle(Vector2(x + lock_dx, foot_y - 6.4), 1.15,
			Color(0.35, 0.98, 0.72, clampf(lock_blink, 0.0, 1.0)))


static func _bike_row(canvas: Node2D, seconds: float) -> void:
	# Shenzhen share bikes line up in painted bays instead of racks: a thin white
	# band with L-shaped end caps on the paving, right under the wheels.
	var rail_y := BIKE_FOOT_Y + 1.4
	var rail_x1 := BIKE_ROW_X + BIKE_STEP * float(BIKE_COUNT - 1) + BIKE_SCENE.x - 1.0
	canvas.draw_line(Vector2(BIKE_ROW_X - 7.0, rail_y), Vector2(rail_x1, rail_y),
		Color(0.93, 0.96, 0.97, 0.50), 0.9)
	for end_x in [BIKE_ROW_X - 7.0, rail_x1]:
		canvas.draw_line(Vector2(end_x, rail_y - 2.6), Vector2(end_x, rail_y),
			Color(0.93, 0.96, 0.97, 0.50), 0.9)
	for i in range(BIKE_COUNT):
		var design := i % 3
		var x := BIKE_ROW_X + BIKE_STEP * float(i)
		_ground_shadow(canvas, x + BIKE_SCENE.x * 0.5, BIKE_FOOT_Y - 0.2, 11.0, 1.7, 0.20)
		canvas.draw_texture_rect_region(
			Art.smooth(BIKE_ART),
			Rect2(x, BIKE_FOOT_Y - BIKE_SCENE.y, BIKE_SCENE.x, BIKE_SCENE.y),
			Rect2(BIKE_ART_STEP * float(design), 0.0, BIKE_ART_STEP, BIKE_ART_H))
		# Smart-lock LED: the only thing that moves in a parked row.
		var blink := 0.5 + 0.5 * sin(seconds * 1.7 + float(i) * 1.9)
		if blink > 0.35:
			canvas.draw_circle(Vector2(x + 7.9, BIKE_FOOT_Y - 6.4), 0.75,
				Color(0.42, 0.95, 0.78, 0.30 + 0.55 * blink))


# --- convenience kiosk -------------------------------------------------------

static func _kiosk(canvas: Node2D, font: Font, seconds: float) -> void:
	# The shopfront is a 3x sprite: awning stripes, fridge bottles, shelf price
	# tags, the oden pot and the sliding door reflections were all drawn there.
	var x := KIOSK_X
	var top := NEAR_FOOT_Y - KIOSK_SCENE.y
	_ground_shadow(canvas, x + KIOSK_SCENE.x * 0.5, NEAR_FOOT_Y - 0.2, 33.0, 3.2, 0.26)
	canvas.draw_texture_rect(Art.smooth(KIOSK_ART),
		Rect2(x, top, KIOSK_SCENE.x, KIOSK_SCENE.y), false)


# --- vending machine ---------------------------------------------------------

static func _vending(canvas: Node2D, x: float, foot_y: float, scale: float, seconds: float) -> void:
	var w := 17.0 * scale
	var h := 29.0 * scale
	_ground_shadow(canvas, x + w * 0.5, foot_y, w * 0.66, 2.2 * scale)
	canvas.draw_rect(Rect2(x, foot_y - h, w, h), Color("c14a3e"))
	canvas.draw_rect(Rect2(x, foot_y - h, w, 2.2 * scale), Color("8f342b"))
	canvas.draw_rect(Rect2(x + 1.6, foot_y - h + 3.4 * scale, w - 3.2, h * 0.46), Color("1e343b"))
	for row in range(2):
		for column in range(3):
			var px := x + 3.0 + float(column) * 4.4
			var py := foot_y - h + 5.0 * scale + float(row) * 3.6
			var tint: Color = [Color("e8d26a"), Color("6fbf7a"), Color("6aa6e0")][(row * 3 + column) % 3]
			canvas.draw_rect(Rect2(px, py, 2.6, 2.4), tint)
		canvas.draw_line(Vector2(x + 2.2, foot_y - h + 8.6 * scale + float(row) * 3.6), Vector2(x + w - 2.2, foot_y - h + 8.6 * scale + float(row) * 3.6), Color("7f9aa0"), 0.4)
	canvas.draw_rect(Rect2(x + w * 0.34, foot_y - h * 0.42, w * 0.32, h * 0.16), Color("26383d"))
	canvas.draw_rect(Rect2(x + 1.6, foot_y - h * 0.22, w - 3.2, 2.0 * scale), Color("f0d9b8"))
	canvas.draw_line(Vector2(x + 0.6, foot_y - h), Vector2(x + 0.6, foot_y), Color("e6e0d4"), 0.5)
	# The lit button strip pulses just enough to catch the eye in a still frame.
	var pulse := 0.5 + 0.5 * sin(seconds * 2.2 + x * 0.05)
	canvas.draw_circle(Vector2(x + w - 3.4, foot_y - h * 0.32), 0.9, Color(0.55, 0.92, 0.85, 0.35 + 0.35 * pulse))


# --- Shenzhen street-life props (Batch A) ------------------------------------

static func _breakfast_cart(canvas: Node2D, seconds: float, hour: float, rain: float) -> void:
	var x := BREAKFAST_X
	var top := NEAR_FOOT_Y - 38.0
	_ground_shadow(canvas, x + 32.0, NEAR_FOOT_Y, 28.0, 2.6, 0.24)
	canvas.draw_texture_rect(Art.smooth(BREAKFAST_ART), Rect2(x, top, 64.0, 38.0), false)
	var is_open := hour >= 6.0 and hour < 9.6 and rain < 0.55
	if is_open:
		# Rising cheung-fun steam puffs above the bamboo steamer.
		for k in range(3):
			var u := fposmod(seconds * 0.55 + float(k) * 0.33, 1.0)
			var sx := x + 15.0 + sin(seconds * 1.8 + float(k)) * 2.0
			var sy := top + 13.0 - u * 11.0
			canvas.draw_rect(Rect2(floorf(sx), floorf(sy), 2.5, 2.0), Color(0.95, 0.96, 0.98, (1.0 - u) * 0.55))
	else:
		# Roller shutter pulled down cleanly when closed.
		canvas.draw_rect(Rect2(x + 7.5, top + 10.5, 49.0, 11.5), Color(0.56, 0.60, 0.64, 0.95))
		for ry in [13.0, 16.0, 19.0]:
			canvas.draw_line(Vector2(x + 8.0, top + ry), Vector2(x + 56.0, top + ry), Color(0.42, 0.46, 0.50, 0.8), 0.6)


static func _warm_bee_station(canvas: Node2D, seconds: float, hour: float) -> void:
	var x := WARM_BEE_X
	var top := NEAR_FOOT_Y - 46.0
	_ground_shadow(canvas, x + 38.0, NEAR_FOOT_Y, 34.0, 2.8, 0.26)
	canvas.draw_texture_rect(Art.smooth(WARM_BEE_ART), Rect2(x, top, 76.0, 46.0), false)
	var is_open := hour >= 6.0 and hour < 23.0
	if not is_open:
		# Closed shutter over window & door after 23:00.
		canvas.draw_rect(Rect2(x + 7.5, top + 19.0, 61.5, 24.5), Color(0.32, 0.36, 0.42, 0.92))
	else:
		var pulse := 0.5 + 0.5 * sin(seconds * 1.4)
		canvas.draw_rect(Rect2(x + 29.0, top + 20.5, 38.5, 14.0), Color(1.0, 0.88, 0.58, 0.08 + 0.05 * pulse))


static func _battery_cabinet(canvas: Node2D, seconds: float) -> void:
	var x := BATTERY_X
	var top := NEAR_FOOT_Y - 46.0
	_ground_shadow(canvas, x + 17.0, NEAR_FOOT_Y, 15.0, 2.2, 0.24)
	canvas.draw_texture_rect(Art.smooth(BATTERY_ART), Rect2(x, top, 34.0, 46.0), false)
	# Subtle breathing status LEDs on the 8 bays.
	var blink := 0.5 + 0.5 * sin(seconds * 2.6)
	canvas.draw_circle(Vector2(x + 7.6, top + 16.0), 0.9, Color(0.28, 0.96, 0.66, 0.45 + 0.45 * blink))
	canvas.draw_circle(Vector2(x + 20.1, top + 30.4), 0.9, Color(0.98, 0.74, 0.24, 0.45 + 0.45 * (1.0 - blink)))


static func _dessert_cart(canvas: Node2D, seconds: float, hour: float, rain: float) -> void:
	if hour < 18.0 or hour >= 23.5 or rain > 0.45: return
	var x := DESSERT_X
	var top := NEAR_FOOT_Y - 38.0
	_ground_shadow(canvas, x + 29.0, NEAR_FOOT_Y, 25.0, 2.4, 0.24)
	canvas.draw_texture_rect(Art.smooth(DESSERT_ART), Rect2(x, top, 58.0, 38.0), false)
	var glow := 0.65 + 0.35 * sin(seconds * 2.0 + 0.8)
	for lx in [10.0, 22.0, 36.0, 48.0]:
		canvas.draw_circle(Vector2(x + lx, top + 12.2), 2.2, Color(1.0, 0.82, 0.40, 0.25 * glow))


static func _smart_pole(canvas: Node2D, seconds: float) -> void:
	var x := SMART_POLE_X
	var top := NEAR_FOOT_Y - 84.0
	_ground_shadow(canvas, x + 11.0, NEAR_FOOT_Y, 7.0, 1.8, 0.22)
	canvas.draw_texture_rect(Art.smooth(SMART_POLE_ART), Rect2(x, top, 22.0, 84.0), false)
	var pulse := 0.5 + 0.5 * sin(seconds * 1.9)
	canvas.draw_rect(Rect2(x + 7.5, top + 37.5, 7.0, 2.2), Color(0.38, 0.94, 0.82, 0.45 + 0.35 * pulse))


static func _water_lifebuoy(canvas: Node2D) -> void:
	var x := WATER_LIFEBUOY_X
	var top := FAR_FOOT_Y - 28.0
	_ground_shadow(canvas, x + 18.0, FAR_FOOT_Y, 15.0, 1.8, 0.18)
	canvas.draw_texture_rect(Art.smooth(WATER_LIFEBUOY_ART), Rect2(x, top, 36.0, 28.0), false)


static func _bird_deck(canvas: Node2D, seconds: float, hour: float, rain: float) -> void:
	var x := BIRD_DECK_X
	var foot_y := 466.0
	var top := foot_y - 32.0
	_ground_shadow(canvas, x + 40.0, foot_y, 38.0, 2.0, 0.20)
	canvas.draw_texture_rect(Art.smooth(BIRD_DECK_ART), Rect2(x, top, 80.0, 32.0), false)
	var watching := rain < 0.35 and ((hour >= 6.0 and hour < 9.5) or (hour >= 16.0 and hour < 19.2))
	if watching:
		# Subtle birder silhouette leaning gently toward the spotting scope.
		var nod := 0.6 if sin(seconds * 1.1) > 0.4 else 0.0
		var px := x + 43.0
		var py := foot_y - 4.0
		canvas.draw_rect(Rect2(px, py - 11.0, 4.0, 11.0), Color("2f3b48"))
		canvas.draw_rect(Rect2(px - 0.5, py - 19.0 + nod, 5.5, 8.5), Color("4f6b58"))
		canvas.draw_rect(Rect2(px + 1.0, py - 23.0 + nod, 3.6, 3.8), Color("d8a18c"))
		canvas.draw_rect(Rect2(px + 0.5, py - 24.2 + nod, 5.2, 1.6), Color("6e5d48"))


static func _chess_table(canvas: Node2D, seconds: float, hour: float, rain: float) -> void:
	if hour < 14.0 or hour >= 18.0 or rain > 0.35: return
	var x := CHESS_X
	var y := FAR_FOOT_Y
	_ground_shadow(canvas, x + 22.0, y, 22.0, 1.8, 0.18)
	# Stone park table + two stools + two elders hunched over a Chinese chess board.
	canvas.draw_rect(Rect2(x + 14.0, y - 9.0, 16.0, 2.2), Color("b8b4aa"))
	canvas.draw_rect(Rect2(x + 20.0, y - 7.0, 4.0, 7.0), Color("8d8b84"))
	canvas.draw_rect(Rect2(x + 16.0, y - 9.8, 12.0, 1.0), Color("d4b47c"))
	# Two elders facing the board (subtle pondering bob).
	var move_a := 1.0 if sin(seconds * 0.7) > 0.55 else 0.0
	for k in range(2):
		var ex := x + (6.0 if k == 0 else 33.0)
		var shirt := Color("d6d0c4") if k == 0 else Color("5c7286")
		canvas.draw_rect(Rect2(ex, y - 8.0, 5.0, 8.0), Color("363d48"))
		canvas.draw_rect(Rect2(ex + (1.0 if k == 0 else -1.0), y - 16.0 + (move_a if k == 0 else 0.0), 5.5, 8.5), shirt)
		canvas.draw_rect(Rect2(ex + (1.5 if k == 0 else 0.0), y - 20.0 + (move_a if k == 0 else 0.0), 3.6, 3.8), Color("d8a18c"))
		canvas.draw_rect(Rect2(ex + (1.5 if k == 0 else 0.0), y - 21.0 + (move_a if k == 0 else 0.0), 3.6, 1.4), Color("cfd2d6"))


static func _tai_chi_corner(canvas: Node2D, seconds: float, hour: float, rain: float) -> void:
	if hour < 6.0 or hour >= 7.6 or rain > 0.3: return
	var y := FAR_FOOT_Y + 0.6
	# Tiny Bluetooth speaker sitting on the curb/railing edge.
	canvas.draw_rect(Rect2(166.0, y - 4.0, 4.0, 4.0), Color("2c3440"))
	canvas.draw_rect(Rect2(167.0, y - 3.0, 2.0, 1.2), Color("58d6b8"))
	# Three practitioners performing slow synchronized Tai Chi arm sweep.
	var sweep := sin(seconds * 0.9) * 3.2
	for i in range(3):
		var px := 184.0 + float(i) * 26.0
		_ground_shadow(canvas, px + 2.5, y, 4.5, 1.2, 0.16)
		canvas.draw_rect(Rect2(px + 0.5, y - 10.0, 4.2, 10.0), Color("303844"))
		canvas.draw_rect(Rect2(px, y - 19.0, 5.4, 9.2), Color("ebe8e0"))
		canvas.draw_rect(Rect2(px + 1.0, y - 23.0, 3.4, 3.6), Color("d8a18c"))
		canvas.draw_line(Vector2(px + 2.8, y - 16.5), Vector2(px + 7.5 + sweep, y - 14.5 - absf(sweep) * 0.4), Color("ebe8e0"), 1.3)

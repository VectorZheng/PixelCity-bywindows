extends RefCounted

# Game-feel 3D vehicle visual polish & dynamic motion VFX:
#   - Tracks per-vehicle velocity & acceleration across frames (buses, scripted SUV, flow cars & scooters)
#   - Spawns pixel-art tire dust / acceleration exhaust puffs (switching automatically to wet water-spray mist in rain!)
#   - Spawns & draws sleek aerodynamic slipstream wind arcs & trailing wake speed lines on cruising/fast vehicles
#   - Draws 3D undercarriage asphalt contact shadows, sliding cabin window sky-glints, LED DRLs & dynamic brake lights.

const Art = preload("res://scripts/art.gd")

var puffs: Array = []
var streaks: Array = []
var _prev_state := {}   # key -> {x: float, speed: float, puff_cd: float, streak_cd: float}
var _rng := RandomNumberGenerator.new()

func _init(seed_value: int = 20261129) -> void:
	_rng.seed = seed_value

func step(dt: float, entries: Array, raining: bool, wind_kmh: float = 10.0) -> void:
	if dt <= 0.0001: return
	var safe_dt := minf(dt, 0.12)
	var seen := {}
	var env_wind := clampf(wind_kmh * 0.35, 1.5, 10.0)

	for e in entries:
		var key := str(e.key)
		seen[key] = true
		var cur_x := float(e.x)
		var rect: Rect2 = e.rect
		var dir := int(e.dir)
		var kind := str(e.kind)
		var lane := int(e.lane)

		if not _prev_state.has(key):
			_prev_state[key] = {"x": cur_x, "speed": 0.0, "accel": 0.0, "puff_cd": _rng.randf_range(0.02, 0.14), "streak_cd": _rng.randf_range(0.04, 0.18)}
			continue

		var st: Dictionary = _prev_state[key]
		var dx := (cur_x - float(st.x)) * float(dir)
		# Ignore wrap-around teleports outside the visible road
		if absf(dx) > 90.0:
			st.x = cur_x
			st.speed = 0.0
			st.accel = 0.0
			continue

		var inst_speed := maxf(0.0, dx / safe_dt)
		var smooth_speed := lerpf(float(st.speed), inst_speed, clampf(safe_dt * 12.0, 0.0, 1.0))
		var accel := (smooth_speed - float(st.speed)) / safe_dt
		st.x = cur_x
		st.speed = smooth_speed
		st.accel = accel

		# Only spawn visible particles when near or on the canvas
		if rect.end.x < -30.0 or rect.position.x > 2202.0:
			continue

		# 1. Tire dust / tailpipe puffs / wet rain spray
		if smooth_speed > 5.5:
			st.puff_cd = float(st.puff_cd) - safe_dt
			var boost := clampf(accel / 20.0, 0.0, 1.5)
			var base_interval := 0.085 if kind == "bus" else (0.13 if kind == "scooter" else 0.095)
			if raining: base_interval *= 0.68
			if boost > 0.22: base_interval *= 0.45
			if float(st.puff_cd) <= 0.0:
				st.puff_cd = base_interval * _rng.randf_range(0.75, 1.22)
				var rear_wheel_x := rect.position.x + rect.size.x * (0.21 if dir > 0 else 0.79)
				var front_wheel_x := rect.position.x + rect.size.x * (0.78 if dir > 0 else 0.22)
				var tail_x := rect.position.x + (1.5 if dir > 0 else rect.size.x - 1.5)
				var gy := rect.end.y - (0.8 if kind == "scooter" else 1.8)
				var count := 2 if (boost > 0.28 or kind == "bus" or smooth_speed > 26.0) else 1
				for i in range(count):
					var pick := _rng.randf()
					var sx := tail_x if (i == 1 or pick < 0.48) else (rear_wheel_x if pick < 0.86 else front_wheel_x)
					sx -= float(dir) * _rng.randf_range(1.5, 5.5)
					var sy := gy - _rng.randf_range(0.2, 2.8)
					puffs.append({
						"lane": lane,
						"x": sx,
						"y": sy,
						"vx": -float(dir) * (smooth_speed * _rng.randf_range(0.20, 0.36) + _rng.randf_range(5.0, 12.0)) + env_wind * 0.25,
						"vy": -_rng.randf_range(5.5, 12.5) if not raining else -_rng.randf_range(8.5, 16.0),
						"size": _rng.randf_range(2.8, 4.5) * (1.28 if kind == "bus" else (0.80 if kind == "scooter" else 1.0)) * (1.0 + 0.30 * boost),
						"age": 0.0,
						"life": _rng.randf_range(0.46, 0.76) * (1.18 if boost > 0.3 else 1.0),
						"rain": raining,
						"tint": _rng.randf(),
					})

		# 2. Aerodynamic trailing wind streaks across normal & fast cruising speeds
		if smooth_speed > 14.0:
			st.streak_cd = float(st.streak_cd) - safe_dt
			var wind_k := clampf((smooth_speed - 12.0) / 34.0, 0.18, 1.0)
			if float(st.streak_cd) <= 0.0:
				st.streak_cd = lerpf(0.16, 0.055, wind_k) * _rng.randf_range(0.8, 1.2)
				var wy := rect.position.y + rect.size.y * _rng.randf_range(0.10, 0.74)
				var wx := rect.position.x + (rect.size.x * _rng.randf_range(0.05, 0.45) if dir > 0 else rect.size.x * _rng.randf_range(0.55, 0.95))
				streaks.append({
					"lane": lane,
					"x": wx,
					"y": wy,
					"dir": dir,
					"vx": -float(dir) * (smooth_speed * 0.48 + 18.0),
					"len": _rng.randf_range(13.0, 26.0) * (0.68 + 0.52 * wind_k),
					"age": 0.0,
					"life": _rng.randf_range(0.26, 0.44),
					"alpha": _rng.randf_range(0.34, 0.56) * wind_k,
				})

	# Prune departed vehicles
	for k in _prev_state.keys():
		if not seen.has(k):
			_prev_state.erase(k)

	for p in puffs:
		p.age = float(p.age) + safe_dt
		p.x = float(p.x) + float(p.vx) * safe_dt
		p.y = float(p.y) + float(p.vy) * safe_dt
		p.vx = float(p.vx) * exp(-safe_dt * 2.6)
		if bool(p.rain):
			p.vy = float(p.vy) + 18.0 * safe_dt   # water droplets arc up and fall back toward road
		else:
			p.vy = float(p.vy) * exp(-safe_dt * 2.0)
	puffs = puffs.filter(func(p): return float(p.age) < float(p.life))

	for s in streaks:
		s.age = float(s.age) + safe_dt
		s.x = float(s.x) + float(s.vx) * safe_dt
	streaks = streaks.filter(func(s): return float(s.age) < float(s.life))

func motion_for(key: String) -> Dictionary:
	return _prev_state.get(key, {"speed": 0.0, "accel": 0.0})

# Grounded 3D undercarriage shadow drawn BEFORE the vehicle body
static func draw_shadow(canvas: Node2D, rect: Rect2, kind: String) -> void:
	var pad_x := rect.size.x * (0.04 if kind == "bus" else 0.06)
	var sh_w := rect.size.x - pad_x * 2.0
	var sh_y := rect.end.y - (1.8 if kind == "scooter" else 3.2)
	var sh_h := 3.2 if kind == "scooter" else (5.2 if kind == "bus" else 4.6)
	# Soft ambient shadow + crisp dark chassis contact core
	canvas.draw_texture_rect(
		Art.rings("shadow", [[1.0, Color(0.02, 0.03, 0.06, 1.0)]]),
		Rect2(rect.position.x + pad_x - 2.0, sh_y - 0.5, sh_w + 4.0, sh_h + 1.4),
		false,
		Color(1, 1, 1, 0.34 if kind != "scooter" else 0.26)
	)
	canvas.draw_rect(Rect2(rect.position.x + pad_x + 2.0, sh_y + 0.6, sh_w - 4.0, sh_h * 0.45), Color(0.03, 0.04, 0.07, 0.36))

# 3D volumetric specular glints, LED DRLs, brake lights & live nose slipstream drawn AFTER the vehicle body
static func draw_body_polish_and_wind(canvas: Node2D, rect: Rect2, dir: int, kind: String, speed: float, accel: float, bounds_x: float) -> void:
	if rect.end.x < 0.0 or rect.position.x > bounds_x: return

	if kind != "scooter":
		# 1. Subtle roof-edge 3D sky highlight bevel
		var roof_x0 := rect.position.x + rect.size.x * (0.22 if kind != "bus" else 0.06)
		var roof_w := rect.size.x * (0.44 if kind != "bus" else 0.86)
		var roof_y := rect.position.y + (1.2 if kind == "bus" else 1.8)
		if roof_x0 >= 0.0 and roof_x0 + roof_w <= bounds_x:
			canvas.draw_line(Vector2(roof_x0, roof_y), Vector2(roof_x0 + roof_w, roof_y), Color(0.95, 0.98, 1.0, 0.22), 0.9)

		# 2. Sliding diagonal sky-reflection glint across cabin windows as the vehicle moves
		var glint_phase := fposmod(rect.position.x * 0.011, 1.0)
		var win_x0 := rect.position.x + rect.size.x * (0.28 if dir > 0 else 0.26)
		var win_w := rect.size.x * 0.44
		var gx := win_x0 + win_w * glint_phase
		var wy0 := rect.position.y + rect.size.y * (0.20 if kind == "bus" else 0.16)
		var wy1 := rect.position.y + rect.size.y * (0.48 if kind == "bus" else 0.42)
		if gx >= 2.0 and gx <= bounds_x - 4.0:
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(gx, wy0), Vector2(gx + 3.2, wy0),
				Vector2(gx + 0.8, wy1), Vector2(gx - 2.4, wy1)
			]), Color(0.92, 0.97, 1.0, 0.14))

		# 3. Crisp LED Daytime Running Light (front) & Dynamic Red Brake Light (rear when slowing/stopped)
		var nose_x := rect.end.x - 2.2 if dir > 0 else rect.position.x + 1.2
		var tail_x := rect.position.x + 1.2 if dir > 0 else rect.end.x - 2.4
		var lamp_y := rect.position.y + rect.size.y * (0.70 if kind == "bus" else 0.54)
		if nose_x >= 0.0 and nose_x <= bounds_x:
			canvas.draw_rect(Rect2(nose_x - 0.8, lamp_y - 0.6, 2.2, 1.2), Color(0.96, 0.98, 1.0, 0.78))
		var braking := accel < -4.5 or speed < 3.0
		if braking and tail_x >= 0.0 and tail_x <= bounds_x:
			canvas.draw_circle(Vector2(tail_x, lamp_y), 2.6, Color(1.0, 0.18, 0.14, 0.34))
			canvas.draw_rect(Rect2(tail_x - 1.0, lamp_y - 0.8, 2.0, 1.6), Color("ff3b30"))

	# 4. Live aerodynamic nose/roof slipstream ribbon & dual wake wind lines at cruising speed!
	var wind_k := clampf((speed - 13.0) / 32.0, 0.0, 1.0)
	if wind_k > 0.04:
		var f_sign := float(dir)
		var front_x := rect.end.x if dir > 0 else rect.position.x
		var rear_x := rect.position.x if dir > 0 else rect.end.x
		# Curved airflow skimming up from nose over windshield & roof
		var p0 := Vector2(front_x + f_sign * 1.5, rect.position.y + rect.size.y * 0.56)
		var p1 := Vector2(front_x - f_sign * rect.size.x * 0.22, rect.position.y + rect.size.y * 0.14)
		var p2 := Vector2(front_x - f_sign * rect.size.x * 0.62, rect.position.y - 1.6)
		if minf(p0.x, p2.x) >= 0.0 and maxf(p0.x, p2.x) <= bounds_x:
			canvas.draw_line(p0, p1, Color(0.94, 0.99, 1.0, 0.48 * wind_k), 1.15)
			canvas.draw_line(p1, p2, Color(0.90, 0.97, 1.0, 0.34 * wind_k), 1.0)
		# Dual fluttering wake speed lines off the rear roof spoiler & beltline
		var flutter := sin(rect.position.x * 0.24) * 4.5
		var wake_len := (13.0 + flutter) * (0.55 + 0.55 * wind_k)
		var wy_top := rect.position.y + rect.size.y * 0.22
		var wy_mid := rect.position.y + rect.size.y * 0.50
		var wx0 := rear_x + f_sign * 1.5
		var wx1 := rear_x - f_sign * wake_len
		var wx2 := rear_x - f_sign * (wake_len * 0.68)
		if minf(wx0, wx1) >= 0.0 and maxf(wx0, wx1) <= bounds_x:
			canvas.draw_line(Vector2(wx0, wy_top), Vector2(wx1, wy_top), Color(0.95, 0.99, 1.0, 0.48 * wind_k), 1.05)
			canvas.draw_line(Vector2(wx0, wy_mid), Vector2(wx2, wy_mid), Color(0.92, 0.98, 1.0, 0.34 * wind_k), 0.95)

func draw_lane_fx(canvas: Node2D, lane: int, bounds_x: float) -> void:
	# 3-tone pixel-art billowing dust puffs / wet rain spray mist
	for p in puffs:
		if int(p.lane) != lane: continue
		var px := float(p.x)
		if px < -10.0 or px > bounds_x + 10.0: continue
		var k := clampf(float(p.age) / float(p.life), 0.0, 1.0)
		var grow := 1.0 + k * 1.55
		var sz := float(p.size) * grow
		var alpha := (1.0 - k) * (1.0 - k * 0.32) * (0.62 if bool(p.rain) else 0.58)
		var base_c := Color("dceffb") if bool(p.rain) else Color("ded7c8").lerp(Color("f0eadc"), float(p.tint))
		var shade_c := Color("9abbd4") if bool(p.rain) else Color("9e9789")
		var hi_c := Color("ffffff") if bool(p.rain) else Color("faf6ec")
		var rx := roundf(px - sz * 0.5)
		var ry := roundf(float(p.y) - sz * 0.48)
		canvas.draw_rect(Rect2(rx - 0.5, ry + sz * 0.28, sz + 1.0, sz * 0.54), Color(shade_c.r, shade_c.g, shade_c.b, alpha * 0.85))
		canvas.draw_rect(Rect2(rx + sz * 0.08, ry + sz * 0.06, sz * 0.84, sz * 0.62), Color(base_c.r, base_c.g, base_c.b, alpha))
		canvas.draw_rect(Rect2(rx + sz * 0.22, ry - sz * 0.06, sz * 0.46, sz * 0.32), Color(hi_c.r, hi_c.g, hi_c.b, alpha * 0.78))

	# Crisp trailing aerodynamic wind streaks with bright leading head
	for s in streaks:
		if int(s.lane) != lane: continue
		var k := clampf(float(s.age) / float(s.life), 0.0, 1.0)
		var a := float(s.alpha) * sin(k * PI)
		if a <= 0.01: continue
		var x0 := float(s.x)
		var x1 := x0 - float(s.dir) * float(s.len) * (1.0 - 0.30 * k)
		if maxf(x0, x1) < 0.0 or minf(x0, x1) > bounds_x: continue
		var y := roundf(float(s.y))
		var xm := lerpf(x0, x1, 0.38)
		canvas.draw_line(Vector2(x0, y), Vector2(xm, y), Color(0.97, 0.99, 1.0, minf(1.0, a * 1.25)), 1.15)
		canvas.draw_line(Vector2(xm, y), Vector2(x1, y), Color(0.88, 0.96, 1.0, a * 0.68), 0.95)

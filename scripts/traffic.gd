extends RefCounted

# Street traffic that follows the real clock: almost empty in the small hours,
# dense and slower in the morning and evening peaks. Every vehicle carries a
# small identity (type, Shenzhen plate, destination anywhere in the city,
# passengers) for the hover card. Positions are in scene coordinates.
#
# Driving model: vehicles keep a *time headway* instead of a fixed gap, so a
# queue stretches at speed and bunches when it slows down. Speed changes are
# rate limited (no instant jumps), a hard guard keeps bumpers apart, and lane
# changes around stopped buses are interpolated instead of snapping.

const Profiles = preload("res://scripts/profiles.gd")
const VehicleArt = preload("res://scripts/vehicle_art.gd")

# Lane 0: waterfront side, travelling right. Lane 1: near side, travelling left.
const LANES := [{"y": 472.5, "dir": 1}, {"y": 504.7, "dir": -1}]

# Street mix for the private cars: everyday sedans dominate, SUVs are common,
# sports cars / MPVs / city cars are the occasional sight.
const PRIVATE_MIX := {
	"sedan": 0.26, "sedan_compact": 0.27, "sport": 0.12, "suv": 0.23, "mpv": 0.08, "mini": 0.04,
}

const SCOOTER := {
	"name": "外卖电动车", "length": 32.0, "height": 26.0, "speed": 38.0,
	"speed_range": [34.0, 42.0], "top_kmh": 45, "colours": [], "taxi": false,
}

# Following: bumper gap = MIN_GAP + speed * HEADWAY, tracked with a small gain.
const CAR_MIN_GAP := 10.0
const CAR_HEADWAY := 0.85
const SCOOTER_MIN_GAP := 6.0
const SCOOTER_HEADWAY := 0.60
const FOLLOW_GAIN := 1.1
const ACCEL_RATE := 26.0
const BRAKE_RATE := 80.0
const SCOOTER_BRAKE_RATE := 55.0
const SAFE_BUMPER_GAP := 2.0
const SPAWN_CLEARANCE := 60.0

const SURNAMES := "王李张刘陈杨黄赵吴周徐孙马朱胡郭何林罗梁"

var vehicles: Array = []
# kind -> {name, length, height, speed, speed_range, top_kmh, colours, taxi}.
# Built from VehicleArt so the catalogue and the simulation share one truth.
var KINDS: Dictionary = {}
var _spawn_timers := [0.0, 2.5]
var _next_id := 0
var _rng := RandomNumberGenerator.new()

func _init(seed_value: int = 20261120) -> void:
	_rng.seed = seed_value
	for kind in VehicleArt.type_ids():
		KINDS[kind] = _kind_entry(kind)
	KINDS["scooter"] = SCOOTER.duplicate(true)

static func _kind_entry(kind: String) -> Dictionary:
	var art: Dictionary = VehicleArt.get_type(kind)
	var speed_range: Array = art.speed_range
	return {
		"name": art.name,
		"length": float(art.len),
		"height": float(art.height),
		"speed": (float(speed_range[0]) + float(speed_range[1])) * 0.5,
		"speed_range": speed_range,
		"top_kmh": int(art.top_kmh),
		"colours": art.colours,
		"taxi": bool(art.taxi),
	}

# Vehicles per minute per lane, by hour of day.
static func density(hour: float) -> float:
	var keys := [[0.0, 1.6], [1.0, 0.6], [4.5, 0.45], [6.0, 2.6], [7.2, 11.0], [8.3, 14.0], [9.6, 8.0],
		[12.0, 9.0], [16.5, 9.0], [18.0, 14.0], [19.5, 10.0], [21.5, 6.0], [23.0, 3.2], [24.0, 1.6]]
	for i in range(keys.size() - 1):
		if hour >= keys[i][0] and hour < keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], smoothstep(keys[i][0], keys[i + 1][0], hour))
	return 1.6

static func congestion(hour: float) -> float:
	# Peak traffic crawls; free flow at night.
	return clampf((density(hour) - 8.0) / 6.0, 0.0, 1.0)

func _private_kind() -> String:
	var pick := _rng.randf()
	var acc := 0.0
	for kind in PRIVATE_MIX:
		acc += float(PRIVATE_MIX[kind])
		if pick <= acc:
			return kind
	return "sedan"

func _pick_kind(hour: float) -> String:
	var meal := (hour >= 10.8 and hour < 13.2) or (hour >= 17.0 and hour < 20.5)
	var night := hour < 5.5 or hour >= 23.0
	var r := _rng.randf()
	var scooter := 0.28 if meal else (0.22 if night else 0.12)
	var taxi := 0.55 if night else 0.3
	if r < scooter: return "scooter"
	if r < scooter + taxi: return "taxi"
	return _private_kind()

func _plate(kind: String) -> String:
	# Shenzhen plates start 粤B; new-energy plates carry a D (pure electric) after it.
	# The last character is always masked as "x" so no real plate is shown.
	var letters := "ABCDEFGHJKLMNPQRSTUVWXYZ"
	var digits := "%04dx" % _rng.randi_range(0, 9999)
	if kind == "taxi": return "粤B·D%s" % digits
	if _rng.randf() < 0.55: return "粤B·%s%s" % ["D" if _rng.randf() < 0.8 else "F", digits]
	return "粤B·%s%s" % [letters[_rng.randi_range(0, letters.length() - 1)], digits.substr(1)]

# Returns true when a vehicle was added; a rejected spawn retries shortly after so
# the lane never opens with two vehicles touching each other.
func _spawn(lane: int, hour: float, width: float) -> bool:
	var kind := _pick_kind(hour)
	var spec: Dictionary = KINDS[kind]
	var dir: int = LANES[lane].dir
	var length: float = float(spec.length)
	var x: float = -length - 20.0 if dir > 0 else width + 20.0
	for v in vehicles:
		if v.lane == lane and absf(float(v.x) - x) < length + SPAWN_CLEARANCE:
			return false
	var passengers := 0
	var destination := ""
	match kind:
		"taxi":
			var hired := _rng.randf() < (0.75 if hour >= 7.0 and hour < 23.0 else 0.5)
			passengers = _rng.randi_range(1, 3) if hired else 0
			destination = Profiles.FAR_PLACES[_rng.randi_range(0, Profiles.FAR_PLACES.size() - 1)] if hired else "空车，路边找客"
		"scooter":
			passengers = 1
			destination = "送外卖到%s" % ["华强北写字楼", "园岭新村", "上步南小区", "华新村", "红荔路公寓", "通新岭"][_rng.randi_range(0, 5)]
		_:
			passengers = _rng.randi_range(1, 4)
			destination = Profiles.FAR_PLACES[_rng.randi_range(0, Profiles.FAR_PLACES.size() - 1)]
	var colours: Array = spec.colours
	var colour: String = "taxi"
	if kind != "taxi":
		colour = colours[_rng.randi_range(0, colours.size() - 1)] if not colours.is_empty() else "white"
	var speed_range: Array = spec.speed_range
	var cruise := _rng.randf_range(float(speed_range[0]), float(speed_range[1]))
	vehicles.append({
		"id": _next_id, "kind": kind, "lane": lane, "x": x, "speed": cruise * 0.92,
		"cruise": cruise, "length": length, "height": float(spec.height),
		"colour": colour,
		"rider": _rng.randi_range(0, 1), "plate": "" if kind == "scooter" else _plate(kind),
		"destination": destination, "passengers": passengers, "pass": 0.0,
		"driver": "%s师傅" % SURNAMES[_rng.randi_range(0, SURNAMES.length() - 1)],
	})
	_next_id += 1
	return true

# obstacles: [{lane, x, width, block?}] — stopped buses, the scripted pickup car
# and the kerbside drop-off car. Flow traffic swings past the ones that sit in a
# bay; when "block" is set the obstacle occupies the running lane, so followers
# brake and queue behind it instead of driving through the body.
# Bumper gap between a flow vehicle and a static obstacle in the same lane:
# positive while the obstacle is still ahead of the vehicle's nose.
func _obstacle_gap(v: Dictionary, o: Dictionary, dir: int) -> float:
	if dir > 0:
		return float(o.x) - (float(v.x) + float(v.length))
	return float(v.x) - (float(o.x) + float(o.width))

func step(dt: float, hour: float, width: float, obstacles: Array) -> void:
	var step_dt := minf(dt, 0.1)
	var rate := density(hour) / 60.0
	for lane in range(2):
		_spawn_timers[lane] -= dt
		if _spawn_timers[lane] <= 0.0:
			if _spawn(lane, hour, width):
				_spawn_timers[lane] = -log(maxf(_rng.randf(), 0.02)) / maxf(rate, 0.001) + 1.2
			else:
				_spawn_timers[lane] = 0.8

	var slow := 1.0 - 0.45 * congestion(hour)
	# 1. Follow the vehicle ahead with a speed-dependent time headway, then integrate
	#    with rate-limited acceleration so starts and stops stay smooth.
	for v in vehicles:
		var v_scooter: bool = v.kind == "scooter"
		var dir: int = LANES[v.lane].dir
		var desired: float = float(v.cruise) * slow
		var gap := INF
		var ahead_speed := desired
		for other in vehicles:
			if other == v or other.lane != v.lane or (other.kind == "scooter") != v_scooter: continue
			var d: float = (float(other.x) - float(v.x)) * dir
			if d > 0.0:
				var g: float = d - (float(other.length) if dir > 0 else float(v.length))
				if g < gap:
					gap = g
					ahead_speed = float(other.speed)
		# A car occupying the running lane blocks it: treat it as a lead that never
		# moves, so traffic stops behind instead of passing through the body.
		if not v_scooter:
			for o in obstacles:
				if int(o.lane) != int(v.lane) or not bool(o.get("block", false)): continue
				var gap_o: float = _obstacle_gap(v, o, dir)
				if gap_o < -float(v.length): continue
				if gap_o < gap:
					gap = gap_o
					ahead_speed = float(o.get("speed", 0.0))
		if gap < INF:
			var min_gap := SCOOTER_MIN_GAP if v_scooter else CAR_MIN_GAP
			var headway := SCOOTER_HEADWAY if v_scooter else CAR_HEADWAY
			var safe_gap: float = min_gap + float(v.speed) * headway
			# Positive when the gap is comfortable; negative forces a stop.
			var follow: float = ahead_speed + (gap - safe_gap) * FOLLOW_GAIN
			desired = clampf(minf(desired, follow), 0.0, float(v.cruise))
		var brake: float = SCOOTER_BRAKE_RATE if v_scooter else BRAKE_RATE
		if desired >= float(v.speed):
			v.speed = move_toward(float(v.speed), desired, ACCEL_RATE * step_dt)
		else:
			v.speed = move_toward(float(v.speed), desired, brake * step_dt)
		v.speed = maxf(float(v.speed), 0.0)
		v.x = float(v.x) + float(v.speed) * dir * step_dt

	# 2. Safety net: the integration above should never overlap two bumpers, but a
	#    lane jam can still close up; push the follower back instead of letting it
	#    drive through the car in front.
	for lane in range(2):
		var dir: int = LANES[lane].dir
		for scooter_stream in [false, true]:
			var stream: Array = []
			for v in vehicles:
				if v.lane == lane and (v.kind == "scooter") == scooter_stream:
					stream.append(v)
			stream.sort_custom(func(a, b): return (float(a.x) - float(b.x)) * dir > 0.0)
			for i in range(1, stream.size()):
				var lead: Dictionary = stream[i - 1]
				var rear: Dictionary = stream[i]
				var bumper_gap: float = (float(lead.x) - (float(rear.x) + float(rear.length))) if dir > 0 \
					else (float(rear.x) - (float(lead.x) + float(lead.length)))
				if bumper_gap < SAFE_BUMPER_GAP:
					rear.x = float(rear.x) - dir * (SAFE_BUMPER_GAP - bumper_gap)
					rear.speed = minf(float(rear.speed), float(lead.speed))
			# The same net against a stopped car in the running lane: nothing may ever
			# end up inside its bounding box, even when the lane closes up.
			for v in stream:
				for o in obstacles:
					if int(o.lane) != lane or not bool(o.get("block", false)): continue
					var gap_o: float = _obstacle_gap(v, o, dir)
					if gap_o < -float(v.length) - float(o.width): continue
					if gap_o < SAFE_BUMPER_GAP:
						v.x = float(v.x) - dir * (SAFE_BUMPER_GAP - gap_o)
						v.speed = 0.0

	# 3. Pass stopped buses / the pickup car smoothly, like the scripted cars do.
	for v in vehicles:
		var target_swing := 0.0
		if v.kind != "scooter":
			var dir: int = LANES[v.lane].dir
			for o in obstacles:
				if int(o.lane) != int(v.lane): continue
				if bool(o.get("block", false)): continue
				var relative: float = (float(v.x) + float(v.length) * 0.5 - (float(o.x) + float(o.width) * 0.5)) * dir
				target_swing = maxf(target_swing, smoothstep(-float(o.width) * 0.5 - 150.0, -float(o.width) * 0.5 - 40.0, relative) * (1.0 - smoothstep(float(o.width) * 0.5 + 20.0, float(o.width) * 0.5 + 110.0, relative)))
		v.pass = lerpf(float(v.pass), target_swing, 1.0 - exp(-6.0 * step_dt))
	vehicles = vehicles.filter(func(v): return float(v.x) > -260.0 and float(v.x) < width + 260.0)

func describe(v: Dictionary) -> Dictionary:
	var spec: Dictionary = KINDS[v.kind]
	var rows := []
	if v.plate != "": rows.append(["车牌", v.plate])
	match v.kind:
		"taxi":
			rows.append(["司机", v.driver])
			rows.append(["状态", "载客 %d 人" % v.passengers if v.passengers > 0 else "空车"])
			rows.append(["目的地", v.destination])
		"scooter":
			rows.append(["服务", "同城生鲜极速送" if v.rider == 0 else "热食快送"])
			rows.append(["任务", v.destination])
		_:
			rows.append(["车上", "%d 人" % v.passengers])
			rows.append(["目的地", v.destination])
	rows.append(["最高车速", "%d km/h" % int(spec.top_kmh)])
	rows.append(["车速", "%d km/h" % int(float(v.speed) * 0.9)])
	return {"title": spec.name, "subtitle": "往%s方向" % ("福田中心区" if LANES[v.lane].dir > 0 else "罗湖"), "rows": rows}

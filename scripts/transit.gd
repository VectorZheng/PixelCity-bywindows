extends RefCounted

# Door centers of the six-car preview sprite, from rear to front.
const TRAIN_DOOR_FRACTIONS := [0.086, 0.170, 0.247, 0.319, 0.396, 0.466, 0.542, 0.615, 0.691, 0.764, 0.840, 0.913]
const PASSENGER_TRANSITION_SECONDS := 2.0
const Schedule = preload("res://scripts/schedule.gd")

# When scheduled, vehicles follow the real timetable in scripts/schedule.gd
# using `clock` (seconds since local midnight, set each frame by the game).
# Otherwise the legacy fixed loops driven by `seconds` are used.
static var scheduled := false
static var clock := 0.0

static func _bus_offset(vehicle: String) -> float:
	return 32.0 if vehicle == "near_bus" else 8.0

# ---- On-demand metro arrival -----------------------------------------------
# The settings panel can call the next train in. The arrival, dwell and departure
# of the metro loop are replayed at demo speed, then the loop is re-anchored to
# the phase the train finished on so nothing snaps back afterwards.
const CALL_ARRIVE_SECONDS := 3.4
const CALL_DWELL_SECONDS := 9.0
const CALL_LEAVE_SECONDS := 3.6
static var _metro_call_t := -1.0
static var _metro_shift := 0.0
static var _metro_raw := 0.0

static func request_metro_call() -> void:
	_metro_call_t = 0.0

static func metro_call_active() -> bool:
	return _metro_call_t >= 0.0

static func advance_metro_call(delta: float) -> void:
	if _metro_call_t < 0.0: return
	_metro_call_t += delta
	if _metro_call_t < CALL_ARRIVE_SECONDS + CALL_DWELL_SECONDS + CALL_LEAVE_SECONDS: return
	# The called train finishes at phase 61 (off-screen) — re-anchor the loop there.
	_metro_shift = fposmod(61.0 - _metro_raw, 100.0)
	_metro_call_t = -1.0

static func _call_phase() -> float:
	var t := _metro_call_t
	if t < CALL_ARRIVE_SECONDS: return 19.0 * clampf(t / CALL_ARRIVE_SECONDS, 0.0, 1.0)
	var dwell_end := CALL_ARRIVE_SECONDS + CALL_DWELL_SECONDS
	if t < dwell_end:
		return lerpf(19.0, 40.0, clampf((t - CALL_ARRIVE_SECONDS) / CALL_DWELL_SECONDS, 0.0, 1.0))
	return lerpf(40.0, 61.0, clampf((t - dwell_end) / CALL_LEAVE_SECONDS, 0.0, 1.0))

# Visible-cycle phase: 0..70 for buses (69.99 = off-screen), 0..100 for the metro.
static func phase(vehicle: String, seconds: float) -> float:
	var raw: float
	if scheduled: raw = Schedule.phase(vehicle, clock)
	elif vehicle == "metro": raw = fposmod(seconds, 100.0)
	else: raw = fposmod(seconds + _bus_offset(vehicle), 70.0)
	if vehicle != "metro": return raw
	_metro_raw = raw
	if _metro_call_t >= 0.0: return _call_phase()
	return fposmod(raw + _metro_shift, 100.0)

static func bus_doors_for(vehicle: String, seconds: float) -> float:
	return bus_doors(phase(vehicle, seconds))

static func bus_arrival_for(vehicle: String, seconds: float) -> int:
	if scheduled: return ceili(Schedule.seconds_to_arrival(vehicle, clock))
	return bus_arrival_seconds(seconds + _bus_offset(vehicle))

static func train_doors_now(seconds: float) -> float:
	return train_doors(phase("metro", seconds))

static func train_x_now(seconds: float, scene_width: float) -> float:
	return train_position(phase("metro", seconds), scene_width)

static func metro_arrival_now(seconds: float) -> int:
	if _metro_call_t >= 0.0: return 0
	if _metro_shift == 0.0:
		if scheduled: return ceili(Schedule.seconds_to_arrival("metro", clock))
		var cycle := fposmod(seconds, 100.0)
		if cycle >= 19.0 and cycle < 42.0: return 0
		return ceili(fposmod(19.0 - cycle, 100.0))
	# After an on-demand call the loop is re-anchored, so read the countdown off
	# the phase actually driving the train on screen.
	var p := phase("metro", seconds)
	if p >= 19.0 and p < 42.0: return 0
	if p < 19.0: return ceili(19.0 - p)
	return ceili(19.0 + (100.0 - p))

static func in_service_now(vehicle: String) -> bool:
	if scheduled: return Schedule.in_service(vehicle, clock)
	return true

# A crossing must finish while the doors are fully open, before closing starts.
# These intervals govern boarding AND alighting on both sidewalks and the metro.
static func passenger_crossing_allowed(seconds: float, vehicle: String) -> bool:
	if vehicle == "metro":
		var p := phase("metro", seconds)
		return p >= 22.0 and p < 38.0 - PASSENGER_TRANSITION_SECONDS
	if vehicle in ["near_bus", "far_bus"]:
		var p := phase(vehicle, seconds)
		return p >= 26.5 and p < 31.0 - PASSENGER_TRANSITION_SECONDS
	return false

# Door intervals share the same simulated stop cycle as the on-screen vehicles.
# The train runs on straight rails; easing models braking and acceleration rather
# than importing a full track physics system for this fixed wallpaper scene.
static func train_position(seconds: float, scene_width: float) -> float:
	var cycle := fposmod(seconds, 100.0)
	if cycle < 19.0:
		var progress := cycle / 19.0
		return lerpf(-680.0, 750.0, 1.0 - pow(1.0 - progress, 2.0))
	if cycle < 42.0: return 750.0
	if cycle < 61.0:
		var progress := (cycle - 42.0) / 19.0
		return lerpf(750.0, scene_width, progress * progress)
	return -680.0

static func train_doors(seconds: float) -> float:
	var cycle := fposmod(seconds, 100.0)
	if cycle < 20.0 or cycle >= 40.0: return 0.0
	if cycle < 22.0: return smoothstep(20.0, 22.0, cycle)
	if cycle < 38.0: return 1.0
	return 1.0 - smoothstep(38.0, 40.0, cycle)

# Screen doors correspond to the twelve doors of the train when stopped.
static func platform_door_centers() -> Array[float]:
	var result: Array[float] = []
	for fraction in TRAIN_DOOR_FRACTIONS: result.append(750.0 + fraction * 660.0)
	return result

static func nearest_train_door(x: float) -> float:
	var centers := platform_door_centers()
	var best := centers[0]
	var best_d := absf(x - best)
	for c in centers:
		var d := absf(x - c)
		if d < best_d:
			best = c
			best_d = d
	return best

static func pick_train_door(index: int) -> float:
	var centers := platform_door_centers()
	return centers[posmod(index, centers.size())]

static func platform_door_opening(seconds: float, center: float) -> float:
	for door in platform_door_centers():
		if absf(door - center) < 0.01: return train_doors(seconds)
	return 0.0

static func bus_doors(seconds: float) -> float:
	var cycle := fposmod(seconds, 70.0)
	if cycle < 25.5 or cycle >= 32.0: return 0.0
	if cycle < 26.5: return smoothstep(25.5, 26.5, cycle)
	if cycle < 31.0: return 1.0
	return 1.0 - smoothstep(31.0, 32.0, cycle)

# Countdown follows the exact same 70-second simulated bus cycle as _bus_x.
static func bus_arrival_seconds(seconds: float) -> int:
	var cycle := fposmod(seconds, 70.0)
	if cycle >= 25.0 and cycle < 33.0: return 0
	return ceili(fposmod(25.0 - cycle, 70.0))

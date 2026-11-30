extends RefCounted

# Passers-by that follow the real clock. Peaks bring streams of office workers
# (many heading in and out of Huaxin station), school runs bring high-school
# students in the Shenzhen uniform, and the small hours leave only night-shift
# workers and delivery riders. Positions are scene coordinates.

const LOOKS_PATH := "res://assets/people-real/crowd.json"
const Routes = preload("res://scripts/station_routes.gd")
const MetroLine = preload("res://scripts/metro_line.gd")
const Transit = preload("res://scripts/transit.gd")
const Cafe = preload("res://scripts/cafe.gd")
const StreetFurniture = preload("res://scripts/street_furniture.gd")
const SURNAMES := "王李张刘陈杨黄赵吴周徐孙马朱胡郭何林罗梁宋郑谢韩唐冯于董萧程曹袁邓许傅沈曾彭吕苏卢蒋蔡贾丁魏薛叶阎余潘杜戴夏钟汪田任姜范方石姚谭廖邹熊金陆郝孔白崔康毛邱秦江史顾侯邵孟龙万段雷钱汤尹黎易常武乔贺赖龚文"
const GIVEN := ["子涵", "浩然", "一鸣", "思远", "雨桐", "佳怡", "梓萱", "俊杰", "欣怡", "宇航", "诗涵", "嘉豪", "晓彤", "明轩", "可馨", "博文", "静怡", "天佑", "若曦", "志强", "秀英", "建华", "海燕", "伟", "敏", "磊", "婷", "洋", "丽"]
const FORMAL_ROLES := [
	["投行分析师", "中国平安（平安金融中心）"],
	["企业并购律师", "金杜律师事务所（嘉里建设广场）"],
	["对公客户经理", "招商银行总行大厦"],
	["上市审核专员", "深圳证券交易所"],
	["商业地产经理", "华润置地（春笋大厦）"],
	["资深审计师", "普华永道（京基 100）"],
	["量化研究员", "博时基金（福田 CBD）"],
	["涉外法务顾问", "信兴广场（地王大厦）"],
	["战略产品专家", "华为终端业务部（深业上城）"],
	["跨境税务顾问", "卓越世纪中心咨询机构"],
]
const CASUAL_ROLES := [
	["后端开发工程师", "腾讯科技（腾讯滨海大厦）"],
	["飞控算法工程师", "大疆创新 DJI"],
	["游戏视觉设计师", "汉国中心独立游戏工作室"],
	["芯片方案采购", "华强北赛格电子市场"],
	["智慧物流产品经理", "顺丰科技（顺丰总部大厦）"],
	["跨境电商运营", "大中华国际交易广场"],
	["自由摄影师", "个人独立影像工作室"],
	["新媒体内容编导", "南山数字文创基地"],
	["精品咖啡师", "社区精品咖啡馆"],
	["智能座舱测试工程师", "博今国际研发中心"],
]
const SCHOOLS := ["红岭中学", "深圳高级中学", "福田中学", "深圳实验学校高中部"]

var people: Array = []
var looks: Array = []
var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _next_id := 0
var _sim_seconds := 0.0
var _last_metro_open := false
var _last_near_bus_open := false
var _last_far_bus_open := false
# Real scene-space X of each bus doorway: city.gd writes these every frame from
# the moving bus body, so passengers head for the actual open door instead of a
# hardcoded platform spot. Defaults match both buses at their parked stops.
var bus_door_near_x := 1100.0
var bus_door_far_x := 700.0

# Boarding choreography: walk up at a normal pace, pause on the threshold, then
# step aboard. Every passenger gets his own board_delay so a queue does not
# launch on a single frame, and anyone still on the pavement when the doors
# close becomes a missed_bus / missed_metro bystander instead of a ghost.
const BOARD_WALK_SPEED_MIN := 8.0
const BOARD_WALK_SPEED_MAX := 12.0
const BOARD_PAUSE_SECONDS := 0.2
const BOARD_STEP_SECONDS := 0.9
const ALIGHT_DESCEND_SECONDS := 1.1
const ALIGHT_STAND_SECONDS := 0.3
const MISSED_MIN_SECONDS := 2.5
const MISSED_MAX_SECONDS := 4.0

func _init(seed_value: int = 77) -> void:
	_rng.seed = seed_value
	var text := FileAccess.get_file_as_string(LOOKS_PATH)
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	if parsed is Array: looks = parsed

# People per minute entering the scene, by hour (strong morning subway rush!).
static func density(hour: float) -> float:
	var keys := [[0.0, 1.2], [1.0, 0.5], [5.0, 0.4], [6.3, 5.0], [7.2, 42.0], [8.3, 56.0], [9.2, 40.0], [9.8, 10.0],
		[11.5, 13.0], [13.5, 9.0], [16.5, 12.0], [18.0, 38.0], [19.5, 16.0], [21.5, 9.0], [23.0, 3.5], [24.0, 1.2]]
	for i in range(keys.size() - 1):
		if hour >= keys[i][0] and hour < keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], smoothstep(keys[i][0], keys[i + 1][0], hour))
	return 1.2

static func mix_for(hour: float) -> Dictionary:
	# Morning rush (07:00-09:30): overwhelmingly formal business wear squeezing onto the metro.
	# After 09:45: suits drop sharply and casual wear dominates the daytime & evening streets.
	if hour < 5.5 or hour >= 23.5:
		return {"night": 0.72, "casual": 0.22, "formal": 0.06}
	if hour >= 6.8 and hour < 7.6:
		return {"formal": 0.64, "student": 0.28, "casual": 0.08}
	if hour >= 7.6 and hour < 9.45:
		return {"formal": 0.84, "casual": 0.10, "student": 0.06}
	if hour >= 9.45 and hour < 10.1:
		return {"formal": 0.34, "casual": 0.60, "student": 0.06}
	if hour >= 16.8 and hour < 17.6:
		return {"student": 0.36, "formal": 0.34, "casual": 0.30}
	if hour >= 17.6 and hour < 19.6:
		return {"formal": 0.56, "casual": 0.34, "student": 0.10}
	if hour >= 21.5 and hour < 22.2:
		return {"casual": 0.54, "student": 0.24, "night": 0.14, "formal": 0.08}
	if hour >= 19.6:
		return {"casual": 0.74, "night": 0.18, "formal": 0.08}
	if hour < 6.8:
		return {"casual": 0.54, "formal": 0.28, "night": 0.18}
	return {"casual": 0.76, "formal": 0.16, "student": 0.08}

func _look(kind: String) -> Dictionary:
	var mapped := kind
	if mapped == "commuter": mapped = "formal"
	elif mapped == "other": mapped = "casual"
	var options := looks.filter(func(l): return l.kind == mapped)
	if options.is_empty(): options = looks
	return options[_rng.randi_range(0, options.size() - 1)] if not options.is_empty() else {"sheet": 0, "row": 0, "kind": mapped, "desc": ""}

func _identity(kind: String, desc: String, _hour: float) -> Dictionary:
	var name: String = SURNAMES[_rng.randi_range(0, SURNAMES.length() - 1)] + GIVEN[_rng.randi_range(0, GIVEN.size() - 1)]
	match kind:
		"student":
			return {"name": name, "age": _rng.randi_range(15, 18), "job": "高中生", "company": SCHOOLS[_rng.randi_range(0, SCHOOLS.size() - 1)], "org_label": "学校"}
		"night":
			if desc.contains("外卖"):
				return {"name": name, "age": _rng.randi_range(21, 42), "job": "专送即时骑手", "company": "同城即时配送（华新站点）", "org_label": "站点"}
			if desc.contains("饿了么"):
				return {"name": name, "age": _rng.randi_range(21, 42), "job": "即时配送骑手", "company": "饿了么蜂鸟即配", "org_label": "公司"}
			if desc.contains("保安"):
				return {"name": name, "age": _rng.randi_range(30, 52), "job": "园区夜班安保", "company": "万科物业（福田片区）", "org_label": "公司"}
			return {"name": name, "age": _rng.randi_range(24, 44), "job": "数据中心夜班运维", "company": "深证通信息技术部", "org_label": "公司"}
		"formal", "commuter":
			var pair: Array = FORMAL_ROLES[_rng.randi_range(0, FORMAL_ROLES.size() - 1)]
			return {"name": name, "age": _rng.randi_range(24, 45), "job": str(pair[0]), "company": str(pair[1]), "org_label": "公司"}
		_:
			if desc.contains("老人"):
				return {"name": name, "age": _rng.randi_range(64, 78), "job": "退休工程师", "company": "原深圳电子集团（退休）", "org_label": "单位"}
			var c_pair: Array = CASUAL_ROLES[_rng.randi_range(0, CASUAL_ROLES.size() - 1)]
			return {"name": name, "age": _rng.randi_range(22, 40), "job": str(c_pair[0]), "company": str(c_pair[1]), "org_label": "公司"}

# entrances: [x of the two metro entrances]; trips into or out of the station
# are what make the peaks feel like Huaxin rather than a random street.
# station: {"shift": entrance shift, "far_x": x of exit B across the road}.
# With it, near-side travellers really ride the escalators: down to the
# platform and along it, or up from a train and out into the street.
func step(dt: float, hour: float, width: float, entrances: Array, raining: bool, station: Dictionary = {}, seconds: float = -1.0) -> void:
	_sim_seconds = seconds if seconds >= 0.0 else (_sim_seconds + dt)
	var sec := _sim_seconds
	_timer -= dt
	if _timer <= 0.0:
		_spawn(hour, width, entrances, raining, station)
		_timer = -log(maxf(_rng.randf(), 0.02)) / maxf(density(hour) / 60.0, 0.001)
	if not station.is_empty() and station.get("open", true):
		_spawn_vehicle_alights(hour, station, sec)
		if not raining and hour >= 6.5 and hour < 22.5:
			_bike_spawn_timer -= dt
			if _bike_spawn_timer <= 0.0:
				_try_spawn_bike_commuter(hour, width, float(station.get("shift", 0.0)))
				_bike_spawn_timer = _rng.randf_range(26.0, 44.0)
	var shift: float = station.get("shift", 0.0)
	var metro_open := Transit.passenger_crossing_allowed(sec, "metro")
	var near_open := Transit.passenger_crossing_allowed(sec, "near_bus")
	var far_open := Transit.passenger_crossing_allowed(sec, "far_bus")
	for p in people:
		var hurry := 1.35 if raining and not p.umbrella else 1.0
		var old_x: float = p.x
		var stage := str(p.get("stage", "walk"))
		if stage == "bike_ride":
			var slot_x := StreetFurniture.metro_slot_x(int(p.get("bike_slot", 0)), shift)
			p.target = slot_x
			p.dir = -1 if slot_x <= float(p.x) else 1
			var dist := absf(float(p.x) - slot_x)
			var spd := lerpf(16.0, float(p.speed), clampf(dist / 36.0, 0.0, 1.0))
			p.x = move_toward(float(p.x), slot_x, spd * dt)
			p.walk_distance += spd * dt
			if dist < 0.8:
				p.x = slot_x
				p.stage = "bike_park"
				p.park_t = 0.0
				p.dir = -1
			continue
		if stage == "bike_park":
			p.park_t = float(p.get("park_t", 0.0)) + dt
			if float(p.park_t) >= 1.4:
				StreetFurniture.park_metro_slot(int(p.get("bike_slot", 0)), int(p.get("bike_design", 0)))
				var access_x := Routes.access_x(true, shift)
				p.stage = "walk"
				p.trip = "to_metro"
				p.boards = true
				p.speed = 17.5
				p.target = access_x
				p.dir = -1 if access_x < float(p.x) else 1
				p.accel_t = 0.0
				p.walk_distance = 0.0
			continue
		if stage == "alight_car":
			p.alight_t = float(p.get("alight_t", 0.0)) + dt
			# 6-beat exit (P1 rise 0..0.40, P2 step out 0.40..0.75, P3 stepped descent 0.75..1.20, P4 stand & turn 1.20..1.60)
			if float(p.alight_t) >= 1.60:
				var m_access := Routes.access_x(true, shift)
				p.x = float(p.get("door_x", float(p.x))) - 4.0
				p.stage = "walk"
				p.boards = true
				p.target = m_access
				p.dir = -1 if m_access < float(p.x) else 1
				p.accel_t = 0.0
				p.walk_distance = 0.0
			continue
		if stage == "enter_metro":
			var top_x := Routes.TOP_X + shift
			p.dir = 1 if top_x >= float(p.x) else -1
			p.x = move_toward(float(p.x), top_x, 16.5 * dt)
			p.walk_distance += 16.5 * dt
			if absf(float(p.x) - top_x) < 0.4:
				p.x = top_x
				p.stage = "queue"
				p.down = true
			continue
		if stage == "exit_metro":
			var door_out := Routes.access_x(false, shift)
			p.dir = -1 if door_out <= float(p.x) else 1
			p.x = move_toward(float(p.x), door_out, 16.5 * dt)
			p.walk_distance += 16.5 * dt
			if absf(float(p.x) - door_out) < 0.4:
				p.x = door_out
				p.spawn_x = door_out
				p.stage = "walk"
				p.target = -1.0
				# Doorway opens to the left: exiting commuters step out leftward onto the open sidewalk
				p.dir = -1
			continue
		if stage == "ride":
			p.progress = minf(1.0, p.progress + dt / Routes.RIDE_SECONDS)
			p.x = Routes.escalator_position(p.progress, p.down, shift).x
			if p.progress >= 1.0:
				p.dir = 1
				if p.down:
					p.stage = "platform"
					var door := Transit.pick_train_door(int(p.seed))
					p.door_x = door
					p.target = door + (-5.5 if int(p.id) % 2 == 0 else 5.5)
					p.dir = 1 if p.target >= p.x else -1
				else:
					p.stage = "exit_metro"
					p.target = Routes.access_x(false, shift)
					p.dir = -1
			continue
		if stage == "queue":
			# Wait at the landing until the step ahead is clear.
			if _lane_clear(p.down):
				p.stage = "ride"
				p.progress = 0.0
			continue
		if stage == "wait_metro":
			p.wait_elapsed = float(p.get("wait_elapsed", 0.0)) + dt
			# board_delay counts from the moment the doors open: one passenger at
			# a time, not the whole platform surging on the same frame.
			p.open_elapsed = float(p.get("open_elapsed", 0.0)) + dt if metro_open else 0.0
			if metro_open and p.open_elapsed >= float(p.get("board_delay", 0.45)):
				p.stage = "board_metro"
				p.board_phase = 0
				p.board_t = 0.0
				p.board_hold = 0.0
				p.board_stay = 0.0
				p.mood = "赶车"
			elif not station.get("open", true) or p.wait_elapsed > 260.0:
				p.trip = "from_metro"
				p.stage = "platform"
				p.target = Routes.BOTTOM_X + shift + Routes.UP_OFFSET.x
				p.dir = -1 if p.target < p.x else 1
			continue
		if stage == "board_metro":
			var m_door: float = float(p.get("door_x", Transit.nearest_train_door(float(p.x))))
			_walk_to_door(p, m_door, dt, sec, "metro")
			continue
		if stage == "alight_metro":
			var metro_exit: float = Routes.BOTTOM_X + shift + Routes.UP_OFFSET.x
			if float(p.get("board_t", 1.0)) > 0.0:
				# Still in the doorway: step down out of it, legs moving in place
				# so the exit reads as a real step instead of a slide.
				p.board_t = maxf(0.0, float(p.get("board_t", 1.0)) - dt / ALIGHT_DESCEND_SECONDS)
				p.walk_distance += 13.0 * dt
			else:
				p.board_t = 0.0
				# Stand on the platform for a beat before walking off.
				p.alight_hold = float(p.get("alight_hold", 0.0)) + dt
				if p.alight_hold >= ALIGHT_STAND_SECONDS:
					p.alight_hold = 0.0
					p.stage = "platform"
					p.target = metro_exit
					p.dir = -1 if metro_exit < float(p.x) else 1
			continue
		if stage == "wait_bus":
			p.wait_elapsed = float(p.get("wait_elapsed", 0.0)) + dt
			var open_now: bool = far_open if bool(p.promenade) else near_open
			# Staggered departure: board_delay is measured from the moment the
			# doors open, so the queue peels off one person at a time.
			p.open_elapsed = float(p.get("open_elapsed", 0.0)) + dt if open_now else 0.0
			if open_now and p.open_elapsed >= float(p.get("board_delay", 0.3)):
				p.stage = "board_bus"
				p.board_phase = 0
				p.board_t = 0.0
				p.board_hold = 0.0
				p.board_stay = 0.0
				p.door_x = bus_door_far_x if bool(p.promenade) else bus_door_near_x
				p.mood = "赶车"
			elif p.wait_elapsed > 180.0:
				p.stage = "walk"
				p.target = -1.0
			continue
		if stage == "board_bus":
			# The doorway moves with the bus body: follow it smoothly, never
			# snap to a hardcoded spot.
			var live_door: float = bus_door_far_x if bool(p.promenade) else bus_door_near_x
			p.door_x = move_toward(float(p.get("door_x", live_door)), live_door, 24.0 * dt)
			_walk_to_door(p, float(p.door_x), dt, sec, "far_bus" if bool(p.promenade) else "near_bus")
			continue
		if stage == "alight_bus":
			if float(p.get("board_t", 1.0)) > 0.0:
				# Step down out of the doorway at a normal pace (no sliding),
				# keeping the walk frame alive while the body eases down.
				p.board_t = maxf(0.0, float(p.get("board_t", 1.0)) - dt / ALIGHT_DESCEND_SECONDS)
				p.walk_distance += 13.0 * dt
			else:
				p.board_t = 0.0
				# Stand at the kerb for a beat, then stroll off.
				p.alight_hold = float(p.get("alight_hold", 0.0)) + dt
				if p.alight_hold >= ALIGHT_STAND_SECONDS:
					p.alight_hold = 0.0
					p.stage = "walk"
					p.target = -1.0
			continue
		if stage == "missed_bus" or stage == "missed_metro":
			# Doors closed in his face: stand still and stew for a moment (city.gd
			# draws the dejected pose from mood/mood_t), then try again or give up.
			p.missed_t = float(p.get("missed_t", 0.0)) + dt
			p.mood_t = fposmod(p.missed_t / 2.2, 1.0)
			p.walk_distance += 1.2 * dt
			if p.missed_t >= float(p.get("missed_dur", MISSED_MIN_SECONDS)):
				_recover_from_miss(p, stage, shift, station)
			continue
		if stage == "cafe_enter":
			var slot_x: float = float(p.target)
			p.dir = 1 if slot_x >= float(p.x) else -1
			p.x = move_toward(float(p.x), slot_x, 12.0 * dt)
			p.walk_distance += 12.0 * dt
			if absf(float(p.x) - slot_x) < 0.4:
				p.x = slot_x
				p.stage = "cafe_inside"
			continue
		if stage == "cafe_inside":
			p.cafe_stay = float(p.get("cafe_stay", 50.0)) - dt
			if p.cafe_stay <= 0.0 or not bool(station.get("cafe_open", true)):
				p.stage = "cafe_exit"
				p.target = Cafe.DOOR_X + 8.0
				p.dir = 1 if float(p.target) >= float(p.x) else -1
			continue
		if stage == "cafe_exit":
			var door_out := Cafe.DOOR_X + 8.0
			p.dir = 1 if door_out >= float(p.x) else -1
			p.x = move_toward(float(p.x), door_out, 12.5 * dt)
			p.walk_distance += 12.5 * dt
			if absf(float(p.x) - door_out) < 0.5:
				p.x = door_out
				p.spawn_x = door_out
				p.stage = "walk"
				p.trip = "from_cafe"
				p.target = -1.0
				p.dir = 1 if _rng.randf() < 0.55 else -1
			continue
		if stage == "cafe_terrace_walk":
			if raining:
				# Rain started on the way to the terrace: give up the seat and
				# hurry on instead of sitting outside in the downpour.
				p.stage = "walk"
				p.trip = "from_cafe"
				p.spawn_x = float(p.x)
				p.target = -1.0
				p.dir = 1 if _rng.randf() < 0.55 else -1
				continue
			var seat_x: float = float(p.target)
			p.dir = 1 if seat_x >= float(p.x) else -1
			p.x = move_toward(float(p.x), seat_x, 12.5 * dt)
			p.walk_distance += 12.5 * dt
			if absf(float(p.x) - seat_x) < 0.5:
				p.x = seat_x
				p.stage = "cafe_terrace_sit"
				p.sit = 0.0
			continue
		if stage == "cafe_terrace_sit":
			p.sit = move_toward(float(p.get("sit", 0.0)), 1.0, dt * 2.0)
			p.cafe_stay = float(p.get("cafe_stay", 45.0)) - dt
			if p.cafe_stay <= 0.0 or raining or not bool(station.get("cafe_open", true)):
				p.stage = "walk"
				p.trip = "from_cafe"
				p.spawn_x = float(p.x)
				p.target = -1.0
				p.sit = 0.0
				p.dir = 1 if _rng.randf() < 0.55 else -1
			continue
		var eff_speed: float = float(p.speed) * hurry
		if p.has("accel_t") and float(p.accel_t) < 0.4:
			p.accel_t = minf(0.4, float(p.accel_t) + dt)
			eff_speed *= smoothstep(0.0, 0.4, float(p.accel_t))
		p.x += eff_speed * p.dir * dt
		p.walk_distance += absf(p.x - old_x)
		if p.target >= 0.0 and (p.x - p.target) * p.dir >= 0.0:
			if p.boards and stage == "walk":
				p.stage = "enter_metro"
				p.down = true
				p.x = p.target
				p.target = Routes.TOP_X + shift
				p.dir = 1
			elif stage == "walk" and p.trip == "to_bus":
				p.stage = "wait_bus"
				p.x = p.target
				p.wait_elapsed = 0.0
				p.open_elapsed = 0.0
				p.board_delay = _rng.randf_range(0.3, 1.4)
			elif stage == "walk" and p.trip == "to_cafe":
				_enter_cafe_or_terrace(p, raining, bool(station.get("cafe_open", true)))
			elif stage == "platform" and p.trip in ["to_metro", "from_rideshare", "bike_to_metro"]:
				p.stage = "wait_metro"
				p.x = p.target
				p.wait_elapsed = 0.0
				p.open_elapsed = 0.0
				p.board_delay = _rng.randf_range(0.3, 1.4)
			elif stage == "platform" and p.trip == "from_metro":
				p.stage = "queue"
				p.down = false
				p.x = p.target
			else:
				p.gone = true
	people = people.filter(func(p): return not p.get("gone", false) and p.x > -60.0 and p.x < width + 60.0)

# Advance one boarding passenger: walk to the doorway at a normal pace, pause
# on the threshold, then step aboard (board_t eases 0 -> 1 while city.gd's
# existing drawing lifts and shrinks the sprite). If the doors close while he
# is still on the pavement he misses the vehicle instead of teleporting in.
func _walk_to_door(p: Dictionary, door_x: float, dt: float, sec: float, vehicle: String) -> void:
	var board_phase: int = int(p.get("board_phase", 0))
	if board_phase == 0:
		if not Transit.passenger_crossing_allowed(sec, vehicle):
			_miss_vehicle(p, "missed_metro" if vehicle == "metro" else "missed_bus")
			return
		var dist := absf(float(p.x) - door_x)
		if dist <= 0.6:
			p.x = door_x
			p.board_phase = 1
			p.board_hold = 0.0
			return
		var walk_speed := clampf(float(p.speed), BOARD_WALK_SPEED_MIN, BOARD_WALK_SPEED_MAX)
		var step := walk_speed * dt
		# Jog only when genuinely far behind and the doors are about to close.
		var time_left := _boarding_time_left(sec, vehicle)
		if dist > 25.0 and time_left > 0.0 and time_left < dist / walk_speed:
			step *= 1.3
		p.dir = 1 if door_x > float(p.x) else -1
		p.x = move_toward(float(p.x), door_x, step)
		p.walk_distance += absf(step)
		return
	if board_phase == 1:
		# Short beat on the threshold: hand on the frame, then up the step.
		p.board_hold = float(p.get("board_hold", 0.0)) + dt
		if p.board_hold >= BOARD_PAUSE_SECONDS:
			p.board_phase = 2
			p.board_stay = 0.0
		return
	# Stepping aboard: keep the legs moving while board_t carries the sprite in.
	p.board_stay = float(p.get("board_stay", 0.0)) + dt
	p.walk_distance += 9.0 * dt
	p.board_t = clampf(p.board_stay / BOARD_STEP_SECONDS, 0.0, 1.0)
	if p.board_t >= 1.0:
		p.gone = true

# Seconds of boarding window left for this vehicle: used to decide whether a
# straggler needs a small jog. Mirrors Transit.passenger_crossing_allowed().
static func _boarding_time_left(seconds: float, vehicle: String) -> float:
	var open_at := 22.0 if vehicle == "metro" else 26.5
	var closed_at := 36.0 if vehicle == "metro" else 29.0
	var phase := Transit.phase(vehicle, seconds)
	if phase < open_at or phase >= closed_at:
		return 0.0
	return closed_at - phase

func _miss_vehicle(p: Dictionary, stage_name: String) -> void:
	# Doors closed in his face: freeze at the threshold, lose the mood, and wait
	# a beat before deciding whether to queue for the next one or walk away.
	p.stage = stage_name
	p.mood = "missed"
	p.missed_t = 0.0
	p.mood_t = 0.0
	p.missed_dur = _rng.randf_range(MISSED_MIN_SECONDS, MISSED_MAX_SECONDS)
	p.board_phase = 0
	p.board_t = 0.0
	p.board_hold = 0.0
	p.board_stay = 0.0

func _recover_from_miss(p: Dictionary, stage_name: String, shift: float, station: Dictionary) -> void:
	p.missed_t = 0.0
	p.mood_t = 0.0
	if stage_name == "missed_metro":
		if bool(station.get("open", true)) and _rng.randf() < 0.65:
			# Wait for the next train on the same platform.
			p.stage = "wait_metro"
			p.wait_elapsed = 0.0
			p.open_elapsed = 0.0
			p.board_delay = _rng.randf_range(0.3, 1.4)
			p.mood = "等车"
		else:
			p.trip = "from_metro"
			p.stage = "platform"
			p.target = Routes.BOTTOM_X + shift + Routes.UP_OFFSET.x
			p.dir = -1 if p.target < p.x else 1
			p.mood = "无奈"
		return
	if _rng.randf() < 0.65:
		# Most people simply queue for the next 3 bus.
		p.stage = "wait_bus"
		p.wait_elapsed = 0.0
		p.open_elapsed = 0.0
		p.board_delay = _rng.randf_range(0.3, 1.4)
		p.mood = "等车"
	else:
		p.stage = "walk"
		p.target = -1.0
		p.dir = 1 if _rng.randf() < 0.5 else -1
		p.mood = "无奈"

var _bike_spawn_timer := 6.0

func spawn_rideshare(hour: float, shift: float, door_x: float) -> void:
	var kind := "commuter" if _rng.randf() < 0.65 else "other"
	var look := _look(kind)
	var identity := _identity(kind, str(look.get("desc", "")), hour)
	var access_x := Routes.access_x(true, shift)
	people.append({
		"id": _next_id, "kind": kind, "sheet": int(look.sheet), "row": int(look.row),
		"desc": str(look.get("desc", "")),
		"x": door_x - 2.0, "spawn_x": door_x - 2.0, "door_x": door_x,
		"dir": -1, "speed": 19.0, "walk_distance": 0.0, "promenade": false,
		"lane": _rng.randi_range(0, 2), "target": access_x,
		"trip": "from_rideshare", "umbrella": _rng.randf() < 0.75,
		"stage": "alight_car", "boards": true, "progress": 0.0, "down": true,
		"alight_t": 0.0, "accel_t": 0.0,
		"identity": identity, "seed": _rng.randi(), "hour": hour,
	})
	_next_id += 1

func _try_spawn_bike_commuter(hour: float, width: float, shift: float) -> void:
	var slot := StreetFurniture.claim_free_metro_slot()
	if slot < 0:
		return
	var kind := "commuter" if _rng.randf() < 0.55 else "other"
	var look := _look(kind)
	var identity := _identity(kind, str(look.get("desc", "")), hour)
	var target_x := StreetFurniture.metro_slot_x(slot, shift)
	people.append({
		"id": _next_id, "kind": kind, "sheet": int(look.sheet), "row": int(look.row),
		"desc": str(look.get("desc", "")),
		"x": width + 24.0, "spawn_x": width + 24.0,
		"dir": -1, "speed": 58.0, "walk_distance": 0.0, "promenade": false,
		"lane": 1, "target": target_x,
		"trip": "bike_to_metro", "umbrella": false,
		"stage": "bike_ride", "boards": true, "progress": 0.0, "down": true,
		"bike_slot": slot, "bike_design": slot % 3, "park_t": 0.0,
		"identity": identity, "seed": _rng.randi(), "hour": hour,
	})
	_next_id += 1

func _spawn_vehicle_alights(hour: float, station: Dictionary, sec: float) -> void:
	var metro_open := Transit.passenger_crossing_allowed(sec, "metro")
	if metro_open and not _last_metro_open:
		var rush := (hour >= 7.2 and hour < 9.8) or (hour >= 17.3 and hour < 19.8)
		var count := _rng.randi_range(5, 9) if rush else _rng.randi_range(2, 4)
		var shift: float = station.get("shift", 0.0)
		for k in range(count):
			var kind := _sample_kind(hour)
			if kind == "night": kind = "commuter"
			var look := _look(kind)
			var door := Transit.pick_train_door(k * 2 + _rng.randi_range(0, 3))
			var speed := _rng.randf_range(16.0, 22.0) if kind not in ["other"] else _rng.randf_range(11.0, 15.0)
			people.append({
				"id": _next_id, "kind": kind, "sheet": int(look.sheet), "row": int(look.row), "desc": str(look.get("desc", "")),
				"x": door, "spawn_x": door, "dir": -1, "speed": speed, "walk_distance": _rng.randf() * 12.0, "promenade": false,
				"lane": k % 2, "target": Routes.BOTTOM_X + shift + Routes.UP_OFFSET.x, "trip": "from_metro", "umbrella": _rng.randf() < 0.75,
				"stage": "alight_metro", "boards": false, "progress": 0.0, "down": false, "door_x": door, "board_t": 1.0 + k * 0.08,
				"alight_hold": 0.0,
				"identity": _identity(kind, str(look.get("desc", "")), hour), "seed": _rng.randi(), "hour": hour,
			})
			_next_id += 1
	_last_metro_open = metro_open
	# Alighting passengers appear in the real doorway of the bus that just opened.
	for entry in [["near_bus", false, bus_door_near_x], ["far_bus", true, bus_door_far_x]]:
		var bus_open := Transit.passenger_crossing_allowed(sec, str(entry[0]))
		var was_open := _last_far_bus_open if bool(entry[1]) else _last_near_bus_open
		if bus_open and not was_open and hour >= 6.0 and hour < 23.2:
			var n := _rng.randi_range(1, 2)
			for k in range(n):
				var kind := _sample_kind(hour)
				var look := _look(kind)
				var door_x: float = float(entry[2])
				people.append({
					"id": _next_id, "kind": kind, "sheet": int(look.sheet), "row": int(look.row), "desc": str(look.get("desc", "")),
					"x": door_x, "spawn_x": door_x, "dir": 1 if k % 2 == 0 else -1, "speed": _rng.randf_range(13.0, 19.0),
					"walk_distance": _rng.randf() * 10.0, "promenade": bool(entry[1]), "lane": k % 3,
					"target": -1.0, "trip": "from_bus", "umbrella": _rng.randf() < 0.75,
					"stage": "alight_bus", "boards": false, "progress": 0.0, "down": false, "board_t": 1.0 + k * 0.12,
					"alight_hold": 0.0,
					"identity": _identity(kind, str(look.get("desc", "")), hour), "seed": _rng.randi(), "hour": hour,
				})
				_next_id += 1
		if bool(entry[1]): _last_far_bus_open = bus_open
		else: _last_near_bus_open = bus_open

func _sample_kind(hour: float) -> String:
	var mix := mix_for(hour)
	var r := _rng.randf()
	var acc := 0.0
	for k in mix:
		acc += mix[k]
		if r <= acc:
			return k
	return "commuter"

func _lane_clear(down: bool) -> bool:
	for other in people:
		if other.stage == "ride" and other.down == down and other.progress < 0.075: return false
	return true

func riders() -> Array:
	return people.filter(func(p): return p.stage == "ride" or p.stage == "queue")

func portal_walkers() -> Array:
	return people.filter(func(p): return p.stage in ["enter_metro", "exit_metro"])

func cafe_indoor_people() -> Array:
	return people.filter(func(p): return p.stage in ["cafe_enter", "cafe_inside", "cafe_exit"])

func cafe_terrace_people() -> Array:
	return people.filter(func(p): return p.stage in ["cafe_terrace_walk", "cafe_terrace_sit"])

func _enter_cafe_or_terrace(p: Dictionary, raining: bool, cafe_open: bool) -> void:
	if not cafe_open:
		p.trip = "from_cafe"
		p.target = -1.0
		p.dir = -int(p.dir)
		return
	if not raining and _rng.randf() < 0.42:
		var used_seats := {}
		for other in people:
			if other != p and other.stage in ["cafe_terrace_walk", "cafe_terrace_sit"]:
				used_seats[int(other.get("cafe_seat", -1))] = true
		var free_seats := []
		for i in range(Cafe.TERRACE_SEATS.size()):
			if not used_seats.has(i): free_seats.append(i)
		if not free_seats.is_empty():
			var s_idx: int = free_seats[_rng.randi_range(0, free_seats.size() - 1)]
			p.cafe_seat = s_idx
			p.stage = "cafe_terrace_walk"
			p.target = Cafe.TERRACE_SEATS[s_idx]
			p.cafe_stay = _rng.randf_range(40.0, 95.0)
			return
	var used_slots := {}
	for other in people:
		if other != p and other.stage in ["cafe_enter", "cafe_inside"]:
			used_slots[int(other.get("cafe_slot", -1))] = true
	var free_slots := []
	for i in range(Cafe.INDOOR_SPOTS.size()):
		if not used_slots.has(i): free_slots.append(i)
	if not free_slots.is_empty():
		var slot: int = free_slots[_rng.randi_range(0, free_slots.size() - 1)]
		p.cafe_slot = slot
		p.x = Cafe.DOOR_X + 8.0
		p.stage = "cafe_enter"
		p.target = Cafe.INDOOR_SPOTS[slot]
		p.cafe_stay = _rng.randf_range(45.0, 110.0)
		return
	# Shop full: pick up a takeaway coffee at the door and stroll on.
	p.spawn_x = Cafe.DOOR_X + 8.0
	p.trip = "from_cafe"
	p.target = -1.0
	p.dir = 1 if _rng.randf() < 0.55 else -1

func _spawn(hour: float, width: float, entrances: Array, raining: bool, station: Dictionary = {}) -> void:
	if people.size() >= 96: return
	var kind := _sample_kind(hour)
	var look := _look(kind)
	var morning_rush := hour >= 7.15 and hour < 9.5
	var promenade := _rng.randf() < (0.16 if morning_rush else 0.30)
	var dir := 1 if _rng.randf() < 0.5 else -1
	var x := -30.0 if dir > 0 else width + 30.0
	var target := -1.0
	var trip := "local"
	var stage := "walk"
	var boards := false
	# In the morning rush, formal office workers overwhelmingly crowd into/out of the metro station;
	# on the waterfront promenade, casual daytime strollers frequently drop into the bookshop café.
	var active_share := 0.62 if promenade else (0.88 if (morning_rush and kind in ["formal", "student"]) else (0.72 if kind in ["formal", "student"] else 0.38))
	if not station.is_empty() and kind != "night" and _rng.randf() < active_share \
			and (promenade or station.get("open", true)):
		var shift: float = station.get("shift", 0.0)
		if promenade:
			# Far side: bookshop café or waterfront bus stop.
			var far_x: float = station.get("far_x", 896.0)
			if _rng.randf() < (0.24 if station.get("cafe_open", true) else 0.75) and hour >= 6.2 and hour < 22.8:
				target = 692.0 + _rng.randf_range(-8.0, 6.0)
				dir = 1 if target > x else -1
				trip = "to_bus"
			elif not station.get("cafe_open", true):
				pass
			else:
				target = far_x
				dir = 1 if far_x > x else -1
				trip = "to_cafe"
		elif _rng.randf() < (0.08 if morning_rush else 0.16) and hour >= 6.2 and hour < 22.8:
			target = 1093.0 + _rng.randf_range(-7.0, 7.0)
			dir = 1 if target > x else -1
			trip = "to_bus"
		else:
			trip = "to_metro"
			boards = true
			x = -30.0
			target = Routes.access_x(true, shift)
			dir = 1
	elif station.is_empty() and not promenade and not entrances.is_empty() and kind in ["formal", "student", "casual"] and _rng.randf() < (0.82 if morning_rush else 0.52):
		var entrance: float = entrances[_rng.randi_range(0, entrances.size() - 1)]
		if _rng.randf() < 0.5:
			x = entrance
			trip = "from_metro"
		else:
			target = entrance
			dir = 1 if entrance > x else -1
			trip = "to_metro"
	var speed := _rng.randf_range(16.5, 22.5) if kind in ["formal", "student"] else _rng.randf_range(10.5, 16.5)
	if str(look.get("desc", "")).contains("老人"): speed = _rng.randf_range(8.5, 11.5)
	if kind == "formal" and ((hour >= 7.2 and hour < 9.6) or (hour >= 17.5 and hour < 19.6)): speed *= 1.16
	var identity := _identity(kind, str(look.get("desc", "")), hour)
	people.append({"id": _next_id, "kind": kind, "sheet": int(look.sheet), "row": int(look.row), "desc": str(look.get("desc", "")),
		"x": x, "spawn_x": x, "dir": dir, "speed": speed, "walk_distance": _rng.randf() * 20.0, "promenade": promenade,
		"lane": _rng.randi_range(0, 2), "target": target, "trip": trip, "umbrella": _rng.randf() < 0.75,
		"stage": stage, "boards": boards, "progress": 0.0, "down": true,
		"identity": identity, "seed": _rng.randi(), "hour": hour})
	_next_id += 1

static func _far(p: Dictionary) -> String:
	var places := ["车公庙", "南山科技园", "福田口岸", "老街", "布吉", "大运", "罗湖口岸", "深圳北站", "前海", "会展中心"]
	return places[int(p.seed) % places.size()]

func describe(p: Dictionary, raining: bool) -> Dictionary:
	var hour: float = p.hour
	var who: Dictionary = p.identity
	var going := ""
	var mood := ""
	match p.trip:
		"to_metro":
			going = "走去%s站坐 %s，去%s" % [MetroLine.station(), MetroLine.line(), "学校" if p.kind == "student" else _far(p)]
			mood = "赶时间，有点着急" if hour < 10.0 else "下班了，轻松一点"
		"from_metro":
			going = "刚坐地铁到%s，%s" % [MetroLine.station(), "去学校上课" if p.kind == "student" and hour < 12.0 else ("回家" if hour >= 17.0 else "去附近上班")]
			mood = "地铁太挤，刚喘口气" if hour < 10.0 or (hour >= 17.3 and hour < 19.8) else "平静"
		"to_cafe":
			var st := str(p.get("stage", "walk"))
			if st in ["cafe_inside", "cafe_enter"]:
				going = "在街角书房书架前挑书" if int(p.get("cafe_slot", 0)) == 2 else "坐在街角书房窗边看书喝咖啡"
				mood = "惬意专注"
			elif st == "cafe_exit":
				going = "看完书准备推门离开街角书房"
				mood = "满足"
			elif st in ["cafe_terrace_walk", "cafe_terrace_sit"]:
				going = "坐在街角书房门口遮阳伞下喝拿铁看海"
				mood = "十分放松"
			else:
				going = "去海边的街角书房，%s" % ["买杯手冲咖啡", "找个靠窗位看书", "约了朋友喝下午茶", "挑两本新书"][int(p.seed) % 4]
				mood = "悠闲"
		"from_cafe":
			going = "刚从街角书房出来，%s" % ["拿着咖啡去上班" if hour < 12.0 else "沿海边走走", "买了两本书"][int(p.seed) % 2]
			mood = "心情不错"
		"to_bus":
			going = "在%s等 3 路公交，去%s" % ["海边站" if p.promenade else "近侧站", _far(p)]
			mood = "等车中"
		"from_bus":
			going = "刚下 3 路公交，步行去附近"
			mood = "轻松"
		"from_rideshare":
			going = "刚坐网约车到路口，准备进%s站坐 %s" % [MetroLine.station(), MetroLine.line()]
			mood = "赶时间"
		"bike_to_metro":
			var bst := str(p.get("stage", "walk"))
			if bst == "bike_ride":
				going = "骑共享单车去%s地铁口停放区" % MetroLine.station()
				mood = "轻快"
			elif bst == "bike_park":
				going = "在地铁口指定区域停好共享单车并落锁"
				mood = "稳妥"
			else:
				going = "停好共享单车，步行进%s站坐 %s" % [MetroLine.station(), MetroLine.line()]
				mood = "顺畅"
		_:
			# Local errands that fit the hour they are out.
			var local := ["附近便利店买早餐", "步行去附近公司上班", "华强北办事"]
			if hour >= 10.5 and hour < 14.0: local = ["去吃午饭", "华强北办事", "取快递"]
			elif hour >= 14.0 and hour < 17.0: local = ["华强北办事", "取快递", "去健身房", "去银行"]
			elif hour >= 17.0 and hour < 21.0: local = ["买菜回家", "去吃晚饭", "海边散步", "去健身房"]
			elif hour >= 21.0 or hour < 6.0: local = ["吃宵夜", "散步消食", "去便利店"]
			going = "在附近：%s" % local[int(p.seed) % local.size()]
			if p.kind == "night":
				var late := hour < 6.0 or hour >= 22.0
				if p.desc.contains("外卖"): going = "%s，赶时间" % ("送夜宵单" if late else "送外卖")
				else: going = "下夜班，走路回家" if hour < 9.0 else "去上夜班"
			mood = "悠闲" if p.kind == "other" else "平静"
	if p.kind == "student": mood = "和同学约好一起走，挺开心" if hour < 12.0 else "放学了，很开心"
	if raining and not p.umbrella: mood = "没带伞，小跑着避雨"
	if str(p.get("stage", "walk")) in ["missed_bus", "missed_metro"]:
		mood = "没赶上车，有点懊恼"
		going = "车门刚刚关上，%s" % ("在站台上等下一趟" if str(p.get("stage", "")) == "missed_metro" else "在原地等下一班 3 路")
	var org_label := str(who.get("org_label", "公司"))
	var org_val := str(who.get("company", "深圳本地企业"))
	return {
		"title": str(who.name),
		"subtitle": "路人 · %s" % p.desc,
		"rows": [
			["年龄", "%d 岁" % int(who.age)],
			["职业", str(who.job)],
			[org_label, org_val],
			["心情", mood],
			["接下来", going],
		],
	}

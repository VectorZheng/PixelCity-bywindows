extends RefCounted

# 深圳深夜路边炭火烧烤小三轮（21:00 – 02:00 限定出摊，零瞬移完整周期）：
#   1. 21:00:00–21:00:14  陈师傅骑着满载桌椅伞与灯杆的烧烤三轮车从右侧屏外沿步道驶入停靠；
#   2. 21:00:14–21:00:44  陈师傅真实往返搬运：插杆挂起 13 颗暖黄草坪氛围灯链 -> 搬放 2 张折叠桌 ->
#                         摆放 6 张红蓝塑料凳 -> 撑开两把夜市大伞 -> 扇风生炭点亮烤炉与招牌；
#   3. 21:00:44–01:59:00  炉前烤串、翻面（银签翻转反光 + 火星迸射）、扇风冒烟，并端铁盘给各桌送烤串与冰啤；
#                         食客严格从可视屏幕左右外侧沿步道步行走来 -> 摊前点单 -> 入座吃串碰杯 -> 扫码结账 -> 步行离场；
#   4. 01:59:00–02:01:00  食客散去，陈师傅熄炭、收伞、装回桌凳、拆灯链，骑上三轮车开前灯驶离画面。

const Art = preload("res://scripts/art.gd")
const TRICYCLE_TEX: Texture2D = preload("res://assets/park/bbq-tricycle.png")
const BOSS_TEX: Texture2D = preload("res://assets/park/bbq-boss.png")

const CART_X := 1325.0
const CART_Y := 450.0
const RIDE_Y := 471.5
const LAWN_Y := 441.0
const WALK_Y := 473.0
const POLE_L := 1232.0
const POLE_R := 1420.0
const TABLES := [1266.0, 1384.0]
const SEATS := [1253.0, 1266.0, 1279.0, 1371.0, 1384.0, 1397.0]
const SEAT_FACES := [1, 1, -1, 1, -1, -1]

const SURNAMES := "陈林黄张李王刘吴蔡郑何罗梁宋许谢唐冯曾彭"
const GIVEN := ["阿杰", "志远", "晓雯", "家豪", "思琪", "文博", "雅婷", "俊宇", "子轩", "嘉敏", "浩南", "沛珊"]
const DINER_JOBS := [
	["前端开发工程师", "腾讯科技（下班吃宵夜）"],
	["硬件测试工程师", "大疆创新 DJI"],
	["电子档口主理人", "华强北赛格电子市场"],
	["视觉设计师", "深业上城设计工作室"],
	["审计师", "普华永道（刚加完班）"],
	["短视频编导", "南山数字文创园"],
	["产品运营", "平安科技"],
	["游戏客户端开发", "汉国中心游戏工作室"],
]
const FOODS := ["炭烤羊肉串 + 冰镇珠江啤酒", "蒜蓉烤湛江生蚝 + 烤茄子", "烤牛肉串 + 烤韭菜 + 冻柠茶", "蜜汁烤鸡翅 + 烤脆骨 + 冰啤"]

var diners: Array = []
var smoke: Array = []
var sparks: Array = []
var table_plates := [0, 0]
var serve_task: Dictionary = {}   # {active, table, progress, phase: "to_table"|"put"|"back"}
var _rng := RandomNumberGenerator.new()
var _spawn_cd := 2.5
var _periodic_serve_cd := 22.0
var _smoke_cd := 0.0
var _next_id := 1
var _last_t := -1.0

func _init(seed_value: int = 202609) -> void:
	_rng.seed = seed_value

static func is_active(clock: float) -> bool:
	var h := fposmod(clock, 86400.0) / 3600.0
	return h >= 21.0 or h < 2.02

static func night_t(clock: float) -> float:
	if not is_active(clock):
		return -1.0
	var c := fposmod(clock, 86400.0)
	var h := c / 3600.0
	return (c - 21.0 * 3600.0) if h >= 21.0 else (c + 3.0 * 3600.0)

static func layout_state(t: float, view_right: float) -> Dictionary:
	var entry_x := maxf(view_right + 52.0, 1860.0)
	if t < 0.0 or t >= 18060.0:
		return {"active": false}
	if t < 14.0:
		var k := smoothstep(0.0, 1.0, t / 14.0)
		return {
			"active": true, "phase": "arrive", "riding": true, "ride_dir": -1,
			"cart_x": lerpf(entry_x, CART_X, k), "cart_y": lerpf(RIDE_Y, CART_Y, smoothstep(0.7, 1.0, k)),
			"unload": 0, "poles": 0, "lights": 0.0, "tables": 0, "stools": 0, "umb": 0.0, "coals": 0.0,
		}
	if t < 44.0:
		var poles := 2 if t >= 18.0 else (1 if t >= 15.8 else 0)
		var lights := clampf((t - 19.0) / 2.0, 0.0, 1.0)
		var tables := 2 if t >= 27.0 else (1 if t >= 23.5 else 0)
		var stools := 2 if t >= 34.0 else (1 if t >= 30.5 else 0)
		var umb := clampf((t - 36.0) / 3.5, 0.0, 1.0)
		var coals := clampf((t - 40.5) / 3.2, 0.0, 1.0)
		var unload := 3 if t >= 35.0 else (2 if t >= 27.0 else (1 if t >= 19.5 else 0))
		return {
			"active": true, "phase": "setup", "riding": false, "ride_dir": -1,
			"cart_x": CART_X, "cart_y": CART_Y,
			"unload": unload, "poles": poles, "lights": lights, "tables": tables,
			"stools": stools, "umb": umb, "coals": coals,
		}
	if t < 17940.0:
		return {
			"active": true, "phase": "open", "riding": false, "ride_dir": -1,
			"cart_x": CART_X, "cart_y": CART_Y,
			"unload": 3, "poles": 2, "lights": 1.0, "tables": 2,
			"stools": 2, "umb": 1.0, "coals": 1.0,
		}
	if t < 18005.0:
		var pt := t - 17940.0
		var coals := clampf(1.0 - pt / 10.0, 0.0, 1.0)
		var umb := clampf(1.0 - (pt - 8.0) / 10.0, 0.0, 1.0)
		var stools := 0 if pt >= 32.0 else (1 if pt >= 24.0 else 2)
		var tables := 0 if pt >= 46.0 else (1 if pt >= 38.0 else 2)
		var lights := clampf(1.0 - (pt - 48.0) / 8.0, 0.0, 1.0)
		var poles := 0 if pt >= 62.0 else (1 if pt >= 56.0 else 2)
		var unload := 0 if pt >= 50.0 else (1 if pt >= 38.0 else (2 if pt >= 24.0 else 3))
		return {
			"active": true, "phase": "pack", "riding": false, "ride_dir": 1,
			"cart_x": CART_X, "cart_y": CART_Y,
			"unload": unload, "poles": poles, "lights": lights, "tables": tables,
			"stools": stools, "umb": umb, "coals": coals,
		}
	var lk := smoothstep(0.0, 1.0, (t - 18005.0) / 55.0)
	var exit_x := maxf(view_right + 65.0, 2220.0)
	return {
		"active": true, "phase": "depart", "riding": true, "ride_dir": 1,
		"cart_x": lerpf(CART_X, exit_x, lk), "cart_y": lerpf(CART_Y, RIDE_Y, smoothstep(0.0, 0.25, lk)),
		"unload": 0, "poles": 0, "lights": 0.0, "tables": 0, "stools": 0, "umb": 0.0, "coals": 0.0,
	}

func step(dt: float, clock: float, view_left: float, view_right: float, raining: bool = false) -> void:
	var t := night_t(clock)
	if t < 0.0 or t >= 18060.0:
		if not diners.is_empty() or not smoke.is_empty():
			diners.clear()
			smoke.clear()
			sparks.clear()
			table_plates = [0, 0]
			serve_task.clear()
		_last_t = -1.0
		return
	if _last_t >= 0.0 and absf(t - _last_t) > 120.0:
		# Demo clock jumped cleanly: reset transient particles without ever popping mid-screen people!
		diners.clear()
		smoke.clear()
		sparks.clear()
		table_plates = [0, 0]
		serve_task.clear()
		_spawn_cd = 0.6
	_last_t = t

	var st := layout_state(t, view_right)
	var coals: float = float(st.get("coals", 0.0))

	# Charcoal smoke wisps & sizzling sparks
	if coals > 0.2:
		_smoke_cd -= dt
		if _smoke_cd <= 0.0:
			_smoke_cd = 0.32
			smoke.append({
				"x": CART_X + 6.0 + _rng.randf_range(-8.0, 8.0),
				"y": CART_Y - 24.0,
				"vx": _rng.randf_range(-2.5, 3.5),
				"age": 0.0,
				"life": _rng.randf_range(2.2, 3.4),
			})
		# Flip sparks every ~3.6s while boss is at grill
		var flip_Mod := fposmod(t, 3.6)
		if st.phase == "open" and serve_task.is_empty() and flip_Mod > 2.4 and flip_Mod < 3.2 and _rng.randf() < 12.0 * dt:
			sparks.append({
				"x": CART_X + 4.0 + _rng.randf_range(-6.0, 6.0),
				"y": CART_Y - 23.0,
				"vx": _rng.randf_range(-8.0, 8.0),
				"vy": _rng.randf_range(-18.0, -9.0),
				"life": 0.45,
			})
	for sm in smoke:
		sm.age = float(sm.age) + dt
		sm.x = float(sm.x) + float(sm.vx) * dt + sin(float(sm.age) * 2.5) * 1.6 * dt
		sm.y = float(sm.y) - 6.8 * dt
	smoke = smoke.filter(func(sm): return float(sm.age) < float(sm.life))
	for sp in sparks:
		sp.life = float(sp.life) - dt
		sp.x = float(sp.x) + float(sp.vx) * dt
		sp.y = float(sp.y) + float(sp.vy) * dt
		sp.vy = float(sp.vy) + 28.0 * dt
	sparks = sparks.filter(func(sp): return float(sp.life) > 0.0)

	# Diners: spawn strictly OFF-SCREEN (left of view_left or right of view_right)!
	if t >= 38.0 and t < 17820.0 and not raining:
		_spawn_cd -= dt
		if _spawn_cd <= 0.0:
			_try_spawn_diner(view_left, view_right)
			_spawn_cd = _rng.randf_range(7.5, 15.0)

	var need_serve_table := -1
	for d in diners:
		var stage := str(d.stage)
		if stage == "walk_in":
			var tx: float = CART_X - 8.0 + float(int(d.seat) % 3) * 7.0
			d.dir = 1 if tx >= float(d.x) else -1
			d.x = move_toward(float(d.x), tx, float(d.speed) * dt)
			d.walk_distance = float(d.walk_distance) + float(d.speed) * dt
			if absf(float(d.x) - tx) < 0.6 and t >= 44.0:
				d.stage = "order"
				d.timer = _rng.randf_range(3.2, 4.8)
		elif stage == "order":
			d.timer = float(d.timer) - dt
			if float(d.timer) <= 0.0:
				d.stage = "to_seat"
		elif stage == "to_seat":
			var sx: float = SEATS[int(d.seat)]
			var sy := LAWN_Y + 2.5
			var cur := Vector2(float(d.x), float(d.y))
			var dst := Vector2(sx, sy)
			d.dir = 1 if sx >= cur.x else -1
			var nxt := cur.move_toward(dst, 15.0 * dt)
			d.walk_distance = float(d.walk_distance) + cur.distance_to(nxt)
			d.x = nxt.x
			d.y = nxt.y
			if nxt.distance_to(dst) < 0.5:
				d.x = sx
				d.y = sy
				d.stage = "seated"
				d.dir = SEAT_FACES[int(d.seat)]
				d.eat_timer = _rng.randf_range(68.0, 135.0)
				d.wait_food = 0.0
		elif stage == "seated":
			d.eat_timer = float(d.eat_timer) - dt
			d.wait_food = float(d.wait_food) + dt
			if not bool(d.served) and float(d.wait_food) > 4.5:
				need_serve_table = int(int(d.seat) / 3)
			if float(d.eat_timer) <= 0.0 or t >= 17910.0 or raining:
				d.stage = "to_pay"
		elif stage == "to_pay":
			var pay_pt := Vector2(CART_X + 6.0, WALK_Y - 2.0)
			var cur := Vector2(float(d.x), float(d.y))
			d.dir = 1 if pay_pt.x >= cur.x else -1
			var nxt := cur.move_toward(pay_pt, 15.5 * dt)
			d.walk_distance = float(d.walk_distance) + cur.distance_to(nxt)
			d.x = nxt.x
			d.y = nxt.y
			if nxt.distance_to(pay_pt) < 0.6:
				d.stage = "pay"
				d.timer = 2.0
		elif stage == "pay":
			d.timer = float(d.timer) - dt
			if float(d.timer) <= 0.0:
				d.stage = "walk_out"
				d.y = WALK_Y
				d.dir = 1 if int(d.id) % 2 == 0 else -1
		elif stage == "walk_out":
			d.x = float(d.x) + float(d.speed) * float(d.dir) * dt
			d.walk_distance = float(d.walk_distance) + float(d.speed) * dt
			var left_bound := minf(view_left - 48.0, -40.0) if view_left <= 10.0 else (view_left - 48.0)
			var right_bound := maxf(view_right + 48.0, 2210.0) if view_right >= 2160.0 else (view_right + 48.0)
			if float(d.x) < left_bound or float(d.x) > right_bound:
				d.gone = true

	diners = diners.filter(func(d): return not bool(d.get("gone", false)))

	# Update table plates based on occupied tables
	for tb in range(2):
		var any_seated := false
		for d in diners:
			if int(int(d.seat) / 3) == tb and str(d.stage) == "seated":
				any_seated = true
		if not any_seated:
			table_plates[tb] = 0

	# Boss serving skewers to seated tables!
	if st.phase == "open":
		_periodic_serve_cd -= dt
		if serve_task.is_empty():
			if need_serve_table >= 0:
				serve_task = {"table": need_serve_table, "x": CART_X - 4.0, "phase": "to_table", "timer": 0.0}
				_periodic_serve_cd = 22.0
			elif _periodic_serve_cd <= 0.0:
				for tb in range(2):
					for d in diners:
						if int(int(d.seat) / 3) == tb and str(d.stage) == "seated":
							serve_task = {"table": tb, "x": CART_X - 4.0, "phase": "to_table", "timer": 0.0}
							_periodic_serve_cd = 24.0
							break
					if not serve_task.is_empty(): break
		else:
			var tb_idx := int(serve_task.table)
			var tx: float = TABLES[tb_idx] + (9.0 if tb_idx == 0 else -9.0)
			var ph := str(serve_task.phase)
			if ph == "to_table":
				serve_task.x = move_toward(float(serve_task.x), tx, 18.0 * dt)
				serve_task.walk = float(serve_task.get("walk", 0.0)) + 18.0 * dt
				if absf(float(serve_task.x) - tx) < 0.5:
					serve_task.phase = "put"
					serve_task.timer = 1.3
					table_plates[tb_idx] = mini(3, table_plates[tb_idx] + 1)
					for d in diners:
						if int(int(d.seat) / 3) == tb_idx and str(d.stage) == "seated":
							d.served = true
			elif ph == "put":
				serve_task.timer = float(serve_task.timer) - dt
				if float(serve_task.timer) <= 0.0:
					serve_task.phase = "back"
			elif ph == "back":
				var home_x := CART_X - 4.0
				serve_task.x = move_toward(float(serve_task.x), home_x, 18.0 * dt)
				serve_task.walk = float(serve_task.get("walk", 0.0)) + 18.0 * dt
				if absf(float(serve_task.x) - home_x) < 0.5:
					serve_task.clear()
	else:
		serve_task.clear()

func _try_spawn_diner(view_left: float, view_right: float) -> void:
	var used := {}
	for d in diners:
		if str(d.stage) not in ["walk_out", "pay"]:
			used[int(d.seat)] = true
	var free := []
	for i in range(SEATS.size()):
		if not used.has(i): free.append(i)
	if free.is_empty(): return
	var seat: int = free[_rng.randi_range(0, free.size() - 1)]
	var from_right := _rng.randf() < 0.55
	var spawn_x := (view_right + 46.0) if from_right else (view_left - 46.0)
	var sheet_pool := [2, 3, 0, 1]
	var sheet_idx: int = sheet_pool[_rng.randi_range(0, sheet_pool.size() - 1)]
	var row_idx := _rng.randi_range(0, 3)
	if sheet_idx == 3 and row_idx == 3:
		row_idx = 2
	var role: Array = DINER_JOBS[_rng.randi_range(0, DINER_JOBS.size() - 1)]
	var full_name: String = SURNAMES[_rng.randi_range(0, SURNAMES.length() - 1)] + GIVEN[_rng.randi_range(0, GIVEN.size() - 1)]
	diners.append({
		"id": _next_id,
		"seat": seat,
		"spawn_x": spawn_x,
		"x": spawn_x,
		"y": WALK_Y,
		"dir": -1 if from_right else 1,
		"speed": _rng.randf_range(20.0, 25.0),
		"walk_distance": _rng.randf() * 10.0,
		"sheet": sheet_idx,
		"row": row_idx,
		"stage": "walk_in",
		"timer": 0.0,
		"eat_timer": 80.0,
		"wait_food": 0.0,
		"served": false,
		"name": full_name,
		"age": _rng.randi_range(22, 38),
		"job": str(role[0]),
		"company": str(role[1]),
		"food": FOODS[_rng.randi_range(0, FOODS.size() - 1)],
	})
	_next_id += 1

func boss_pose(t: float) -> Dictionary:
	if t < 14.0 or t >= 18005.0:
		return {}
	# Setup choreography: 14..44s
	if t < 44.0:
		if t < 21.0:
			var u := (t - 14.0) / 7.0
			var bx := _way_x(u, [CART_X, POLE_L, POLE_R, CART_X])
			var dir := _way_dir(u, [CART_X, POLE_L, POLE_R, CART_X])
			return {"x": bx, "y": LAWN_Y + 3.0, "dir": dir, "row": 0, "frame": int(t * 7.5) % 8, "doing": "在草坪上插竹竿、拉起暖黄氛围小灯链"}
		if t < 28.0:
			var u := (t - 21.0) / 7.0
			var bx := _way_x(u, [CART_X, TABLES[0], CART_X, TABLES[1], CART_X])
			var dir := _way_dir(u, [CART_X, TABLES[0], CART_X, TABLES[1], CART_X])
			var carrying := fposmod(u * 2.0, 1.0) < 0.52
			return {"x": bx, "y": LAWN_Y + 3.0, "dir": dir, "row": 1 if carrying else 0, "frame": 1 if carrying else (int(t * 7.5) % 8), "doing": "从三轮车上搬折叠木桌摆到草坪上"}
		if t < 35.0:
			var u := (t - 28.0) / 7.0
			var bx := _way_x(u, [CART_X, TABLES[0], CART_X, TABLES[1], CART_X])
			var dir := _way_dir(u, [CART_X, TABLES[0], CART_X, TABLES[1], CART_X])
			var carrying := fposmod(u * 2.0, 1.0) < 0.52
			return {"x": bx, "y": LAWN_Y + 3.0, "dir": dir, "row": 1 if carrying else 0, "frame": 2 if carrying else (int(t * 7.5) % 8), "doing": "在桌旁摆好红蓝夜市塑料凳"}
		if t < 40.0:
			var u := (t - 35.0) / 5.0
			var bx := _way_x(u, [CART_X, TABLES[0], TABLES[1], CART_X])
			var dir := _way_dir(u, [CART_X, TABLES[0], TABLES[1], CART_X])
			return {"x": bx, "y": LAWN_Y + 3.0, "dir": dir, "row": 0, "frame": int(t * 7.5) % 8, "doing": "撑开草坪餐桌旁的遮阳大伞"}
		return {"x": CART_X - 3.0, "y": CART_Y - 1.5, "dir": 1, "row": 1, "frame": 3, "doing": "拿蒲扇扇旺炭火，准备开炉烤第一锅串"}
	# Pack-up choreography: 17940..18005s
	if t >= 17940.0:
		var u := (t - 17940.0) / 65.0
		var bx := _way_x(u, [CART_X, TABLES[0], TABLES[1], POLE_L, POLE_R, CART_X])
		var dir := _way_dir(u, [CART_X, TABLES[0], TABLES[1], POLE_L, POLE_R, CART_X])
		return {"x": bx, "y": LAWN_Y + 3.0, "dir": dir, "row": 0, "frame": int(t * 7.0) % 8, "doing": "凌晨两点收摊，把桌椅灯链装回烧烤三轮车"}
	# Active grilling & serving!
	if not serve_task.is_empty():
		var sx := float(serve_task.x)
		var ph := str(serve_task.phase)
		if ph == "to_table":
			var tx: float = TABLES[int(serve_task.table)]
			return {"x": sx, "y": LAWN_Y + 3.5, "dir": 1 if tx >= sx else -1, "row": 1, "frame": 6 + (int(float(serve_task.get("walk", 0.0)) / 3.5) % 2), "doing": "端着刚烤好的滋滋肉串和冰啤给客人上菜"}
		if ph == "put":
			var tx2: float = TABLES[int(serve_task.table)]
			return {"x": sx, "y": LAWN_Y + 3.5, "dir": 1 if tx2 >= sx else -1, "row": 1, "frame": 0, "doing": "把烤串铁盘放到桌上，祝客人慢用"}
		return {"x": sx, "y": LAWN_Y + 3.5, "dir": 1 if CART_X >= sx else -1, "row": 0, "frame": int(float(serve_task.get("walk", 0.0)) / 2.2) % 8, "doing": "送完烤串走回炭烤炉前"}
	# Behind the charcoal grill: alternate fanning, seasoning & flipping skewers!
	if fposmod(t, 13.0) > 11.4:
		return {"x": CART_X - 3.0, "y": CART_Y - 1.5, "dir": 1, "row": 1, "frame": 3, "doing": "拿蒲扇扇旺红亮炭火"}
	if fposmod(t, 3.6) > 2.45:
		return {"x": CART_X - 3.0, "y": CART_Y - 1.5, "dir": 1, "row": 1, "frame": 5, "doing": "双手翻动铁签烤串，撒上孜然与辣椒面"}
	return {"x": CART_X - 3.0, "y": CART_Y - 1.5, "dir": 1, "row": 1, "frame": 4, "doing": "在炭火炉前刷油烤羊肉串与生蚝"}

static func _way_x(u: float, pts: Array) -> float:
	var n := pts.size() - 1
	var scaled := clampf(u, 0.0, 0.9999) * float(n)
	var idx := int(floorf(scaled))
	return lerpf(float(pts[idx]), float(pts[idx + 1]), scaled - float(idx))

static func _way_dir(u: float, pts: Array) -> int:
	var n := pts.size() - 1
	var scaled := clampf(u, 0.0, 0.9999) * float(n)
	var idx := int(floorf(scaled))
	return 1 if float(pts[idx + 1]) >= float(pts[idx]) else -1

func draw(canvas: Node2D, font: Font, clock: float, seconds: float, view_right: float, crowd_sheets: Array, crowd_stand: Array, hit_boxes: Array, phone_glows: Array[Vector2]) -> void:
	var t := night_t(clock)
	if t < 0.0 or t >= 18060.0: return
	var st := layout_state(t, view_right)
	if not bool(st.get("active", false)): return

	# 1. Warm atmosphere string-light poles & catenary bulb chain across lawn
	var poles := int(st.poles)
	if poles >= 1:
		canvas.draw_rect(Rect2(POLE_L - 0.7, LAWN_Y - 28.0, 1.4, 28.5), Color("6e5236"))
	if poles >= 2:
		canvas.draw_rect(Rect2(POLE_R - 0.7, LAWN_Y - 28.0, 1.4, 28.5), Color("6e5236"))
		var prev := Vector2(POLE_L, LAWN_Y - 27.0)
		var bulbs := 13
		for i in range(1, bulbs + 1):
			var frac := float(i) / float(bulbs)
			var bx := lerpf(POLE_L, POLE_R, frac)
			var sag := 5.2 * sin(frac * PI) + sin(seconds * 1.4 + frac * 4.0) * 0.35
			var cur := Vector2(bx, LAWN_Y - 27.0 + sag)
			canvas.draw_line(prev, cur, Color("2b2d30"), 0.65)
			if i < bulbs:
				var lit_a := float(st.lights)
				var bulb_col := Color("ffe394") if lit_a > 0.2 else Color("6e6a62")
				canvas.draw_rect(Rect2(cur.x - 0.9, cur.y + 0.5, 1.8, 2.2), bulb_col)
			prev = cur

	# 2. Lawn folding tables, plastic stools & parasols
	var n_tables := int(st.tables)
	var n_stools := int(st.stools)
	var umb := float(st.umb)
	for tb in range(n_tables):
		var tx: float = TABLES[tb]
		# Parasol pole & canopy behind/above table
		if umb > 0.02:
			canvas.draw_rect(Rect2(tx - 0.5, LAWN_Y - 24.0, 1.0, 24.0), Color("454a50"))
			var hw := lerpf(2.2, 16.5, umb)
			var canopy := PackedVector2Array([
				Vector2(tx - 2.5, LAWN_Y - 26.5), Vector2(tx + 2.5, LAWN_Y - 26.5),
				Vector2(tx + hw, LAWN_Y - 20.0), Vector2(tx - hw, LAWN_Y - 20.0)
			])
			canvas.draw_colored_polygon(canopy, Color("a6382e") if tb == 0 else Color("2b547e"))
			canvas.draw_rect(Rect2(tx - hw, LAWN_Y - 20.0, hw * 2.0, 1.5), Color("efe5d0"))
		# Stools around table
		if tb < n_stools:
			for s_off: float in [-13.0, 0.0, 13.0]:
				var sx: float = tx + s_off
				var sc := Color("cf3e36") if int(absf(s_off)) > 0 else Color("2b6cb0")
				canvas.draw_rect(Rect2(sx - 2.4, LAWN_Y - 2.2, 4.8, 1.4), sc)
				canvas.draw_rect(Rect2(sx - 2.0, LAWN_Y - 0.8, 1.0, 3.0), sc.darkened(0.22))
				canvas.draw_rect(Rect2(sx + 1.0, LAWN_Y - 0.8, 1.0, 3.0), sc.darkened(0.22))
		# Folding wood night-market table
		canvas.draw_line(Vector2(tx - 5.5, LAWN_Y + 2.2), Vector2(tx + 5.5, LAWN_Y - 5.2), Color("585e64"), 0.8)
		canvas.draw_line(Vector2(tx + 5.5, LAWN_Y + 2.2), Vector2(tx - 5.5, LAWN_Y - 5.2), Color("585e64"), 0.8)
		canvas.draw_rect(Rect2(tx - 8.5, LAWN_Y - 6.2, 17.0, 1.6), Color("b8844c"))
		canvas.draw_rect(Rect2(tx - 8.5, LAWN_Y - 4.8, 17.0, 0.7), Color("7d562e"))
		# Delivered skewer trays & green beer bottles on table!
		var plates: int = table_plates[tb]
		if plates > 0:
			canvas.draw_rect(Rect2(tx - 5.5, LAWN_Y - 7.4, 6.2, 1.2), Color("d4dce2"))
			canvas.draw_rect(Rect2(tx - 4.8, LAWN_Y - 8.3, 4.6, 1.0), Color("c45e2e"))
			canvas.draw_rect(Rect2(tx + 2.5, LAWN_Y - 9.6, 1.5, 3.4), Color("2b7a46"))
			if plates >= 2:
				canvas.draw_rect(Rect2(tx + 4.6, LAWN_Y - 9.4, 1.5, 3.2), Color("2b7a46"))

	# 3. Seated diners on lawn (drawn behind promenade cart/walkers)
	for d in diners:
		if str(d.stage) == "seated":
			_draw_diner(canvas, d, seconds, crowd_sheets, crowd_stand, hit_boxes, phone_glows)

	# 4. Boss behind grill or walking on lawn
	var bp := boss_pose(t)
	if not bp.is_empty() and float(bp.y) <= CART_Y - 0.5:
		_draw_boss(canvas, bp, hit_boxes)

	# 5. BBQ Tricycle Cart + glowing signboard + smoke + sparks
	var cx := float(st.cart_x)
	var cy := float(st.cart_y)
	var riding := bool(st.riding)
	var ride_dir := int(st.ride_dir)
	var tri_row := 0 if riding else 1
	var tri_frame := (int(t * 9.0) % 4) if riding else int(st.unload)
	var tri_tex: Texture2D = Art.flipped(TRICYCLE_TEX) if ride_dir > 0 else Art.smooth(TRICYCLE_TEX)
	var tri_src := Rect2(
		float((3 - tri_frame) * 136 if ride_dir > 0 else tri_frame * 136),
		float(tri_row * 96),
		136.0, 96.0
	)
	var tri_dst := Rect2(cx - 34.0, cy - 44.0, 68.0, 48.0)
	canvas.draw_texture_rect_region(tri_tex, tri_dst, tri_src)
	if not riding and float(st.coals) > 0.3:
		# Lit signboard on cart awning: "炭火烧烤"
		canvas.draw_rect(Rect2(cx - 2.0, cy - 35.2, 26.0, 5.2), Color("261714"))
		canvas.draw_string(font, Vector2(cx - 0.8, cy - 31.2), "炭火烧烤·宵夜", HORIZONTAL_ALIGNMENT_LEFT, 24.5, 3.5, Color("ffd478"))
	hit_boxes.append({"kind": "bbq_cart", "id": 0, "rect": Rect2(cx - 32.0, cy - 38.0, 64.0, 40.0)})

	# Charcoal smoke wisps & sizzling sparks
	for sm in smoke:
		var k := clampf(float(sm.age) / float(sm.life), 0.0, 1.0)
		var sz := 1.6 + k * 3.2
		canvas.draw_rect(Rect2(float(sm.x) - sz * 0.5, float(sm.y) - sz * 0.5, sz, sz * 0.75), Color(0.88, 0.88, 0.90, 0.26 * (1.0 - k)))
	for sp in sparks:
		canvas.draw_rect(Rect2(float(sp.x), float(sp.y), 1.1, 1.1), Color(1.0, 0.72, 0.22, clampf(float(sp.life) * 2.2, 0.0, 1.0)))

	# 6. Boss walking in front / delivering trays + walking/ordering/paying diners
	if not bp.is_empty() and float(bp.y) > CART_Y - 0.5:
		_draw_boss(canvas, bp, hit_boxes)
	for d in diners:
		if str(d.stage) != "seated":
			_draw_diner(canvas, d, seconds, crowd_sheets, crowd_stand, hit_boxes, phone_glows)

func _draw_boss(canvas: Node2D, bp: Dictionary, hit_boxes: Array) -> void:
	var pos := Vector2(float(bp.x), float(bp.y))
	var dir := int(bp.dir)
	var row := int(bp.row)
	var f := int(bp.frame)
	var sc := 0.76
	var tex: Texture2D = Art.smooth(BOSS_TEX) if dir > 0 else Art.flipped(BOSS_TEX)
	var src_x := float(f * 54) if dir > 0 else float(BOSS_TEX.get_width() - (f + 1) * 54)
	canvas.draw_texture_rect(Art.rings("shadow", [[1.0, Color(0.03, 0.04, 0.08, 1.0)]]), Rect2(pos + Vector2(-7, -2.5) * sc, Vector2(14, 3.5) * sc), false, Color(1, 1, 1, 0.26))
	canvas.draw_texture_rect_region(tex, Rect2(pos.x - 13.5 * sc, pos.y - 36.0 * sc, 27.0 * sc, 36.0 * sc), Rect2(src_x, float(row * 72), 54.0, 72.0))
	hit_boxes.append({"kind": "bbq_boss", "id": 0, "rect": Rect2(pos.x - 10.0, pos.y - 27.0, 20.0, 27.0)})

func _draw_diner(canvas: Node2D, d: Dictionary, seconds: float, crowd_sheets: Array, crowd_stand: Array, hit_boxes: Array, phone_glows: Array[Vector2]) -> void:
	var stage := str(d.stage)
	var pos := Vector2(float(d.x), float(d.y))
	var dir := int(d.dir)
	var sh_idx := clampi(int(d.sheet), 0, crowd_sheets.size() - 1)
	var row_idx := int(d.row)
	if stage == "seated":
		var sc := 0.72
		var stand_tex: Texture2D = crowd_stand[sh_idx]
		var tex: Texture2D = Art.smooth(stand_tex) if dir > 0 else Art.flipped(stand_tex)
		var src_x := 0.0 if dir > 0 else float(stand_tex.get_width() - 54)
		var chew := sin(seconds * 3.2 + float(int(d.id)) * 1.7)
		var nod := 0.35 * chew if bool(d.served) else 0.2 * sin(seconds * 1.4 + float(int(d.id)))
		# Seated bent legs on plastic stool
		canvas.draw_rect(Rect2(pos.x - (1.0 if dir > 0 else 4.2), pos.y - 6.8, 5.2, 2.2), Color("2c3646"))
		canvas.draw_rect(Rect2(pos.x + float(dir) * 2.4 - 0.8, pos.y - 5.2, 1.8, 4.4), Color("232c3a"))
		# Upper body from pedestrian sprite
		canvas.draw_texture_rect_region(tex, Rect2(pos.x - 13.5 * sc, pos.y - 24.8 * sc + nod, 27.0 * sc, 19.0 * sc), Rect2(src_x, float(row_idx * 72), 54.0, 38.0))
		# Eating skewer / raising beer glass animation once served!
		if bool(d.served) and chew > 0.25:
			var hx := pos.x + float(dir) * 4.5
			var hy := pos.y - 12.2 - chew * 1.6
			if int(d.id) % 2 == 0:
				canvas.draw_line(Vector2(pos.x + float(dir) * 1.8, pos.y - 11.0), Vector2(hx, hy), Color("dfc69e"), 1.0)
				canvas.draw_rect(Rect2(hx - 0.8, hy - 1.2, 2.4, 0.9), Color("c96432"))
			else:
				canvas.draw_rect(Rect2(hx - 0.8, hy - 2.0, 1.6, 2.4), Color("f2d25c"))
		hit_boxes.append({"kind": "bbq_diner", "id": int(d.id), "rect": Rect2(pos.x - 8.0, pos.y - 20.0, 16.0, 20.0)})
		return

	var sc := 0.78 if pos.y > 465.0 else 0.74
	var standing := stage in ["order", "pay"]
	var base_sheet: Texture2D = crowd_stand[sh_idx] if standing else crowd_sheets[sh_idx]
	var frame := 0 if standing else (int(float(d.walk_distance) / 2.1) % 8)
	var tex: Texture2D = Art.smooth(base_sheet) if dir > 0 else Art.flipped(base_sheet)
	var src_x := float(frame * 54) if dir > 0 else float(base_sheet.get_width() - (frame + 1) * 54)
	canvas.draw_texture_rect(Art.rings("shadow", [[1.0, Color(0.03, 0.04, 0.08, 1.0)]]), Rect2(pos + Vector2(-8, -3) * sc, Vector2(16, 4) * sc), false, Color(1, 1, 1, 0.26))
	canvas.draw_texture_rect_region(tex, Rect2(pos.x - 13.5 * sc, pos.y - 36.0 * sc, 27.0 * sc, 36.0 * sc), Rect2(src_x, float(row_idx * 72), 54.0, 72.0))
	if stage == "pay":
		var ph_pos := pos + Vector2(float(dir) * 4.2, -15.0)
		canvas.draw_rect(Rect2(ph_pos - Vector2(1.0, 1.5), Vector2(2.0, 3.0)), Color("74c0ff"))
		phone_glows.append(ph_pos)
	hit_boxes.append({"kind": "bbq_diner", "id": int(d.id), "rect": Rect2(pos.x - 10.0, pos.y - 28.0, 20.0, 28.0)})

func draw_lights(canvas: CanvasItem, glow: Texture2D, clock: float, seconds: float, amount: float, view_right: float) -> void:
	if amount <= 0.01: return
	var t := night_t(clock)
	if t < 0.0 or t >= 18060.0: return
	var st := layout_state(t, view_right)
	if not bool(st.get("active", false)): return

	# Tricycle warm LED headlight beam while riding in or out!
	if bool(st.riding):
		var cx := float(st.cart_x)
		var cy := float(st.cart_y)
		var rdir := int(st.ride_dir)
		var lx := cx + float(rdir) * 22.0
		canvas.draw_texture_rect(glow, Rect2(lx - 7.0, cy - 22.0, 14.0, 14.0), false, Color(1.0, 0.92, 0.68, 0.55 * amount))
		var beam_x := lx if rdir > 0 else (lx - 48.0)
		canvas.draw_texture_rect(glow, Rect2(beam_x, cy - 20.0, 48.0, 16.0), false, Color(1.0, 0.88, 0.58, 0.24 * amount))
		return

	# String-light warm fairy halos across the lawn
	var l_amt := float(st.lights) * amount
	if l_amt > 0.02 and int(st.poles) >= 2:
		canvas.draw_texture_rect(glow, Rect2(POLE_L - 8.0, LAWN_Y - 34.0, POLE_R - POLE_L + 16.0, 42.0), false, Color(1.0, 0.78, 0.42, 0.20 * l_amt))
		for i in range(1, 13):
			var frac := float(i) / 13.0
			var bx := lerpf(POLE_L, POLE_R, frac)
			var by := LAWN_Y - 26.0 + 5.2 * sin(frac * PI)
			canvas.draw_texture_rect(glow, Rect2(bx - 6.0, by - 6.0, 12.0, 12.0), false, Color(1.0, 0.84, 0.48, 0.26 * l_amt))

	# Flickering red-orange charcoal grill glow + canopy lantern glow
	var c_amt := float(st.coals) * amount
	if c_amt > 0.02:
		var flicker := 0.86 + 0.14 * sin(seconds * 11.0) * cos(seconds * 7.3)
		canvas.draw_texture_rect(glow, Rect2(CART_X - 18.0, CART_Y - 30.0, 48.0, 28.0), false, Color(1.0, 0.46, 0.16, 0.34 * c_amt * flicker))
		canvas.draw_texture_rect(glow, Rect2(CART_X - 24.0, CART_Y - 42.0, 62.0, 44.0), false, Color(1.0, 0.78, 0.44, 0.22 * c_amt))

func describe_cart(clock: float) -> Dictionary:
	var t := night_t(clock)
	var status := "收摊休息中"
	if t >= 0.0 and t < 14.0:
		status = "陈师傅正骑着烧烤三轮车赶来出摊"
	elif t >= 14.0 and t < 44.0:
		status = "正在草坪挂氛围小灯链、摆桌椅撑伞生炭"
	elif t >= 44.0 and t < 17940.0:
		status = "炭火旺烧营业中（正在给客人送烤串）" if not serve_task.is_empty() else "炭火旺烧营业中，滋滋翻烤肉串"
	elif t >= 17940.0 and t < 18060.0:
		status = "凌晨两点收摊装车准备回家"
	var seated_n := 0
	for d in diners:
		if str(d.stage) == "seated": seated_n += 1
	return {
		"title": "老陈炭火烧烤 · 深夜小三轮",
		"subtitle": "海边草坪夜市 · 21:00 – 02:00 限定出摊",
		"rows": [
			["当前状态", status],
			["营业时间", "每晚 21:00 – 次日 02:00"],
			["摊主", "陈师傅（湛江炭烤手艺 12 年）"],
			["现场食客", "在座 %d 人 · 排队/走来 %d 人" % [seated_n, maxi(0, diners.size() - seated_n)]],
			["招牌宵夜", "炭烤羊肉串、蒜蓉烤生蚝、烤茄子、冰镇珠江啤酒"],
		],
	}

func describe_boss(clock: float) -> Dictionary:
	var bp := boss_pose(night_t(clock))
	var doing := str(bp.get("doing", "骑着烧烤三轮车在海边步道出摊"))
	return {
		"title": "陈师傅",
		"subtitle": "宵夜摊主 · 老陈炭火烧烤",
		"rows": [
			["年龄", "41 岁"],
			["职业", "流动炭火烧烤摊主"],
			["摊位", "海边草坪夜间烧烤小三轮"],
			["心情", "烟火气十足，忙并快乐着"],
			["接下来", doing],
		],
	}

func describe_diner(diner_id: int) -> Dictionary:
	for d in diners:
		if int(d.id) == diner_id:
			var st := str(d.stage)
			var action := "闻到炭火烧烤香，正沿步道走过来"
			var mood := "馋宵夜了，很期待"
			match st:
				"order":
					action = "在烧烤车前跟陈师傅点%s" % str(d.food)
					mood = "看着炭火流口水"
				"to_seat":
					action = "点完单，去草坪灯链下的空位坐下"
					mood = "开心"
				"seated":
					action = ("正撸着%s，和邻座碰杯聊天" % str(d.food)) if bool(d.served) else "坐在草坪小桌旁吹海风等烤串上桌"
					mood = "深夜撸串太治愈了" if bool(d.served) else "悠闲等待中"
				"to_pay", "pay":
					action = "吃饱喝足，去烧烤车前用手机扫码买单"
					mood = "心满意足"
				"walk_out":
					action = "吃完宵夜沿海边步道散步回家"
					mood = "惬意放松"
			return {
				"title": str(d.name),
				"subtitle": "宵夜食客 · 草坪烧烤摊",
				"rows": [
					["年龄", "%d 岁" % int(d.age)],
					["职业", str(d.job)],
					["公司", str(d.company)],
					["心情", mood],
					["接下来", action],
				],
			}
	return {"title": "", "subtitle": "", "rows": []}

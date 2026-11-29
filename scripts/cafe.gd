extends RefCounted

# 街角书房 · 西式街角独立书店兼咖啡馆（对面海边步道、远侧公交站右侧 x=772..934）。
#
# 第九轮升级（落实 P4）：
#   1. 西式古典立面：阶梯式挑檐屋顶线脚 + 齿饰块（dentils）+ 红砖与奶油隅石壁柱 +
#      森林绿与米白双色条纹布艺遮阳棚（波浪裙边）+ 法式多格上亮落地窗 + 外挑铁艺书店侧招；
#   2. 可推门进出：门扇（DOOR_X=888..904）在店长翻牌或顾客进出时平滑推开并透出暖光；
#   3. 室内与露台分层闭环：draw_interior（书架/吧台/吧台后制作咖啡的店长罗安然/室内看书喝咖啡顾客）
#      -> 落地玻璃反光与窗格 -> draw_exterior（雨棚/推门/露台桌椅伞/户外入座顾客/A字灯牌）。

const X0 := 772.0           # 建筑左缘
const X1 := 934.0           # 建筑右缘
const TOP := 398.0          # 古典挑檐顶高
const FLOOR := 463.0        # 店内地面 / 门阶顶
const GLASS_X := 800.0      # 落地玻璃左起点（左侧为红砖壁柱与菜单黑板）
const DOOR_X := 888.0       # 玻璃门 888..904（中心 896）
const SIGN_X := 913.0       # 门口人行道 A 字营业灯牌
const UMBRELLAS := [793.0, 847.0]
const TERRACE_SEATS := [783.0, 803.0, 837.0, 857.0]
const INDOOR_SPOTS := [818.0, 848.0, 870.0]  # 0,1: 靠窗阅读圆桌座; 2: 书架前站立翻书
const OWNER_ID := 9         # 居民罗安然，书店咖啡馆主理人
const OPEN_HOUR := 8.0
const CLOSE_HOUR := 22.0
const SIGN_OFF_HOUR := 23.5

const WALK_OUT := 3.0
const FLIP_END := 9.0
const WALK_BACK := 12.0
const DONE := 13.0
const LIGHTS_OFF_DELAY := 20.0

const BOOKS := ["b8483c", "2f5d8a", "d9b64a", "3f7a52", "e8e2d2", "4a6b5a", "c86a3a", "24303a", "9fb7c4", "a33a4a"]

static func is_open(clock: float) -> bool:
	var h := fposmod(clock, 86400.0) / 3600.0
	return h >= OPEN_HOUR and h < CLOSE_HOUR

static func sign_open(clock: float) -> bool:
	var day := fposmod(clock, 86400.0)
	var opened := OPEN_HOUR * 3600.0 + (WALK_OUT + FLIP_END) / 2.0
	var closed := CLOSE_HOUR * 3600.0 + (WALK_OUT + FLIP_END) / 2.0
	return day >= opened and day < closed

static func lights_on(clock: float) -> bool:
	var day := fposmod(clock, 86400.0)
	return day >= OPEN_HOUR * 3600.0 - 900.0 and day < CLOSE_HOUR * 3600.0 + LIGHTS_OFF_DELAY

static func sign_lit(clock: float) -> bool:
	var h := fposmod(clock, 86400.0) / 3600.0
	return h >= OPEN_HOUR - 0.5 and h < SIGN_OFF_HOUR

static func _event_t(clock: float) -> float:
	var day := fposmod(clock, 86400.0)
	for hour: float in [OPEN_HOUR, CLOSE_HOUR]:
		var t: float = day - hour * 3600.0
		if t >= 0.0 and t < DONE: return t
	return -1.0

static func owner_pose(clock: float) -> Dictionary:
	var t := _event_t(clock)
	if t < 0.0: return {}
	var door := DOOR_X + 8.0
	var at_sign := SIGN_X - 5.0
	if t < WALK_OUT:
		return {"x": lerpf(door, at_sign, t / WALK_OUT), "direction": 1, "moving": true, "alpha": clampf(t / 0.8, 0.0, 1.0), "doing": "推门出来翻营业灯牌"}
	if t < FLIP_END:
		return {"x": at_sign, "direction": 1, "moving": false, "alpha": 1.0, "doing": "把门口灯牌翻成「%s」" % ("打烊中" if _closing(clock) else "营业中"), "reach": true}
	var back := clampf((t - FLIP_END) / (WALK_BACK - FLIP_END), 0.0, 1.0)
	return {"x": lerpf(at_sign, door, back), "direction": -1, "moving": back < 1.0, "alpha": clampf((DONE - t) / 1.0, 0.0, 1.0), "doing": "推门回店里" + ("收拾打烊" if _closing(clock) else "冲煮早间第一杯咖啡")}

static func owner_inside(clock: float) -> bool:
	return is_open(clock) and owner_pose(clock).is_empty()

static func door_opening(clock: float, crowd_people: Array = []) -> float:
	var open_amt := 0.0
	var t := _event_t(clock)
	if t >= 0.0:
		if t < 1.8:
			open_amt = maxf(open_amt, sin(clampf(t / 1.8, 0.0, 1.0) * PI))
		elif t >= FLIP_END + 1.2 and t < DONE:
			open_amt = maxf(open_amt, sin(clampf((t - (FLIP_END + 1.2)) / (DONE - FLIP_END - 1.2), 0.0, 1.0) * PI))
	var door_cx := DOOR_X + 8.0
	for p in crowd_people:
		var st := str(p.get("stage", ""))
		if st in ["cafe_enter", "cafe_exit", "cafe_inside"] or (st == "walk" and str(p.get("trip", "")) in ["to_cafe", "from_cafe"]):
			var dist := absf(float(p.x) - door_cx)
			if dist < 14.0:
				open_amt = maxf(open_amt, clampf(1.0 - dist / 14.0, 0.0, 1.0))
	return clampf(open_amt, 0.0, 1.0)

static func _closing(clock: float) -> bool:
	return fposmod(clock, 86400.0) >= 12.0 * 3600.0

static func _flip_width(clock: float) -> float:
	var t := _event_t(clock)
	if t < WALK_OUT or t >= FLIP_END: return 1.0
	return maxf(0.12, absf(cos(PI * (t - WALK_OUT) / (FLIP_END - WALK_OUT))))

static func _hash(i: int) -> int:
	return (i * 2654435761) & 0xffff

static func _draw_brick_pilaster(canvas: Node2D, x0: float, x1: float, y0: float, y1: float) -> void:
	var brick := Color("8a4d3b")
	var brick_dark := Color("6e3b2c")
	var quoin := Color("d8d0c0")
	var quoin_shade := Color("b5ad9c")
	canvas.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), brick)
	var row := 0
	var y := y0 + 2.0
	while y < y1 - 2.0:
		canvas.draw_line(Vector2(x0, y), Vector2(x1, y), brick_dark, 0.6)
		if row % 2 == 0:
			canvas.draw_rect(Rect2(x0, y - 2.0, 3.0, 2.0), quoin)
			canvas.draw_rect(Rect2(x1 - 3.0, y - 2.0, 3.0, 2.0), quoin_shade)
		y += 3.0
		row += 1

# 第一遍：建筑古典外框、古典线脚屋顶、室内书架、咖啡吧台、店内店长与室内阅读顾客
static func draw_interior(canvas: Node2D, font: Font, clock: float, seconds: float, indoor_guests: Array = []) -> void:
	var lit := lights_on(clock)
	var dim := 1.0 if lit else 0.35

	# --- 1. 西式阶梯挑檐线脚屋顶 (Classical Cornice & Dentil Molding) ---
	canvas.draw_rect(Rect2(X0 - 3.5, TOP - 1.0, X1 - X0 + 7.0, 2.0), Color("ede7da"))     # 顶层压顶石高光
	canvas.draw_rect(Rect2(X0 - 3.0, TOP + 1.0, X1 - X0 + 6.0, 2.2), Color("cfc7b6"))     # 二层挑檐线脚
	canvas.draw_rect(Rect2(X0 - 2.0, TOP + 3.2, X1 - X0 + 4.0, 2.4), Color("8c8476"))     # 齿饰阴影槽
	var dx := X0 - 1.0
	while dx < X1 + 1.0:
		canvas.draw_rect(Rect2(dx, TOP + 3.4, 1.8, 1.8), Color("dfd8c8"))                 # 齿饰块 (Dentils)
		dx += 3.2
	canvas.draw_rect(Rect2(X0 - 1.5, TOP + 5.6, X1 - X0 + 3.0, 1.4), Color("b8b0a0"))     # 下檐腰线

	# --- 2. 森林绿镶黄铜古典门头横匾 (Heritage Entablature) ---
	canvas.draw_rect(Rect2(X0, TOP + 7.0, X1 - X0, 9.5), Color("1f352e"))
	canvas.draw_rect(Rect2(X0 + 1.0, TOP + 7.8, X1 - X0 - 2.0, 0.7), Color("c8a258"))
	canvas.draw_rect(Rect2(X0 + 1.0, TOP + 15.3, X1 - X0 - 2.0, 0.7), Color("9e7e42"))
	# 翻开书本黄铜徽标 + 店名
	canvas.draw_rect(Rect2(GLASS_X + 4.0, TOP + 8.8, 7.0, 6.0), Color("d9a65a"))
	canvas.draw_rect(Rect2(GLASS_X + 5.0, TOP + 10.0, 2.0, 3.4), Color("fbf3e2"))
	canvas.draw_rect(Rect2(GLASS_X + 8.0, TOP + 10.0, 2.0, 3.4), Color("fbf3e2"))
	var brass := Color("f4d594") if lit else Color("b39a6c")
	canvas.draw_string(font, Vector2(GLASS_X + 14.0, TOP + 14.2), "街角书房", HORIZONTAL_ALIGNMENT_LEFT, 42, 7, brass)
	canvas.draw_string(font, Vector2(GLASS_X + 52.0, TOP + 13.8), "BOOKS & CAFÉ", HORIZONTAL_ALIGNMENT_LEFT, 68, 4.6, Color("dfd8c8"))

	# --- 3. 外挑欧式铁艺挂牌 (Wrought-Iron Hanging Bracket Sign) ---
	var sway := sin(seconds * 1.4) * 0.45
	canvas.draw_line(Vector2(X0, TOP + 12.0), Vector2(X0 - 9.5, TOP + 12.0), Color("24282c"), 1.0)
	canvas.draw_line(Vector2(X0, TOP + 16.0), Vector2(X0 - 5.5, TOP + 12.0), Color("24282c"), 0.8)
	canvas.draw_rect(Rect2(X0 - 8.8 + sway, TOP + 13.2, 6.8, 8.2), Color("263d35"))
	canvas.draw_rect(Rect2(X0 - 8.2 + sway, TOP + 13.8, 5.6, 7.0), Color("efe6d2") if lit else Color("9e988c"))
	canvas.draw_rect(Rect2(X0 - 6.8 + sway, TOP + 15.5, 2.8, 3.2), Color("b8483c"))

	# --- 4. 红砖隅石壁柱与复古黑板菜单 ---
	_draw_brick_pilaster(canvas, X0, GLASS_X, TOP + 16.5, FLOOR)
	_draw_brick_pilaster(canvas, X1 - 5.0, X1, TOP + 16.5, FLOOR)
	# 黄铜壁灯
	canvas.draw_rect(Rect2(X0 + 13.0, TOP + 18.5, 2.4, 3.6), Color("ffdca0") if lit else Color("6b665e"))
	canvas.draw_rect(Rect2(X0 + 12.4, TOP + 17.8, 3.6, 1.0), Color("262a2e"))
	# 菜单木框黑板
	canvas.draw_rect(Rect2(X0 + 5.5, TOP + 25.0, 17.0, 22.0), Color("5c3d28"))
	canvas.draw_rect(Rect2(X0 + 6.8, TOP + 26.3, 14.4, 19.4), Color("27312e"))
	canvas.draw_string(font, Vector2(X0 + 8.0, TOP + 31.2), "CAFÉ", HORIZONTAL_ALIGNMENT_LEFT, 13, 3.4, Color("f0dfc0"))
	for i in range(4):
		canvas.draw_rect(Rect2(X0 + 8.2, TOP + 34.0 + i * 3.0, 6.0 + (i % 2) * 3.5, 0.9), Color("cfc8b8"))

	# --- 5. 室内空间、通顶书墙与意式咖啡吧台 ---
	var inner := Rect2(GLASS_X, TOP + 16.5, X1 - 5.0 - GLASS_X, FLOOR - TOP - 17.5)
	var wall := Color("f2e6cf") if lit else Color("3a3d40")
	canvas.draw_rect(inner, wall)
	# 木质护墙裙
	canvas.draw_rect(Rect2(inner.position.x, FLOOR - 10.0, inner.size.x, 9.0), Color("7b5638") * Color(dim, dim, dim))

	# 左侧通顶胡桃木书架墙
	for row in range(4):
		var y := TOP + 19.5 + row * 9.5
		canvas.draw_rect(Rect2(GLASS_X + 2.0, y + 7.5, 78.0, 1.4), Color("5e3f28") * Color(dim, dim, dim))
		var x := GLASS_X + 3.0
		var i := row * 31
		while x < GLASS_X + 79.0:
			var w := 1.0 + float(_hash(i) % 2)
			var h := 4.8 + float(_hash(i + 7) % 3)
			var c := Color(BOOKS[_hash(i + 3) % BOOKS.size()])
			canvas.draw_rect(Rect2(x, y + 7.5 - h, w, h), Color(c.r * dim, c.g * dim, c.b * dim))
			x += w + (1.0 if _hash(i + 11) % 5 == 0 else 0.0)
			i += 1

	# 右侧咖啡吧台与意式浓缩机
	var bar_x := GLASS_X + 84.0
	var bar_w := X1 - 6.0 - bar_x
	# 店长罗安然在营业时段站在吧台后冲煮咖啡
	if owner_inside(clock):
		var bx := bar_x + 16.0 + sin(seconds * 0.7) * 2.5
		var bob := 0.3 * sin(seconds * 2.2)
		canvas.draw_rect(Rect2(bx - 2.6, FLOOR - 23.5 + bob, 5.2, 9.0), Color("f1eee6") * Color(dim, dim, dim))  # 白T恤
		canvas.draw_rect(Rect2(bx - 2.2, FLOOR - 22.0 + bob, 4.4, 7.5), Color("7a5136") * Color(dim, dim, dim))  # 咖啡师围裙
		canvas.draw_rect(Rect2(bx - 2.0, FLOOR - 28.2 + bob, 4.0, 4.4), Color("e4ba98") * Color(dim, dim, dim))  # 脸部
		canvas.draw_rect(Rect2(bx - 2.3, FLOOR - 29.2 + bob, 4.6, 1.8), Color("3a2a24") * Color(dim, dim, dim))  # 发顶与马尾
		canvas.draw_rect(Rect2(bx + 2.0, FLOOR - 27.6 + bob, 1.6, 2.8), Color("3a2a24") * Color(dim, dim, dim))

	canvas.draw_rect(Rect2(bar_x, FLOOR - 15.0, bar_w, 14.0), Color("35423c") * Color(dim, dim, dim))
	canvas.draw_rect(Rect2(bar_x - 0.5, FLOOR - 16.2, bar_w + 1.0, 1.5), Color("cfa978") * Color(dim, dim, dim))
	canvas.draw_rect(Rect2(bar_x + 3.5, FLOOR - 23.0, 9.0, 7.0), Color("a6adb0") * Color(dim, dim, dim))
	canvas.draw_rect(Rect2(bar_x + 4.5, FLOOR - 22.0, 7.0, 2.0), Color("dce0e2") * Color(dim, dim, dim))
	if lit:
		canvas.draw_rect(Rect2(bar_x + 10.5, FLOOR - 21.0, 1.0, 1.0), Color("ff5a3a"))
		# 意式咖啡机袅袅蒸汽
		for s_i in range(2):
			var st := fposmod(seconds * 0.9 + s_i * 0.5, 1.0)
			var sy := FLOOR - 23.5 - st * 5.0
			var sx := bar_x + 7.5 + sin(seconds * 3.0 + s_i) * 0.9
			canvas.draw_rect(Rect2(sx, sy, 1.2, 1.2), Color(1.0, 0.98, 0.94, 0.36 * (1.0 - st)))
	for k in range(3):
		canvas.draw_rect(Rect2(bar_x + 16.0 + k * 3.2, FLOOR - 18.0, 2.0, 2.0), Color("f4f0e6") * Color(dim, dim, dim))

	# --- 6. 室内靠窗圆桌与店内阅读/选书顾客 ---
	for tx in [INDOOR_SPOTS[0], INDOOR_SPOTS[1]]:
		canvas.draw_rect(Rect2(tx - 4.5, FLOOR - 7.5, 9.0, 1.2), Color("b88b58") * Color(dim, dim, dim))
		canvas.draw_rect(Rect2(tx - 0.5, FLOOR - 6.3, 1.0, 5.5), Color("2f3236") * Color(dim, dim, dim))

	for g in indoor_guests:
		_draw_indoor_guest(canvas, g, seconds, dim)

	# 暖色复古黄铜吊灯
	for px in [GLASS_X + 18.0, GLASS_X + 48.0, bar_x + 14.0]:
		canvas.draw_line(Vector2(px, TOP + 16.5), Vector2(px, TOP + 21.5), Color("2a2d30"), 0.6)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(px - 3.2, TOP + 23.2), Vector2(px + 3.2, TOP + 23.2), Vector2(px + 1.4, TOP + 21.0), Vector2(px - 1.4, TOP + 21.0)]), Color("c9a258") if lit else Color("5a5650"))
		if lit:
			canvas.draw_rect(Rect2(px - 1.6, TOP + 23.2, 3.2, 1.0), Color("ffe6ad"))

static func _draw_indoor_guest(canvas: Node2D, g: Dictionary, seconds: float, dim: float) -> void:
	var gx := float(g.x)
	var slot := int(g.get("cafe_slot", 0))
	var walking := str(g.get("stage", "")) in ["cafe_enter", "cafe_exit"]
	var palette := [Color("3b648c"), Color("c97b68"), Color("5b7d68"), Color("d4a85c"), Color("485266")]
	var shirt: Color = palette[int(g.get("id", 0)) % palette.size()] * Color(dim, dim, dim)
	var skin := Color("e4ba98") * Color(dim, dim, dim)
	var hair := Color("2e2826") * Color(dim, dim, dim)
	var pants := Color("2d333d") * Color(dim, dim, dim)
	if walking:
		var stride := sin(seconds * 7.5 + float(g.get("id", 0))) * 1.4
		canvas.draw_rect(Rect2(gx - 1.8 + stride * 0.5, FLOOR - 7.0, 1.4, 6.2), pants)
		canvas.draw_rect(Rect2(gx + 0.4 - stride * 0.5, FLOOR - 7.0, 1.4, 6.2), pants.darkened(0.15))
		canvas.draw_rect(Rect2(gx - 2.3, FLOOR - 15.8, 4.6, 8.8), shirt)
		canvas.draw_rect(Rect2(gx - 1.9, FLOOR - 20.2, 3.8, 4.2), skin)
		canvas.draw_rect(Rect2(gx - 2.1, FLOOR - 21.0, 4.2, 1.6), hair)
	elif slot == 2:
		# 站在书架前仰头挑书的顾客
		var reach := 0.5 + 0.5 * sin(seconds * 1.5 + gx)
		canvas.draw_rect(Rect2(gx - 1.8, FLOOR - 7.2, 1.5, 6.4), pants)
		canvas.draw_rect(Rect2(gx + 0.3, FLOOR - 7.2, 1.5, 6.4), pants.darkened(0.12))
		canvas.draw_rect(Rect2(gx - 2.2, FLOOR - 16.0, 4.4, 8.8), shirt)
		canvas.draw_rect(Rect2(gx - 1.8, FLOOR - 20.4, 3.6, 4.2), skin)
		canvas.draw_rect(Rect2(gx - 2.0, FLOOR - 21.2, 4.0, 1.6), hair)
		canvas.draw_line(Vector2(gx + 1.2, FLOOR - 14.2), Vector2(gx + 3.2, FLOOR - 16.5 - reach * 2.5), skin, 1.1)
	else:
		# 靠窗坐着边喝咖啡边看书的顾客
		var face := 1.0 if slot == 0 else -1.0
		var nod := 0.3 * sin(seconds * 1.3 + gx)
		var sx := gx - face * 5.2
		canvas.draw_rect(Rect2(sx - 2.2, FLOOR - 5.8, 4.4, 1.0), Color("5e3f28") * Color(dim, dim, dim))
		canvas.draw_rect(Rect2(sx - 0.5, FLOOR - 4.8, 1.0, 4.2), Color("2f3236") * Color(dim, dim, dim))
		canvas.draw_rect(Rect2(sx - 2.1, FLOOR - 13.4 + nod, 4.2, 7.6), shirt)
		canvas.draw_rect(Rect2(sx + face * 0.6, FLOOR - 6.2, 3.4, 2.0), pants)
		canvas.draw_rect(Rect2(sx + face * 2.6, FLOOR - 4.6, 1.4, 3.8), pants)
		canvas.draw_rect(Rect2(sx - 1.7, FLOOR - 17.6 + nod, 3.4, 4.0), skin)
		canvas.draw_rect(Rect2(sx - 1.9, FLOOR - 18.4 + nod, 3.8, 1.5), hair)
		# 桌上的白瓷咖啡杯与摊开的书
		canvas.draw_rect(Rect2(gx - 3.2, FLOOR - 9.2, 2.0, 1.7), Color("f6f2ea") * Color(dim, dim, dim))
		canvas.draw_rect(Rect2(gx + 0.4, FLOOR - 8.6, 3.6, 1.1), Color("d96a52") * Color(dim, dim, dim))

# 第二遍：法式窗格、反光玻璃、动态推拉玻璃门、条纹布艺雨棚、户外露台桌椅伞及A字灯牌
static func draw_exterior(canvas: Node2D, font: Font, clock: float, seconds: float, door_open: float = 0.0) -> void:
	var lit := lights_on(clock)
	var open := is_open(clock)
	var win_w := DOOR_X - GLASS_X

	# --- 1. 落地橱窗天光反射与法式上亮窗格 (Mullioned French Storefront) ---
	canvas.draw_rect(Rect2(GLASS_X, TOP + 16.5, win_w, FLOOR - TOP - 17.5), Color(0.78, 0.90, 0.95, 0.13 if lit else 0.22))
	# 斜向柔和玻璃高光条
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(GLASS_X + 10.0, TOP + 24.0), Vector2(GLASS_X + 16.0, TOP + 24.0),
		Vector2(GLASS_X + 6.0, FLOOR - 4.0), Vector2(GLASS_X + 1.0, FLOOR - 4.0)
	]), Color(1.0, 1.0, 1.0, 0.06))
	# 上亮横梁与竖向窗梃
	canvas.draw_rect(Rect2(GLASS_X, TOP + 25.0, X1 - 5.0 - GLASS_X, 1.1), Color("1d2422"))
	for gx in [GLASS_X, GLASS_X + 28.0, GLASS_X + 56.0, DOOR_X, DOOR_X + 16.0, X1 - 5.0]:
		canvas.draw_rect(Rect2(gx, TOP + 16.5, 1.1, FLOOR - TOP - 16.5), Color("1d2422"))
	for tx in range(int(GLASS_X + 14), int(DOOR_X), 14):
		canvas.draw_rect(Rect2(tx, TOP + 16.5, 0.7, 8.5), Color("28312e"))

	# --- 2. 可推开玻璃门（door_open 0..1 控制门扇透视缩窄与暖光外溢） ---
	var door_h := FLOOR - TOP - 26.5
	var leaf_w := lerpf(14.8, 3.6, clampf(door_open, 0.0, 1.0))
	if door_open > 0.05 and lit:
		# 门推开时洒在门口台阶上的暖色光束
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(DOOR_X + 1.0, FLOOR - 1.0), Vector2(DOOR_X + 15.5, FLOOR - 1.0),
			Vector2(DOOR_X + 19.0, FLOOR + 5.0), Vector2(DOOR_X - 1.0, FLOOR + 5.0)
		]), Color(1.0, 0.86, 0.58, 0.22 * door_open))
	# 门洞深色边框与动态门扇
	canvas.draw_rect(Rect2(DOOR_X + 1.0, TOP + 26.2, leaf_w, door_h), Color(0.20, 0.28, 0.30, 0.24))
	canvas.draw_rect(Rect2(DOOR_X + leaf_w, TOP + 26.2, 1.0, door_h), Color("262e2c"))
	var pull_x := DOOR_X + maxf(2.0, leaf_w - 2.6)
	canvas.draw_rect(Rect2(pull_x, TOP + 36.0, 1.1, 12.0), Color("d6ad60"))

	# --- 3. 西式双色条纹布艺遮阳雨棚（营业展开，打烊收拢） ---
	var aw_x0 := GLASS_X - 1.0
	var aw_x1 := DOOR_X + 17.0
	if open:
		var drop := 6.8
		var stripe_w := 6.0
		var sx := aw_x0
		var s_idx := 0
		while sx < aw_x1:
			var sw := minf(stripe_w, aw_x1 - sx)
			var col := Color("244d41") if (s_idx % 2 == 0) else Color("efe7d4")
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(sx, TOP + 16.5), Vector2(sx + sw, TOP + 16.5),
				Vector2(sx + sw + 1.2, TOP + 16.5 + drop), Vector2(sx + 1.2, TOP + 16.5 + drop)
			]), col)
			# 波浪裙边 (Scalloped valance)
			canvas.draw_rect(Rect2(sx + 1.2, TOP + 16.5 + drop, sw, 1.8), col.darkened(0.12))
			if s_idx % 2 == 0:
				canvas.draw_rect(Rect2(sx + 2.0, TOP + 18.3 + drop, sw - 1.2, 0.8), col.darkened(0.18))
			sx += stripe_w
			s_idx += 1
	else:
		canvas.draw_rect(Rect2(aw_x0, TOP + 16.5, aw_x1 - aw_x0, 2.2), Color("244d41"))

	# 石砌门阶底座
	canvas.draw_rect(Rect2(X0 - 2.0, FLOOR - 1.0, X1 - X0 + 4.0, 3.0), Color("5a5e60"))
	canvas.draw_rect(Rect2(X0 - 2.0, FLOOR - 1.0, X1 - X0 + 4.0, 1.0), Color("b8b4aa"))

	# --- 4. 门口露台小圆桌、遮阳伞与 A 字灯牌 ---
	for cx in UMBRELLAS:
		_draw_table(canvas, cx, open, seconds)
	for cx in UMBRELLAS:
		_draw_umbrella(canvas, cx, open, seconds)
	_draw_sign(canvas, font, clock)

# 兼容旧单遍调用入口
static func draw(canvas: Node2D, font: Font, clock: float, seconds: float) -> void:
	draw_interior(canvas, font, clock, seconds, [])
	draw_exterior(canvas, font, clock, seconds, door_opening(clock, []))

static func _draw_table(canvas: Node2D, cx: float, open: bool, seconds: float) -> void:
	var metal := Color("2b2e31")
	for side in [-1.0, 1.0]:
		var sx: float = cx + side * 10.0
		canvas.draw_rect(Rect2(sx - 3.0, 466.2, 6.0, 1.4), Color("9b6d45"))
		canvas.draw_rect(Rect2(sx + side * 3.0 - 0.5, 459.0, 1.0, 8.2), metal)
		canvas.draw_rect(Rect2(sx + side * 1.0 - (0.0 if side > 0 else 2.0), 459.0, 3.0, 1.0), metal)
		canvas.draw_rect(Rect2(sx - 2.5, 467.2, 1.0, 4.6), metal)
		canvas.draw_rect(Rect2(sx + 1.5, 467.2, 1.0, 4.6), metal)
	canvas.draw_rect(Rect2(cx - 6.0, 462.6, 12.0, 1.4), Color("ece8df"))
	canvas.draw_rect(Rect2(cx - 6.0, 464.0, 12.0, 0.6), Color("b9b4aa"))
	canvas.draw_rect(Rect2(cx - 0.5, 464.5, 1.0, 7.2), metal)
	canvas.draw_rect(Rect2(cx - 3.5, 471.4, 7.0, 1.0), metal)
	if open:
		canvas.draw_rect(Rect2(cx - 4.0, 460.6, 2.0, 2.0), Color("f6f2ea"))
		canvas.draw_rect(Rect2(cx - 3.6, 460.0, 1.2, 0.6), Color(0.95, 0.95, 0.95, 0.35 + 0.25 * sin(seconds * 2.0 + cx)))
		canvas.draw_rect(Rect2(cx + 1.0, 461.6, 4.0, 1.0), Color("2f5d8a") if int(cx) % 2 else Color("b8483c"))

static func _draw_umbrella(canvas: Node2D, cx: float, open: bool, seconds: float) -> void:
	var pole := Color("3a3d40")
	canvas.draw_rect(Rect2(cx - 0.5, 434.5, 1.0, 28.5), pole)
	if open:
		var sway := sin(seconds * 0.9 + cx) * 0.3
		var canopy := PackedVector2Array([Vector2(cx - 3.0 + sway, 431.5), Vector2(cx + 3.0 + sway, 431.5), Vector2(cx + 18.0, 438.5), Vector2(cx - 18.0, 438.5)])
		canvas.draw_colored_polygon(canopy, Color("ece4d3"))
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx + sway, 431.5), Vector2(cx + 3.0 + sway, 431.5), Vector2(cx + 18.0, 438.5), Vector2(cx + 6.0, 438.5)]), Color("d5cab4"))
		canvas.draw_rect(Rect2(cx - 18.0, 438.5, 36.0, 2.0), Color("244d41"))
		for k in range(6):
			canvas.draw_rect(Rect2(cx - 17.0 + k * 6.0, 440.5, 3.0, 1.0), Color("244d41"))
		canvas.draw_rect(Rect2(cx - 0.5, 430.0, 1.0, 1.5), pole)
	else:
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - 0.5, 430.5), Vector2(cx + 0.5, 430.5), Vector2(cx + 2.5, 452.5), Vector2(cx - 2.5, 452.5)]), Color("d9d0bd"))
		canvas.draw_rect(Rect2(cx - 2.5, 449.5, 5.0, 1.0), Color("244d41"))
	canvas.draw_rect(Rect2(cx - 4.0, 471.0, 8.0, 1.8), Color("44484c"))

static func _draw_sign(canvas: Node2D, font: Font, clock: float) -> void:
	var open := sign_open(clock)
	var lit := sign_lit(clock)
	var w := 14.0 * _flip_width(clock)
	var x := SIGN_X + 7.0 - w / 2.0
	canvas.draw_line(Vector2(SIGN_X + 2.0, 471.5), Vector2(SIGN_X + 5.0, 458.5), Color("2a2d30"), 1.0)
	canvas.draw_line(Vector2(SIGN_X + 12.0, 471.5), Vector2(SIGN_X + 9.0, 458.5), Color("2a2d30"), 1.0)
	var bg := Color("1f7a4d") if open else Color("9a2e27")
	if not lit: bg = Color("2e3236")
	canvas.draw_rect(Rect2(x - 0.8, 457.7, w + 1.6, 11.6), Color("1b1d20"))
	canvas.draw_rect(Rect2(x, 458.5, w, 10.0), bg)
	if w > 9.0:
		var text_col := Color("f4fbf0") if lit else Color("8a8f92")
		canvas.draw_string(font, Vector2(x + 0.6, 465.1), "营业中" if open else "打烊中", HORIZONTAL_ALIGNMENT_CENTER, w - 1.2, 4.2, text_col)
		canvas.draw_string(font, Vector2(x + 0.6, 468.1), "OPEN" if open else "CLOSED", HORIZONTAL_ALIGNMENT_CENTER, w - 1.2, 2.4, Color(text_col, 0.8))

static func draw_lights(canvas: CanvasItem, glow: Texture2D, clock: float, amount: float) -> void:
	if amount <= 0.002: return
	if lights_on(clock):
		canvas.draw_texture_rect(glow, Rect2(GLASS_X - 6.0, TOP + 10.0, X1 - GLASS_X + 10.0, FLOOR - TOP), false, Color(1.0, 0.76, 0.46, 0.30 * amount))
		canvas.draw_texture_rect(glow, Rect2(GLASS_X - 10.0, FLOOR - 6.0, X1 - GLASS_X + 18.0, 22.0), false, Color(1.0, 0.78, 0.50, 0.22 * amount))
		# 左侧黄铜壁灯暖晕
		canvas.draw_texture_rect(glow, Rect2(X0 + 4.0, TOP + 12.0, 20.0, 20.0), false, Color(1.0, 0.80, 0.48, 0.24 * amount))
	if sign_lit(clock):
		var col := Color(0.4, 1.0, 0.6) if sign_open(clock) else Color(1.0, 0.35, 0.28)
		canvas.draw_texture_rect(glow, Rect2(SIGN_X - 6.0, 456.0, 26.0, 24.0), false, Color(col, 0.30 * amount))

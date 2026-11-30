extends SceneTree

func _initialize() -> void:
	var city = load("res://scripts/city.gd").new()
	assert(city._weather_name(0) == "晴")
	assert(city._weather_name(2) == "多云")
	assert(city._weather_name(63) == "雨")
	assert(city._weather_name(95) == "雷雨")
	assert(not city._is_raining())
	city.weather = {"code": 63}
	assert(city._is_raining())
	city.weather = {"code": 2}
	assert(not city._is_raining())
	city.weather_override = 63
	assert(city._is_raining())
	city.weather_override = 75
	assert(city._is_snowing() and not city._is_raining())
	city.weather_override = 45
	assert(city._visual_weather_code() == 45)
	city.weather_override = -1
	assert(city._visual_weather_code() == 2)
	# Both vehicle cutouts retain their own source rectangles and proportions.
	assert(city.SHENZHEN_BUS.get_width() >= city.BUS_SOURCE.end.x)
	assert(city.SHENZHEN_BUS.get_height() >= city.BUS_SOURCE.end.y)
	assert(city.SU7_YELLOW.get_width() >= city.SU7_SOURCE.end.x)
	assert(city.YU7_GREEN.get_width() >= city.YU7_SOURCE.end.x)
	assert(city.SU7_SOURCE.size.x / city.SU7_SOURCE.size.y > city.YU7_SOURCE.size.x / city.YU7_SOURCE.size.y)
	var view := Vector2(1920, 1080)
	var image_size := Vector2(2172, 724)
	var fit: Rect2 = city._display_rect(view, image_size, "fit")
	assert(is_equal_approx(fit.size.x, 1920.0) and is_equal_approx(fit.size.y, 640.0))
	var fill: Rect2 = city._display_rect(view, image_size, "fill")
	assert(is_equal_approx(fill.size.x, 3240.0) and is_equal_approx(fill.size.y, 1080.0))
	var sky: Rect2 = city._display_rect(Vector2(2880, 1800), image_size, "sky")
	assert(is_equal_approx(sky.size.x, 5749.411765) and is_equal_approx(sky.size.y, 1916.470588))
	assert(is_equal_approx(sky.position.x, -1434.705882) and is_equal_approx(sky.position.y, -116.470588))
	assert(is_equal_approx(sky.end.y, 1800.0))
	# Original aspect keeps the original two entrances; compact crop moves them.
	assert(is_zero_approx(city._station_shift(Vector2(1500, 500), image_size, "sky")))
	assert(is_zero_approx(city._station_shift(view, image_size, "fit")))
	assert(is_equal_approx(city._station_shift(Vector2(2880, 1800), image_size, "sky"), 526.0))
	# Areas beside and above each sloped entrance remain visible to traffic.
	var left: PackedVector2Array = city._entrance_outline(false)
	var right: PackedVector2Array = city._entrance_outline(true)
	assert(not Geometry2D.is_point_in_polygon(Vector2(420, 500), left))
	assert(not Geometry2D.is_point_in_polygon(Vector2(400, 480), left))
	assert(Geometry2D.is_point_in_polygon(Vector2(300, 520), left))
	assert(not Geometry2D.is_point_in_polygon(Vector2(1752, 500), right))
	assert(Geometry2D.is_point_in_polygon(Vector2(1872, 520), right))
	var shifted: PackedVector2Array = city._entrance_outline(false, 400.0)
	assert(not Geometry2D.is_point_in_polygon(Vector2(820, 500), shifted))
	assert(Geometry2D.is_point_in_polygon(Vector2(700, 520), shifted))
	# The stretched fill mode was removed from the settings panel; an unknown
	# mode must fall back to the regular fill crop instead of distorting.
	assert(not city.DISPLAY_MODES.has("stretch"))
	var fallback: Rect2 = city._display_rect(view, image_size, "stretch")
	assert(fallback == city._display_rect(view, image_size, "fill"))
	assert(city._train_x(0.0, image_size.x) < 0.0)
	assert(is_equal_approx(city._train_x(19.0, image_size.x), 750.0))
	assert(is_equal_approx(city._train_x(30.0, image_size.x), 750.0))
	assert(city._train_x(50.0, image_size.x) > 750.0)
	assert(city._train_x(70.0, image_size.x) < 0.0)
	assert(is_equal_approx(city._bus_x(25.0, image_size.x, false), city._bus_x(32.0, image_size.x, false)))
	assert(city._bus_x(40.0, image_size.x, false) > city._bus_x(33.0, image_size.x, false))
	assert(city._bus_x(40.0, image_size.x, true) < city._bus_x(33.0, image_size.x, true))
	# Waterfront bus door lines up with its own shelter, not the other stop.
	assert(is_equal_approx(city._bus_x(28.0, image_size.x, false), 634.4))
	assert(is_equal_approx(city._bus_x(28.0, image_size.x, false) + 160.0 * 0.41, 700.0))
	assert(absf(city._bus_x(28.0, image_size.x, true) + 170.0 * 0.59 - 1100.0) < 0.1)
	# Buses remain at the stop while cars keep moving and use the passing lane.
	assert(is_equal_approx(city._bus_x(28.0, image_size.x, false), city._bus_x(29.0, image_size.x, false)))
	assert(city._car_x(21.0, image_size.x, false) > city._car_x(20.0, image_size.x, false))
	assert(city._car_x(67.0, image_size.x, true) < city._car_x(66.0, image_size.x, true))
	# A passing car changes lanes smoothly in either direction, and its speed varies.
	assert(city._passing_lane_amount(660.0, 750.0, false) > 0.9)
	assert(city._passing_lane_amount(1000.0, 750.0, false) == 0.0)
	assert(city._passing_lane_amount(880.0, 750.0, true) > 0.9)
	assert(city._passing_lane_amount(500.0, 750.0, true) == 0.0)
	var early_speed: float = city._car_x(11.0, image_size.x, false) - city._car_x(10.0, image_size.x, false)
	var later_speed: float = city._car_x(21.0, image_size.x, false) - city._car_x(20.0, image_size.x, false)
	assert(absf(early_speed - later_speed) > 5.0)
	assert(is_equal_approx(city._car_x(25.0, image_size.x, false), 1300.0))
	assert(is_equal_approx(city._car_x(29.0, image_size.x, false), 1300.0))
	assert(city._car_x(31.0, image_size.x, false) > 1300.0)
	assert(city._car_x(36.0, image_size.x, false) > 1300.0)
	var transit = load("res://scripts/transit.gd")
	var centers: Array[float] = transit.platform_door_centers()
	assert(centers.size() == 12)
	assert(absf(centers[5] - 1057.56) < 0.01)
	for center in centers:
		assert(is_zero_approx(transit.platform_door_opening(18.0, center)))
		assert(is_equal_approx(transit.platform_door_opening(25.0, center), 1.0))
		assert(is_zero_approx(transit.platform_door_opening(43.0, center)))
	assert(is_zero_approx(transit.platform_door_opening(25.0, 500.0)))
	assert(is_zero_approx(transit.train_doors(19.0)))
	assert(is_equal_approx(transit.train_doors(23.0), 1.0))
	assert(is_zero_approx(transit.train_doors(40.0)))
	assert(transit.bus_arrival_seconds(0.0) == 25)
	assert(transit.bus_arrival_seconds(24.1) == 1)
	assert(transit.bus_arrival_seconds(25.0) == 0)
	assert(transit.bus_arrival_seconds(32.9) == 0)
	assert(transit.bus_arrival_seconds(33.0) == 62)
	assert(transit.bus_arrival_seconds(70.0) == 25)
	assert(is_zero_approx(transit.bus_doors(25.0)))
	assert(is_equal_approx(transit.bus_doors(28.0), 1.0))
	assert(is_zero_approx(transit.bus_doors(33.0)))
	for tick in range(1000):
		var time := tick / 10.0
		if transit.train_doors(time) > 0.0:
			assert(is_equal_approx(transit.train_position(time, image_size.x), 750.0))
		if transit.bus_doors(time) > 0.0:
			assert(is_equal_approx(city._bus_x(time, image_size.x, false), city._bus_x(28.0, image_size.x, false)))
	# Live environment: real sun over Shenzhen, lights and ambient follow it.
	var Env = load("res://scripts/environment.gd")
	var nov := {"year": 2026, "month": 11, "day": 20, "weekday": 5}
	var at := func(h: int, m: int) -> Dictionary:
		var d := nov.duplicate()
		d.hour = h; d.minute = m; d.second = 0
		return d
	assert(Env.sun(at.call(12, 0)).elevation > 40.0)
	assert(Env.sun(at.call(0, 0)).elevation < -30.0)
	# November sunrise in Shenzhen is about 06:40, sunset about 17:40.
	assert(Env.sun(at.call(6, 25)).elevation < 0.0 and Env.sun(at.call(6, 55)).elevation > 0.0)
	assert(Env.sun(at.call(17, 30)).elevation > 0.0 and Env.sun(at.call(17, 55)).elevation < 0.0)
	assert(Env.sky_position(Env.sun(at.call(8, 0))).x < Env.sky_position(Env.sun(at.call(16, 0))).x)
	assert(Env.street_lights(-10.0) == 1.0 and Env.street_lights(20.0) == 0.0)
	assert(Env.window_occupancy(at.call(3, 0)) < 0.1 and Env.window_occupancy(at.call(20, 30)) > 0.7)
	assert(Env.light_show(at.call(20, 0)) == 1.0 and Env.light_show(at.call(23, 0)) == 0.0)
	var night_light: Color = Env.ambient(-20.0, 0.0, 0.0)
	var noon_light: Color = Env.ambient(50.0, 0.0, 0.0)
	assert(night_light.r < 0.4 and noon_light.g > 0.9)
	assert(Env.ambient(50.0, 1.0, 1.0).g < noon_light.g)
	var phase: float = Env.moon(at.call(0, 0)).phase
	assert(phase >= 0.0 and phase < 1.0)
	var portrait: Rect2 = city._display_rect(Vector2(1080, 1920), image_size, "fit")
	assert(is_equal_approx(portrait.size.x, 1080.0) and is_equal_approx(portrait.size.y, 360.0))
	for pan_view in [Vector2(2880, 1800), Vector2(1920, 1080), Vector2(1440, 860)]:
		var pan: Rect2 = city._display_rect(pan_view, image_size, "panorama")
		assert(is_equal_approx(pan.end.y, pan_view.y))
		var vis_left: float = -pan.position.x / (pan.size.x / image_size.x)
		var vis_right: float = (pan_view.x - pan.position.x) / (pan.size.x / image_size.x)
		assert(vis_left <= 574.0 and vis_right >= 1490.0)
	for crop_mode in ["fill", "panorama"]:
		var r_crop: Rect2 = city._display_rect(Vector2(2880, 1800), image_size, crop_mode)
		var vis_l: float = maxf(0.0, -r_crop.position.x / (r_crop.size.x / image_size.x))
		var sh: float = city._station_shift(Vector2(2880, 1800), image_size, crop_mode)
		assert(32.0 + sh >= vis_l + 8.0)
	var MetroLine = load("res://scripts/metro_line.gd")
	assert(MetroLine.line_numbers().size() == 17)
	assert(MetroLine.total_station_count() >= 370)
	MetroLine.set_choice("1号线·华强路")
	assert(MetroLine.station() == "华强路" and MetroLine.line() == "1号线" and MetroLine.toward() == "机场东" and MetroLine.next_stop() == "岗厦")
	assert(MetroLine.localize("3号线华新站") == "1号线华强路站")
	# Test purple lines (Line 5 & Line 11), terminal reversal, and dynamic livery tinting.
	MetroLine.set_choice("5号线·前海湾")
	assert(MetroLine.number() == "5" and MetroLine.station() == "前海湾" and MetroLine.colour() == Color("9950b2"))
	MetroLine.set_choice("11号线·碧头")
	assert(MetroLine.toward() == "华强南" and MetroLine.next_stop() == "松岗")
	var Art = load("res://scripts/art.gd")
	var liv_5: Texture2D = Art.metro_livery(city.METRO_BASE, city.METRO_MASK, Color("9950b2"), "5")
	var liv_1: Texture2D = Art.metro_livery(city.METRO_BASE, city.METRO_MASK, Color("00a54f"), "1")
	assert(liv_5 != liv_1)
	var img_5: Image = ((liv_5 as CanvasTexture).diffuse_texture if liv_5 is CanvasTexture else liv_5).get_image()
	var img_1: Image = ((liv_1 as CanvasTexture).diffuse_texture if liv_1 is CanvasTexture else liv_1).get_image()
	# Waist stripe row y=67 on Car 2 (x=380) must reflect the active line's colour!
	var c5 := img_5.get_pixel(380, 67)
	var c1 := img_1.get_pixel(380, 67)
	assert(c5.r > c5.g and c5.b > c5.g)
	assert(c1.g > c1.r * 1.8 and c1.g > c1.b * 1.4)
	MetroLine.set_choice("3号线·华新")
	city.clock_override = 21.0
	assert(city.now_dict().hour == 21)
	# Monotonic sub-second clock check: no +-1 s sawtooth jumps across integer second boundaries.
	city.clock_override = 8.0
	city.animation_time = 0.0
	var prev_clock: float = city.clock_seconds()
	for step_i in range(1, 250):
		city.animation_time = step_i * 0.016
		var cur_clock: float = city.clock_seconds()
		assert(cur_clock > prev_clock and cur_clock - prev_clock < 0.05)
		prev_clock = cur_clock
	city.clock_override = -1.0
	var real_c0: float = city.clock_seconds()
	city.animation_time = 0.99
	var real_c1: float = city.clock_seconds()
	city.animation_time = 1.02
	var real_c2: float = city.clock_seconds()
	assert(absf(real_c2 - real_c1) < 0.25 and absf(real_c1 - real_c0) < 0.25)
	var Park = load("res://scripts/park.gd")
	assert(Park.SHORE >= 395.0 and Park.SHORE <= 402.0)
	assert(Park.shore_y(1000.0) >= 395.0 and Park.shore_y(1000.0) <= 402.0)
	# Building encyclopedia hover test: hits landmarks & offices, skips sky pixels, yields to foreground entities.
	var Buildings = load("res://scripts/buildings.gd")
	assert(Buildings.count() >= 40)
	var sky_img: Image = city.MASKS.get_image()
	var hit_ping_an: Dictionary = Buildings.at(Vector2(1110, 180), sky_img)
	assert(not hit_ping_an.is_empty() and hit_ping_an.kind == "building")
	var pa_card: Dictionary = Buildings.describe(int(hit_ping_an.id), {"hour": 20, "minute": 0})
	assert(str(pa_card.title).contains("平安金融中心") and pa_card.rows.size() == 4)
	var hit_tencent: Dictionary = Buildings.at(Vector2(590, 260), sky_img)
	assert(not hit_tencent.is_empty() and str(Buildings.describe(int(hit_tencent.id), {"hour": 10, "minute": 0}).title).contains("腾讯"))
	# Pure sky above Ping An spire must return empty!
	assert(Buildings.at(Vector2(1110, 20), sky_img).is_empty())
	# Foreground hit-box priority over building at the same coordinates.
	city._hit_boxes = [{"kind": "plane", "id": 99, "rect": Rect2(1100, 170, 20, 20)}]
	assert(city._entity_at(Vector2(1110, 180)).kind == "plane")
	city._hit_boxes.clear()
	assert(city._entity_at(Vector2(1110, 180)).kind == "building")
	# Western street-corner bookshop café: door opens for owner/guests, patrons enter & sit inside/terrace.
	var Cafe = load("res://scripts/cafe.gd")
	assert(Cafe.door_opening(8.0 * 3600.0 + 0.9, []) > 0.4)
	assert(is_zero_approx(Cafe.door_opening(14.0 * 3600.0, [])))
	assert(Cafe.owner_inside(14.0 * 3600.0) and not Cafe.owner_inside(23.0 * 3600.0))
	var Crowd = load("res://scripts/crowd.gd")
	var cafe_crowd = Crowd.new(31)
	var seen_cafe_inside := false
	var seen_cafe_terrace := false
	for tick in range(4200):
		cafe_crowd.step(0.1, 14.5, 2172.0, [85.0], false, {"shift": 0.0, "far_x": Cafe.DOOR_X + 8.0, "cafe_open": true, "open": true}, tick * 0.1)
		if cafe_crowd.cafe_indoor_people().size() > 0: seen_cafe_inside = true
		if cafe_crowd.cafe_terrace_people().size() > 0: seen_cafe_terrace = true
	assert(seen_cafe_inside and seen_cafe_terrace)
	# Park 2x sprite sheets & Night BBQ Cart (21:00-02:00 strict window, setup choreography, zero-teleport diners & serving).
	assert(Park.BASKETBALL_SHEET.get_width() == 54 * 6 and Park.BASKETBALL_SHEET.get_height() == 72 * 3)
	assert(Park.FRISBEE_SHEET.get_width() == 54 * 6 and Park.FRISBEE_SHEET.get_height() == 72 * 2)
	assert(Park.PICNIC_SHEET.get_width() == 54 * 4 and Park.PICNIC_SHEET.get_height() == 56 * 4)
	var BBQ = load("res://scripts/bbq.gd")
	assert(not BBQ.is_active(20.95 * 3600.0) and not BBQ.is_active(12.0 * 3600.0) and not BBQ.is_active(2.1 * 3600.0))
	assert(BBQ.is_active(21.0 * 3600.0) and BBQ.is_active(23.5 * 3600.0) and BBQ.is_active(0.5 * 3600.0) and BBQ.is_active(1.98 * 3600.0))
	var st_arrive: Dictionary = BBQ.layout_state(5.0, 1826.0)
	assert(st_arrive.phase == "arrive" and bool(st_arrive.riding))
	var st_lights: Dictionary = BBQ.layout_state(20.5, 1826.0)
	assert(int(st_lights.poles) == 2 and float(st_lights.lights) > 0.5 and int(st_lights.tables) == 0)
	var st_tables: Dictionary = BBQ.layout_state(27.5, 1826.0)
	assert(int(st_tables.tables) == 2 and int(st_tables.stools) == 0)
	var st_stools: Dictionary = BBQ.layout_state(34.5, 1826.0)
	assert(int(st_stools.stools) == 2)
	var st_open: Dictionary = BBQ.layout_state(45.0, 1826.0)
	assert(st_open.phase == "open" and is_equal_approx(float(st_open.umb), 1.0) and is_equal_approx(float(st_open.coals), 1.0))
	var bbq_sim = BBQ.new(99)
	var seen_serving := false
	var seen_served_diner := false
	for tick in range(2400):
		var c_sec := 21.0 * 3600.0 + 46.0 + tick * 0.1
		bbq_sim.step(0.1, c_sec, 346.0, 1826.0, false)
		if not bbq_sim.serve_task.is_empty(): seen_serving = true
		for d in bbq_sim.diners:
			# Every single diner MUST have entered from strictly outside the visible screen [346, 1826]!
			assert(float(d.spawn_x) <= 316.0 or float(d.spawn_x) >= 1856.0)
			if bool(d.served): seen_served_diner = true
	assert(seen_serving and seen_served_diner)
	assert(not str(bbq_sim.describe_cart(22.0 * 3600.0).title).is_empty())
	assert(not str(bbq_sim.describe_boss(22.0 * 3600.0).title).is_empty())
	if not bbq_sim.diners.is_empty():
		assert(bbq_sim.describe_diner(int(bbq_sim.diners[0].id)).rows.size() == 5)
	city.settings_path = "user://smoke-display.cfg"
	city._on_display_mode_selected(1)
	var persisted := ConfigFile.new()
	assert(persisted.load(city.settings_path) == OK)
	assert(persisted.get_value("display", "mode") == "fit")
	city.display_mode = "fill"
	city._load_display_mode()
	assert(city.display_mode == "fit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(city.settings_path))
	city.free()
	print("SMOKE_TEST_PASSED")
	quit(0)

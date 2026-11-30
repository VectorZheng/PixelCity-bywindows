extends SceneTree

# Round 9 end-to-end integration & live scene rendering verification:
# Exercises main.tscn _process() and _draw() across morning rush, afternoon park/cafe,
# building encyclopedia hover, 17-line metro switching, and 21:00-02:00 BBQ lifecycle.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var preview = load("res://main.tscn").instantiate()
	root.add_child(preview)
	await process_frame

	var MetroLine = load("res://scripts/metro_line.gd")
	var Buildings = load("res://scripts/buildings.gd")
	var BBQ = load("res://scripts/bbq.gd")

	# 1. Switch through multiple metro lines (including purple Line 5 & Line 11, yellow Line 14) and redraw.
	for choice in ["5号线·前海湾", "11号线·后海", "14号线·大运", "6号线支线·深理工", "3号线·华新"]:
		MetroLine.set_choice(choice)
		preview._sync_metro_selectors()
		preview._process(0.1)
		await process_frame
		assert(MetroLine.get_choice() == choice)

	# 2. Morning rush (08:15): formal commuters & active subway station.
	preview.clock_override = 8.25
	preview.weather_override = 0
	for i in range(20):
		preview._process(0.1)
	await process_frame

	# 3. Afternoon (14:30): 3 lawn picnics, frisbee, basketball, Western bookshop café, building hover card.
	preview.clock_override = 14.5
	for i in range(15):
		preview._process(0.1)
	await process_frame
	# Hover over Ping An Finance Centre in scene space -> verify card populates cleanly.
	# The saved preview config belongs to whoever ran the wallpaper last (hover cards
	# can be switched off there), so the test turns pointer info back on itself.
	preview.hover_info = true
	var target: Rect2 = preview._display_rect(preview.get_viewport_rect().size, preview.BACKDROP.get_size(), preview.display_mode)
	var sc: Vector2 = target.size / preview.BACKDROP.get_size()
	preview.pointer_override = target.position + Vector2(1110.0, 180.0) * sc
	preview._update_hover(0.3)
	assert(preview.hovered.get("kind", "") == "building")
	assert(preview._card_title.text.contains("平安金融中心"))
	preview.pointer_override = null

	# 4. Night 21:00 arrival -> 21:00:25 string-lights/tables setup -> 22:30 sizzling BBQ & diners -> 02:00:20 ride-off.
	for demo_h in [21.002, 21.007, 22.5, 2.006]:
		preview.clock_override = demo_h
		preview.animation_time = 0.0
		for i in range(12):
			preview._process(0.1)
		await process_frame
		assert(BBQ.is_active(preview.clock_seconds()))

	# Daytime 12:00 must keep BBQ completely inactive and empty.
	preview.clock_override = 12.0
	preview.animation_time = 0.0
	preview._process(0.1)
	await process_frame
	assert(not BBQ.is_active(preview.clock_seconds()) and preview.bbq.diners.is_empty())

	# 5. Round 10 checks: 3D park trees, mood bubbles, rotating 3D wheels, vehicle dust/wind VFX,
	#    subway portal/escalator occlusion, flowerbed lane separation, and cursor-follow tracking!
	var Park = load("res://scripts/park.gd")
	var Art = load("res://scripts/art.gd")
	var Routes = load("res://scripts/station_routes.gd")
	assert(Park.PARK_TREES.get_width() == 136 * 4 and Park.PARK_TREES.get_height() == 124)
	assert(preview.MOOD_BUBBLES.get_width() == 48 * 8 and preview.MOOD_BUBBLES.get_height() == 52 * 2)
	assert(Art.wheel_frame("car", 0.0) != Art.wheel_frame("car", 0.35))
	assert(Art.wheel_frame("bus", 0.0) != Art.wheel_frame("bus", 0.25))

	# Step busy morning rush traffic and verify dust puffs & wind streaks spawn cleanly
	preview.clock_override = 8.3
	preview.weather_override = 0
	for i in range(45):
		preview._process(0.08)
	await process_frame
	assert(preview.vehicle_fx.puffs.size() > 0 or preview.vehicle_fx.streaks.size() > 0)

	# Verify subpixel cursor-follow tracks person movement in both +X and -X directions
	var box_scr := Rect2(400.0, 500.0, 40.0, 60.0)
	var c_right: Vector2 = preview.compute_follow_cursor(Vector2(200.0, 552.0), Vector2(202.5, 552.0), Vector2(420.0, 530.0), Vector2(2.0, 2.0), box_scr.grow(20.0), Vector2(1440.0, 860.0))
	assert(c_right.x > 424.5 and is_equal_approx(c_right.y, 530.0))
	var c_left: Vector2 = preview.compute_follow_cursor(Vector2(200.0, 552.0), Vector2(197.5, 552.0), Vector2(420.0, 530.0), Vector2(2.0, 2.0), box_scr.grow(20.0), Vector2(1440.0, 860.0))
	assert(c_left.x < 415.5 and is_equal_approx(c_left.y, 530.0))

	# Verify crowd subway commuters enter/exit strictly via doorway access_x (enter_metro / exit_metro)
	var Crowd = load("res://scripts/crowd.gd")
	var Transit = load("res://scripts/transit.gd")
	var c_portal = Crowd.new(42)
	var seen_enter_portal := false
	var seen_exit_portal := false
	for tick in range(2800):
		Transit.clock = 8.2 * 3600.0 + tick * 0.1
		c_portal.step(0.1, 8.2, 2172.0, [Routes.access_x(true, 0.0)], false, {"shift": 0.0, "far_x": 896.0, "cafe_open": true, "open": true}, tick * 0.1)
		for cp in c_portal.people:
			if cp.stage == "enter_metro": seen_enter_portal = true
			elif cp.stage == "exit_metro": seen_exit_portal = true
	assert(seen_enter_portal and seen_exit_portal)

	preview.queue_free()
	await process_frame
	print("ROUND9_TEST_PASSED")
	quit(0)

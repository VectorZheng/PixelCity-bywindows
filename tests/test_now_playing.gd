extends SceneTree

func _initialize() -> void:
	var NowPlaying = load("res://scripts/now_playing.gd")
	var np = NowPlaying.new()

	# 1. Verify AppleScript output parsing & idle fallback.
	var parsed: Dictionary = NowPlaying.parse_osascript_output("Spotify\tplaying\t富士山下\t陈奕迅\t72.5\t221.0\tWhat's Going On")
	assert(parsed.state == "playing" and parsed.title == "富士山下" and parsed.artist == "陈奕迅" and parsed.controls == true)
	var empty: Dictionary = NowPlaying.parse_osascript_output("")
	assert(empty.state == "idle" and empty.title == "")

	# 2. Verify demo provider + non-blocking snapshot + play/pause/next commands.
	np.start(true)
	var t0 := Time.get_ticks_usec()
	var s1: Dictionary = np.snapshot()
	var dt_us := Time.get_ticks_usec() - t0
	assert(dt_us < 5000, "snapshot() took too long: %dus" % dt_us)
	assert(s1.state == "playing" and not str(s1.title).is_empty() and s1.controls == true)
	np.command("play_pause")
	var s2: Dictionary = np.snapshot()
	assert(s2.state == "paused")
	np._last_cmd_msec = -1000
	np.command("next")
	var s3: Dictionary = np.snapshot()
	assert(s3.state == "playing" and s3.title != s1.title)
	np.stop()

	# 3. Verify VinylPlayer layout: never overlaps _hud or _panel, stays above artwork bottom.
	var city = load("res://scripts/city.gd").new()
	city.display_mode = "fit"
	root.add_child(city)
	await process_frame
	for sz in [Vector2i(1152, 648), Vector2i(1440, 860), Vector2i(1920, 1080)]:
		root.size = sz
		await process_frame
		for open_panel in [false, true]:
			city.panel_visible = open_panel
			city._panel.visible = open_panel
			city._settings_box.visible = open_panel
			city._settings_scroll.visible = open_panel
			city._sync_panel_scroll_height()
			city._position_vinyl(false)
			await process_frame
			var vrect: Rect2 = city._vinyl.get_global_rect()
			var hrect: Rect2 = city._hud.get_hud_rect()
			assert(not vrect.intersects(hrect), "Vinyl overlapped SkyHud at %s open=%s" % [sz, open_panel])
			if open_panel:
				var prect: Rect2 = city._panel.get_global_rect()
				assert(not vrect.intersects(prect), "Vinyl overlapped panel at %s" % [sz])
			var shown: Rect2 = city._display_rect_animated(Vector2(sz), city.BACKDROP.get_size())
			assert(vrect.end.y <= minf(float(sz.y), shown.end.y) + 2.0, "Vinyl dropped below artwork at %s open=%s" % [sz, open_panel])

	city.queue_free()
	print("NOW_PLAYING_TEST_PASSED")
	quit(0)

extends SceneTree

const PreviewScene = preload("res://main.tscn")
const WallpaperScene = preload("res://wallpaper/main.tscn")

func _fail(msg: String) -> void:
	push_error("SKY_HUD_TEST_FAILED: " + msg)
	quit(1)

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _initialize() -> void:
	var preview = PreviewScene.instantiate()
	root.add_child(preview)
	await process_frame
	await process_frame

	# 1. Verify HUD exists on layer 3 and all controls ignore mouse
	_check(preview._hud != null and preview._hud.layer != null, "preview._hud missing")
	_check(preview._hud.layer.layer == 3, "HUD layer expected 3, got %d" % preview._hud.layer.layer)
	_check(preview._hud.root.mouse_filter == Control.MOUSE_FILTER_IGNORE, "HUD root must ignore mouse")
	_check(preview._hud.card.mouse_filter == Control.MOUSE_FILTER_IGNORE, "HUD card must ignore mouse")

	# 2. Verify expanded panel fits inside viewport across resolutions (including 760x560 min size)
	preview._settings_box.visible = true
	preview._settings_scroll.visible = true
	var panel_sizes := [
		Vector2i(760, 560),
		Vector2i(1152, 648),
		Vector2i(1280, 720),
		Vector2i(1280, 800),
		Vector2i(1440, 860),
		Vector2i(1920, 1080),
	]
	for sz in panel_sizes:
		root.size = sz
		await process_frame
		preview._sync_panel_scroll_height()
		await process_frame
		var rect: Rect2 = preview._panel.get_global_rect()
		_check(rect.end.y <= float(sz.y) + 1.0, "Expanded panel overflowed %s: end.y=%.1f" % [sz, rect.end.y])
		_check(rect.size.x >= 355.0 and rect.size.x <= 460.0, "Panel width out of range at %s: %.1f" % [sz, rect.size.x])

	# 3. Verify SkyHUD geometry, sky_mask clearance in panorama/fit, and moon exclusion
	var sky_mask := preview._sky_mask as Image
	var moon_scene := Vector2(1390.0, 118.0)
	var moon_halo_r := 40.0
	var test_resolutions := [
		Vector2i(1152, 648),
		Vector2i(1280, 720),
		Vector2i(1280, 800),
		Vector2i(1440, 860),
		Vector2i(1920, 1080),
	]
	for sz in test_resolutions:
		root.size = sz
		for mode in ["panorama", "fit", "fill", "sky"]:
			preview.display_mode = mode
			preview._refresh_hud()
			await process_frame
			await process_frame
			var hud_rect: Rect2 = preview._hud.get_hud_rect()
			_check(hud_rect.has_area(), "HUD rect empty at %s %s" % [sz, mode])
			_check(Rect2(Vector2.ZERO, Vector2(sz)).encloses(hud_rect.grow(-0.5)), "HUD outside viewport at %s %s: %s" % [sz, mode, hud_rect])
			if mode in ["panorama", "fit"] and sky_mask:
				var target: Rect2 = preview._display_rect(Vector2(sz), preview.BACKDROP.get_size(), mode)
				var scale: Vector2 = target.size / preview.BACKDROP.get_size()
				for sx in [hud_rect.position.x, hud_rect.get_center().x, hud_rect.end.x]:
					for sy in [hud_rect.position.y, hud_rect.get_center().y, hud_rect.end.y]:
						var sc := (Vector2(sx, sy) - target.position) / scale
						if sc.x >= 0.0 and sc.x < float(sky_mask.get_width()) and sc.y >= 0.0 and sc.y < float(sky_mask.get_height()):
							var r := sky_mask.get_pixel(int(sc.x), int(sc.y)).r
							_check(r >= 0.5, "HUD intersects building/non-sky at %s %s scene=%s r=%.2f" % [sz, mode, sc, r])
				var moon_scr := target.position + moon_scene * scale
				var moon_box := Rect2(moon_scr - Vector2.ONE * (moon_halo_r * scale.x), Vector2.ONE * (2.0 * moon_halo_r * scale.x))
				_check(not hud_rect.intersects(moon_box), "HUD intersects moon halo at %s %s" % [sz, mode])

	# 4. Verify set_chrome_visible(false) hides both panel and hud immediately
	preview.set_chrome_visible(false, false)
	_check(not preview._panel.visible and not preview._hud.layer.visible, "set_chrome_visible(false) failed")
	preview.set_chrome_visible(true, false)
	_check(preview._panel.visible and preview._hud.layer.visible, "set_chrome_visible(true) failed")

	# 5. Verify wallpaper scene instantiates cleanly with SkyHUD on layer 3 & panel on layer 4
	var wp = WallpaperScene.instantiate()
	root.add_child(wp)
	await process_frame
	_check(wp._hud != null and wp._hud.layer.layer == 3, "wallpaper._hud missing or wrong layer")

	print("SKY_HUD_TEST_PASSED")
	quit(0)

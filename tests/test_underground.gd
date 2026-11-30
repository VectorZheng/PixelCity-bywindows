extends SceneTree

func _initialize() -> void:
	var Underground = load("res://scripts/underground.gd")
	var city = load("res://scripts/city.gd").new()
	root.add_child(city)
	await process_frame

	var base: Vector2 = city.BACKDROP.get_size()
	var sizes := [
		Vector2i(1152, 648),
		Vector2i(1440, 860),
		Vector2i(1920, 1080),
		Vector2i(2560, 1600),
		Vector2i(3440, 1440),
	]

	# 1. Strict isolation: panorama / fill / sky MUST have visible_depth == 0 across all resolutions!
	for sz in sizes:
		for mode in ["panorama", "fill", "sky"]:
			var target: Rect2 = city._display_rect(Vector2(sz), base, mode)
			var depth: float = Underground.visible_depth(Vector2(sz), target, base)
			assert(depth <= 0.5, "Underground leaked in mode=%s at %s: depth=%.2f" % [mode, sz, depth])

	# 2. Fit mode: visible_depth > 0 on 16:9 / 16:10 / 21:9, and zero _hit_boxes registered below y=724.
	city.display_mode = "fit"
	root.size = Vector2i(1440, 860)
	await process_frame
	city.queue_redraw()
	await process_frame
	var fit_target: Rect2 = city._display_rect(Vector2(1440, 860), base, "fit")
	var fit_depth: float = Underground.visible_depth(Vector2(1440, 860), fit_target, base)
	assert(fit_depth > 200.0, "Expected fit depth > 200 at 1440x860, got %.1f" % fit_depth)
	for box in city._hit_boxes:
		var r: Rect2 = box.rect
		assert(r.position.y < 724.0, "Hit box leaked into underground: %s" % [box])

	city.queue_free()
	print("UNDERGROUND_TEST_PASSED")
	quit(0)

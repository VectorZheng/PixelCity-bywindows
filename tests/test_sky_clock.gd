extends SceneTree

func _initialize() -> void:
	var SkyClock = load("res://scripts/sky_clock.gd")

	# 1. Bitmask encoding: gap columns always off, colon toggles at (12, 2) and (12, 4).
	var on_bits: Dictionary = SkyClock.encode(12, 34, true)
	var off_bits: Dictionary = SkyClock.encode(12, 34, false)
	for r in range(7):
		for gap_c in [5, 11, 13, 19]:
			assert(not SkyClock.cell_lit(on_bits.rows_a, on_bits.rows_b, gap_c, r))
	assert(SkyClock.cell_lit(on_bits.rows_a, on_bits.rows_b, 12, 2))
	assert(SkyClock.cell_lit(on_bits.rows_a, on_bits.rows_b, 12, 4))
	assert(not SkyClock.cell_lit(off_bits.rows_a, off_bits.rows_b, 12, 2))
	assert(not SkyClock.cell_lit(off_bits.rows_a, off_bits.rows_b, 12, 4))
	# All digits 0..9 produce non-empty bitmasks.
	for d in range(10):
		var b: Dictionary = SkyClock.encode(d * 10 + d, d * 10 + d, false)
		var lit_count := 0
		for r in range(7):
			for c in range(25):
				if SkyClock.cell_lit(b.rows_a, b.rows_b, c, r):
					lit_count += 1
		assert(lit_count > 0, "Digit %d produced empty bitmask" % d)

	# 2. Layout: Monolith & Sign always horizontally centered across all display modes.
	var base := Vector2(2172.0, 724.0)
	var wide_view := Vector2(1920.0, 1080.0)
	var wide_target := Rect2(Vector2(-350.0, 200.0), Vector2(2620.0, 880.0))
	var expected_cx := (wide_view.x * 0.5 - wide_target.position.x) / (wide_target.size.x / base.x)
	var m_lay: Dictionary = SkyClock.layout("monolith", wide_view, wide_target, base)
	assert(m_lay.on == 1.0 and m_lay.pitch == 28.0)
	assert(absf((m_lay.anchor.x + 25.0 * 28.0 * 0.5) - expected_cx) <= 1.0)
	assert(m_lay.anchor.y == 22.0)
	assert(not bool(m_lay.hud_hide_clock))

	var s_lay: Dictionary = SkyClock.layout("sign", wide_view, wide_target, base)
	assert(s_lay.on == 1.0 and s_lay.pitch == 7.0)
	assert(absf((s_lay.anchor.x + 25.0 * 7.0 * 0.5) - expected_cx) <= 1.0)
	assert(s_lay.anchor.y == 0.0)
	assert(bool(s_lay.hud_hide_clock))

	var tiny_view := Vector2(120.0, 800.0)
	var tiny_target := Rect2(Vector2(-1000.0, 0.0), Vector2(2172.0, 800.0))
	var s_fallback: Dictionary = SkyClock.layout("sign", tiny_view, tiny_target, base)
	assert(s_fallback.on == 0.0 and not bool(s_fallback.hud_hide_clock))

	var off_lay: Dictionary = SkyClock.layout("off", wide_view, wide_target, base)
	assert(off_lay.on == 0.0 and not bool(off_lay.hud_hide_clock))

	# 3. City + SkyHud + shader uniform integration.
	var city = load("res://scripts/city.gd").new()
	city.display_mode = "panorama"
	city.clock_override = 12.5
	root.size = Vector2i(1920, 1080)
	root.add_child(city)
	await process_frame

	city.set_sky_clock_mode("monolith")
	city._update_environment()
	var bmat: ShaderMaterial = city._layer_material(city._backdrop)
	assert(is_equal_approx(float(bmat.get_shader_parameter(&"clock_on")), 1.0))
	assert(is_equal_approx(float(bmat.get_shader_parameter(&"clock_pitch")), 28.0))
	assert(city._hud.clock_rtl.visible == true)

	city.set_sky_clock_mode("sign")
	city._update_environment()
	assert(is_equal_approx(float(bmat.get_shader_parameter(&"clock_on")), 1.0))
	assert(is_equal_approx(float(bmat.get_shader_parameter(&"clock_pitch")), 7.0))
	assert(city._hud.clock_rtl.visible == false)

	city.set_sky_clock_mode("off")
	city._update_environment()
	assert(is_equal_approx(float(bmat.get_shader_parameter(&"clock_on")), 0.0))
	assert(city._hud.clock_rtl.visible == true)

	city.queue_free()
	print("SKY_CLOCK_TEST_PASSED")
	quit(0)

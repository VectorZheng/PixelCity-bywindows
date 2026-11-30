extends RefCounted

# Reusable pose overlays shared with the city renderer (city.gd). Everything is
# drawn in scene pixels with the same hand-made rectangle look as the rest of
# the street, so the overlays sit cleanly on top of the existing people sprites.

# Small wall-clock used only for the idle arm sway: the umbrella signature has
# no time argument, so a cheap ambient clock (plus the id phase) keeps the pose
# alive without touching the simulation. The mood pose is fully driven by t.
static func _sway_clock() -> float:
	return float(Time.get_ticks_msec()) * 0.001

# Pixel-art umbrella with the arm that holds it. pos is the canopy anchor used
# by the old city.gd helper: canopy top, shaft hanging 16 px down to the hand.
# openness 0..1 opens the canopy (0 = folded umbrella carried at the side).
static func draw_umbrella(canvas: Node2D, pos: Vector2, scale: float, id: int, openness: float) -> void:
	var colors := [Color("c86572"), Color("59879a"), Color("cf9a55"), Color("5f8f6a")]
	var base: Color = colors[(id / 2) % colors.size()]
	var edge := Color("493843")
	var w := lerpf(0.12, 1.0, openness)
	var drop := (1.0 - openness) * 10.0
	var rows := [[-8, 2], [-7, 6], [-6, 9], [-5, 11], [-4, 13], [-3, 14], [-2, 15], [-1, 15], [0, 15]]
	for row in rows:
		var hw: float = float(row[1]) * w
		var y: float = float(row[0]) + drop
		canvas.draw_rect(Rect2(pos + Vector2(-hw, y) * scale, Vector2(hw * 2.0, 1.0) * scale), base)
		canvas.draw_rect(Rect2(pos + Vector2(-hw, y) * scale, Vector2(1.0, 1.0) * scale), edge)
		canvas.draw_rect(Rect2(pos + Vector2(hw - 1.0, y) * scale, Vector2(1.0, 1.0) * scale), edge)
	# Highlight on the upper left of the dome, darker panels between the ribs.
	canvas.draw_rect(Rect2(pos + Vector2(-8.0 * w, -6.0 + drop) * scale, Vector2(5.0 * w, 1.0) * scale), base.lightened(0.3))
	canvas.draw_rect(Rect2(pos + Vector2(-11.0 * w, -4.0 + drop) * scale, Vector2(3.0 * w, 1.0) * scale), base.lightened(0.2))
	for rib in [-5.0, 5.0]:
		canvas.draw_rect(Rect2(pos + Vector2(rib * w, -4.0 + drop) * scale, Vector2(1.0, 5.0) * scale), base.darkened(0.3))
	# Scalloped rim: dark points between the rib tips.
	for x in [-15.0, -10.0, -5.0, 0.0, 5.0, 10.0, 14.0]:
		canvas.draw_rect(Rect2(pos + Vector2(x * w, 1.0 + drop) * scale, Vector2(maxf(1.0, 2.0 * w), 1.0) * scale), edge)
	canvas.draw_rect(Rect2(pos + Vector2(-0.5, -9.0 + drop) * scale, Vector2(1.0, 1.0) * scale), base.lightened(0.45))
	# The raised arm: shoulder -> elbow -> hand gripping the shaft. It sways a
	# little with the walk cycle and the wind (id keeps people out of sync).
	var sway := sin(_sway_clock() * 2.6 + float(id) * 1.7) * 0.6
	var skin := Color("d8a18c")
	var sleeve := Color("39424f")
	var shoulder := pos + Vector2(-4.4, 8.6 + sway * 0.35) * scale
	var elbow := pos + Vector2(-2.1 + sway * 0.45, 12.4 + sway * 0.2) * scale
	var hand := pos + Vector2(0.9, 15.6 + sway * 0.55) * scale
	var arm_width := maxf(1.0, 1.35 * scale)
	canvas.draw_line(shoulder, elbow, sleeve, arm_width)
	canvas.draw_line(elbow, hand, skin, arm_width)
	# Shaft and crook after the arm, so the hand visibly wraps the pole.
	canvas.draw_rect(Rect2(pos + Vector2(-0.5, 1.0) * scale, Vector2(1.0, 16.0) * scale), edge)
	canvas.draw_rect(Rect2(pos + Vector2(0.5, 16.0) * scale, Vector2(2.0, 1.0) * scale), edge)
	canvas.draw_rect(Rect2(pos + Vector2(2.5, 14.5) * scale, Vector2(1.0, 2.0) * scale), edge)
	canvas.draw_rect(Rect2(hand - Vector2(0.6, 0.6) * scale, Vector2(1.6, 1.6) * scale), skin)

# Dejected "just missed the bus" overlay. pos is the person's foot anchor (same
# anchor as the sprite), t is a 0..1 loop phase; id spreads everyone's rhythm.
static func draw_missed_mood(canvas: Node2D, pos: Vector2, scale: float, id: int, t: float) -> void:
	var phase := fposmod(t + float(id) * 0.137, 1.0)
	var skin := Color("d8a18c")
	var sleeve := Color("39424f")
	var dark := Color("2b323c")
	var line_w := maxf(1.0, 1.3 * scale)
	# Slumped shoulders: a short dark line across the neck reads as the droop.
	canvas.draw_rect(Rect2(pos + Vector2(-3.5, -25.5) * scale, Vector2(7.0, 1.0) * scale), Color(dark, 0.55))
	# Right hand scratching the back of the head, in a small circular motion.
	var scratch := sin(phase * TAU) * 0.9
	var neck := pos + Vector2(3.6, -24.0) * scale
	var scratch_elbow := pos + Vector2(7.4 + scratch * 0.5, -27.0) * scale
	var head_hand := pos + Vector2(2.6 + scratch, -32.4) * scale
	canvas.draw_line(neck, scratch_elbow, sleeve, line_w)
	canvas.draw_line(scratch_elbow, head_hand, skin, line_w)
	canvas.draw_rect(Rect2(head_hand - Vector2(0.6, 0.6) * scale, Vector2(1.8, 1.5) * scale), skin)
	# Left arm akimbo: hand on the hip, the classic exasperated sigh pose.
	var shoulder := pos + Vector2(-4.2, -24.6) * scale
	var hip := pos + Vector2(-2.6, -15.6) * scale
	var hip_elbow := pos + Vector2(-7.6 - absf(scratch) * 0.4, -19.4) * scale
	canvas.draw_line(shoulder, hip_elbow, sleeve, line_w)
	canvas.draw_line(hip_elbow, hip, sleeve, line_w)
	canvas.draw_rect(Rect2(hip - Vector2(0.7, 0.4) * scale, Vector2(1.8, 1.4) * scale), skin)
	# Two sigh puffs drifting up from the lowered head.
	for k in range(2):
		var u := fposmod(phase + float(k) * 0.5, 1.0)
		var puff := pos + Vector2(1.6 + u * 3.4, -29.0 - u * 6.0) * scale
		var puff_alpha := (1.0 - u) * 0.55
		var puff_size := maxf(1.0, 1.6 * scale)
		canvas.draw_rect(Rect2(puff, Vector2(puff_size, puff_size)), Color(0.82, 0.87, 0.9, puff_alpha))
	# Nervous shuffle: alternating dust ticks at the feet, so the standing pose
	# still reads as "pacing in place" without moving the real sprite.
	for k in range(2):
		var side := -1.0 if k == 0 else 1.0
		var lift := sin(fposmod(phase + float(k) * 0.5, 1.0) * TAU)
		var dust := pos + Vector2(side * (4.2 + lift * 1.1), -0.8) * scale
		canvas.draw_rect(Rect2(dust, Vector2(2.6, 1.0) * scale), Color(0.78, 0.74, 0.68, 0.22 + 0.12 * absf(lift)))


# Waiting-passenger idle prop overlay ("phone" or "book").
# Coordinates are pixel-snapped and animated in discrete 2-frame / 3-frame steps
# so the props stay crisp at 1:1 pixel density without subpixel shimmer.
# Returns the phone screen world position when the screen is lit (for _phone_glows),
# or Vector2.ZERO otherwise.
static func draw_waiting_prop(canvas: Node2D, foot_pos: Vector2, scale: float, id: int, mode: String, t: float, look_up: bool = false, facing: int = 1) -> Vector2:
	if look_up:
		return Vector2.ZERO
	var ph := fposmod(t * 0.05 + float(id) * 0.37, 1.0)
	if ph >= 0.68:
		return Vector2.ZERO
	var glancing := ph >= 0.56
	var dir := 1.0 if facing >= 0 else -1.0
	var breath := 1.0 if (int(floorf(t * 1.25 + float(id) * 0.7)) % 2 == 1) else 0.0
	var drop := 2.0 if glancing else 0.0
	var base := Vector2(floorf(foot_pos.x), floorf(foot_pos.y))
	var skin := Color("d8a18c")
	var sleeve := Color("39424f")
	var line_w := maxf(1.0, 1.35 * scale)

	if mode == "book":
		var shoulder := base + Vector2(floorf(dir * 2.0 * scale), floorf((-23.0 + breath) * scale))
		var hand := base + Vector2(floorf(dir * 5.0 * scale), floorf((-18.0 + breath + drop) * scale))
		canvas.draw_line(shoulder, hand, sleeve, line_w)
		var bx := floorf(hand.x - 3.0 * scale)
		var by := floorf(hand.y - 2.0 * scale)
		var bw := 6.0 * scale
		var bh := 3.5 * scale
		# Dark book cover outline + left/right cream pages + center spine.
		canvas.draw_rect(Rect2(bx - 0.6 * scale, by - 0.5 * scale, bw + 1.2 * scale, bh + 1.0 * scale), Color("3a302b"))
		canvas.draw_rect(Rect2(bx, by, 2.5 * scale, bh), Color("ebe4d1"))
		canvas.draw_rect(Rect2(bx + 3.5 * scale, by, 2.5 * scale, bh), Color("dcd4be"))
		canvas.draw_rect(Rect2(bx + 2.5 * scale, by, 1.0 * scale, bh), Color("5a493e"))
		canvas.draw_rect(Rect2(bx + 0.5 * scale, by + 1.0 * scale, 1.5 * scale, 0.6 * scale), Color("8a8275"))
		canvas.draw_rect(Rect2(bx + 4.0 * scale, by + 1.0 * scale, 1.5 * scale, 0.6 * scale), Color("8a8275"))
		# 3-frame page turn every 1.6s (0.12s per frame).
		if not glancing:
			var page_t := fposmod(t + float(id) * 0.61, 1.6)
			if page_t < 0.36:
				var pf := int(page_t / 0.12)
				var px := bx + (4.2 if pf == 0 else (2.4 if pf == 1 else 0.8)) * scale
				var py := by - (0.6 if pf == 1 else 0.2) * scale
				canvas.draw_rect(Rect2(px, py, 1.4 * scale, 2.6 * scale), Color("f7f2e4"))
		canvas.draw_rect(Rect2(hand - Vector2(0.8, 0.5) * scale, Vector2(1.5, 1.2) * scale), skin)
		return Vector2.ZERO

	# Default: phone
	var p_shoulder := base + Vector2(floorf(dir * 2.0 * scale), floorf((-23.0 + breath) * scale))
	var p_hand := base + Vector2(floorf(dir * 5.6 * scale), floorf((-19.0 + breath + drop) * scale))
	canvas.draw_line(p_shoulder, p_hand, sleeve, line_w)
	canvas.draw_rect(Rect2(p_hand - Vector2(0.7, 0.6) * scale, Vector2(1.4, 1.4) * scale), skin)
	var px := floorf(p_hand.x + (0.2 if dir > 0.0 else -2.6) * scale)
	var py := floorf(p_hand.y - 2.6 * scale)
	var pw := 2.4 * scale
	var ph_h := 3.6 * scale
	canvas.draw_rect(Rect2(px, py, pw, ph_h), Color("222a34"))
	if glancing:
		return Vector2.ZERO
	var glow := 0.55 + 0.25 * sin(t * 2.4 + float(id))
	var sx := px + (0.4 if dir > 0.0 else 1.1) * scale
	canvas.draw_rect(Rect2(sx, py + 0.5 * scale, 0.9 * scale, 2.4 * scale), Color(0.62, 0.86, 1.0, glow))
	return Vector2(sx + 0.45 * scale, py + 1.6 * scale)

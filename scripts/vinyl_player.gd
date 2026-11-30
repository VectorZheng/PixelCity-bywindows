extends Control
class_name VinylPlayer

# Pixel-art vinyl turntable widget showing currently playing system media.
# Drawn on integer pixel coordinates with a static 64px vinyl disc + 12-step
# rotating center label & sheen, articulated tonearm (play / pause-hover / stop),
# smooth title marquee, hover playback controls, and compact mini-bar fallback.

signal control_pressed(kind: String)

const AMBER := Color(1.0, 0.79, 0.63, 0.96)
const TEXT_LIGHT := Color(0.97, 0.96, 0.94, 0.98)
const TEXT_DIM := Color(0.72, 0.76, 0.84, 0.90)
const BG_FILL := Color(0.035, 0.055, 0.10, 0.80)
const BORDER_COL := Color(1.0, 0.80, 0.62, 0.22)

const BASE_W := 236.0
const BASE_H := 92.0
const EXPANDED_H := 120.0
const MINI_H := 30.0

var ui_font: Font
var mono_font: SystemFont
var mini_mode := false

var _snap: Dictionary = {"state": "idle", "title": "", "artist": "", "album": "", "source": "", "position": 0.0, "duration": 0.0, "controls": false}
var _hovered := false
var _hover_btn := -1
var _spin_phase := 0.0
var _arm_angle := -0.32   # rad: -0.32 parked, +0.24 playing
var _arm_lift := 0.0      # px lift when paused
var _marquee_x := 0.0
var _idle_breath := 0.0
var _redraw_accum := 0.0
var _scale_factor := 1.0
var _btn_rects: Array[Rect2] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["SF Mono", "Menlo", "Consolas", "PingFang SC"])
	mono_font.allow_system_fallback = true
	mouse_entered.connect(func() -> void:
		_hovered = true
		_update_size()
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hovered = false
		_hover_btn = -1
		_update_size()
		queue_redraw())


func set_ui_scale(s: float) -> void:
	var next := clampf(s, 0.85, 1.8)
	if not is_equal_approx(next, _scale_factor):
		_scale_factor = next
		_update_size()
		queue_redraw()


func set_mini_mode(flag: bool) -> void:
	if mini_mode != flag:
		mini_mode = flag
		_update_size()
		queue_redraw()


func update_snapshot(snap: Dictionary) -> void:
	var changed := str(snap.get("title", "")) != str(_snap.get("title", "")) or str(snap.get("state", "")) != str(_snap.get("state", ""))
	_snap = snap
	if changed:
		_marquee_x = 0.0
		_update_size()
		queue_redraw()


func _update_size() -> void:
	var show_ctrl := _hovered and not mini_mode and bool(_snap.get("controls", false))
	var h := MINI_H if mini_mode else (EXPANDED_H if show_ctrl else BASE_H)
	size = Vector2(roundf(BASE_W * _scale_factor), roundf(h * _scale_factor))
	custom_minimum_size = size


func _process(delta: float) -> void:
	if not visible:
		return
	var st := str(_snap.get("state", "idle"))
	var target_angle := 0.24 if st == "playing" else (0.16 if st == "paused" else -0.32)
	var target_lift := 3.0 if st == "paused" else 0.0
	var arm_moving := absf(_arm_angle - target_angle) > 0.005 or absf(_arm_lift - target_lift) > 0.05
	_arm_angle = lerpf(_arm_angle, target_angle, clampf(delta * 8.0, 0.0, 1.0))
	_arm_lift = lerpf(_arm_lift, target_lift, clampf(delta * 10.0, 0.0, 1.0))
	if st == "playing":
		_spin_phase = fposmod(_spin_phase + delta * 6.7, 12.0)
		_marquee_x += delta * 22.0
		if float(_snap.get("duration", 0.0)) > 0.0:
			_snap["position"] = minf(float(_snap.get("duration", 0.0)), float(_snap.get("position", 0.0)) + delta)
	else:
		_idle_breath += delta
	# Throttle redraws to 15 Hz steady-state, 60 Hz when hovered or tonearm moving.
	_redraw_accum += delta
	var interval := 0.016 if (_hovered or arm_moving) else 0.066
	if _redraw_accum >= interval:
		_redraw_accum = 0.0
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var prev := _hover_btn
		_hover_btn = -1
		for i in range(_btn_rects.size()):
			if _btn_rects[i].has_point(event.position):
				_hover_btn = i
				break
		if prev != _hover_btn:
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for i in range(_btn_rects.size()):
			if _btn_rects[i].has_point(event.position):
				var kind: String = ["prev", "play_pause", "next"][i]
				control_pressed.emit(kind)
				accept_event()
				return


static func _label_colors(seed_str: String) -> Array[Color]:
	var h := seed_str.hash()
	var palettes := [
		[Color("d96b43"), Color("f4c97a"), Color("2c3645")],
		[Color("3d8b85"), Color("a8e0d0"), Color("23323b")],
		[Color("b84a68"), Color("f2b5c4"), Color("2d2434")],
		[Color("4b6cb7"), Color("9fc5f8"), Color("1e2a40")],
		[Color("c48a34"), Color("f5dfa2"), Color("33281d")],
	]
	var pick: Array = palettes[posmod(h, palettes.size())]
	return [pick[0], pick[1], pick[2]]


static func _fmt_time(sec: float) -> String:
	var total := maxi(0, int(sec))
	return "%02d:%02d" % [total / 60, total % 60]


func _draw() -> void:
	var s := _scale_factor
	var st := str(_snap.get("state", "idle"))
	var alpha := 1.0 if st != "idle" else (0.72 + 0.14 * sin(_idle_breath * 1.05))
	var bg := Color(BG_FILL.r, BG_FILL.g, BG_FILL.b, BG_FILL.a * alpha)
	var border := Color(BORDER_COL.r, BORDER_COL.g, BORDER_COL.b, (0.42 if _hovered else BORDER_COL.a) * alpha)
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	draw_rect(Rect2(Vector2.ZERO, size), border, false, maxf(1.0, 1.0 * s))
	_btn_rects.clear()

	if mini_mode:
		_draw_mini(s, st, alpha)
		return

	# Left 64px pixel vinyl disc (static body, 12-step rotating label + highlight sheen).
	var disc_r := floorf(30.0 * s)
	var cx := floorf(42.0 * s)
	var cy := floorf(46.0 * s)
	var center := Vector2(cx, cy)
	draw_circle(center, disc_r + 1.0, Color(0.02, 0.03, 0.05, 0.85 * alpha))
	draw_circle(center, disc_r, Color(0.11, 0.13, 0.16, alpha))
	for rr in [0.82, 0.65, 0.48]:
		draw_arc(center, disc_r * rr, 0.0, TAU, 24, Color(0.19, 0.22, 0.27, 0.65 * alpha), maxf(1.0, 1.0 * s))
	# Rotating 2px sheen wedge (12 discrete integer steps per revolution).
	var step_idx := int(floorf(_spin_phase)) % 12
	var sheen_a := float(step_idx) * (TAU / 12.0)
	var p1 := center + Vector2(cos(sheen_a), sin(sheen_a)) * (disc_r * 0.44)
	var p2 := center + Vector2(cos(sheen_a), sin(sheen_a)) * (disc_r * 0.90)
	draw_line(p1, p2, Color(0.88, 0.92, 0.98, 0.24 * alpha), maxf(1.5, 2.0 * s))
	# Deterministic 3-color pixel label from artist+album.
	var lcols := _label_colors(str(_snap.get("artist", "")) + str(_snap.get("album", "")))
	var lr := floorf(11.0 * s)
	draw_circle(center, lr, Color(lcols[0], alpha))
	var dot_pt := center + Vector2(cos(sheen_a + 1.0), sin(sheen_a + 1.0)) * (lr * 0.55)
	draw_circle(dot_pt, maxf(1.5, 2.2 * s), Color(lcols[1], alpha))
	draw_circle(center, maxf(2.0, 2.6 * s), Color(0.06, 0.08, 0.11, alpha))

	# Articulated tonearm at top-right of the vinyl disc.
	var pivot := Vector2(floorf(72.0 * s), floorf(16.0 * s))
	var arm_len := 36.0 * s
	var arm_ang := PI * 0.5 + _arm_angle
	var tip := pivot + Vector2(cos(arm_ang), sin(arm_ang)) * arm_len - Vector2(0.0, _arm_lift * s)
	draw_circle(pivot, maxf(2.5, 3.4 * s), Color(0.68, 0.72, 0.78, alpha))
	draw_line(pivot, tip, Color(0.84, 0.87, 0.92, alpha), maxf(1.5, 1.8 * s))
	draw_rect(Rect2(tip - Vector2(2.0, 1.5) * s, Vector2(4.0, 3.0) * s), Color(AMBER, alpha))

	# Right metadata column.
	var tx := floorf(84.0 * s)
	var tw := size.x - tx - floorf(10.0 * s)
	var f_ui := ui_font if ui_font else mono_font
	var dot_col := Color("4ae8a8") if st == "playing" else (AMBER if st == "paused" else Color("687382"))
	draw_circle(Vector2(tx + 3.0 * s, 21.0 * s), maxf(2.0, 2.4 * s), Color(dot_col, alpha))
	var src_txt := str(_snap.get("source", "")) if st != "idle" else "唱片机 · 待机"
	draw_string(mono_font, Vector2(tx + 10.0 * s, 24.5 * s), src_txt, HORIZONTAL_ALIGNMENT_LEFT, tw - 10.0 * s, roundi(11.0 * s), Color(TEXT_DIM, alpha))

	var title_txt := str(_snap.get("title", "")) if st != "idle" else "——"
	var title_sz := roundi(15.0 * s)
	var title_w := f_ui.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x
	if title_w > tw and st == "playing":
		var cycle := title_w + 24.0 * s
		var off := fposmod(_marquee_x * s, cycle)
		draw_string(f_ui, Vector2(tx - off, 45.0 * s), title_txt, HORIZONTAL_ALIGNMENT_LEFT, tw + off, title_sz, Color(TEXT_LIGHT, alpha))
		if tx - off + cycle < tx + tw:
			draw_string(f_ui, Vector2(tx - off + cycle, 45.0 * s), title_txt, HORIZONTAL_ALIGNMENT_LEFT, tw, title_sz, Color(TEXT_LIGHT, alpha))
	else:
		draw_string(f_ui, Vector2(tx, 45.0 * s), title_txt, HORIZONTAL_ALIGNMENT_LEFT, tw, title_sz, Color(TEXT_LIGHT, alpha))

	var artist_txt := str(_snap.get("artist", "")) if st != "idle" else "未检测到本机播放"
	draw_string(f_ui, Vector2(tx, 63.0 * s), artist_txt, HORIZONTAL_ALIGNMENT_LEFT, tw, roundi(12.0 * s), Color(AMBER if st != "idle" else TEXT_DIM, alpha))

	# Progress bar + elapsed/duration timestamps.
	var bar_y := floorf(73.0 * s)
	var bar_h := maxf(2.0, 2.5 * s)
	var dur := float(_snap.get("duration", 0.0))
	var pos := float(_snap.get("position", 0.0))
	var prog := clampf(pos / dur, 0.0, 1.0) if dur > 0.1 else 0.0
	draw_rect(Rect2(tx, bar_y, tw, bar_h), Color(1.0, 1.0, 1.0, 0.14 * alpha))
	if prog > 0.005:
		draw_rect(Rect2(tx, bar_y, tw * prog, bar_h), Color(AMBER, alpha))
	if dur > 0.1:
		var time_str := "%s / %s" % [_fmt_time(pos), _fmt_time(dur)]
		draw_string(mono_font, Vector2(tx, 87.0 * s), time_str, HORIZONTAL_ALIGNMENT_LEFT, tw, roundi(10.0 * s), Color(TEXT_DIM, alpha))

	# Hover playback controls (only when provider supports controls).
	if _hovered and bool(_snap.get("controls", false)):
		var labels := ["⏮", "⏸" if st == "playing" else "▶", "⏭"]
		var bw := floorf(34.0 * s)
		var bh := floorf(21.0 * s)
		var gap := floorf(8.0 * s)
		var bx0 := floorf((size.x - (bw * 3.0 + gap * 2.0)) * 0.5)
		var by0 := floorf(94.0 * s)
		for i in range(3):
			var br := Rect2(bx0 + float(i) * (bw + gap), by0, bw, bh)
			_btn_rects.append(br)
			var hl := _hover_btn == i
			draw_rect(br, Color(1.0, 0.78, 0.58, 0.24 if hl else 0.10))
			draw_rect(br, Color(AMBER, 0.75 if hl else 0.35), false, 1.0)
			draw_string(f_ui, Vector2(br.position.x + bw * 0.30, br.position.y + bh * 0.72), labels[i], HORIZONTAL_ALIGNMENT_LEFT, bw, roundi(12.0 * s), TEXT_LIGHT)


func _draw_mini(s: float, st: String, alpha: float) -> void:
	var f_ui := ui_font if ui_font else mono_font
	var c := Vector2(floorf(15.0 * s), floorf(size.y * 0.5))
	draw_circle(c, floorf(8.0 * s), Color(0.12, 0.14, 0.18, alpha))
	draw_circle(c, floorf(3.0 * s), Color(AMBER, alpha))
	var txt := str(_snap.get("title", "")) if st != "idle" else "唱片机 · 待机"
	draw_string(f_ui, Vector2(floorf(28.0 * s), floorf(size.y * 0.68)), txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 36.0 * s, roundi(12.0 * s), Color(TEXT_LIGHT, alpha))

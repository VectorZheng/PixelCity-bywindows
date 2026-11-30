extends RefCounted
class_name SkyHud

const HUD_LAYER := 3
const AMBER := Color(1.0, 0.79, 0.63, 0.96)
const TEXT_LIGHT := Color(0.97, 0.96, 0.94, 0.98)
const SHADOW_COLOR := Color(0.02, 0.04, 0.08, 0.55)

class PixelIcon extends Control:
	var weather_code := 0
	var icon_scale := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(14, 14)

	func set_state(code: int, scale: float) -> void:
		var changed := weather_code != code or not is_equal_approx(icon_scale, scale)
		weather_code = code
		icon_scale = scale
		var sz := maxi(16, roundi(18.0 * scale))
		custom_minimum_size = Vector2(sz, sz)
		if changed:
			queue_redraw()

	func _px(x: int, y: int, w: int, h: int, color: Color) -> void:
		var u := maxf(1.0, floorf(size.x / 12.0))
		var ox := floorf((size.x - u * 12.0) * 0.5)
		var oy := floorf((size.y - u * 12.0) * 0.5)
		draw_rect(Rect2(ox + float(x) * u, oy + float(y) * u, float(w) * u, float(h) * u), color)

	func _draw() -> void:
		var sun := Color(1.0, 0.82, 0.45, 0.98)
		var cloud := Color(0.92, 0.94, 0.98, 0.95)
		var mist := Color(0.78, 0.84, 0.92, 0.85)
		var rain := Color(0.55, 0.78, 1.0, 0.95)
		var snow := Color(0.94, 0.97, 1.0, 0.96)
		var bolt := Color(1.0, 0.86, 0.42, 0.98)

		if weather_code == 0:
			# Clear sun
			_px(4, 4, 4, 4, sun)
			_px(5, 1, 2, 2, sun)
			_px(5, 9, 2, 2, sun)
			_px(1, 5, 2, 2, sun)
			_px(9, 5, 2, 2, sun)
			_px(2, 2, 1, 1, sun)
			_px(9, 2, 1, 1, sun)
			_px(2, 9, 1, 1, sun)
			_px(9, 9, 1, 1, sun)
		elif weather_code in [1, 2]:
			# Partly cloudy
			_px(2, 2, 3, 3, sun)
			_px(1, 3, 1, 1, sun)
			_px(3, 1, 1, 1, sun)
			_px(4, 5, 5, 2, cloud)
			_px(3, 7, 7, 3, cloud)
		elif weather_code == 3:
			# Overcast cloud
			_px(4, 4, 4, 2, cloud)
			_px(2, 6, 8, 3, cloud)
		elif weather_code in [45, 48]:
			# Fog bars
			_px(2, 3, 8, 1, mist)
			_px(1, 5, 9, 1, mist)
			_px(3, 7, 8, 1, mist)
			_px(2, 9, 7, 1, mist)
		elif weather_code in [71, 73, 75, 77, 85, 86]:
			# Snow cloud + flakes
			_px(3, 2, 5, 2, cloud)
			_px(2, 4, 8, 2, cloud)
			_px(3, 8, 1, 1, snow)
			_px(6, 9, 1, 1, snow)
			_px(8, 8, 1, 1, snow)
			_px(4, 10, 1, 1, snow)
		elif weather_code in [95, 96, 99]:
			# Thunder cloud + lightning bolt
			_px(3, 2, 5, 2, cloud)
			_px(2, 4, 8, 2, cloud)
			_px(6, 6, 2, 2, bolt)
			_px(5, 8, 2, 2, bolt)
			_px(4, 10, 2, 1, bolt)
		elif weather_code >= 51:
			# Rain cloud + drops
			_px(3, 2, 5, 2, cloud)
			_px(2, 4, 8, 2, cloud)
			_px(3, 8, 1, 2, rain)
			_px(6, 9, 1, 2, rain)
			_px(8, 8, 1, 2, rain)
		else:
			# Unknown / loading subtle dot
			_px(5, 5, 2, 2, mist)

var layer: CanvasLayer
var root: Control
var margin: MarginContainer
var card: PanelContainer
var card_style: StyleBoxFlat
var demo_pill: PanelContainer
var demo_label: Label
var clock_rtl: RichTextLabel
var city_label: Label
var sep_rect: ColorRect
var weather_icon: PixelIcon
var weather_label: Label

var _ui_font: Font
var _mono_font: SystemFont
var _scale := 1.0
var _last_clock_bbcode := ""
var _last_city_text := ""
var _last_weather_text := ""
var _last_demo_visible := false
var _last_alpha := -1.0

static func compute_scale(view_size: Vector2) -> float:
	return clampf(view_size.y / 900.0, 0.85, 2.0)

static func period_name(sun_elevation: float, _daylight: float, hour: int) -> String:
	if sun_elevation < -8.0:
		return "深夜" if hour >= 0 and hour < 5 else "夜晚"
	if sun_elevation < 0.0:
		return "黎明" if hour < 12 else "黄昏"
	if sun_elevation < 18.0:
		return "清晨" if hour < 12 else "傍晚"
	if hour < 11:
		return "上午"
	if hour < 14:
		return "正午"
	return "下午"

func build(parent: Node, ui_font: Font, view_size: Vector2) -> void:
	_ui_font = ui_font
	_mono_font = SystemFont.new()
	_mono_font.font_names = PackedStringArray(["SF Mono", "Menlo", "Consolas", "Roboto Mono", "PingFang SC", "Microsoft YaHei"])
	_mono_font.allow_system_fallback = true

	layer = CanvasLayer.new()
	layer.layer = HUD_LAYER
	parent.add_child(layer)

	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(margin)

	var align_row := HBoxContainer.new()
	align_row.alignment = BoxContainer.ALIGNMENT_END
	align_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	align_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(align_row)

	card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_END
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card_style = StyleBoxFlat.new()
	card_style.bg_color = Color(0.035, 0.055, 0.10, 0.16)
	card_style.border_color = Color(1.0, 0.80, 0.62, 0.14)
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(10)
	card_style.anti_aliasing = true
	card.add_theme_stylebox_override("panel", card_style)
	align_row.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 3)
	card.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_END
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 8)
	vbox.add_child(top_row)

	clock_rtl = RichTextLabel.new()
	clock_rtl.bbcode_enabled = true
	clock_rtl.fit_content = true
	clock_rtl.scroll_active = false
	clock_rtl.autowrap_mode = TextServer.AUTOWRAP_OFF
	clock_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_rtl.add_theme_font_override("normal_font", _mono_font)
	clock_rtl.add_theme_color_override("default_color", TEXT_LIGHT)
	clock_rtl.add_theme_color_override("font_shadow_color", SHADOW_COLOR)
	clock_rtl.add_theme_constant_override("shadow_offset_x", 0)
	clock_rtl.add_theme_constant_override("shadow_offset_y", 1)
	clock_rtl.add_theme_constant_override("shadow_outline_size", 2)
	top_row.add_child(clock_rtl)

	demo_pill = PanelContainer.new()
	demo_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	demo_pill.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(1.0, 0.72, 0.42, 0.20)
	pill_style.border_color = Color(1.0, 0.80, 0.60, 0.48)
	pill_style.set_border_width_all(1)
	pill_style.set_corner_radius_all(6)
	pill_style.content_margin_left = 6
	pill_style.content_margin_right = 6
	pill_style.content_margin_top = 2
	pill_style.content_margin_bottom = 2
	demo_pill.add_theme_stylebox_override("panel", pill_style)
	demo_label = Label.new()
	demo_label.text = "演示"
	demo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ui_font:
		demo_label.add_theme_font_override("font", _ui_font)
	demo_label.add_theme_color_override("font_color", AMBER)
	demo_pill.add_child(demo_label)
	demo_pill.visible = false
	top_row.add_child(demo_pill)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_END
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_theme_constant_override("separation", 8)
	vbox.add_child(sub_row)

	city_label = Label.new()
	city_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ui_font:
		city_label.add_theme_font_override("font", _ui_font)
	city_label.add_theme_color_override("font_color", AMBER)
	city_label.add_theme_color_override("font_shadow_color", SHADOW_COLOR)
	city_label.add_theme_constant_override("shadow_offset_x", 0)
	city_label.add_theme_constant_override("shadow_offset_y", 1)
	sub_row.add_child(city_label)

	sep_rect = ColorRect.new()
	sep_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep_rect.color = Color(1.0, 0.80, 0.62, 0.38)
	sep_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(sep_rect)

	weather_icon = PixelIcon.new()
	weather_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(weather_icon)

	weather_label = Label.new()
	weather_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ui_font:
		weather_label.add_theme_font_override("font", _ui_font)
	weather_label.add_theme_color_override("font_color", TEXT_LIGHT)
	weather_label.add_theme_color_override("font_shadow_color", SHADOW_COLOR)
	weather_label.add_theme_constant_override("shadow_offset_x", 0)
	weather_label.add_theme_constant_override("shadow_offset_y", 1)
	sub_row.add_child(weather_label)

	rescale(view_size)

func rescale(view_size: Vector2, sky_band_h: float = -1.0) -> void:
	if not margin or not card_style:
		return
	_scale = compute_scale(view_size)
	var right_m := roundi(28.0 * _scale)
	var top_m := roundi(14.0 * _scale)
	if sky_band_h > 0.0:
		var est_h := 82.0 * _scale
		top_m = mini(top_m, maxi(4, roundi(sky_band_h - est_h - 4.0)))
	margin.add_theme_constant_override("margin_right", right_m)
	margin.add_theme_constant_override("margin_top", top_m)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_bottom", 8)

	card_style.content_margin_left = roundi(16.0 * _scale)
	card_style.content_margin_right = roundi(16.0 * _scale)
	card_style.content_margin_top = roundi(10.0 * _scale)
	card_style.content_margin_bottom = roundi(10.0 * _scale)

	var sub_sz := roundi(18.0 * _scale)
	city_label.add_theme_font_size_override("font_size", sub_sz)
	weather_label.add_theme_font_size_override("font_size", sub_sz)
	demo_label.add_theme_font_size_override("font_size", maxi(12, roundi(14.0 * _scale)))
	sep_rect.custom_minimum_size = Vector2(1.0, maxf(12.0, 15.0 * _scale))
	weather_icon.set_state(weather_icon.weather_code, _scale)
	_last_clock_bbcode = ""

func refresh(data: Dictionary) -> void:
	if not layer:
		return
	var vis := bool(data.get("visible", true))
	layer.visible = vis
	if not vis:
		return

	var hide_clock := bool(data.get("hide_clock", false))
	if clock_rtl.visible == hide_clock:
		clock_rtl.visible = not hide_clock

	var hour := int(data.get("hour", 0))
	var minute := int(data.get("minute", 0))
	var second := int(data.get("second", 0))
	var main_sz := roundi(42.0 * _scale)
	var sec_sz := roundi(17.0 * _scale)
	var bb := "[font_size=%d]%02d:%02d[/font_size] [font_size=%d][color=#D6CEC4]:%02d[/color][/font_size]" % [main_sz, hour, minute, sec_sz, second]
	if bb != _last_clock_bbcode:
		_last_clock_bbcode = bb
		clock_rtl.text = bb

	var demo := bool(data.get("demo", false))
	if demo != _last_demo_visible:
		_last_demo_visible = demo
		demo_pill.visible = demo

	var sun_elev := float(data.get("sun_elevation", 20.0))
	var daylight := float(data.get("daylight", 1.0))
	var city_txt := "深圳 · %s" % period_name(sun_elev, daylight, hour)
	if city_txt != _last_city_text:
		_last_city_text = city_txt
		city_label.text = city_txt

	var w_code := int(data.get("weather_code", -1))
	var w_name := str(data.get("weather_name", ""))
	var w_demo := bool(data.get("weather_demo", false))
	var temp_known := bool(data.get("temp_known", false))
	var temp := float(data.get("temp", 0.0))
	var w_status := str(data.get("weather_status", "天气尚未更新"))

	var w_txt := ""
	if w_demo:
		w_txt = "%s · 演示" % w_name
	elif temp_known and w_code >= 0:
		w_txt = "%s %d°C" % [w_name, roundi(temp)]
	elif w_code >= 0:
		w_txt = w_name
	else:
		w_txt = "天气 — · %s" % w_status

	if w_txt != _last_weather_text:
		_last_weather_text = w_txt
		weather_label.text = w_txt

	weather_icon.set_state(w_code, _scale)

	var mode := str(data.get("display_mode", "panorama"))
	var target_alpha := 0.13 if (mode in ["panorama", "fit"] and daylight >= 0.5) else lerpf(0.36, 0.26, clampf(daylight, 0.0, 1.0))
	if absf(target_alpha - _last_alpha) > 0.02:
		_last_alpha = target_alpha
		card_style.bg_color = Color(0.035, 0.055, 0.10, target_alpha)
		card_style.border_color = Color(1.0, 0.80, 0.62, 0.10 if target_alpha < 0.20 else 0.22)

func get_hud_rect() -> Rect2:
	if not card or not layer or not layer.visible:
		return Rect2()
	return card.get_global_rect()

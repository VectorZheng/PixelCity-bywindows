extends Node2D

const BACKDROP: Texture2D = preload("res://assets/city-clean.png")
const APPROVED_BACKGROUND: Texture2D = preload("res://assets/shenzhen-no-sun.png")
# Pre-composited by tools/build_layers.py: skyline + street with feathered seams
# and without the painted-in shelters (compact also without the old entrances).
const BASE: Texture2D = preload("res://assets/layers/city-base.png")
const WINDOWS: Texture2D = preload("res://assets/layers/city-windows.png")
const ENTRANCE_ART: Texture2D = preload("res://assets/huaxin-entrances.png")
const SHELTER_ART: Texture2D = preload("res://assets/shenzhen-shelter.png")
# Same shelter with the bench repainted as seen from behind (tools/gen_shelter_back.py):
# the near-side shelter stands with the carriageway behind it, so its bench must
# face the road, matching the seated citizens painted with _draw_seated_back().
const SHELTER_BACK_ART: Texture2D = preload("res://assets/shenzhen-shelter-back.png")
const SHELTER_SOURCE := Rect2(37, 71, 1835, 722)
const METRO: Texture2D = preload("res://assets/shenzhen-metro3.png")
const METRO_BASE: Texture2D = preload("res://assets/vehicles/sz-metro-base.png")
const METRO_MASK: Texture2D = preload("res://assets/vehicles/sz-metro-livery-mask.png")
const METRO_NEW_SOURCE := Rect2(0, 0, 1320, 112)
const WALK: Texture2D = preload("res://assets/manga-walk.png")
const WALK_FOUR: Texture2D = preload("res://assets/character-walk-four.png")
const WALK_FIVE: Texture2D = preload("res://assets/character-walk-five.png")
const WALK_MORE: Texture2D = preload("res://assets/character-walk-more.png")
const WALK_EXTRA: Texture2D = preload("res://assets/kyoto-star-walk.png")
# Procedural realistic citizens (tools/gen_real_people.py): 8 frames, 2 px per scene pixel.
const REAL_SHEETS: Array[Texture2D] = [preload("res://assets/people-real/real-walk-0.png"), preload("res://assets/people-real/real-walk-1.png"), preload("res://assets/people-real/real-walk-2.png"), preload("res://assets/people-real/real-walk-3.png"), preload("res://assets/people-real/real-walk-4.png")]
# Per cast: walk frames per row, scene pixels travelled per frame, hip line as a share of the cell.
const REAL_STAND: Array[Texture2D] = [preload("res://assets/people-real/real-stand-0.png"), preload("res://assets/people-real/real-stand-1.png"), preload("res://assets/people-real/real-stand-2.png"), preload("res://assets/people-real/real-stand-3.png"), preload("res://assets/people-real/real-stand-4.png")]
const CROWD_STAND: Array[Texture2D] = [preload("res://assets/people-real/crowd-stand-0.png"), preload("res://assets/people-real/crowd-stand-1.png"), preload("res://assets/people-real/crowd-stand-2.png"), preload("res://assets/people-real/crowd-stand-3.png"), preload("res://assets/people-real/crowd-stand-4.png"), preload("res://assets/people-real/crowd-stand-5.png")]
const CASTS := {"anime": {"frames": 4, "stride": 2.6, "hip": 0.62}, "real": {"frames": 8, "stride": 2.1, "hip": 0.53}}
const SHENZHEN_BUS: Texture2D = preload("res://assets/shenzhen-bus.png")
const BUS_SOURCE := Rect2(40, 102, 2094, 563)
const SU7_YELLOW: Texture2D = preload("res://assets/su7-yellow.png")
const YU7_GREEN: Texture2D = preload("res://assets/yu7-green.png")
# The transparent generated canvases contain padding; these rectangles retain
# the complete opaque vehicles while excluding near-transparent edge noise.
const SU7_SOURCE := Rect2(33, 49, 2106, 654)
const YU7_SOURCE := Rect2(24, 64, 1941, 695)
const VehicleArt = preload("res://scripts/vehicle_art.gd")
const ActorPoses = preload("res://scripts/actor_poses.gd")
const Aircraft = preload("res://scripts/aircraft.gd")
const Residents = preload("res://scripts/residents.gd")
const Transit = preload("res://scripts/transit.gd")
const Schedule = preload("res://scripts/schedule.gd")
const Station = preload("res://scripts/station.gd")
const StationRoutes = preload("res://scripts/station_routes.gd")
const StreetDetails = preload("res://scripts/street_details.gd")
const StreetFurniture = preload("res://scripts/street_furniture.gd")
const MetroLine = preload("res://scripts/metro_line.gd")
const Cafe = preload("res://scripts/cafe.gd")
const Park = preload("res://scripts/park.gd")
const BBQ = preload("res://scripts/bbq.gd")
const Art = preload("res://scripts/art.gd")
const VehicleFX = preload("res://scripts/vehicle_fx.gd")
const Env = preload("res://scripts/environment.gd")
const MASKS: Texture2D = preload("res://assets/layers/city-masks.png")
const MOOD_BUBBLES: Texture2D = preload("res://assets/people-real/mood-bubbles.png")
const BACKDROP_SHADER := preload("res://shaders/backdrop.gdshader")
const AMBIENT_SHADER := preload("res://shaders/ambient.gdshader")
const EMISSIVE_SHADER := preload("res://shaders/emissive.gdshader")
const Profiles = preload("res://scripts/profiles.gd")
const Traffic = preload("res://scripts/traffic.gd")
const Crowd = preload("res://scripts/crowd.gd")
const Life = preload("res://scripts/life.gd")
const Buildings = preload("res://scripts/buildings.gd")
const SkyHudScript = preload("res://scripts/sky_hud.gd")
const SkyClockScript = preload("res://scripts/sky_clock.gd")
const NowPlayingScript = preload("res://scripts/now_playing.gd")
const VinylPlayerScript = preload("res://scripts/vinyl_player.gd")
const Underground = preload("res://scripts/underground.gd")
const CROWD_SHEETS: Array[Texture2D] = [preload("res://assets/people-real/crowd-walk-0.png"), preload("res://assets/people-real/crowd-walk-1.png"), preload("res://assets/people-real/crowd-walk-2.png"), preload("res://assets/people-real/crowd-walk-3.png"), preload("res://assets/people-real/crowd-walk-4.png"), preload("res://assets/people-real/crowd-walk-5.png")]
# Generated recolours of the SU7 side view (tools/gen_vehicles.py) share SU7_SOURCE.
const CAR_SPRITES := {"blue": preload("res://assets/vehicles/taxi-blue.png"), "white": preload("res://assets/vehicles/car-white.png"), "black": preload("res://assets/vehicles/car-black.png"), "silver": preload("res://assets/vehicles/car-silver.png"), "yellow": preload("res://assets/su7-yellow.png")}
const SCOOTER: Texture2D = preload("res://assets/vehicles/delivery-scooter.png")
# Residents' usual hours awake (wake, sleep); sleep past midnight is < wake.
const AWAKE := [[6.0, 23.5], [7.0, 0.5], [6.5, 23.0], [8.0, 1.0], [6.5, 0.0], [6.8, 23.8], [7.5, 23.5], [9.0, 2.0], [6.2, 23.0],
	[6.0, 22.5], [6.6, 23.5], [7.2, 0.5], [5.5, 22.5], [7.0, 23.8], [6.0, 0.3], [0.0, 24.0], [6.8, 23.5], [6.0, 0.2]]
const WEATHER_SHADER := preload("res://shaders/weather_pixel.gdshader")
const COMPACT_STATION_SHIFT := 545.0
const METRO_SOURCE := Rect2(4, 277, 2164, 182)
const WEATHER_URL := "https://api.open-meteo.com/v1/forecast?latitude=22.5431&longitude=114.0579&current=temperature_2m,weather_code,is_day,cloud_cover,wind_speed_10m,precipitation&timezone=Asia%2FShanghai"
const CACHE_PATH := "user://weather.json"
const WEATHER_REFRESH_SECONDS := 1800.0
const HTTP_TIMEOUT_SECONDS := 20.0

var weather: Dictionary = {}
var weather_status := "天气尚未更新"
var weather_override := -1
var request_in_flight := false
var time_until_refresh := 0.0
var elapsed := 0.0
var animation_time := 0.0
var settings_timer := 0.0
const DISPLAY_MODES := ["fill", "fit", "sky", "panorama"]
const PANORAMA_SPAN := 1480.0
var display_mode := "panorama"
# Every settings change is eased instead of snapping: the visible artwork rect
# glides between the old and new layout, the clock sweeps to the new time, the
# pixel grid dissolves and the pedestrians fade back in after a cast swap.
const DISPLAY_ANIM_TIME := 0.5
const CLOCK_ANIM_TIME := 0.9
var _display_prev_mode := ""
var _display_anim := 1.0
var _grid_ready := false
var _grid_alpha := 0.0
var _grid_cell := 0.0
var _clock_anim_from := 0.0
var _clock_anim_delta := 0.0
var _clock_anim := 1.0
var _people_fade := 1.0
# Unified pixel grid: "off", "fine" (one scene pixel per cell) or "coarse" (two).
var pixel_grid := "off"
var _pixel_rect: ColorRect
var _pixel_select: OptionButton
var _hover_select: OptionButton
var _hud_select: OptionButton
var _sky_clock_select: OptionButton
var _vinyl_select: OptionButton
var sky_clock_mode := "monolith"
var vinyl_enabled := true
var _now_playing: NowPlayingScript
var _vinyl: VinylPlayerScript
var _vinyl_tween: Tween
const PIXEL_MODES := ["off", "fine", "coarse"]
var settings_path := ""
# Wallpaper mode: hovering people and buildings pops a card. It can be switched
# off so the desktop wallpaper never shows a card by accident.
var hover_info := true
var panel_visible := true
var hud_visible := true
var _http: HTTPRequest
var _panel: PanelContainer
var _hud: SkyHudScript
var _status_label: Label
var _mode_select: OptionButton
var _line_select: OptionButton
var _station_select: OptionButton
var _settings_scroll: ScrollContainer
var _settings_box: VBoxContainer
var _settings_toggle: Button
var _screen_font: SystemFont
var _ui_font: SystemFont
var walk_sheets: Array[Texture2D] = [WALK, WALK_EXTRA, WALK_MORE, WALK_FOUR, WALK_FIVE]
var walk_sheets_smooth: Array[Texture2D] = []
var walk_sheets_reversed: Array[Texture2D] = []
var cast := "anime"
var walk_frames := 4
var walk_stride := 2.6
var hip_ratio := 0.62
var _cast_cache := {}
var _cast_select: OptionButton
# Trouser and shoe colours of every character, sampled from its own sprite.
var leg_colors: Array[Color] = []
var shoe_colors: Array[Color] = []
var hair_colors: Array[Color] = []
var shirt_colors: Array[Color] = []
# Smoothed 0..1 weights so weather, clouds and the panel never pop in or out.
var weather_weights := {"rain": 0.0, "snow": 0.0, "fog": 0.0, "clouds": 0.0, "overcast": 0.0, "cover": 0.2, "wind": 0.2, "rain_density": 0.4}
var _panel_tween: Tween
# Hover identity card: person hit boxes are recorded in scene space while drawing.
var _hit_boxes: Array = []
var hovered_id := -1
var _card: PanelContainer
var _card_title: Label
var _card_subtitle: Label
var _card_values: Array[Label] = []
var _card_tween: Tween
var _card_refresh := 0.0
# Tests can pin the pointer; the physical cursor otherwise wins.
var pointer_override: Variant = null
# Additive light layer above the night tint, and the vehicles it lights this frame.
var _lights: Node2D
# Live background layers: sky/city art behind, ambient multiply and city lights above.
var _backdrop: Node2D
var _ambient: Node2D
var _emissive: Node2D
# Last computed environment (sun, night, ambient...) shared by the light passes.
var env := {"night": 0.0, "lamps": 0.0, "elevation": 30.0, "ambient": Color.WHITE}
# Demo clock in hours (-1 = real time); advances with animation time.
var clock_override := -1.0
var _clock_select: OptionButton
var _vehicle_lights: Array = []
var _phone_glows: Array[Vector2] = []
var bus_reversed: Texture2D
var su7_reversed: Texture2D
var residents = Residents.new()
var traffic = Traffic.new()
var crowd = Crowd.new()
var life = Life.new()
var aircraft = Aircraft.new()
var bbq = BBQ.new()
var vehicle_fx = VehicleFX.new()
var _flipped := {}
# Hover / pinned identity card: {kind, id} of the entity it describes.
var hovered := {}
var pinned := false
const PERSON_KINDS := ["resident", "crowd", "bbq_boss", "bbq_diner"]
var _follow_entity := {}
var _follow_scene_anchor := Vector2.ZERO
var _follow_cursor_f := Vector2.ZERO
var _last_warped_mouse := Vector2(-9999.0, -9999.0)
var _hover_dwell := 0.0
var _follow_break_cd := 0.0
var _follow_dir := 0
var _card_grid: GridContainer
var _card_hint: Label
var _card_keys := ""
# Pixel weather layer (rain, snow, fog) drawn above the city lights.
var _weather: Node2D
# Huaxin station lighting, 1 in service .. 0 after closing (emergency lights only).
var _station_light := 1.0
# Escalator treads only advance while the station is open.
var _escalator_time := 0.0

func _ready() -> void:
	Engine.max_fps = 60
	DisplayServer.window_set_title("深圳像素城市 · Preview")
	if get_tree().current_scene == self:
		get_window().min_size = Vector2i(760, 560)
	var appdata := OS.get_environment("APPDATA")
	settings_path = appdata.path_join("PixelCity").path_join("preview-display.cfg") if not appdata.is_empty() else OS.get_user_data_dir().path_join("preview-display.cfg")
	_load_initial_hud_setting()
	_load_display_mode()
	_apply_cast(cast)
	bus_reversed = Art.flipped(SHENZHEN_BUS)
	su7_reversed = Art.flipped(SU7_YELLOW)
	_http = HTTPRequest.new()
	_http.timeout = HTTP_TIMEOUT_SECONDS
	add_child(_http)
	_configure_proxy()
	_http.request_completed.connect(_on_weather_completed)
	var ui_names := PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", "SimHei", "Arial"])
	_screen_font = SystemFont.new()
	_screen_font.font_names = ui_names
	# Signs are drawn at 4–11 scene pixels and then scaled ~2.6× to the screen.
	# A distance-field font stays sharp at that scale instead of a blurred bitmap.
	_screen_font.multichannel_signed_distance_field = true
	_screen_font.msdf_size = 48
	_ui_font = SystemFont.new()
	_ui_font.font_names = ui_names
	_ui_font.allow_system_fallback = true
	_build_panel()
	_build_sky_hud()
	_now_playing = NowPlayingScript.new()
	if DisplayServer.get_name() != "headless" or ("--demo-track" in OS.get_cmdline_args()) or ("--demo-track" in OS.get_cmdline_user_args()):
		_now_playing.start()
	_position_vinyl(false)
	_build_card()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_backdrop = _pixel_layer(BACKDROP_SHADER, false)
	_backdrop.show_behind_parent = true
	_ambient = _shader_layer(AMBIENT_SHADER)
	_emissive = _pixel_layer(EMISSIVE_SHADER, true)
	Transit.scheduled = true
	_lights = Node2D.new()
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lights.material = additive
	_lights.draw.connect(_draw_night_lights)
	add_child(_lights)
	_weather = _shader_layer(WEATHER_SHADER)
	if OS.get_cmdline_user_args().has("--capture-fit"):
		display_mode = "fit"
		_mode_select.select(_mode_index(display_mode))
	if OS.get_cmdline_user_args().has("--capture-sky"):
		display_mode = "sky"
		_mode_select.select(_mode_index(display_mode))
	if OS.get_cmdline_user_args().has("--capture-panorama"):
		display_mode = "panorama"
		_mode_select.select(_mode_index(display_mode))
	if OS.get_cmdline_user_args().has("--wallpaper"):
		panel_visible = false
		_panel.visible = false
	_load_cache()
	_request_weather()
	_update_panel()
	_refresh_hud()
	queue_redraw()
	if OS.get_cmdline_user_args().has("--capture-test"):
		_capture_test.call_deferred()

func _capture_test() -> void:
	var capture_path := "user://preview-test.png"
	if OS.get_cmdline_user_args().has("--capture-start"):
		animation_time = 2.0
		capture_path = "user://preview-start.png"
	else:
		animation_time = 18.0
	if OS.get_cmdline_user_args().has("--capture-entrance-left"):
		animation_time = 2.0
		capture_path = "user://preview-entrance-left.png"
	if OS.get_cmdline_user_args().has("--capture-entrance-right"):
		animation_time = 43.5
		capture_path = "user://preview-entrance-right.png"
	if OS.get_cmdline_user_args().has("--capture-train-entry"):
		animation_time = 15.0
		capture_path = "user://preview-train-entry.png"
	if OS.get_cmdline_user_args().has("--capture-train-leave"):
		animation_time = 52.0
		capture_path = "user://preview-train-leave.png"
	if OS.get_cmdline_user_args().has("--capture-cars"):
		animation_time = 23.4
		capture_path = "user://preview-cars.png"
	if OS.get_cmdline_user_args().has("--capture-pass"):
		animation_time = 20.0
		capture_path = "user://preview-pass.png"
	if OS.get_cmdline_user_args().has("--capture-pass-near"):
		animation_time = 66.0
		capture_path = "user://preview-pass-near.png"
	if OS.get_cmdline_user_args().has("--capture-rain"):
		weather = {"code": 63}
		_sync_weather_effects()
		residents.step(0.1, animation_time, true)
		capture_path = "user://preview-rain.png"
	if OS.get_cmdline_user_args().has("--capture-snow"):
		weather = {"code": 75}
		_sync_weather_effects()
		capture_path = "user://preview-snow.png"
	if OS.get_cmdline_user_args().has("--capture-fog"):
		weather = {"code": 45}
		_sync_weather_effects()
		capture_path = "user://preview-fog.png"
	if OS.get_cmdline_user_args().has("--capture-far-stop"):
		animation_time = 20.0
		for entry in [[8, 656.0], [9, 631.0]]:
			var far_person: Dictionary = residents.people[entry[0]]
			far_person.x = entry[1]
			far_person.state = "wait_bus" if entry[0] == 8 else "shelter"
			far_person.sit = 1.0
			far_person.moving = false
		capture_path = "user://preview-far-stop.png"
	if OS.get_cmdline_user_args().has("--capture-wait"):
		var person: Dictionary = residents.people[0]
		person.x = 1046.0
		person.state = "wait_bus"
		person.sit = 1.0
		person.moving = false
		animation_time = 30.0
		capture_path = "user://preview-wait.png"
	queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png(capture_path)
	if error != OK:
		push_error("Preview capture failed: %s" % error)
	if OS.get_cmdline_user_args().has("--capture-motion"):
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://preview-motion-second.png")
	get_tree().quit()

func _configure_proxy() -> void:
	# Honour a simple HTTPS_PROXY when one is explicitly configured.
	# Proxies with credentials or IPv6 addresses are intentionally left alone.
	var proxy := OS.get_environment("HTTPS_PROXY")
	if proxy.is_empty():
		proxy = OS.get_environment("https_proxy")
	var matcher := RegEx.new()
	matcher.compile("^https?://([^/@:]+):([0-9]+)/*$")
	var found := matcher.search(proxy)
	if found:
		_http.set_https_proxy(found.get_string(1), int(found.get_string(2)))

func _panel_section(title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = title
	label.add_theme_color_override("font_color", Color(1.0, 0.79, 0.63, 0.95))
	label.add_theme_font_size_override("font_size", 16)
	header.add_child(label)
	var rule := HSeparator.new()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.add_theme_color_override("separator", Color(1.0, 0.8, 0.62, 0.16))
	header.add_child(rule)
	box.add_child(header)
	return box

func _panel_pair(left: Control, right: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	for control in [left, right]:
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(control)
	return grid

func _panel_rule() -> HSeparator:
	var rule := HSeparator.new()
	rule.add_theme_color_override("separator", Color(1.0, 0.82, 0.66, 0.13))
	return rule

func _build_panel() -> void:
	var grid_layer := CanvasLayer.new()
	grid_layer.layer = 2
	add_child(grid_layer)
	_pixel_rect = ColorRect.new()
	_pixel_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pixel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grid_material := ShaderMaterial.new()
	grid_material.shader = load("res://shaders/pixel_grid.gdshader")
	_pixel_rect.material = grid_material
	_pixel_rect.hide()
	grid_layer.add_child(_pixel_rect)
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.position = Vector2(16, 16)
	_panel.custom_minimum_size = Vector2(420, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.1, 0.85)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", style)
	_panel.theme = _panel_theme()
	layer.add_child(_panel)
	_panel.item_rect_changed.connect(func() -> void: _position_vinyl(false))
	_vinyl = VinylPlayerScript.new()
	_vinyl.ui_font = _ui_font
	_vinyl.position = Vector2(16.0, 16.0)
	_vinyl.control_pressed.connect(func(kind: String) -> void:
		if _now_playing: _now_playing.command(kind))
	layer.add_child(_vinyl)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)
	_status_label = Label.new()
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.81))
	_status_label.add_theme_font_size_override("font_size", 19)
	_status_label.add_theme_constant_override("line_spacing", 5)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status_label)
	column.add_child(_panel_rule())
	_settings_toggle = Button.new()
	_settings_toggle.text = "⚙ 显示与演示设置 ▾"
	_settings_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_toggle.add_theme_font_size_override("font_size", 19)
	_settings_toggle.pressed.connect(func() -> void:
		_settings_box.visible = not _settings_box.visible
		_settings_scroll.visible = _settings_box.visible
		_sync_panel_scroll_height()
		_settings_toggle.text = "⚙ 收起设置 ▴" if _settings_box.visible else "⚙ 显示与演示设置 ▾")
	column.add_child(_settings_toggle)
	_settings_scroll = ScrollContainer.new()
	_settings_scroll.visible = false
	_settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_settings_scroll)
	_settings_box = VBoxContainer.new()
	_settings_box.visible = false
	_settings_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_box.add_theme_constant_override("separation", 12)
	_settings_scroll.add_child(_settings_box)
	# --- 画面 -------------------------------------------------------------
	var look := _panel_section("画面")
	_cast_select = OptionButton.new()
	_cast_select.add_item("人物：动漫")
	_cast_select.add_item("人物：写实")
	_cast_select.select(CASTS.keys().find(cast))
	_cast_select.item_selected.connect(func(index: int) -> void:
		_apply_cast(CASTS.keys()[index])
		_save_display_settings())
	_pixel_select = OptionButton.new()
	_pixel_select.add_item("像素：关")
	_pixel_select.add_item("像素：细")
	_pixel_select.add_item("像素：粗")
	_pixel_select.select(PIXEL_MODES.find(pixel_grid))
	_pixel_select.item_selected.connect(func(index: int) -> void:
		pixel_grid = PIXEL_MODES[index]
		_save_display_settings())
	look.add_child(_panel_pair(_cast_select, _pixel_select))
	_mode_select = OptionButton.new()
	_mode_select.add_item("填充屏幕（裁切两侧）")
	_mode_select.add_item("完整显示（可能留边）")
	_mode_select.add_item("城市放大（近景特写）")
	_mode_select.add_item("全景铺满（完整城市，推荐）")
	_mode_select.select(_mode_index(display_mode))
	_mode_select.item_selected.connect(_on_display_mode_selected)
	look.add_child(_mode_select)
	_settings_box.add_child(look)
	# --- 场景 -------------------------------------------------------------
	var scene := _panel_section("场景")
	_line_select = OptionButton.new()
	for num in MetroLine.line_numbers():
		var info := MetroLine.line_info(num)
		_line_select.add_item("地铁线路：%s (%s)" % [str(info.get("line", num + "号线")), str(info.get("line_en", ""))])
	_station_select = OptionButton.new()
	_sync_metro_selectors()
	_line_select.item_selected.connect(func(index: int) -> void:
		var nums := MetroLine.line_numbers()
		if index >= 0 and index < nums.size():
			MetroLine.select_line(nums[index])
			_sync_metro_selectors()
			_save_display_settings()
			_update_panel()
			queue_redraw())
	_station_select.item_selected.connect(func(index: int) -> void:
		MetroLine.set_line_station(MetroLine.active_number(), index)
		_save_display_settings()
		_update_panel()
		queue_redraw())
	scene.add_child(_line_select)
	scene.add_child(_station_select)
	var weather_select := OptionButton.new()
	weather_select.add_item("天气：实时数据", -1)
	weather_select.add_item("天气演示：晴", 0)
	weather_select.add_item("天气演示：雨", 63)
	weather_select.add_item("天气演示：雪", 75)
	weather_select.add_item("天气演示：雾", 45)
	weather_select.add_item("天气演示：雷雨", 95)
	weather_select.item_selected.connect(func(index: int) -> void:
		weather_override = [-1, 0, 63, 75, 45, 95][index]
		_sync_weather_effects()
		_update_panel()
		_refresh_hud()
		queue_redraw())
	scene.add_child(weather_select)
	_clock_select = OptionButton.new()
	var clocks := [[-1.0, "时间：实时"], [5.5, "时间演示：黎明 05:30"], [8.0, "时间演示：早高峰 08:00"], [12.5, "时间演示：正午 12:30"],
		[17.6, "时间演示：日落 17:36"], [18.3, "时间演示：晚高峰 18:20"], [21.0, "时间演示：夜晚 21:00（烧烤出摊）"], [22.5, "时间演示：宵夜 22:30（烧烤营业）"], [2.5, "时间演示：深夜 02:30"]]
	for entry in clocks: _clock_select.add_item(entry[1])
	_clock_select.item_selected.connect(func(index: int) -> void:
		_start_clock_anim(clocks[index][0])
		_update_panel()
		_refresh_hud()
		queue_redraw())
	scene.add_child(_clock_select)
	_settings_box.add_child(scene)
	# --- 演示 -------------------------------------------------------------
	var demo := _panel_section("演示")
	_hover_select = OptionButton.new()
	_hover_select.add_item("鼠标悬停信息：开启")
	_hover_select.add_item("鼠标悬停信息：关闭（壁纸模式）")
	_hover_select.select(0 if hover_info else 1)
	_hover_select.tooltip_text = "关闭后鼠标扫过人和建筑不再弹出信息卡，适合当壁纸用"
	_hover_select.item_selected.connect(func(index: int) -> void:
		hover_info = index == 0
		_save_display_settings()
		if not hover_info:
			pinned = false
			_follow_entity = {}
			_hover_dwell = 0.0
			_set_hovered({})
		_update_panel()
		queue_redraw())
	demo.add_child(_hover_select)
	_hud_select = OptionButton.new()
	_hud_select.add_item("常驻时间天气：开启")
	_hud_select.add_item("常驻时间天气：关闭")
	_hud_select.select(0 if hud_visible else 1)
	_hud_select.item_selected.connect(func(index: int) -> void:
		_set_hud_visible(index == 0))
	demo.add_child(_hud_select)
	_sky_clock_select = OptionButton.new()
	_sky_clock_select.add_item("天际时钟：巨碑")
	_sky_clock_select.add_item("天际时钟：招牌")
	_sky_clock_select.add_item("天际时钟：关闭")
	_sky_clock_select.select(maxi(0, SkyClockScript.MODES.find(sky_clock_mode)))
	_sky_clock_select.tooltip_text = "将 25×7 像素点阵时钟融入高楼天际线背景，支持雨滴溅射、顶面积雪与雾天融合"
	_sky_clock_select.item_selected.connect(func(index: int) -> void:
		set_sky_clock_mode(SkyClockScript.MODES[clampi(index, 0, SkyClockScript.MODES.size() - 1)]))
	demo.add_child(_sky_clock_select)
	_vinyl_select = OptionButton.new()
	_vinyl_select.add_item("像素唱片机：开启")
	_vinyl_select.add_item("像素唱片机：关闭")
	_vinyl_select.select(0 if vinyl_enabled else 1)
	_vinyl_select.tooltip_text = "左上角检测本机媒体播放的黑胶唱片机（随 F2 常驻显隐）"
	_vinyl_select.item_selected.connect(func(index: int) -> void:
		set_vinyl_enabled(index == 0))
	demo.add_child(_vinyl_select)
	var metro_button := Button.new()
	metro_button.text = "🚇 地铁立即进站"
	metro_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	metro_button.add_theme_stylebox_override("normal", _panel_box(Color(1.0, 0.72, 0.42, 0.16), Color(1.0, 0.8, 0.6, 0.42), 6))
	metro_button.add_theme_stylebox_override("hover", _panel_box(Color(1.0, 0.72, 0.42, 0.26), Color(1.0, 0.86, 0.7, 0.7), 6))
	metro_button.add_theme_stylebox_override("pressed", _panel_box(Color(1.0, 0.72, 0.42, 0.34), Color(1.0, 0.9, 0.76, 0.8), 6))
	metro_button.pressed.connect(func() -> void:
		call_metro_arrival()
		_update_panel()
		queue_redraw())
	demo.add_child(metro_button)
	var help := Label.new()
	help.text = "F1 面板   F2 时钟天气   F11 全屏   Esc 退出"
	help.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
	help.add_theme_font_size_override("font_size", 15)
	demo.add_child(help)
	_settings_box.add_child(demo)

func _build_card() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.custom_minimum_size = Vector2(410, 0)
	var style := _panel_box(Color(0.04, 0.06, 0.11, 0.93), Color(1.0, 0.82, 0.62, 0.28), 12)
	style.set_content_margin_all(18)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	_card.add_theme_stylebox_override("panel", style)
	layer.add_child(_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_card.add_child(column)
	_card_title = Label.new()
	_card_title.add_theme_font_size_override("font_size", 25)
	_card_title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.78))
	column.add_child(_card_title)
	_card_subtitle = Label.new()
	_card_subtitle.add_theme_font_size_override("font_size", 17)
	_card_subtitle.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
	column.add_child(_card_subtitle)
	column.add_child(HSeparator.new())
	_card_grid = GridContainer.new()
	_card_grid.columns = 2
	_card_grid.add_theme_constant_override("h_separation", 16)
	_card_grid.add_theme_constant_override("v_separation", 8)
	column.add_child(_card_grid)
	_card_hint = Label.new()
	_card_hint.add_theme_font_size_override("font_size", 15)
	_card_hint.add_theme_color_override("font_color", Color(0.55, 0.6, 0.68))
	column.add_child(_card_hint)
	_card.modulate.a = 0.0
	_card.hide()

static func compute_follow_cursor(prev_anchor: Vector2, cur_anchor: Vector2, cursor_f: Vector2, scale: Vector2, scr_box: Rect2, view: Vector2) -> Vector2:
	var scene_delta := cur_anchor - prev_anchor
	if scene_delta.length() > 45.0:
		return cursor_f
	var next_pos := cursor_f + scene_delta * scale
	var pad_x := minf(3.0, scr_box.size.x * 0.20)
	var pad_y := minf(3.0, scr_box.size.y * 0.15)
	var inner := Rect2(scr_box.position + Vector2(pad_x, pad_y), (scr_box.size - Vector2(pad_x * 2.0, pad_y * 2.0)).max(Vector2(1.0, 1.0)))
	next_pos.x = clampf(next_pos.x, inner.position.x, inner.end.x)
	next_pos.y = clampf(next_pos.y, inner.position.y, inner.end.y)
	return next_pos.clamp(Vector2(2.0, 2.0), (view - Vector2(2.0, 2.0)).max(Vector2(2.0, 2.0)))

func _update_hover(delta: float) -> void:
	if not _card or OS.get_cmdline_user_args().has("--wallpaper"): return
	if not hover_info:
		# Wallpaper mode: no pointer cards, no pointer following.
		if not hovered.is_empty():
			pinned = false
			_follow_entity = {}
			_hover_dwell = 0.0
			_set_hovered({})
		if _card.visible: _card.hide()
		return
	var view := get_viewport_rect().size
	var target := _display_rect_animated(view, BACKDROP.get_size())
	var scale := target.size / BACKDROP.get_size()
	var can_warp := pointer_override == null and DisplayServer.get_name() != "headless" and get_window() != null and get_window().has_focus()
	_follow_break_cd = maxf(0.0, _follow_break_cd - delta)
	var mouse: Vector2 = pointer_override if pointer_override != null else get_viewport().get_mouse_position()
	var user_move := Vector2.ZERO
	if pointer_override == null and _last_warped_mouse.x > -9000.0:
		user_move = mouse - _last_warped_mouse
	if not _follow_entity.is_empty() and user_move.length() > 7.5:
		var fbox: Variant = _entity_box(_follow_entity)
		if fbox == null:
			_follow_entity = {}
			_hover_dwell = 0.0
			_follow_dir = 0
		else:
			var f_scr := Rect2(target.position + (fbox as Rect2).position * scale, (fbox as Rect2).size * scale)
			if not f_scr.grow(5.0).has_point(mouse):
				_follow_entity = {}
				_hover_dwell = 0.0
				_follow_dir = 0
				_follow_break_cd = 0.25
			else:
				_follow_cursor_f = mouse
	var found := _entity_at((mouse - target.position) / scale) if Rect2(Vector2.ZERO, view).has_point(mouse) else {}
	var box: Variant = _entity_box(hovered)
	if not hovered.is_empty() and box == null:
		# The person boarded, stepped inside the enclosed station corridor, or drove off.
		pinned = false
		_follow_entity = {}
		_hover_dwell = 0.0
		_follow_dir = 0
		_set_hovered({})
	elif not pinned:
		if not _follow_entity.is_empty() and _hover_dwell >= 0.04 and user_move.length() <= 7.5 and _entity_box(_follow_entity) != null:
			if hovered != _follow_entity: _set_hovered(_follow_entity)
		elif not found.is_empty():
			if found != hovered: _set_hovered(found)
		elif not hovered.is_empty():
			# Grace zone: moving people stay readable while the pointer is near them.
			if not (box as Rect2).grow(16.0).has_point((mouse - target.position) / scale): _set_hovered({})
	if hovered.is_empty():
		_follow_entity = {}
		_hover_dwell = 0.0
		_follow_dir = 0
		if pointer_override == null: _last_warped_mouse = mouse
		return
	box = _entity_box(hovered)
	if box == null:
		if pointer_override == null: _last_warped_mouse = mouse
		return
	# Smooth subpixel cursor follow along the hovered person's movement vector!
	if can_warp and not pinned and str(hovered.get("kind", "")) in PERSON_KINDS and _follow_break_cd <= 0.0:
		var pr := box as Rect2
		var cur_anchor := Vector2(pr.get_center().x, pr.position.y + pr.size.y * 0.45)
		if _follow_entity != hovered:
			_follow_entity = hovered.duplicate()
			_follow_scene_anchor = cur_anchor
			_follow_cursor_f = mouse
			_hover_dwell = 0.0
			_follow_dir = 0
		else:
			var scene_delta := cur_anchor - _follow_scene_anchor
			var prev_anchor := _follow_scene_anchor
			_follow_scene_anchor = cur_anchor
			if user_move.length() <= 3.5:
				_hover_dwell += delta
			if absf(scene_delta.x) > 0.002:
				_follow_dir = 1 if scene_delta.x > 0.0 else -1
			if scene_delta.length() > 45.0:
				_follow_entity = {}
				_hover_dwell = 0.0
				_follow_dir = 0
			elif _hover_dwell >= 0.04 and scene_delta.length_squared() > 0.0000001:
				var scr_box := Rect2(target.position + pr.position * scale, pr.size * scale)
				_follow_cursor_f = compute_follow_cursor(prev_anchor, cur_anchor, _follow_cursor_f, scale, scr_box, view)
				var warp_pt := _follow_cursor_f.round()
				if warp_pt.distance_squared_to(mouse) >= 0.85:
					get_viewport().warp_mouse(warp_pt)
					mouse = warp_pt
	else:
		_follow_entity = {}
		_hover_dwell = 0.0
		_follow_dir = 0
	if pointer_override == null:
		_last_warped_mouse = mouse
	_card_refresh -= delta
	if _card_refresh <= 0.0:
		_card_refresh = 0.25
		_fill_card_info(_describe(hovered))
	# The card follows the entity itself, not the pointer.
	var rect := Rect2(target.position + (box as Rect2).position * scale, (box as Rect2).size * scale)
	var card_size := _card.get_combined_minimum_size()
	var pos := Vector2(rect.end.x + 14.0, rect.position.y - 12.0)
	if pos.x + card_size.x > view.x - 8: pos.x = rect.position.x - card_size.x - 14.0
	if pos.y + card_size.y > view.y - 8: pos.y = view.y - card_size.y - 8.0
	pos = pos.clamp(Vector2(8, 8), (view - card_size - Vector2(8, 8)).max(Vector2(8, 8)))
	_card.position = _card.position.lerp(pos, 1.0 - exp(-delta * 14.0)) if _card.modulate.a > 0.05 else pos
	_card.size = card_size

func _entity_at(scene: Vector2) -> Dictionary:
	# The latest drawn entity is on top, so test foreground hit boxes in reverse draw order first.
	for i in range(_hit_boxes.size() - 1, -1, -1):
		var b: Dictionary = _hit_boxes[i]
		if (b.rect as Rect2).grow(3.0).has_point(scene): return {"kind": b.kind, "id": b.id}
	if _sky_mask == null: _sky_mask = MASKS.get_image()
	return Buildings.at(scene, _sky_mask)

func _entity_box(entity: Dictionary) -> Variant:
	if entity.is_empty(): return null
	if str(entity.get("kind", "")) == "building":
		return Buildings.box(int(entity.id))
	var want_kind := str(entity.get("kind", ""))
	var want_id := str(entity.get("id", ""))
	for b in _hit_boxes:
		# Ids are ints for people/vehicles and strings for the scripted actors,
		# so compare the text form: mixing them in == throws a type error.
		if str(b.kind) == want_kind and str(b.id) == want_id: return b.rect
	return null

func _is_hovered(kind: String, id: Variant) -> bool:
	if hovered.is_empty(): return false
	return str(hovered.kind) == kind and str(hovered.id) == str(id)

func _set_hovered(entity: Dictionary) -> void:
	hovered = entity
	hovered_id = int(entity.id) if not entity.is_empty() and entity.kind == "resident" else -1
	_card_refresh = 0.0
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if not entity.is_empty() else Input.CURSOR_ARROW)
	if _card_tween: _card_tween.kill()
	_card_tween = create_tween()
	if not entity.is_empty():
		_card.show()
		_card_tween.tween_property(_card, "modulate:a", 1.0, 0.14)
	else:
		_card_tween.tween_property(_card, "modulate:a", 0.0, 0.18)
		_card_tween.tween_callback(_card.hide)

func _describe(entity: Dictionary) -> Dictionary:
	match str(entity.kind):
		"resident":
			var person: Dictionary = residents.people[entity.id]
			var profile := Profiles.profile(person.id)
			var lines: Array = Profiles.card_lines(person, animation_time, residents.people, now_dict(), life)
			if person.id == Cafe.OWNER_ID:
				var pose := Cafe.owner_pose(clock_seconds())
				if not pose.is_empty():
					lines = lines.filter(func(r): return str(r[0]) != "接下来")
					lines.append(["接下来", str(pose.doing)])
				elif Cafe.owner_inside(clock_seconds()):
					lines = lines.filter(func(r): return str(r[0]) != "接下来")
					lines.append(["接下来", "在街角书房吧台后冲煮咖啡、整理新到的书"])
			var loc_tag := "站台" if person.platform else ("街角书房店内" if person.id == Cafe.OWNER_ID and Cafe.owner_inside(clock_seconds()) else ("海边" if person.promenade else "近侧街道"))
			return {"title": profile.name, "subtitle": "居民 · %s" % loc_tag, "rows": lines}
		"cafe":
			var c := clock_seconds()
			var state := "营业中" if Cafe.sign_open(c) else "已打烊"
			var in_n: int = crowd.cafe_indoor_people().size()
			var out_n: int = crowd.cafe_terrace_people().size()
			var guest_txt := "店内 %d 人 · 门口露台 %d 人" % [in_n, out_n] if Cafe.is_open(c) else "打烊休息中"
			return {"title": "街角书房 · 西式独立书店咖啡馆", "subtitle": "海边步道 · 远侧公交站旁",
				"rows": [["状态", state], ["营业时间", "08:00 – 22:00"], ["主理人", Profiles.profile(Cafe.OWNER_ID).name + ("（在吧台）" if Cafe.owner_inside(c) else "")], ["当前顾客", guest_txt], ["建筑与陈设", "古典齿饰挑檐、条纹雨棚、法式窗格与两桌户外遮阳伞"]]}
		"crowd":
			for p in crowd.people:
				if str(p.id) == str(entity.id): return crowd.describe(p, _is_raining())
		"traffic":
			for v in traffic.vehicles:
				if str(v.id) == str(entity.id): return traffic.describe(v)
		"bus":
			return _describe_bus(str(entity.id))
		"metro":
			return _describe_metro()
		"plane":
			for f in aircraft.flights:
				if f.id == entity.id: return Aircraft.describe(f)
		"building":
			return Buildings.describe(int(entity.id), now_dict())
		"pickup":
			return {"title": "私家车 · 先锋纯电 SUV", "subtitle": "停在路边的临时上下客位，双闪", "rows": [["状态", "等家人上车"], ["司机", "住 3 号楼的邻居"], ["路线", "接上人回南山"]]}
		"dog_walker":
			return {"title": "遛狗的邻居", "subtitle": "沿着海边步道来回走", "rows": [["狗", "柴犬，叫豆豆"], ["路线", "公园到公交站"], ["雨天", "照常出门，撑一把小伞"]]}
		"bike_share":
			return {"title": "共享单车停放区", "subtitle": "近侧人行道 · 白线以内",
				"rows": [["可用", "3 辆暖黄单车 · 2 辆青绿单车 · 2 辆天蓝单车"], ["小毛病", "最左边那辆链条掉了，别扫"], ["规矩", "只能停在白线以内"]]}
		"bike_share_metro":
			return {"title": "地铁口单车停放区", "subtitle": "华新站出入口旁 · 通勤接驳",
				"rows": [["已停放", "%d / %d 辆" % [StreetFurniture.metro_parked_count(), StreetFurniture.METRO_BIKE_COUNT]], ["规律", "早晚高峰骑车换乘地铁的人最多"], ["规矩", "停进白线再落锁"]]}
		"kiosk":
			return {"title": "便利店 · 24 小时", "subtitle": "近侧人行道 · 玻璃门上贴着「今日新品」",
				"rows": [["店主", "换班的时候才出来抽根烟"], ["卖什么", "冰水、关东煮、充电宝"], ["门口", "两箱汽水摞着卖，第二箱五折"]]}
		"promenade_bench":
			return {"title": "海边长椅", "subtitle": "面朝深圳湾海面，看潮起潮落，吹着海风",
				"rows": [["常客", "看海的市民和散步的老人"], ["风景", "对岸香港米埔与海湾天际线"], ["提醒", "海风轻抚，请勿攀爬栏杆"]]}
		"vending":
			return {"title": "自动售货机", "subtitle": "海边步道 · 灯还亮着",
				"rows": [["货道", "第三排的乌龙茶卖完了"], ["出货口", "有人落了枚硬币没拿"], ["时间", "下雨天会多卖两瓶热饮"]]}
		"warm_bee":
			return {"title": "暖蜂驿站", "subtitle": "户外劳动者爱心驿站 · 深圳福田",
				"rows": [["状态", "开放中 · 空调 26℃" if _hour_float() >= 6.0 and _hour_float() < 23.0 else "夜间已落卷帘门"], ["服务", "免费饮水、微波炉、手机充电"], ["常客", "外卖骑手、环卫工人、快递小哥"]]}
		"battery_cabinet":
			return {"title": "外卖电动车换电柜", "subtitle": "近侧人行道 · 24 小时自助换电",
				"rows": [["满电仓位", "5 / 8 格可用"], ["节奏", "早午晚高峰 30 秒极速换电"], ["状态", "绿灯满电 · 琥珀灯充电中"]]}
		"breakfast_cart":
			return {"title": "广式肠粉 · 豆浆早餐车", "subtitle": "华新地铁口旁 · 06:00–09:30 出摊",
				"rows": [["招牌", "鸡蛋瘦肉肠、现磨豆浆、糯米鸡"], ["老板娘", "凌晨三点起床磨米浆"], ["状态", "热气腾腾营业中" if _hour_float() >= 6.0 and _hour_float() < 9.6 else "已收档拉下卷帘"]]}
		"dessert_cart":
			return {"title": "老字号糖水小推车", "subtitle": "近侧人行道 · 18:00–23:30 夜经济",
				"rows": [["招牌", "杨枝甘露、陈皮红豆沙、龟苓膏"], ["氛围", "檐下四盏暖黄小灯笼"], ["规律", "下雨天提前收摊"]]}
		"smart_pole":
			return {"title": "深圳智慧灯杆", "subtitle": "福田多功能智能灯杆 · 5G + 环境屏",
				"rows": [["功能", "LED 照明、微气象监测、5G 微基站"], ["状态", "在线运行 · 实时回传温湿度"], ["细节", "夜间随日落自动亮灯"]]}
		"control_room":
			return {"title": "华新站综合车控调度室", "subtitle": "地铁地下神经中枢 · 24 小时微光常亮",
				"rows": [["监控系统", "3×3 CCTV 闭路电视微缩屏实时巡视全站客流"],
					["设备", "综合后备盘（IBP）、行车信号控制台、紧急对讲"],
					["值守", "值班站长与调度员全天候在岗"]]}
		"food_street":
			return {"title": "华强北深铁连廊 · 地下便民食街", "subtitle": "深圳标志性地下城商业 · 连城新天地风貌",
				"rows": [["特色美食", "老字号潮汕鲜牛肉丸 · 广式明炉烧腊 · 港式丝袜奶茶"],
					["市井烟火", "暖黄发光招牌、高汤热汽袅袅、通勤白领简餐"],
					["连通", "地下无缝串联华新地铁枢纽与华强北商业街区"]]}
		"art_atrium":
			return {"title": "中央下沉艺术光庭 · 拓荒牛浮雕墙", "subtitle": "地下文化休憩大厅 · 原木层叠大坐阶",
				"rows": [["艺术图腾", "「深圳特区精神 · 拓荒牛」巨幅锻铜浮雕墙"],
					["空间", "顶部透光天井光柱倾泻，龟背竹室内绿植池环绕"],
					["日常", "市民捧着外带咖啡在阶梯上小憩打卡"]]}
		"smart_library":
			return {"title": "深铁 24h 智慧书吧 & 极客微橱窗", "subtitle": "深圳“图书馆之城”地下驿站 · 华强北极客基因",
				"rows": [["智慧书吧", "暖白通透玻璃书房 · 支持全市自助借还书"],
					["极客盲盒", "电子元器件与极客潮玩文创自动贩卖机"],
					["特色", "深夜为加班通勤者点亮一盏阅读微光"]]}
		"line7_platform":
			return {"title": "深圳地铁 7 号线深埋换乘站台", "subtitle": "地下三层深埋轨行区 · 标识色：深蓝",
				"rows": [["运行区段", "西丽湖 ⇄ 太安（途经华强北、车公庙、皇岗口岸）"],
					["换乘", "通过双向扶梯与上方 3 号线实行错峰换乘"],
					["设施", "全高全封闭屏蔽门 · 抛光石材地砖清晰倒影"]]}
		"deng_billboard":
			return {"title": "邓小平巨幅宣传画", "subtitle": "深圳地标 · 荔枝公园大剧院旁 · 见证特区奇迹",
				"rows": [["题词", "坚持党的基本路线一百年不动摇"], ["历史", "始立于 1992 年 · 2004 第四版真实画作还原"], ["眼前", "深南中路荔枝公园广场，正对大剧院与地王大厦天际线"]]}
		"coastal_bird_deck":
			return {"title": "深圳湾水上观鸟栈台", "subtitle": "海边生态木栈台 · 面朝红树林湿地",
				"rows": [["今日记录", "黑脸琵鹭 3 只 · 白鹭 12 只"], ["设施", "防腐木错层栈道 · 配备高倍单筒观鸟镜"], ["生态", "近赏红树秋茄湿地，候鸟在浅滩觅食"]]}
		"bird_deck":
			return {"title": "深圳湾水上观鸟栈台", "subtitle": "海边生态木栈台 · 面朝红树林湿地",
				"rows": [["今日记录", "黑脸琵鹭 3 只 · 白鹭 12 只"], ["设施", "防腐木错层栈道 · 配备高倍单筒观鸟镜"], ["生态", "近赏红树秋茄湿地，候鸟在浅滩觅食"]]}
		"water_lifebuoy":
			return {"title": "直饮水机 & 救生圈架", "subtitle": "深圳湾公园标准便民设施",
				"rows": [["直饮水", "已过滤可直饮 · 今日取水 120 次"], ["安全", "配备橙白反光救生圈"], ["维护", "市政巡检正常"]]}
		"chess_table":
			return {"title": "树下象棋摊", "subtitle": "海边步道 · 14:00–18:00 晴天开局",
				"rows": [["局势", "红方将军 · 围观支招中"], ["战绩", "今天 3 胜 2 负"], ["规矩", "落子无悔，下雨自动散场"]]}
		"dropoff":
			return {"title": "网约车 · 极速先锋轿跑", "subtitle": "刚在路口靠边停下，乘客下车",
				"rows": [["状态", "临时停靠，双闪已开"], ["司机", "等你关车门"], ["下一程", "回科技园"]]}
		"bbq_cart":
			return bbq.describe_cart(clock_seconds())
		"bbq_boss":
			return bbq.describe_boss(clock_seconds())
		"bbq_diner":
			return bbq.describe_diner(int(entity.id))
	return {"title": "", "subtitle": "", "rows": []}

func _describe_bus(vehicle: String) -> Dictionary:
	var phase := Transit.phase(vehicle, animation_time)
	var status := "进站中" if phase < 25.0 else ("停靠%s，开门上下客" % MetroLine.station() if phase < 33.0 else "驶离，前往下一站")
	var aboard := 0
	for person in residents.people:
		if person.state == "onboard" and person.vehicle == vehicle: aboard += 1
	var load := aboard + int(clampf(Traffic.density(_hour_float()) * 2.2, 4.0, 40.0))
	var headway := int(Schedule.headway(vehicle, Transit.clock) / 60.0)
	return {"title": "3 路公交 · 纯电双门客车", "subtitle": "开往%s" % ("华强北、东门方向" if vehicle == "near_bus" else "福田中心区、香蜜湖方向"),
		"rows": [["状态", status], ["车上", "约 %d 人%s" % [load, "，很挤" if load > 30 else ""]], ["发车间隔", "约 %d 分钟" % headway], ["车牌", "粤B·D%04dx" % (1234 if vehicle == "near_bus" else 6789)]]}

func _describe_metro() -> Dictionary:
	var peak := Schedule.is_peak(Transit.clock)
	return {"title": "地铁 %s" % MetroLine.line(), "subtitle": "往%s · 6 节编组 · 模拟时刻" % MetroLine.toward(),
		"rows": [["状态", _metro_status()], ["下一站", MetroLine.next_stop()], ["车厢", "早晚高峰，很挤" if peak else "有空座"], ["发车间隔", "约 %d 分钟" % int(Schedule.headway("metro", Transit.clock) / 60.0)]]}

func _fill_card_info(info: Dictionary) -> void:
	_card_title.text = MetroLine.localize(str(info.title))
	_card_subtitle.text = ("已固定 · " if pinned else "") + MetroLine.localize(str(info.subtitle))
	_card_hint.text = "点空白处取消固定" if pinned else "点击可固定信息卡"
	var rows: Array = info.rows
	var keys := "|".join(rows.map(func(r): return str(r[0])))
	if keys != _card_keys:
		_card_keys = keys
		for child in _card_grid.get_children(): child.queue_free()
		for row in rows:
			var name_label := Label.new()
			name_label.text = str(row[0])
			name_label.add_theme_font_size_override("font_size", 17)
			name_label.add_theme_color_override("font_color", Color(0.62, 0.68, 0.78))
			name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			_card_grid.add_child(name_label)
			var value := Label.new()
			value.add_theme_font_size_override("font_size", 18)
			var highlight := str(row[0]) in ["接下来", "目的地", "任务"]
			value.add_theme_color_override("font_color", Color(1.0, 0.6, 0.42) if highlight else Color(0.94, 0.92, 0.88))
			value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			value.custom_minimum_size = Vector2(300, 0)
			_card_grid.add_child(value)
	var values := _card_grid.get_children().filter(func(c): return not c.is_queued_for_deletion())
	for i in range(rows.size()):
		if i * 2 + 1 < values.size(): values[i * 2 + 1].text = MetroLine.localize(str(rows[i][1]))
func _fill_card(person: Dictionary) -> void:
	_fill_card_info(_describe({"kind": "resident", "id": person.id}))
func _panel_box(fill: Color, border: Color, radius := 6) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	box.anti_aliasing = true
	return box

func _panel_theme() -> Theme:
	# Match the dark translucent panel instead of Godot's stock grey widgets.
	var theme := Theme.new()
	if _ui_font:
		theme.default_font = _ui_font
	var text := Color(0.93, 0.9, 0.86)
	var muted := Color(1, 1, 1, 0.07)
	for type in ["OptionButton", "Button"]:
		theme.set_stylebox("normal", type, _panel_box(muted, Color(1, 1, 1, 0.10)))
		theme.set_stylebox("hover", type, _panel_box(Color(1, 1, 1, 0.13), Color(1.0, 0.8, 0.6, 0.35)))
		theme.set_stylebox("pressed", type, _panel_box(Color(1, 1, 1, 0.18), Color(1.0, 0.8, 0.6, 0.5)))
		theme.set_stylebox("hover_pressed", type, _panel_box(Color(1, 1, 1, 0.18), Color(1.0, 0.8, 0.6, 0.5)))
		theme.set_stylebox("focus", type, StyleBoxEmpty.new())
		theme.set_color("font_color", type, text)
		theme.set_color("font_hover_color", type, Color.WHITE)
		theme.set_color("font_pressed_color", type, Color.WHITE)
		theme.set_color("font_focus_color", type, text)
		theme.set_font_size("font_size", type, 18)
	var popup := _panel_box(Color(0.05, 0.07, 0.12, 0.97), Color(1, 1, 1, 0.12), 8)
	popup.set_content_margin_all(6)
	theme.set_stylebox("panel", "PopupMenu", popup)
	theme.set_stylebox("hover", "PopupMenu", _panel_box(Color(1.0, 0.75, 0.55, 0.16), Color(0, 0, 0, 0), 4))
	theme.set_color("font_color", "PopupMenu", text)
	theme.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	theme.set_font_size("font_size", "PopupMenu", 18)
	theme.set_constant("v_separation", "PopupMenu", 12)
	theme.set_constant("separation", "VBoxContainer", 8)
	return theme

func _sync_panel_scroll_height() -> void:
	if not _settings_scroll or not _settings_box:
		return
	if not _settings_box.visible:
		_settings_scroll.custom_minimum_size.y = 0
		_position_vinyl(false)
		return
	var view := get_viewport_rect().size
	var shown := _display_rect_animated(view, BACKDROP.get_size())
	var art_bottom := minf(view.y, shown.end.y)
	var vinyl_reserve := 110.0 if (vinyl_enabled and hud_visible) else 0.0
	var max_h := clampf(minf(view.y - 190.0 - vinyl_reserve, art_bottom - 190.0 - vinyl_reserve), 110.0, 520.0)
	_settings_scroll.custom_minimum_size.y = max_h
	_position_vinyl(false)

func set_vinyl_enabled(on: bool) -> void:
	vinyl_enabled = on
	if _vinyl_select:
		_vinyl_select.select(0 if vinyl_enabled else 1)
	_save_display_settings()
	_sync_panel_scroll_height()
	_position_vinyl(true)

func _position_vinyl(animated: bool = false) -> void:
	if not _vinyl:
		return
	var show_vinyl := hud_visible and vinyl_enabled
	_vinyl.visible = show_vinyl
	if not show_vinyl:
		return
	var view := get_viewport_rect().size
	var sc := SkyHudScript.compute_scale(view)
	_vinyl.set_ui_scale(sc)
	var shown := _display_rect_animated(view, BACKDROP.get_size())
	var y_max := minf(view.y, shown.end.y) - 12.0
	var target_y := 16.0
	if panel_visible and _panel and _panel.visible:
		target_y = _panel.position.y + _panel.size.y + 12.0
	var full_h := roundf(VinylPlayerScript.BASE_H * sc)
	var use_mini := (target_y + full_h > y_max) and (panel_visible and _panel and _panel.visible)
	_vinyl.set_mini_mode(use_mini)
	target_y = minf(target_y, maxf(16.0, y_max - _vinyl.size.y))
	if animated:
		if _vinyl_tween: _vinyl_tween.kill()
		_vinyl_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_vinyl_tween.tween_property(_vinyl, "position", Vector2(16.0, target_y), 0.22)
	else:
		_vinyl.position = Vector2(16.0, target_y)

func _exit_tree() -> void:
	if _now_playing:
		_now_playing.stop()

func _build_sky_hud() -> void:
	_hud = SkyHudScript.new()
	_hud.build(self, _ui_font, get_viewport_rect().size)

func _sky_band_height() -> float:
	if display_mode != "panorama":
		return -1.0
	var view := get_viewport_rect().size
	var shown := _display_rect(view, BACKDROP.get_size(), display_mode)
	return shown.position.y

func _on_viewport_size_changed() -> void:
	_sync_panel_scroll_height()
	if _hud:
		_hud.rescale(get_viewport_rect().size, _sky_band_height())
		_refresh_hud()

func _refresh_hud() -> void:
	if not _hud:
		return
	var demo_now := now_dict()
	var sun := Env.sun(demo_now)
	var sun_elev := float(sun.get("elevation", 20.0))
	var daylight := Env.daylight(sun_elev)
	var w_code := weather_override if weather_override >= 0 else (int(weather.code) if not weather.is_empty() else -1)
	var w_name := _weather_name(w_code) if w_code >= 0 else ""
	var view := get_viewport_rect().size
	var base_sz := BACKDROP.get_size()
	var shown := _display_rect_animated(view, base_sz)
	var sc_layout := SkyClockScript.layout(sky_clock_mode, view, shown, base_sz)
	_hud.rescale(view, _sky_band_height())
	_hud.refresh({
		"visible": hud_visible,
		"hide_clock": bool(sc_layout.get("hud_hide_clock", false)),
		"hour": int(demo_now.hour),
		"minute": int(demo_now.minute),
		"second": int(demo_now.second),
		"demo": clock_override >= 0.0 or weather_override >= 0,
		"weather_code": w_code,
		"weather_name": w_name,
		"weather_demo": weather_override >= 0,
		"temp": float(weather.get("temperature", 0.0)),
		"temp_known": not weather.is_empty() and weather_override < 0,
		"weather_status": weather_status,
		"daylight": daylight,
		"sun_elevation": sun_elev,
		"display_mode": display_mode,
	})

func set_sky_clock_mode(mode: String) -> void:
	var m := mode if mode in SkyClockScript.MODES else "monolith"
	sky_clock_mode = m
	if _sky_clock_select:
		_sky_clock_select.select(maxi(0, SkyClockScript.MODES.find(sky_clock_mode)))
	_save_display_settings()
	_refresh_hud()
	queue_redraw()

func _set_hud_visible(shown: bool) -> void:
	hud_visible = shown
	if _hud_select:
		_hud_select.select(0 if hud_visible else 1)
	_save_display_settings()
	_refresh_hud()
	_sync_panel_scroll_height()
	_position_vinyl(true)

func set_chrome_visible(shown: bool, animated: bool = false) -> void:
	hud_visible = shown
	if _hud_select:
		_hud_select.select(0 if hud_visible else 1)
	_refresh_hud()
	if animated:
		_set_panel_visible(shown)
		return
	if _panel_tween:
		_panel_tween.kill()
	panel_visible = shown
	if _panel:
		_panel.modulate.a = 1.0 if shown else 0.0
		_panel.position.y = 16.0
		_panel.visible = shown
	_position_vinyl(false)

func _set_panel_visible(shown: bool) -> void:
	panel_visible = shown
	if _panel_tween: _panel_tween.kill()
	_panel.visible = true
	_panel_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_panel_tween.tween_property(_panel, "modulate:a", 1.0 if shown else 0.0, 0.22)
	_position_vinyl(true)
	_panel_tween.parallel().tween_property(_panel, "position:y", 16.0 if shown else 8.0, 0.22)
	if not shown: _panel_tween.tween_callback(_panel.hide)

func _process(delta: float) -> void:
	elapsed += delta
	animation_time += delta
	# Eased setting transitions (see the display/clock/grid state above).
	if _display_anim < 1.0: _display_anim = minf(1.0, _display_anim + delta / DISPLAY_ANIM_TIME)
	if _clock_anim < 1.0: _clock_anim = minf(1.0, _clock_anim + delta / CLOCK_ANIM_TIME)
	if _people_fade < 1.0: _people_fade = minf(1.0, _people_fade + delta / 0.2)
	Transit.clock = clock_seconds()
	Transit.advance_metro_call(delta)
	_station_light = move_toward(_station_light, 1.0 if _station_open() else 0.0, delta / 4.0)
	_escalator_time += delta * _station_light
	residents.station_shift = _current_station_shift()
	# Tell the crowd where the open doors will be, so boarders walk to the right spot.
	var door_width := float(BACKDROP.get_width())
	crowd.bus_door_near_x = _bus_x(Transit.phase("near_bus", animation_time), door_width, true) + 170.0 * 0.59
	crowd.bus_door_far_x = _bus_x(Transit.phase("far_bus", animation_time), door_width, false) + 160.0 * 0.41
	if _now_playing and _vinyl and _vinyl.visible:
		_vinyl.update_snapshot(_now_playing.snapshot())
	var hour := _hour_float()
	var drop_s := _dropoff_state(door_width)
	var drop_open: bool = float(drop_s.get("door", 0.0)) >= 0.5
	if drop_open and not _last_dropoff_open:
		crowd.spawn_rideshare(hour, residents.station_shift, float(drop_s.car_x) + DROPOFF_DOOR_DX)
	_last_dropoff_open = drop_open
	residents.step(delta, animation_time, _is_raining(), int(hour))
	traffic.step(delta, hour, BACKDROP.get_width(), _traffic_obstacles())
	crowd.step(delta, hour, BACKDROP.get_width(), [StationRoutes.access_x(true, residents.station_shift)], _is_raining(),
		{"shift": residents.station_shift, "far_x": CAFE_DOOR_X, "cafe_open": Cafe.is_open(clock_seconds()), "open": _station_open()}, animation_time)
	var v_rect := get_viewport_rect().size
	var shown_rect := _display_rect_animated(v_rect, BACKDROP.get_size())
	var vis_sc := shown_rect.size.x / BACKDROP.get_size().x
	var vis_l := maxf(0.0, -shown_rect.position.x / vis_sc) if vis_sc > 0.0 else 0.0
	var vis_r := minf(float(BACKDROP.get_width()), (v_rect.x - shown_rect.position.x) / vis_sc) if vis_sc > 0.0 else float(BACKDROP.get_width())
	bbq.step(delta, clock_seconds(), vis_l, vis_r, _is_raining())
	aircraft.step(delta, BACKDROP.get_width(), float(env.get("wind", 10.0)))
	vehicle_fx.step(delta, _collect_vehicle_fx_entries(float(BACKDROP.get_width())), _is_raining(), float(env.get("wind", 10.0)))
	life.observe(residents.people, {"clock": clock_seconds(), "raining": _is_raining(), "weather_code": _visual_weather_code(), "today": now_dict(), "hour": int(hour)}, delta)
	_blend_weather(delta)
	_sync_weather_effects()
	_update_hover(delta)
	if _lights: _lights.queue_redraw()
	_sync_pixel_grid()
	settings_timer += delta
	time_until_refresh -= delta
	queue_redraw()
	if settings_timer >= 2.0:
		settings_timer = 0.0
		_load_display_mode()
	if time_until_refresh <= 0.0 and not request_in_flight:
		_request_weather()
	if elapsed >= 1.0:
		elapsed = 0.0
		_update_panel()
		_refresh_hud()
		queue_redraw()

var draw_usec := 0   # CPU time of the last _draw (performance checks)

func _draw() -> void:
	var draw_start := Time.get_ticks_usec()
	_hit_boxes.clear()
	_phone_glows.clear()
	var size := get_viewport_rect().size
	var image_size := BACKDROP.get_size()
	var target := _display_rect_animated(size, image_size)
	if _backdrop: _update_environment()
	draw_set_transform(target.position, 0.0, target.size / image_size)
	_px_scale_vec = target.size / image_size
	_px_scale = _px_scale_vec.x
	_px_origin = target.position
	if not hovered.is_empty() and str(hovered.get("kind", "")) == "building":
		var b_rect: Variant = Buildings.box(int(hovered.id))
		if b_rect is Rect2:
			var br := b_rect as Rect2
			var pulse := 0.75 + 0.25 * sin(animation_time * 3.8)
			draw_rect(br.grow(1.2), Color(1.0, 0.84, 0.56, 0.42 * pulse), false, 1.2)
	# 0. Fit-mode underground B3-B5 cutaway (strictly 0 draw area in panorama/fill/sky!)
	Underground.draw_cutaway(self, _screen_font, animation_time, _station_light, size, target, image_size)
	# 1. Sky aircraft, migratory birds & road surface markings
	_draw_aircraft()
	StreetFurniture.draw_migratory_birds(self, animation_time, _hour_float(), weather_weights.rain)
	_draw_road_edges(image_size.x)
	_draw_bus_bays()
	# 2. Underground station cutaway (y = 564..724) + escalators BEFORE ground slab & entrance pavilion!
	_draw_station_interior(image_size.x)
	_draw_station_screens()
	_draw_metro_train_and_doors(image_size)
	_draw_metro_doorway_riders(true)
	_draw_platform_glass(image_size.x)
	_draw_people(true, false)
	_draw_crowd_platform()
	_draw_metro_doorway_riders(false)
	_draw_compact_escalators()
	# 3. Concrete ground slab (y = 554..564) & shaft lintel: opaquely hides upper escalator landing below sidewalk!
	_draw_ground_slab(image_size.x, _current_station_shift())
	# 4. Far-shore park (y = 362..446): water -> shore & railing -> 3D trees -> fenced court & picnics
	var view := get_viewport_rect().size
	var shown := _display_rect_animated(view, BACKDROP.get_size())
	var park_x0 := maxf(0.0, (-shown.position / (shown.size / BACKDROP.get_size())).x - 40.0)
	var park_x1 := minf(image_size.x, ((view - shown.position) / (shown.size / BACKDROP.get_size())).x + 40.0)
	var vis_right := minf(image_size.x, ((view - shown.position) / (shown.size / BACKDROP.get_size())).x)
	Park.draw_park(self, _screen_font, animation_time, env.get("lamps", 0.0), park_x0, park_x1, _hour_float(), weather_weights.snow, weather_weights.rain)
	for box in Park.park_hit_boxes(_hour_float()):
		_hit_boxes.append(box)
	if Park.dog_walker_visible(_hour_float()):
		var dog_walk := Park.dog_walker_anchor(animation_time)
		if dog_walk.x > -20.0 and dog_walk.x < vis_right:
			_hit_boxes.append({"kind": "dog_walker", "id": "dog_walker", "rect": Rect2(dog_walk.x - 16.0, dog_walk.y - 30.0, 34.0, 31.0)})
	# 5. Far promenade sidewalk (y = 446..480): shelter, café, BBQ cart, Y-sorted walkers, THEN curbside flowerbeds!
	_draw_promenade_people(vis_right)
	StreetDetails.draw_far_curb_planters(self, animation_time)
	# 6. Surface road traffic, median barrier, 3D wheels & dust/wind VFX (y = 481..535),
	#    strictly BEHIND the near-sidewalk subway entrance pavilion & bus shelter!
	_draw_traffic(image_size)
	# 7. Passersby walking behind the subway entrance pavilion, then the subway pavilion,
	#    near-sidewalk furniture, planters & bus shelter.
	_draw_near_sidewalk_people(true)
	_draw_subway_pavilion()
	_draw_near_curb_furniture()
	# 8. Near sidewalk pedestrians, cyclists & rideshare alighting passenger Y-sorted cleanly in front.
	_draw_near_sidewalk_people(false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_usec = Time.get_ticks_usec() - draw_start

# Thunderstorms: a strike every ~15 s at a pseudo-random moment and place in
# the visible sky. The bolt itself is drawn by backdrop.gdshader in sky pixels
# only, so it lands behind the skyline (and shows in the bay). The thunder
# follows 1.3 s later; some of the women out on the street jump at it.
const THUNDER_DELAY := 1.3
const STRIKE_PERIOD := 15.0
# Residents whose look is a woman (tools/gen_real_people.py LOOKS order).
const FEMALE_RESIDENTS := [2, 3, 5, 6, 9, 11, 13, 15]

static func _hash01(v: float) -> float:
	return fposmod(sin(v * 12.9898 + 4.1) * 43758.5453, 1.0)

func _lightning() -> Dictionary:
	if _visual_weather_code() not in [95, 96, 99] or weather_weights.rain < 0.05: return {}
	var k := floorf(animation_time / STRIKE_PERIOD)
	var start := k * STRIKE_PERIOD + _hash01(k) * 8.0
	if animation_time < start:
		k -= 1.0
		start = k * STRIKE_PERIOD + _hash01(k) * 8.0
	return {"k": k, "since": animation_time - start, "x": 640.0 + _hash01(k + 0.5) * 900.0, "end": 255.0 + _hash01(k + 0.25) * 75.0}

func _lightning_flash(bolt: Dictionary) -> float:
	if bolt.is_empty(): return 0.0
	var since: float = bolt.since
	if since > 0.6: return 0.0
	# Real strikes flicker: a bright flash, a brief dip, then a weaker return stroke.
	var flash := exp(-since * 22.0) + 0.55 * exp(-pow((since - 0.16) * 30.0, 2.0))
	return clampf(flash, 0.0, 1.0) * weather_weights.rain

# 0..1 jump of a startled person (key: resident id, or 1000 + crowd id).
func _startle(key: int) -> float:
	var bolt := _lightning()
	if bolt.is_empty(): return 0.0
	var t: float = float(bolt.since) - THUNDER_DELAY
	if t < 0.0 or t > 0.9: return 0.0
	if _hash01(float(key) * 1.37 + float(bolt.k) * 7.1) > 0.45: return 0.0
	return sin(PI * t / 0.9)

func _draw_startle(pos: Vector2, scale: float, amount: float) -> void:
	# Hands flung up and a yellow "!" above the head.
	if amount < 0.05: return
	var lift := 3.0 + 4.0 * amount
	for side in [-1.0, 1.0]:
		draw_line(pos + Vector2(side * 3.0, -23.0) * scale, pos + Vector2(side * 6.5, -23.0 - lift) * scale, Color("e2b296"), 1.4 * scale)
	var mark := pos + Vector2(7.0, -41.0 - 2.0 * amount) * scale
	draw_rect(Rect2(mark, Vector2(1.6, 4.0) * scale), Color(1.0, 0.82, 0.2, amount))
	draw_rect(Rect2(mark + Vector2(0, 5.0) * scale, Vector2(1.6, 1.4) * scale), Color(1.0, 0.82, 0.2, amount))

func _draw_lightning(canvas: CanvasItem, size: Vector2, target: Rect2) -> void:
	# Ground and street light up with the flash (the bolt is in the sky shader).
	var flash := _lightning_flash(_lightning())
	if flash <= 0.002: return
	var ground_y := clampf(target.position.y + target.size.y * 560.0 / 724.0, 0.0, size.y)
	canvas.draw_rect(Rect2(0, 0, size.x, ground_y), Color(0.75, 0.83, 1.0, 0.16 * flash))

func _sync_weather_effects() -> void:
	if not _weather: return
	if not is_processing(): _blend_weather(INF)
	var code := _visual_weather_code()
	var material := _weather.material as ShaderMaterial
	var target := _display_rect_animated(get_viewport_rect().size, BACKDROP.get_size())
	material.set_shader_parameter(&"scene_origin", target.position)
	material.set_shader_parameter(&"scene_scale", target.size / BACKDROP.get_size())
	material.set_shader_parameter(&"time", animation_time)
	material.set_shader_parameter(&"rain", weather_weights.rain)
	material.set_shader_parameter(&"snow", weather_weights.snow)
	material.set_shader_parameter(&"fog", weather_weights.fog)
	material.set_shader_parameter(&"rain_density", weather_weights.get("rain_density", 0.4))
	material.set_shader_parameter(&"wind", weather_weights.get("wind", 0.2))
	# Nothing falls under the two shelter roofs.
	material.set_shader_parameter(&"shelter_a", Vector4(990, 476, 1180, 557))
	material.set_shader_parameter(&"shelter_b", Vector4(Residents.FAR_SHELTER_X, FAR_SHELTER_TOP + 2.0, Residents.FAR_SHELTER_X + 148.0, 481))
	_weather.visible = weather_weights.rain + weather_weights.snow + weather_weights.fog > 0.002
	_weather.queue_redraw()

func _weather_targets() -> Dictionary:
	var code := _visual_weather_code()
	var target_density := 0.22 if code in [51, 53, 55, 56, 57] else (0.4 if code in [61, 63, 80, 81] else 0.6)
	var wind_kmh: float = float(weather.get("wind", 10.0)) if weather_override < 0 else 12.0
	var target_wind := clampf(wind_kmh / 60.0, 0.05, 0.45)
	return {
		"rain": 1.0 if _is_raining() else 0.0,
		"snow": 1.0 if _is_snowing() else 0.0,
		"fog": 1.0 if code in [45, 48] else 0.0,
		"clouds": 1.0 if code in [1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99] else 0.0,
		"overcast": 1.0 if _is_raining() or _is_snowing() or code in [3, 45, 48] else 0.0,
		"wind": target_wind,
		"rain_density": target_density,
	}

func _blend_weather(delta: float) -> void:
	# About 2.5 s to settle: changes read as weather moving in, not a cut.
	var targets := _weather_targets()
	targets["cover"] = _cloud_target()
	var step := 1.0 - exp(-delta * 1.8) if is_finite(delta) else 1.0
	for key in targets:
		var value: float = lerpf(weather_weights[key], targets[key], step)
		weather_weights[key] = targets[key] if absf(value - targets[key]) < 0.002 else value

func _metro_status() -> String:
	# Platform display driven by the simulated timetable of the chosen line.
	if not Transit.in_service_now("metro"):
		var first := Schedule.first_arrival("metro")
		return "今日运营结束 首班 %02d:%02d" % [int(first / 3600.0), int(fposmod(first, 3600.0) / 60.0)]
	var phase := Transit.phase("metro", animation_time)
	if phase < 19.0: return "列车进站 往%s" % MetroLine.toward()
	if phase < 42.0: return "列车停站 请先下后上"
	if phase < 61.0: return "列车驶离"
	var wait := Transit.metro_arrival_now(animation_time)
	return "下一班 %d分%02d秒" % [wait / 60, wait % 60] if wait >= 60 else "下一班 %d秒" % wait

# Lights stay on from 15 min before the first train to 15 min after the last.
func _station_open() -> bool:
	if not Transit.scheduled: return true
	var c := clock_seconds()
	return Schedule.in_service("metro", c) or Schedule.in_service("metro", c - 900.0) or Schedule.in_service("metro", c + 900.0)

func _station_lights() -> float:
	return _station_light

func _draw_station_interior(width: float) -> void:
	Station.draw_interior(self, width)

func _draw_station_screens() -> void:
	var now := now_dict()
	var clock := "%02d:%02d" % [now.hour, now.minute]
	for x in [828, 1190]:
		draw_rect(Rect2(x - 2, 578, 158, 31), Color("3b4c55"))
		draw_rect(Rect2(x, 580, 154, 27), Color("162b37"))
		draw_rect(Rect2(x, 580, 3, 27), MetroLine.colour())
		draw_string(_screen_font, Vector2(x + 8, 592), "%s  %s  %s" % [MetroLine.line(), MetroLine.station(), MetroLine.station_en()], HORIZONTAL_ALIGNMENT_LEFT, 142, 10, Color("f0f3ec"))
		draw_string(_screen_font, Vector2(x + 8, 603), clock + "  " + _metro_status(), HORIZONTAL_ALIGNMENT_LEFT, 142, 8, Color("e9d599"))

func _draw_platform_glass(width: float) -> void:
	Station.draw_glass(self, width, animation_time, _screen_font)

const FAR_SHELTER_TOP := 413.0
const FAR_WALK_Y := 473.0

func _draw_promenade_people(vis_right: float) -> void:
	# Waterfront bus shelter (bottom y = 475, bench at y = 471.5)
	var x: float = Residents.FAR_SHELTER_X
	draw_rect(Rect2(x + 14, FAR_SHELTER_TOP + 10, 118, 50), Color(0.26, 0.43, 0.48, 0.10))
	draw_texture_rect_region(Art.smooth(SHELTER_ART), Rect2(x, FAR_SHELTER_TOP, 148, 62), SHELTER_SOURCE)
	_draw_bus_screen(Rect2(x + 69, FAR_SHELTER_TOP + 13, 59, 20), Transit.bus_arrival_for("far_bus", animation_time), true)
	# Western street-corner bookshop café: interior -> storefront glass -> tucked terrace seats (y = 470.8)
	var clock := clock_seconds()
	var indoor_guests: Array = crowd.cafe_indoor_people()
	var door_open := Cafe.door_opening(clock, crowd.people)
	Cafe.draw_interior(self, _screen_font, clock, animation_time, indoor_guests)
	Cafe.draw_exterior(self, _screen_font, clock, animation_time, door_open)
	_hit_boxes.append({"kind": "cafe", "id": 0, "rect": Rect2(Cafe.X0, Cafe.TOP, Cafe.X1 - Cafe.X0, Cafe.FLOOR - Cafe.TOP)})
	if Cafe.owner_inside(clock):
		_hit_boxes.append({"kind": "resident", "id": Cafe.OWNER_ID, "rect": Rect2(GLASS_BARISTA_X - 8.0, Cafe.FLOOR - 30.0, 16.0, 28.0)})
	for ig in indoor_guests:
		_hit_boxes.append({"kind": "crowd", "id": ig.id, "rect": Rect2(float(ig.x) - 6.0, Cafe.FLOOR - 22.0, 12.0, 21.0)})
	_draw_cafe_terrace_guests()
	var owner_pose := Cafe.owner_pose(clock)
	# Promenade benches face Shenzhen Bay sea (seen from behind using SHELTER_BACK_ART)
	var p_hour := _hour_float()
	var p_rain := float(weather_weights.rain)
	StreetFurniture.draw_far_promenade(self, _screen_font, SHELTER_BACK_ART, animation_time, p_hour, p_rain)
	for box in StreetFurniture.far_hit_boxes(p_hour, p_rain):
		_hit_boxes.append(box)
	# The BBQ tricycle parks at the promenade kerb (y ~= 471.5) while its owner
	# unloads. Draw it BEFORE the Y-sorted walkers: a pedestrian closer to the
	# camera must cover the cart, never the other way round.
	bbq.draw(self, _screen_font, clock, animation_time, vis_right, CROWD_SHEETS, CROWD_STAND, _hit_boxes, _phone_glows)
	# Collect & Y-sort all promenade walkers so depth overlaps are 100% consistent
	var actors: Array = []
	for person in residents.people:
		if not person.promenade or person.state in ["onboard", "car_onboard", "boarding", "alighting"]: continue
		if person.id == Cafe.OWNER_ID:
			if not owner_pose.is_empty():
				actors.append({"y": FAR_WALK_Y - 3.0, "type": "owner", "p": person})
			elif not Cafe.owner_inside(clock):
				actors.append({"y": _crossing_y(person, FAR_WALK_Y, 492.0), "type": "res", "p": person})
			continue
		var py := FAR_WALK_Y - 1.4 if person.state in ["wait_bus", "shelter", "stand_up"] else (FAR_WALK_Y - 0.6 + float(int(person.id) % 3) * 0.7)
		py = _crossing_y(person, py, 492.0)
		actors.append({"y": py, "type": "res", "p": person})
	for cp in crowd.people:
		if not cp.promenade or cp.stage not in ["walk", "wait_bus", "missed_bus"]: continue
		var cy := FAR_WALK_Y - 1.4 if cp.stage in ["wait_bus", "missed_bus"] else (FAR_WALK_Y - 0.6 + float(int(cp.lane)) * 0.7)
		actors.append({"y": cy, "type": "crowd", "p": cp})
	actors.sort_custom(func(a, b): return float(a.y) < float(b.y))
	for item in actors:
		if item.type == "owner":
			_draw_cafe_owner(item.p, owner_pose)
		elif item.type == "res":
			_draw_resident(item.p, float(item.y), 0.78)
		else:
			var cp: Dictionary = item.p
			var pos := Vector2(float(cp.x), float(item.y))
			var alpha := 1.0
			if cp.trip == "from_metro": alpha = clampf(absf(float(cp.x) - float(cp.spawn_x)) / 14.0, 0.0, 1.0)
			_draw_crowd_person(cp, pos, 0.78, alpha, cp.stage != "walk")
			if _is_raining() and cp.umbrella and alpha > 0.5 and cp.stage != "wait_bus":
				_draw_umbrella(pos + Vector2(0, -34 * 0.78), 0.78, cp.id, 1.0)
			if cp.stage == "wait_bus":
				var w_mode: String = ["book", "phone", "book"][int(cp.seed) % 3]
				var w_glow := ActorPoses.draw_waiting_prop(self, pos, 0.78, int(cp.id), w_mode, animation_time, Transit.bus_arrival_for("far_bus", animation_time) <= 6, int(cp.dir))
				if w_glow != Vector2.ZERO: _phone_glows.append(w_glow)
			if cp.stage == "missed_bus":
				ActorPoses.draw_missed_mood(self, pos, 0.78, int(cp.id), float(cp.get("mood_t", 0.0)))

const GLASS_BARISTA_X := 900.0

func _draw_cafe_terrace_guests() -> void:
	for p in crowd.cafe_terrace_people():
		var st := str(p.get("stage", ""))
		if st == "cafe_terrace_walk":
			_draw_crowd_person(p, Vector2(float(p.x), FAR_WALK_Y - 1.8), 0.76, 1.0, false)
		else:
			var seat_idx := int(p.get("cafe_seat", 0))
			var facing := 1 if (seat_idx % 2 == 0) else -1
			var pos := Vector2(float(p.x), 471.2)
			var sheet: Texture2D = CROWD_STAND[int(p.sheet)]
			var tex: Texture2D = Art.smooth(sheet) if facing > 0 else _flip(sheet)
			var src := Rect2(0.0 if facing > 0 else float(sheet.get_width() - 54), float(int(p.row) * 72), 54.0, 38.0)
			var sc := 0.72
			var nod := sin(animation_time * 1.4 + float(int(p.id))) * 0.25
			if _is_hovered("crowd", p.id): _draw_mark(pos, sc)
			draw_rect(Rect2(pos.x - 2.0, pos.y - 7.2, 4.5 * float(facing), 2.2), Color("2f3948"))
			draw_rect(Rect2(pos.x + float(facing) * 2.2, pos.y - 5.8, 1.8, 4.8), Color("27303d"))
			draw_texture_rect_region(tex, Rect2(pos.x - 13.0 * sc, pos.y - 24.5 * sc + nod, 27.0 * sc, 19.0 * sc), src)
			_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(pos.x - 9.0, pos.y - 22.0, 18.0, 22.0)})

func _draw_far_bus_riders() -> void:
	for person in residents.people:
		if not person.promenade or person.state not in ["boarding", "alighting"]: continue
		var y := _crossing_y(person, FAR_WALK_Y, 492.0)
		_draw_resident(person, y, 0.78)
	for p in crowd.people:
		if not p.promenade or p.stage not in ["board_bus", "alight_bus"]: continue
		var t := clampf(float(p.get("board_t", 0.0)), 0.0, 1.0)
		var y := lerpf(FAR_WALK_Y, 492.0, smoothstep(0.0, 0.55, t)) - 2.5 * smoothstep(0.4, 0.65, t)
		var sc := 0.78 * (1.0 - 0.12 * smoothstep(0.5, 1.0, t))
		var alpha := 1.0 - smoothstep(0.58, 1.0, t)
		_draw_crowd_person(p, Vector2(p.x, y), sc, alpha, false)

func _draw_metro_doorway_riders(inside_glass: bool) -> void:
	for person in residents.people:
		if not person.platform or person.promenade or person.state not in ["boarding", "alighting"]: continue
		var inside := _inside_amount(person)
		if (inside > 0.45) != inside_glass: continue
		var y: float = _crossing_y(person, Station.WALK_Y + float(int(person.id) % 2) * 3.0, Station.BOARD_Y)
		_draw_resident(person, y, 1.0)
	for p in crowd.people:
		if p.stage not in ["board_metro", "alight_metro"]: continue
		var t := clampf(float(p.get("board_t", 0.0)), 0.0, 1.0)
		if (t > 0.45) != inside_glass: continue
		var stand_y: float = Station.WALK_Y + float(int(p.lane) % 2) * 3.0
		var y := lerpf(stand_y, Station.BOARD_Y, smoothstep(0.0, 0.55, t)) - 2.2 * smoothstep(0.4, 0.65, t)
		var sc := 1.0 - 0.12 * smoothstep(0.5, 1.0, t)
		var alpha := 1.0 - smoothstep(0.60, 1.0, t)
		_draw_crowd_person(p, Vector2(float(p.x), y), sc, alpha, false)

func _draw_cafe_owner(person: Dictionary, pose: Dictionary) -> void:
	# The owner steps out of the door, flips the lightbox and goes back in.
	var actor := person.duplicate()
	actor.x = pose.x
	actor.direction = pose.direction
	actor.moving = pose.moving
	actor.state = "walk"
	actor.sit = 0.0
	actor.walk_distance = absf(float(pose.x) - Cafe.DOOR_X) * 1.0
	var y := FAR_WALK_Y - 4.0
	_draw_resident(actor, y, 0.78)
	if pose.get("reach", false):
		# Arm out to the sign while flipping it.
		var hand := Vector2(actor.x, y) + Vector2(4, -21) * 0.78
		draw_line(hand, Vector2(Cafe.SIGN_X + 4.0, 467.0 + sin(animation_time * 6.0)), Color("d8a18c"), 1.4)
	if pose.alpha < 1.0:
		# Fade at the doorway by overpainting the glass door.
		draw_rect(Rect2(Cafe.DOOR_X + 1, Cafe.TOP + 18, 15, Cafe.FLOOR - Cafe.TOP - 19), Color(0.18, 0.2, 0.22, 1.0 - float(pose.alpha)))


func _draw_people(platform: bool, boarding_only: bool = false) -> void:
	for person in residents.people:
		if person.platform != platform or person.promenade or person.state in ["onboard", "car_onboard"]: continue
		if person.state in StationRoutes.ESCALATOR_STATES or person.state in StationRoutes.INSIDE_STATES: continue
		if platform and ((person.state in ["boarding", "alighting"]) != boarding_only): continue
		var base_y: float = (Station.WALK_Y + (person.id % 2) * 3.0) if platform else (549.5 if person.state in ["wait_bus", "shelter", "stand_up", "fold_umbrella", "look_board"] else (551.8 + float(person.id % 3) * 1.1))
		var door_y: float = 480.0 if person.state in ["car_boarding", "car_exit"] else (Station.BOARD_Y if platform else 515.0)
		var y := _crossing_y(person, base_y, door_y)
		_draw_resident(person, y, 1.0)

func _is_behind_subway_pavilion(x: float, uses_metro_door: bool, shift: float) -> bool:
	var right_end := 418.0 + shift
	var left_end := (105.0 + shift) if uses_metro_door else (42.0 + shift)
	return x >= left_end and x <= right_end

func _draw_near_sidewalk_people(behind_pavilion: bool = false) -> void:
	# Y-sort all near-side sidewalk residents & crowd pedestrians together so:
	#   1. Everyone walks cleanly at y = 551.8..554.0 (strictly in front of curbside flowerbeds at y_bottom = 543.7!)
	#   2. Bus shelter waiters sit/stand at y = 549.5 behind passing walkers
	#   3. Passersby traversing the subway pavilion span pass BEHIND the pavilion rather than across its sealed glass wall!
	var shift := _current_station_shift()
	var items: Array = []
	for person in residents.people:
		if person.platform or person.promenade or person.state in ["onboard", "car_onboard"]: continue
		if person.state in StationRoutes.ESCALATOR_STATES or person.state in StationRoutes.INSIDE_STATES: continue
		var uses_door: bool = person.state in ["approach_metro", "metro_fold_umbrella"]
		var base_y := 549.5 if person.state in ["wait_bus", "shelter", "stand_up", "fold_umbrella", "look_board"] else (551.8 + float(int(person.id) % 3) * 1.1)
		var door_y := 480.0 if person.state in ["car_boarding", "car_exit"] else 515.0
		var draw_y := _crossing_y(person, base_y, door_y)
		if person.state in CROSSING_STATES:
			# Once the feet clear the curb the person is inside the bus body: draw them
			# under the traffic layer so the bus (and the shelter panel) occlude them
			# instead of showing someone climbing up in front of the stop screen.
			if (draw_y < CROSSING_DEPTH_Y) != behind_pavilion: continue
		elif _is_behind_subway_pavilion(float(person.x), uses_door, shift) != behind_pavilion:
			continue
		items.append({"y": draw_y, "kind": "res", "p": person})
	for cp in crowd.people:
		if cp.promenade: continue
		if cp.stage in ["walk", "wait_bus", "missed_bus"]:
			var uses_c_door: bool = bool(cp.boards) or str(cp.trip) == "from_metro"
			if _is_behind_subway_pavilion(float(cp.x), uses_c_door, shift) != behind_pavilion: continue
			var cy := 551.8 + float(int(cp.lane)) * 1.1
			items.append({"y": cy, "kind": "crowd_walk", "p": cp})
		elif not behind_pavilion and cp.stage in ["bike_ride", "bike_park"]:
			items.append({"y": StreetFurniture.BIKE_FOOT_Y + 1.2, "kind": "crowd_bike", "p": cp})
		elif not behind_pavilion and cp.stage == "alight_car":
			var ac_y := 551.8 + float(int(cp.lane)) * 1.1
			items.append({"y": ac_y, "kind": "crowd_alight_car", "p": cp})
		elif cp.stage in ["board_bus", "alight_bus"]:
			var t := clampf(float(cp.get("board_t", 0.0)), 0.0, 1.0)
			var stand_y := 551.8 + float(int(cp.lane)) * 1.1
			# Step into the doorway: a small lift plus a shrink-and-fade, so the
			# boarder slips inside the bus instead of climbing over the stop screen.
			var by := stand_y - 3.0 * smoothstep(0.18, 0.72, t)
			items.append({"y": by, "kind": "crowd_bus", "p": cp, "t": t})
	items.sort_custom(func(a, b): return float(a.y) < float(b.y))
	for it in items:
		if it.kind == "res":
			var hit_before := _hit_boxes.size()
			_draw_resident(it.p, float(it.y), 1.0)
			if behind_pavilion and float(it.p.x) < 335.0 + shift and _hit_boxes.size() > hit_before:
				_hit_boxes.resize(hit_before)
		elif it.kind == "crowd_walk":
			var cp: Dictionary = it.p
			var pos := Vector2(float(cp.x), float(it.y))
			var alpha := 1.0
			if cp.trip == "to_metro" and not cp.boards: alpha = clampf(absf(float(cp.x) - float(cp.target)) / 14.0, 0.0, 1.0)
			var rec_hit := (not behind_pavilion) or float(cp.x) >= 335.0 + shift
			_draw_crowd_person(cp, pos, 1.0, alpha, cp.stage != "walk", rec_hit)
			if _is_raining() and cp.umbrella and alpha > 0.5 and cp.stage != "wait_bus":
				_draw_umbrella(pos + Vector2(0, -34.0), 1.0, cp.id, 1.0)
			if cp.stage == "wait_bus":
				var nw_mode: String = ["book", "phone", "book"][int(cp.seed) % 3]
				var nw_glow := ActorPoses.draw_waiting_prop(self, pos, 1.0, int(cp.id), nw_mode, animation_time, Transit.bus_arrival_for("near_bus", animation_time) <= 6, int(cp.dir))
				if nw_glow != Vector2.ZERO: _phone_glows.append(nw_glow)
			if cp.stage == "missed_bus":
				ActorPoses.draw_missed_mood(self, pos, 1.0, int(cp.id), float(cp.get("mood_t", 0.0)))
		elif it.kind == "crowd_bike":
			_draw_bike_commuter(it.p)
		elif it.kind == "crowd_alight_car":
			_draw_car_alighting_crowd(it.p, float(it.y))
		else:
			var cp2: Dictionary = it.p
			var t2: float = float(it.t)
			var sc := 1.0 - 0.16 * smoothstep(0.20, 1.0, t2)
			var alpha2 := 1.0 - smoothstep(0.32, 0.86, t2)
			_draw_crowd_person(cp2, Vector2(float(cp2.x), float(it.y)), sc, alpha2, false)

const CROSSING_STATES := ["boarding", "alighting", "car_boarding", "car_exit"]
# Crossing people whose feet are above this line are drawn behind the road
# layer: the vehicle body then hides them while they step up into it.
const CROSSING_DEPTH_Y := 536.0

func _inside_amount(person: Dictionary) -> float:
	# 0 = standing outside, 1 = inside the vehicle. Boarding runs 0 -> 1 and
	# alighting 1 -> 0 over the same timer the simulation uses.
	if person.state not in CROSSING_STATES: return 0.0
	var duration: float = Transit.PASSENGER_TRANSITION_SECONDS if person.state in ["boarding", "alighting"] else 2.0
	var t := clampf(person.timer / duration, 0.0, 1.0)
	return 1.0 - t if person.state in ["boarding", "car_boarding"] else t

func _crossing_y(person: Dictionary, stand_y: float, door_y: float) -> float:
	# Walk up to the door, then a small step up onto the vehicle floor.
	var inside := _inside_amount(person)
	if inside <= 0.0: return stand_y
	return lerpf(stand_y, door_y, smoothstep(0.0, 0.5, inside)) - 2.5 * smoothstep(0.42, 0.62, inside)

func _hour_float() -> float:
	var now := now_dict()
	return float(now.hour) + float(now.minute) / 60.0 + float(now.second) / 3600.0

func _resident_awake(person: Dictionary) -> bool:
	# Residents go home to sleep; the night streets belong to a few night owls,
	# the station staff until closing and the 24-hour convenience store clerk.
	var span: Array = AWAKE[int(person.id) % AWAKE.size()]
	var h := _hour_float()
	var wake: float = span[0]
	var sleep: float = span[1]
	if sleep >= 24.0 and wake <= 0.0: return true
	return (h >= wake and h < sleep) if sleep > wake else (h >= wake or h < sleep)

func _draw_resident(person: Dictionary, y: float, scale: float) -> void:
	if not _resident_awake(person): return
	# Moving deeper into the carriage reads as a slight shrink before vanishing.
	scale *= 1.0 - 0.1 * smoothstep(0.55, 1.0, _inside_amount(person))
	var phase := int(floor(person.walk_distance / walk_stride)) % walk_frames
	var startle := _startle(person.id) if person.id in FEMALE_RESIDENTS and not person.platform else 0.0
	var pos := Vector2(person.x, y - 2.5 * startle * scale)
	_draw_hover_mark(person, pos, scale)
	_draw_person(pos, phase, person, scale)
	_draw_startle(pos, scale, startle)
	_hit_boxes.append({"kind": "resident", "id": person.id, "rect": Rect2(pos.x - 13 * scale, pos.y - 36 * scale, 27 * scale, 36 * scale)})
	if person.state == "greet":
		draw_line(pos + Vector2(person.direction * 4, -21) * scale, pos + Vector2(person.direction * 11, -29) * scale, Color("edb69a"), 2.0 * scale)
	if _is_raining() and not person.platform and person.umbrella and person.state not in ["wait_bus", "car_boarding", "car_exit", "alighting", "enter_metro", "exit_metro", "escalator_down", "escalator_up"] and person.sit < 0.05:
		if person.state == "look_board":
			# Closed umbrella hangs at the person's side.
			draw_line(pos + Vector2(-7, -18) * scale, pos + Vector2(-9, -2) * scale, Color("53697d"), 2.0 * scale)
		else:
			_draw_umbrella(pos + Vector2(0, -34 * scale), scale, person.id, person.umbrella_open)
	if person.state == "look_board":
		# A small gesture and periodic head tilt make reading the display legible.
		var reach := 1.5 * sin(animation_time * 1.8)
		draw_line(pos + Vector2(3, -22) * scale, pos + Vector2(8, -25 + reach) * scale, Color("d8a18c"), 1.5 * scale)
	var mood_cycle := fposmod(animation_time + float(person.id) * 2.7, 19.0)
	if person.state == "greet":
		var gt := 1.0 - clampf(float(person.timer) / 2.5, 0.0, 1.0)
		_draw_mood(pos + Vector2(0, (-51.0 if _is_raining() and person.umbrella else -38.5) * scale), person.mood, scale, gt)
	elif mood_cycle < 2.8:
		_draw_mood(pos + Vector2(0, (-51.0 if _is_raining() and person.umbrella else -38.5) * scale), person.mood, scale, mood_cycle / 2.8)

func _draw_person(pos: Vector2, phase: int, person: Dictionary, scale: float) -> void:
	var variant: int = person.character_id
	var walking: bool = person.moving and person.state in ["walk", "boarding", "alighting", "car_boarding", "car_exit", "car_pickup", "shelter", "wait_bus", "approach_stop", "approach_metro", "approach_exit", "enter_metro", "exit_metro"]
	var sheet_index := floori(float(variant) / 4.0)
	var sheet: Texture2D = walk_sheets[sheet_index]
	var cell := Vector2(sheet.get_width() / float(walk_frames), sheet.get_height() / 4.0)
	var frame := phase if walking else 0
	var source := Rect2(frame * cell.x, (variant % 4) * cell.y, cell.x, cell.y)
	var texture: Texture2D = walk_sheets_smooth[sheet_index] if sheet_index < walk_sheets_smooth.size() else sheet
	if person.direction < 0:
		texture = walk_sheets_reversed[sheet_index]
		source.position.x = sheet.get_width() - source.end.x
	# Visible until the passenger has stepped up into the doorway, then fades inside.
	var fade := 1.0 - smoothstep(0.55, 1.0, _inside_amount(person))
	fade *= _people_fade
	if person.state in StationRoutes.INSIDE_STATES: fade *= 0.60
	if person.state in StationRoutes.ESCALATOR_STATES:
		fade *= lerpf(0.65, 1.0, smoothstep(StationRoutes.STREET_Y, StationRoutes.STREET_Y + 36.0, pos.y))
	# A small grounding shadow makes the walking layer sit on the pavement.
	draw_ellipse_shadow(pos, scale, fade)
	if walking and person.sit <= 0.01:
		# A short crossfade softens each frame change while preserving the pixel art.
		var fraction := fposmod(person.walk_distance / walk_stride, 1.0)
		var blend := smoothstep(0.93, 1.0, fraction)
		var next_frame := (frame + 1) % walk_frames
		var next_source := Rect2(next_frame * cell.x, (variant % 4) * cell.y, cell.x, cell.y)
		if person.direction < 0: next_source.position.x = sheet.get_width() - next_source.end.x
		var destination := Rect2(pos.x - 13 * scale, pos.y - 36 * scale, 27 * scale, 36 * scale)
		draw_texture_rect_region(texture, destination, source, Color(1, 1, 1, fade * (1.0 - blend)))
		if blend > 0.0: draw_texture_rect_region(texture, destination, next_source, Color(1, 1, 1, fade * blend))
		return
	_draw_posed(pos, person, scale, fade)

const SEAT_DROP := 7.0
const FAR_BUS_Y := 461.0
# Far-side trips end at the bookshop café door (the far metro exit B was removed).
const CAFE_DOOR_X := Cafe.DOOR_X + 8.0

# Performance (round 6): the sky/city and city-light shaders are evaluated
# once per SCENE pixel in an off-screen SubViewport, then shown with nearest
# upscaling. Both shaders already work on floor(scene position), so the image
# is identical, but at 2880x1800 (2.65 screen px per scene px) they cost ~7x
# less GPU time. Running them per screen pixel held the preview at ~11-14 fps,
# which made moving buses jump several pixels per frame.
var lowres_layers := false

func _pixel_layer(shader: Shader, additive: bool) -> Node2D:
	if not lowres_layers: return _shader_layer(shader)
	var vp := SubViewport.new()
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.size = Vector2i(64, 64)
	var canvas := Node2D.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"mask_tex", MASKS)
	material.set_shader_parameter(&"win_tex", WINDOWS)
	canvas.material = material
	canvas.draw.connect(func() -> void: canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(vp.size)), Color.WHITE))
	vp.add_child(canvas)
	add_child(vp)
	var layer := Node2D.new()
	if additive:
		var blend := CanvasItemMaterial.new()
		blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		layer.material = blend
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.set_meta("vp", vp)
	layer.set_meta("canvas", canvas)
	layer.set_meta("rect", Rect2())
	layer.draw.connect(func() -> void: layer.draw_texture_rect(vp.get_texture(), layer.get_meta("rect"), false))
	add_child(layer)
	return layer

func _layer_material(layer: Node2D) -> ShaderMaterial:
	if layer.has_meta("canvas"): return (layer.get_meta("canvas") as Node2D).material as ShaderMaterial
	return layer.material as ShaderMaterial

# Size the off-screen layer to the visible scene and return its own
# scene_origin / scene_scale (see _pixel_layer).
func _fit_pixel_layer(layer: Node2D, view: Vector2, target: Rect2, scale: Vector2) -> void:
	if not layer.has_meta("vp"):
		(layer.material as ShaderMaterial).set_shader_parameter(&"scene_origin", target.position)
		(layer.material as ShaderMaterial).set_shader_parameter(&"scene_scale", scale)
		return
	var k := maxf(scale.x, 1.0)
	var r0 := (-target.position / scale).floor()
	var r1 := ((view - target.position) / scale).ceil()
	var size := Vector2i(((r1 - r0) * scale / k).ceil())
	size = size.clamp(Vector2i(1, 1), Vector2i(8192, 8192))
	var origin := target.position + r0 * scale
	var vp: SubViewport = layer.get_meta("vp")
	if vp.size != size: vp.size = size
	layer.set_meta("rect", Rect2(origin, Vector2(size) * k))
	var material := _layer_material(layer)
	material.set_shader_parameter(&"scene_origin", -(origin - target.position) / k)
	material.set_shader_parameter(&"scene_scale", scale / k)
	(layer.get_meta("canvas") as Node2D).queue_redraw()

func _shader_layer(shader: Shader) -> Node2D:
	# A full-window rectangle whose shader does the work; drawn in child order.
	var layer := Node2D.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"mask_tex", MASKS)
	material.set_shader_parameter(&"win_tex", WINDOWS)
	layer.material = material
	layer.draw.connect(func() -> void: layer.draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color.WHITE))
	add_child(layer)
	return layer

func _demo_seconds() -> float:
	# Demo clock advanced by animation time, or swept towards a newly picked
	# time of day so the sky, the street lights and every schedule move with it.
	if _clock_anim < 1.0:
		var k := smoothstep(0.0, 1.0, _clock_anim)
		return fposmod(_clock_anim_from + _clock_anim_delta * k, 86400.0)
	return fposmod(clock_override * 3600.0 + animation_time, 86400.0)

func _start_clock_anim(hours: float) -> void:
	# A demo time pick sweeps to the new hour over CLOCK_ANIM_TIME instead of
	# cutting; animation_time is left alone so traffic and the BBQ never jump.
	var from := clock_seconds()
	clock_override = hours
	if hours < 0.0:
		_clock_anim = 1.0
		return
	var target := fposmod(hours * 3600.0, 86400.0)
	var travel := fposmod(target - from + 43200.0, 86400.0) - 43200.0
	if absf(travel) < 45.0:
		_clock_anim = 1.0
		return
	_clock_anim_from = from
	_clock_anim_delta = travel
	_clock_anim = 0.0

func now_dict() -> Dictionary:
	# Real local time, or the demo clock advancing with animation time.
	var now := Time.get_datetime_dict_from_system()
	if clock_override >= 0.0:
		var t := _demo_seconds()
		now.hour = int(t / 3600.0)
		now.minute = int(fposmod(t, 3600.0) / 60.0)
		now.second = int(fposmod(t, 60.0))
	return now

func clock_seconds() -> float:
	# Monotonic sub-second local clock: avoids wall-clock integer-second vs
	# animation_time fraction phase mismatch that previously caused +-1s sawtooth jumps.
	if clock_override >= 0.0:
		return _demo_seconds()
	var bias_sec := float(Time.get_time_zone_from_system().get("bias", 480)) * 60.0
	return fposmod(Time.get_unix_time_from_system() + bias_sec, 86400.0)

func _cloud_target() -> float:
	var code := _visual_weather_code()
	if weather_override < 0 and weather.has("cloud_cover"): return clampf(float(weather.cloud_cover) / 100.0, 0.0, 1.0)
	if code == 0: return 0.05
	if code == 1: return 0.25
	if code == 2: return 0.5
	if code in [3, 45, 48]: return 0.9
	if code < 0: return 0.2
	return 0.95

func _update_environment() -> void:
	# Sun, moon, sky, ambient and city lights from the real (or demo) clock and
	# the live weather; pushed to the background, ambient and light layers.
	var now := now_dict()
	Transit.clock = clock_seconds()
	var sun := Env.sun(now)
	var moon := Env.moon(now)
	var elevation: float = sun.elevation
	var cloud: float = weather_weights.cover
	var rain: float = weather_weights.rain
	var daylight := Env.daylight(elevation)
	var colors := Env.sky_colors(elevation, cloud, rain)
	var view := get_viewport_rect().size
	var target := _display_rect_animated(view, BACKDROP.get_size())
	var scale := target.size / BACKDROP.get_size()
	var golden := exp(-pow((elevation - 1.0) / 6.0, 2.0))
	var sun_color := Color(1.0, 0.9, 0.72).lerp(Color(1.0, 0.55, 0.3), golden)
	var lit := Color(1.0, 0.98, 0.96).lerp(Color(1.0, 0.68, 0.52), golden) * lerpf(1.0, 0.72, rain)
	var night_cloud := Color(0.13, 0.14, 0.16)
	var cloud_lit := night_cloud.lerp(lit, daylight)
	var wind_kmh: float = float(weather.get("wind", 10.0)) if weather_override < 0 else 12.0
	var ambient := Env.ambient(elevation, cloud, rain)
	# By day the real moon (faint, where it really is); at night the moon is
	# always present, inside the visible sky (Env.display_moon).
	var night_moon := 1.0 - smoothstep(0.15, 0.6, daylight)
	var real_moon := smoothstep(-1.0, 2.0, moon.elevation) * (1.0 - 0.75 * daylight)
	var moon_visible := maxf(night_moon, real_moon)
	var shown_moon := Env.display_moon(moon)
	if night_moon < 0.5: shown_moon = {"pos": Env.sky_position(moon), "phase": moon.phase}
	var bolt := _lightning()
	var backdrop := _layer_material(_backdrop)
	var sc_layout := SkyClockScript.layout(sky_clock_mode, view, target, BACKDROP.get_size())
	var sc_bits := SkyClockScript.encode(int(now.hour), int(now.minute), int(now.second) % 2 == 0)
	var params := {
		&"base_tex": BASE, &"horizon_y": Env.HORIZON_Y,
		&"view_top": -target.position.y / scale.y, &"time": animation_time,
		&"zenith": colors.zenith, &"horizon": colors.horizon,
		&"sun_pos": Env.sky_position(sun), &"sun_color": sun_color,
		&"sun_visible": smoothstep(-1.5, 0.5, elevation) * (1.0 - 0.7 * rain),
		&"moon_pos": shown_moon.pos, &"moon_phase": shown_moon.phase,
		&"moon_visible": moon_visible * (1.0 - 0.8 * rain),
		&"stars": (1.0 - daylight) * (1.0 - cloud * 0.85),
		&"lightning": _lightning_flash(bolt), &"bolt_x": float(bolt.get("x", -999.0)),
		&"bolt_end": float(bolt.get("end", 300.0)), &"bolt_seed": float(bolt.get("k", 0.0)),
		&"cloud_cover": cloud, &"rain": rain,
		&"cloud_lit": cloud_lit, &"cloud_shade": cloud_lit * Color(0.62, 0.64, 0.74),
		&"wind": 3.0 + wind_kmh * 0.5, &"day": daylight,
		&"fog": weather_weights.fog, &"snow": weather_weights.snow, &"overcast": weather_weights.overcast,
		&"clock_on": float(sc_layout.on), &"clock_anchor": sc_layout.anchor, &"clock_pitch": float(sc_layout.pitch),
		&"clock_rows_a": sc_bits.rows_a, &"clock_rows_b": sc_bits.rows_b,
	}
	for key in params: backdrop.set_shader_parameter(key, params[key])
	_fit_pixel_layer(_backdrop, view, target, scale)
	_fit_pixel_layer(_emissive, view, target, scale)
	(_ambient.material as ShaderMaterial).set_shader_parameter(&"scene_origin", target.position)
	(_ambient.material as ShaderMaterial).set_shader_parameter(&"scene_scale", scale)
	(_ambient.material as ShaderMaterial).set_shader_parameter(&"ambient", ambient)
	(_ambient.material as ShaderMaterial).set_shader_parameter(&"station_light", _station_light)
	var emissive := _layer_material(_emissive)
	emissive.set_shader_parameter(&"night", 1.0 - daylight)
	emissive.set_shader_parameter(&"occupancy", Env.window_occupancy(now))
	emissive.set_shader_parameter(&"office", Env.office_occupancy(now))
	emissive.set_shader_parameter(&"clock", clock_seconds())
	emissive.set_shader_parameter(&"light_show", Env.light_show(now))
	emissive.set_shader_parameter(&"time", animation_time)
	for key in [&"rain", &"fog", &"overcast", &"wind"]: emissive.set_shader_parameter(key, params[key])
	# Precipitation and fog take the scene's light instead of glowing at night.
	if _weather:
		var weather_material := _weather.material as ShaderMaterial
		weather_material.set_shader_parameter(&"rain_color", Color(Color(0.74, 0.82, 0.96) * ambient.lerp(Color.WHITE, 0.25), 0.7))
		weather_material.set_shader_parameter(&"snow_color", Color(Color(1, 1, 1) * ambient.lerp(Color.WHITE, 0.3), 0.95))
		weather_material.set_shader_parameter(&"fog_color", Color(Color(0.87, 0.9, 0.97) * ambient, 0.85))
		weather_material.set_shader_parameter(&"mask_tex", MASKS)
		weather_material.set_shader_parameter(&"base_size", BACKDROP.get_size())
		weather_material.set_shader_parameter(&"clock_on", float(sc_layout.on))
		weather_material.set_shader_parameter(&"clock_anchor", sc_layout.anchor)
		weather_material.set_shader_parameter(&"clock_pitch", float(sc_layout.pitch))
		weather_material.set_shader_parameter(&"clock_rows_a", sc_bits.rows_a)
		weather_material.set_shader_parameter(&"clock_rows_b", sc_bits.rows_b)
	env = {"night": 1.0 - daylight, "lamps": Env.street_lights(elevation), "elevation": elevation, "ambient": ambient, "sun": sun, "moon": moon, "cloud_lit": cloud_lit, "wind": wind_kmh}
	for layer in [_backdrop, _ambient, _emissive]: layer.queue_redraw()

func _apply_cast(cast_name: String) -> void:
	# Swap the whole set of character sheets. Each cast is prepared once and cached,
	# so switching back and forth never re-flips or re-samples the large sheets.
	cast = cast_name if cast_name in CASTS else "anime"
	var settings: Dictionary = CASTS[cast]
	walk_frames = settings.frames
	walk_stride = settings.stride
	hip_ratio = settings.hip
	if not _cast_cache.has(cast):
		var sheets: Array[Texture2D] = []
		if cast == "real": sheets.assign(REAL_SHEETS)
		else: sheets.assign([WALK, WALK_EXTRA, WALK_MORE, WALK_FOUR, WALK_FIVE])
		walk_sheets = sheets
		walk_sheets_smooth = []
		walk_sheets_reversed = []
		leg_colors = []
		shoe_colors = []
		hair_colors = []
		shirt_colors = []
		for sheet in sheets:
			walk_sheets_smooth.append(Art.smooth(sheet))
			walk_sheets_reversed.append(Art.flipped(sheet))
		_sample_leg_colors()
		_cast_cache[cast] = [walk_sheets, walk_sheets_smooth, walk_sheets_reversed, leg_colors, shoe_colors, hair_colors, shirt_colors]
	var cached: Array = _cast_cache[cast]
	walk_sheets = cached[0]
	walk_sheets_smooth = cached[1]
	walk_sheets_reversed = cached[2]
	leg_colors = cached[3]
	shoe_colors = cached[4]
	hair_colors = cached[5]
	shirt_colors = cached[6]
	# Pick each character's standing frame once, not on first appearance.
	for sheet in walk_sheets:
		for row in range(4): _idle_frame(sheet, walk_frames, row, sheet.get_height() / 4.0)
	if _cast_select: _cast_select.select(CASTS.keys().find(cast))
	# Fade the pedestrians back in so the whole crowd never pops into the new art;
	# at launch there is nothing to cross-fade from.
	if animation_time > 0.5: _people_fade = 0.0
	queue_redraw()

func _sample_leg_colors() -> void:
	for sheet in walk_sheets:
		var image := sheet.get_image()
		if image.is_compressed(): image.decompress()
		var cell := Vector2i(image.get_width() / walk_frames, image.get_height() / 4)
		for row in range(4):
			var bands := [Vector2(0.70, 0.86), Vector2(0.88, 0.95), Vector2(0.03, 0.12), Vector2(0.36, 0.52)]
			var found: Array[Color] = []
			for band in bands:
				var sum := Color(0, 0, 0, 0)
				var count := 0
				for y in range(int(cell.y * band.x), int(cell.y * band.y), 3):
					for x in range(int(cell.x * 0.3), int(cell.x * 0.7), 3):
						var c := image.get_pixel(x, row * cell.y + y)
						if c.a < 0.7: continue
						sum += c
						count += 1
				found.append(Color(sum.r / count, sum.g / count, sum.b / count) if count > 0 else Color("394456"))
			leg_colors.append(found[0])
			shoe_colors.append(found[1])
			hair_colors.append(found[2])
			shirt_colors.append(found[3])

func _waiting_facing(person: Dictionary) -> int:
	# People waiting look towards where their vehicle comes from: the near bus
	# arrives from the right, the waterfront bus and the train from the left.
	if person.moving or person.state not in ["wait_bus", "shelter", "stand_up"]: return person.direction
	return -1 if person.promenade or person.platform else 1

func _draw_posed(pos: Vector2, person: Dictionary, scale: float, fade: float) -> void:
	# Standing still or seated, drawn from the character's own first walk frame so
	# every pose keeps that character's art. Sitting lowers the upper body onto
	# the bench and folds the legs forward, coloured from the sprite's trousers.
	var variant: int = person.character_id
	var sheet_index := floori(float(variant) / 4.0)
	var sheet: Texture2D = walk_sheets[sheet_index]
	var cell := Vector2(sheet.get_width() / float(walk_frames), sheet.get_height() / 4.0)
	var facing := _waiting_facing(person)
	# Standing still means upright with the feet together: the generated cast
	# has a dedicated standing sheet; the drawn cast uses its feet-closest frame.
	var texture: Texture2D = walk_sheets_smooth[sheet_index] if sheet_index < walk_sheets_smooth.size() else sheet
	var source := Rect2(_idle_frame(sheet, walk_frames, variant % 4, cell.y) * cell.x, (variant % 4) * cell.y, cell.x, cell.y)
	var source_width := float(sheet.get_width())
	if cast == "real" and sheet_index < REAL_STAND.size():
		texture = Art.smooth(REAL_STAND[sheet_index])
		source.position.x = 0.0
		source_width = cell.x
		if facing < 0: texture = _flip(REAL_STAND[sheet_index])
	elif facing < 0:
		texture = walk_sheets_reversed[sheet_index]
	if facing < 0: source.position.x = source_width - source.end.x
	var away := _faces_road(person)
	var full_fade := fade
	if away > 0.999:
		_draw_seated_back(pos, person, scale, fade)
		return
	fade *= 1.0 - away
	var sit: float = clampf(person.sit, 0.0, 1.0)
	if sit > 0.02 and person.has("seat_x") and float(person.seat_x) > 0.0:
		pos.x = float(person.seat_x)
	var eased := sit * sit * (3.0 - 2.0 * sit)
	var drop := SEAT_DROP * eased * scale
	# Gentle breathing while still keeps waiting figures alive without walking.
	var breath := sin(animation_time * 1.6 + person.id) * 0.25 * scale
	var top := pos.y - 36.0 * scale
	var upper_src := Rect2(source.position, Vector2(source.size.x, source.size.y * hip_ratio))
	var lower_src := Rect2(source.position + Vector2(0, source.size.y * hip_ratio), Vector2(source.size.x, source.size.y * (1.0 - hip_ratio)))
	var upper := Rect2(pos.x - 13 * scale, top + drop + breath, 27 * scale, 36 * scale * hip_ratio)
	var tint := Color(1, 1, 1, fade)
	if eased < 0.999:
		# Standing legs compress as the figure lowers, then fade into the seated legs.
		# Drawn sprites without a true standing frame still have a slight
		# stride; squeeze the legs toward the centre so the feet stand together.
		var squeeze := 1.0 if cast == "real" else _leg_squeeze(sheet, variant % 4)
		var lower := Rect2(pos.x - 13 * scale * squeeze, upper.end.y, 27 * scale * squeeze, maxf(pos.y - upper.end.y, 0.5))
		draw_texture_rect_region(texture, lower, lower_src, Color(1, 1, 1, fade * (1.0 - eased)))
	if eased > 0.001:
		var pants: Color = leg_colors[variant] if variant < leg_colors.size() else Color("394456")
		var shoes: Color = shoe_colors[variant] if variant < shoe_colors.size() else Color("242c39")
		var outline := pants.darkened(0.5)
		pants.a = fade * eased; shoes.a = fade * eased; outline.a = fade * eased
		var hip_y := upper.end.y - 1.0 * scale
		var knee_x := pos.x + facing * 6.5 * scale
		var thigh := Rect2(minf(pos.x - facing * 2.0 * scale, knee_x), hip_y, absf(knee_x - (pos.x - facing * 2.0 * scale)), 4.0 * scale)
		var shin := Rect2(knee_x - (3.5 if facing > 0 else 0.0) * scale, hip_y + 2.0 * scale, 3.5 * scale, maxf(pos.y - 1.5 * scale - (hip_y + 2.0 * scale), scale))
		var shoe := Rect2(knee_x - (3.0 if facing > 0 else 1.5) * scale, pos.y - 2.5 * scale, 4.5 * scale, 2.0 * scale)
		for r in [thigh, shin, shoe]: draw_rect((r as Rect2).grow(0.6 * scale), outline)
		draw_rect(thigh, pants)
		draw_rect(shin, pants)
		draw_rect(Rect2(thigh.position, Vector2(thigh.size.x, 1.2 * scale)), pants.lightened(0.16))
		draw_rect(shoe, shoes)
	draw_texture_rect_region(texture, upper, upper_src, tint)
	_draw_waiting_idle(pos, person, scale, facing, drop + breath, fade)
	if away > 0.001: _draw_seated_back(pos, person, scale, full_fade * away)

func _faces_road(person: Dictionary) -> float:
	# On the metro-side shelter seats people sit facing the carriageway, so
	# from the street we see their backs (the shelter faces the road).
	if person.promenade or person.platform or person.state not in ["wait_bus", "shelter", "stand_up"]: return 0.0
	if person.x < 1000.0 or person.x > 1170.0: return 0.0
	return smoothstep(0.55, 0.95, clampf(person.sit, 0.0, 1.0))

func _draw_seated_back(pos: Vector2, person: Dictionary, scale: float, fade: float) -> void:
	# Seen from behind: hair, shoulders and back of the shirt above the seat.
	var v: int = person.character_id
	var hair: Color = hair_colors[v] if v < hair_colors.size() else Color("2b2623")
	var shirt: Color = shirt_colors[v] if v < shirt_colors.size() else Color("5c7088")
	var pants: Color = leg_colors[v] if v < leg_colors.size() else Color("394456")
	var skin := Color("d9a88c")
	var o := Vector2(floorf(pos.x), floorf(pos.y))
	var breath := 1.0 if sin(animation_time * 1.6 + person.id) > 0.6 else 0.0
	var r := func(x: float, y: float, w: float, h: float, c: Color) -> void:
		draw_rect(Rect2(o + Vector2(x, y - breath * (1.0 if y < -14.0 else 0.0)) * scale, Vector2(w, h) * scale), Color(c, fade))
	var dark := shirt.darkened(0.35)
	r.call(-4, -12, 8, 3, pants)                 # seat of the trousers on the bench
	r.call(-5, -22, 10, 10, shirt)                # back
	r.call(-6, -21, 1, 8, dark)                   # arms at the sides
	r.call(5, -21, 1, 8, dark)
	r.call(-1, -21, 1, 8, shirt.darkened(0.12))   # shirt seam
	r.call(-5, -22, 10, 1, shirt.lightened(0.12))
	r.call(-1, -24, 2, 2, skin.darkened(0.1))     # neck
	r.call(-3, -30, 6, 6, hair)                   # head from behind
	r.call(-2, -31, 4, 1, hair)
	r.call(-3, -27, 1, 2, skin)                   # ears
	r.call(2, -27, 1, 2, skin)
	r.call(-2, -30, 2, 1, hair.lightened(0.18))

func _waiting_idle_phone(person: Dictionary) -> bool:
	if person.moving or person.state not in ["wait_bus", "shelter"]: return false
	# Everyone checks their phone now and then, at their own rhythm...
	if fposmod(animation_time + person.id * 3.7, 15.0 + person.id % 4) > 7.0: return false
	# ...but puts it away to watch for the vehicle in its last few seconds.
	var arrival: int = Transit.bus_arrival_for("far_bus" if person.promenade else "near_bus", animation_time)
	return arrival > 6 or person.state == "shelter"

func _draw_waiting_idle(pos: Vector2, person: Dictionary, scale: float, facing: int, lowered: float, fade: float) -> void:
	if not _waiting_idle_phone(person): return
	var hand := Vector2(pos.x + facing * 4.0 * scale, pos.y - 36.0 * scale * (1.0 - hip_ratio * 0.62) + lowered)
	var screen := Color(0.62, 0.86, 1.0, 0.95 * fade)
	_phone_glows.append(hand)
	draw_rect(Rect2(hand - Vector2(1.2, 1.8) * scale, Vector2(2.4, 3.6) * scale), Color(0.12, 0.13, 0.16, fade))
	draw_rect(Rect2(hand - Vector2(0.7, 1.3) * scale, Vector2(1.4, 2.4) * scale), screen)

func _draw_hover_mark(person: Dictionary, pos: Vector2, scale: float) -> void:
	# A warm halo at the feet shows which resident the card belongs to.
	if not _is_hovered("resident", person.id): return
	_draw_mark(pos, scale)

func _draw_mark(pos: Vector2, scale: float) -> void:
	var pulse := 0.8 + 0.2 * sin(animation_time * 4.0)
	draw_texture_rect(Art.glow(), Rect2(pos + Vector2(-16, -5) * scale, Vector2(32, 9) * scale), false, Color(1.0, 0.72, 0.42, 0.75 * pulse))
	draw_texture_rect(Art.glow(), Rect2(pos + Vector2(-17, -40) * scale, Vector2(34, 44) * scale), false, Color(1.0, 0.86, 0.66, 0.16 * pulse))
	# Subtle motion-direction chevron when cursor-follow is locked onto this moving person
	if not _follow_entity.is_empty() and _hover_dwell >= 0.04 and _follow_dir != 0:
		var dx := float(_follow_dir) * (10.5 + 1.4 * sin(animation_time * 6.5)) * scale
		var tip := pos + Vector2(dx, -1.2 * scale)
		var wing := 2.4 * scale * float(_follow_dir)
		draw_line(tip - Vector2(wing, 1.8 * scale), tip, Color(1.0, 0.88, 0.58, 0.82 * pulse), 1.1 * scale)
		draw_line(tip - Vector2(wing, -1.8 * scale), tip, Color(1.0, 0.88, 0.58, 0.82 * pulse), 1.1 * scale)

func draw_ellipse_shadow(pos: Vector2, scale: float, opacity: float) -> void:
	# A baked disc squashed into an ellipse: far cheaper than a polygon per person.
	draw_texture_rect(Art.rings("shadow", [[1.0, Color(0.03, 0.04, 0.08, 1.0)]]), Rect2(pos + Vector2(-8, -3) * scale, Vector2(16, 4) * scale), false, Color(1, 1, 1, 0.28 * opacity))

func _draw_umbrella(pos: Vector2, scale: float, id: int, openness: float = 1.0) -> void:
	# Shared with the crowd actor: canopy, ribs, shaft and the raised arm that
	# holds it (scripts/actor_poses.gd).
	ActorPoses.draw_umbrella(self, pos, scale, id, openness)

func _draw_mood(pos: Vector2, mood: String, scale: float = 1.0, phase_t: float = 0.5) -> void:
	# High-detail 3x pixel-art expression bubble (assets/people-real/mood-bubbles.png)
	# with elastic pop-in, gentle floating bob, 2-frame icon animation, and soft fade-out.
	var col_idx := 0
	match mood:
		"开心": col_idx = 0
		"你好": col_idx = 1
		"悠闲": col_idx = 2
		"期待": col_idx = 3
		"放松": col_idx = 4
		"休息": col_idx = 5
		"乘车", "出站": col_idx = 6
		"下雨", "避雨": col_idx = 7
		_: col_idx = 0
	var row_idx := int(animation_time * 2.8) % 2
	var pop := 1.0
	if phase_t < 0.14:
		var u := clampf(phase_t / 0.14, 0.0, 1.0)
		pop = lerpf(0.35, 1.08, smoothstep(0.0, 0.75, u)) if u < 0.75 else lerpf(1.08, 1.0, (u - 0.75) / 0.25)
	var fade := 1.0 - smoothstep(0.82, 1.0, phase_t)
	var bob := sin(animation_time * 4.6 + pos.x * 0.05) * 0.75 * scale - smoothstep(0.82, 1.0, phase_t) * 1.8 * scale
	var sz := Vector2(15.6, 16.9) * scale * pop
	var dst := Rect2(pos.x - sz.x * 0.5, pos.y - sz.y + bob, sz.x, sz.y)
	var src := Rect2(float(col_idx * 48), float(row_idx * 52), 48.0, 52.0)
	draw_texture_rect_region(Art.smooth(MOOD_BUBBLES), dst, src, Color(1.0, 1.0, 1.0, fade))

func _draw_aircraft() -> void:
	# Contrails first, so the aircraft sits at the head of its own trail.
	var trail_colour: Color = env.get("cloud_lit", Color.WHITE)
	# Contrails are far behind the skyline: a puff that would touch a tower is
	# dropped whole (round 8), so no white fragments cling to tower outlines.
	Aircraft.draw_trails(self, aircraft.trails.filter(_trail_in_sky), trail_colour.lerp(Color.WHITE, 0.25))
	var light: Color = env.get("ambient", Color.WHITE)
	for f in aircraft.flights:
		Aircraft.draw_flight(self, f, light, animation_time, _is_hovered("plane", f.id))
		_hit_boxes.append({"kind": "plane", "id": f.id, "rect": Aircraft.box(f)})

var _sky_mask: Image

func _trail_in_sky(t: Dictionary) -> bool:
	if _sky_mask == null: _sky_mask = MASKS.get_image()
	var width := 1.0 + floorf(t.age / t.life * 4.0)
	var x0 := int(floorf(t.x))
	var y0 := int(floorf(t.y - width * 0.5))
	var y1 := y0 + int(width * 2.0) + 1
	for p in [Vector2i(x0, y0), Vector2i(x0 + 2, y0), Vector2i(x0, y1), Vector2i(x0 + 2, y1)]:
		if p.x < 0 or p.y < 0 or p.x >= _sky_mask.get_width() or p.y >= _sky_mask.get_height(): continue
		if _sky_mask.get_pixel(p.x, p.y).r < 0.5: return false
	return true

func _draw_night_lights() -> void:
	# Additive pass above the night tint: lamps light the promenade, vehicles carry
	# headlights and lit interiors, shelters and signs glow. Daytime draws nothing.
	var view_size := get_viewport_rect().size
	_draw_lightning(_lights, view_size, _display_rect_animated(view_size, BACKDROP.get_size()))
	var amount: float = env.lamps
	var wet: float = weather_weights.rain
	# Rain darkens the street, so vehicles switch on their lights in the day too.
	var vehicle_amount := maxf(amount, 0.55 * wet)
	if amount <= 0.002 and vehicle_amount <= 0.002: return
	var view := get_viewport_rect().size
	var target := _display_rect_animated(view, BACKDROP.get_size())
	var scene_scale := target.size / BACKDROP.get_size()
	var canvas := _lights
	canvas.draw_set_transform(target.position, 0.0, scene_scale)
	var glow := Art.glow()
	var warm := Color(1.0, 0.66, 0.32)
	if amount > 0.002:
		for x in [28, 236, 390, 549, 749, 1139, 1296, 1470, 1651, 1839, 2013, 2157]:
			canvas.draw_texture_rect(glow, Rect2(x - 28, 390, 56, 56), false, Color(warm, 0.28 * amount))
			# Light pool on the promenade below each lamp; brighter on wet paving.
			canvas.draw_texture_rect(glow, Rect2(x - 48, 467, 96, 18), false, Color(warm, (0.28 + 0.14 * wet) * amount))
		var shift := _current_station_shift()
		# Bus shelters: lit roof panel and the countdown screens.
		canvas.draw_texture_rect(glow, Rect2(1000, 520, 170, 40), false, Color(1.0, 0.82, 0.6, 0.18 * amount))
		canvas.draw_texture_rect(glow, Rect2(1066, 482, 100, 46), false, Color(0.55, 0.85, 1.0, 0.16 * amount))
		var far_x: float = Residents.FAR_SHELTER_X
		canvas.draw_texture_rect(glow, Rect2(far_x + 5, 452, 140, 32), false, Color(1.0, 0.82, 0.6, 0.15 * amount))
		canvas.draw_texture_rect(glow, Rect2(far_x + 62, 424, 72, 34), false, Color(0.55, 0.85, 1.0, 0.14 * amount))
		# The metro entrance sign and its green METRO totem go dark with the station.
		var metro_lit := _station_lights()
		canvas.draw_texture_rect(glow, Rect2(56 + shift, 478, 124, 40), false, Color(0.4, 0.8, 1.0, 0.16 * amount * metro_lit))
		canvas.draw_texture_rect(glow, Rect2(52.0 + shift - 18, 498, 38, 34), false, Color(0.35, 1.0, 0.6, 0.14 * amount * metro_lit))
		Cafe.draw_lights(canvas, glow, clock_seconds(), amount)
		Park.draw_park_lights(canvas, glow, animation_time, amount, _hour_float())
		var bbq_vis_r := minf(float(BACKDROP.get_width()), (view.x - target.position.x) / scene_scale.x)
		bbq.draw_lights(canvas, glow, clock_seconds(), animation_time, amount, bbq_vis_r)
		# The convenience kiosk keeps its window lit and spills a warm pool onto the
		# paving; the promenade vending machine hums with a cool white panel.
		canvas.draw_texture_rect(glow, Rect2(StreetFurniture.KIOSK_X + 5.0, 511, 49, 29), false, Color(1.0, 0.86, 0.60, 0.22 * amount))
		canvas.draw_texture_rect(glow, Rect2(StreetFurniture.KIOSK_X + 8.0, 546, 62, 8), false, Color(1.0, 0.84, 0.58, 0.16 * amount))
		canvas.draw_texture_rect(glow, Rect2(StreetFurniture.FAR_VENDING_X - 4.0, 446, 26, 26), false, Color(0.62, 0.88, 1.0, 0.13 * amount))
	for hand in _phone_glows:
		# Phone screens light the waiting faces a little at night.
		canvas.draw_texture_rect(glow, Rect2(hand - Vector2(6, 7), Vector2(12, 12)), false, Color(0.55, 0.8, 1.0, 0.22 * amount))
	for vehicle in _vehicle_lights:
		var body: Rect2 = vehicle.rect
		var forward: int = vehicle.dir
		var bus: bool = vehicle.kind == "bus"
		var front_x := body.end.x - 2.0 if forward > 0 else body.position.x + 2.0
		var rear_x := body.position.x + 2.0 if forward > 0 else body.end.x - 2.0
		var lamp_y := body.position.y + body.size.y * (0.72 if bus else 0.6)
		var bottom := body.end.y - 2.0
		# Headlight: bright source plus a beam spreading ahead on the road.
		canvas.draw_texture_rect(glow, Rect2(front_x - 5, lamp_y - 5, 10, 10), false, Color(1.0, 0.95, 0.8, 0.55 * vehicle_amount))
		var beam := Rect2(front_x + (0.0 if forward > 0 else -64.0), lamp_y - 6, 64, 14)
		canvas.draw_texture_rect(glow, beam, false, Color(1.0, 0.9, 0.7, 0.20 * vehicle_amount))
		canvas.draw_texture_rect(glow, Rect2(rear_x - 4, lamp_y - 4, 8, 8), false, Color(1.0, 0.18, 0.12, 0.5 * vehicle_amount))
		if bus:
			# Lit passenger windows along the body.
			canvas.draw_texture_rect(glow, Rect2(body.position.x + body.size.x * 0.06, body.position.y + body.size.y * 0.16, body.size.x * 0.88, body.size.y * 0.42), false, Color(1.0, 0.86, 0.62, 0.14 * vehicle_amount))
		if wet > 0.01:
			# Wet asphalt mirrors the lights in short vertical streaks.
			canvas.draw_texture_rect(glow, Rect2(front_x - 6, bottom - 1, 12, 16), false, Color(1.0, 0.9, 0.7, 0.22 * wet * vehicle_amount))
			canvas.draw_texture_rect(glow, Rect2(rear_x - 4, bottom - 1, 8, 12), false, Color(1.0, 0.25, 0.15, 0.20 * wet * vehicle_amount))

func _display_rect_animated(view: Vector2, artwork: Vector2) -> Rect2:
	# Ease between the previous layout and the current one so switching the
	# display mode glides (a short zoom/pan) instead of snapping.
	var target := _display_rect(view, artwork, display_mode)
	if _display_anim >= 1.0 or _display_prev_mode == "" or _display_prev_mode == display_mode:
		return target
	var from := _display_rect(view, artwork, _display_prev_mode)
	var k := smoothstep(0.0, 1.0, _display_anim)
	return Rect2(from.position.lerp(target.position, k), from.size.lerp(target.size, k))

func _display_rect(view: Vector2, artwork: Vector2, mode: String) -> Rect2:
	if mode == "panorama":
		# 完整展示核心城市（x ≈ 346..1826，涵盖全部 8 座深圳地标、地铁口、两处公交站、
		# 街角书房、篮球场与湖畔公园、6 节编组列车），底边紧贴屏幕底部，上方由程序天空无缝铺满。
		var min_f := view.x / artwork.x
		var city_f := view.x / PANORAMA_SPAN
		var max_f := view.y / 680.0
		var pan_f := clampf(city_f, min_f, maxf(min_f, max_f))
		var pan_out := artwork * pan_f
		return Rect2(Vector2((view.x - pan_out.x) / 2.0, view.y - pan_out.y), pan_out)
	var factor := minf(view.x / artwork.x, view.y / artwork.y) if mode in ["fit", "sky"] else maxf(view.x / artwork.x, view.y / artwork.y)
	var output := artwork * factor
	if mode == "sky":
		# Keep original-aspect windows intact; taller displays crop the empty
		# upper sky and show a larger street and platform without distortion.
		if view.x / view.y < artwork.x / artwork.y:
			factor = maxf(factor, view.y / 680.0)
		output = artwork * factor
		return Rect2(Vector2((view.x - output.x) / 2.0, view.y - output.y), output)
	return Rect2((view - output) / 2.0, output)

func _station_shift(view: Vector2, artwork: Vector2, mode: String) -> float:
	var target := _display_rect(view, artwork, mode)
	var visible_left := maxf(0.0, -target.position.x / (target.size.x / artwork.x))
	return clampf(visible_left - 16.0, 0.0, COMPACT_STATION_SHIFT)

func _current_station_shift() -> float:
	# Follows the animated display rect, so the station cutaway slides instead
	# of teleporting when the display mode changes.
	var view := get_viewport_rect().size
	var artwork := BACKDROP.get_size()
	var target := _display_rect_animated(view, artwork)
	var visible_left := maxf(0.0, -target.position.x / (target.size.x / artwork.x))
	return clampf(visible_left - 16.0, 0.0, COMPACT_STATION_SHIFT)

func _entrance_outline(right: bool, shift: float = 0.0) -> PackedVector2Array:
	# Scene-space outlines are shared by the painter and regression tests.
	var points := PackedVector2Array([
		Vector2(1756, 554), Vector2(1904, 473), Vector2(2120, 470),
		Vector2(2140, 484), Vector2(2126, 484), Vector2(2126, 554)]) if right else PackedVector2Array([
		Vector2(32, 484), Vector2(52, 470), Vector2(268, 473),
		Vector2(415, 554), Vector2(46, 554), Vector2(46, 484)])
	var result := PackedVector2Array()
	for point in points:
		result.append(point + Vector2(-shift if right else shift, 0))
	return result

func _sync_pixel_grid() -> void:
	if not _pixel_rect: return
	var view := get_viewport_rect().size
	var target := _display_rect_animated(view, BACKDROP.get_size())
	var scene_scale := target.size.y / BACKDROP.get_size().y
	var wanted_cell := scene_scale * (2.0 if pixel_grid == "coarse" else 1.0)
	# Below ~1.8 screen pixels per cell a grid only blurs; leave the image alone.
	var wanted_alpha := 1.0 if pixel_grid != "off" and wanted_cell >= 1.8 else 0.0
	var delta := get_process_delta_time()
	if not _grid_ready:
		# First frame after launch: adopt the saved setting without a transition.
		_grid_ready = true
		_grid_alpha = wanted_alpha
		_grid_cell = wanted_cell
	elif wanted_alpha < 0.01 and _grid_alpha < 0.02:
		_grid_cell = wanted_cell
	else:
		# Ease the block size and dissolve the overlay, so switching the pixel
		# grid grows/fades in instead of popping on.
		_grid_cell = lerpf(_grid_cell, wanted_cell, clampf(delta * 10.0, 0.0, 1.0))
		_grid_alpha = move_toward(_grid_alpha, wanted_alpha, delta * 4.5)
	_pixel_rect.visible = _grid_alpha > 0.01
	if _pixel_rect.visible:
		_pixel_rect.modulate.a = _grid_alpha
		var material := _pixel_rect.material as ShaderMaterial
		material.set_shader_parameter(&"origin", target.position)
		material.set_shader_parameter(&"cell", maxf(_grid_cell, 1.0))

func _sync_metro_selectors() -> void:
	if not _line_select or not _station_select: return
	var nums := MetroLine.line_numbers()
	var line_idx := maxi(0, nums.find(MetroLine.active_number()))
	_line_select.select(line_idx)
	_station_select.clear()
	var stations := MetroLine.stations_for(MetroLine.active_number())
	for st in stations:
		_station_select.add_item("站点：%s  %s" % [str(st.zh), str(st.en)])
	_station_select.select(clampi(MetroLine.active_station_index(), 0, maxi(0, stations.size() - 1)))

func _mode_index(mode: String) -> int:
	return DISPLAY_MODES.find(mode) if mode in DISPLAY_MODES else DISPLAY_MODES.size() - 1

func _load_initial_hud_setting() -> void:
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	hud_visible = bool(config.get_value("display", "hud", true))

func _load_display_mode() -> void:
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	var saved_cast := str(config.get_value("display", "cast", cast))
	if saved_cast in CASTS and saved_cast != cast and not walk_sheets_smooth.is_empty():
		_apply_cast(saved_cast)
	elif saved_cast in CASTS and walk_sheets_smooth.is_empty():
		cast = saved_cast
	var saved_line := str(config.get_value("display", "metro_line", MetroLine.get_choice()))
	if MetroLine.has_choice(saved_line) and saved_line != MetroLine.get_choice():
		MetroLine.set_choice(saved_line)
		_sync_metro_selectors()
		queue_redraw()
	var grid := str(config.get_value("display", "pixel2", pixel_grid))
	if grid in PIXEL_MODES and grid != pixel_grid:
		pixel_grid = grid
		if _pixel_select: _pixel_select.select(PIXEL_MODES.find(grid))
	var info_on := bool(config.get_value("display", "hover_info", hover_info))
	if info_on != hover_info:
		hover_info = info_on
		if _hover_select:
			_hover_select.select(0 if hover_info else 1)
	var sc_mode := str(config.get_value("display", "sky_clock", sky_clock_mode))
	if sc_mode in SkyClockScript.MODES and sc_mode != sky_clock_mode:
		sky_clock_mode = sc_mode
		if _sky_clock_select:
			_sky_clock_select.select(maxi(0, SkyClockScript.MODES.find(sky_clock_mode)))
	var v_on := bool(config.get_value("display", "vinyl", vinyl_enabled))
	if v_on != vinyl_enabled:
		vinyl_enabled = v_on
		if _vinyl_select:
			_vinyl_select.select(0 if vinyl_enabled else 1)
		_position_vinyl(false)
	var value := str(config.get_value("display", "mode", "panorama"))
	if value in DISPLAY_MODES and value != display_mode:
		display_mode = value
		if _mode_select:
			_mode_select.select(_mode_index(value))
		queue_redraw()

func _on_display_mode_selected(index: int) -> void:
	var next: String = DISPLAY_MODES[clampi(index, 0, DISPLAY_MODES.size() - 1)]
	if next == display_mode: return
	_display_prev_mode = display_mode
	display_mode = next
	_display_anim = 0.0
	_save_display_settings()
	_refresh_hud()
	queue_redraw()

func _save_display_settings() -> void:
	DirAccess.make_dir_recursive_absolute(settings_path.get_base_dir())
	var config := ConfigFile.new()
	config.load(settings_path)
	config.set_value("display", "mode", display_mode)
	config.set_value("display", "pixel2", pixel_grid)
	config.set_value("display", "cast", cast)
	config.set_value("display", "hover_info", hover_info)
	config.set_value("display", "sky_clock", sky_clock_mode)
	config.set_value("display", "vinyl", vinyl_enabled)
	config.set_value("display", "hud", hud_visible)
	config.set_value("display", "metro_line", MetroLine.get_choice())
	var error := config.save(settings_path)
	if error != OK:
		push_warning("Unable to save display settings: %s" % error)

func _draw_vehicle(texture: Texture2D, source: Rect2, target: Rect2, bounds: Vector2, reversed: bool = false, modulate: Color = Color.WHITE) -> void:
	# The sprite is pre-scaled to its exact on-screen pixel size (Art.baked) and
	# clipped on exact integer screen pixels so entering/exiting vehicles never shimmer.
	var source_x := float(texture.get_width()) - source.position.x - source.size.x if reversed else source.position.x
	if legacy_vehicle_draw or _px_scale_vec.x <= 0.0 or _px_scale_vec.y <= 0.0:
		var cut := target.intersection(Rect2(Vector2.ZERO, bounds))
		if not cut.has_area(): return
		draw_texture_rect_region(texture, cut, Rect2(source_x + (cut.position.x - target.position.x) / target.size.x * source.size.x,
			source.position.y + (cut.position.y - target.position.y) / target.size.y * source.size.y,
			cut.size.x / target.size.x * source.size.x, cut.size.y / target.size.y * source.size.y), modulate)
		return
	var px := Vector2i(maxi(1, roundi(target.size.x * _px_scale_vec.x)), maxi(1, roundi(target.size.y * _px_scale_vec.y)))
	var sprite := Art.baked(texture, Rect2(source_x, source.position.y, source.size.x, source.size.y), px)
	var scr_pos := Vector2i(roundi(_px_origin.x + target.position.x * _px_scale_vec.x), roundi(_px_origin.y + target.position.y * _px_scale_vec.y))
	var scr_rect := Rect2i(scr_pos, px)
	var b_min := Vector2i(roundi(_px_origin.x), roundi(_px_origin.y))
	var b_max := Vector2i(roundi(_px_origin.x + bounds.x * _px_scale_vec.x), roundi(_px_origin.y + bounds.y * _px_scale_vec.y))
	var scr_bounds := Rect2i(b_min, (b_max - b_min).max(Vector2i.ZERO))
	var scr_clip := scr_rect.intersection(scr_bounds)
	if scr_clip.size.x <= 0 or scr_clip.size.y <= 0: return
	var dst := Rect2((Vector2(scr_clip.position) - _px_origin) / _px_scale_vec, Vector2(scr_clip.size) / _px_scale_vec)
	var region := Rect2(Vector2(scr_clip.position - scr_rect.position), Vector2(scr_clip.size))
	draw_texture_rect_region(sprite, dst, region, modulate)

func _draw_bus_bays() -> void:
	# Yellow bus-stop bays with the painted 公交车站 legend ahead of each stop.
	var yellow := Color(0.96, 0.78, 0.25, 0.62)
	for bay in [[990.0, 1180.0, 533.0], [600.0, 800.0, 483.5]]:
		var x: float = bay[0]
		while x < bay[1]:
			draw_line(Vector2(x, bay[2]), Vector2(minf(x + 6.0, bay[1]), bay[2]), yellow, 1.0)
			x += 10.0
	draw_string(_screen_font, Vector2(1188, 532), "公交车站", HORIZONTAL_ALIGNMENT_LEFT, 30, 5, yellow)
	draw_string(_screen_font, Vector2(806, 488), "公交车站", HORIZONTAL_ALIGNMENT_LEFT, 30, 5, yellow)

func _draw_road_edges(width: float) -> void:
	# Two opposite one-way lanes are separated by the existing central barrier.
	# Edge lines make each carriageway easier to read without covering that barrier.
	draw_line(Vector2(0, 482), Vector2(width, 482), Color(0.95, 0.72, 0.46, 0.52), 1.0)
	draw_line(Vector2(0, 535), Vector2(width, 535), Color(0.95, 0.72, 0.46, 0.52), 1.0)
	for x in range(0, int(width), 125):
		draw_rect(Rect2(x, 485, minf(48, width - x), 1), Color(0.94, 0.83, 0.69, 0.48))
		draw_rect(Rect2(x + 55, 531, minf(48, width - x - 55), 1), Color(0.94, 0.83, 0.69, 0.48))
	_draw_pullover_bay()

func _draw_pullover_bay() -> void:
	# Kerbside stop painted in the same amber language as the bus bays, plus a
	# short legend, so the waiting family car reads as a legal short stop rather
	# than as a car parked in the running lane.
	var amber := Color(0.96, 0.78, 0.25, 0.60)
	var x := LAYBY_X
	while x < LAYBY_X + LAYBY_W:
		draw_line(Vector2(x, 483.5), Vector2(minf(x + 6.0, LAYBY_X + LAYBY_W), 483.5), amber, 1.0)
		x += 10.0
	var tick_ink := Color(0.96, 0.78, 0.25, 0.40)
	draw_line(Vector2(LAYBY_X, 483.5), Vector2(LAYBY_X, 491.5), tick_ink, 1.0)
	draw_line(Vector2(LAYBY_X + LAYBY_W, 483.5), Vector2(LAYBY_X + LAYBY_W, 491.5), tick_ink, 1.0)
	draw_string(_screen_font, Vector2(1200, 490), "临停", HORIZONTAL_ALIGNMENT_LEFT, 34, 5, amber)

func call_metro_arrival() -> void:
	Transit.request_metro_call()
	_update_panel()
	queue_redraw()

func _pickup_pull_in() -> float:
	# Kerbside pull-in for the waiting car: 0 while cruising, hugging the lay-by
	# while the family member climbs in, easing back out when it leaves.
	var cycle := fposmod(animation_time, 60.0)
	return 2.0 * smoothstep(17.5, 24.0, cycle) * (1.0 - smoothstep(29.4, 33.0, cycle))

func _car_x(seconds: float, scene_width: float, reversed: bool) -> float:
	# The far car slows for a pickup, waits, and accelerates back into traffic.
	if not reversed:
		var phase := fposmod(seconds, 60.0)
		if phase < 25.0:
			var t := phase / 25.0
			return lerpf(-210.0, 1300.0, 1.0 - pow(1.0 - t, 1.35))
		if phase < 30.0: return 1300.0
		var t := (phase - 30.0) / 30.0
		return lerpf(1300.0, scene_width + 210.0, t * t)
	var ring := scene_width + 420.0
	var distance := seconds * 65.0 + 68.0 * sin(seconds * 0.16)
	return scene_width + 25.0 - fposmod(distance - 535.0, ring)

func _passing_lane_amount(car_x: float, bus_x: float, reversed: bool) -> float:
	# Shift into the further lane before reaching the bus, then smoothly return.
	var bus_width := 170.0 if reversed else 160.0
	var direction := -1.0 if reversed else 1.0
	var relative := (car_x + 40.0 - (bus_x + bus_width / 2.0)) * direction
	return smoothstep(-240.0, -130.0, relative) * (1.0 - smoothstep(125.0, 210.0, relative))

# --- Round 11 (request 7): a private car pulls over at the marked crossing and
# lets a passenger out on the near sidewalk, then rejoins the flow. The 70 s cycle
# has a phase offset chosen so the pull-over lands while the near bus stands at
# its bay; everything derives from animation_time, like the buses and the family
# SUV, so the scene stays reproducible for screenshots and tests.
const DROPOFF_CYCLE := 70.0
const DROPOFF_PHASE := 22.4
const DROPOFF_CAR_SIZE := Vector2(88.0, 31.5)
const DROPOFF_CAR_Y := 501.5
const DROPOFF_STOP_X := 872.0
const DROPOFF_DOOR_DX := 36.0
const DROPOFF_PULL_IN := 17.4
const DROPOFF_EXIT_START := 17.95
const DROPOFF_EXIT_END := 19.6
const DROPOFF_DOOR_CLOSE := 21.4
const DROPOFF_DEPART_END := 35.4
const DROPOFF_WALK_SPEED := 19.0
const DROPOFF_WALK_Y := 552.2
# Lay-by painted on the waterfront lane where the green family car waits.
const LAYBY_X := 1288.0
const LAYBY_W := 116.0

func _keep_behind_traffic(x: float, lane: int, length: float) -> float:
	# The scripted cars share a lane with the traffic simulation, so they have to
	# respect the vehicle ahead themselves; otherwise the two bodies are drawn on
	# top of each other whenever one overtakes the other.
	var dir: int = Traffic.LANES[lane].dir
	var closest := INF
	var closest_x := 0.0
	var closest_len := 0.0
	for v in traffic.vehicles:
		if int(v.lane) != lane or str(v.kind) == "scooter": continue
		var other_x := float(v.x)
		var other_len := float(v.length)
		var gap: float = (other_x - (x + length)) if dir > 0 else (x - (other_x + other_len))
		if gap >= 12.0 or gap < -length * 2.0: continue
		if gap < closest:
			closest = gap
			closest_x = other_x
			closest_len = other_len
	if closest == INF: return x
	if dir > 0:
		return minf(x, closest_x - length - 12.0)
	return maxf(x, closest_x + closest_len + 12.0)

var _last_dropoff_open := false

func _dropoff_t() -> float:
	return fposmod(animation_time + DROPOFF_PHASE, DROPOFF_CYCLE)

func _dropoff_state(scene_width: float) -> Dictionary:
	var t := _dropoff_t()
	var car_x: float
	var speed: float
	var accel := 0.0
	if t < DROPOFF_PULL_IN:
		# Roll in from the right and bleed the speed off into the stop.
		var u := t / DROPOFF_PULL_IN
		car_x = lerpf(scene_width + 200.0, DROPOFF_STOP_X, 1.0 - pow(1.0 - u, 1.4))
		speed = 64.0 * pow(1.0 - u, 0.8) + 1.0
		accel = -30.0
	elif t < DROPOFF_DOOR_CLOSE:
		car_x = DROPOFF_STOP_X
		speed = 0.0
		accel = -10.0 if t < DROPOFF_EXIT_END else 0.0
	elif t < DROPOFF_DEPART_END:
		var u := (t - DROPOFF_DOOR_CLOSE) / (DROPOFF_DEPART_END - DROPOFF_DOOR_CLOSE)
		car_x = lerpf(DROPOFF_STOP_X, -300.0, pow(u, 1.5))
		speed = 20.0 + 76.0 * u
		accel = 26.0
	else:
		car_x = -300.0
		speed = 0.0
	# Only while it is really on the road: parking it off-screen must not drag it
	# back into view just because traffic happens to be near the left edge.
	if t < DROPOFF_DEPART_END and car_x > -220.0:
		car_x = _keep_behind_traffic(car_x, 1, DROPOFF_CAR_SIZE.x)
	# P0 (17.70..18.05) smoothstep open; P5 (19.55..20.40) smoothstep close so door
	# never hangs empty after the passenger walks away.
	var door := smoothstep(17.70, 18.05, t) * (1.0 - smoothstep(19.55, 20.40, t))
	var crack := smoothstep(17.65, 17.92, t) * (1.0 - smoothstep(19.90, 20.45, t))
	return {
		"t": t, "car_x": car_x, "speed": speed, "accel": accel, "door": door, "crack": crack,
		"car_visible": car_x > -260.0 and car_x < scene_width + 240.0,
		"stopped": speed < 6.0,
	}

func _draw_dropoff(bounds: Vector2) -> void:
	var s := _dropoff_state(bounds.x)
	if not bool(s.get("car_visible", false)): return
	var rect := Rect2(float(s.car_x), DROPOFF_CAR_Y, DROPOFF_CAR_SIZE.x, DROPOFF_CAR_SIZE.y)
	_draw_car(rect, bounds, true, bool(s.get("stopped", false)), float(s.speed), float(s.accel))
	# P0: warm cabin light in door crack, then dark open doorway with lit sill.
	var door: float = float(s.door)
	var crack: float = float(s.get("crack", 0.0))
	var dx: float = rect.position.x + DROPOFF_DOOR_DX - 6.0
	var dy: float = rect.position.y + rect.size.y * 0.36
	var dh: float = rect.size.y * 0.56
	if crack > 0.05 and door <= 0.12:
		draw_rect(Rect2(dx, dy + 1.0, 1.2, dh - 2.0), Color(1.0, 0.81, 0.54, 0.72 * crack))
	if door > 0.03:
		var dw := 12.5 * door
		draw_rect(Rect2(dx, dy, dw, dh), Color(0.06, 0.07, 0.09, 0.78))
		# Subtle warm interior dome-light glow at the top of the cabin opening.
		draw_rect(Rect2(dx + 1.0, dy + 0.8, maxf(1.0, dw - 2.0), 3.2), Color(1.0, 0.81, 0.54, 0.24 * door))
		draw_rect(Rect2(dx, dy + dh - 1.2, dw, 1.2), Color(0.55, 0.58, 0.58, 0.85))
		draw_rect(Rect2(dx + dw, dy, 0.9, dh), Color(0.10, 0.11, 0.13, 0.55))
	_hit_boxes.append({"kind": "dropoff", "id": "dropoff_car", "rect": rect})
	_note_vehicle(rect, -1, "car")

func _draw_car_alighting_crowd(p: Dictionary, ground_y: float) -> void:
	var alpha: float = _people_fade
	if alpha < 0.01: return
	var at := float(p.get("alight_t", 0.0))
	var door_x := float(p.get("door_x", float(p.x)))
	var bx := floorf(door_x - 3.0)
	# Ground shadow ALWAYS stays pinned on the pavement at ground_y (never slides off the car).
	var shadow_a := clampf(smoothstep(0.35, 1.35, at), 0.0, 1.0) * alpha
	if shadow_a > 0.05:
		draw_ellipse_shadow(Vector2(bx, ground_y), 1.0, shadow_a)
	if _is_hovered("crowd", p.id): _draw_mark(Vector2(bx, ground_y), 1.0)

	if at < 0.40:
		# P1 (0.00..0.40): rising silhouette inside the open doorway (2 discrete frames).
		var lift := 3.0 if at >= 0.20 else 0.0
		var sy := floorf(528.0 - lift)
		draw_rect(Rect2(bx - 1.5, sy - 9.0, 3.0, 3.0), Color(0.10, 0.12, 0.15, 0.90 * alpha))
		draw_rect(Rect2(bx - 3.0, sy - 6.0, 6.0, 4.0), Color(0.12, 0.15, 0.19, 0.90 * alpha))
		_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(bx - 10.0, sy - 16.0, 20.0, 26.0)})
		return

	var sheet: Texture2D = CROWD_STAND[int(p.sheet)]
	var tex: Texture2D = _flip(sheet)
	var src := Rect2(float(sheet.get_width() - 54), float(int(p.row) * 72), 54.0, 72.0)

	if at < 0.75:
		# P2 (0.40..0.75): upper body beside door, one leg stepping onto threshold y=531.
		var py := 531.0
		draw_rect(Rect2(bx - 1.0, py - 5.0, 2.5, 5.0), Color(0.16, 0.20, 0.26, alpha))
		draw_texture_rect_region(tex, Rect2(bx - 13.0, py - 34.0, 27.0, 34.0), src, Color(1, 1, 1, alpha * 0.92))
		_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(bx - 13.0, py - 34.0, 27.0, 34.0)})
		return

	if at < 1.20:
		# P3 (0.75..1.20): 4 discrete stepped descent frames (no floaty lerp!), with knee-bend crouch.
		var step_idx := clampi(int((at - 0.75) / 0.1125), 0, 3)
		var step_ys := [533.0, 539.0, 545.0, ground_y]
		var py: float = step_ys[step_idx]
		var crouch := 2.0 if step_idx == 3 else 1.0
		draw_texture_rect_region(tex, Rect2(bx - 13.0, py - 36.0 + crouch, 27.0, 36.0 - crouch), src, Color(1, 1, 1, alpha))
		_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(bx - 13.0, py - 36.0, 27.0, 36.0)})
		return

	# P4 (1.20..1.60): stands steady on pavement, 2-frame turn before walking off.
	var turn_dx := -1.0 if at >= 1.40 else 0.0
	var pos := Vector2(bx + turn_dx, ground_y)
	draw_texture_rect_region(tex, Rect2(pos.x - 13.0, pos.y - 36.0, 27.0, 36.0), src, Color(1, 1, 1, alpha))
	_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(pos.x - 13.0, pos.y - 36.0, 27.0, 36.0)})

static func _bike_knee(hip: Vector2, foot: Vector2, dir: float, thigh: float = 6.2, shin: float = 6.2) -> Vector2:
	var d := foot - hip
	var dist := clampf(d.length(), 2.0, thigh + shin - 0.2)
	var mid := hip + d.normalized() * (dist * 0.5)
	var h := sqrt(maxf(0.0, thigh * thigh - (dist * 0.5) * (dist * 0.5)))
	# Bend the knee forward in the riding direction (dir = -1 left, +1 right).
	var perp := Vector2(-d.y, d.x).normalized()
	if perp.x * dir < 0.0:
		perp = -perp
	return mid + perp * h

func _draw_bike_commuter(p: Dictionary) -> void:
	var alpha: float = _people_fade
	if alpha < 0.01: return
	var bx := float(p.x)
	var foot_y := StreetFurniture.BIKE_FOOT_Y
	var design := int(p.get("bike_design", 0))
	var riding := str(p.stage) == "bike_ride"
	var park_t := float(p.get("park_t", 0.0))
	var dir := -1 if int(p.get("dir", -1)) < 0 else 1
	var fdir := float(dir)
	var lock_blink := 0.0
	if not riding and park_t >= 0.60 and park_t < 1.32:
		lock_blink = 1.0 if int((park_t - 0.60) / 0.12) % 2 == 0 else 0.0
	var wheel_angle := float(p.walk_distance) / 2.6 if riding else 0.0

	var sheet: Texture2D = CROWD_STAND[int(p.sheet)]
	var tex: Texture2D = Art.smooth(sheet) if dir >= 0 else _flip(sheet)
	var src_x := 0.0 if dir >= 0 else float(sheet.get_width() - 54)
	var src_full := Rect2(src_x, float(int(p.row) * 72), 54.0, 72.0)

	if riding:
		# Exact bike anchor points from tools/gen_street_props.py (26x22 cell),
		# mirrored automatically when riding left (dir = -1).
		var saddle_dx := 9.6 if dir >= 0 else (26.0 - 9.6)
		var bar_dx := 18.7 if dir >= 0 else (26.0 - 18.7)
		var bb_dx := 10.9 if dir >= 0 else (26.0 - 10.9)
		var hip := Vector2(bx + saddle_dx, foot_y - 17.2)
		var bar := Vector2(bx + bar_dx, foot_y - 17.6)
		var bb := Vector2(bx + bb_dx, foot_y - 8.3)
		var crank_a := wheel_angle * 0.95
		var far_foot := bb + Vector2(cos(crank_a + PI) * fdir * 2.6, sin(crank_a + PI) * 2.6)
		var near_foot := bb + Vector2(cos(crank_a) * fdir * 2.6, sin(crank_a) * 2.6)
		var far_knee := _bike_knee(hip + Vector2(0.0, 0.5), far_foot, fdir)
		var near_knee := _bike_knee(hip + Vector2(0.0, 0.5), near_foot, fdir)
		var pants_palette := [Color("2b3442"), Color("394452"), Color("433c36"), Color("2f3e46")]
		var pants: Color = pants_palette[int(p.id) % pants_palette.size()]
		var pants_far := pants.darkened(0.28)
		var shoe := Color("20252c")
		var skin := Color("d8a18c")
		var sleeve := Color("3b4654")
		var bob := 0.7 if sin(crank_a * 2.0) > 0.35 else 0.0
		var shoulder := hip + Vector2(fdir * 3.0, -8.8 + bob)
		var elbow := shoulder.lerp(bar, 0.52) + Vector2(0.0, 1.4)

		# 1. Far arm & far pedaling leg BEHIND the bike frame.
		draw_line(shoulder + Vector2(fdir * 0.8, 0.4), bar + Vector2(fdir * 0.8, -0.4), Color(sleeve.darkened(0.25), alpha), 1.4)
		draw_line(hip + Vector2(0.0, 0.5), far_knee, Color(pants_far, alpha), 2.2)
		draw_line(far_knee, far_foot, Color(pants_far, alpha), 1.9)
		draw_rect(Rect2(far_foot.x - 1.2, far_foot.y - 0.6, 2.6, 1.4), Color(shoe, alpha))

		# 2. The shared bike (facing travel direction, both wheels spinning).
		StreetFurniture.draw_riding_bike(self, bx, foot_y, design, wheel_angle, 0.0, dir)

		# 3. Rider upper body (head + leaning torso cropped cleanly at waist, sitting on saddle).
		var torso_src := Rect2(src_x, float(int(p.row) * 72), 54.0, 39.0)
		var torso_dst := Rect2(hip.x + fdir * 2.2 - 12.5, hip.y - 19.8 + bob, 25.0, 19.5)
		if _is_hovered("crowd", p.id): _draw_mark(Vector2(bx + 13.0, foot_y), 1.0)
		draw_texture_rect_region(tex, torso_dst, torso_src, Color(1, 1, 1, alpha))

		# 4. Near pedaling leg & near gripping arm IN FRONT OF the bike frame.
		draw_line(hip + Vector2(-fdir * 0.4, 0.6), near_knee, Color(pants, alpha), 2.4)
		draw_line(near_knee, near_foot, Color(pants, alpha), 2.0)
		draw_rect(Rect2(near_foot.x - 1.3, near_foot.y - 0.6, 2.8, 1.5), Color(shoe, alpha))
		draw_line(shoulder, elbow, Color(sleeve, alpha), 1.6)
		draw_line(elbow, bar, Color(sleeve, alpha), 1.45)
		draw_rect(Rect2(bar.x - 0.8, bar.y - 0.8, 1.8, 1.6), Color(skin, alpha))
		_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(bx - 1.0, foot_y - 38.0, 29.0, 38.0)})
	else:
		# Smooth dismount & lock sequence:
		# 0.00..0.45s: stop & put foot down; 0.45..0.95s: step off & reach to lock; 0.95..1.40s: lock blinks & turn.
		var bike_dir := 1 if park_t >= 1.15 else dir
		StreetFurniture.draw_riding_bike(self, bx, foot_y, design, 0.0, lock_blink, bike_dir)
		var step_u := smoothstep(0.0, 0.50, park_t)
		var off_x := floorf(bx + lerpf(16.0, 21.0, step_u))
		var off_y := floorf(lerpf(foot_y - 2.0, 552.0, step_u))
		draw_ellipse_shadow(Vector2(off_x, 552.0), 0.95, alpha)
		if _is_hovered("crowd", p.id): _draw_mark(Vector2(off_x, 552.0), 1.0)
		draw_texture_rect_region(tex, Rect2(off_x - 13.0, off_y - 36.0, 27.0, 36.0), src_full, Color(1, 1, 1, alpha))
		# Reach hand down to press the smart-lock while locking (0.45..1.05s).
		if park_t >= 0.45 and park_t < 1.05:
			var lock_x := bx + (7.9 if bike_dir >= 0 else (26.0 - 7.9))
			var lock_pt := Vector2(lock_x, foot_y - 6.8)
			var sh := Vector2(off_x - 2.0, off_y - 23.0)
			draw_line(sh, lock_pt, Color(0.24, 0.28, 0.34, alpha), 1.4)
			draw_rect(Rect2(lock_pt.x - 0.8, lock_pt.y - 0.8, 1.6, 1.6), Color(0.85, 0.63, 0.55, alpha))
		_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(off_x - 13.0, off_y - 36.0, 27.0, 36.0)})

var _px_scale := 1.0
var _px_scale_vec := Vector2.ONE
var _px_origin := Vector2.ZERO
# Metrics only (.tools/verify_pass6.gd): render vehicles the round-5 way to
# measure the shimmer before/after under identical conditions.
var legacy_vehicle_draw := false

func _snap_axis_scale(v: float, origin: float, sc: float) -> float:
	if sc <= 0.0: return v
	if legacy_vehicle_draw: return roundf(v * sc) / sc
	return (roundf(origin + v * sc) - origin) / sc

func _snap_axis(v: float, origin: float) -> float:
	return _snap_axis_scale(v, origin, _px_scale)

func _snap(v: float) -> float:
	return _snap_axis_scale(v, _px_origin.x, _px_scale_vec.x)

func _snap_point(p: Vector2) -> Vector2:
	return Vector2(_snap_axis_scale(p.x, _px_origin.x, _px_scale_vec.x), _snap_axis_scale(p.y, _px_origin.y, _px_scale_vec.y))

func _snap_rect(r: Rect2) -> Rect2:
	return Rect2(_snap_point(r.position), r.size)

func _snap_box(r: Rect2) -> Rect2:
	if _px_scale_vec.x <= 0.0 or _px_scale_vec.y <= 0.0: return r
	var p0 := _snap_point(r.position)
	var sx := maxi(1, roundi(r.size.x * _px_scale_vec.x)) / _px_scale_vec.x
	var sy := maxi(1, roundi(r.size.y * _px_scale_vec.y)) / _px_scale_vec.y
	return Rect2(p0, Vector2(sx, sy))

const CAR_WHEEL := [[1.0, Color("252d35")], [0.72, Color("8a959b")], [0.5, Color("3a454d")], [0.2, Color("c5cccb")]]
const BUS_WHEEL := [[0.78, Color("59626d")], [0.56, Color("a8adb0")], [0.3, Color("333e4b")]]
const TRAIN_WHEEL := [[1.0, Color("3d4955")], [0.4, Color("a7abb0")]]

func _draw_wheel(center: Vector2, radius: float, angle_rad: float = 0.0) -> void:
	# 12-step pre-baked 3D twin-spoke alloy wheel & brake caliper rotating smoothly by travel distance!
	Art.draw_wheel_3d(self, "car", center, radius, angle_rad)

func _collect_vehicle_fx_entries(scene_width: float) -> Array:
	var entries: Array = []
	var far_bus_x := _bus_x(Transit.phase("far_bus", animation_time), scene_width, false)
	var near_bus_x := _bus_x(Transit.phase("near_bus", animation_time), scene_width, true)
	entries.append({"key": "far_bus", "lane": 0, "dir": 1, "kind": "bus", "x": far_bus_x, "rect": Rect2(far_bus_x, FAR_BUS_Y, 160.0, 43.0)})
	entries.append({"key": "near_bus", "lane": 1, "dir": -1, "kind": "bus", "x": near_bus_x, "rect": Rect2(near_bus_x, 487.3, 170.0, 45.7)})
	if _pickup_car_active():
		var far_car_x := _pickup_car_x()
		var far_offset := _passing_lane_amount(far_car_x, far_bus_x, false) * 10.0
		entries.append({"key": "pickup_car", "lane": 0, "dir": 1, "kind": "suv", "x": far_car_x, "rect": Rect2(far_car_x, 472.5 - far_offset - _pickup_pull_in(), 88.0, 31.5)})
	for v in traffic.vehicles:
		var dir: int = Traffic.LANES[v.lane].dir
		if v.kind == "scooter":
			var base_y: float = 485.0 if v.lane == 0 else 531.0
			entries.append({"key": "flow:%d" % int(v.id), "lane": int(v.lane), "dir": dir, "kind": "scooter", "x": float(v.x), "rect": Rect2(float(v.x), base_y - 25.0, 32.0, 26.0)})
		else:
			var type := VehicleArt.get_type(str(v.kind))
			var sz := Vector2(float(type.len), float(type.height))
			var vy: float = float(type.y[int(v.lane)]) - float(v.pass) * 10.0
			entries.append({"key": "flow:%d" % int(v.id), "lane": int(v.lane), "dir": dir, "kind": str(type.kind), "x": float(v.x), "rect": Rect2(float(v.x), vy, sz.x, sz.y)})
	return entries

func _draw_bus(target: Rect2, bounds: Vector2, reversed: bool) -> void:
	var bus_key := "near_bus" if reversed else "far_bus"
	var mot := vehicle_fx.motion_for(bus_key)
	var spd := float(mot.get("speed", 0.0))
	var acc := float(mot.get("accel", 0.0))
	var bob := sin(target.position.x * 0.14) * 0.22 if spd > 5.0 else 0.0
	var texture: Texture2D = bus_reversed if reversed else Art.smooth(SHENZHEN_BUS)
	var body_rect := _snap_rect(Rect2(target.position.x, target.position.y + bob, target.size.x, target.size.y))
	VehicleFX.draw_shadow(self, target, "bus")
	_draw_vehicle(texture, BUS_SOURCE, body_rect, bounds, reversed)
	var door_open: float = Transit.bus_doors_for(bus_key, animation_time)
	var door_x := body_rect.position.x + body_rect.size.x * (0.59 if reversed else 0.41)
	if door_open > 0.01:
		_draw_open_door(_snap_box(Rect2(door_x - 5.5 * door_open, body_rect.position.y + body_rect.size.y * 0.23, 11.0 * door_open, body_rect.size.y * 0.68)), bounds)
	var sign_rect := _snap_box(Rect2(body_rect.position.x + body_rect.size.x * (0.19 if reversed else 0.71), body_rect.position.y + body_rect.size.y * 0.21, body_rect.size.x * 0.10, body_rect.size.y * 0.08))
	if sign_rect.position.x >= 0.0 and sign_rect.end.x <= bounds.x:
		draw_rect(sign_rect, Color("13232b"))
		draw_string(_screen_font, _snap_point(sign_rect.position + Vector2(2.0, sign_rect.size.y * 0.85)), "3", HORIZONTAL_ALIGNMENT_LEFT, sign_rect.size.x * 0.9, 6, Color("ffc875"))
	var radius := target.size.y * 0.122
	var wheel_rot := target.position.x / maxf(radius, 1.0)
	for fraction in [0.252, 0.76]:
		var fx: float = 1.0 - fraction if reversed else fraction
		var center := _snap_point(target.position + Vector2(target.size.x * fx, target.size.y * 0.85))
		if center.x < radius or center.x > bounds.x - radius: continue
		Art.draw_wheel_3d(self, "bus", center, radius, wheel_rot)
	VehicleFX.draw_body_polish_and_wind(self, body_rect, -1 if reversed else 1, "bus", spd, acc, bounds.x)

func _draw_car(target: Rect2, bounds: Vector2, reversed: bool, signalling: bool, speed_override := -1.0, accel_override := 0.0) -> void:
	# Near lane: yellow SU7 sedan; waterfront lane: green YU7 crossover.
	var mot := vehicle_fx.motion_for("pickup_car")
	var spd := speed_override if speed_override >= 0.0 else float(mot.get("speed", 0.0))
	var acc := accel_override if speed_override >= 0.0 else float(mot.get("accel", 0.0))
	var bob := sin(target.position.x * 0.20) * 0.24 if spd > 5.0 else 0.0
	var texture: Texture2D = su7_reversed if reversed else Art.smooth(YU7_GREEN)
	var source: Rect2 = SU7_SOURCE if reversed else YU7_SOURCE
	var body_rect := _snap_rect(Rect2(target.position.x, target.position.y + bob, target.size.x, target.size.y))
	VehicleFX.draw_shadow(self, target, "suv")
	_draw_vehicle(texture, source, body_rect, bounds, reversed)
	var radius := target.size.y * 0.162
	var wheel_rot := target.position.x / maxf(radius, 1.0)
	var wheel_positions: Array = [0.198, 0.815] if reversed else [0.212, 0.82]
	var wheel_y := 0.76 if reversed else 0.75
	for fraction in wheel_positions:
		var fx: float = 1.0 - fraction if reversed else fraction
		var center := target.position + Vector2(target.size.x * fx, target.size.y * wheel_y)
		if center.x < radius or center.x > bounds.x - radius: continue
		_draw_wheel(center, radius, wheel_rot)
	VehicleFX.draw_body_polish_and_wind(self, body_rect, -1 if reversed else 1, "suv", spd, acc, bounds.x)
	if signalling and fposmod(animation_time, 1.0) < 0.55:
		var light_x := body_rect.position.x + body_rect.size.x * (0.96 if reversed else 0.04)
		if light_x >= 0.0 and light_x <= bounds.x:
			draw_circle(Vector2(light_x, body_rect.position.y + body_rect.size.y * 0.57), 2.2, Color(1.0, 0.63, 0.18, 0.35))
			draw_rect(Rect2(light_x - 1.2, body_rect.position.y + body_rect.size.y * 0.57 - 0.7, 2.4, 1.4), Color("ffbe45"))

func _note_vehicle(body: Rect2, forward: int, kind: String) -> void:
	_vehicle_lights.append({"rect": body, "dir": forward, "kind": kind})

func _raw_texture(texture: Texture2D) -> Texture2D:
	# Art.smooth() refuses to wrap another CanvasTexture, so unwrap first.
	if texture is CanvasTexture: return (texture as CanvasTexture).diffuse_texture
	return texture

func _flip(texture: Texture2D) -> Texture2D:
	# The fleet catalogue hands out CanvasTexture wrappers; Art.flipped() needs real
	var base: Texture2D = texture
	if base is CanvasTexture: base = (base as CanvasTexture).diffuse_texture
	if not _flipped.has(base): _flipped[base] = Art.flipped(base)
	return _flipped[base]

func _draw_crowd(promenade: bool) -> void:
	for p in crowd.people:
		if p.promenade != promenade: continue
		if p.stage in ["walk", "wait_bus"]:
			var scale := 0.78 if promenade else 1.0
			var pos := Vector2(p.x, FAR_WALK_Y if promenade else 551.8 + p.lane * 1.1)
			var alpha := 1.0
			if p.trip == "to_metro" and not p.boards: alpha = clampf(absf(float(p.x) - float(p.target)) / 14.0, 0.0, 1.0)
			if p.trip == "from_metro" and promenade: alpha = clampf(absf(float(p.x) - float(p.spawn_x)) / 14.0, 0.0, 1.0)
			_draw_crowd_person(p, pos, scale, alpha, p.stage == "wait_bus")
			if _is_raining() and p.umbrella and alpha > 0.5 and p.stage != "wait_bus":
				_draw_umbrella(pos + Vector2(0, -34 * scale), scale, p.id, 1.0)
		elif not promenade and p.stage in ["board_bus", "alight_bus"]:
			var t := clampf(float(p.get("board_t", 0.0)), 0.0, 1.0)
			var stand_y: float = 551.8 + float(p.lane) * 1.1
			var y := lerpf(stand_y, 515.0, smoothstep(0.0, 0.55, t)) - 2.5 * smoothstep(0.4, 0.65, t)
			var sc := 1.0 - 0.12 * smoothstep(0.5, 1.0, t)
			var alpha := 1.0 - smoothstep(0.58, 1.0, t)
			_draw_crowd_person(p, Vector2(float(p.x), y), sc, alpha, false)
		elif p.stage == "missed_bus":
			# The door closed in front of them: stand stuck at the kerb and sigh.
			var m_scale := 0.78 if promenade else 1.0
			var m_pos := Vector2(float(p.x), (FAR_WALK_Y - 1.4) if promenade else 551.8 + float(p.lane) * 1.1)
			_draw_crowd_person(p, m_pos, m_scale, 1.0, true)
			ActorPoses.draw_missed_mood(self, m_pos, m_scale, int(p.id), float(p.get("mood_t", 0.0)))
			if _is_raining() and p.umbrella:
				_draw_umbrella(m_pos + Vector2(0, -34 * m_scale), m_scale, p.id, 1.0)

func _draw_crowd_platform() -> void:
	var metro_soon := Transit.metro_arrival_now(animation_time) <= 6
	for p in crowd.people:
		if p.stage not in ["platform", "wait_metro", "missed_metro"]: continue
		var pos := Vector2(float(p.x), Station.WALK_Y + float(int(p.lane) % 2) * 3.0)
		_draw_crowd_person(p, pos, 1.0, 1.0, p.stage != "platform")
		if p.stage == "wait_metro":
			var pm_mode: String = ["phone", "phone", "book"][int(p.seed) % 3]
			var pm_glow := ActorPoses.draw_waiting_prop(self, pos, 1.0, int(p.id), pm_mode, animation_time, metro_soon, int(p.dir))
			if pm_glow != Vector2.ZERO: _phone_glows.append(pm_glow)
		if p.stage == "missed_metro":
			ActorPoses.draw_missed_mood(self, pos, 1.0, int(p.id), float(p.get("mood_t", 0.0)))

func _draw_crowd_person(p: Dictionary, pos: Vector2, scale: float, alpha: float, standing: bool, record_hit: bool = true) -> void:
	alpha *= _people_fade
	if alpha < 0.01: return
	var sheet: Texture2D = CROWD_SHEETS[p.sheet]
	var riding: bool = p.stage == "ride" or standing
	if riding: sheet = CROWD_STAND[p.sheet]   # upright, feet together on the steps
	var frame := 0 if riding else int(p.walk_distance / 2.1) % 8
	var src := Rect2(frame * 54, p.row * 72, 54, 72)
	var texture: Texture2D = Art.smooth(sheet)
	var facing: int = (1 if p.down else -1) if riding else p.dir
	if facing < 0:
		texture = _flip(sheet)
		src.position.x = sheet.get_width() - src.end.x
	draw_ellipse_shadow(pos, scale, alpha)
	if _is_hovered("crowd", p.id): _draw_mark(pos, scale)
	var startle := _startle(1000 + int(p.id)) if str(p.desc).contains("女") and p.stage == "walk" else 0.0
	pos.y -= 2.5 * startle * scale
	draw_texture_rect_region(texture, Rect2(pos.x - 13 * scale, pos.y - 36 * scale, 27 * scale, 36 * scale), src, Color(1, 1, 1, alpha))
	_draw_startle(pos, scale, startle * alpha)
	if record_hit and alpha > 0.25:
		_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(pos.x - 13 * scale, pos.y - 36 * scale, 27 * scale, 36 * scale)})

var _idle_frames := {}

func _idle_frame(sheet: Texture2D, frames: int, row: int, cell_height: float) -> int:
	# The walk frame whose feet are closest together reads as standing still.
	var key := "%d:%d" % [sheet.get_instance_id(), row]
	if _idle_frames.has(key): return _idle_frames[key]
	var image := sheet.get_image()
	if image.is_compressed(): image.decompress()
	var cell := Vector2i(image.get_width() / frames, int(cell_height))
	var best := 0
	var best_spread := INF
	for f in range(frames):
		var low := cell.x
		var high := -1
		for y in range(int(cell.y * 0.86), int(cell.y * 0.98)):
			for x in range(cell.x):
				if image.get_pixel(f * cell.x + x, row * cell.y + y).a > 0.5:
					low = mini(low, x)
					high = maxi(high, x)
		var spread := float(high - low) if high >= 0 else INF
		if spread < best_spread:
			best_spread = spread
			best = f
	_idle_frames[key] = best
	_idle_spread[key] = best_spread / float(cell.x) if best_spread < INF else 0.2
	return best

var _idle_spread := {}

func _leg_squeeze(sheet: Texture2D, row: int) -> float:
	var key := "%d:%d" % [sheet.get_instance_id(), row]
	if not _idle_spread.has(key): return 1.0
	# Feet together span about a fifth of the cell; never squeeze below 45 %.
	return clampf(0.2 / maxf(float(_idle_spread[key]), 0.01), 0.45, 1.0)

func _traffic_obstacles() -> Array:
	var width := BACKDROP.get_width()
	var list := [
		{"lane": 0, "x": _bus_x(Transit.phase("far_bus", animation_time), width, false), "width": 160.0},
		{"lane": 1, "x": _bus_x(Transit.phase("near_bus", animation_time), width, true), "width": 170.0}]
	if _pickup_car_active():
		# The family SUV shares the far lane, so flow traffic keeps a bumper gap
		# behind it exactly like it does for the drop-off car.
		list.append({"lane": 0, "x": _pickup_car_x(), "width": 88.0, "block": true, "speed": _pickup_car_speed()})
	var dropoff := _dropoff_state(width)
	if bool(dropoff.get("car_visible", false)) and float(dropoff.car_x) < width:
		# From the moment it enters the road until it has driven off,
		# the near lane belongs to the drop-off car; traffic queues behind it.
		list.append({"lane": 1, "x": float(dropoff.car_x), "width": 88.0, "block": true, "speed": float(dropoff.get("speed", 0.0))})
	return list

func _pickup_car_x() -> float:
	# The family SUV shares the far lane with flow traffic, so it must keep a
	# bumper gap behind whatever is ahead of it; otherwise the two bodies overlap
	# when the flow catches up. While it stands in the lay-by it is not clamped,
	# the flow behind it queues instead (see _traffic_obstacles).
	var width := BACKDROP.get_width()
	var x := _car_x(animation_time, width, false)
	var phase := fposmod(animation_time, 60.0)
	if phase >= 24.6 and phase < 30.6: return x
	return _keep_behind_traffic(x, 0, 88.0)

func _pickup_car_speed() -> float:
	# How fast the family car is actually moving, so flow traffic can follow it
	# instead of braking as if it were parked.
	var width := BACKDROP.get_width()
	var ahead := _car_x(animation_time + 0.1, width, false)
	return absf(ahead - _car_x(animation_time, width, false)) / 0.1

func _pickup_car_active() -> bool:
	# The family SUV that collects resident 11 only runs while they are up.
	return _resident_awake(residents.people[10])

func _draw_flow_vehicle(v: Dictionary, bounds: Vector2) -> void:
	var dir: int = Traffic.LANES[v.lane].dir
	var mot := vehicle_fx.motion_for("flow:%d" % int(v.id))
	var spd := float(mot.get("speed", float(v.speed)))
	var acc := float(mot.get("accel", 0.0))
	if v.kind == "scooter":
		var base_y: float = 485.0 if v.lane == 0 else 531.0
		var rect := _snap_rect(Rect2(v.x, base_y - 25.0, 32.0, 26.0))
		VehicleFX.draw_shadow(self, rect, "scooter")
		var src := Rect2((int(absf(v.x) / 5.0) % 4) * 64, v.rider * 52, 64, 52)
		var texture: Texture2D = Art.smooth(SCOOTER)
		if dir < 0:
			texture = _flip(SCOOTER)
			src.position.x = SCOOTER.get_width() - src.end.x
		if _is_hovered("traffic", v.id): draw_texture_rect(Art.glow(), rect.grow(8.0), false, Color(1.0, 0.75, 0.45, 0.4))
		_draw_vehicle(texture, src, rect, bounds)
		VehicleFX.draw_body_polish_and_wind(self, rect, dir, "scooter", spd, acc, bounds.x)
		_hit_boxes.append({"kind": "traffic", "id": v.id, "rect": rect})
		_note_vehicle(rect, dir, "scooter")
		return
	# Every private car comes from the fleet catalogue (scripts/vehicle_art.gd):
	# body metrics, pre-cropped repaint texture and wheel placement all live there.
	var type := VehicleArt.get_type(str(v.kind))
	var size := Vector2(float(type.len), float(type.height))
	var y: float = float(type.y[int(v.lane)]) - float(v.pass) * 10.0
	var base_target := Rect2(float(v.x), y, size.x, size.y)
	var bob := sin(float(v.x) * 0.22 + float(v.id)) * 0.24 if spd > 5.0 else 0.0
	var target := _snap_rect(Rect2(base_target.position.x, base_target.position.y + bob, size.x, size.y))
	VehicleFX.draw_shadow(self, base_target, str(type.shadow))
	var texture: Texture2D = VehicleArt.paint_texture(str(type.kind), str(v.get("colour", "")))
	var source: Rect2 = type.source
	if _is_hovered("traffic", v.id): draw_texture_rect(Art.glow(), target.grow(10.0), false, Color(1.0, 0.75, 0.45, 0.4))
	_draw_vehicle(Art.smooth(_raw_texture(texture)) if dir > 0 else _flip(texture), source, target, bounds, dir < 0)
	var radius := base_target.size.y * float(type.wheel_r)
	var wheel_rot := float(v.x) / maxf(radius, 1.0)
	for fraction in (type.wheels as Array):
		var fx: float = float(fraction) if dir > 0 else 1.0 - float(fraction)
		var center := base_target.position + Vector2(base_target.size.x * fx, base_target.size.y * float(type.wheel_y))
		if center.x < radius or center.x > bounds.x - radius: continue
		_draw_wheel(center, radius, wheel_rot)
	VehicleFX.draw_body_polish_and_wind(self, target, dir, str(type.kind), spd, acc, bounds.x)
	if bool(type.taxi):
		var sign_rect := Rect2(target.position.x + target.size.x * (0.47 if dir > 0 else 0.42), target.position.y - 2.2, 10.0, 3.4)
		var vacant: bool = v.passengers == 0
		draw_rect(sign_rect.grow(0.4), Color("3a4148"))
		draw_rect(sign_rect, Color("1b1f24") if vacant else Color("f3f5f2"))
		draw_string(_screen_font, sign_rect.position + Vector2(1.2, 2.9), "空车" if vacant else "TAXI", HORIZONTAL_ALIGNMENT_LEFT, 9, 2.8, Color("ff4a3a") if vacant else Color("1f6fb8"))
	if v.pass > 0.1 and fposmod(animation_time + v.id * 0.37, 1.0) < 0.55:
		var light_x := target.position.x + target.size.x * (0.04 if dir > 0 else 0.96)
		draw_rect(Rect2(light_x - 1.2, target.position.y + target.size.y * 0.57 - 0.7, 2.4, 1.4), Color("ffbe45"))
	_hit_boxes.append({"kind": "traffic", "id": v.id, "rect": target})
	_note_vehicle(target, dir, "car")

func _draw_metro_train_and_doors(bounds: Vector2) -> void:
	# Keep subpixel floating-point position for ultra-smooth 60fps easing without 1px snapping jitter!
	var train_target := Rect2(Transit.train_x_now(animation_time, bounds.x), Station.TRAIN_Y, 660.0, 55.5)
	var metro_tex := Art.metro_livery(METRO_BASE, METRO_MASK, MetroLine.colour(), MetroLine.number())
	_draw_vehicle(metro_tex, METRO_NEW_SOURCE, train_target, bounds)
	_draw_train_wheels(train_target, bounds)
	_draw_train_signs(train_target, bounds)
	if train_target.end.x > 0.0 and train_target.position.x < bounds.x:
		_hit_boxes.append({"kind": "metro", "id": "metro", "rect": train_target.intersection(Rect2(0, 0, bounds.x, 724))})
	var doors: float = Transit.train_doors_now(animation_time)
	if doors > 0.01:
		for fraction in Transit.TRAIN_DOOR_FRACTIONS:
			var x: float = train_target.position.x + train_target.size.x * fraction
			_draw_open_door(Rect2(x - 5.0 * doors, Station.TRAIN_Y + 14.0, 10.0 * doors, 35.0), bounds)

func _draw_traffic(bounds: Vector2) -> void:
	_vehicle_lights.clear()
	var far_bus_x := _bus_x(Transit.phase("far_bus", animation_time), bounds.x, false)
	var near_bus_x := _bus_x(Transit.phase("near_bus", animation_time), bounds.x, true)
	var far_car_x := _pickup_car_x()
	var far_offset := _passing_lane_amount(far_car_x, far_bus_x, false) * 10.0
	# Y-sort far-lane flow vehicles so passing cars sit behind outer-lane cars
	var far_flow: Array = traffic.vehicles.filter(func(v): return v.lane == 0)
	far_flow.sort_custom(func(a, b): return (float(a.pass) > float(b.pass)))
	for v in far_flow:
		_draw_flow_vehicle(v, bounds)
	if _pickup_car_active():
		var pickup_y := 472.5 - far_offset - _pickup_pull_in()
		var pickup_rect := Rect2(far_car_x, pickup_y, 88, 31.5)
		_draw_car(pickup_rect, bounds, false, far_offset > 1.0 or fposmod(animation_time, 60.0) >= 22.0 and fposmod(animation_time, 60.0) < 32.0)
		_note_vehicle(pickup_rect, 1, "car")
		if pickup_rect.end.x > 0.0 and pickup_rect.position.x < bounds.x:
			_hit_boxes.append({"kind": "pickup", "id": "pickup_car", "rect": pickup_rect})
	_draw_bus(Rect2(far_bus_x, FAR_BUS_Y, 160, 43), bounds, false)
	vehicle_fx.draw_lane_fx(self, 0, bounds.x)
	_draw_far_bus_riders()
	# Central guard fence separates far & near carriageways (occludes far wheels & dust)
	StreetDetails.draw_road_barrier(self, bounds.x)
	var near_cars: Array = traffic.vehicles.filter(func(v): return v.lane == 1 and v.kind != "scooter")
	near_cars.sort_custom(func(a, b): return (float(a.pass) > float(b.pass)))
	for v in near_cars:
		_draw_flow_vehicle(v, bounds)
	_draw_dropoff(bounds)
	_draw_bus(Rect2(near_bus_x, 487.3, 170, 45.7), bounds, true)
	for v in traffic.vehicles:
		if v.lane == 1 and v.kind == "scooter": _draw_flow_vehicle(v, bounds)
	vehicle_fx.draw_lane_fx(self, 1, bounds.x)
	_note_vehicle(_snap_rect(Rect2(far_bus_x, FAR_BUS_Y, 160, 43)), 1, "bus")
	_note_vehicle(_snap_rect(Rect2(near_bus_x, 487.3, 170, 45.7)), -1, "bus")
	for bus in [["far_bus", Rect2(far_bus_x, FAR_BUS_Y, 160, 43)], ["near_bus", Rect2(near_bus_x, 487.3, 170, 45.7)]]:
		if (bus[1] as Rect2).end.x > 0.0 and (bus[1] as Rect2).position.x < bounds.x:
			if _is_hovered("bus", bus[0]): draw_texture_rect(Art.glow(), (bus[1] as Rect2).grow(10.0), false, Color(1.0, 0.75, 0.45, 0.25))
			_hit_boxes.append({"kind": "bus", "id": bus[0], "rect": bus[1]})

func _draw_train_wheels(target: Rect2, bounds: Vector2) -> void:
	var rot := target.position.x / 2.2
	for fraction in [0.045, 0.075, 0.157, 0.181, 0.225, 0.259, 0.302, 0.34, 0.376, 0.414, 0.454, 0.486, 0.529, 0.558, 0.605, 0.635, 0.68, 0.707, 0.755, 0.787, 0.829, 0.862, 0.904, 0.94]:
		var center := _snap_point(target.position + Vector2(target.size.x * fraction, target.size.y * 0.88))
		if center.x < 2.0 or center.x > bounds.x - 2.0: continue
		Art.draw_wheel_3d(self, "train", center, 2.1, rot)

func _draw_open_door(rect: Rect2, bounds: Vector2) -> void:
	if rect.size.x < 0.2: return
	var clipped := rect.intersection(Rect2(Vector2.ZERO, bounds))
	if not clipped.has_area(): return
	var ceiling := Color("e4ebea")
	var floor_colour := Color("8e9a9e")
	draw_polygon(PackedVector2Array([clipped.position, Vector2(clipped.end.x, clipped.position.y), clipped.end, Vector2(clipped.position.x, clipped.end.y)]),
		PackedColorArray([ceiling, ceiling, floor_colour, floor_colour]))
	if rect.size.x > 3.0:
		var pole_x := rect.get_center().x
		if pole_x > clipped.position.x and pole_x < clipped.end.x:
			draw_line(Vector2(pole_x, clipped.position.y + 1.0), Vector2(pole_x, clipped.end.y - 2.0), Color("c9ced0"), 1.0)
		draw_line(Vector2(clipped.position.x + 0.5, clipped.position.y), Vector2(clipped.position.x + 0.5, clipped.end.y), Color("2a3238"), 1.0)
		draw_line(Vector2(clipped.end.x - 0.5, clipped.position.y), Vector2(clipped.end.x - 0.5, clipped.end.y), Color("2a3238"), 1.0)
		draw_line(Vector2(clipped.position.x, clipped.end.y - 1.0), Vector2(clipped.end.x, clipped.end.y - 1.0), Color("b9c0c2"), 1.5)

func _draw_train_signs(target: Rect2, bounds: Vector2) -> void:
	for car in range(6):
		var x := target.position.x + target.size.x * (car / 6.0 + 0.048)
		var board := _snap_box(Rect2(x, target.position.y + 12.2, 28.0, 5.2))
		if board.end.x < 0.0 or board.position.x > bounds.x: continue
		draw_rect(_snap_box(board.grow(0.5)), Color("2d353d"))
		draw_rect(board, Color("100e0c"))
		var ring_c := _snap_point(Vector2(board.position.x + 2.8, board.get_center().y))
		Art.draw_rings(self, MetroLine.ring_key(), [[1.0, MetroLine.colour()]], ring_c, 2.0)
		var num_txt := MetroLine.number()
		draw_string(_screen_font, _snap_point(Vector2(board.position.x + (1.0 if num_txt.length() > 1 else 1.7), board.end.y - 1.1)), num_txt, HORIZONTAL_ALIGNMENT_LEFT, 4.5, 3.6, Color.WHITE)
		draw_string(_screen_font, _snap_point(Vector2(board.position.x + 6.0, board.end.y - 1.1)), "%s %s" % [MetroLine.line(), MetroLine.toward()], HORIZONTAL_ALIGNMENT_LEFT, 21.5, 3.8, Color("ffb23e"))

func _bus_x(seconds: float, scene_width: float, reversed: bool) -> float:
	var cycle := fposmod(seconds, 70.0)
	var distance: float
	var stop_distance: float = scene_width * 0.5 - 90.0 if reversed else Residents.FAR_BUS_X
	if cycle < 25.0:
		var t := cycle / 25.0
		distance = lerpf(-210.0, stop_distance, 1.0 - pow(1.0 - t, 2.0))
	elif cycle < 33.0:
		distance = stop_distance
	else:
		var t := (cycle - 33.0) / 37.0
		distance = lerpf(stop_distance, scene_width + 210.0, t * t)
	return scene_width - distance - 176.3 if reversed else distance

func _draw_compact_escalators() -> void:
	# Drawn strictly BEFORE _draw_ground_slab() and _draw_foreground() so the entire
	# above-ground / upper landing portion of the escalators sits INSIDE the subway
	# entrance pavilion and concrete ground slab, visually emerging only below y = 564!
	var shift := _current_station_shift()
	Station.draw_escalator(self, false, shift, _escalator_time, true)
	_draw_escalator_riders(false)
	Station.draw_escalator(self, false, shift, _escalator_time, false)
	_draw_escalator_riders(true)

func _draw_escalator_riders(down: bool) -> void:
	var shift := _current_station_shift()
	for p in crowd.riders():
		if p.down != down: continue
		var pos := StationRoutes.escalator_position(p.progress if p.stage == "ride" else 0.0, down, shift)
		_draw_crowd_person(p, pos, 1.0, 1.0, p.stage == "queue", false)
		if pos.y > 568.0:
			var top_y := maxf(pos.y - 36.0, 564.0)
			if pos.y - top_y > 4.0:
				_hit_boxes.append({"kind": "crowd", "id": p.id, "rect": Rect2(pos.x - 13.0, top_y, 27.0, pos.y - top_y)})
	for person in residents.people:
		if person.state not in StationRoutes.ESCALATOR_STATES: continue
		if (person.state == "escalator_down") != down: continue
		if not _resident_awake(person): continue
		var pos := StationRoutes.escalator_position(person.escalator_progress, person.state == "escalator_down", shift)
		if pos.y > 568.0: _draw_hover_mark(person, pos, 1.0)
		_draw_person(pos, 0, person, 1.0)
		if pos.y > 568.0:
			var top_y := maxf(pos.y - 36.0, 564.0)
			if pos.y - top_y > 4.0:
				_hit_boxes.append({"kind": "resident", "id": person.id, "rect": Rect2(pos.x - 13.0, top_y, 27.0, pos.y - top_y)})

func _draw_ground_slab(width: float, shift: float) -> void:
	# Re-draws the opaque sidewalk front strip (y = 554..556) and concrete structural
	# roof slab (y = 556..564) over the escalators so nothing pokes above the underground ceiling!
	draw_rect(Rect2(0.0, 553.8, width, 2.2), Color("b7b0a3"))
	draw_rect(Rect2(0.0, 555.2, width, 0.8), Color("a59f93"))
	draw_rect(Rect2(0.0, 556.0, width, 1.2), Color("aeb6b8"))
	draw_rect(Rect2(0.0, 557.2, width, 5.8), Color("7d8589"))
	draw_rect(Rect2(0.0, 563.0, width, 1.2), Color("5b6468"))
	# Recessed escalator shaft opening soffit & cast shadow on the underground ceiling (y = 564..577)
	var shaft_l := 162.0 + shift
	var shaft_r := 242.0 + shift
	draw_rect(Rect2(shaft_l - 3.0, 562.6, shaft_r - shaft_l + 6.0, 1.8), Color("465055"))
	var sh_top := Color(0.06, 0.10, 0.14, 0.58)
	var sh_bot := Color(0.06, 0.10, 0.14, 0.0)
	draw_polygon(
		PackedVector2Array([Vector2(shaft_l, 564.0), Vector2(shaft_r, 564.0), Vector2(shaft_r + 12.0, 577.0), Vector2(shaft_l + 6.0, 577.0)]),
		PackedColorArray([sh_top, sh_top, sh_bot, sh_bot])
	)

func _draw_metro_portal_walkers(shift: float) -> void:
	# Commuters entering/exiting the subway pavilion are ONLY visible inside the open
	# left doorway portal (x <= 102.5 + shift) and fade into the interior corridor before
	# reaching the enclosed glass side wall!
	var portal_limit := 102.5 + shift
	var fade_start := 86.0 + shift
	for person in residents.people:
		if person.state not in StationRoutes.INSIDE_STATES or not _resident_awake(person): continue
		var px := float(person.x)
		if px > portal_limit: continue
		var vis := 1.0 - smoothstep(fade_start, portal_limit, px)
		if vis <= 0.02: continue
		var pos := Vector2(px, 552.0)
		var phase := int(floor(person.walk_distance / walk_stride)) % walk_frames
		var saved_state: String = person.state
		person.state = "walk"
		var sheet_idx := floori(float(int(person.character_id)) / 4.0)
		var sheet: Texture2D = walk_sheets[sheet_idx]
		var cell := Vector2(sheet.get_width() / float(walk_frames), sheet.get_height() / 4.0)
		var src := Rect2(phase * cell.x, (int(person.character_id) % 4) * cell.y, cell.x, cell.y)
		var tex: Texture2D = walk_sheets_smooth[sheet_idx] if sheet_idx < walk_sheets_smooth.size() else sheet
		if person.direction < 0:
			tex = walk_sheets_reversed[sheet_idx]
			src.position.x = sheet.get_width() - src.end.x
		var shade_v := lerpf(0.55, 0.92, vis)
		draw_ellipse_shadow(pos, 0.96, vis * 0.8)
		draw_texture_rect_region(tex, Rect2(pos.x - 12.5, pos.y - 34.5, 26.0, 34.5), src, Color(shade_v, shade_v, shade_v, vis))
		person.state = saved_state
		if vis > 0.35:
			_hit_boxes.append({"kind": "resident", "id": person.id, "rect": Rect2(pos.x - 12.0, pos.y - 34.0, 25.0, 34.0)})
	for cp in crowd.portal_walkers():
		var cx := float(cp.x)
		if cx > portal_limit: continue
		var vis_c := 1.0 - smoothstep(fade_start, portal_limit, cx)
		if vis_c <= 0.02: continue
		_draw_crowd_person(cp, Vector2(cx, 552.0), 0.96, vis_c * 0.92, false, vis_c > 0.35)

func _draw_subway_pavilion() -> void:
	var shift := _current_station_shift()
	# Extend bottom edge by 0.6 px while painting so no hairline seam appears between pavilion & slab
	var left := _entrance_outline(false)
	var solid_left := PackedVector2Array()
	for pt in left:
		solid_left.append(Vector2(pt.x, pt.y + (0.6 if pt.y >= 553.5 else 0.0)))
	_draw_backdrop_shape(solid_left, Vector2(shift, 0), ENTRANCE_ART)
	# Modern light silver & clear low-iron glass glaze (eliminates dark purple haze)
	var shifted_poly := PackedVector2Array()
	for pt in solid_left:
		shifted_poly.append(pt + Vector2(shift, 0.0))
	draw_polygon(shifted_poly, PackedColorArray([Color(0.85, 0.91, 0.96, 0.22)]))
	_draw_straight_entrance_frames(shift)
	_draw_metro_portal_walkers(shift)
	# Re-draw the portal right-jamb mullion (x = 104 + shift), signs, tactile tiles & metro totem OVER doorway walkers
	var jamb_x := 104.0 + shift
	draw_line(Vector2(jamb_x, 486.0), Vector2(jamb_x, 554.2), Color("4c5a68"), 1.6)
	draw_line(Vector2(jamb_x + 0.7, 486.0), Vector2(jamb_x + 0.7, 554.2), Color("e0e8f0"), 0.6)
	_draw_entrance_signs(shift)
	StreetDetails.draw_metro_totem(self, _screen_font, shift)

func _draw_near_curb_furniture() -> void:
	var shift := _current_station_shift()
	var n_hour := _hour_float()
	var n_rain := float(weather_weights.rain)
	# Curbside flowerbeds & near bus shelter sit behind near-sidewalk pedestrians (y_bottom = 543.7 < 551.8)!
	StreetFurniture.draw_near_side(self, _screen_font, SHELTER_BACK_ART, animation_time, shift, n_hour, n_rain)
	for box in StreetFurniture.hit_boxes(shift, n_hour, n_rain):
		_hit_boxes.append(box)
	StreetDetails.draw_near_curb_planters(self, animation_time)
	_draw_bus_shelter()

func _draw_foreground() -> void:
	_draw_subway_pavilion()
	_draw_near_curb_furniture()

func _draw_backdrop_shape(source_points: PackedVector2Array, offset: Vector2, texture: Texture2D = BACKDROP) -> void:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	for point in source_points:
		vertices.append(point + offset)
		uvs.append(point / texture.get_size())
	draw_polygon(vertices, PackedColorArray([Color.WHITE]), uvs, texture)

func _draw_straight_entrance_frames(shift: float) -> void:
	for right in [false]:
		var outline := _entrance_outline(right, shift)
		outline.append(outline[0])
		# Titanium anodized dark gunmetal profile frame
		draw_polyline(outline, Color("4c5a68"), 1.4)
		# Refined brushed aluminum highlight rim along top edge
		draw_line(outline[0], outline[1], Color("f2f6fa"), 1.2)
		for local_x in [46.0, 104.0, 164.0, 224.0, 284.0, 344.0]:
			var x: float = 2172.0 - local_x - shift if right else local_x + shift
			var top: float = 486.0 if local_x <= 260.0 else 486.0 + (local_x - 260.0) * 68.0 / 155.0
			draw_line(Vector2(x, top), Vector2(x, 554), Color("4c5a68"), 1.4)
			draw_line(Vector2(x + 0.7, top), Vector2(x + 0.7, 554), Color("e0e8f0"), 0.6)

func _draw_entrance_signs(shift: float) -> void:
	for index in range(1):
		var x: float = 70.0 + shift
		draw_rect(Rect2(x, 489, 96, 18), Color("253840"))
		draw_rect(Rect2(x + 2, 492, 14, 12), MetroLine.colour())
		var badge_num := MetroLine.number()
		draw_string(_screen_font, Vector2(x + (3.0 if badge_num.length() > 1 else 5.5), 501.5), badge_num, HORIZONTAL_ALIGNMENT_LEFT, 12, 8 if badge_num.length() > 1 else 10, Color.WHITE)
		draw_string(_screen_font, Vector2(x + 19, 502), "%s %s" % [MetroLine.station(), MetroLine.station_en()], HORIZONTAL_ALIGNMENT_LEFT, 74, 10, Color("f3e6cc"))
		var tactile_x: float = 61.0 + shift if index == 0 else 2058.0 - shift
		for tile in range(6):
			draw_rect(Rect2(tactile_x + tile * 6, 553, 5, 4), Color("c9a566"))

func _bus_status(arrival: int) -> String:
	# Shenzhen e-stops report one of four states; the simulated 70 s cycle maps onto them.
	if arrival == 0: return "已到站"
	if arrival <= 12: return "即将进站"
	if arrival <= 38: return "距本站 1 站"
	return "距本站 2 站"

func _draw_bus_screen(r: Rect2, arrival: int, compact: bool) -> void:
	var now := now_dict()
	draw_rect(r.grow(0.8), Color("4a565d"))
	draw_rect(r, Color("0b1317"))
	var header := Rect2(r.position, Vector2(r.size.x, 6.0 if compact else 7.0))
	draw_rect(header, Color("0b4f8a"))
	var small := 4.0 if compact else 5.0
	draw_string(_screen_font, header.position + Vector2(1.5, header.size.y - 1.4), MetroLine.station() + "站" if compact else MetroLine.station() + "站 电子站牌", HORIZONTAL_ALIGNMENT_LEFT, r.size.x * 0.7, small, Color.WHITE)
	draw_string(_screen_font, header.position + Vector2(r.size.x - (11.0 if compact else 14.0), header.size.y - 1.4), "%02d:%02d" % [now.hour, now.minute], HORIZONTAL_ALIGNMENT_LEFT, 14, small, Color("cfe3f2"))
	var row_y := header.end.y + 1.5
	var badge := Rect2(r.position.x + 1.5, row_y, 8.0 if compact else 10.0, 6.5 if compact else 8.0)
	draw_rect(badge, Color("f2c230"))
	draw_string(_screen_font, Vector2(badge.position.x + (2.4 if compact else 3.0), badge.end.y - 1.3), "3", HORIZONTAL_ALIGNMENT_LEFT, 8, 5.0 if compact else 6.5, Color("1b1b1b"))
	var status := _bus_status(arrival)
	var colour := Color("e9f2df")
	if arrival == 0: colour = Color("7be08a")
	elif arrival <= 12: colour = Color("ffb23e") if fposmod(animation_time, 1.0) < 0.7 else Color("ffb23e", 0.45)
	draw_string(_screen_font, Vector2(badge.end.x + 2.0, badge.end.y - 1.2), status, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - badge.size.x - 4.0, 4.5 if compact else 6.0, colour)
	if not compact:
		var detail := "模拟 · 约 %d 秒" % arrival if arrival > 0 else "模拟 · 请从前门上车"
		draw_string(_screen_font, Vector2(r.position.x + 1.5, r.end.y - 1.5), detail, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 3.0, 4.5, Color("8fa3ad"))

func _draw_stop_sign(x: float) -> void:
	# Standalone stop sign (站牌): blue name band, route chip and destination.
	draw_rect(Rect2(x - 0.8, 503, 1.6, 53), Color("9aa5a8"))
	draw_rect(Rect2(x - 0.8, 503, 0.6, 53), Color("d3d9da"))
	var panel := Rect2(x - 8, 486, 16, 24)
	draw_rect(panel.grow(0.6), Color("5b676d"))
	draw_rect(panel, Color("f3f5f2"))
	draw_rect(Rect2(panel.position, Vector2(panel.size.x, 7)), Color("0b4f8a"))
	draw_string(_screen_font, Vector2(panel.position.x + 1.5, panel.position.y + 5.4), MetroLine.station(), HORIZONTAL_ALIGNMENT_LEFT, 14, 5, Color.WHITE)
	draw_rect(Rect2(panel.position.x + 1.5, panel.position.y + 9, 6, 5), Color("f2c230"))
	draw_string(_screen_font, Vector2(panel.position.x + 3.2, panel.position.y + 13.2), "3", HORIZONTAL_ALIGNMENT_LEFT, 6, 4.5, Color("1b1b1b"))
	draw_string(_screen_font, Vector2(panel.position.x + 8.2, panel.position.y + 13.0), "路", HORIZONTAL_ALIGNMENT_LEFT, 6, 4, Color("27313a"))
	draw_string(_screen_font, Vector2(panel.position.x + 1.5, panel.position.y + 20.5), "→华强北", HORIZONTAL_ALIGNMENT_LEFT, 15, 3.5, Color("4a5560"))

func _draw_bus_shelter() -> void:
	# The glass is a runtime translucent layer: traffic remains visible through
	# it. Roof, posts, bench and display bezel use authored art; this shelter sits
	# on the near sidewalk with the road behind it, so it uses the back-facing
	# bench variant (the far shelter keeps the front view, its road is below).
	draw_rect(Rect2(1009, 487, 147, 65), Color(0.26, 0.43, 0.48, 0.10))
	draw_texture_rect_region(Art.smooth(SHELTER_BACK_ART), Rect2(990, 475, 190, 82), SHELTER_SOURCE)
	# Enlarge the screen within the frame so both route and countdown are readable.
	draw_texture_rect_region(Art.smooth(SHELTER_BACK_ART), Rect2(1073, 487, 87, 38), Rect2(1086, 211, 568, 247))
	_draw_bus_screen(Rect2(1078, 492, 77, 26), Transit.bus_arrival_for("near_bus", animation_time), false)
	_draw_stop_sign(988.0)

func _train_x(seconds: float, scene_width: float) -> float:
	return Transit.train_position(seconds, scene_width)

func _visual_weather_code() -> int:
	return weather_override if weather_override >= 0 else int(weather.get("code", -1))

func _is_snowing() -> bool:
	return _visual_weather_code() in [71, 73, 75, 77, 85, 86]

func _is_raining() -> bool:
	return _visual_weather_code() in [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82, 95, 96, 99]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not hover_info:
			pinned = false
			return
		var target := _display_rect_animated(get_viewport_rect().size, BACKDROP.get_size())
		var found := _entity_at((event.position - target.position) / (target.size / BACKDROP.get_size()))
		if found.is_empty():
			pinned = false
			_set_hovered({})
		else:
			pinned = true
			_set_hovered(found)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1:
				_set_panel_visible(not panel_visible)
			KEY_F2:
				_set_hud_visible(not hud_visible)
			KEY_F11:
				var mode := DisplayServer.window_get_mode()
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_ESCAPE:
				get_tree().quit()

func _request_weather() -> void:
	time_until_refresh = WEATHER_REFRESH_SECONDS
	request_in_flight = true
	var error := _http.request(WEATHER_URL)
	if error != OK:
		request_in_flight = false
		weather_status = "天气连接失败" if weather.is_empty() else "天气更新失败，使用上次缓存"
		time_until_refresh = 300.0
		_update_panel()
		_refresh_hud()

func _on_weather_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	request_in_flight = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		weather_status = "天气连接失败" if weather.is_empty() else "天气更新失败，使用上次缓存"
		time_until_refresh = 300.0
		_update_panel()
		_refresh_hud()
		return
	var payload: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not payload is Dictionary or not payload.has("current") or not payload.current is Dictionary:
		weather_status = "天气数据无效" if weather.is_empty() else "天气数据无效，使用上次缓存"
		time_until_refresh = 300.0
		_update_panel()
		_refresh_hud()
		return
	var current: Dictionary = payload.current
	if not current.has("temperature_2m") or not current.has("weather_code") or not current.has("time"):
		weather_status = "天气数据不完整" if weather.is_empty() else "天气数据不完整，使用上次缓存"
		time_until_refresh = 300.0
		_update_panel()
		_refresh_hud()
		return
	weather = {"temperature": current.temperature_2m, "code": current.weather_code, "time": current.time,
		"cloud_cover": current.get("cloud_cover", 30), "wind": current.get("wind_speed_10m", 10.0), "precipitation": current.get("precipitation", 0.0)}
	weather_status = "Open-Meteo 模型数据"
	var file := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(weather))
	_update_panel()
	_refresh_hud()

func _load_cache() -> void:
	if not FileAccess.file_exists(CACHE_PATH):
		return
	var file := FileAccess.open(CACHE_PATH, FileAccess.READ)
	if not file:
		return
	var cached: Variant = JSON.parse_string(file.get_as_text())
	if cached is Dictionary and cached.has("temperature") and cached.has("code") and cached.has("time"):
		weather = cached
		weather_status = "上次缓存，正在更新"

func _weather_name(code: int) -> String:
	if code == 0: return "晴"
	if code in [1, 2, 3]: return "多云"
	if code in [45, 48]: return "雾"
	if code in [51, 53, 55, 56, 57]: return "毛毛雨"
	if code in [61, 63, 65, 66, 67, 80, 81, 82]: return "雨"
	if code in [71, 73, 75, 77, 85, 86]: return "雪"
	if code in [95, 96, 99]: return "雷雨"
	return "天气代码 %d" % code

func _update_panel() -> void:
	if not _status_label:
		return
	var walking := 0
	var waiting := 0
	var riding := 0
	for person in residents.people:
		if person.state in ["onboard", "car_onboard"]: riding += 1
		elif person.state == "wait_bus": waiting += 1
		elif person.moving: walking += 1
	_status_label.text = "%s\n居民 %d行/%d等/%d乘 · 路人 %d · 车 %d" % [MetroLine.get_choice(), walking, waiting, riding, crowd.people.size(), traffic.vehicles.size()]
	if Transit.metro_call_active():
		_status_label.text += "\n🚇 列车正在进站"

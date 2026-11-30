extends RefCounted
class_name GameFont

# A Web export runs in a browser, where the system CJK fonts the desktop build
# relies on do not exist: every Chinese label fell back to empty boxes. The
# bundled subset covers the glyphs the city actually uses, so the web build
# draws text with it and desktop keeps the crisp system font.
const BUNDLED := "res://assets/fonts/game-cjk.ttf"
const SYSTEM_NAMES := ["PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", "SimHei", "Arial"]
const MONO_NAMES := ["SF Mono", "Menlo", "Consolas", "Roboto Mono", "PingFang SC", "Microsoft YaHei"]

static func is_web() -> bool:
	return OS.has_feature("web")

static func _bundled() -> Font:
	if ResourceLoader.exists(BUNDLED):
		return load(BUNDLED) as Font
	return null

static func ui() -> Font:
	if is_web():
		var web := _bundled()
		if web != null:
			return web
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(SYSTEM_NAMES)
	sys.allow_system_fallback = true
	return sys

# Signs are drawn at 4-11 scene pixels then scaled up; a distance-field font
# stays sharp there. The bundled web font skips it, since MSDF baking at load
# time costs more than the blur it saves at canvas scale.
static func screen() -> Font:
	if is_web():
		var web := _bundled()
		if web != null:
			return web
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(SYSTEM_NAMES)
	sys.multichannel_signed_distance_field = true
	sys.msdf_size = 48
	return sys

static func mono() -> Font:
	if is_web():
		var web := _bundled()
		if web != null:
			return web
	var sys := SystemFont.new()
	sys.font_names = PackedStringArray(MONO_NAMES)
	sys.allow_system_fallback = true
	return sys

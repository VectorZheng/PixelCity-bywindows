extends RefCounted

# Rendering helpers shared by the scene painters.
#
# Most sprites are high-resolution generated artwork drawn 3–23× smaller than
# their source. Nearest sampling picks one arbitrary texel per screen pixel, so
# outlines break up and moving vehicles/people shimmer every frame. Wrapping them
# in a CanvasTexture with trilinear filtering (their imports generate mipmaps)
# averages the source properly while the rest of the canvas keeps its filter.

static var _cache := {}

static func smooth(texture: Texture2D, mipmaps := true) -> Texture2D:
	var key := texture.get_instance_id() * 2 + int(mipmaps)
	if _cache.has(key): return _cache[key]
	var wrapped := CanvasTexture.new()
	wrapped.diffuse_texture = texture
	wrapped.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if mipmaps else CanvasItem.TEXTURE_FILTER_LINEAR
	_cache[key] = wrapped
	return wrapped

static func flipped(texture: Texture2D) -> Texture2D:
	# Cache by the SOURCE texture: caching by the temporary ImageTexture's
	# instance id (via smooth()) leaked one new texture per draw call and
	# exhausted Godot's RID limit during long park scenes.
	var key := "flip%d" % texture.get_instance_id()
	if _cache.has(key): return _cache[key]
	var image := texture.get_image()
	if image.is_compressed(): image.decompress()
	image.flip_x()
	image.generate_mipmaps()
	var result := smooth(ImageTexture.create_from_image(image))
	_cache[key] = result
	return result

# Soft radial falloff used for lamps, the sun and other light sources. One
# texture replaces stacked flat circles, which produced visible rings.
static func glow() -> Texture2D:
	if _cache.has("glow"): return _cache["glow"]
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.42, 0.7, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0.06), Color(1, 1, 1, 0)])
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	_cache["glow"] = smooth(texture, false)
	return _cache["glow"]

static func vertical_gradient(top: Color, bottom: Color) -> Texture2D:
	var key := "v%s%s" % [top.to_html(), bottom.to_html()]
	if _cache.has(key): return _cache[key]
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([top, bottom])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	texture.width = 4
	texture.height = 256
	_cache[key] = smooth(texture, false)
	return _cache[key]

static func draw_glow(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if color.a <= 0.001 or radius <= 0.0: return
	canvas.draw_texture_rect(glow(), Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)

# Concentric discs baked once into a small mipmapped texture: [radius 0..1,
# colour] from the outside in. Drawing antialiased circles every frame cost
# ~45 µs each (wheels, roundels); a textured quad costs almost nothing and
# looks the same at these sizes.
static func rings(key: String, layers: Array, size := 48) -> Texture2D:
	if _cache.has("rings" + key): return _cache["rings" + key]
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) / 2.0
	for y in range(size):
		for x in range(size):
			var d := Vector2(x - c, y - c).length() / (size / 2.0)
			var out := Color(0, 0, 0, 0)
			for layer in layers:
				var r: float = layer[0]
				var col: Color = layer[1]
				var cover := clampf((r - d) * size / 2.0 + 0.5, 0.0, 1.0)
				if cover <= 0.0: continue
				out = out.blend(Color(col, col.a * cover)) if out.a > 0.0 else Color(col, col.a * cover)
			image.set_pixel(x, y, out)
	image.generate_mipmaps()
	_cache["rings" + key] = smooth(ImageTexture.create_from_image(image))
	return _cache["rings" + key]

static func draw_rings(canvas: CanvasItem, key: String, layers: Array, center: Vector2, radius: float, modulate := Color.WHITE) -> void:
	canvas.draw_texture_rect(rings(key, layers), Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, modulate)

# Vehicles: the source paintings are 4–5× larger than they appear on screen.
# Resampling them every frame (even with mipmaps) lets thin window frames,
# lettering and edges land on different screen pixels from one frame to the
# next — the bus "flicker". Instead the sprite is downscaled ONCE, with a
# Lanczos filter, to the exact number of screen pixels it covers, and then
# drawn 1:1 at whole screen pixels: every frame is the identical image moved
# by an integer offset, so nothing can shimmer.
static var _baked_keys: Array = []

static func baked(texture: Texture2D, source: Rect2, px: Vector2i) -> Texture2D:
	var base: Texture2D = texture
	if base is CanvasTexture: base = (base as CanvasTexture).diffuse_texture
	var key := "bake%d|%d,%d,%d,%d|%d,%d" % [base.get_instance_id(), int(source.position.x), int(source.position.y), int(source.size.x), int(source.size.y), px.x, px.y]
	if _cache.has(key): return _cache[key]
	var image := base.get_image()
	if image.is_compressed(): image.decompress()
	image.clear_mipmaps()
	if image.get_format() != Image.FORMAT_RGBA8: image.convert(Image.FORMAT_RGBA8)
	var bounds := Rect2i(Vector2i.ZERO, image.get_size())
	var region := image.get_region(Rect2i(source).intersection(bounds))
	# Transparent padding keeps neighbouring colours, so edges do not fringe.
	# Trilinear downscaling averages mip levels cleanly without Lanczos ringing halos.
	region.fix_alpha_edges()
	region.resize(maxi(1, px.x), maxi(1, px.y), Image.INTERPOLATE_TRILINEAR)
	var result := ImageTexture.create_from_image(region)
	_cache[key] = result
	_baked_keys.append(key)
	# Window resizes create new sizes; keep the cache bounded.
	while _baked_keys.size() > 160: _cache.erase(_baked_keys.pop_front())
	return result

# Tint the Shenzhen Metro 6-car aluminium train's waist ribbon, eave stripe and
# cab chevron to match the active line's official colour (cached per line).
static func metro_livery(base_tex: Texture2D, mask_tex: Texture2D, line_col: Color, key: String) -> Texture2D:
	var cache_key := "metro_livery:" + key + ":" + line_col.to_html(false)
	if _cache.has(cache_key): return _cache[cache_key]
	var b_src: Texture2D = (base_tex as CanvasTexture).diffuse_texture if base_tex is CanvasTexture else base_tex
	var m_src: Texture2D = (mask_tex as CanvasTexture).diffuse_texture if mask_tex is CanvasTexture else mask_tex
	var b_img := b_src.get_image()
	var m_img := m_src.get_image()
	if b_img.is_compressed(): b_img.decompress()
	if m_img.is_compressed(): m_img.decompress()
	b_img.clear_mipmaps()
	m_img.clear_mipmaps()
	if b_img.get_format() != Image.FORMAT_RGBA8: b_img.convert(Image.FORMAT_RGBA8)
	if m_img.get_format() != Image.FORMAT_RGBA8: m_img.convert(Image.FORMAT_RGBA8)
	var out := b_img.duplicate() as Image
	var w := mini(out.get_width(), m_img.get_width())
	var h := mini(out.get_height(), m_img.get_height())
	for y in range(h):
		for x in range(w):
			var mp := m_img.get_pixel(x, y)
			if mp.r <= 0.004: continue
			var bp := out.get_pixel(x, y)
			var lum := mp.g * (255.0 / 128.0)
			var tinted := Color(
				clampf(line_col.r * lum, 0.0, 1.0),
				clampf(line_col.g * lum, 0.0, 1.0),
				clampf(line_col.b * lum, 0.0, 1.0),
				bp.a
			)
			out.set_pixel(x, y, bp.lerp(tinted, mp.r))
	out.generate_mipmaps()
	var result := smooth(ImageTexture.create_from_image(out))
	_cache[cache_key] = result
	return result

# 12-step pre-baked 3D rotating multi-spoke wheels for cars, buses, and metro bogies.
# Rotation angle is driven by actual vehicle travel distance (x / radius), so wheels
# decelerate smoothly to a halt at stops and spin up cleanly on departure without shimmer.
static func wheel_frame(kind: String, angle_rad: float, size := 48) -> Texture2D:
	var period := TAU / (5.0 if kind == "car" else (8.0 if kind == "bus" else 6.0))
	var step_idx: int = posmod(int(round(angle_rad / (period / 12.0))), 12)
	var key := "wheel3d:%s:%d:%d" % [kind, size, step_idx]
	if _cache.has(key): return _cache[key]
	var phi := float(step_idx) * (period / 12.0)
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) * 0.5
	var half := size * 0.5
	for y in range(size):
		for x in range(size):
			var dx := (x - c) / half
			var dy := (y - c) / half
			var r := sqrt(dx * dx + dy * dy)
			if r > 1.02: continue
			var edge_aa := clampf((1.0 - r) * half + 0.5, 0.0, 1.0)
			var col := Color(0, 0, 0, 0)
			if kind == "car":
				if r >= 0.70:
					# 3D rounded rubber tyre shoulder (lighter upper-left, deep tread shadow at bottom)
					var tyre_light := clampf(-dx * 0.25 - dy * 0.45, -0.35, 0.35)
					var rim_lip := smoothstep(0.74, 0.70, r)
					var base_t := Color("232a32").lightened(maxf(0.0, tyre_light * 0.45)).darkened(maxf(0.0, -tyre_light * 0.45))
					col = base_t.lerp(Color("9aa4ae"), rim_lip * 0.65)
				elif r >= 0.21:
					# Dark wheel well + brushed steel brake rotor + fixed sport caliper at upper-right
					var rotor := Color("3b434c") if r < 0.58 else Color("1c2128")
					if r >= 0.34 and r <= 0.57 and dx > 0.10 and dy < -0.04:
						rotor = Color("d95338")
					var ang := atan2(dy, dx) - phi
					var sector := fposmod(ang, TAU / 5.0) - (TAU / 10.0)
					var perp := absf(sin(sector)) * r
					# Twin-spoke sport alloy geometry
					var twin := absf(perp - 0.085)
					if twin < 0.048:
						var hi := 1.0 if sector < 0.0 else 0.0
						var sp_col := Color("dce4ea") if hi > 0.5 else Color("8b96a2")
						var blend := clampf((0.048 - twin) * half * 0.9, 0.0, 1.0)
						col = rotor.lerp(sp_col, blend)
					else:
						col = rotor
				else:
					col = Color("e6edf2") if r > 0.09 else Color("2a323b")
			elif kind == "bus":
				if r >= 0.64:
					var tyre_l := clampf(-dx * 0.22 - dy * 0.42, -0.35, 0.35)
					col = Color("222830").lightened(maxf(0.0, tyre_l * 0.40)).darkened(maxf(0.0, -tyre_l * 0.40))
				elif r >= 0.26:
					# Concave commercial steel/alloy dish with 8 rotating vent holes
					var dish := Color("aeb6bd").darkened(clampf((0.60 - r) * 0.55, 0.0, 0.24))
					if r > 0.57: dish = Color("cfd6dc")
					if r >= 0.36 and r <= 0.52:
						var ang_b := atan2(dy, dx) - phi
						var sec_b := fposmod(ang_b, TAU / 8.0) - (TAU / 16.0)
						var hole_d := Vector2(cos(sec_b) * r - 0.44, sin(sec_b) * r).length()
						if hole_d < 0.068:
							dish = dish.lerp(Color("283038"), clampf((0.068 - hole_d) * half, 0.0, 1.0))
					col = dish
				else:
					col = Color("39434e") if r > 0.11 else Color("7d8790")
			else:
				if r >= 0.72:
					col = Color("8c969e")
				elif r >= 0.28:
					var web := Color("3d4854")
					var ang_t := atan2(dy, dx) - phi
					var sec_t := fposmod(ang_t, TAU / 6.0) - (TAU / 12.0)
					if absf(sin(sec_t)) * r < 0.055:
						web = Color("6d7884")
					col = web
				else:
					col = Color("aeb6bc")
			col.a = edge_aa
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex := smooth(ImageTexture.create_from_image(img))
	_cache[key] = tex
	return tex

static func draw_wheel_3d(canvas: CanvasItem, kind: String, center: Vector2, radius: float, angle_rad: float, modulate := Color.WHITE) -> void:
	canvas.draw_texture_rect(wheel_frame(kind, angle_rad), Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, modulate)

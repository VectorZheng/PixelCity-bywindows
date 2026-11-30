shader_type canvas_item;
render_mode unshaded;

// Pixel-art weather on the scene-pixel grid (replaces the smooth Weather FX
// addon): rain is short 1-pixel streaks that move whole pixels, with little
// 3-pixel splashes on the pavement and road; snow is 1-2 pixel flakes; fog is a
// dithered, banded haze that thickens towards the street. Nothing falls under
// the two bus-shelter roofs or below the street into the station.

uniform vec2 scene_origin;
uniform vec2 scene_scale;
uniform float time = 0.0;
uniform float rain = 0.0;          // 0..1 weight (blended in by the city)
uniform float rain_density = 0.4;
uniform float snow = 0.0;
uniform float fog = 0.0;
uniform float wind = 0.2;          // slant: pixels sideways per pixel down
uniform vec4 rain_color : source_color = vec4(0.74, 0.82, 0.96, 0.7);
uniform vec4 snow_color : source_color = vec4(1.0, 1.0, 1.0, 0.95);
uniform vec4 fog_color : source_color = vec4(0.87, 0.9, 0.97, 0.85);
uniform vec4 shelter_a = vec4(990.0, 475.0, 1180.0, 557.0);   // scene rects x0 y0 x1 y1
uniform vec4 shelter_b = vec4(600.0, 426.0, 750.0, 481.0);
uniform float ground_y = 556.0;
// Sky Clock rain-splash uniforms (shared with backdrop.gdshader; active in Monolith mode).
uniform sampler2D mask_tex : filter_nearest, repeat_disable;
uniform vec2 base_size = vec2(2172.0, 724.0);
uniform float clock_on = 0.0;
uniform vec2 clock_anchor = vec2(700.0, 74.0);
uniform float clock_pitch = 28.0;
uniform ivec4 clock_rows_a = ivec4(0);
uniform ivec4 clock_rows_b = ivec4(0);

varying vec2 screen_pos;

void vertex() {
	screen_pos = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float bayer(vec2 cell) {
	ivec2 c = ivec2(mod(cell, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[c.x + c.y * 4]) + 0.5) / 16.0;
}

bool sheltered(vec2 c) {
	return (c.x >= shelter_a.x && c.x < shelter_a.z && c.y >= shelter_a.y && c.y < shelter_a.w)
		|| (c.x >= shelter_b.x && c.x < shelter_b.z && c.y >= shelter_b.y && c.y < shelter_b.w);
}

bool clock_cell_lit(int col, int row) {
	if (col < 0 || col >= 25 || row < 0 || row >= 7) return false;
	int bits = 0;
	if (row == 0) bits = clock_rows_a.x;
	else if (row == 1) bits = clock_rows_a.y;
	else if (row == 2) bits = clock_rows_a.z;
	else if (row == 3) bits = clock_rows_a.w;
	else if (row == 4) bits = clock_rows_b.x;
	else if (row == 5) bits = clock_rows_b.y;
	else bits = clock_rows_b.z;
	return (bits & (1 << col)) != 0;
}

bool is_sky_px(vec2 c) {
	if (c.y < 0.0 || c.x < 0.0 || c.x >= base_size.x || c.y >= base_size.y) return true;
	return texelFetch(mask_tex, ivec2(c), 0).r >= 0.5;
}

// One layer of falling streaks; returns 0..1 coverage of this pixel.
float streaks(vec2 c, float speed, float spacing, float len, float columns, float seed, float density) {
	float slant = floor(c.y * wind);
	float x = c.x + slant;
	if (mod(x, columns) > 0.5) return 0.0;
	float col = floor(x / columns);
	float v = speed * (0.85 + 0.3 * hash(vec2(col, seed)));
	float safe_time = mod(time, 3600.0);
	float y = c.y - floor(safe_time * v) - floor(hash(vec2(col, seed + 1.0)) * spacing);
	float k = floor(y / spacing);
	float inside = mod(y, spacing);
	if (inside >= len) return 0.0;
	return step(hash(vec2(col * 0.37 + k, seed + 2.0)), density) * (inside < 1.0 ? 1.0 : 0.75);
}

float flakes(vec2 c, float cell_size, float speed, float seed, float size) {
	float safe_time = mod(time, 3600.0);
	float y = c.y - floor(safe_time * speed);
	vec2 cell = floor(vec2(c.x, y) / cell_size);
	float h = hash(cell + seed);
	if (h > 0.55) return 0.0;
	vec2 local = vec2(c.x, y) - cell * cell_size;
	float drift = floor(sin(safe_time * 0.7 + h * 30.0) * 2.5 + 0.5);
	vec2 at = floor(vec2(hash(cell + seed + 4.0), hash(cell + seed + 8.0)) * (cell_size - size)) + vec2(drift, 0.0);
	vec2 d = local - at;
	return (d.x >= 0.0 && d.x < size && d.y >= 0.0 && d.y < size) ? 1.0 : 0.0;
}

void fragment() {
	vec2 p = (screen_pos - scene_origin) / scene_scale;
	vec2 c = floor(p);
	vec4 col = vec4(0.0);
	bool open = c.y < ground_y && !sheltered(c);
	if (rain > 0.001 && open) {
		float far = streaks(c, 150.0, 20.0, 3.0, 4.0, 11.0, rain_density);
		float near = streaks(c + vec2(2.0, 0.0), 260.0, 26.0, 5.0, 6.0, 29.0, rain_density * 0.85);
		float a = max(far * 0.55, near) * rain;
		col = vec4(rain_color.rgb, rain_color.a * a);
	}
	if (rain > 0.001 && c.y >= 446.0 && c.y < ground_y && !sheltered(c) && !sheltered(c + vec2(0.0, 2.0))) {
		// Splashes: a pixel bounces up, then two droplets spread sideways.
		vec2 cell = floor(c / vec2(9.0, 4.0));
		float rate = 1.7 + hash(cell + 3.0);
		float t = time * rate + hash(cell);
		float phase = fract(t);
		if (hash(cell + floor(t) * 0.13) < rain_density * 0.9 && phase < 0.16) {
			vec2 origin = cell * vec2(9.0, 4.0) + vec2(floor(hash(cell + 6.0) * 6.0) + 1.0, 3.0);
			vec2 d = c - origin;
			bool hit = phase < 0.07 ? (d.x == 0.0 && d.y == -1.0) : ((abs(d.x) == 1.0 && d.y == -1.0) || (abs(d.x) == 2.0 && d.y == 0.0));
			if (hit) col = vec4(rain_color.rgb * 1.1, rain_color.a * 0.9 * rain);
		}
	}
	if (rain > 0.001 && clock_on > 0.5 && clock_pitch >= 20.0 && scene_scale.x >= 0.75) {
		// 3-pixel bouncing splashes on exposed top shoulders of Monolith clock dots.
		vec2 rel = c - clock_anchor;
		if (rel.x >= 0.0 && rel.x < 25.0 * clock_pitch && rel.y >= -2.0 && rel.y < 7.0 * clock_pitch) {
			int gcol = int(floor(rel.x / clock_pitch));
			int grow = int(floor((rel.y + 2.0) / clock_pitch));
			float lx = rel.x - float(gcol) * clock_pitch;
			float dy = rel.y - float(grow) * clock_pitch;
			if (grow >= 0 && grow < 7 && dy >= -2.0 && dy <= 0.0 && lx >= 1.0 && lx < clock_pitch - 3.0) {
				if (clock_cell_lit(gcol, grow) && !clock_cell_lit(gcol, grow - 1) && is_sky_px(c)) {
					int sub = lx < (clock_pitch - 2.0) * 0.5 ? 0 : 1;
					vec2 scell = vec2(float(gcol * 2 + sub), float(grow));
					float rate = 1.8 + hash(scell + 3.7);
					float t = time * rate + hash(scell + 1.3);
					float phase = fract(t);
					if (hash(scell + floor(t) * 0.17) < rain_density * 0.95 && phase < 0.18) {
						float half_w = (clock_pitch - 2.0) * 0.5;
						float ox = float(sub) * half_w + floor(hash(scell + floor(t) * 0.31 + 6.0) * max(half_w - 4.0, 2.0)) + 2.0;
						float dx = lx - ox;
						bool hit = phase < 0.08 ? (dx == 0.0 && dy == -1.0) : ((abs(dx) == 1.0 && dy == -1.0) || (abs(dx) == 2.0 && dy == 0.0));
						if (hit) col = vec4(rain_color.rgb * 1.15, rain_color.a * 0.95 * rain);
					}
				}
			}
		}
	}
	if (snow > 0.001 && open) {
		float f = max(flakes(c, 11.0, 14.0, 3.0, 1.0) * 0.7, flakes(c + vec2(5.0, 0.0), 17.0, 24.0, 17.0, 2.0));
		if (f > 0.0) col = vec4(snow_color.rgb, snow_color.a * f * snow);
	}
	if (fog > 0.001 && c.y < ground_y + 2.0) {
		vec2 b = floor(c / 2.0);
		float n = noise(vec2(b.x * 0.025 + time * 0.25, b.y * 0.12)) * 0.6 + noise(vec2(b.x * 0.07 - time * 0.4, b.y * 0.3)) * 0.4;
		float amount = fog * (0.18 + 0.6 * smoothstep(240.0, 520.0, c.y)) * (0.55 + 0.6 * n);
		amount = floor(amount * 5.0 + bayer(b)) / 5.0;
		float a = clamp(amount, 0.0, 0.9) * fog_color.a;
		col = vec4(mix(col.rgb, fog_color.rgb, a / max(col.a + a, 0.001)), max(col.a, a));
	}
	COLOR = col;
}

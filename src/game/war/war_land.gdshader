// The War Field's ground, last pass (WarGround): over the towns' ground (ground_skin.gdshader's picture) what only this field has: the slow
// rises as light and shade, the crops, the calm of the ground the armies fight on, the river's bed with its banks, and the high land past the
// north edge (WarHighLand): for each pixel the ground is looked for that stands in front there, a step's top or its face.
// Where water lies it paints WATER_KEY and nothing else: war_river.gdshader draws the water there, and only there.
shader_type canvas_item;
render_mode blend_disabled, unshaded;

#include "res://src/game/town/ground_noise.gdshaderinc"

uniform sampler2D skin : filter_nearest, repeat_disable;
uniform sampler2D ids : filter_nearest, repeat_disable;
uniform sampler2D fields : filter_nearest, repeat_disable;
uniform sampler2D rises : filter_linear, repeat_disable;
uniform sampler2D banks : filter_linear, repeat_disable;
// x, y, width, depth (ground units).
uniform vec4 area;
uniform float rise_cell = 1.0;
// The banks' texture: its first y, its step; the stream's x; how far under the meadow the water lies (px); the crossing's middle (y).
uniform vec2 bank_line;
uniform float stream_x = -12.0;
uniform float sink = 15.0;
uniform float ford_y = 0.0;
// The fields whose rows run along y (x, y, width, depth).
uniform vec4 rows_y[4];
uniform bool night = false;
// The high land's steps (WarHighLand.texture()): a row each, red the line's y, green its height (px); the row's first x and its step; how far
// north the battlefield's level ends; how deep the river's bed is cut into a step. The ridge's rock, and the haze of far ground.
uniform sampler2D steps : filter_linear, repeat_disable;
uniform vec2 step_line = vec2(-68.0, 0.125);
uniform float high_from = -24.0;
uniform float most_high = 210.0;
uniform float bed_deep = 6.0;
uniform sampler2D rock : filter_nearest, repeat_disable;
uniform vec3 haze;
uniform float far_deep = 20.0;
uniform float haze_most = 0.5;

uniform vec3 grass_pal[5];
uniform vec3 earth_pal[4];
uniform vec3 road_pal[3];
uniform vec3 pebble_pal[3];
uniform vec3 wheat_pal[4];
uniform vec3 plow_pal[4];
uniform vec3 stubble_pal[4];
uniform vec3 burnt_pal[4];

const vec3 WATER_KEY = vec3(38.0, 66.0, 74.0) / 255.0;
// The rock behind the falls: war_fall.gdshader draws falling water over this and nothing else.
const vec3 FALL_KEY = vec3(34.0, 39.0, 41.0) / 255.0;
const int STEPS = 5;
// The first step that is rock; those before it are dry stone walls.
const int ROCK_FROM = 2;
const int WHEAT = 9;
const int PLOW = 10;
const int STUBBLE = 11;
const int BURNT = 12;

int terrain(vec2 px) {
	return int(round(texture(ids, (px + 0.5) / size).b * 32.0));
}

// --- The rises ---------------------------------------------------------------------------------

vec4 cubic(float v) {
	vec4 n = vec4(1.0, 2.0, 3.0, 4.0) - v;
	vec4 s = n * n * n;
	float x = s.x;
	float y = s.y - 4.0 * s.x;
	float z = s.z - 4.0 * s.y + 6.0 * s.x;
	return vec4(x, y, z, 6.0 - x - y - z) / 6.0;
}

// The rise at `g`, smooth between the grid's points.
float rise_at(vec2 g) {
	vec2 n = area.zw / rise_cell;
	vec2 p = (g - area.xy) / rise_cell - 0.5;
	vec2 f = fract(p);
	p -= f;
	vec4 xc = cubic(f.x);
	vec4 yc = cubic(f.y);
	vec4 c = p.xxyy + vec2(-0.5, 1.5).xyxy;
	vec4 s = vec4(xc.xz + xc.yw, yc.xz + yc.yw);
	vec4 o = (c + vec4(xc.yw, yc.yw) / s) / n.xxyy;
	float sx = s.x / (s.x + s.y);
	float sy = s.z / (s.z + s.w);
	return mix(mix(texture(rises, o.yw).r, texture(rises, o.xw).r, sx), mix(texture(rises, o.yz).r, texture(rises, o.xz).r, sx), sy);
}

// --- The river's banks -------------------------------------------------------------------------

// The banks' line at `y` (x: west, y: east), ragged as earth breaks.
vec2 bank_at(float y) {
	float n = float(textureSize(banks, 0).x);
	vec2 b = texture(banks, vec2(((y - bank_line.x) / bank_line.y + 0.5) / n, 0.5)).rg + stream_x;
	float near = smoothstep(2.4, 3.4, abs(y - ford_y));
	b.x += (value_noise(vec2(y / 0.42, 3.0), 141u) * 0.20 + value_noise(vec2(y / 0.13, 5.0), 142u) * 0.07) * near;
	b.y -= (value_noise(vec2(y / 0.50, 7.0), 143u) * 0.20 + value_noise(vec2(y / 0.15, 9.0), 144u) * 0.07) * near;
	return b;
}

// --- The crops ---------------------------------------------------------------------------------

bool along_y(vec2 g) {
	for (int i = 0; i < 4; i++) {
		if (g.x > rows_y[i].x && g.y > rows_y[i].y && g.x < rows_y[i].x + rows_y[i].z && g.y < rows_y[i].y + rows_y[i].w) {
			return true;
		}
	}
	return false;
}

// Where `g` lies across a field's rows (each `wide` deep): 0 to 1; which row in `row`.
float across(vec2 g, float wide, out float row) {
	bool y = along_y(g);
	float v = (y ? g.x : g.y) + (value_noise((y ? g.yx : g) / vec2(2.3, 5.0), 151u) - 0.5) * 0.34;
	row = floor(v / wide);
	return v / wide - row;
}

// Standing wheat: a stalk grows from each px of the field, so its front edge shows its straw and its top its ears.
bool wheat(vec2 px, inout vec3 col) {
	for (int k = 9; k >= 0; k--) {
		vec2 q = px + vec2(0.0, float(k));
		if (terrain(q) != WHEAT) {
			continue;
		}
		ivec2 c = ivec2(q + origin);
		uint h = hash(ivec2(c.x, c.y / 2), 152u);
		int high = 6 + int(h % 3u);
		if (k > high) {
			continue;
		}
		vec2 g = to_ground(q + origin + 0.5);
		float row;
		float in_row = across(g, 0.42, row);
		float patch_ = fbm(g / vec2(2.4, 1.5), 153u) + (value_noise((q + origin) / vec2(5.0, 3.0), 154u) - 0.5) * 0.16;
		int top = high - k;
		if (top <= 1) {
			// The ears: broad patches the wind has laid, a lit px here and there, the gap between two rows darker.
			col = patch_ < 0.42 ? wheat_pal[2] : (patch_ < 0.60 ? wheat_pal[0] : wheat_pal[1]);
			if (in_row < 0.20) {
				col = mix(col, wheat_pal[3], 0.75);
			} else if (part(h, 8u) < 0.20) {
				col *= 1.10;
			} else if (part(h, 8u) > 0.80) {
				col *= 0.90;
			}
			if (part(hash(c / ivec2(3, 2), 155u), 0u) < 0.006) {
				col = vec3(0.72, 0.25, 0.17);
			}
		} else {
			col = (part(hash(ivec2(c.x, 0), 156u), 0u) < 0.5 ? wheat_pal[3] : mix(wheat_pal[3], wheat_pal[1], 0.5)) * (top <= 3 ? 0.92 : (k < 2 ? 0.55 : 0.74));
		}
		return true;
	}
	return false;
}

void field_ground(int t, vec2 s, vec2 g, inout vec3 col) {
	ivec2 si = ivec2(s);
	float row;
	if (t == PLOW) {
		// Ridges of turned earth: the side to the sun lit, the furrow dark and damp, clods along the crest.
		float v = across(g, 0.46, row);
		float lump = value_noise(s / vec2(4.0, 2.0), 157u);
		v += (lump - 0.5) * 0.20;
		col = v < 0.24 ? plow_pal[3] : (v < 0.46 ? plow_pal[1] : (v < 0.80 ? plow_pal[0] : plow_pal[2]));
		if (v > 0.5 && part(hash(si / ivec2(3, 2), 158u), 0u) < 0.10) {
			col = si.y % 2 == 0 ? plow_pal[2] * 1.12 : plow_pal[3];
		}
	} else if (t == STUBBLE) {
		// Cut straw in rows on dry earth.
		float v = across(g, 0.36, row);
		float dry = fbm(g / 1.4, 159u);
		col = mix(mix(earth_pal[1], stubble_pal[2], 0.45), mix(earth_pal[2], stubble_pal[1], 0.5), step(0.5, dry + (value_noise(s / 3.0, 160u) - 0.5) * 0.3));
		ivec2 c = ivec2(si.x / 2, si.y / 3);
		uint h = hash(c, 161u);
		if (v > 0.34 && v < 0.74 && part(h, 0u) < 0.70 && (si.x & 1) == int(h >> 9u & 1u)) {
			col = si.y % 3 == 0 ? stubble_pal[2] * 1.12 : (si.y % 3 == 1 ? stubble_pal[0] : stubble_pal[3] * 0.82);
		}
	} else if (t == BURNT) {
		float ash = fbm(g / 0.9, 162u) + (value_noise(s / 2.5, 163u) - 0.5) * 0.25;
		col = ash < 0.36 ? burnt_pal[2] : (ash < 0.54 ? burnt_pal[0] : (ash < 0.70 ? burnt_pal[1] : mix(burnt_pal[3], earth_pal[3], 0.4)));
		uint h = hash(si / ivec2(4, 3), 164u);
		if (part(h, 0u) < 0.16 && si.x % 4 == int(h >> 8u & 3u)) {
			col = burnt_pal[2] * 0.8;
		}
	}
}

// --- The river's bed ---------------------------------------------------------------------------

// The far bank's face `v` px under its lip, at column `u`.
vec3 bank_face(float u, float v, float y) {
	ivec2 c = ivec2(int(u), int(v));
	float lip = 1.5 + value_noise(vec2(u / 5.0, 1.0), 171u) * 3.6 + float(hash(ivec2(c.x, 0), 172u) % 3u);
	// Here and there the bank has slipped, and grass has grown down it.
	float green = smoothstep(0.54, 0.66, fbm(vec2(y / 1.9, 2.0), 173u));
	lip += green * (3.0 + 6.0 * value_noise(vec2(u / 3.0, 4.0), 174u));
	if (v < lip) {
		uint h = hash(ivec2(c.x, c.y / 3), 175u);
		return v < 1.0 ? grass_pal[1] : (lip - v < 1.0 ? grass_pal[4] * 0.80 : (part(h, 0u) < 0.4 ? grass_pal[2] * 0.96 : grass_pal[3] * 0.94));
	}
	if (v < lip + 1.0) {
		return earth_pal[3] * 0.42;
	}
	float lay = v / 3.4 + (value_noise(vec2(u / 11.0, 6.0), 176u) - 0.5) * 1.6 + (value_noise(vec2(u, v) / vec2(3.0, 1.6), 177u) - 0.5) * 0.5;
	float k = value_noise(vec2(floor(lay), 8.0) + vec2(0.0, floor(u / 40.0)), 178u);
	vec3 col = (k < 0.35 ? earth_pal[3] * 0.72 : (k < 0.68 ? earth_pal[3] * 0.86 : earth_pal[2] * 0.84));
	if (fract(lay) < 0.24) {
		col *= 0.86;
	}
	// Stones sticking out of it.
	ivec2 cell = ivec2(int(floor(u / 9.0)), int(floor(v / 5.0)));
	uint h = hash(cell, 179u);
	if (part(h, 0u) < 0.24) {
		ivec2 d = ivec2(int(u) - cell.x * 9 - int(h >> 8u & 3u), int(v) - cell.y * 5 - int(h >> 12u & 1u));
		int wide = 3 + int(h >> 16u & 1u) + int(h >> 17u & 1u);
		if (d.x >= 0 && d.x < wide && d.y >= 0 && d.y < 3) {
			col = d.y == 0 ? pebble_pal[1] * 0.92 : (d.y == 2 ? pebble_pal[2] * 0.62 : pebble_pal[2] * 0.86);
		}
	}
	// Roots hang out from under the turf.
	uint r = hash(ivec2(int(u) / 7, 0), 180u);
	if (part(r, 0u) < 0.30 && int(u) % 7 == int(r >> 8u) % 7 && v < lip + 3.0 + part(r, 16u) * 5.0) {
		col = mix(earth_pal[3], road_pal[2], 0.4) * 0.52;
	}
	// The water has wetted its foot.
	if (v > sink - 3.0) {
		col *= 0.70;
	}
	return col;
}

// Shingle washed up at the bank's foot: stones of every size as the river dropped them, each lit on top.
vec3 shingle(vec2 s) {
	vec2 cell = vec2(5.0, 3.4);
	ivec2 c0 = ivec2(floor(s / cell));
	float best = 9.0;
	float next = 9.0;
	uint own = 0u;
	float above = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 c = c0 + ivec2(i, j);
			uint h = hash(c, 181u);
			vec2 d = s - (vec2(c) + vec2(part(h, 0u), part(h, 8u))) * cell;
			float far = length(d * vec2(1.0, 1.5)) / (2.0 + 1.8 * part(h, 16u));
			if (far < best) {
				next = best;
				best = far;
				own = h;
				above = d.y;
			} else {
				next = min(next, far);
			}
		}
	}
	vec3 sand = mix(earth_pal[1], pebble_pal[1], 0.35) * 0.88;
	if (best > 0.92 || next - best < 0.16) {
		return sand * (value_noise(s / 2.0, 189u) < 0.5 ? 0.80 : 0.92);
	}
	vec3 col = mix(pebble_pal[int(own % 3u)], earth_pal[int(own >> 6u & 1u)], 0.18 + 0.30 * part(own, 20u));
	return above < -0.4 ? col * 1.10 : (above > 0.9 ? col * 0.76 : col * 0.94);
}

// --- The high land -----------------------------------------------------------------------------

vec2 step_at(int i, float x) {
	ivec2 n = textureSize(steps, 0);
	return texture(steps, vec2(((x - step_line.x) / step_line.y + 0.5) / float(n.x), (float(i) + 0.5) / float(n.y))).rg;
}

bool in_bed(vec2 g) {
	if (g.x < stream_x || g.x > stream_x + 3.0) {
		return false;
	}
	vec2 b = bank_at(g.y);
	return g.x > b.x && g.x < b.y;
}

// How high the ground at `g` stands (px); the last step under it, and how high the ground before that step stands.
float high_at(vec2 g, out int top, out float below) {
	float h = 0.0;
	top = -1;
	below = 0.0;
	if (g.y > high_from) {
		return 0.0;
	}
	for (int i = 0; i < STEPS; i++) {
		vec2 t = step_at(i, g.x);
		float ragged = i < ROCK_FROM ? 0.0 : (value_noise(vec2(g.x / 0.30, float(i) * 7.0), 221u) - 0.5) * 0.30;
		if (g.y < t.x + ragged) {
			below = h;
			h = i == ROCK_FROM ? t.y : h + t.y;  // the terraces end at the first rock face
			top = i;
		} else if (i >= ROCK_FROM) {
			break;
		}
	}
	if (top >= ROCK_FROM && in_bed(g)) {
		h -= bed_deep;
	}
	return floor(h + 0.5);
}

// What stands at pixel `s`, whose place on the level is `g`: 0 the level itself, 1 the top of a step at `at`, 2 the face of step `i`, `down` px
// under its lip and `up` px over its foot.
int climb(vec2 g, out vec2 at, out float down, out float up, out int i) {
	at = g;
	down = 0.0;
	up = 0.0;
	i = -1;
	float below;
	for (float from = floor(min(most_high, (high_from - g.y) * 32.0)); from > -3.0; from -= 3.0) {
		float k = max(from, 0.0);
		float h = high_at(g + k / 32.0, i, below);
		if (h < k || i < 0) {
			continue;
		}
		for (float more = 2.0; more > 0.0; more -= 1.0) {
			int j;
			float under;
			float h2 = high_at(g + (k + more) / 32.0, j, under);
			if (h2 >= k + more && j >= 0) {
				k += more;
				h = h2;
				i = j;
				below = under;
				break;
			}
		}
		at = g + k / 32.0;
		down = h - k;
		up = k - below;
		if (down < 1.0) {
			return 1;
		}
		if (down < 3.0) {
			int j;
			float under;
			if (high_at(at + 0.10, j, under) >= h - 2.0) {
				return 1;
			}
		}
		return 2;
	}
	i = -1;
	return 0;
}

// Flat stones laid without mortar, on them a row set on edge.
vec3 dry_wall(float u, float down) {
	float v = down - 5.0;
	float row = v < 0.0 ? -1.0 : floor(v / 4.0);
	float in_row = v < 0.0 ? down - 1.0 : v - row * 4.0;
	float wide = row < 0.0 ? 4.0 : 8.0;
	float at = u + part(hash(ivec2(int(row), 0), 222u), 0u) * 17.0;
	float cell = floor(at / wide);
	float cut = floor(part(hash(ivec2(int(cell), int(row)), 223u), 0u) * wide * 0.45);
	float x = at - cell * wide - cut;
	if (x < 0.0) {
		cell -= 1.0;
		x += wide;
	}
	uint h = hash(ivec2(int(cell), int(row)), 224u);
	vec3 col = mix(pebble_pal[int(h % 3u)], earth_pal[1], 0.22 + 0.20 * part(h, 8u)) * (0.80 + 0.20 * part(h, 16u));
	if (x < 1.0 || in_row < 0.5 && row >= 0.0) {
		return col * 0.46;
	}
	if (in_row < 1.5) {
		return col * 1.12;
	}
	return in_row > 2.5 ? col * 0.82 : col;
}

vec3 step_face(vec2 s, vec2 at, float down, float up, int i) {
	float u = floor(s.x);
	// The way it looks: the sun stands in the west, so the faces turned from it are in shade.
	float turn = clamp((step_at(i, at.x + 0.2).x - step_at(i, at.x - 0.2).x) / 0.4, -4.0, 4.0);
	float light = (0.80 * turn + 0.60) / sqrt(1.0 + turn * turn);
	light += (value_noise(vec2(u / 7.0, down / 5.0), 225u) - 0.5) * 0.30;
	vec3 col;
	if (i < ROCK_FROM) {
		col = dry_wall(u, down);
		if (down < 1.5 + value_noise(vec2(u / 3.0, 1.0), 226u) * 2.5) {
			col = down < 1.5 ? grass_pal[1] : grass_pal[3];
		}
		col *= up < 2.5 ? 0.72 : 1.0;
	} else {
		float row = down < 92.0 ? down : 40.0 + mod(down - 40.0, 52.0);
		vec4 c = texelFetch(rock, ivec2(int(mod(u + float(i) * 173.0, 512.0)), int(row)), 0);
		col = c.a < 0.5 ? grass_pal[1] : c.rgb;
		// Damp and dark at its foot, where bushes and fallen stone lie against it.
		float damp_ = up + (value_noise(vec2(u / 5.0, 3.0), 227u) - 0.5) * 9.0;
		col *= damp_ < 4.0 ? 0.62 : (damp_ < 10.0 ? 0.80 : 1.0);
	}
	return light > 0.92 ? col * vec3(1.12, 1.09, 1.0) : (light > 0.36 ? col : (light > -0.05 ? col * vec3(0.78, 0.82, 0.90) : col * vec3(0.58, 0.64, 0.76)));
}

// On a step's top or before its foot, `h` px high: the shade the higher land in the west throws, fallen stones and dark earth under a face.
void under_faces(vec2 s, vec2 g, float h, inout vec3 col) {
	int j;
	float under;
	for (float d = 0.15; d < 2.2; d += 0.30) {
		float over = high_at(g - vec2(d, 0.0), j, under) - h;
		if (over > 8.0 && over > (d + (value_noise(s / vec2(4.0, 2.0), 228u) - 0.5) * 0.3) * 65.0) {
			col *= vec3(0.62, 0.70, 0.78);
			break;
		}
	}
	float reach = 0.18 + 0.75 * value_noise(vec2(g.x / 1.3, 2.0), 229u) * value_noise(vec2(g.x / 0.31, 4.0), 230u);
	if (high_at(g - vec2(0.0, reach), j, under) > h + 8.0) {
		bool stony = j >= ROCK_FROM;
		uint r = hash(ivec2(floor(s / vec2(5.0, 3.0))), 231u);
		if (stony && part(r, 0u) < 0.55) {
			col = shingle(s) * 0.92;
		} else {
			col = mix(col, earth_pal[3], stony ? 0.45 : 0.25) * 0.78;
		}
	}
}

// A boulder in the stream: 0 none; else its shade.
bool boulder(vec2 s, float y, vec2 bank, inout vec3 col) {
	int j0 = int(floor(y / 1.3));
	for (int j = j0 - 1; j <= j0 + 1; j++) {
		uint h = hash(ivec2(j, 0), 182u);
		if (part(h, 0u) > 0.42) {
			continue;
		}
		float gy = (float(j) + 0.2 + 0.6 * part(h, 8u)) * 1.3;
		if (abs(gy - ford_y) < 3.4) {
			continue;
		}
		// Mostly by the banks, where the river left them.
		float t = part(h, 16u);
		t = t < 0.40 ? 0.10 + t * 0.35 : (t < 0.75 ? 0.62 + (t - 0.40) * 0.5 : t * 0.8);
		float wide = 4.0 + 6.0 * part(h, 24u);
		vec2 c = floor(to_screen(vec2(mix(bank.x + 0.15, bank.y - 0.55, t), gy)) + vec2(0.0, sink));
		for (int k = 0; k < 2; k++) {
			vec2 m = c + (k == 0 ? vec2(0.0) : vec2(wide * 1.15, 2.0) * (part(h, 5u) < 0.5 ? 1.0 : -1.0));
			float r = k == 0 ? wide : wide * 0.55;
			if (k == 1 && part(h, 12u) < 0.45) {
				continue;
			}
			vec2 d = s - m;
			float wob = (value_noise(s / 3.0, 183u) - 0.5) * 0.35;
			float up = r * 0.62;
			// Half a dome above the water line.
			if (d.y > r * 0.22 * sqrt(max(1.0 - d.x * d.x / (r * r), 0.0)) || abs(d.x) >= r) {
				continue;
			}
			float dome = length(vec2(d.x / r, min(d.y, 0.0) / up)) + wob;
			if (dome > 1.0) {
				continue;
			}
			float light = -d.x / r * 0.55 - d.y / up * 0.60 + wob;
			col = light > 0.62 ? pebble_pal[0] : (light > 0.28 ? pebble_pal[1] : (light > -0.10 ? pebble_pal[2] : pebble_pal[2] * 0.74));
			if (dome > 0.86 && light < 0.2) {
				col = pebble_pal[2] * 0.50;
			}
			if (d.y > r * 0.10 - 1.0) {
				col *= 0.66;
			} else if (light > 0.35 && value_noise(s / 4.0, 184u) > 0.66) {
				col = mix(col, grass_pal[3], 0.55);
			}
			return true;
		}
	}
	return false;
}

// Everything between the banks, seen from the meadow's height; false where the near bank's grass stands before it.
bool river(vec2 s, vec2 g, inout vec3 col) {
	vec2 b = bank_at(g.y);
	if (g.x > b.y) {
		return false;
	}
	float v = (g.x - b.x) * 32.0;
	if (v < 0.0) {
		return false;
	}
	b.x = bank_at(g.y - clamp(v, 0.0, sink) / 32.0).x;
	v = floor((g.x - b.x) * 32.0);
	if (v < 0.0) {
		return false;
	}
	// The near bank's grass leans out over the water.
	for (int k = 1; k <= 6; k++) {
		vec2 q = s + vec2(0.0, float(k));
		vec2 gq = to_ground(q);
		if (gq.x <= bank_at(gq.y).y) {
			continue;
		}
		uint h = hash(ivec2(int(q.x), int(floor(gq.y * 3.0))), 185u);
		float tall = value_noise(vec2(q.x / 6.0, 3.0), 186u);
		int high = int(tall * 4.4 + part(h, 0u) * 1.8);
		if (k <= high) {
			col = k == high ? grass_pal[1] * (part(h, 8u) < 0.5 ? 1.06 : 0.92) : (k == 1 ? grass_pal[4] * 0.86 : grass_pal[3]);
			return true;
		}
		break;
	}
	if (v < sink) {
		col = bank_face(floor(s.x), v, g.y);
		return true;
	}
	vec2 low = g - sink / 32.0;
	if (low.y < step_at(ROCK_FROM, low.x).x) {
		col = FALL_KEY;
		return true;
	}
	vec2 lb = bank_at(low.y);
	if (boulder(s, low.y, lb, col)) {
		return true;
	}
	float shore = low.x - lb.x;
	float bar = smoothstep(0.48, 0.74, fbm(vec2(low.y / 2.2, 5.0), 187u)) * 0.62 * smoothstep(2.6, 4.2, abs(low.y - ford_y));
	bar += (value_noise(s / vec2(6.0, 3.0), 188u) - 0.5) * 0.12;
	if (shore < bar) {
		col = shingle(s);
		if (bar - shore < 0.07) {
			col *= 0.72;
		}
		return true;
	}
	col = WATER_KEY;
	return true;
}

// What an army leaves beside the road: the ruts of its wagons, two wheels apart, and a scatter of prints, all going the road's way.
void tracks(vec2 s, vec2 g, float worn, bool grassy, inout vec3 col) {
	Way w = nearest_way(g);
	if (w.kind < 0) {
		return;
	}
	float lean = (fbm(vec2(w.along / 3.1, 3.0), 211u) - 0.5) * 1.5;
	for (int i = 0; i < 4; i++) {
		float mid = i == 0 ? 1.75 : (i == 1 ? -1.95 : (i == 2 ? 3.3 : -3.5));
		float gone = value_noise(vec2(w.along / 2.4, float(i) * 9.0), 212u);
		float off = abs(abs(w.side - mid - lean * (i < 2 ? 0.45 : 0.9)) - 0.23);
		if (gone > 0.42 && worn > 0.22 && off < 0.036) {
			col = grassy ? mix(col, earth_pal[3], 0.55) * 0.92 : col * 0.83;
			return;
		}
		if (!grassy && gone > 0.42 && off < 0.062) {
			col *= 1.05;
		}
	}
	if (worn > 0.30) {
		// Prints: two short dabs, one before the other.
		vec2 p = vec2(w.along / 0.34, w.side / 0.21);
		ivec2 c = ivec2(floor(p));
		uint h = hash(c + ivec2(w.seg * 37, 0), 213u);
		vec2 d = (fract(p) - vec2(0.25 + 0.4 * part(h, 8u), 0.3 + 0.4 * part(h, 16u))) * vec2(0.34, 0.21);
		if (part(h, 0u) < 0.20 && abs(d.x) < 0.062 && abs(d.y) < 0.026) {
			col = grassy ? mix(col, grass_pal[4], 0.45) : col * 0.88;
		}
	}
}

// Where rain has stood in the ruts the earth is still damp.
void damp(vec2 s, vec2 g, bool grassy, inout vec3 col) {
	Way w = nearest_way(g);
	if (grassy || w.kind != 1 || w.dist > 0.66) {
		return;
	}
	float n = fbm(vec2(w.along / 0.75, w.side / 0.42 + float(w.seg) * 5.0), 214u) + (value_noise(vec2(w.along / 4.5, 1.0), 215u) - 0.5) * 0.5;
	n += (value_noise(s / vec2(3.0, 1.5), 216u) - 0.5) * 0.06;
	col *= n > 0.90 ? 0.74 : (n > 0.80 ? 0.86 : 1.0);
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	bool ripe = false;
	vec2 px = floor(spot);
	vec2 s = px + origin + 0.5;
	vec2 g = to_ground(s);
	vec2 at;
	float down;
	float up;
	int on = -1;
	int stands = g.y < high_from ? climb(g, at, down, up, on) : 0;
	if (stands == 1) {
		// A step's top: its own ground, drawn as much higher as it stands.
		px = floor(to_screen(at) - origin);
		s = px + origin + 0.5;
		g = to_ground(s);
	}
	vec3 col = texture(skin, (px + 0.5) / size).rgb;
	vec4 map = texture(ids, (px + 0.5) / size);
	vec4 f = texture(fields, (px + 0.5) / size);
	int t = int(round(map.b * 32.0));
	bool wet = false;
	if (stands == 1) {
		wet = on >= ROCK_FROM && in_bed(g);
		col = wet ? WATER_KEY : col;
	} else if (stands == 0) {
		wet = g.x > stream_x - 0.1 && g.x < stream_x + 3.1 && river(s, g, col);
	}
	if (stands == 2) {
		col = step_face(s, at, down, up, on);
		// The rock juts into the fall from both sides, more at one height than at another.
		vec2 jut = vec2(0.05 + 0.42 * value_noise(vec2(up / 6.0, float(on) * 5.0), 232u) * smoothstep(1.0, 9.0, down), 0.0);
		if (on >= ROCK_FROM && in_bed(at) && in_bed(at + jut * 0.8) && in_bed(at - jut)) {
			col = FALL_KEY;
		} else {
			float far = clamp((high_from - 1.0 - at.y) / far_deep, 0.0, 1.0);
			col = mix(col, haze, haze_most * far * (2.0 - far));
		}
	} else if (!wet) {
		bool crop = wheat(px, col);
		ripe = crop;
		if (!crop) {
			field_ground(t, s, g, col);
			crop = t >= PLOW && t <= BURNT;
		}
		bool grassy = f.r > 0.5;
		// Where the armies meet the ground is calm: its marks fade into a few steps of its own plain tone, so the men stand out on it.
		float calm = crop ? smoothstep(0.10, 0.45, map.g) * 0.22 : floor(smoothstep(0.06, 0.34, map.g) * 3.0 + 0.5) / 3.0;  // (a crop stays a crop)
		if (calm > 0.0) {
			const vec3 LUMA = vec3(0.299, 0.587, 0.114);
			vec3 plain = grassy ? mix(grass_pal[2], grass_pal[3], 0.35) : mix(earth_pal[1], earth_pal[2], 0.45);
			float mark = clamp(dot(col, LUMA) / dot(plain, LUMA) - 1.0, -0.6, 0.6);
			col = mix(col, plain * (1.0 + floor(mark * 8.0 + 0.5) / 8.0 * (grassy ? 0.48 : 0.66)), calm);
		}
		// ... and at night a little lighter than the meadows round it: what shows a man is his dark outline (measured, 2026-12-29).
		col *= night ? 1.0 + 0.16 * smoothstep(0.04, 0.45, map.g) : 1.0;
		if (!crop) {
			tracks(s, g, map.g, grassy, col);
			damp(s, g, grassy, col);
		}
		// The rises: the slope to the sun lit, the slope away from it shaded, in flat steps with ragged borders.
		float right = rise_at(g + vec2(0.55, -0.55)) - rise_at(g - vec2(0.55, -0.55));
		float front = rise_at(g + vec2(0.55)) - rise_at(g - vec2(0.55));
		float high = rise_at(g);
		float light = right * 1.0 + front * 0.50 + high * 0.05;
		light = light * 14.0 + (value_noise(s / vec2(9.0, 5.0), 191u) - 0.5) * 0.8 + (value_noise(s / vec2(2.6, 2.0), 192u) - 0.5) * 0.4;
		light *= smoothstep(area.y + 0.5, area.y + 2.5, g.y);  // the grid of the rises ends there
		float level = clamp(floor(light + 0.5), -4.0, 4.0);
		col *= level < 0.0 ? mix(vec3(1.0), vec3(0.74, 0.80, 0.94), -level * 0.25) : mix(vec3(1.0), vec3(1.15, 1.11, 0.96), level * 0.25);
		if (g.y < high_from) {
			int j;
			float under;
			under_faces(s, g, stands == 1 ? high_at(g, j, under) : 0.0, col);
		}
	}
	if (night && col != WATER_KEY && col != FALL_KEY) {
		// The night's grade keeps bright warm pixels lit, as windows and flames are (town_grade.gdshader, keep_lit): bare earth and ripe wheat are
		// neither, so here the earth's light tones are drawn in under the level it keeps, and the wheat is straw in the moonlight.
		if (ripe) {
			col = min(dot(col, vec3(0.299, 0.587, 0.114)) * 0.90, 0.60) * vec3(1.13, 1.04, 0.42);
		} else {
			col *= col.r > 0.48 ? (0.48 + (col.r - 0.48) * 0.36) / col.r : 1.0;
		}
	}
	COLOR = vec4(col, 1.0);
}

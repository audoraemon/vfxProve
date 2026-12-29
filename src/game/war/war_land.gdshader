// The War Field's ground, last pass (WarGround): over the towns' ground (ground_skin.gdshader's picture) what only this field has: the slow
// rises as light and shade, the crops, the calm of the ground the armies fight on, and the river's bed with its banks.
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

uniform vec3 grass_pal[5];
uniform vec3 earth_pal[4];
uniform vec3 road_pal[3];
uniform vec3 pebble_pal[3];
uniform vec3 wheat_pal[4];
uniform vec3 plow_pal[4];
uniform vec3 stubble_pal[4];
uniform vec3 burnt_pal[4];

const vec3 WATER_KEY = vec3(38.0, 66.0, 74.0) / 255.0;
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
	vec3 col = texture(skin, (px + 0.5) / size).rgb;
	vec4 map = texture(ids, (px + 0.5) / size);
	vec4 f = texture(fields, (px + 0.5) / size);
	int t = int(round(map.b * 32.0));
	bool wet = g.x > stream_x - 0.1 && g.x < stream_x + 3.1 && river(s, g, col);
	if (!wet) {
		bool crop = wheat(px, col);
		ripe = crop;
		if (!crop) {
			field_ground(t, s, g, col);
			crop = t >= PLOW && t <= BURNT;
		}
		bool grassy = f.r > 0.5;
		// Where the armies meet the ground is calm: its marks fade toward its own plain tone, so the men stand out on it.
		float calm = smoothstep(0.10, 0.45, map.g) * (grassy ? 0.40 : 0.22);
		if (calm > 0.0) {
			vec3 plain = grassy ? mix(grass_pal[2], grass_pal[3], 0.35) : mix(earth_pal[1], earth_pal[2], 0.45);
			col = mix(col, plain, calm);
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
		float level = clamp(floor(light + 0.5), -4.0, 4.0);
		col *= level < 0.0 ? mix(vec3(1.0), vec3(0.74, 0.80, 0.94), -level * 0.25) : mix(vec3(1.0), vec3(1.15, 1.11, 0.96), level * 0.25);
	}
	if (night && col != WATER_KEY) {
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

// The rich ground's second pass (GroundSkin): the ground itself, pixel by pixel, once per town. Everything is built of small marks laid on
// jittered grids, as an artist lays them -- blades, tufts, flowers, pebbles, stones -- each in a few flat colours; no grain is sprinkled over it.
// A tuft stands where grass grows at its foot and reaches up over what lies behind, so every edge of grass is ragged.
shader_type canvas_item;
render_mode blend_disabled, unshaded;

#include "res://src/game/town/ground_noise.gdshaderinc"

uniform sampler2D ids : filter_nearest, repeat_disable;
uniform sampler2D fields : filter_nearest, repeat_disable;
// The far country fades to this past the town's own ground (TownFloor.band_haze()): the rect it starts at, how deep it is, how much.
uniform vec3 haze;
uniform vec4 near_rect;
uniform float far_deep = 0.0;
uniform float haze_most = 0.5;

// The gate squares' stone circles: middle (ground units), radius.
uniform vec3 rosettes[4];
uniform int rosette_count = 0;
uniform int track_count = 0;
// Real streets: kerbs along every paving's edge, and a gutter inside them where it is a street.
uniform bool streets = false;
const float KERB = 0.15;
const float GUTTER = 0.29;

uniform vec3 grass_pal[5];
uniform vec3 woods_pal[4];
uniform vec3 block_pal[5];
uniform vec3 earth_pal[4];
uniform vec3 road_pal[3];
uniform vec3 sand_pal[3];
uniform vec3 cobble_pal[4];
uniform vec3 cobble_gap;
uniform vec3 flag_pal[4];
uniform vec3 flag_gap;
uniform vec3 pebble_pal[3];
uniform vec3 flower_pal[5];

vec4 field_at(vec2 px) {
	return texture(fields, (px + 0.5) / size);
}

int id_at_ground(vec2 g) {
	vec2 px = floor(to_screen(g) - origin);
	return int(round(texture(ids, (px + 0.5) / size).r * 16.0));
}

bool is_paving(int id) {
	return id == ID_COBBLE || id == ID_FLAG || id == ID_STREET;
}

// The kind of paving at `g`, or -1: a strip of soil too thin for a stone counts as paved.
int paving_at(vec2 g) {
	int id = id_at_ground(g);
	if (is_paving(id)) {
		return id;
	}
	int a = id_at_ground(g + vec2(0.16, 0.0));
	if (is_paving(a) && is_paving(id_at_ground(g - vec2(0.16, 0.0)))) {
		return a;
	}
	a = id_at_ground(g + vec2(0.0, 0.16));
	return is_paving(a) && is_paving(id_at_ground(g - vec2(0.0, 0.16))) ? a : -1;
}

// How near the paving at `g` ends (x; 9: far off), where along that edge `g` lies (y), and which edge it is (z: 0 and 1 the far sides of the street,
// away from the viewer, 2 and 3 the near ones).
vec3 edge_at(vec2 g) {
	vec3 best = vec3(9.0, 0.0, 0.0);
	for (int k = 0; k < 4; k++) {
		vec2 to = k == 0 ? vec2(-1.0, 0.0) : (k == 1 ? vec2(0.0, -1.0) : (k == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0)));
		if (is_paving(id_at_ground(g + to * 0.31)) && is_paving(id_at_ground(g + to * 0.155))) {
			continue;
		}
		for (int i = 1; i <= 12; i++) {
			float d = float(i) * 0.0265;
			if (d >= best.x) {
				break;
			}
			if (paving_at(g + to * d) < 0) {
				best = vec3(d, to.x != 0.0 ? g.y : g.x, float(k));
				break;
			}
		}
	}
	return best;
}

// `deep`: how far under the trees (0 to 1, in steps): the wood's edge is half meadow.
vec3 grass_tone(int kind, bool garden, int i, float deep) {
	if (kind == KIND_WOODS) {
		return mix(grass_pal[clamp(i + 1, 0, 4)], woods_pal[clamp(i, 0, 3)], deep);
	}
	if (garden) {
		return mix(grass_pal[clamp(i, 0, 4)], block_pal[clamp(i + 1, 0, 4)], 0.45);
	}
	return grass_pal[clamp(i, 0, 4)];
}

// How far under the trees `s` lies, in four flat steps with ragged borders.
float wood_step(vec2 s) {
	float d = woods_at(to_ground(s)) + (value_noise(s / vec2(9.0, 6.0), 24u) - 0.5) * 0.34 + (value_noise(s / vec2(2.4, 3.4), 25u) - 0.5) * 0.14;
	return clamp(floor((d - 0.38) * 6.5) / 3.0, 0.0, 1.0) * 0.85;
}

// Which of the grass's tones lies at `s`: broad, calm patches.
int grass_step(vec2 s) {
	float n = fbm(to_ground(s) / 1.9, 21u) + (value_noise(s / vec2(2.4, 3.4), 22u) - 0.5) * 0.17;
	return int(clamp((0.90 - n) * 4.4, 0.0, 3.0));
}

// How tall the grass stands at `g`: short nearly everywhere, long in patches.
float tallness(vec2 g) {
	return smoothstep(0.50, 0.70, fbm(g / 1.5 + 31.0, 23u));
}

// A tuft of blades that part toward their tips: `d` from its foot (y up). 0 nothing, 1 dark, 2 middle, 3 lit.
int tuft(ivec2 d, uint h, int high, int blades) {
	if (d.y < 0 || d.y > high) {
		return 0;
	}
	int found = 0;
	for (int k = -blades; k <= blades; k++) {
		int top = high - abs(k) - int((h >> uint(8 + (k + 3) * 2)) & 1u);
		if (d.y > top || top < 1) {
			continue;
		}
		float up = float(d.y) / float(max(top, 1));
		int x = k + int(round(float(k) * 0.9 * up * up + (part(h, 20u) - 0.5) * 1.6 * up));
		if (x == d.x) {
			found = d.y == 0 && abs(k) < 2 ? 1 : (d.y >= top - 1 && k <= 0 ? 3 : 2);
		}
	}
	return found;
}

struct Stone {
	vec2 mid;
	uint h;
	float edge;
	float low_x;
	float high;
	float across;
};

// Rows of stones along x, each row `row` deep, stones about `len` long, their joints jittered.
Stone lay(vec2 g, float row, float len, float corner, uint salt) {
	float r = floor(g.y / row);
	float fy = g.y - r * row;
	int ri = int(r);
	float x = g.x / len + part(hash(ivec2(ri, 7), salt), 0u);
	int i = int(floor(x));
	float e0 = float(i) + (part(hash(ivec2(i, ri), salt), 8u) - 0.5) * 0.5;
	float e1 = float(i + 1) + (part(hash(ivec2(i + 1, ri), salt), 8u) - 0.5) * 0.5;
	if (x < e0) {
		i -= 1;
		e1 = e0;
		e0 = float(i) + (part(hash(ivec2(i, ri), salt), 8u) - 0.5) * 0.5;
	} else if (x >= e1) {
		i += 1;
		e0 = e1;
		e1 = float(i + 1) + (part(hash(ivec2(i + 1, ri), salt), 8u) - 0.5) * 0.5;
	}
	float dx = min(x - e0, e1 - x) * len;
	float dy = min(fy, row - fy);
	Stone st;
	st.edge = dx < corner && dy < corner ? corner - length(vec2(corner - dx, corner - dy)) : min(dx, dy);
	st.low_x = (x - e0) * len;
	st.high = min((e1 - x) * len, row - fy);
	st.across = fy;
	st.h = hash(ivec2(i, ri), salt + 5u);
	float shift = part(hash(ivec2(ri, 7), salt), 0u);
	st.mid = vec2(((e0 + e1) * 0.5 - shift) * len, (r + 0.5) * row);
	return st;
}

// The stones of a rosette (rings round `c`, `rad` wide), the middle one whole.
Stone lay_round(vec2 g, vec2 c, float rad, uint salt) {
	vec2 q = g - c;
	float r = length(q);
	float turn = atan(q.y, q.x) / TAU + 0.5;
	float core = 0.24;
	Stone st;
	if (r < core) {
		st.edge = core - r;
		st.low_x = q.x + core;
		st.high = core - r;
		st.across = r;
		st.mid = c;
		st.h = 77u;
		return st;
	}
	float rings = max(floor((rad - core) / 0.33), 1.0);
	float deep = (rad - core) / rings;
	float k = floor((r - core) / deep);
	float middle = core + (k + 0.5) * deep;
	float n = floor(TAU * middle / 0.40);
	float x = turn * n + part(hash(ivec2(int(k), 3), salt), 0u);
	float i = floor(x);
	float fx = (x - i) * TAU * middle / n;
	float wide = TAU * middle / n;
	float fy = r - core - k * deep;
	st.edge = min(min(fx, wide - fx), min(fy, deep - fy));
	float a = (i + 0.5 - part(hash(ivec2(int(k), 3), salt), 0u)) / n * TAU - PI;
	st.mid = c + vec2(cos(a), sin(a)) * middle;
	st.low_x = (q - (st.mid - c)).x + 0.17;
	st.high = 0.17 - (q - (st.mid - c)).x;
	st.across = fy;
	st.h = hash(ivec2(int(mod(i, n)), int(k)), salt + 9u);
	return st;
}

// A stone's colour: its own tone, lit along the side to the sun, dark along the other, now and then a crack.
vec3 stone_colour(Stone st, vec3 a, vec3 b, vec3 c, vec3 d, vec2 s, float rim, float worn) {
	float t = part(st.h, 0u) * 0.55 + fbm(st.mid / 2.6, 41u) * 0.75 - 0.15;
	vec3 col = t < 0.28 ? a : (t < 0.50 ? b : (t < 0.72 ? c : d));
	vec3 own = col;
	if (st.low_x < rim && worn < 0.6) {
		col = own * 1.10;
	} else if (st.high < rim) {
		col = own * 0.88;
	}
	return col;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = floor(spot);
	vec2 s = px + origin + 0.5;
	ivec2 si = ivec2(floor(s));
	vec2 g = to_ground(s);
	vec4 f = field_at(px);
	int kind = int(round(f.g * 16.0));
	int id = int(round(texture(ids, (px + 0.5) / size).r * 16.0));
	float bare = 0.5 - f.r;
	bool grassy = f.r > 0.5;
	bool garden = id == ID_BLOCK || id == ID_YARD || id == ID_COBBLE || id == ID_STREET;
	vec3 col;

	// --- The bare soil ---------------------------------------------------------------------------
	vec3 s0 = earth_pal[0];
	vec3 s1 = earth_pal[1];
	vec3 s2 = earth_pal[2];
	vec3 s3 = earth_pal[3];
	if (kind == KIND_ROAD) {
		s0 = mix(road_pal[0], earth_pal[0], 0.30);
		s1 = mix(road_pal[1], earth_pal[1], 0.35);
		s2 = mix(road_pal[1], road_pal[2], 0.45);
		s3 = road_pal[2] * 0.94;
	} else if (kind == KIND_TILTH) {
		s0 = earth_pal[2];
		s1 = mix(earth_pal[2], earth_pal[3], 0.5);
		s2 = earth_pal[3];
		s3 = earth_pal[3] * 0.86;
	} else if (kind == KIND_SAND) {
		s0 = sand_pal[0];
		s1 = sand_pal[1];
		s2 = sand_pal[2];
		s3 = sand_pal[2] * 0.88;
	} else if (kind == KIND_MUD) {
		s0 = earth_pal[3];
		s1 = earth_pal[3] * 0.88;
		s2 = earth_pal[3] * 0.78;
		s3 = earth_pal[3] * 0.68;
	} else if (kind == KIND_WOODS) {
		s0 = mix(woods_pal[1], earth_pal[3], 0.45);
		s1 = mix(woods_pal[2], earth_pal[3], 0.40);
		s2 = mix(woods_pal[2], earth_pal[3], 0.25);
		s3 = woods_pal[3];
	}
	float lie = fbm(vec2(g.x * 1.3 + g.y * 0.5, g.y * 1.9) / 0.9, 61u) + (value_noise(s / 2.6, 62u) - 0.5) * 0.12;
	float step_at = lie * 1.3 - 0.12;
	// Bare ground is dark and damp beside the grass, and trodden pale in the middle.
	step_at += (1.0 - smoothstep(0.0, 0.16, bare)) * 0.34;
	Way way = Way(-1, 0, 1e6, 0.0, 0.0, 0.0);
	if (kind == KIND_ROAD && !grassy) {
		way = nearest_way(g);
	}
	if (way.kind >= 0 && way.dist < way.width * 1.3) {
		// Two wheel tracks, pressed in: dark in the hollow, pale where the earth is pushed up beside it. A trail has one trodden line.
		float wander = (value_noise(vec2(way.along / 0.9, float(way.seg) * 3.0), 63u) - 0.5) * 0.10;
		float track = way.kind == 1 ? abs(abs(way.side + wander) - 0.23) : 1.0;
		float gone = value_noise(vec2(way.along / 0.45, sign(way.side) * 5.0 + float(way.seg)), 64u);
		if (track < 0.035 && gone > 0.28) {
			step_at += 0.36;
		} else if (track < 0.075 && gone > 0.28 && abs(way.side + wander) > 0.23) {
			step_at -= 0.22;
		}
		step_at -= way.kind == 0 ? (1.0 - smoothstep(0.0, 0.16, way.dist)) * 0.16 : 0.0;
	}
	col = step_at < 0.30 ? s0 : (step_at < 0.56 ? s1 : (step_at < 0.82 ? s2 : s3));

	// --- Paving: a stone at a time; at the paving's edge stones are missing and the soil shows ------------------------
	bool stone = false;
	float wall = f.b;
	int paving = paving_at(g);
	int round_one = -1;
	if (streets && paving < 0) {
		// The way to a door: trodden hard and pale, damp at its rims, flat stones laid in it here and there.
		Way foot = nearest_way(g);
		float wide = foot.width * (1.0 + (value_noise(vec2(foot.along / 0.35, float(foot.seg)), 95u) - 0.5) * 0.35);
		if (foot.kind == 4 && foot.dist < wide) {
			grassy = false;
			col = wide - foot.dist < 0.034 ? earth_pal[3] * 0.90 : (value_noise(g / 0.13, 96u) > 0.60 ? s1 : mix(earth_pal[0], road_pal[0], 0.4) * 1.05);
			float n = foot.along / 0.29;
			uint h = hash(ivec2(int(floor(n)), 7), 97u);
			vec2 q = vec2((fract(n) - 0.5) * 0.29, foot.side + (part(h, 8u) - 0.5) * 0.09);
			float r = 0.080 + part(h, 16u) * 0.030;
			if (part(h, 0u) < 0.60 && length(q) < r) {
				stone = true;
				col = length(q) > r - 0.030 ? flag_gap * 0.96 : flag_pal[int(h % 3u)] * 0.97;
			}
		}
	}
	for (int i = 0; i < rosette_count; i++) {
		if (length(g - rosettes[i].xy) < rosettes[i].z) {
			round_one = i;
		}
	}
	if (paving >= 0) {
		float dust = fbm(g / 2.2 + 11.0, 42u);
		bool slab = paving == ID_FLAG || round_one >= 0;
		Stone st;
		float gap;
		if (round_one >= 0) {
			st = lay_round(g, rosettes[round_one].xy, rosettes[round_one].z, 43u);
			gap = 0.022;
		} else if (slab) {
			// Long slabs, squares and small pieces, by the row.
			st = lay(g, 0.40, 0.52, 0.05, 44u);
			gap = 0.018;
			if ((st.h >> 9u) % 5u == 0u) {
				Stone small = lay(g, 0.20, 0.26, 0.04, 45u);
				if (length(small.mid - st.mid) < 0.30) {
					small.edge = min(small.edge, st.edge);
					st = small;
				}
			}
		} else {
			st = lay(g + (value_noise(g * 1.7, 46u) - 0.5) * 0.06, 0.185, 0.235, 0.075, 47u);
			gap = 0.021;
		}
		vec3 kerb = streets && round_one < 0 ? edge_at(g) : vec3(9.0, 0.0, 0.0);
		int here = paving_at(st.mid);
		bool rim = false;
		for (int k = 0; k < 4; k++) {
			vec2 to = k == 0 ? vec2(0.27, 0.0) : (k == 1 ? vec2(-0.27, 0.0) : (k == 2 ? vec2(0.0, 0.27) : vec2(0.0, -0.27)));
			rim = rim || paving_at(st.mid + to) < 0;
		}
		float lost = fbm(st.mid / 1.3 + 5.0, 48u);
		bool there = here >= 0;
		if (streets && paving == ID_STREET) {
			lost -= 0.07;  // a street is kept in repair
		}
		there = round_one >= 0 || there && !(rim && part(st.h, 16u) < 0.36) && !(lost > 0.735 && part(st.h, 16u) < 0.62);
		if (there) {
			// Where many walk, no moss: the squares are swept.
			float moss = smoothstep(0.56, 0.74, fbm(g / 1.9 + 21.0, 49u) + wall * 0.16 + (rim ? 0.10 : 0.0) - (slab ? 0.13 : 0.03));
			vec3 joint = slab ? flag_gap : cobble_gap;
			vec3 face = slab ? flag_pal[2] : cobble_pal[2];
			// Joints are filled with dust where many walk, with moss where few do.
			joint = mix(joint, face, 0.18 + 0.34 * smoothstep(0.40, 0.70, dust));
			joint = mix(joint, mix(grass_pal[3], face, 0.25), moss * 0.75);
			if (st.edge < gap) {
				col = joint;
			} else {
				stone = true;
				if (slab) {
					col = stone_colour(st, flag_pal[0], flag_pal[1], flag_pal[2], flag_pal[3], s, gap + 0.032, dust);
				} else {
					col = stone_colour(st, cobble_pal[0], cobble_pal[1], cobble_pal[2], cobble_pal[3], s, gap + 0.030, dust);
				}
				// Whole stones take a tint: earth trodden over them, or moss.
				float film = fbm(st.mid / 1.7 + 41.0, 50u);
				if (film > 0.60) {
					col = mix(col, earth_pal[1], 0.34);
				} else if (moss > 0.6 && part(st.h, 4u) < 0.35) {
					col = mix(col, grass_pal[2], 0.26);
				} else if (part(st.h, 12u) < 0.10) {
					col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(0.94, 0.97, 1.02), 0.55);
				}
				// A crack: one wandering dark line across a slab.
				if (slab && part(st.h, 20u) < 0.13) {
					vec2 q = to_screen(g - st.mid);
					float lean = part(st.h, 2u) * 1.6 - 0.8;
					float line = q.y - q.x * lean * 0.5 - (value_noise(vec2(q.x / 3.0, float(st.h & 255u)), 51u) - 0.5) * 4.0;
					if (abs(line) < 0.55) {
						col = joint;
					}
				}
			}
			// Cart tracks: the stones there are ground smooth and dusty.
			for (int i = way_count; i < way_count + track_count; i++) {
				vec4 is = texelFetch(ways, ivec2(i, 1), 0);
				vec4 ab = texelFetch(ways, ivec2(i, 0), 0);
				vec2 d = ab.zw - ab.xy;
				float t = dot(st.mid - ab.xy, d) / dot(d, d);
				if (t > 0.0 && t < 1.0 && length(st.mid - ab.xy - d * t) < is.x + (part(st.h, 24u) - 0.5) * 0.10) {
					col = mix(col, streets ? earth_pal[1] : earth_pal[2], streets ? 0.55 : 0.42);
				}
			}
			grassy = false;
		} else {
			step_at = lie * 1.3 + 0.05;
			col = step_at < 0.30 ? earth_pal[0] : (step_at < 0.56 ? earth_pal[1] : (step_at < 0.82 ? earth_pal[2] : earth_pal[3]));
			grassy = f.r > 0.40;
		}
		if (kerb.x < KERB) {
			// The kerb: long pale stones on edge, the side to the soil dark, a lit line along the top.
			float n = kerb.y / 0.42 + kerb.z * 0.37;
			uint h = hash(ivec2(int(floor(n)), int(kerb.z) + int(floor((kerb.z == 1.0 || kerb.z == 3.0 ? g.y : g.x) * 0.5)) * 7), 91u);
			float in_stone = fract(n) * 0.42;
			vec3 own = mix(flag_pal[int(h % 3u)], cobble_pal[int((h >> 4u) % 3u)], 0.25);
			stone = true;
			grassy = false;
			own *= 0.90 + 0.18 * part(h, 12u);
			if (in_stone < 0.052) {
				col = flag_gap * 0.92;
			} else if (kerb.z < 2.0) {
				// Across the street its face shows, in its own shade.
				col = kerb.x > KERB - 0.045 ? own * 0.62 : own * 1.06;
			} else {
				col = kerb.x > KERB - 0.045 ? own * 1.08 : (kerb.x < 0.035 ? own * 0.66 : own * 0.97);
			}
			if (part(h, 8u) < 0.16) {
				col = mix(col, grass_pal[2], 0.30);
			}
		} else if (kerb.x < GUTTER && paving == ID_STREET) {
			// The gutter: flat stones along the kerb, darker, wet here and there.
			float n = kerb.y / 0.27 + kerb.z * 0.21;
			uint h = hash(ivec2(int(floor(n)), int(kerb.z)), 92u);
			vec3 own = mix(cobble_pal[3], cobble_gap, 0.42 + 0.20 * part(h, 0u));
			stone = true;
			grassy = false;
			col = fract(n) * 0.27 < 0.026 ? cobble_gap * 0.94 : own;
			float wet = fbm(vec2(kerb.y / 1.1, kerb.z * 9.0), 93u);
			if (wet > 0.55) {
				col = mix(col, vec3(0.36, 0.42, 0.50), 0.42);
				if (value_noise(vec2(kerb.y / 0.16, kerb.z), 94u) > 0.74) {
					col = mix(col, vec3(0.78, 0.84, 0.90), 0.45);
				}
			}
		}
	}

	// --- Pebbles on bare soil --------------------------------------------------------------------
	if (!stone && !grassy) {
		vec2 cell = vec2(9.0, 7.0);
		ivec2 c0 = ivec2(floor(s / cell));
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				ivec2 c = c0 + ivec2(i, j);
				uint h = hash(c, 71u);
				float many = kind == KIND_ROAD ? 0.24 : (kind == KIND_MUD ? 0.40 : (kind == KIND_WOODS ? 0.10 : 0.15));
				if (part(h, 0u) > many) {
					continue;
				}
				ivec2 at = ivec2(vec2(c) * cell) + ivec2(int(part(h, 8u) * 8.0), int(part(h, 16u) * 6.0));
				ivec2 d = si - at;
				int wide = 1 + int((h >> 24u) % 3u);
				int tall = wide >= 3 ? 2 : 1;
				vec3 grey = mix(pebble_pal[int((h >> 26u) % 3u)], s1, 0.35);
				if (d.x >= 0 && d.x < wide && d.y >= 0 && d.y < tall) {
					col = d.y == 0 && d.x <= wide / 2 ? grey * 1.12 : grey * 0.94;
				} else if (d.y == tall && d.x >= 0 && d.x <= wide - 1) {
					col = s3 * 0.88;
				}
			}
		}
		// Fallen leaves in the woods.
		if (kind == KIND_WOODS) {
			ivec2 lc = ivec2(floor(vec2(si) / vec2(6.0, 4.0)));
			uint h = hash(lc, 72u);
			ivec2 ld = si - lc * ivec2(6, 4) - ivec2(int((h >> 10u) % 5u), int((h >> 14u) % 4u));
			if (part(h, 0u) < 0.42 && ld.y == 0 && ld.x >= 0 && ld.x < 2) {
				col = part(h, 8u) < 0.5 ? mix(road_pal[1], col, 0.35) : mix(earth_pal[3], col, 0.4);
			}
		}
	}

	// --- Grass -----------------------------------------------------------------------------------
	if (grassy) {
		int tone = grass_step(s);
		float deep = kind == KIND_WOODS ? wood_step(s) : 0.0;
		col = grass_tone(kind, garden, tone, deep);
		// Short blades: pairs of pixels a step lighter or darker.
		ivec2 cell = ivec2(5, 4);
		ivec2 c = ivec2(floor(vec2(si) / vec2(cell)));
		uint h = hash(c, 73u);
		ivec2 d = si - c * cell - ivec2(int((h >> 4u) % 4u), int((h >> 8u) % 2u));
		if (part(h, 16u) < 0.62 && d.x == 0 && d.y >= 0 && d.y < 3) {
			bool lit = part(h, 24u) < 0.45;
			col = grass_tone(kind, garden, lit ? tone - 1 : tone + 1, deep);
			if (lit && tone == 0) {
				col *= 1.07;
			}
		}
	}
	// Tufts, back to front; they stand on grass (or in a wall's shelter) and cover what is behind them.
	vec2 tuft_cell = vec2(8.0, 6.0);
	ivec2 t0 = ivec2(floor(s / tuft_cell));
	for (int j = -1; j <= 2; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 c = t0 + ivec2(i, j);
			uint h = hash(c, 74u);
			ivec2 foot = ivec2(vec2(c) * tuft_cell) + ivec2(int(part(h, 0u) * 7.9), int(part(h, 8u) * 5.9));
			ivec2 d = ivec2(si.x - foot.x, foot.y - si.y);
			if (abs(d.x) > 5 || d.y < 0 || d.y > 8) {
				continue;
			}
			vec2 fs = vec2(foot) + 0.5;
			vec4 ff = field_at(floor(fs - origin));
			vec2 fg = to_ground(fs);
			int fid = int(round(texture(ids, (floor(fs - origin) + 0.5) / size).r * 16.0));
			bool paved = is_paving(fid);
			int fk = int(round(ff.g * 16.0));
			float tall = tallness(fg);
			float many = 0.13 + tall * 0.70;
			// Along an edge the grass is left standing.
			float near_edge = 1.0 - smoothstep(0.0, 0.20, ff.r - 0.5);
			many = max(many, near_edge * 0.62);
			bool grows = ff.r > 0.5;
			if (paved) {
				grows = ff.b > 0.35 && part(h, 24u) < 0.5;
				many = 0.16;
				tall = 0.0;
			}
			if (!grows || part(h, 16u) > many) {
				continue;
			}
			int high = 3 + int(tall * 3.2 + part(h, 12u) * 1.7);
			int part_of = tuft(d, h, high, tall > 0.5 || part(h, 5u) < 0.35 ? 2 : 1);
			if (part_of == 0) {
				continue;
			}
			bool fgarden = fid == ID_BLOCK || fid == ID_YARD || paved;
			int tone = grass_step(fs);
			col = grass_tone(fk, fgarden, part_of == 3 ? tone - 1 : tone + 1, fk == KIND_WOODS ? wood_step(fs) : 0.0);
			if (part_of == 2) {
				col *= 0.96;
			} else if (part_of == 1) {
				col *= 0.86;
			} else {
				col *= tone == 0 ? 1.15 : 1.08;
			}
			// Flowers on some tufts, in drifts of one colour.
			if (part_of == 3 && !paved && fk != KIND_WOODS) {
				float drift = fbm(fg / 1.2 + 61.0, 75u);
				if (drift > 0.60 && part(h, 2u) < 0.42) {
					int which = int(value_noise(fg / 2.4, 76u) * 4.99);
					col = flower_pal[which];
				}
			}
		}
	}

	// --- The far country --------------------------------------------------------------------------
	if (far_deep > 0.0) {
		vec2 out_by = max(near_rect.xy - g, g - near_rect.zw);
		float d = clamp(max(out_by.x, out_by.y) / far_deep, 0.0, 1.0);
		col = mix(col, haze, haze_most * d * (2.0 - d));
	}
	COLOR = vec4(col, 1.0);
}

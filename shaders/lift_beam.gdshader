// Skylift's beam: a shaft of light as wide as the circle it takes, let down from the sky through the haze of the town. Light is added to what stands behind it
// (blend_premul_alpha: the alpha takes a little away, the colour adds), so the houses, the people and the paving are seen lit, not painted over.
// `part` 0: the far half of it, 1: the near half (people stand between the two), 2: its hot heart, 3: its light on the ground (that quad lies on the ground plane).
shader_type canvas_item;
render_mode blend_premul_alpha;
#include "res://shaders/common.gdshaderinc"

uniform int part = 1;
// px: half this piece's breadth, and how high it is seen.
uniform float half_px = 113.0;
uniform float tall = 640.0;
// 0..1: how wide it stands open (a thread of light at 0), and how strong it shines (a little over 1 as it takes them).
uniform float wide = 1.0;
uniform float power = 1.0;
// px the fronts of light in it have climbed.
uniform float climb = 0.0;
// On the ground: the circle it takes (ground units), its middle (world px), and a wave of light running out from it, 0..1 (1: none).
uniform float radius = 2.5;
uniform vec2 middle = vec2(0.0);
uniform float wave = 1.0;
uniform float night = 0.0;
// How much of the ring of runes on the ground is written, 0..1, and how high the two rings of runes round the beam hang (px over its foot; under 0: none).
uniform float runes = 0.0;
// The middle (world px) of the other beam's circle: no rune is written inside it, where the two would lie over each other.
uniform vec2 other = vec2(-99999.0);
uniform float band_a = -1.0;
uniform float band_b = -1.0;
// px from the line a half is sorted by down to the beam's middle on the ground.
uniform float lift = 0.0;
varying vec2 v_world;
varying vec2 v_foot;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

vec3 blue(float v) {
	return v < 0.16 ? vec3(0.20, 0.42, 0.86) : (v < 0.30 ? vec3(0.30, 0.58, 0.95) : (v < 0.48 ? vec3(0.45, 0.74, 0.99) : (v < 0.72 ? vec3(0.68, 0.89, 1.0) : vec3(0.92, 0.98, 1.0))));
}

// Light of strength `v` (in steps): the colour to add, and how much of what is behind it goes (`veil`, by day). The night is laid over the world afterwards and
// dims all but pure white: there the light stays well short of white, so that only what is meant to be white-hot is, and not in torn patches where lights meet.
vec4 glow(float v, float veil) {
	float n = floor(min(v, 1.0) * 12.0 + 0.5) / 12.0;
	return vec4(mix(blue(n) * vec3(0.48, 0.57, 0.88), vec3((0.06 + 0.24 * n) * step(0.01, veil), 0.32 + 0.56 * n, 0.72 + 0.45 * n), night) * n, n * mix(veil, min(veil * 2.6, 0.62), night));
}

// The shafts the light falls in, round the beam: `a` is the way round it, 0 toward the viewer. They turn slowly, so it is seen to be round.
float shafts(float a) {
	float s = vnoise(vec2(a * 3.2 + 30.0 - u_time * 0.35, u_time * 0.30)) * 0.58 + vnoise(vec2(a * 10.0 + 70.0 - u_time * 0.9, 3.0 + u_time * 0.55)) * 0.42;
	return s * s;
}

// Twelve runes, each of up to four strokes between points of a grid three wide and five high (from * 16 + to; the first point is the lower left one).
const ivec4 RUNES[12] = {
	ivec4(12, 107, 158, 12), ivec4(12, 152, 131, 12), ivec4(12, 203, 152, 12), ivec4(12, 203, 182, 98),
	ivec4(14, 44, 14, 44), ivec4(12, 46, 149, 12), ivec4(29, 149, 29, 149), ivec4(29, 219, 19, 29),
	ivec4(29, 124, 126, 29), ivec4(29, 217, 219, 29), ivec4(12, 46, 200, 230), ivec4(214, 216, 98, 128)
};

// px from `at` to the nearest stroke of rune `k`; `at` from the rune's lower left corner, `box` its size, all in px.
float rune(int k, vec2 at, vec2 box) {
	float d = 99.0;
	for (int i = 0; i < 4; i++) {
		int m = RUNES[k][i];
		int a = m >> 4;
		int b = m & 15;
		vec2 p = vec2(float(a % 3) * 0.5, float(a / 3) * 0.25) * box;
		vec2 q = vec2(float(b % 3) * 0.5, float(b / 3) * 0.25) * box - p;
		vec2 w = at - p;
		d = min(d, length(w - q * clamp(dot(w, q) / max(dot(q, q), 0.01), 0.0, 1.0)));
	}
	return d;
}

// A stroke of light in the dark of its own groove: `d` px from it, `half_w` px half its breadth; nothing farther off.
vec4 stroke(float d, float half_w, float lit) {
	if (d < half_w) return vec4(mix(vec3(0.62, 0.86, 1.0), vec3(1.0), lit), 1.0);
	return d < half_w + 1.2 ? vec4(vec3(0.10, 0.28, 0.66), 1.0) * 0.72 : vec4(0.0);
}

// A ring of runes that hangs round the beam, its lower edge `up` px over the foot; `a` the way round, `r` px the beam's half breadth there.
vec4 band(float a, float h, float up, float r, float turn, float deep) {
	float v = h - up;
	if (up < 0.0 || v < 0.0 || v > 27.0) return vec4(0.0);
	if (v < 1.5 || v > 25.5) return vec4(1.0);
	float count = 26.0;
	float c = (a + turn) / 6.28318 * count;
	float cell = 6.28318 * r / count;
	float along = fract(c) * cell;
	int k = int(mod(floor(c), count)) * 7 % 12;
	float d = rune(k, vec2((along - cell * 0.22) * deep, v - 5.0), vec2(cell * 0.56 * deep, 17.0));
	vec4 s = stroke(d, 1.15, 1.0);
	return s.a > 0.0 ? s : vec4(0.05, 0.22, 0.56, 0.42);
}

void fragment() {
	vec4 col = vec4(0.0);
	if (part == 3) {
		vec2 s = floor(v_world) + 0.5 - floor(middle);
		vec2 g = vec2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0);
		float r = length(g) / radius;
		if (r > 1.9) discard;
		float a = atan(s.x, s.y * 2.0);
		a += a < -1.5708 ? 6.28318 : 0.0;
		float shaft = shafts(a);
		float open = max(wide, 0.04);
		float q = r / open;
		// The pool: full where the beam stands, brighter toward its heart and where a shaft lands; haze turns in it.
		float haze = vnoise(vec2(a * 2.0 - u_time * 0.5, r * 4.5 + u_time * 0.4));
		float v = q < 1.0 ? (0.36 + 0.46 * exp(-q * q * 4.0) + mix(0.34, 0.60, night) * shaft * q) * (0.55 + 0.80 * haze) : 0.0;
		v += q < 1.0 && q > 1.0 - 2.5 / (radius * 38.0 * open) ? 0.20 : 0.0;
		// Past its edge the stones throw the light on, in long soft fingers.
		float far = (r - open) / 0.85;
		if (far >= 0.0 && far < 1.0) v += (1.0 - far) * (1.0 - far) * (0.10 + 0.62 * shaft) * open;
		v = min(v, 0.9) * min(power, 1.0);
		if (wave < 1.0) v += (1.0 - wave) * (1.1 - smoothstep(0.0, 0.20, abs(r - wave * 1.85)) * 1.1);
		// The circle it takes, seen from the first: a line of light, worn where the stones are uneven.
		if (abs(r - 1.0) * radius * 38.0 < 1.1 && vnoise(s * 0.21) > 0.22) v += 0.30 * min(power * 1.6, 1.0);
		// By night what it throws beyond its own circle only adds: a veil over the other beam's white pool would take it under what the night leaves white.
		col = glow(v, night > 0.5 && r > open ? 0.0 : 0.27);
		// White-hot where the heart strikes the stones, and along the line while it takes.
		float hot = min((0.15 + 0.06 * vnoise(vec2(a * 3.0, u_time * 5.0))) * power * power * power, 0.55) * open;
		if (r < hot || (night > 0.5 && power > 0.8 && abs(r - open) * radius * 38.0 < 1.1 && shaft > 0.20)) col = vec4(1.0);
		else if (r < hot * 1.5) col = glow(1.0, 0.5);
		// The ring of runes, written one after another round its edge; it turns in small steps, so the strokes stay whole.
		if (runes > 0.0 && r < 1.0 && r > 0.30) {
			float lit = smoothstep(0.02, 0.45, power) * (r < hot * 1.3 ? 0.0 : 1.0);
			float c = fract((a + 1.5708 + floor(u_time * 10.0) * 0.012) / 6.28318) * 24.0;
			float age = runes * 27.0 - floor(c);
			vec2 way = vec2(cos(a), sin(a));
			vec2 box = vec2(6.28318 * 0.83 / 24.0 * 0.60 * length(vec2(way.x, way.y * 0.5)), 0.19 * length(vec2(way.y, way.x * 0.5))) * radius * 45.25;
			vec4 mark = vec4(0.0);
			if (age > 0.0 && r > 0.70 && r < 0.96) mark = stroke(rune(int(floor(c)) * 5 % 12, vec2((fract(c) - 0.20) / 0.60, (r - 0.735) / 0.19) * box, box), 1.1, clamp(age - 0.5, 0.0, 1.0));
			// Its two lines, and the star that holds it.
			float line = abs(r - 0.70) * radius * 38.0;
			if (age > 0.0 && line < 1.9 && mark.a <= 0.0) mark = stroke(line, 0.8, 1.0);
			if (mark.a <= 0.0 && runes > 0.5 && r < 0.70) {
				float turn = a - floor(u_time * 10.0) * 0.008;
				float side = 0.70 * 0.5;
				float star = min(abs(r * cos(mod(turn, 2.0944) - 1.0472) - side), abs(r * cos(mod(turn + 1.0472, 2.0944) - 1.0472) - side)) * radius * 38.0;
				if (star < 0.9) mark = vec4(vec3(0.86, 0.96, 1.0), 1.0) * (0.55 * smoothstep(0.5, 0.9, runes));
			}
			vec2 o = floor(v_world) + 0.5 - floor(other);
			mark *= length(vec2(o.x / 64.0 + o.y / 32.0, o.y / 32.0 - o.x / 64.0)) < radius * 1.02 ? 0.0 : lit;
			col = mark + col * (1.0 - mark.a);
		}
	} else {
		vec2 l = floor(v_world) + 0.5 - floor(v_foot) - vec2(0.0, lift);
		float y = -l.y;
		float r = max(half_px * wide, 1.5);
		float x = l.x / r;
		if (abs(x) >= 1.0) discard;
		float deep = sqrt(1.0 - x * x);
		float h = y + (part == 0 ? -1.0 : 1.0) * deep * r * 0.5;
		float high = 1.0 - smoothstep(tall * 0.55, tall, y);
		if (part == 2) {
			// The heart: white-hot, uneven as a flame is, and a glow that thins out round it.
			float surge = fract((y + u_time * 560.0) / 230.0);
			float hot = r * (0.19 + 0.11 * vnoise(vec2(5.0, y * 0.022 + u_time * 7.0)) + 0.13 * surge * surge * surge * surge * power) * min(power, 1.0) * (1.0 + 1.5 * max(power - 1.0, 0.0));
			float off = abs(l.x);
			if (y + sqrt(max(1.0 - off * off / max(hot * hot, 1.0), 0.0)) * hot * 0.5 < 0.0) discard;
			// (Its skin is drawn out in threads.)
			if (off < hot * (0.55 + 0.75 * vnoise(vec2(l.x * 0.8 + 40.0, y * 0.012 + u_time * 4.0))) && power > 0.3) {
				col = vec4(1.0);
			} else {
				float out_ = clamp((off - hot) / max(r - hot, 1.0), 0.0, 1.0);
				float streak = vnoise(vec2(l.x * 0.22 + 9.0, y * 0.006 + u_time * 1.4));
				col = glow((1.0 - out_) * (1.0 - out_) * (0.55 + 0.55 * streak) * power * smoothstep(-2.0, 14.0, y), night > 0.5 && power > 1.0 ? 0.0 : 0.40);
			}
		} else {
			if (h < 0.0) discard;
			// What light the haze throws back: more where one looks through more of the beam, in shafts at its skin and slower ones within.
			float a = part == 1 ? asin(x) : 3.14159 - asin(x);
			float haze = vnoise(vec2(l.x * 0.026 + float(part) * 9.0, (y - u_time * 30.0) * 0.016)) * 0.62 + vnoise(vec2(l.x * 0.07 + 31.0, (y - u_time * 52.0) * 0.034)) * 0.38;
			float within = abs(x) < 0.62 ? shafts(asin(x / 0.62) * 1.3 + 11.0 + float(part) * 5.0) * 0.45 : 0.0;
			float skin = min((1.0 / max(deep, 0.10) - 1.0) * 0.07, 0.30);
			float v = (0.15 * deep + 0.66 * shafts(a) + within + skin) * (0.50 + 1.0 * haze);
			// Fronts of light that climb it, and the haze lying thick about its foot.
			float front = fract((h - climb) / 118.0);
			v += 0.16 * front * front * front + 0.20 * exp(-h / 20.0) + 0.14 * exp(-h / 90.0);
			v = min(v, 0.80) * min(power, 1.0) * (part == 1 ? mix(0.95, 0.55, deep * deep) : 0.95) * smoothstep(0.0, 0.07, 1.0 - abs(x));
			// (The near half takes next to nothing away: the heart and the people shine through it. Nor do the far half and the heart's glow by night in the moment of the take: the pool behind them stays white.)
			col = glow(v, part == 1 || (night > 0.5 && power > 1.0) ? 0.0 : 0.38) * high;
			// The thin rays in it, a pixel or two across, each of its own strength.
			float ray = vnoise(vec2(a * 24.0 + 200.0 - u_time * 3.3, 8.0 + u_time * 0.25));
			float along = vnoise(vec2(floor(a * 12.0) * 7.0, (y - u_time * 90.0) * 0.011));
			float ray_v = smoothstep(0.66, 0.96, ray) * smoothstep(0.2, 0.9, power) * smoothstep(0.0, 0.10, 1.0 - abs(x)) * (0.20 + 1.15 * along) * high;
			if (ray_v > 0.70) col = vec4(vec3(1.0), 1.0) * mix(0.55, 1.0, night);
			else if (ray_v > 0.10) col += glow(floor(ray_v * 5.0 + 1.0) * 0.14, 0.0) * high;
			// Dust drawn up in it, catching the light.
			float lane = lattice(ivec2(int(floor(l.x)), 5 + part));
			float speck = lattice(ivec2(int(floor(l.x)), int(floor((h - u_time * (50.0 + 130.0 * lane)) / (lane > 0.6 ? 3.0 : 2.0)))));
			if (speck > 0.9945 && power > 0.2) col = vec4(vec3(1.0), 1.0) * 0.9 * high;
			// The rings of runes round it, turning against each other; the far side of each is seen through the beam.
			if (wide > 0.25) {
				float turn = floor(u_time * 15.0) / 15.0;
				vec4 b = band(a, h, band_a, r, turn * 0.42, deep);
				if (b.a <= 0.0) b = band(a, h, band_b, r, -turn * 0.60, deep);
				b *= high * smoothstep(0.02, 0.4, power) * (part == 1 ? 1.0 : 0.55);
				col = b + col * (1.0 - b.a);
			}
		}
		if (part == 2) col *= high;
	}
	if (max(col.a, col.b) <= 0.012) discard;
	COLOR = vec4(min(col.rgb, vec3(2.6)), col.a);
}

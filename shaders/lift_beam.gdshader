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
		if (wave < 1.0) v += 0.75 * (1.0 - wave) * (1.0 - smoothstep(0.0, 0.16, abs(r - wave * 1.8)));
		// The circle it takes, seen from the first: a line of light, worn where the stones are uneven.
		if (abs(r - 1.0) * radius * 38.0 < 1.1 && vnoise(s * 0.21) > 0.22) v += 0.30 * min(power * 1.6, 1.0);
		col = glow(v, 0.27);
		// White-hot where the heart strikes the stones, and along the line while it takes.
		float hot = (0.13 + 0.05 * vnoise(vec2(a * 3.0, u_time * 5.0))) * power * power * power * open;
		if (r < hot || (night > 0.5 && power > 0.8 && abs(r - open) * radius * 38.0 < 1.1 && shaft > 0.20)) col = vec4(1.0);
		else if (r < hot * 1.5) col = glow(1.0, 0.5);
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
			float hot = r * (0.15 + 0.10 * vnoise(vec2(5.0, y * 0.022 + u_time * 7.0))) * clamp(power, 0.0, 1.2);
			float off = abs(l.x);
			if (y + sqrt(max(1.0 - off * off / max(hot * hot, 1.0), 0.0)) * hot * 0.5 < 0.0) discard;
			// (Its skin is drawn out in threads.)
			if (off < hot * (0.55 + 0.75 * vnoise(vec2(l.x * 0.8 + 40.0, y * 0.012 + u_time * 4.0))) && power > 0.3) {
				col = vec4(1.0);
			} else {
				float out_ = clamp((off - hot) / max(r - hot, 1.0), 0.0, 1.0);
				float streak = vnoise(vec2(l.x * 0.22 + 9.0, y * 0.006 + u_time * 1.4));
				col = glow((1.0 - out_) * (1.0 - out_) * (0.55 + 0.55 * streak) * power * smoothstep(-2.0, 14.0, y), 0.40);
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
			// (The near half takes next to nothing away: the heart and the people shine through it.)
			col = glow(v, part == 1 ? 0.0 : 0.38) * high;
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
		}
		if (part == 2) col *= high;
	}
	if (max(col.a, col.b) <= 0.012) discard;
	COLOR = vec4(min(col.rgb, vec3(2.6)), col.a);
}

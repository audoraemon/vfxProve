// A tree's shadow (TownShadows, the rich ground): a leafy patch that starts at the trunk's foot and falls away from the sun, as the discs its
// crown is made of cast it one by one (a broad crown: a round patch; a fir: a wedge), its rim broken into leaves, light coming through near it.
// White, in a few flat steps of alpha; the shadow group gives the colour. UV: px from the foot. COLOR: crown's half width / 64, its height /
// 128, 1 for a fir, seed.
shader_type canvas_item;

uniform vec2 sun = vec2(0.5, 0.24);  // TownHour.sun_fall()
uniform bool bare = false;  // a winter's broad crowns have no leaves (TownSeason): only their branches cast

float dice(ivec2 p, float salt) {
	uint x = uint(p.x) * 73856093u ^ uint(p.y) * 19349663u ^ uint(int(salt * 255.0)) * 83492791u;
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	return float(x & 1023u) / 1023.0;
}

float soft_noise(vec2 p, float salt) {
	vec2 c = floor(p);
	vec2 f = p - c;
	f = f * f * (3.0 - 2.0 * f);
	ivec2 i = ivec2(c);
	return mix(mix(dice(i, salt), dice(i + ivec2(1, 0), salt), f.x), mix(dice(i + ivec2(0, 1), salt), dice(i + ivec2(1, 1), salt), f.x), f.y);
}

varying vec4 tree;

void vertex() {
	tree = COLOR;
}

void fragment() {
	vec2 p = floor(UV) + 0.5;
	float half_wide = tree.r * 64.0;
	float high = tree.g * 128.0;
	bool fir = tree.b > 0.5;
	float seed = tree.a;
	float r = 9.0;
	for (int i = 0; i < 6; i++) {
		float t = fir ? 0.08 + 0.15 * float(i) : 0.26 + 0.10 * float(i);
		float wide = fir ? 1.0 - 0.17 * float(i) : 1.0 - abs(float(i) - 2.0) * 0.12;
		vec2 at = sun * high * t;
		vec2 d = (p - at) / (half_wide * wide * vec2(1.0, 0.5));
		r = min(r, length(d));
	}
	float leaves = soft_noise(p / vec2(4.0, 2.6), seed) - 0.5;
	float rim = r + leaves * 0.62;
	float a = 0.0;
	if (rim < 1.0) {
		a = rim < 0.66 ? 1.0 : 0.78;
		if (r > 0.42 && soft_noise(p / vec2(5.0, 3.0) + 17.0, seed) > 0.76) {
			a = 0.42;
		}
	}
	if (bare && !fir) {
		// Thin lines that run out from the trunk, in a pale veil of twigs.
		vec2 way = normalize(sun);
		float across = dot(p * vec2(1.0, 1.8), vec2(-way.y, way.x));
		float out_there = max(dot(p * vec2(1.0, 1.8), way), 1.0);
		float limb = abs(fract(across / max(out_there, 6.0) * 4.0 + soft_noise(p / vec2(9.0, 6.0), seed) * 0.7 + seed) - 0.5);
		a = rim < 1.0 ? (limb < 0.10 ? 0.62 : 0.20) : 0.0;
	}
	// The trunk joins the patch to the tree.
	float along = clamp(dot(p, normalize(sun)), 0.0, high * 0.45);
	if (length((p - normalize(sun) * along) * vec2(1.0, 1.6)) < 2.8) {
		a = 1.0;
	}
	COLOR = vec4(1.0, 1.0, 1.0, a);
}

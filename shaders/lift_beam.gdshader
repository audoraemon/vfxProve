// Skylift's beam: a tube of light let down from the sky, in a few hard blues, never burnt out to white. `part` 0: its far wall, 1: its near wall (people stand
// between the two and are seen through it), 2: the bright shaft in its middle, 3: its light on the ground (that quad lies on the ground plane).
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform int part = 1;
// px: half the tube's breadth, and how high it is seen.
uniform float half_px = 113.0;
uniform float tall = 640.0;
// 0..1: how wide it stands open (a thread of light at 0), and how strong it shines (a little over 1 as it takes them).
uniform float wide = 1.0;
uniform float power = 1.0;
// px the rings of light in its walls have climbed.
uniform float climb = 0.0;
// On the ground: the circle it takes (ground units), its middle (world px), and a wave of light running out from it, 0..1 (1: none).
uniform float radius = 2.5;
uniform vec2 middle = vec2(0.0);
uniform float wave = 1.0;
uniform float night = 0.0;
// px from the line a wall is sorted by down to the beam's middle on the ground.
uniform float lift = 0.0;
varying vec2 v_world;
varying vec2 v_foot;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

vec3 blue(float v) {
	return v < 0.22 ? vec3(0.17, 0.38, 0.78) : (v < 0.42 ? vec3(0.27, 0.56, 0.92) : (v < 0.62 ? vec3(0.46, 0.75, 0.97) : (v < 0.84 ? vec3(0.70, 0.89, 0.99) : vec3(0.94, 0.99, 1.0))));
}

void fragment() {
	vec4 col = vec4(0.0);
	if (part == 3) {
		vec2 s = floor(v_world) + 0.5 - floor(middle);
		vec2 g = vec2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0);
		float r = length(g) / radius;
		if (r > 1.9) discard;
		float a = atan(g.y, g.x);
		// It lies full on the circle, and runs out over the paving in streaks.
		float streak = vnoise(vec2(a * 9.0 + 40.0, 2.0)) * 0.55 + vnoise(vec2(a * 23.0 + 90.0, 7.0)) * 0.45;
		float reach = 0.92 + 1.15 * streak * streak;
		float rays = (1.0 - smoothstep(reach - 0.22, reach, r)) * (0.20 + 0.62 * streak) * (1.15 - 0.45 * r);
		float v = (rays + 0.85 * exp(-r * r * 5.0) + (r < 1.0 ? 0.12 : 0.0)) * power;
		// Light drawn in along the ground toward its foot, and the wave that runs out as it lets go.
		float drawn = abs(fract(r * 1.1 + climb / 150.0) - 0.5);
		v += (drawn < 0.045 && r < 1.45 ? 0.16 : 0.0) * power * (1.0 - wide * 0.3);
		if (wave < 1.0 && abs(r - wave * 1.8) < 0.07) v += 0.55 * (1.0 - wave);
		// The edge of what it takes: a line of light, two px, worn where the stones are uneven.
		float line = abs(r - 1.0) * radius * 38.0;
		if (line < 1.1 && vnoise(s * 0.21) > 0.22) v += 0.34 * min(power * 1.6, 1.0);
		float n = floor(v * 7.0 + 0.5) / 7.0;
		col = vec4(blue(n) * mix(vec3(1.08, 1.10, 1.22), vec3(1.45, 1.90, 2.20), night), min(n * 0.86, 0.86));
		// Its foot is white-hot, where the shaft strikes the stones.
		if (v > 0.96 && r < 0.42) col = vec4(vec3(mix(1.15, 2.4, night)), 0.94);
	} else {
		vec2 l = floor(v_world) + 0.5 - floor(v_foot) - vec2(0.0, lift);
		float y = -l.y;
		float r = max(half_px * wide, 1.5);
		float x = l.x / r;
		if (abs(x) >= 1.0) discard;
		float round_ = sqrt(1.0 - x * x);
		float h = y + (part == 0 ? -1.0 : 1.0) * round_ * r * 0.5;
		if (h < 0.0) discard;
		float high = 1.0 - smoothstep(tall * 0.50, tall, y);
		float v;
		if (part == 2) {
			// The shaft: pale within, blue at its skin, knots of light running down it.
			float knot = vnoise(vec2(3.0, y * 0.030 + u_time * 9.0));
			v = (0.26 + 0.80 * round_ * round_ * round_ + 0.26 * (knot - 0.5)) * clamp(power * 1.25, 0.0, 1.2);
			float n = floor(v * 6.0 + 0.5) / 6.0;
			col = vec4(n > 0.92 ? vec3(1.0) : blue(n) * mix(vec3(1.0), vec3(1.0, 1.28, 1.5), night), min(0.45 + n * 0.75, 1.0) * high * smoothstep(0.0, 0.35, power));
			col.a = floor(col.a * 6.0 + 0.5) / 6.0;
		} else {
			// Curtains of light that hang round the tube, so its roundness is seen; its skin is brighter where one looks along it.
			float a = part == 1 ? asin(x) : 3.14159 - asin(x);
			float hang = vnoise(vec2(a * 5.0 + 20.0, u_time * 0.9)) * 0.55 + vnoise(vec2(a * 15.0 + 60.0, 4.0 + u_time * 1.6)) * 0.45;
			float skin = clamp((1.0 / max(round_, 0.12) - 1.0) * 0.16, 0.0, 0.55);
			float ring = fract((h - climb) / 74.0) * 74.0;
			float rings = ring < 2.0 ? 0.30 : (ring > 60.0 ? 0.10 * (ring - 60.0) / 14.0 : 0.0);
			v = (0.06 + 0.72 * hang * hang + skin + rings + 0.50 * exp(-h / 26.0)) * power * (part == 1 ? mix(1.0, 0.42, round_ * round_) : 1.08);
			float speck = lattice(ivec2(int(floor(l.x)), int(floor((h - u_time * (70.0 + 110.0 * lattice(ivec2(int(floor(l.x)), 5)))) / 3.0))));
			float n = floor(v * 7.0 + 0.5) / 7.0;
			col = vec4(min(blue(n + 0.12) * mix(vec3(1.0), vec3(1.0, 1.28, 1.5), night), vec3(0.90, 1.0, 1.0)), min(n * 1.05, 0.85));
			// (The shaft outshines the near wall before it.)
			if (part == 1 && abs(l.x) < 8.0 * wide && power > 0.5) col.a = 0.0;
			if (speck > 0.992 && power > 0.2) col = vec4(vec3(1.0), 0.9);
			col.a = floor(col.a * high * 8.0 + 0.5) / 8.0;
		}
	}
	if (col.a <= 0.012) discard;
	COLOR = vec4(min(col.rgb, vec3(2.6)), col.a);
}

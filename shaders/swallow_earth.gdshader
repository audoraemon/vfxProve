// What The Swallowing Dark leaves (Veil): a shallow bowl of bare dead earth where the paving and all that stood on it are gone. On the ground
// plane. Round it the paving's broken edge with the earth under it; then slumped earth in low steps, each step's edge lit or in shade by the way
// it faces (the light is from the upper left), clods with a lit side, dry cracks that run to the middle, and the last of the shadow lying in the
// deepest part. Still: no time, nothing to feed.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"
#include "res://shaders/stones.gdshaderinc"

// Half the quad's side and the bowl's radius, in ground units.
uniform float reach = 11.0;
uniform float r = 10.0;
uniform float seed = 0.0;
varying vec2 v_world;

const float STONES = 1.55;  // as the circle's

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// The ground's height at `g`, in steps of slumped earth: 0 at the edge, falling to the middle.
float ground_h(vec2 g) {
	float d = length(g) / r;
	float n = vnoise(g * 0.55 + seed) * 0.6 + vnoise(g * 1.5 - seed) * 0.4;
	return (1.0 - d * d) * 5.0 + (n - 0.5) * 2.6;
}

// The bowl at the ground point `g`, for the art pixel `w`; nothing (0) outside it.
vec4 bowl(vec2 g, vec2 w) {
	vec3 s = stone_at(g * STONES + seed);
	vec2 mid = (s.xy - seed) / STONES;
	float late = lattice(ivec2(floor(s.xy)) + ivec2(7, 3));
	float in_by = r + 0.15 - length(mid) - late * 0.8;
	float d = length(g);
	if (in_by <= 0.0) {
		// The paving that is left: dust and shade on it, its joints full of earth.
		float out_by = d - r;
		if (out_by > 0.9) return vec4(0.0);
		float a = s.z < 0.12 ? 0.55 : 0.26;
		a *= floor((1.0 - out_by / 0.9) * 3.0 + 0.5) / 3.0;
		return vec4(0.10, 0.08, 0.065, a);
	}
	const vec2 UP = vec2(-0.03125, -0.03125);
	// The broken edge above this pixel: the stone's cut side, then earth.
	for (int i = 1; i <= 5; i++) {
		vec3 t = stone_at((g + UP * float(i)) * STONES + seed);
		float late_t = lattice(ivec2(floor(t.xy)) + ivec2(7, 3));
		if (r + 0.15 - length((t.xy - seed) / STONES) - late_t * 0.8 <= 0.0) {
			float lit = g.x > g.y ? 1.0 : 0.72;
			vec3 wall = i <= 1 ? vec3(0.47, 0.42, 0.36) : i <= 3 ? vec3(0.30, 0.26, 0.22) : vec3(0.14, 0.105, 0.085);
			return vec4(wall * lit, 1.0);
		}
	}
	float h = ground_h(g);
	// The step this pixel lies on, and the light on its slopes: brighter where the ground turns to the upper left.
	float level = floor(h);
	float f = h - level;
	float slope = h - ground_h(g + vec2(-0.16, -0.02));
	float tone = 0.93 - 0.040 * h - clamp(slope * 0.9, -0.16, 0.16);
	if (f < 0.07) tone += slope > 0.0 ? -0.20 : 0.16;
	// Dried out: plates of earth with open cracks between them, smaller ones in the big ones.
	vec3 big = stone_at(g * 1.1 + seed * 2.0 + 0.35 * vnoise(g * 2.0));
	vec3 small = stone_at(g * 3.1 - seed);
	tone += (lattice(ivec2(floor(big.xy)) + ivec2(3, 41)) - 0.5) * 0.10 + (lattice(ivec2(floor(small.xy)) + ivec2(13, 5)) - 0.5) * 0.09;
	if (big.z < 0.045) tone = 0.05;
	else if (big.z < 0.09) tone += 0.07;
	else if (small.z < 0.05 && vnoise(g * 0.8 - seed) > 0.45) tone -= 0.14;
	// Clods and stones left over: a lit side and a shade, two or three pixels wide.
	vec2 cell = floor(w / 9.0);
	vec2 at = floor(hash22c(cell + seed) * 6.0);
	vec2 c = w - cell * 9.0 - at;
	float kind = lattice(ivec2(cell) + ivec2(31, 17));
	float wide = kind > 0.9 ? 3.0 : 2.0;
	if (kind > 0.62 && c.x >= 0.0 && c.y >= 0.0 && c.y < 3.0) {
		if (c.y < 1.0 && c.x < wide) tone += 0.26;
		else if (c.y < 2.0 && c.x < wide) tone += c.x < 1.0 ? 0.10 : -0.06;
		else if (c.y >= 2.0 && c.x < wide + 1.0) tone -= 0.20;
	}
	tone = floor(clamp(tone, 0.0, 1.0) * 9.0) / 9.0;
	// (The dark ground the Veil leaves lies over it for a while: hence light earth.)
	vec3 col = mix(vec3(0.070, 0.056, 0.054), vec3(0.94, 0.75, 0.56), tone);
	// The last of the shadow in the deepest part.
	col = mix(col, DARK, step(4.3, h) * 0.08 + step(5.2, h) * 0.08);
	return vec4(col, 1.0);
}

void fragment() {
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * reach;
	vec4 c = bowl(g, floor(v_world));
	if (c.a <= 0.02 || on_water(g)) discard;  // the river has run back into its bed
	COLOR = c;
}

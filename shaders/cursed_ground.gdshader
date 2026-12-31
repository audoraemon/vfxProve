// The shade that creeps out of a cursed house's walls over the paving: darkest at their foot, its edge torn into tongues that stir slowly, thin
// dead roots ahead of it, and grains of ash lying on it. Hardly any colour: what it takes is light. On the ground plane, round the footprint.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// The footprint's half size, and the room round it (ground units).
uniform vec2 half_size = vec2(1.0);
uniform float room = 1.25;
uniform float grow = 1.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * (half_size + room);
	vec2 w = floor(v_world) + 0.5;
	vec2 q = abs(g) - half_size;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	float n = vnoise(g * 1.9 + seed + vec2(u_time * 0.10, 0.0)) * 0.62 + vnoise(g * 5.3 - seed - vec2(0.0, u_time * 0.13)) * 0.38;
	float reach = max(room * grow * (0.10 + 1.05 * n), 0.001);
	float grain = vnoise(w * 0.47);
	float v = clamp(1.0 - max(d, 0.0) / reach, 0.0, 1.0);
	v = floor(sqrt(v) * 5.0 + grain * 0.5 + 0.1) / 5.0;
	// Roots: the thin line where a slow field changes sign, thinning out from the wall.
	float line = abs(vnoise(g * 2.6 + seed * 1.7 + 9.0) - 0.5) / 0.05;
	float root = d < room * grow * 0.92 && line < 1.0 - max(d, 0.0) / room ? 0.62 : 0.0;
	float a = max(v * 0.66, root);
	if (a * fade <= 0.02) discard;
	vec3 col = mix(vec3(0.17, 0.14, 0.21), vec3(0.055, 0.04, 0.08), max(v, root));
	// Ash that has settled.
	vec2 cell = floor(w / 5.0);
	vec2 h = hash22c(cell + floor(seed));
	if (h.x > 0.72 && v > 0.15 && floor(w - cell * 5.0) == floor(h.yx * vec2(5.0, 4.99))) col = vec3(0.46, 0.43, 0.50) * (0.7 + 0.5 * h.y);
	COLOR = vec4(col, a * floor(fade * 5.0 + 0.5) / 5.0);
}

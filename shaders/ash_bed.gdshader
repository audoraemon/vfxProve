// The ash that settles on the street while Pale Reign holds it (AshBed): it is swept into small
// drifts, more of them in the middle of the circle and none at its rim; when the reign lifts they thin and are gone. On the ground plane, flat
// tones, whole art pixels, lit from the upper left.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/stones.gdshaderinc"

// Half the quad's side, and the reign's radius (ground units).
uniform float reach = 8.0;
uniform float r = 7.0;
// 0..1: how much has settled.
uniform float fallen = 1.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// How deep it lies at `g`: below 0 none. Long low drifts, all swept the same way by the same air, so the paving stays to be read between them.
float deep(vec2 g) {
	vec2 w = vec2(g.x * 0.8 + g.y * 0.6, g.y * 0.8 - g.x * 0.6);
	w.y += 0.22 * sin(w.x * 1.3 + seed);
	float drift = vnoise(w * vec2(0.55, 2.1) + seed) * 0.70 + vnoise(w * vec2(1.7, 5.3) - seed) * 0.30;
	float rim = (r - length(g)) / r;
	return drift - 0.98 + fallen * (0.34 + 0.10 * smoothstep(0.0, 0.7, rim)) - 0.9 * (1.0 - smoothstep(0.0, 0.16, rim));
}

void fragment() {
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * reach;
	float e = deep(g);
	if (e <= 0.0 || on_water(g)) discard;
	// The edge toward the light is white, the far edge lies in its own shade, and a few crumbs break the middle.
	float lit = deep(g + vec2(-0.05, 0.0)) <= 0.0 ? 1.0 : deep(g + vec2(0.05, 0.0)) <= 0.0 ? 0.0 : 0.62;
	float crumb = hash21(floor(vec2(g.x - g.y, g.x + g.y) * 16.0) + seed);
	if (lit == 0.62 && crumb > 0.90) lit = 0.35;
	vec3 col = lit > 0.9 ? vec3(0.960, 0.965, 0.950) : lit > 0.5 ? vec3(0.830, 0.840, 0.835) : lit > 0.2 ? vec3(0.660, 0.670, 0.680) : vec3(0.400, 0.410, 0.440);
	float a = lit == 0.0 ? 0.45 : e > 0.07 ? 0.80 : 0.55;
	if (e < 0.02 && crumb < 0.45) discard;
	COLOR = vec4(col, a);
}

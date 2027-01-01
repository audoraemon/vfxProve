// The shadow of what is about to fall along a line (Windfall): wide and faint at first, drawing in and darkening as it comes, the dust on the stones jumping at its
// edge. On the ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform vec2 middle = vec2(0.0);
uniform vec2 dir = vec2(1.0, 0.0);
// Ground units: the line, and how far from it one is hurt.
uniform float long_g = 3.6;
uniform float hurts = 0.7;
// 0..1: how near it is.
uniform float near = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(middle);
	vec2 g = vec2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0);
	float d = length(vec2(max(abs(dot(g, dir)) - long_g * 0.5 + 0.3, 0.0), dot(g, vec2(-dir.y, dir.x))));
	float n = vnoise(g * 3.4) * 0.6 + vnoise(g * 8.0 + 3.0) * 0.4;
	float edge = hurts * mix(1.55, 1.0, near) * (0.86 + 0.28 * n);
	vec4 col = vec4(0.0);
	if (d < edge) {
		float k = d / edge;
		float a = k < 0.45 + 0.2 * near ? 0.56 : (k < 0.80 ? 0.42 : 0.24);
		col = vec4(0.055, 0.045, 0.10, a * smoothstep(0.0, 0.7, near + 0.12));
	}
	if (near > 0.25 && abs(d - edge) < 0.10) {
		float jump = lattice(ivec2(int(s.x), int(s.y) + int(floor(u_time * 13.0)) * 7));
		if (jump > 0.86) col = vec4(0.84, 0.76, 0.60, 0.9);
	}
	if (col.a <= 0.012) discard;
	COLOR = col;
}

// Skylift: the paving gives way to open sky, with clouds that drift deep under the feet of those it takes (torn_ground.gdshaderinc has the hole itself). On the
// ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/torn_ground.gdshaderinc"

// The hole's middle in the world, px.
uniform vec2 middle = vec2(0.0);
uniform float bright = 1.0;
uniform float fade = 1.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float heap(vec2 q) {
	return vnoise(q) * 0.58 + vnoise(q * 2.3 + 4.0) * 0.27 + vnoise(q * 5.2 + 8.0) * 0.15;
}

vec3 sky(vec2 s) {
	vec3 hi = mix(vec3(0.50, 0.68, 0.84), vec3(0.085, 0.13, 0.27), night);
	vec3 lo = mix(vec3(0.25, 0.44, 0.68), vec3(0.03, 0.05, 0.13), night);
	float g = floor(clamp(0.72 - length(to_ground(s)) / radius * 0.55 - s.y * 0.0022 + 0.16 * vnoise(s * 0.05), 0.0, 0.99) * 6.0) / 5.0;
	vec3 c = mix(lo, hi, g);
	if (night > 0.5 && lattice(ivec2(floor(s)) + ivec2(3, 11)) > 0.992) {
		c = vec3(0.62, 0.70, 0.86);
	}
	// The far clouds, small and pale; then the near ones, heaped, lit from the upper left.
	for (int k = 0; k < 2; k++) {
		float near = float(k);
		vec2 p = s * vec2(1.0, 1.55) / mix(0.62, 1.0, near) - u_time * vec2(mix(4.0, 13.0, near), mix(1.5, 5.0, near)) + vec2(40.0, 91.0) * near;
		vec2 q = (p + (vec2(vnoise(p * 0.06), vnoise(p * 0.06 + 9.0)) - 0.5) * 16.0) * 0.024;
		float body = heap(q);
		float at = mix(0.60, 0.555, near);
		if (body > at) {
			float lit = 0.50 + (body - heap(q + vec2(-0.12, -0.16))) * 2.6 + (billow_light(vec2(p.x, -p.y) * 1.25) - 0.62) * 0.55;
			int v = int(clamp(lit, 0.0, 0.99) * 5.0);
			vec3 w = v == 0 ? vec3(0.43, 0.53, 0.71) : (v == 1 ? vec3(0.55, 0.64, 0.78) : (v == 2 ? vec3(0.68, 0.74, 0.82) : (v == 3 ? vec3(0.79, 0.81, 0.83) : vec3(0.88, 0.87, 0.83))));
			w = mix(w, w * vec3(0.52, 0.60, 0.80), night);
			c = mix(c, mix(w, hi, near > 0.5 ? 0.0 : 0.45), body > at + 0.035 ? 1.0 : 0.55);
		}
	}
	return c;
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(middle);
	if (length(to_ground(s)) > radius + 1.3) discard;
	bool deep;
	float fall;
	vec4 col = torn(s, deep, fall);
	if (deep) {
		col = vec4(sky(s) * bright, 1.0);
	}
	col.a *= fade;
	if (col.a <= 0.012) discard;
	COLOR = col;
}

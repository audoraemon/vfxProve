// The dragon's breath: burning gas from the mouth (UV.x = 0) to where it strikes the ground (UV.x = 1). White-hot at the lips, it swells and rolls
// up in billows lit from above and from within, cools at its skin and drags sooty smoke along its far half. Whole art pixels whatever way it points.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform float length_px = 200.0;
uniform float width_px = 48.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// The gas's lumps at `p` (px along and across), rushing on; they grow as it goes.
float lumps(vec2 p, float x) {
	float run = u_time * 230.0;
	float s = mix(1.6, 0.75, x);
	return vnoise(vec2((p.x - run) * 0.040 * s + seed, p.y * 0.070 * s)) * 0.62 + vnoise(vec2((p.x - run * 1.15) * 0.095 * s, p.y * 0.16 * s + seed)) * 0.38;
}

void fragment() {
	vec2 uv = ART_UV(UV, v_world);
	float x = uv.x;
	if (x < 0.0 || x > 1.0) discard;
	vec2 p = vec2(x * length_px, (uv.y - 0.5) * width_px);
	float n = lumps(p, x);
	float up = lumps(p + vec2(-2.0, -3.5), x);  // toward the light
	float wide = mix(0.13, 0.86, pow(x, 0.72)) * (0.72 + 0.56 * n);
	float off = abs((uv.y - 0.5) * 2.0 + (vnoise(vec2(x * 3.0 - u_time * 3.0, seed)) - 0.5) * 0.22 * x) / wide;
	if (off > 1.0) discard;
	float v = (1.0 - pow(off, 1.3)) * (1.10 - 0.62 * x) + (n - 0.5) * (0.45 + 0.95 * x) + (n - up) * 2.2 * x;
	v *= smoothstep(-0.02, 0.03, x) * fade + 0.0;
	if (v < 0.14) {
		// Soot at the skin of the far half.
		float soot = smoothstep(0.35, 0.8, x) * step(0.40, n) * fade;
		if (soot < 0.3 || v < -0.25) discard;
		COLOR = vec4(vec3(0.17, 0.125, 0.115) * (0.8 + 0.9 * clamp((n - up) * 3.0 + 0.4, 0.0, 1.0)), 0.92);
	} else {
		COLOR = vec4(fire_tone(v), 1.0);
	}
}

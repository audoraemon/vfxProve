// Daylight let down through the clouds: a leaning column of hazy light with dust turning in it, in a few hard tones, never white. The quad stands on its lower
// edge, `size_px` art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform vec2 size_px = vec2(170.0, 520.0);
uniform float power = 1.0;
uniform vec3 tint = vec3(0.98, 0.88, 0.62);
varying vec2 v_world;
varying vec2 v_foot;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 l = floor(v_world) + 0.5 - floor(v_foot);
	float y = -l.y;
	float x = l.x / (size_px.x * 0.5 * (1.0 - 0.25 * y / size_px.y));
	// Its foot is a round patch on the ground.
	float foot = y + size_px.x * 0.20 * sqrt(max(1.0 - x * x, 0.0));
	if (abs(x) >= 1.0 || foot < 0.0) discard;
	float band = vnoise(vec2(l.x * 0.055 + 3.0, u_time * 0.35)) * 0.6 + vnoise(vec2(l.x * 0.16, 9.0 + u_time * 0.5)) * 0.4;
	float haze = vnoise(vec2(l.x * 0.03, y * 0.016 + u_time * 0.5));
	float level = (1.0 - x * x) * (0.45 + 0.90 * band) * (0.70 + 0.5 * haze) * (1.0 - smoothstep(size_px.y * 0.6, size_px.y, y)) * power;
	float a = floor(level * 5.0 + 0.3) / 5.0 * 0.62;
	float mote = lattice(ivec2(int(l.x), int(floor(y + u_time * 26.0))));
	if (mote > 0.996 && level > 0.2) a = 0.8;
	if (a <= 0.012) discard;
	COLOR = vec4(tint, min(a, 0.80));
}

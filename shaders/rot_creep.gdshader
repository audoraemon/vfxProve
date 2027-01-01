// The rot of Blight on the walls of the building it took (RotCreep): black mould that has come up out of the ground, in blots that run together at
// the foot and stand alone higher up, with wet runs under them. A stain: it takes light from what is under it, so timber, windows and a lit lantern
// stay to be seen through it. It grows in once and then stays. Flat tones, whole art pixels.
shader_type canvas_item;
render_mode blend_mul, unshaded;
#include "res://shaders/common.gdshaderinc"

// The building's front corner in the world's pixels, and its footprint's size (ground units).
uniform vec2 origin = vec2(0.0);
uniform vec2 span = vec2(2.0);
uniform float high = 34.0;
// 0..1: how far it has grown.
uniform float grown = 1.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float mould(vec2 w) {
	return vnoise(w * vec2(0.085, 0.11) + seed) * 0.55 + vnoise(w * vec2(0.21, 0.25) - seed) * 0.30 + vnoise(w * 0.55 + seed * 2.0) * 0.15;
}

void fragment() {
	vec2 p = floor(v_world) + 0.5 - origin;
	float back = abs(p.x) / 32.0;
	float end = p.x < 0.0 ? span.x : span.y;
	float up = -abs(p.x) * 0.5 - p.y;  // px above the foot
	if (back > end || up < -2.0 || up > high) discard;
	vec2 w = vec2(p.x, up);
	float need = 0.34 + 0.34 * pow(max(up, 0.0) / high, 0.8) + (1.0 - grown) * 0.75;
	float v = mould(w) - need;
	// A wet run under each blot.
	float col = floor(p.x);
	float run = 0.0;
	if (v <= 0.0 && hash21(vec2(col, seed)) > 0.72) {
		float l = 3.0 + 7.0 * hash21(vec2(col, seed + 5.0));
		if (mould(w + vec2(0.0, l)) > need + 0.05 + 0.42 * l / high) run = 1.0;
	}
	vec3 left = vec3(1.0);
	if (run > 0.0) left = vec3(0.56, 0.62, 0.46);
	if (v > 0.0) left = vec3(0.60, 0.68, 0.46);
	if (v > 0.035) left = vec3(0.38, 0.45, 0.30);
	if (v > 0.100) left = vec3(0.19, 0.24, 0.16);
	// Its bloom: pale points on the upper left of a blot.
	if (v > 0.02 && mould(w + vec2(-2.0, 2.0)) < mould(w) - 0.02 && hash21(w + seed) > 0.94) left = vec3(0.92, 1.0, 0.66);
	if (left.x >= 1.0) discard;
	COLOR = vec4(left, 1.0);
}

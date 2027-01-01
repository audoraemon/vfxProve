// The rot of Blight on the walls of the building it took (RotCreep): black mould that has come up out of the ground, in blots that run together at
// the foot and stand alone higher up, with wet runs under them. It grows in once and then stays. Flat tones, whole art pixels.
shader_type canvas_item;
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
	vec3 c = vec3(0.085, 0.100, 0.070);
	float a = 0.0;
	if (v > 0.0) { a = 0.40; c = vec3(0.120, 0.135, 0.085); }
	if (v > 0.035) { a = 0.66; c = vec3(0.085, 0.098, 0.066); }
	if (v > 0.100) { a = 0.86; c = vec3(0.048, 0.056, 0.043); }
	// Its bloom: pale points on the upper left of a blot.
	if (v > 0.02 && mould(w + vec2(-2.0, 2.0)) < mould(w) - 0.02 && hash21(w + seed) > 0.94) { a = 0.9; c = vec3(0.300, 0.320, 0.205); }
	if (run > 0.0) a = 0.42;
	if (a <= 0.0) discard;
	COLOR = vec4(c, a);
}

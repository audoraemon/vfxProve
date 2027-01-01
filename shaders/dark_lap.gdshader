// The Dark climbing the walls of a house it has reached (DarkLap): along the foot of the two walls that are seen, torn tongues of shadow, thick at
// the ground and thin at their tips, that stir slowly. Each part of the wall is climbed only once the circle has come that far. Flat tones, whole
// art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// The house's front corner: in the world's pixels, and from the circle's middle in ground units; the footprint's size.
uniform vec2 origin = vec2(0.0);
uniform vec2 foot = vec2(0.0);
uniform vec2 span = vec2(2.0);
uniform float high = 26.0;
uniform float r = 0.0;
uniform float amount = 1.0;
uniform float seed = 0.0;
uniform vec3 ink = vec3(0.030, 0.027, 0.045);
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(v_world) + 0.5 - origin;
	// The foot of the wall under this pixel: along the left wall (x < 0) or the right one, in ground units back from the corner.
	float back = abs(p.x) / 32.0;
	vec2 g = foot - (p.x < 0.0 ? vec2(back, 0.0) : vec2(0.0, back));
	float end = p.x < 0.0 ? span.x : span.y;
	float up = -abs(p.x) * 0.5 - p.y;  // px above the foot
	if (back > end + 0.06 || up < -4.0) discard;
	float come = clamp((r + 0.3 - length(g)) / 2.2, 0.0, 1.0);
	float t = TIME;
	float n = vnoise(vec2(p.x * 0.055 + seed, t * 0.20)) * 0.62 + vnoise(vec2(p.x * 0.13 - seed, t * 0.32 - up * 0.03)) * 0.38;
	float rag = vnoise(vec2(p.x * 0.20 + seed, up * 0.17 - t * 0.9)) - 0.5;
	float top = high * come * (0.10 + 0.95 * smoothstep(0.15, 0.85, n)) + rag * 9.0 * come;
	float v = (top - max(up, 0.0)) / high;
	float a = v <= 0.0 ? 0.0 : v < 0.06 ? 0.30 : v < 0.16 ? 0.52 : v < 0.32 ? 0.70 : 0.84;
	a *= floor(amount * 5.0 + 0.5) / 5.0;
	if (a <= 0.0) discard;
	COLOR = vec4(ink, a);
}

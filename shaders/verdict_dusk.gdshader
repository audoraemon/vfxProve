// The light going out of a condemned district (the Sealed Verdict): the dark comes in from its edge in torn steps, deepest there, and leaves the
// middle for last. Whole art pixels, four hard tones, over the town.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform vec2 from = vec2(0.0);
uniform vec2 half_axes = vec2(450.0, 225.0);
uniform float k = 0.0;
uniform float deepest = 0.46;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = floor(v_world);
	vec2 q = (px + 0.5 - from) / half_axes;
	float r = length(q);
	if (r > 1.0) discard;
	float torn = (vnoise(px * 0.035 + vec2(u_time * 0.10, 0.0)) - 0.5) * 0.30 + (vnoise(px * 0.13 - vec2(0.0, u_time * 0.16)) - 0.5) * 0.12;
	float v = k * 1.75 - (1.0 - r) * 0.85 + torn * (1.0 - smoothstep(0.93, 1.0, r));
	float a = floor(clamp(v, 0.0, 1.0) * 4.0 + 0.25) / 4.0 * deepest;
	if (a <= 0.01) discard;
	COLOR = vec4(0.050, 0.030, 0.085, a);
}

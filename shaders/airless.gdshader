// A round of ground with no air over it (Breathing Is Prohibited). Inside, the colour goes out of things; at its edge the air stands against
// nothing and shivers: what lies behind it is seen bent, and thin streaks of air are drawn over the lip and curl back. Reads the screen, so
// it belongs in the distort layer.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float amount = 0.0;
// The half width and half height of the round, in px.
uniform vec2 half_axes = vec2(113.0, 57.0);
uniform vec2 from = vec2(0.0);
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = floor(v_world) + 0.5 - from;
	vec2 p = px / half_axes;
	float r = length(p);
	if (amount <= 0.0 || r > 1.12) discard;
	float turn = atan(p.y, p.x);
	// The edge is never still, but it stays within 2 px of the true one.
	float wob = (vnoise(vec2(turn * 9.0, u_time * 1.4)) - 0.5) * 0.045;
	float e = r + wob;
	float lip = 1.0 - smoothstep(0.0, 0.10, abs(e - 1.0));
	vec2 off = vec2(0.0);
	if (lip > 0.0) {
		vec2 n = vec2(vnoise(px * 0.16 + vec2(0.0, u_time * 3.2)), vnoise(px * 0.16 + vec2(7.3, u_time * 2.6))) - 0.5;
		off = round(n * 7.0 * lip * amount);
	}
	vec2 px_uv = vec2(dFdx(SCREEN_UV.x) / max(abs(dFdx(v_world.x)), 1e-5), dFdy(SCREEN_UV.y) / max(abs(dFdy(v_world.y)), 1e-5));
	vec3 col = textureLod(screen_tex, SCREEN_UV + off * px_uv, 0.0).rgb;
	if (e < 1.0) {
		float l = dot(col, vec3(0.299, 0.587, 0.114));
		// More of it further in, in torn steps.
		float k = floor(clamp((1.0 - e) * 3.4 + 0.42 + (vnoise(px * 0.11) - 0.5) * 0.35, 0.0, 1.0) * 4.0 + 0.5) / 4.0 * 0.70 * amount;
		// Light needs no air: what burns in there keeps its colour.
		k *= 1.0 - 0.85 * smoothstep(0.38, 0.55, col.r - col.b) * smoothstep(0.55, 0.75, col.r);
		col = mix(col, l * vec3(0.90, 0.95, 1.04), k);
		// Nothing carries the light about in there: the shadows are deeper.
		col *= 1.0 - 0.16 * k * (1.0 - l);
	}
	// Air drawn over the lip.
	float run = vnoise(vec2(turn * 26.0 + sin(r * 21.0 + turn * 3.0) * 1.2, r * 9.0 + u_time * 1.9));
	float s = (run - 0.70) * 5.0 * lip * amount;
	if (s > 0.30) {
		col = mix(col, vec3(0.93, 0.96, 1.0), s > 0.62 ? 0.62 : 0.34);
	}
	COLOR = vec4(col, 1.0);
}

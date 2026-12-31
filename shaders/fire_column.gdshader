// A standing column of fire (Hellmouth Spark): it swells out of its foot, rolls upward in tongues, tears at its head and cools to soot-red at its skin. The quad
// stands on its lower edge, `size_px` art pixels; it burns in fire_tone and is never plain white.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform vec2 size_px = vec2(150.0, 300.0);
uniform float power = 1.0;
uniform float grow = 1.0;
varying vec2 v_world;
varying vec2 v_foot;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_foot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 l = floor(v_world) + 0.5 - floor(v_foot);
	float y = -l.y;
	float tall = size_px.y * grow * (0.80 + 0.20 * vnoise(vec2(u_time * 3.0, 1.0)));
	float k = y / max(tall, 1.0);
	float t = u_time;
	float sway = (vnoise(vec2(y * 0.011 - t * 1.7, 3.0)) - 0.5) * 44.0 * smoothstep(0.05, 0.9, k);
	float wide = size_px.x * 0.5 * (0.62 - 0.30 * smoothstep(0.0, 0.30, k) + 0.20 * smoothstep(0.35, 1.0, k)) * (0.75 + 0.25 * power) * mix(0.45, 1.0, grow);
	float x = (l.x - sway) / wide;
	x += (vnoise(vec2(y * 0.036 - t * 4.6, 7.0 + sign(x) * 3.0)) - 0.5) * 0.75;
	vec2 q = vec2((l.x - sway) * 0.085, y * 0.026 - t * 3.6);
	q.x += (vnoise(q * 0.9 + 5.0) - 0.5) * 1.3;
	float n = vnoise(q) * 0.55 + vnoise(q * vec2(2.3, 2.6) + vec2(0.0, -t * 2.0)) * 0.45;
	float v = 0.93 - 1.05 * abs(x * x * x) + (n - 0.5) * 1.05 - 0.95 * pow(max(k, 0.0), 1.7);
	v *= 0.82 + 0.18 * power;
	// Its foot stands on a round mouth, not on a line.
	float foot = size_px.x * 0.36;
	float e = clamp(l.x / foot, -1.0, 1.0);
	v -= 1.4 * (1.0 - smoothstep(-2.0, 7.0, y + 17.0 * sqrt(1.0 - e * e) - 6.0 * n));
	if (v < 0.17 || abs(l.x) > foot && y < 6.0) discard;
	COLOR = vec4(fire_tone(clamp(v * 0.80, 0.0, 0.86)), v < 0.24 ? 0.72 : 0.97);
}

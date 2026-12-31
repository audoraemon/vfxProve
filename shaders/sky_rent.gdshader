// Windfall: a rent torn in the air high over the street. Clouds heap round its edge and turn with it; through it another sky is seen (open_sky.gdshaderinc). Quad
// round its middle, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/open_sky.gdshaderinc"

// Half its size when open, px; how far open now.
uniform vec2 half_px = vec2(96.0, 42.0);
uniform float open = 0.0;
uniform float night = 0.0;
varying vec2 v_world;
varying vec2 v_mid;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_mid = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(v_mid);
	vec4 col = vec4(0.0);
	if (open > 0.02) {
		vec2 e = s / half_px;
		float r = length(e);
		float turn = u_time * 0.55 + 0.9 * r;
		vec2 way = e / max(r, 0.001);
		vec2 round_at = vec2(way.x * cos(turn) + way.y * sin(turn), way.y * cos(turn) - way.x * sin(turn));
		float torn = vnoise(round_at * 2.6 + 7.0) * 0.6 + vnoise(round_at * 6.0 + vec2(3.0, u_time * 0.4)) * 0.4;
		float lip = open * (0.80 + 0.36 * torn);
		// The cloud about it: heaped at the lip, drawn out to shreds.
		vec2 q = round_at * (r * 62.0);
		float heap = vnoise(q * 0.055) * 0.55 + vnoise(q * 0.13 + 4.0) * 0.30 + vnoise(q * 0.31) * 0.15;
		float out_by = (r - lip) / 0.62;
		if (r < lip) {
			// By day a night sky shows, by night a pale one: it is not this one.
			vec3 c = open_sky(s * 1.3 + vec2(0.0, 30.0), r / max(lip, 0.01), u_time * 1.6, 1.0 - night);
			c *= mix(1.0, 1.45, night);  // (the night's dark comes over it after this)
			// The cloud's own shade on its inner edge, deepest under the upper lip.
			float under = (lip - r) * half_px.y / max(0.35 - way.y, 0.3);
			if (under < 3.0) c = mix(vec3(0.33, 0.36, 0.47), vec3(0.13, 0.17, 0.30), night);
			else if (under < 7.0) c *= 0.62;
			col = vec4(c, 1.0);
		} else if (heap + 0.30 * open > 0.34 + 0.62 * out_by) {
			float lit = billow_light(vec2(q.x, -q.y) * 0.9) + dot(way, vec2(-0.5, -0.8)) * 0.16 - 0.16;
			int v = int(clamp(lit, 0.0, 0.99) * 5.0);
			vec3 c = v == 0 ? vec3(0.42, 0.46, 0.56) : (v == 1 ? vec3(0.54, 0.58, 0.66) : (v == 2 ? vec3(0.67, 0.70, 0.74) : (v == 3 ? vec3(0.78, 0.79, 0.79) : vec3(0.88, 0.87, 0.83))));
			c = mix(c, c * vec3(0.80, 0.86, 1.0), night);
			float solid = heap + 0.30 * open - 0.34 - 0.62 * out_by;
			col = vec4(c, solid > 0.12 ? 0.96 : (solid > 0.05 ? 0.66 : 0.34));
		}
	}
	if (col.a <= 0.012) discard;
	COLOR = col;
}

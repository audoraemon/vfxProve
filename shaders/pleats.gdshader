// The ground drawn together like cloth (Erasing Distance): pleats run across a line from both sides to a tear down its middle, the light of the
// tear on their feet; the whole of it draws in to one end as the distance is taken out, springs back, and leaves a seam that has closed. The
// ground itself shows through: only its light and shade are drawn. On the ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// The end it draws in to (world px); which way the line runs (ground units, length 1); its length and how far the pleats reach to each side.
uniform vec2 from = vec2(0.0);
uniform vec2 way = vec2(1.0, 0.0);
uniform float len = 5.0;
uniform float wide = 1.4;
// How far the tear has run (0 to 1), how far the distance is gone (0 to 1), how much of the pleats is left (1 whole, 0 flat).
uniform float run = 1.0;
uniform float shut = 0.0;
uniform float pleat = 1.0;
// The tear: 1 open, 0 closed to a seam; the light in it; what is left of the seam.
uniform float open = 1.0;
uniform float heat = 1.0;
uniform float fade = 1.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 law_tone(float v) {
	int i = int(clamp(v, 0.0, 0.999) * 6.0);
	if (i == 0) return vec3(0.31, 0.165, 0.055);
	if (i == 1) return vec3(0.56, 0.30, 0.07);
	if (i == 2) return vec3(0.82, 0.50, 0.12);
	if (i == 3) return vec3(0.97, 0.66, 0.18);
	if (i == 4) return vec3(1.00, 0.83, 0.40);
	return vec3(1.00, 0.96, 0.78);
}

void fragment() {
	vec2 px = floor(v_world);
	vec2 s = px + 0.5 - from;
	vec2 g = vec2(s.x / 32.0 + s.y / 16.0, s.y / 16.0 - s.x / 32.0) * 0.5;
	float along = dot(g, way);
	float across = dot(g, vec2(-way.y, way.x));
	float left = max(1.0 - shut, 0.05);
	float now_len = len * run * left;
	float side = abs(across);
	if (along < -0.25 || along > now_len + 0.25 || side > wide * 1.1) discard;
	// Where this piece of ground lay before it was drawn in.
	float was = along / left;
	vec4 c = vec4(0.0);

	// The pleats: each leans back to the end it is drawn to, steeper as they are pushed together.
	float reach = wide * (0.72 + 0.28 * run) * (0.80 + 0.40 * vnoise(vec2(was * 3.1, across > 0.0 ? 3.0 : 11.0)));
	float body = clamp(1.0 - side / reach, 0.0, 1.0) * smoothstep(-0.25, 0.10, along) * smoothstep(0.25, -0.10, along - now_len);
	float amp = pleat * min(body * 2.2, 1.0) * (0.55 + 0.45 * shut);
	if (amp > 0.05) {
		float turn = was * 2.6 + side * 0.9 + (vnoise(vec2(was * 1.7, across * 2.3)) - 0.5) * 0.8;
		float k = fract(turn);
		vec2 dir = vec2((way.x - way.y) * 2.0, way.x + way.y);
		bool toward = dot(dir, vec2(-0.75, -0.66)) > 0.0;
		float slope = k < 0.52 ? 1.0 : (k < 0.62 ? 0.0 : -1.0);
		if (toward) slope = -slope;
		float edge = k < 0.52 ? k / 0.52 : (1.0 - k) / 0.38;
		if (k > 0.94 || k < 0.05) {
			c = vec4(0.09, 0.06, 0.05, 0.72 * amp);  // the fold's bottom
		} else if (slope > 0.0) {
			c = vec4(1.0, 0.95, 0.82, (0.16 + 0.30 * edge) * amp);
		} else if (slope < 0.0) {
			c = vec4(0.10, 0.07, 0.08, (0.62 - 0.26 * edge) * amp);
		}
		c.a = floor(c.a * 9.0 + 0.5) / 9.0;
	}

	// The tear down the middle, jagged, wider where it has been open longest.
	float jag = (vnoise(vec2(was * 6.3, 2.0)) - 0.5) * 0.20 + (hash21(vec2(floor(was * 9.0), 5.0)) - 0.5) * 0.09;
	float off = across - jag * mix(0.7, 1.0, open);
	float ends = smoothstep(-0.10, 0.25, along) * smoothstep(-0.05, 0.45, now_len - along);
	float half_w = mix(0.034, 0.085 + 0.10 * shut + 0.05 * vnoise(vec2(was * 4.0, 9.0)), open) * ends;
	float d = half_w - abs(off);
	if (d > 0.0) {
		float up = off * (way.x - way.y) < 0.0 ? 1.0 : 0.0;
		bool wall = d < 0.030 && up > 0.5;
		float breath = 0.90 + 0.20 * vnoise(px * 0.07 + vec2(u_time * 0.5, 0.0));
		float v = (0.42 + 4.2 * d) * breath * heat;
		c = (wall || heat < 0.06) ? vec4(0.15, 0.11, 0.09, 0.95) : vec4(law_tone(v), 1.0);
		c.a *= fade;
	} else if (d > -0.13 * heat && ends > 0.4) {
		// Its light on the ground beside it, and the edges it has turned up.
		float glow = floor((1.0 + d / (0.13 * max(heat, 0.05))) * 3.0 + 0.4) / 3.0;
		vec3 warm = vec3(1.0, 0.68, 0.22);
		float a = 0.42 * glow * heat;
		c = vec4(mix(c.rgb, warm, a / max(a + c.a * (1.0 - a), 0.001)), max(c.a, a));
	} else if (open < 0.5 && ends > 0.6 && abs(off) < 0.16 && hash21(floor(vec2(was * 10.0, across * 14.0))) > 0.76) {
		c = vec4(hash21(px) > 0.5 ? vec3(0.80, 0.75, 0.66) : vec3(0.36, 0.32, 0.28), 0.75 * fade);  // broken stone along the seam
	}
	if (c.a <= 0.02) discard;
	COLOR = c;
}

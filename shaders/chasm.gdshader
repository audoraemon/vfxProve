// A gash torn through the paving and the earth under it (Earthshatter's Fissure). Seen from the game's camera: the paving's broken edge, the
// earth and the rock under it down the far wall, darker with depth, and far below the melt, which lights the walls from beneath while it is hot.
// The near lip hides its own wall. All of it on whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// The run: its start (px on the screen), its direction on the ground and how far it has opened (ground units).
uniform vec2 from = vec2(0.0);
uniform vec2 dir = vec2(1.0, 0.0);
uniform float reach = 0.0;
uniform float run = 10.0;
// Along the run, `seg` units apart: how far the middle lies off the line, and half the width.
uniform sampler2D spine : filter_linear, repeat_disable;
uniform float seg = 0.45;
uniform float knots = 10.0;
uniform float heat = 1.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 fire(float v) {
	int i = int(clamp(v, 0.0, 0.999) * 7.0);
	if (i == 0) return vec3(0.050, 0.030, 0.040);
	if (i == 1) return vec3(0.22, 0.055, 0.03);
	if (i == 2) return vec3(0.50, 0.12, 0.03);
	if (i == 3) return vec3(0.80, 0.27, 0.05);
	if (i == 4) return vec3(0.97, 0.50, 0.11);
	if (i == 5) return vec3(1.00, 0.74, 0.30);
	return vec3(1.00, 0.93, 0.68);
}

// How far inside the gash the screen point `s` lies, in ground units across the run: below 0 outside.
float depth_in(vec2 s) {
	vec2 g = vec2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0);
	float along = dot(g, dir);
	float off = dot(g, vec2(-dir.y, dir.x));
	vec2 k = texture(spine, vec2((along / seg + 0.5) / knots, 0.5)).rg;
	float lip = off > k.x ? 1.0 : 3.0;
	float w = k.y * clamp(min((reach - along) / 1.1, (along + 0.25) / 0.5), 0.0, 1.0);
	w += ((vnoise(vec2(along * 2.3 + seed, lip)) - 0.5) * 0.42 + (vnoise(vec2(along * 7.0, lip + seed)) - 0.5) * 0.20) * step(0.02, w);
	return w - abs(off - k.x) - max(max(along - reach, -along - 0.25), 0.0);
}

void fragment() {
	vec2 px = floor(v_world);
	vec2 s = px + 0.5 - from;
	float d = depth_in(s);
	vec3 col;
	float a = 1.0;
	if (d > 0.0) {
		float deep = 25.0 + floor(7.0 * vnoise(vec2(px.x * 0.11, seed)));  // px of wall before the bottom
		float fall = deep + 1.0;
		for (int i = 1; i <= 32; i++) {
			if (float(i) > deep) break;
			if (depth_in(s - vec2(0.0, float(i))) <= 0.0) {
				fall = float(i);
				break;
			}
		}
		// The melt, far down: it runs along the gash under a crust, dark at the walls' foot.
		vec2 q = vec2(s.x + s.y * 0.6, s.y * 1.9 - s.x * 0.35);
		float flow = vnoise(q * 0.055 + vec2(u_time * 0.16, seed)) * 0.6 + vnoise(q * 0.15 - vec2(u_time * 0.24, 0.0)) * 0.4;
		float melt = smoothstep(0.30, 0.78, flow) * (0.55 + 0.45 * clamp(d * 2.2, 0.0, 1.0)) + 0.10;
		if (fall > deep) {
			col = fire(melt * (0.10 + 0.95 * heat));
		} else {
			// Down the far wall: the paving stones' cut edge, the earth, then rock in beds, each facet turned its own way.
			float x = px.x + floor(3.0 * vnoise(vec2(fall * 0.3, seed + 5.0)));
			float facet = hash21(vec2(floor(x / 6.0), floor(fall / 9.0) + seed)) * 0.6 + vnoise(vec2(x * 0.24, fall * 0.12)) * 0.4;
			float bed = vnoise(vec2(px.x * 0.05, fall * 0.55 + seed));
			float k = fall / deep;
			if (fall <= 3.0) {
				col = fall <= 1.0 ? vec3(0.60, 0.55, 0.48) : vec3(0.37, 0.33, 0.30);
				if (mod(px.x + floor(seed), 11.0) < 1.0) col *= 0.55;
			} else if (fall <= 9.0) {
				col = mix(vec3(0.30, 0.215, 0.15), vec3(0.22, 0.155, 0.115), step(0.5, facet));
			} else {
				col = bed > 0.55 ? vec3(0.235, 0.205, 0.20) : vec3(0.165, 0.14, 0.145);
				col *= 0.78 + 0.5 * floor(facet * 3.0) / 2.0;
			}
			col *= 1.0 - 0.72 * k * k;
			// Lit from beneath by the melt.
			float under = floor(clamp((k - 0.30) * 1.5, 0.0, 1.0) * (0.45 + 0.75 * facet) * 6.0) / 6.0;
			col += vec3(0.82, 0.26, 0.05) * under * heat * (0.8 + 0.2 * sin(u_time * 2.2 + px.x * 0.05));
		}
		// The near lip's edge catches the light.
		if (depth_in(s + vec2(0.0, 1.0)) <= 0.0) col = mix(vec3(0.10, 0.085, 0.08), vec3(0.62, 0.24, 0.07), heat * 0.6);
	} else {
		// The paving round it: slabs broken loose, a lit edge along both lips, and the glow of the deep on them.
		float out_px = -d * 24.0;
		if (out_px > 30.0) discard;
		float edge = cell_edge(s * vec2(0.055, 0.11) + seed, 0.0);
		bool crack = edge < 0.05 && out_px < 9.0 + 13.0 * vnoise(s * 0.05 + seed);
		float glow = floor(exp(-out_px * 0.11) * heat * 6.0 + 0.3) / 6.0;
		if (out_px < 1.3) {
			col = vec3(0.70, 0.64, 0.56) + vec3(0.25, 0.08, 0.0) * heat;
			a = 0.9;
		} else if (crack) {
			col = vec3(0.10, 0.075, 0.07) + vec3(0.5, 0.15, 0.02) * glow;
			a = 0.75;
		} else {
			col = vec3(1.0, 0.45, 0.12);
			a = glow * 0.45;
		}
	}
	if (a <= 0.01) discard;
	COLOR = vec4(col, a);
}

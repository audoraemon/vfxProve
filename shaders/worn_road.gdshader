// All Roads Lead Here: streets trodden to earth by feet and wheels that all went one way, toward the click. A strip (UV.x ground units left to the spot, UV.y -1..1
// across; COLOR.r when it has worn this far, COLOR.g half its width, COLOR.b its own seed) or, with `hub` above 0, the round place they meet at. On the ground
// plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform float grown = 0.0;
uniform float fade = 1.0;
uniform float night = 0.0;
uniform float hub = 0.0;
varying vec2 v_world;
varying vec4 v_say;

const float SPEED = 2.4;
const float GAP = 3.2;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_say = COLOR;
}

vec3 earth(float n) {
	return n > 0.62 ? vec3(0.60, 0.49, 0.34) : (n > 0.40 ? vec3(0.49, 0.39, 0.27) : vec3(0.38, 0.29, 0.20));
}

void fragment() {
	vec2 uv = ART_UV(UV, v_world);
	vec4 col = vec4(0.0);
	vec2 px = floor(v_world);
	float grit = lattice(ivec2(px));
	if (hub > 0.0) {
		vec2 g = (uv - 0.5) * hub * 2.6;
		float r = length(g);
		float a = atan(g.y, g.x);
		float edge = hub * (0.86 + 0.34 * vnoise(g / max(r, 0.01) * 2.3 + 4.0));
		if (r < edge) {
			// Scuffed toward the middle, thinning out to the paving.
			float n = vnoise(g * 6.0) * 0.5 + vnoise(vec2(a * 9.0, r * 2.2)) * 0.5;
			float thin = r / edge;
			if (thin + 0.5 * n < 1.22) {
				col = vec4(earth(n + 0.10 * (grit - 0.5)), thin > 0.72 ? 0.42 : 0.62);
				float blown = vnoise(vec2(a * 3.0, r * 1.6 + u_time * 1.5));
				if (blown > 0.70) col = vec4(0.74, 0.66, 0.52, 0.55);
				float lit = floor((1.0 - thin) * 4.0) / 4.0;
				col.rgb += vec3(0.20, 0.12, 0.03) * lit * mix(1.0, 3.0, night);
			}
		}
		col.a *= smoothstep(0.55, 1.0, grown);
	} else {
		float left = uv.x;
		float seed = v_say.b * 64.0;
		float wide = v_say.g;
		float v = uv.y * wide;
		float e = wide * (0.70 + 0.55 * (vnoise(vec2(left * 2.6, seed + 5.0 * step(0.0, v))) - 0.25));
		if (grown >= v_say.r && abs(v) < e) {
			float n = vnoise(vec2(left * 6.0, v * 11.0 + seed)) * 0.65 + vnoise(px * 0.23) * 0.35;
			float k = abs(v) / e;
			if (k < 0.72 || n > 0.48) col = vec4(earth(n + 0.12 * (grit - 0.5)), k > 0.72 ? 0.50 : 0.80);
			// Two wheel ruts: dark, their lower lip lit, and deep in them a warm light that runs the way the road leads.
			float bend = 0.03 * sin(left * 2.3 + seed);
			float rut = abs(v + bend) - 0.145;
			float run = fract((left + u_time * SPEED) / GAP + v_say.b * 7.0);
			float glow = floor(clamp(1.0 - run / 0.62, 0.0, 1.0) * (0.72 + 0.5 * n) * 5.0 + 0.4) / 5.0;
			vec3 warm = (glow > 0.8 ? vec3(1.0, 0.84, 0.48) : vec3(0.92, 0.60, 0.22)) * mix(1.0, 1.55, night);
			if (abs(rut) < 0.036) {
				col = vec4(mix(n > 0.5 ? vec3(0.27, 0.20, 0.14) : vec3(0.21, 0.155, 0.11), warm, glow), 0.90);
			} else if (rut * sign(v + bend) > 0.0 && abs(rut) < 0.072) {
				col = vec4(mix(vec3(0.70, 0.59, 0.42), warm, glow), mix(0.75, 0.95, glow));
			} else if (abs(rut) < 0.13 && glow > 0.3 && col.a > 0.0) {
				// What it throws on the earth beside it.
				col.rgb = mix(col.rgb, warm, 0.42 * glow);
			}
			// Dust on its way there.
			float blown = vnoise(vec2(left * 1.3 + u_time * 2.0, v * 5.0 + seed));
			if (blown > 0.72) col = vec4(0.76, 0.68, 0.54, blown > 0.80 ? 0.62 : 0.42);
		}
	}
	col.rgb *= mix(vec3(1.0), vec3(0.80, 0.80, 0.90), night);
	col.a *= fade;
	if (col.a <= 0.012) discard;
	COLOR = col;
}

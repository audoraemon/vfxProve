// Heaven's Door on the ground: the light of its doorway on the paving, in the doorway's own shape, with dust drawn in through it; the slabs it broke when it
// came down (torn_ground.gdshaderinc); its shadow while it falls. On the ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/torn_ground.gdshaderinc"

uniform vec2 middle = vec2(0.0);
// Ground units: the way it faces, how far its pull reaches, half the doorway's width. `twin`: a second door faces the other way.
uniform vec2 facing = vec2(0.7071, 0.7071);
uniform float reach = 7.0;
uniform float gate = 0.8;
uniform bool twin = false;
// 0..1: how much light comes out, how hard it draws, how near the door is while it falls.
uniform float lit = 0.0;
uniform float draws = 0.0;
uniform float shade = 0.0;
uniform float fade = 1.0;
// The light's own colour, thin and full.
uniform vec3 thin = vec3(0.95, 0.72, 0.30);
uniform vec3 full = vec3(1.0, 0.92, 0.62);
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(middle);
	vec2 g = to_ground(s);
	float r = length(g);
	vec4 col = vec4(0.0);
	if (r < radius + 1.3 && loose > 0.0) {
		bool deep;
		float fall;
		col = torn(s, deep, fall);
		// Crushed under its foot: dark, with rubble in it.
		float crushed = radius * 0.72 * (0.75 + 0.5 * vnoise(g * 3.0)) - r;
		if (crushed > 0.0) {
			float n = vnoise(s * 0.33);
			col = vec4(n > 0.66 ? vec3(0.47, 0.43, 0.37) : (n > 0.40 ? vec3(0.30, 0.26, 0.23) : vec3(0.17, 0.145, 0.135)), 0.80);
		}
	}
	if (shade > 0.0) {
		float edge = mix(gate * 2.4, gate * 1.3, shade) * (0.85 + 0.3 * vnoise(g * 2.0)) - r;
		if (edge > 0.0) col = vec4(0.05, 0.04, 0.10, (edge > 0.3 ? 0.46 : 0.26) * shade);
	}
	float ahead = dot(g, facing);
	if (twin) ahead = abs(ahead);
	float beside = abs(dot(g, vec2(-facing.y, facing.x)));
	if (ahead > 0.0 && r < reach && lit > 0.0) {
		float ang = atan(beside, ahead) * (dot(g, vec2(-facing.y, facing.x)) > 0.0 ? 1.0 : -1.0);
		// The doorway thrown long over the street: its sides open out, its far end is its arch.
		float wide = gate * 0.78 + ahead * 0.13;
		float far = reach * 0.46 * lit;
		float side = beside / wide;
		float level = 0.0;
		if (side < 1.0) {
			float tip = far * (0.68 + 0.32 * sqrt(1.0 - side * side));
			if (ahead < tip) level = (1.0 - 0.50 * ahead / far) * (side > 0.88 || tip - ahead < 0.22 ? 0.62 : 1.0);
		}
		// Bands where dust in the doorway lets more or less of it by.
		level *= 0.88 + 0.26 * (vnoise(vec2(beside * 3.0 + 9.0, ahead * 0.35 - u_time * 0.12)) - 0.4) + 0.04 * sin(u_time * 2.6);
		// Beside it a faint shine, as far as it draws.
		float shine = (1.0 - r / reach) * (0.35 + 0.65 * vnoise(vec2(ang * 5.0, r * 0.5 - u_time * 0.1)));
		level = max(level, 0.40 * shine) * lit;
		float a = min(floor(level * 5.0 + 0.35) / 5.0 * 1.0, 0.88);
		// By night the whole ground is darkened after this: light has to outshine that.
		vec3 glow = mix(thin, full, smoothstep(0.35, 0.90, level)) * mix(vec3(1.0), vec3(2.1, 1.7, 1.25), night);
		// In full light the joints are only dark lines.
		if (level > 0.3 && col.a > 0.0) {
			col.rgb = min(col.rgb, vec3(0.34, 0.28, 0.21));
			a *= mix(0.70, 0.66, night);
		}
		float all = a + col.a * (1.0 - a);
		col = vec4(mix(col.rgb, glow, a / max(all, 0.001)), all);
		// Dust and shreds of cloud on their way in, faster and thinner the nearer.
		if (draws > 0.0) {
			float run = sqrt(max(r, 0.01)) * 3.4 + u_time * 1.7;
			float blown = vnoise(vec2(ang * 13.0, run)) * 0.6 + vnoise(vec2(ang * 29.0, run * 1.9)) * 0.4;
			float need = 0.735 - 0.06 * (1.0 - r / reach);
			if (blown > need) {
				float b = (blown > need + 0.07 ? 0.62 : 0.36) * draws * smoothstep(1.0, 0.82, r / reach);
				col = vec4(mix(col.rgb, blown > need + 0.07 ? vec3(0.95, 0.91, 0.82) : vec3(0.80, 0.73, 0.62), b), max(col.a, b));
			}
		}
	}
	col.rgb *= mix(vec3(1.0), vec3(0.86, 0.86, 0.92), night);
	col.a *= fade;
	if (col.a <= 0.012) discard;
	COLOR = col;
}

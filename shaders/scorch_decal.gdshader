// What heat does to the ground: soot in a few tones with a torn edge and streaks thrown outward, embers in the paving's joints while it is hot. With a
// bright `char_color` it is a pool of melt instead: a crust in plates that drift on it, bright between them, dark at its rim. `edge_color` and
// `edge_hot` give the embers their colour (a god's own fire need not be orange). On the ground plane, in whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform vec4 char_color : source_color = vec4(0.06, 0.045, 0.04, 0.9);
uniform vec4 edge_color : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform vec4 edge_hot : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float heat = 1.0;
uniform float fade = 1.0;
uniform float warp = 0.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = (ART_UV(UV, v_world) - 0.5) * 2.0;
	vec2 s = floor(v_world);
	float r = length(p);
	if (r > 1.0) discard;
	float turn = warp * r * 2.2;
	vec2 w = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float big = vnoise(w * 2.6 + seed);
	float mid = vnoise(s * 0.11 + seed);
	float fine = vnoise(s * 0.31 + seed);
	vec2 way = w / max(r, 0.001);
	float ray = vnoise(way * 5.0 + seed) - 0.5;
	bool melt = char_color.r > 0.75 && char_color.g > 0.3 && char_color.b < 0.5;
	if (melt) {
		float rim = 0.86 + (big - 0.5) * 0.30 + (mid - 0.5) * 0.10 - r;
		if (rim < 0.0) discard;
		vec2 q = s * vec2(0.045, 0.09) + vec2(u_time * 0.05, seed);
		float plate = cell_edge(q + (mid - 0.5) * 0.5, u_time * 0.35);
		float flow = vnoise(s * vec2(0.06, 0.12) - vec2(u_time * 0.5, u_time * 0.2));
		float v = plate < 0.10 ? 0.62 + 0.42 * flow : (plate < 0.24 ? 0.46 + 0.30 * flow : 0.20 + 0.26 * flow);
		v = v * (0.45 + 0.60 * heat) + smoothstep(0.55, 0.0, r) * 0.12 * heat;
		vec3 col = rim < 0.045 ? vec3(0.13, 0.085, 0.08) : fire_tone(v);
		COLOR = vec4(col, fade * char_color.a);
	} else {
		float dark = (0.92 - r) * 1.25 + ray * 0.75 * smoothstep(0.15, 0.7, r) + (big - 0.5) * 0.55 + (mid - 0.5) * 0.50 + (fine - 0.5) * 0.22;
		float tone = floor(clamp(dark * 1.35, 0.0, 1.0) * 4.0 + 0.2) / 4.0;
		vec4 col = vec4(char_color.rgb * (fine > 0.72 && dark > 0.4 ? 2.1 : 1.0), char_color.a * tone * 0.86);
		if (heat > 0.03 && tone > 0.2) {
			float joint = cell_edge(s * vec2(0.10, 0.20) + seed, 0.0);
			float glow = heat * (1.15 - r * 1.05) + (mid - 0.5) * 0.9;
			if (joint < 0.075 && glow > 0.16) {
				vec3 ember = glow > 0.80 ? mix(edge_hot.rgb, vec3(1.0), 0.35) : (glow > 0.55 ? edge_hot.rgb : (glow > 0.34 ? edge_color.rgb : edge_color.rgb * 0.62));
				col = vec4(ember, 1.0);
			} else if (glow > 0.55 && r < 0.5) {
				col.rgb = mix(col.rgb, edge_color.rgb, 0.22);
			}
		}
		COLOR = vec4(col.rgb, col.a * fade);
	}
	if (COLOR.a <= 0.01) discard;
}

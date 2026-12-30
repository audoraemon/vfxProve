// The ground the dragon's breath has swept: the sector from `start` through `sweep` radians. Where the breath is now the paving burns; behind it
// the fire breaks into patches, then embers glow in the joints of the paving, and soot stays. A quad of 2R x 2R ground units round the dragon,
// drawn on whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform float start = 0.0;
uniform float sweep = 0.0;
uniform float inner = 0.12;
uniform float heat = 1.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
// 1 = the sweep grows backward from start+sweep, so the leading flame front is at `start`.
uniform float reverse = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = (ART_UV(UV, v_world) - 0.5) * 2.0;
	vec2 s = floor(v_world);
	float r = length(p);
	float ang = atan(p.y, p.x);
	float rag = vnoise(s * 0.045 + seed) - 0.5;
	float rel = mod(ang - start + 0.30 + TAU * 4.0, TAU) - 0.30 + rag * 0.16;
	float edge = 0.90 + rag * 0.20 + (vnoise(s * 0.15) - 0.5) * 0.07;
	// How deep inside the swept ground, 0 at its torn border.
	float in_it = min(min((rel + 0.10) * 7.0, (sweep + 0.10 - rel) * 7.0), min((r - inner) * 9.0, (edge - r) * 9.0));
	if (in_it <= 0.0 || r > 1.0) discard;
	in_it = clamp(in_it, 0.0, 1.0);
	float behind = reverse > 0.5 ? rel : sweep - rel;
	float front = 1.0 - smoothstep(0.0, 0.42, behind);
	vec2 out_way = p / max(r, 0.001);
	float run = r * 330.0 - u_time * 95.0;
	float n = vnoise(vec2(run * 0.050, ang * 13.0 + seed)) * 0.55 + vnoise(s * 0.10 + vec2(seed, u_time * 0.9)) * 0.45;
	float burn = (n - 0.54 + 0.34 * front + 0.08 * heat) * in_it * heat * 1.45;
	if (burn > 0.12) {
		COLOR = vec4(fire_tone(burn * 0.95), fade);
	} else {
		float joint = cell_edge(s * vec2(0.085, 0.17) + seed, 0.0);
		float glow = heat * (0.75 - 0.9 * smoothstep(0.0, 1.0, behind)) + (vnoise(s * 0.07 + 9.0) - 0.5) * 0.7;
		if (joint < 0.07 && glow > 0.10) {
			COLOR = vec4(fire_tone(0.16 + glow * 0.75), fade);
		} else {
			float soot = in_it * (0.55 + 0.9 * (vnoise(s * 0.09 + 3.0) * 0.6 + vnoise(s * 0.24) * 0.4));
			COLOR = vec4(0.075, 0.058, 0.055, floor(min(soot, 1.0) * 4.0 + 0.3) / 4.0 * 0.62 * fade);
		}
	}
	if (COLOR.a <= 0.01) discard;
}

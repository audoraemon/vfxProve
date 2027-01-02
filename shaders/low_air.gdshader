// Air that is heavier than air (LowAir): Pestilence's foul breath, which wells up at the aim, crawls low over the stones to each one it makes sick,
// lies round his feet and thins; and the cold of the grave, which gathers round Death's own dead. One quad on the ground plane; the heaps are worked out in screen pixels so they stay round. Flat tones (`low`, `mid`, `high`),
// whole art pixels; the paving is seen through it.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"

// Half the quad's side in ground units.
uniform float reach = 2.6;
// Up to seven sick: ground offsets from the aim; the rest are (0, 0).
uniform vec2 sick[7];
uniform int many = 0;
// 0..1: how far it has crawled; 0..1: how much of it is left.
uniform float crawl = 1.0;
uniform float left = 1.0;
uniform float seed = 0.0;
// Its colours, from its own shade to where the light falls on it, and how thick it is.
uniform vec3 low = vec3(0.500, 0.520, 0.285);
uniform vec3 mid = vec3(0.745, 0.760, 0.420);
uniform vec3 high = vec3(0.940, 0.935, 0.670);
uniform float thick = 1.0;
// How wide the well in the middle is (ground units).
uniform float well = 0.80;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// How deep in the foul air `g` lies, in ground units (negative: outside).
float deep_at(vec2 g, float t) {
	float w0 = well * (1.0 - 0.3 * crawl * step(0.5, float(many)));
	float all = 0.85 * exp(-dot(g, g) / (w0 * w0));
	for (int i = 0; i < 7; i++) {
		if (i >= many) break;
		vec2 to = sick[i];
		float l = max(length(to), 0.001);
		vec2 dir = to / l;
		float run = l * crawl;
		float along = clamp(dot(g, dir), 0.0, run);
		float bend = 0.20 * sin(along * 3.1 + seed + float(i) * 2.0) * smoothstep(0.0, 0.5, along) * smoothstep(0.0, 0.4, l - along);
		vec2 off = g - dir * along - vec2(-dir.y, dir.x) * bend;
		// The head of it is fat and spreads round him when it is there; the trail behind thins.
		float head = smoothstep(run - 0.6, run, along);
		float wide = mix(0.34, 0.60 + 0.30 * smoothstep(0.7, 1.0, crawl), head);
		all += mix(0.62, 0.95, head) * exp(-dot(off, off) / (wide * wide));
	}
	return min(all, 1.15);
}

void fragment() {
	float t = TIME;
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * reach;
	vec2 px = vec2((g.x - g.y) * 32.0, -(g.x + g.y) * 16.0);
	float rag = (vnoise(px * 0.10 + vec2(seed - t * 0.35, t * 0.22)) - 0.5) * 0.95 + (vnoise(px * 0.24 - vec2(t * 0.5, seed)) - 0.5) * 0.45;
	float in_it = deep_at(g, t);
	float f = in_it + rag * smoothstep(0.02, 0.45, in_it) - (1.0 - left) * 1.1;
	float a = 0.0;
	if (f > 0.26) a = 0.22;
	if (f > 0.42) a = 0.46;
	if (f > 0.64) a = 0.70;
	float light = billow_light(px * vec2(0.62, 1.0) + vec2(seed * 13.0 - t * 2.2, t * 1.6));
	// The bank is a heap: its far edge catches the light, its near edge lies in its own shade.
	float rise = deep_at(g + vec2(-0.10, -0.10), t) - deep_at(g + vec2(0.10, 0.10), t);
	float lit = clamp(light * 0.92 - 0.04 - rise * 0.22, 0.0, 1.0);
	lit = floor(lit * 5.0 + 0.5) / 5.0;
	vec3 col = lit < 0.3 ? low : lit < 0.5 ? mix(low, mid, 0.5) : lit < 0.7 ? mid : lit < 0.9 ? mix(mid, high, 0.55) : high;
	a *= thick;
	if (a <= 0.0) discard;
	COLOR = vec4(col, a);
}

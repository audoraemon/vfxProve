// The Far Gate: an arch torn in the air, standing on the street, with a sky full of stars behind it. Quad standing on its foot (anchor bottom centre), whole art
// pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/open_sky.gdshaderinc"

uniform vec2 size_px = vec2(64.0, 90.0);
// The arch now, px; how far above the street its foot is; how much brighter as someone goes through.
uniform float wide = 34.0;
uniform float tall = 70.0;
uniform float lift = 0.0;
uniform float flare = 0.0;
uniform float night = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Px inside the arch's edge (below 0 outside it).
float inside(vec2 p) {
	float r = wide * 0.5;
	float spring = max(tall - r, 0.0);
	return p.y > spring ? r - length(vec2(p.x, p.y - spring)) : min(r - abs(p.x), p.y + 0.5);
}

void fragment() {
	vec2 uv = ART_UV(UV, v_world);
	vec2 p = vec2((uv.x - 0.5) * size_px.x, (1.0 - uv.y) * size_px.y - lift);
	vec4 col = vec4(0.0);
	float torn = vnoise(p * 0.22 + 3.0) * 0.6 + vnoise(p * 0.55 + vec2(0.0, u_time * 0.8)) * 0.4;
	float d = inside(p) + (torn - 0.5) * 5.0 * smoothstep(0.0, 8.0, p.y);
	if (wide > 1.0 && p.y > -0.5) {
		if (d > 0.0) {
			vec2 s = vec2(p.x, 34.0 - p.y);
			vec3 c = open_sky(s * 1.2 + 70.0, 0.55 - p.y / max(tall, 1.0) * 0.5, u_time * 0.8, 1.0) * 1.15;
			vec2 far = floor(s - vec2(0.0, u_time * 2.0)) + 0.5;
			float star = lattice(ivec2(far));
			if (star > 0.972) c = vec3(0.86, 0.90, 1.0) * (0.65 + 0.35 * sin(u_time * (1.5 + 40.0 * (star - 0.972)) + star * 900.0));
			// Its own light lies low, where one walks out into it.
			float low = floor(clamp(1.0 - p.y / (tall * 0.42), 0.0, 1.0) * 4.0) / 4.0;
			c += vec3(0.26, 0.24, 0.40) * low * (0.7 + flare);
			// The torn edge: thick, dark on the upper left where the light does not reach it, lit on the lower right.
			if (d < 2.0) c = (p.x > 0.0 || p.y < tall * 0.3 ? vec3(0.80, 0.84, 0.98) : vec3(0.52, 0.56, 0.80)) * mix(1.0, 0.62, night) * (0.72 + 0.5 * torn);
			else if (d < 3.5) c *= 0.62;
			col = vec4(c * (1.0 + 0.25 * flare), 1.0);
		} else if (d > -1.5) {
			col = vec4(0.07, 0.06, 0.15, 0.85);
		} else if (torn > 0.62 + 0.05 * -d) {
			// Shreds of what it was torn out of.
			col = vec4(0.60, 0.64, 0.84, 0.45);
		}
	}
	// By night the street's dark comes over it after this: its own light has to outshine that.
	col.rgb *= mix(1.0, 1.9, night);
	if (col.a <= 0.012) discard;
	COLOR = col;
}

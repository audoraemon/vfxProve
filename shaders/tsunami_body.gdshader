// The tsunami behind its face: the broken water just behind the crest and the long back slope down to the ground, in the
// same sea (sea.gdshaderinc). Vertex COLOR = (depth 0 front .. 1 back, height 0..1, along 0..1, 0).
// UV = art-pixel-ish coordinates across (x) and down the slope (y).
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/sea.gdshaderinc"

uniform float fade = 1.0;

varying vec4 v_col;

void vertex() {
	v_col = COLOR;
}

void fragment() {
	float t = u_time;
	float depth = v_col.r;
	float h = clamp(v_col.g, 0.0, 1.0);
	vec2 p = floor(UV);
	float down = p.y * 0.026 + t * 0.75;

	float light = 0.14 + 0.36 * pow(h, 0.8);
	light += (fbm(vec2(p.x * 0.022, down * 0.7)) - 0.44) * 0.46;
	light += (vnoise(vec2(p.x * 0.23, down * 1.8)) - 0.5) * 0.20;
	vec3 c = sea_tone(clamp(light, 0.0, 0.999), p);

	// Foam trailing down the slope: lace near the crest that thins out below.
	vec2 q = vec2(p.x * 0.038, down * 1.1);
	float wide = mix(0.03, 0.16, smoothstep(0.25, 0.95, h));
	if (foam_lace(q, t * 0.5, wide) > 0.5) {
		c = h > 0.6 ? FOAM_MID : FOAM_SHADE;
	} else if (foam_lace(q * 2.1 + 4.0, t * 0.7, wide * 0.5) > 0.5) {
		c = h > 0.5 ? FOAM_SHADE : SEA_GLASS;
	}

	// The broken crest, and the churned edge where the slope runs out over the ground.
	float top = 0.10 + 0.24 * fbm(vec2(p.x * 0.04, t * 0.6));
	float ragged = (fbm(vec2(p.x * 0.09, t * 0.7)) - 0.5) * 0.16;
	float hem = h + ragged;
	if (depth < top && h > 0.2) {
		c = foam_tone(billow_light(vec2(p.x, -p.y + t * 14.0)) + 0.10 - 0.30 * smoothstep(top * 0.5, top, depth));
	} else if (hem < 0.15) {
		c = foam_tone(billow_light(vec2(p.x + t * 6.0, -p.y)) - 0.20 + hem);
	}
	if (hem + (vnoise(p * 0.35 + t) - 0.5) * 0.06 < 0.05) discard;
	if (fade <= 0.02) discard;
	COLOR = vec4(c, fade);
}

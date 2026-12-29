// A burst of sea thrown up by the tsunami's crash: jets of white water fanning up out of one place, thick billows of foam
// at the heart, breaking into clots and drops toward the head and the sides, and everywhere as they fall back. Quad: stands on its lower edge, size_px art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/sea.gdshaderinc"

uniform vec2 size_px = vec2(200.0, 250.0);
// The quad is this much taller than the splash is meant to be: room for the drops over the highest jet.
const float HEAD = 1.25;
// 0..1 how far the jets have shot up, and then how far they have fallen back.
uniform float grow = 0.0;
uniform float fall = 0.0;
uniform float seed = 0.0;

// Round clots of water scattered on a loose grid of `cell` px: how lit the one at `q` is, or -1 where there is none. `dense` = how big they are.
float clots(vec2 q, float cell, float dense) {
	q /= cell;
	vec2 i = floor(q);
	vec2 f = fract(q);
	float near = 1.0;
	float lit = -1.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = f - g - 0.15 - 0.7 * hash22c(i + g);
			float wide = max(dense * (0.55 + 0.75 * hash21(i + g + vec2(3.3, 1.7))), 0.001);
			float d = length(r) / wide;
			if (d < near) {
				near = d;
				lit = 0.60 - 0.42 * r.x / wide + 0.46 * r.y / wide - 0.10 * d;
			}
		}
	}
	return lit;
}

void fragment() {
	vec2 p = vec2(floor((UV.x - 0.5) * size_px.x), floor((1.0 - UV.y) * size_px.y));
	float tall = size_px.y / HEAD;
	float hy = min(p.y / tall, 1.0);
	// The jets lean out from a narrow foot: `k` is a jet's place across it, -1..1.
	float k = p.x / (size_px.x * 0.5 * (0.30 + 0.70 * sqrt(hy)));
	if (abs(k) >= 1.0) discard;
	float jet = vnoise(vec2(k * 2.2 + seed * 13.0, 1.0)) * 0.60 + vnoise(vec2(k * 5.0 + seed * 7.0, 4.0)) * 0.40;
	float shot = 1.0 - pow(1.0 - clamp(grow * 1.25 - 0.25 * jet, 0.0, 1.0), 3.0);
	float top = tall * (1.0 - 0.62 * k * k) * (0.32 + 0.78 * jet) * shot;
	if (top < 2.0) discard;
	float v = p.y / top;
	// How thick the water is: from the heart of the splash (1 and more) down to nothing.
	float thick = 1.25 - 1.02 * smoothstep(0.15, 1.12, v) - 0.55 * smoothstep(0.85, 1.22, v) - 0.55 * smoothstep(0.45, 1.0, abs(k)) - 0.95 * pow(fall, 0.8)
		+ (vnoise(vec2(k * 3.0 + seed, v * 2.2 - grow)) - 0.5) * 0.45;
	// Toward the sides it goes to pieces, whatever the jet there does: no edge of the quad may show.
	thick -= 1.15 * smoothstep(0.62, 0.98, abs(k) + (vnoise(vec2(p.y * 0.07 + seed * 5.0, 2.0 * sign(k))) - 0.5) * 0.26);
	// It stands on a round patch of ground with a torn rim, not on a line.
	float rim = size_px.x * 0.21 * (1.0 - sqrt(1.0 - k * k)) + 5.0 * vnoise(vec2(p.x * 0.11 + seed * 9.0, 7.0));
	thick -= 1.5 * (1.0 - smoothstep(rim - 3.0, rim + 3.0, p.y));
	// The foam rises with the shot and drops with the fall.
	vec2 q = vec2(k * size_px.x * 0.40 + seed * 31.0, p.y - grow * tall * 0.35 + fall * fall * tall * 0.45);
	float torn = vnoise(q * vec2(0.16, 0.12)) * 0.60 + vnoise(q * vec2(0.37, 0.30)) * 0.40;
	float heart = thick + (torn - 0.5) * 0.75;
	vec3 c;
	if (heart > 0.62) {
		c = foam_tone(billow_light(vec2(q.x, q.y * 0.8)) + 0.10 - 0.10 * (1.0 - clamp(v * 2.5, 0.0, 1.0)) - (heart < 0.70 ? 0.16 : 0.0));
		// The sea shows a little in the hollows between the jets.
		float hollow = vnoise(vec2(k * 3.4 + seed * 5.0, p.y * 0.030 - u_time * 1.2)) * 0.60 + vnoise(vec2(k * 8.0 + seed, p.y * 0.07 - u_time * 2.0)) * 0.40;
		if (heart > 0.85 && hollow > 0.70) c = hollow > 0.77 ? SEA_LIT : FOAM_DEEP;
	} else {
		float lit = thick > 0.12 ? clots(q, 11.0, thick * 0.95) : -1.0;
		if (lit <= -0.9 && thick > 0.05) lit = clots(vec2(q.x + 40.0, q.y * 0.9), 6.5, thick + 0.05);
		if (lit <= -0.9 && thick > 0.02) lit = clots(vec2(q.x + 90.0, q.y * 0.8), 4.0, (thick + 0.12) * 0.85);
		if (lit <= -0.9) discard;
		c = foam_tone(lit);
	}
	COLOR = vec4(c, 1.0);
}

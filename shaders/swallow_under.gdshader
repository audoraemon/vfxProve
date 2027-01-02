// The Swallowing Dark going under (Veil): over the town (ground, houses and people alike), a bank of black smoke that has risen out of the ground
// behind the rim as it closes in from the circle's edge to the middle: everything between the rim (`front`) and the edge is under it, as high as
// a house. It turns as the mist in the circle did. At the fold it drains back down into the ground, from the edge inward (`drain`), in rags,
// leaving the bare earth. Works out the ground point under each pixel, so it reads the same from inside the circle as from outside it. Flat
// tones, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"

uniform vec2 center = vec2(0.0);
uniform float edge = 10.0;
uniform float front = 10.0;
uniform float drain = 0.0;
// How high the bank stands, in pixels.
uniform float high = 46.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec2 to_ground(vec2 w) {
	return vec2((w.x / 32.0 + w.y / 16.0) * 0.5, (w.y / 16.0 - w.x / 32.0) * 0.5) - center;
}

// How much of the bank stands on the ground point `g`, whose border there is pushed out by `rag`.
float stands(vec2 g, float rag) {
	float d = length(g);
	float keep = (edge + 1.0) * (1.0 - drain);
	return smoothstep(front - 0.4, front + 0.6, d + rag) * (1.0 - smoothstep(keep - 1.0, keep, d - rag)) * (1.0 - smoothstep(edge - 0.1, edge + 0.4, d - rag * 0.4));
}

void fragment() {
	vec2 w = floor(v_world) + 0.5;
	vec2 g = to_ground(w);
	float t = u_time;
	float rag = (vnoise(g * 0.9 + vec2(seed, t * 0.5)) - 0.5) * 1.5 + (vnoise(g * 2.6 - vec2(t * 0.7, seed)) - 0.5) * 0.7;
	float tall = high * (1.0 - 0.8 * drain) * (0.55 + 0.75 * vnoise(vec2(w.x * 0.022 + seed, t * 0.35)) + 0.30 * (vnoise(vec2(w.x * 0.08, t * 0.8 + seed)) - 0.5));
	float a = stands(g, rag);
	// Its back: what stands on the ground lower down the screen is this high.
	for (int i = 1; i <= 4; i++) a = max(a, stands(to_ground(w + vec2(0.0, tall * float(i) * 0.25)), rag));
	a = floor(a * 4.0 + 0.5) / 4.0;
	if (a <= 0.0) discard;
	COLOR = vec4(dark_tone(dark_whirl(to_ground(w + vec2(0.0, tall * 0.5)), t * 0.05 + seed, edge * 0.4)), a);
}

// The Dark of the Veil lying on the paving (living_shadow.gdshaderinc): it takes light away and nothing else, so stones, grass and marks stay to be
// seen in it. On the ground plane. Three ways it moves: a pool that runs out from the middle (`grow`), two lids that come in from the far side and
// the near side and meet (`lids`), and a front that runs over the ground and lets it go again behind (`hollow`). Flat tones, whole art pixels.
shader_type canvas_item;
render_mode blend_mul, unshaded;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"
#include "res://shaders/stones.gdshaderinc"

// Its radius, and the room round it in the quad (ground units).
uniform float r = 3.0;
uniform float room = 1.0;
uniform float seed = 0.0;
// How deep it is in the middle, and how much of it is there now.
uniform float deep = 0.89;
uniform float fade = 1.0;
uniform float grow = 1.0;
// 0..1: how far the lids have closed (below 0: no lids).
uniform float lids = -1.0;
// How far in from the edge it has let go again, in ground units (below 0: nowhere).
uniform float band = -1.0;
// How far its edge wanders (1: as torn as the Dark goes; little where the player must read a true edge).
uniform float rag = 1.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * (r + room);
	float d = length(g);
	vec2 dir = g / max(d, 0.001);
	float size = clamp(r / 3.2, 0.34, 1.0);
	float torn = dark_torn(g / size, dir, seed, u_time * 0.12) * size * rag;
	float front = r * grow;
	float e = front - d + torn * clamp(grow * 2.0, 0.3, 1.0) - (1.0 - fade) * 0.7 * size;
	if (band >= 0.0) e = min(e, band - front + d + torn * 0.8);
	if (lids >= 0.0) {
		// Across the screen and down it, as an eye lies: the upper lid has the longer way.
		float u = (g.x - g.y) * 0.70711;
		float v = (g.x + g.y) * 0.70711;
		float c = sqrt(max(r * r - u * u, 0.0));
		float line = 0.32 * c;
		float open = max(mix(-c, line, lids) - v, v - mix(c, line, lids));
		e = min(e, open * 1.6 + torn * 0.55 * (1.0 - lids) + step(1.0, lids) * r);
	}
	float a = 0.0;
	if (e > 0.0) a = 0.30;
	if (e > 0.20 * size) a = 0.50;
	if (e > 0.50 * size) a = 0.66;
	if (e > 1.10 * size) a = 0.78;
	if (e > 2.10 * size) a = 0.87;
	a = min(a, deep);
	if (a <= 0.0 && lids < 0.0 && rag > 0.6 && d > front * 0.85 && on_stones(g)) a = dark_joint(g, e / size, stone_at(g * 2.5 + seed).z, seed) * min(deep * 1.1, 1.0);
	a *= floor(fade * 6.0 + 0.5) / 6.0;
	if (a <= 0.0) discard;
	COLOR = vec4(dark_left(a), 1.0);
}

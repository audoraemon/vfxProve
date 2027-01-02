// The grave that opens for Gravecall's dead (OpenGrave): the paving heaves and breaks, a pit falls in with its earth walls to be seen, earth is thrown up
// beside it, and a cold light stands in the bottom while they climb out. Then the earth runs back in, and turned soil is left, which wears away.
// On the ground plane, whole art pixels, flat tones, lit from the upper left.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"
#include "res://shaders/stones.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"

// Half the quad's side in ground units, and half the pit's sides (along the ground's x and y).
uniform float reach = 1.5;
uniform vec2 pit = vec2(0.72, 0.30);
// 0..1: how far it has opened; 0..1: how far it has been filled in again; the cold light in it.
uniform float open = 1.0;
uniform float filled = 0.0;
uniform float cold = 1.0;
// 0..1: how far the turned soil has worn away again.
uniform float gone = 0.0;
uniform float seed = 0.0;
varying vec2 v_world;

const float DEPTH = 17.0;
const vec2 UP = vec2(-0.03125, -0.03125);  // a pixel up the screen, in ground units

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Inside the pit's crumbled outline: above 0.
float in_pit(vec2 g) {
	vec2 half_ = pit * vec2(smoothstep(0.0, 0.75, open), smoothstep(0.15, 1.0, open));
	vec2 q = half_ - abs(g);
	return min(q.x, q.y) + 0.14 * (vnoise(g * 4.3 + seed) - 0.5) + 0.07 * (vnoise(g * 11.0 - seed) - 0.5);
}

// How high the thrown earth lies at `g`, in pixels.
float heap(vec2 g) {
	vec2 c = vec2(0.02, pit.y + 0.36);
	vec2 q = (g - c) / vec2(pit.x * 1.12, 0.33);
	vec2 beside = vec2(pit.x + 0.26, -0.05);
	vec2 q2 = (g - beside) / vec2(0.24, 0.36);
	float h = max(1.0 - dot(q, q), 0.75 * (1.0 - dot(q2, q2)));
	h += 0.55 * (vnoise(g * 4.0 + seed * 2.0) - 0.5);
	return h - (1.0 - smoothstep(0.25, 1.0, open)) * 1.1 - filled * 1.25;
}

void fragment() {
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * reach;
	vec2 px = vec2((g.x - g.y) * 32.0, -(g.x + g.y) * 16.0);
	float own = hash21(floor(px / 2.0) + seed);
	vec3 col = vec3(0.0);
	float a = 0.0;
	float e = in_pit(g) - gone * (min(pit.x, pit.y) + 0.12);
	float h = heap(g);
	float full = filled * DEPTH;
	if (e > 0.0) {
		a = 1.0;
		// Up the screen to the far edge: that many pixels down the wall is what is seen.
		float k = 0.0;
		vec2 hit = g;
		for (int i = 0; i < 18; i++) {
			hit += UP;
			k += 1.0;
			if (in_pit(hit) <= 0.0) break;
		}
		float bottom = DEPTH - full;
		if (k < bottom) {
			// Which wall: the one up to the right faces the light.
			float right = step(abs(abs(hit.y) - pit.y), abs(abs(hit.x) - pit.x));
			float band = vnoise(vec2(px.x * 0.10 + seed, k * 0.45)) - 0.5;
			float lit = mix(0.34, 0.62, right) + 0.30 * band - 0.030 * k + 0.10 * (own - 0.5);
			if (k <= 2.0) lit = 0.80;
			col = mix(vec3(0.060, 0.046, 0.050), vec3(0.430, 0.330, 0.245), floor(clamp(lit, 0.0, 1.0) * 5.0 + 0.5) / 5.0);
			// The cold light from under it climbs the wall.
			float glow = cold * clamp((k - 5.0) / 9.0, 0.0, 1.0);
			glow = floor(glow * 4.0 + 0.5) / 4.0;
			col += vec3(0.130, 0.245, 0.215) * glow;
		} else {
			float roll = vnoise(px * 0.16 + vec2(TIME * 0.6, -TIME * 0.9)) * 0.7 + vnoise(px * 0.37 - vec2(TIME * 0.8, seed)) * 0.3;
			vec3 dark = mix(vec3(0.045, 0.050, 0.060), vec3(0.420, 0.620, 0.560), cold * floor(smoothstep(0.30, 0.75, roll) * 4.0 + 0.5) / 4.0);
			float clod = billow_light(px * 1.9 + seed * 17.0);
			vec3 soil = mix(vec3(0.130, 0.098, 0.085), vec3(0.470, 0.370, 0.275), floor(clamp(0.10 + clod * 0.62 - (e < 0.07 ? 0.18 : 0.0), 0.0, 1.0) * 5.0 + 0.5) / 5.0);
			col = mix(dark, soil, step(0.35, filled));
		}
	}
	if (h > 0.0 && e <= 0.02) {
		// Loose clods in a heap.
		float l = billow_light(px * 1.9 + seed * 31.0);
		vec2 up_hill = vec2(heap(g + vec2(-0.06, 0.06)) - heap(g + vec2(0.06, -0.06)), heap(g - vec2(0.06)) - heap(g + vec2(0.06)));
		float lit = clamp(0.06 + l * 0.72 - up_hill.x * 0.35 - up_hill.y * 0.30 + 0.16 * (own - 0.5), 0.0, 1.0);
		col = mix(vec3(0.120, 0.090, 0.080), vec3(0.560, 0.445, 0.330), floor(lit * 5.0 + 0.5) / 5.0);
		a = 1.0;
	} else if (e <= 0.0) {
		// Its shadow to the right and down, and the broken stones round the edge.
		float shade = heap(g - vec2(0.10, 0.02));
		if (shade > 0.05) { col = vec3(0.03, 0.03, 0.06); a = 0.42; }
		vec3 s = stone_at(g * 3.6 + seed);
		float near = e + 0.34 * smoothstep(0.0, 0.5, open) * (1.0 - filled);
		if (near > 0.0 && on_stones(g)) {
			if (s.z < 0.09) { col = vec3(0.05, 0.04, 0.05); a = 0.80 * smoothstep(0.0, 0.14, near); }
			else if (e > -0.07) { col = vec3(0.74, 0.69, 0.60); a = 0.55; }
		}
	}
	if (a <= 0.0) discard;
	COLOR = vec4(col, a);
}

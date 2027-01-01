// The Swallowing Dark's circle (Veil): the ground going out. Lives on the ground plane, so the quad's circle is an iso ellipse. Round the circle
// the living shadow lies torn on the paving and runs in its joints; at the edge the paving breaks up stone by stone, each one sinking on its own
// with its cut edge and the earth under it to be seen; inside there is no ground any more, only a black mist that stands to the brim and draws
// slowly round and in to the middle. Drawn on whole art pixels, in flat tones.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"
#include "res://shaders/stones.gdshaderinc"

// Half the quad's side in ground units, and the hole's radius as a share of it (grows with the cast).
uniform float reach = 12.0;
uniform float hole = 0.5;
// 0..1: the circle opening (its first half second), the ground heaving just before the fold, and the fold (the circle closes under the dome).
uniform float open = 1.0;
uniform float heave = 0.0;
uniform float fold = 0.0;
uniform float seed = 0.0;
varying vec2 v_world;

// Stones to a ground unit.
const float STONES = 1.55;
// How far in from the edge a stone has gone under, and how far down that is, in pixels.
const float SINK = 1.7;
const float DEPTH = 19.0;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// How many pixels the paving has sunk at `g`, for the circle's radius `r`: one number a stone. 0 outside the circle, DEPTH and more where it is gone.
float sunk(vec2 g, float r) {
	vec3 s = stone_at(g * STONES + seed);
	vec2 mid = (s.xy - seed) / STONES;
	float late = lattice(ivec2(floor(s.xy)) + ivec2(7, 3));
	float in_by = r + 0.15 - length(mid) - late * 0.8;
	return in_by <= 0.0 ? 0.0 : floor(1.0 + pow(in_by / SINK, 1.5) * DEPTH);
}

void fragment() {
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * reach;
	float r = hole * reach * open;
	float d = length(g);
	vec2 dir = g / max(d, 0.001);
	float time = u_time * 0.12;
	if (r <= 0.02 || d > r + 2.2) discard;
	vec3 col = DARK;
	float a;
	if (d > r + 0.35) {
		// The shadow round it, torn, and ahead of it in the joints.
		float e = (r - d) * 1.15 + 0.55 + dark_torn(g, dir, seed, time) * (0.85 + 0.35 * heave);
		a = dark_shade(e, 0.80);
		if (a <= 0.0 && on_stones(g)) a = dark_joint(g, e, stone_at(g * STONES + seed).z, seed);
	} else if (d > r - 2.9 && on_water(g)) {
		// The river does not break: its light goes out step by step towards the hole, in slow rags that the water draws in.
		float rag = vnoise(g * vec2(1.1, 2.6) + vec2(seed, u_time * 0.30)) - 0.5;
		a = clamp(0.42 + (r + 0.35 - d) / 3.0 * 0.62 + rag * 0.30, 0.0, 1.0);
		a = floor(a * 6.0 + 0.5) / 6.0;
	} else if (d > r - 2.9) {
		// The edge. Up the screen from here, the first paving that stands high enough to be what is seen: its top, or the cut side of it.
		float drop = -1.0;
		bool side = false;
		float below = 0.0;
		const vec2 UP = vec2(-0.03125, -0.03125);  // a pixel up the screen, in ground units
		for (int i = 0; i <= 19; i++) {
			float k = float(i);
			float h = sunk(g + UP * k, r);
			if (h <= k) {
				drop = h;
				side = h < k;
				below = k - h;
				break;
			}
		}
		// The mist over what has sunk: thicker the deeper it is, and in slow rags.
		float rag = vnoise(g * 1.5 + vec2(seed, u_time * 0.16)) * 0.6 + vnoise(g * 3.7 - vec2(u_time * 0.21, seed)) * 0.4;
		if (drop < 0.0) {
			a = 1.0;
		} else {
			float deep = (drop + below) / DEPTH;
			vec3 stone = stone_at(g * STONES + seed);
			if (side) {
				// The stones' cut edge, then earth. The light comes from the upper left: the wall that turns to it is lit.
				float lit = 0.60 + 0.40 * step(0.0, dir.x - dir.y);
				col = below <= 1.0 ? vec3(0.66, 0.60, 0.51) : below <= 4.0 ? vec3(0.43, 0.385, 0.33) : below <= 9.0 ? vec3(0.235, 0.175, 0.13) : vec3(0.14, 0.105, 0.09);
				col *= lit * (1.0 - 0.6 * deep);
				a = 1.0;
			} else {
				// A slab's top: the town's own paving under the shade, its broken rim dark.
				a = drop < 1.0 ? 0.42 : 0.50 + 0.38 * deep;
				if (stone.z < 0.07) a = 0.88;
			}
			float m = clamp(deep * 1.55 - 0.62 + (rag - 0.5) * 1.1, 0.0, 1.0);
			m = floor(m * 4.0 + 0.5) / 4.0;
			col = mix(col, DARK, m);
			a = mix(a, 1.0, m);
		}
	} else {
		a = 1.0;
	}
	if (d < r - 0.3 && a > 0.99) {
		// The black mist: heavy billows drawn slowly round and in, in the shade of the edge where they come from under it.
		float under = smoothstep(0.3, 2.2, r - d);
		col = dark_tone(dark_whirl(g, u_time * (0.010 + 0.05 * heave) + seed, max(r * 0.62, 1.4)) * (0.50 + 0.62 * under) + 0.06 * under);
	}
	a *= floor((1.0 - fold) * 5.0 + 0.5) / 5.0;
	if (a <= 0.0) discard;
	COLOR = vec4(col, a);
}

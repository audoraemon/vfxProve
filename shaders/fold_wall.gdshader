// The Folded Ward's wall: air folded until it stands like thick old glass. One edge of the square, drawn piece by piece so the town sorts round it; each
// piece is a fold of two faces, one lit and one in shade, that curls over at its top to the side it keeps people on. Whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// Of this edge, px from a piece's middle: the foot of its first fold, of its ridge and of its last fold; how light each face stands (0..1).
uniform vec2 foot_a = vec2(-8.0, -4.0);
uniform vec2 foot_m = vec2(0.0, 0.0);
uniform vec2 foot_b = vec2(8.0, 4.0);
uniform float lit_a = 0.8;
uniform float lit_b = 0.3;
// px its top curls over; its height now and in full.
uniform vec2 curl = vec2(0.0);
uniform float tall = 0.0;
uniform float full = 30.0;
uniform float shown = 1.0;
uniform float night = 0.0;
// Ground units: along the edge, and the way the darts through the wall point; px of the edge for each ground unit.
uniform vec2 along = vec2(1.0, 0.0);
uniform vec2 points_to = vec2(0.0, 1.0);
uniform vec3 tones[5];
// Those folded across it: xy where on the foot (world px), z the ring's age 0..1, w 1 where they come out.
uniform vec4 rings[12];
uniform int ring_count = 0;
varying vec2 v_world;
varying vec2 v_piece;
varying vec4 v_say;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_piece = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	v_say = COLOR;
}

vec2 to_ground(vec2 s) {
	return vec2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0);
}

// The foot's y under column `x`, and which face it is (0 the first, 1 the second).
vec2 foot_at(float x) {
	bool first = (x - foot_m.x) * (foot_a.x - foot_m.x) > 0.0;
	vec2 e = first ? foot_a : foot_b;
	float k = abs(e.x - foot_m.x) < 0.01 ? 0.0 : (x - foot_m.x) / (e.x - foot_m.x);
	return vec2(mix(foot_m.y, e.y, k), first ? 0.0 : 1.0);
}

// A dart lying across the wall at half its height, seen from above: 1 its face, 0 none. `s` px from its middle.
bool dart(vec2 s) {
	vec2 g = to_ground(s);
	float f = dot(g, points_to);
	float a = abs(dot(g, along));
	return f < 0.31 - a * 1.2 && f > 0.01 - a * 1.2 && a < 0.235;
}

void fragment() {
	vec2 l = floor(v_world) + 0.5 - floor(v_piece + 0.5);
	vec4 col = vec4(0.0);
	float shine = 1.0;                                                             // its cut top and its darts, by night
	float lo = min(foot_a.x, foot_b.x);
	float hi = max(foot_a.x, foot_b.x);
	if (tall >= 1.0 && shown > 0.0) {
		// Up the wall, the curl undone.
		float up = foot_at(clamp(l.x, lo, hi)).x - l.y;
		vec2 at = l;
		for (int i = 0; i < 3; i++) {
			float k = clamp(up / full, 0.0, 1.1);
			at = l - curl * k * k * k;
			up = foot_at(clamp(at.x, lo, hi)).x - at.y;
		}
		if (at.x >= lo && at.x < hi && up >= 0.0) {
			vec2 foot = foot_at(at.x);
			float run = foot.y < 0.5 ? abs(at.x - foot_a.x) / max(abs(foot_m.x - foot_a.x), 1.0) : abs(at.x - foot_m.x) / max(abs(foot_b.x - foot_m.x), 1.0);
			// The ridge stands higher than the folds beside it.
			float top = tall + (foot.y < 0.5 ? run : 1.0 - run) * 4.0 - 2.0;
			if (up < top) {
				float x = v_say.r * 4096.0 + at.x;
				float k = up / full;
				float lit = foot.y < 0.5 ? lit_a : lit_b;
				lit += (vnoise(vec2(x * 0.33, up * 0.035)) - 0.5) * 0.42;            // the streaks of old glass
				lit += 0.20 * k * k - 0.16 * (1.0 - smoothstep(0.0, 0.25, k));
				float sheen = fract((x + up * 0.7) / 210.0 - u_time * 0.07);
				if (sheen < 0.05 || (sheen > 0.075 && sheen < 0.09)) lit += 0.30;
				float a = mix(0.50, 0.34, clamp(lit, 0.0, 1.0)) + 0.16 * (1.0 - smoothstep(0.0, 0.22, k)) + 0.14 * smoothstep(0.6, 1.0, k);
				// The rings of those folded across it.
				for (int i = 0; i < ring_count; i++) {
					vec2 off = vec2(length(to_ground(v_piece + vec2(at.x, foot.x) - rings[i].xy)), (up - full * 0.45) / 30.0);
					float r = length(off);
					float age = rings[i].z;
					float reach = 0.12 + 0.62 * (rings[i].w > 0.5 ? age : 1.0 - age);
					for (int j = 0; j < 2; j++) {
						float d = r - reach * (j == 0 ? 1.0 : 0.55);
						if (abs(d) < 0.05) {
							lit += (d < 0.0 ? 0.5 : -0.35) * (1.0 - age);
							a = max(a, 0.75 * (1.0 - age));
						}
					}
				}
				int tone = int(clamp(lit, 0.0, 0.99) * 4.0);
				vec3 c = tones[tone];
				float left = top - up;
				if (left <= 1.0) { c = tones[4]; a = 0.95; shine = 1.45; }                         // its cut top, two px, and the shade under it
				else if (left <= 2.0) { c = tones[3]; a = 0.88; shine = 1.25; }
				else if (left <= 3.0) { c = tones[0]; a = 0.55; }
				if (abs(at.x - lo) < 1.0) { c = tones[0]; a = max(a, 0.62); }          // the bottom of the fold
				else if (abs(at.x - foot_m.x) < 0.75) { c = tones[min(tone + 2, 4)]; a = max(a, 0.70); }  // and its ridge
				if (up < 1.0) { c = tones[0] * 0.6; a = 0.85; }
				col = vec4(c, a);
			}
		}
		// A dart of the same glass through the wall, two px thick: which way it lets people go.
		if (v_say.g > 0.0) {
			vec2 s = l - vec2(0.0, -tall * 0.5) - curl * 0.125 - (v_say.g - 0.5) * 2.0 * vec2((along.x - along.y) * 32.0, (along.x + along.y) * 16.0);
			if (dart(s)) { col = vec4(dart(s - vec2(1.0, 1.0)) ? mix(tones[2], tones[3], 0.55) : tones[4], 0.92); shine = 1.25; }
			else if (dart(s - vec2(0.0, 1.0)) || dart(s - vec2(0.0, 2.0))) col = vec4(tones[1], 0.96);
			else if (dart(s - vec2(0.0, 3.0)) || dart(s + vec2(0.0, 1.0)) || dart(s + vec2(1.0, 0.0)) || dart(s - vec2(1.0, 0.0))) col = vec4(tones[0] * 0.5, 0.80);
		}
	}
	col.a *= shown;
	if (col.a <= 0.012) discard;
	COLOR = vec4(col.rgb * mix(1.0, 1.06 * shine, night), col.a);
}

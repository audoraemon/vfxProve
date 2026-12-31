// A law cut into the ground (Decree): a ring of letters between two grooves, its outer edge the law's own edge, and a sign in the middle. The
// chisel goes round and leaves a cut with walls: the far wall stands in its own shade, the near lip takes the sun, and light comes up from the
// bottom until the law is over and the cut goes cold. On the ground plane, whole art pixels, from one sheet of distance fields
// (tools/dev/fx_sheets/law.py).
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/on_water.gdshaderinc"

uniform sampler2D sheet : filter_linear, repeat_disable;
// The middle (world px), the ring's radius (ground units; 0: no ring) and the half width of the sign (ground units; 0: no sign).
uniform vec2 from = vec2(0.0);
uniform float radius = 3.0;
uniform float sign_r = 1.4;
uniform float sign_no = 0.0;
// How far the chisel has come, 0 to 1: round the ring, and through the sign.
uniform float front = 1.0;
uniform float sign_front = 1.0;
// The light in the cut (0: cold stone), what is left of the whole (0: filled with dust again), the letters' height (ground units; 0: none).
uniform float heat = 1.0;
// The light in the ring and its letters alone, against the sign's.
uniform float ring_heat = 1.0;
uniform float fade = 1.0;
uniform float band = 0.62;
// Exactly this many letters (0: as many as there is room for); the first `spent` of them have gone dark, counted from the far side round.
uniform float letters = 0.0;
uniform float spent = 0.0;
// 0 to 1: the ring lies on slabs that have been knocked out of their places.
uniform float broken = 0.0;
uniform float seed = 0.0;
// A strip instead of a ring: which way it runs (seen from above, turned to the screen), half its length and half its breadth (ground units); the
// chisel runs down both its long sides.
uniform vec2 strip_way = vec2(1.0, 0.0);
uniform vec2 strip = vec2(0.0);
varying vec2 v_world;

const float MAJOR = 45.2548;  // px along the ground's long axis in one ground unit
const float SPREAD = 12.0;
const vec2 SHEET = vec2(640.0, 288.0);

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 law_tone(float v) {
	int i = int(clamp(v, 0.0, 0.999) * 7.0);
	if (i == 0) return vec3(0.13, 0.085, 0.06);
	if (i == 1) return vec3(0.31, 0.165, 0.055);
	if (i == 2) return vec3(0.56, 0.30, 0.07);
	if (i == 3) return vec3(0.82, 0.50, 0.12);
	if (i == 4) return vec3(0.97, 0.66, 0.18);
	if (i == 5) return vec3(1.00, 0.83, 0.40);
	return vec3(1.00, 0.96, 0.78);
}

// The field at `at` px of the sheet: how far inside a stroke (px of the sheet), and when it is cut.
vec2 field(vec2 at) {
	vec4 m = textureLod(sheet, at / SHEET, 0.0);
	return vec2((m.r - 0.5) * 2.0 * SPREAD, m.g);
}

// How far inside a cut the point `s` lies (px from the middle on the screen), in px of the ground's long axis; y: the light there; z: what it
// is (0 the ring, 1 a letter, 2 the sign).
vec3 cut(vec2 s) {
	vec3 best = vec3(-99.0, 1.0, 0.0);
	vec2 q = vec2(s.x, s.y * 2.0);  // the ground seen from above, turned to the screen
	if (sign_r > 0.0) {
		vec2 u = q / (sign_r * MAJOR);
		if (max(abs(u.x), abs(u.y)) < 0.98) {
			vec2 f = field(vec2(mod(sign_no, 5.0), floor(sign_no / 5.0)) * 128.0 + (u * 0.5 + 0.5) * 128.0);
			if (f.y <= sign_front) {
				best = vec3(f.x * sign_r * MAJOR / 64.0, 1.0, 2.0);
			}
		}
	}
	if (strip.x > 0.0) {
		vec2 u = vec2(dot(q, strip_way), dot(q, vec2(-strip_way.y, strip_way.x)));
		vec2 h = strip * MAJOR;
		if (u.x < (front * 2.0 - 1.0) * h.x) {
			float out_by = max(abs(u.x) - h.x, abs(u.y) - h.y);
			float d = max(3.2 - abs(out_by + 3.2), 1.7 - abs(out_by + 14.0));
			// Short strokes between the two grooves, as a mason marks off his measure.
			float n = fract(u.x / (MAJOR * 0.25)) - 0.5;
			if (abs(out_by + 9.5) < 5.0) d = max(d, 1.5 - abs(n) * MAJOR * 0.25);
			if (d > best.x) best = vec3(d, 1.0, 0.0);
		}
	}
	if (radius > 0.0) {
		float r = length(q);
		float turn = atan(q.x, -q.y) / TAU;  // 0 at the far side, both ways round to 0.5 at the near one
		float edge = radius * MAJOR;
		if (broken > 0.0) {
			// Each slab has its own way of lying wrong.
			float n = floor(radius * 4.2);
			float at = (turn + 0.5) * n;
			float i = floor(at);
			vec2 h = hash22c(vec2(i, seed + 3.0)) - 0.5;
			float in_slab = (at - i - 0.5) * TAU * edge / n;
			r += broken * (h.x * 15.0 + in_slab * h.y * 0.62);
			turn += broken * (hash22c(vec2(i, seed + 9.0)).x - 0.5) * 0.35 / n;
		}
		if (abs(turn) * 2.0 <= front) {
			float w = 3.4;
			float d = w - abs(r - (edge - w));
			float glow = 1.0;
			float what = 0.0;
			if (band > 0.0) {
				float b = band * MAJOR;
				float inner = 2.3 - abs(r - (edge - w * 2.0 - b - 3.0));
				float mid = edge - w * 2.0 - b * 0.5 - 0.6;
				float n = letters > 0.0 ? letters : floor(TAU * mid / (b * 1.12));
				float at = fract(turn + 1.0) * n + 0.5;
				float i = mod(floor(at), n);
				vec2 l = vec2((fract(at) - 0.5) * TAU * mid / n, mid - r) / b;
				if (abs(l.x) < 0.5 && abs(l.y) < 0.55) {
					float pick = floor(lattice(ivec2(int(i), int(seed) + 17)) * 15.99);
					float f = field(vec2(pick * 32.0, 256.0) + clamp(l + 0.5, 0.02, 0.98) * 32.0).x * b / 32.0 + 0.7;
					if (f > d) {
						d = f;
						what = 1.0;
						glow = spent > i ? max(0.0, 1.0 - (spent - i) * 1.6) : 1.0;
					}
				}
				if (inner > d) {
					d = inner;
					what = 0.0;
				}
			}
			if (d > best.x) {
				best = vec3(d, glow, what);
			}
		}
	}
	return best;
}

void fragment() {
	vec2 px = floor(v_world);
	vec2 s = px + 0.5 - from;
	if (on_water(px)) {
		// There is nothing to cut: the law lies on the water as light, which the ripples break up and carry to and fro.
		s.x += floor(2.2 * sin(px.y * 0.85 + u_time * 2.1) + 0.5);
		vec3 w = cut(s);
		float on = heat * w.y * (w.z == 2.0 ? 1.0 : ring_heat);
		float ripple = vnoise(vec2(px.x * 0.085 + u_time * 0.45, px.y * 0.93));
		if (w.x < -1.5 || on < 0.06 || ripple < 0.36) discard;
		COLOR = vec4(law_tone((0.46 + 0.09 * min(w.x, 3.0) + (ripple - 0.6) * 0.30) * on), (w.x > 0.0 ? 0.80 : 0.30) * fade);
	} else {
		vec3 c = cut(s);
		if (c.x < -11.0) discard;
		float live = heat * c.y * (c.z == 2.0 ? 1.0 : ring_heat);
		// The light wanders slowly along the cut; it never blinks.
		float breath = 0.93 + 0.30 * (vnoise(px * 0.060 + vec2(u_time * 0.34, -u_time * 0.19)) - 0.5) + 0.04 * sin(u_time * 1.7);
		vec4 col;
		if (c.x > 0.0) {
			bool wall = cut(s - vec2(0.0, 1.0)).x <= 0.0;
			bool under = !wall && cut(s - vec2(0.0, 2.0)).x <= 0.0;
			bool left = cut(s - vec2(1.0, 0.0)).x <= 0.0;
			float grain = hash21(px) * 0.09 - 0.045;
			float deep = 0.44 + 0.10 * min(c.x, 3.6);
			if (c.z == 1.0) deep = 0.52 + 0.07 * min(c.x, 2.4);
			vec3 stone = vec3(0.36, 0.33, 0.30) + grain * 0.5;
			if (wall) {
				// The far wall, in its own shade; the light in the cut warms it.
				col = vec4(mix(vec3(0.17, 0.145, 0.13), vec3(0.25, 0.12, 0.045), floor(live * 3.0) / 3.0), 1.0);
			} else if ((under && c.z != 1.0) || left) {
				col = vec4(mix(vec3(0.25, 0.225, 0.20), law_tone((deep - 0.20) * live * breath + grain), step(0.06, live)), 1.0);
			} else {
				col = vec4(mix(stone, law_tone(deep * live * breath + grain), step(0.06, live)), 1.0);
			}
		} else {
			bool above = cut(s - vec2(0.0, 1.0)).x > 0.0;
			bool beside = cut(s - vec2(1.0, 0.0)).x > 0.0;
			if (above) {
				col = vec4(mix(vec3(0.97, 0.94, 0.87), vec3(1.0, 0.90, 0.64), live), 0.62);  // the near lip, in the sun
			} else if (beside) {
				col = vec4(mix(vec3(0.93, 0.89, 0.81), vec3(1.0, 0.86, 0.56), live), 0.36);
			} else {
				// Its light on the stones beside it, in steps their joints break up.
				float g = exp(c.x * 0.27) * live * breath + (vnoise(px * 0.31) - 0.5) * 0.10;
				float a = floor(clamp(g, 0.0, 1.0) * 5.0 + 0.30) / 5.0 * (c.z == 1.0 ? 0.0 : 0.40);
				col = vec4(1.0, 0.66, 0.20, a);
			}
		}
		col.a *= fade;
		if (col.a <= 0.012) discard;
		COLOR = col;
	}
}

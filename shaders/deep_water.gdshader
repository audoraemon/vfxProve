// Door to the Deep: a hole broken in the paving, the sea that comes up out of it, and the whirlpool it turns in while it runs back down (torn_ground.gdshaderinc
// has the hole, sea.gdshaderinc the water). On the ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/sea.gdshaderinc"
#include "res://shaders/torn_ground.gdshaderinc"

uniform vec2 middle = vec2(0.0);
// Ground units: how far the water reaches now and at its most, and how far the paving has been wetted.
uniform float reach = 0.0;
uniform float full = 4.0;
uniform float wet = 0.0;
uniform float fade = 1.0;
// 0..1 how hard it turns; the seconds it has turned (they stand still when it does).
uniform float force = 0.0;
uniform float run = 0.0;
varying vec2 v_world;

const float TURN = 0.6;   // radians a second at the rim, faster inside
const float LAP = 2.6;    // seconds until the winding starts afresh
const float WIND = 1.25;
const float CURTAIN = 27.0;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec2 turned(vec2 g, float a) {
	return vec2(g.x * cos(a) + g.y * sin(a), g.y * cos(a) - g.x * sin(a));
}

// Noise drawn out along the way the water runs (`way`, unit long): streaks of one width everywhere, 0..1.
float streaks(vec2 q, vec2 way) {
	float all = 0.0;
	for (int k = -2; k <= 2; k++) all += vnoise((q + way * 0.12 * float(k)) * 10.0);
	return clamp((all / 5.0 - 0.5) * 2.0 + 0.5, 0.0, 1.0);
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(middle);
	vec2 g = to_ground(s);
	float r = length(g);
	if (r > max(max(wet, reach) + 0.5, radius + 1.4)) discard;
	float a = atan(g.y, g.x);
	float n0 = vnoise(g * 2.3 + 11.0);
	float bank = reach * (1.0 + 0.025 * sin(a * 5.0 + u_time * 2.1) + 0.018 * sin(a * 9.0 - u_time * 1.3) + 0.012 * sin(a * 3.0 + u_time * 0.7)) + (n0 - 0.5) * 0.22 * min(reach, 1.0);
	float sh = bank - r;
	vec4 col = vec4(0.0);
	// The hole in the water: its lip is the water's own, smoother than the stones under it.
	float lip = radius * open * (1.0 + 0.10 * (vnoise(turned(g / max(r, 0.01), run * 1.2) * 1.6 + 5.0) - 0.5));
	bool flooded = reach > radius * open + 0.1;
	if (flooded && r < lip) {
		vec2 half_px = vec2(45.25, 22.63) * lip;
		float across = clamp(s.x / half_px.x, -1.0, 1.0);
		float fall = s.y + half_px.y * sqrt(1.0 - across * across);
		// The water that goes over the far lip and down the wall, its left side in shade, its right side lit.
		float streak = vnoise(vec2((across * 1.45 - run * 0.55) * 9.0, fall * 0.055 - u_time * 2.6)) * 0.6 + vnoise(vec2((across * 1.45 - run * 0.55) * 21.0, fall * 0.11 - u_time * 4.4)) * 0.4;
		float v = 0.74 - 0.80 * fall / CURTAIN + (streak - 0.5) * 0.75 + 0.18 * across;
		v *= mix(0.55, 1.0, force);
		if (fall < CURTAIN * (0.75 + 0.5 * streak)) {
			col = vec4(streak > 0.66 && fall < 17.0 ? foam_tone(0.62 - fall * 0.034) : sea_tone(clamp(v, 0.0, 0.86), s), 1.0);
		} else {
			// Far down: black, with a last turning gleam.
			float gleam = vnoise(turned(g, run * 2.6 + r * 2.0) * vec2(4.0, 9.0));
			col = vec4(gleam > 0.74 ? SEA_DEEP : (gleam > 0.6 ? SEA_BLACK * 0.75 : SEA_BLACK * 0.32), 1.0);
		}
		if (fall < 2.0) col.rgb = streak > 0.60 ? FOAM_MID : (streak > 0.40 ? SEA_LIT : SEA_GLASS);
	} else if (sh > 0.0) {
		// Two windings of the same water, one fading in while the other has wound itself up.
		float lead = min(full / max(r, 0.2) - 1.0, 3.5);
		float inward = log(full / max(r, 0.2));
		float n = 0.0;
		float arm = 0.0;
		float st = 0.0;
		vec2 out_dir = g / max(r, 0.01);
		vec2 way = normalize(vec2(-out_dir.y, out_dir.x) - out_dir * 0.55);
		float all = 0.0;
		for (int i = 0; i < 2; i++) {
			float age = fract(run / LAP + 0.5 * float(i));
			float w = sin(3.14159 * age);
			w *= w;
			float ahead = TURN * (run + lead * (age - 0.5) * LAP);
			vec2 q = turned(g, ahead) * exp(0.30 * (age - 0.5)) + 13.0 * float(i);
			n += w * (vnoise(q * 2.6) * 0.62 + vnoise(q * 6.3) * 0.38);
			arm += w * cos(4.0 * (a - ahead - WIND * inward) + 3.14159 * float(i));
			st += w * streaks(q, turned(way, ahead));
			all += w;
		}
		n /= all;
		arm /= all;
		st /= all;
		float sink = 1.0 - smoothstep(lip, lip + 1.45, r);
		sink *= sink * step(0.05, open);
		vec2 up_left = normalize(vec2(-0.62, -0.78));
		float v = 0.37 + (n - 0.5) * 0.62 + (st - 0.5) * 0.50 * (0.35 + 0.65 * force) + arm * 0.07 * force;
		v += sink * (0.46 * dot(-normalize(s + 0.001), up_left) - 0.10);
		v += 0.10 * (1.0 - smoothstep(0.0, 0.7, sh));
		// A swell that closes on the hole, lit on the side that faces the light.
		float swell = r - mix(full, lip, fract(run / 1.5));
		if (abs(swell) < 0.07) v += 0.13 * force * (swell > 0.0 ? 1.0 : -1.0) * -dot(normalize(s + 0.001), up_left);
		v -= 0.10 * night;
		col = vec4(sea_tone(clamp(v, 0.0, 0.92), s), mix(0.66, 0.96, smoothstep(0.0, 0.65, sh)));
		float turned_to_light = dot(-normalize(s + 0.001), up_left);
		float froth = st + arm * 0.07 + (n - 0.5) * 0.35 + 0.10 * sink;
		if (force > 0.0 && froth > mix(1.1, 0.80, force)) col = vec4(foam_tone(0.30 + (froth - 0.80) * 2.2 + 0.25 * sink * turned_to_light), 0.95);
		// It thins to glass where it bends over the lip, with froth in it, lit on the side that leans to the light.
		if (open > 0.05 && r - lip < 0.05 + 0.10 * n) {
			float lit = 0.62 + 0.26 * turned_to_light + (st - 0.5) * 0.5;
			col = vec4(st > 0.62 ? foam_tone(0.45 + 0.35 * turned_to_light) : sea_tone(clamp(lit, 0.0, 0.95), s), 1.0);
		}
		// The edge on the paving: a torn line of froth.
		if (sh < 0.03 + 0.12 * n && st + n > 0.92) col = vec4(foam_tone(0.1 + n * 0.8), 0.80);
		else if (abs(sh - 0.34 - 0.2 * n0) < 0.028 && st > 0.52) col = vec4(FOAM_SHADE, 0.62);
	} else {
		bool deep;
		float fall;
		if (r < radius + 1.3) {
			col = torn(s, deep, fall);
			if (deep) {
				float gleam = vnoise(vec2(s.x * 0.09 + u_time * 1.4, s.y * 0.22));
				col = vec4(gleam > 0.68 ? SEA_DARK : (gleam > 0.45 ? SEA_DEEP : SEA_BLACK * 0.6), 1.0);
			}
		}
		float damp = wet + (n0 - 0.5) * 0.5 - r;
		if (damp > 0.0 && col.a < 0.5) {
			float pud = vnoise(g * 3.1 + 3.0);
			col = pud > 0.70 ? vec4(0.20, 0.27, 0.34, 0.50) : vec4(0.055, 0.060, 0.095, damp > 0.12 ? 0.46 : 0.28);
		}
	}
	col.rgb *= mix(vec3(1.0), vec3(0.74, 0.80, 0.98), night);
	col.a *= fade;
	if (col.a <= 0.012) discard;
	COLOR = col;
}

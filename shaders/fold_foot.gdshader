// The ground under the Folded Ward. fold 0: where its wall stands, the paving creased along the square's edge, and the shadow the wall casts. fold above 0
// (Pocket Square): the square's own paving drawn together in pleats to a slit down its middle, and let out again. On the ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 middle = vec2(0.0);
uniform float half_side = 3.0;
// px the wall stands now.
uniform float tall = 0.0;
uniform float shown = 1.0;
uniform bool pocket = false;
uniform float fold = 0.0;
uniform vec3 tones[5];
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec2 to_ground(vec2 s) {
	return vec2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0);
}

float outside(vec2 g) {
	return max(abs(g.x), abs(g.y)) - half_side;
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(middle);
	vec2 g = to_ground(s);
	vec4 col = vec4(0.0);
	if (!pocket) {
		float d = outside(g) + (vnoise(s * 0.21) - 0.5) * 0.05;
		// The wall's shadow, the way the houses' fall.
		vec2 to_light = to_ground(vec2(-0.62, -0.22)) * tall;
		bool shade = false;
		for (int i = 1; i <= 3; i++) {
			if ((outside(g + to_light * float(i) / 3.0) > 0.0) != (outside(g) > 0.0)) shade = true;
		}
		if (shade) col = vec4(0.07, 0.05, 0.13, 0.30);
		if (abs(d) < 0.16) {
			// Stones pushed up along the crease: lit on the upper left, dark in the crease itself.
			float up = vnoise(s * vec2(0.17, 0.3) + 4.0);
			col = abs(d) < 0.035 ? vec4(tones[0] * 0.5, 0.85) : (up > 0.52 ? vec4(tones[3], 0.34) : vec4(0.08, 0.06, 0.10, 0.36));
		}
		col.a *= shown;
	} else if (abs(g.y) < half_side && fold > 0.0) {
		float w = half_side * max(1.0 - fold, 0.035);
		float rag = 0.05 * (vnoise(vec2(g.y * 6.0, 2.0)) - 0.5) + 0.06 * fold * sin(g.y * 5.0);
		float x = g.x - rag;
		if (abs(x) < w) {
			float was = x / w * half_side;
			// The paving that lay there, seen folded.
			vec2 px_move = vec2(was - x) * vec2(32.0, 16.0);
			vec2 per = vec2(dFdx(v_world.x), dFdy(v_world.y));
			vec3 ground = texture(screen_tex, SCREEN_UV + round(px_move / max(per, vec2(0.0001))) * SCREEN_PIXEL_SIZE).rgb;
			float k = fract(was * 1.35 + 0.12 * vnoise(vec2(g.y * 2.0, was)));
			float steep = smoothstep(0.0, 0.5, fold);
			float light = k < 0.30 ? 1.02 : (k < 0.52 ? 1.14 : (k < 0.72 ? 0.80 : (k < 0.93 ? 0.64 : 0.46)));
			light = mix(1.0, light, steep);
			col = vec4(min(mix(ground, ground * tones[2] * 2.0, 0.35 * steep) * light, vec3(0.86)), 1.0);
		} else if (abs(x) < w + 0.10) {
			col = vec4(0.06, 0.04, 0.10, 0.5);
		}
		// The slit it is folded into: dark, with the light of the fold on its lips.
		float slit = 0.10 * smoothstep(0.75, 1.0, fold) * (0.8 + 0.2 * sin(u_time * 5.0)) * smoothstep(0.0, 0.5, half_side - abs(g.y));
		if (abs(x) < slit) col = vec4(abs(x) < slit * 0.45 ? tones[4] : tones[3], 1.0);
		else if (slit > 0.0 && abs(x) < slit + 0.14) col = vec4(mix(col.rgb, tones[2], 0.65), max(col.a, 0.85));
		col.a *= shown;
	}
	if (col.a <= 0.012) discard;
	COLOR = col;
}

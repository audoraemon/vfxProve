// Hellmouth Spark: the paving breaks open over a burning throat (torn_ground.gdshaderinc has the hole). On the ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/torn_ground.gdshaderinc"

uniform vec2 middle = vec2(0.0);
uniform float fade = 1.0;
// 0..1 how fiercely it burns now.
uniform float fierce = 0.5;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(middle);
	float r = length(to_ground(s));
	if (r > radius + 1.3) discard;
	bool deep;
	float fall;
	vec4 col = torn(s, deep, fall);
	if (deep) {
		vec2 q = vec2(s.x * 0.075, s.y * 0.15);
		q += (vec2(vnoise(q * 1.3 + vec2(0.0, u_time * 0.9)), vnoise(q * 1.3 + vec2(9.0, u_time * 0.7))) - 0.5) * 1.6;
		float n = vnoise(q + vec2(0.0, u_time * 1.1)) * 0.6 + vnoise(q * 2.6 + vec2(4.0, u_time * 2.3)) * 0.4;
		// Darker under the far lip, brightest where the fire comes up.
		float v = 0.30 + 0.34 * (1.0 - smoothstep(0.1, 1.0, r / max(radius * open, 0.01))) + (n - 0.5) * 0.85 + 0.12 * fierce;
		v -= 0.22 * (1.0 - smoothstep(0.0, 16.0, fall));
		col = vec4(fire_tone(clamp(v, 0.05, 0.84)), 1.0);
	}
	col.a *= fade;
	if (col.a <= 0.012) discard;
	COLOR = col;
}

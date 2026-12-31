// Doors of the Dead: hoarfrost that settles in the joints of whatever ground is there, low fog that pours out of the open doors and lies on the street, and the
// other side's light through each doorway. On the ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 middle = vec2(0.0);
uniform float radius = 7.0;
// 0..1: how far out the cold has come; how much of all this shows.
uniform float progress = 0.0;
uniform float fade = 1.0;
uniform float night = 0.0;
// The open doors: xy ground units from the middle, z the angle they face, w how far open.
uniform vec4 doors[32];
uniform int door_count = 0;
varying vec2 v_world;

const vec3 SPIRIT = vec3(0.50, 0.86, 0.72);

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec2 to_ground(vec2 s) {
	return vec2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0);
}

float lum(vec3 c) {
	return dot(c, vec3(0.35, 0.5, 0.15));
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(middle);
	vec2 g = to_ground(s);
	float r = length(g);
	float n = vnoise(g * 1.1 + 3.0) * 0.6 + vnoise(g * 2.7 + 8.0) * 0.4;
	float front = radius * progress * (0.80 + 0.40 * n) - r;
	if (front < 0.0 || fade <= 0.0) discard;
	float near = 0.0;
	float light = 0.0;
	vec2 flow = vec2(0.0);
	for (int i = 0; i < door_count; i++) {
		vec2 d = g - doors[i].xy;
		if (dot(d, d) > 12.0) continue;
		vec2 out_dir = vec2(cos(doors[i].z), sin(doors[i].z));
		float ahead = dot(d, out_dir);
		float beside = dot(d, vec2(-out_dir.y, out_dir.x));
		float here = doors[i].w * exp(-(beside * beside * 0.55 + (ahead - 0.9) * (ahead - 0.9) * 0.30));
		near = max(near, here);
		flow += out_dir * here;
		if (ahead > 0.0 && ahead < 2.4 && abs(beside) < 0.24 + 0.24 * ahead) {
			light = max(light, doors[i].w * (1.0 - ahead / 2.4));
		}
	}
	// The ground itself says where its joints and hollows are: what is darker than what lies round it.
	vec2 per = SCREEN_PIXEL_SIZE / max(vec2(abs(dFdx(v_world.x)), abs(dFdy(v_world.y))), vec2(0.0001));
	vec2 at = SCREEN_UV + (floor(v_world) + 0.5 - v_world) * per;
	vec3 here_c = texture(screen_tex, at).rgb;
	float round_l = (lum(texture(screen_tex, at + vec2(2.0, 0.0) * per).rgb) + lum(texture(screen_tex, at - vec2(2.0, 0.0) * per).rgb)
		+ lum(texture(screen_tex, at + vec2(0.0, 2.0) * per).rgb) + lum(texture(screen_tex, at - vec2(0.0, 2.0) * per).rgb)) * 0.25;
	float hollow = (round_l - lum(here_c)) / max(round_l, 0.05);
	float cold = clamp(front * 1.4, 0.0, 1.0) * (0.42 + 0.75 * near) + (n - 0.5) * 0.9;
	vec4 col = vec4(0.0);
	vec3 rime = mix(vec3(0.86, 0.91, 0.93), vec3(0.70, 0.80, 0.94), night);
	if (cold > 0.12 && hollow > 0.17 - 0.10 * cold) {
		col = vec4(rime, cold > 0.55 ? 0.88 : 0.58);
	} else if (cold > 0.42) {
		float star = lattice(ivec2(floor(v_world)));
		col = star > 0.90 ? vec4(rime * 1.05, 0.72) : vec4(rime * vec3(0.80, 0.90, 1.0), cold > 0.70 ? 0.34 : 0.20);
	}
	// The light that falls out of a doorway, in its own shape.
	if (light > 0.0) {
		float step_l = floor(light * 4.0 + 0.8) / 4.0;
		float a = 0.42 * step_l;
		col = vec4(mix(col.rgb, SPIRIT * mix(0.95, 0.75, night), a / max(a + col.a * (1.0 - a), 0.001)), a + col.a * (1.0 - a));
	}
	// Low fog: heaped by the doors, in shreds elsewhere, sliding away from where it came (two carryings of it, one fading in as the other has gone its way).
	float heap = 0.0;
	float up = 0.0;
	for (int i = 0; i < 2; i++) {
		float k = fract(u_time / 5.0 + 0.5 * float(i));
		vec2 q = g - flow * (k - 0.5) * 2.0 - vec2(u_time * 0.10, u_time * 0.03) + 9.0 * float(i);
		float w = 1.0 - abs(2.0 * k - 1.0);
		heap += w * (vnoise(q * 1.5) * 0.58 + vnoise(q * 3.6 + 5.0) * 0.42);
		up += w * (vnoise(q * 1.5 - 0.15) * 0.58 + vnoise(q * 3.6 + 4.64) * 0.42);
	}
	// (Two that are blended lie closer to the middle: drawn apart again, with a fine grain on both.)
	float grain = (vnoise(g * 9.0 - vec2(u_time * 0.5, 0.0)) - 0.5) * 0.16;
	float lit = (heap - up) * 1.3;  // the side of a heap that faces the light
	heap = (heap - 0.5) * 1.35 + 0.5 + grain;
	float fog = heap + near * 0.40 - 0.64 + 0.12 * clamp(front, 0.0, 1.0);
	if (fog > 0.0) {
		vec3 mist = lit > 0.03 ? vec3(0.90, 0.94, 0.95) : (lit > -0.04 ? vec3(0.78, 0.85, 0.88) : vec3(0.63, 0.72, 0.78));
		mist = mix(mist, mist * vec3(0.86, 1.0, 0.95), clamp(near * 1.2, 0.0, 1.0));
		mist *= mix(vec3(1.0), vec3(0.68, 0.78, 0.94), night);
		float a = fog > 0.24 ? 0.70 : (fog > 0.13 ? 0.52 : (fog > 0.05 ? 0.34 : 0.17));
		float all = a + col.a * (1.0 - a);
		col = vec4(mix(col.rgb, mist, a / max(all, 0.001)), all);
	}
	col.a *= fade;
	if (col.a <= 0.012) discard;
	COLOR = col;
}

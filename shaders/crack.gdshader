// Cracks in the paving (CrackNet), from a mask drawn once: R how far along the crack a pixel lies (0-1 of its reach), G how wide the crack is
// there, A inside. The far lip's broken stone shows under its upper edge, the deep glows between and cools, the lips catch its light.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform float front = 0.0;
uniform float heat = 1.0;
uniform float hot = 0.0;
uniform float charge = 0.0;
uniform float fade = 1.0;

#define OPEN(at) (texture(TEXTURE, at).a > 0.5 && texture(TEXTURE, at).r <= front)

void fragment() {
	vec2 one = TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(UV / one);
	vec2 uv = (cell + 0.5) * one;
	vec4 m = texture(TEXTURE, uv);
	if (m.a > 0.5 && m.r <= front) {
		bool up = OPEN(uv - vec2(0.0, one.y));
		bool up2 = OPEN(uv - vec2(0.0, 2.0 * one.y));
		bool side = OPEN(uv - vec2(one.x, 0.0)) && OPEN(uv + vec2(one.x, 0.0));
		bool down = OPEN(uv + vec2(0.0, one.y));
		float flow = vnoise(cell * 0.16 + vec2(u_time * 0.35, -u_time * 0.2)) * 0.65 + vnoise(cell * 0.42 - u_time * 0.5) * 0.35;
		float young = clamp(1.0 - (front - m.r) * 9.0, 0.0, 1.0) * hot;
		float glow = heat * (0.42 + 0.50 * m.g) * (0.55 + 0.75 * flow) + young * 0.35;
		vec4 c;
		if (!up && down) {
			c = vec4(vec3(0.27, 0.225, 0.20) + vec3(0.30, 0.10, 0.02) * floor(heat * 3.0) / 3.0, 1.0);  // the broken edge of the paving
		} else if (up && up2 && side && down) {
			c = vec4(fire_tone(glow), 1.0);
		} else {
			c = vec4(fire_tone(glow * 0.60 - 0.05) * (0.45 + 0.55 * heat), 1.0);
		}
		float zap = step(0.5, hash21(vec2(floor(m.r * 40.0), floor(u_time * 14.0))));
		c.rgb = mix(c.rgb, vec3(0.72, 0.86, 1.0), charge * (0.1 + 0.35 * zap) * (up && down ? 1.0 : 0.4));
		COLOR = vec4(c.rgb, fade);
	} else {
		// The light of the deep on the paving beside it.
		float near = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = TAU * float(i) / 8.0;
			vec2 off = vec2(cos(a), sin(a) * 0.5) * one;
			vec4 q = texture(TEXTURE, uv + off * 2.6);
			near += (q.a > 0.5 && q.r <= front) ? 0.5 + 0.5 * q.g : 0.0;
			q = texture(TEXTURE, uv + off * 6.0);
			near += (q.a > 0.5 && q.r <= front) ? 0.4 * q.g : 0.0;
		}
		float a = floor(min(near * 0.30, 1.0) * 5.0 + 0.4) / 5.0 * 0.42 * clamp(heat * 1.4 - 0.2, 0.0, 1.0) * fade;
		if (a <= 0.01) discard;
		COLOR = vec4(mix(vec3(0.95, 0.38, 0.08), vec3(0.5, 0.7, 1.0), charge), a);
	}
}

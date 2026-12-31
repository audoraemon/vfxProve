// A will-o'-the-wisp: a cold flame of marsh gas that burns over the ground with nothing under it. A pale heart low in it, a green body, and a thin
// skin that licks upward and trails behind when the light moves. Whole art pixels, four tones.
shader_type canvas_item;
render_mode blend_premul_alpha;
#include "res://shaders/common.gdshaderinc"

uniform vec2 size_px = vec2(40.0, 52.0);
uniform float tall = 26.0;
uniform float wide = 6.0;
uniform float fade = 1.0;
// By night the town's darkness is laid over the flame as well: this much of it is given back.
uniform float bright = 1.0;
// px its tip trails across the screen and down it.
uniform vec2 lean = vec2(0.0);
uniform vec4 pale : source_color = vec4(0.80, 0.97, 0.90, 1.0);
uniform vec4 body : source_color = vec4(0.62, 0.91, 0.816, 1.0);
uniform vec4 skin : source_color = vec4(0.36, 0.72, 0.66, 1.0);
uniform vec4 deep_skin : source_color = vec4(0.165, 0.416, 0.416, 1.0);

void fragment() {
	vec2 s = floor(UV * size_px) + 0.5;
	vec2 p = vec2(s.x - floor(size_px.x * 0.5), size_px.y - 12.0 - s.y);  // from its foot, y up
	float t = u_time;
	float high = tall * (0.82 + 0.36 * vnoise(vec2(t * 2.7, 4.0))) * (0.35 + 0.65 * fade);
	float up = p.y - lean.y * 0.4;
	float h = up / high;
	if (h < 0.0 || h > 1.0) discard;
	float x = p.x - (vnoise(vec2(up * 0.11 - t * 2.3, 3.1)) - 0.5) * 10.0 * h - lean.x * h * h;
	// A drop: round at the foot, drawn out to a tip.
	float w = wide * 2.05 * sqrt(h) * pow(1.0 - h, 0.85) + 0.4;
	float v = 1.0 - abs(x) / w;
	// The gas tears as it rises.
	v -= (vnoise(vec2(x * 0.30 + 7.0, up * 0.20 - t * 4.6)) * 0.95 - 0.18) * smoothstep(0.15, 1.0, h);
	// The heart sits low, a little to the light's own left.
	float heart = 1.0 - length(vec2((x + 0.6) / (wide * 0.52), (h - 0.24) / 0.17));
	if (v <= 0.0) discard;
	vec3 col = deep_skin.rgb;
	float a = 0.42;
	if (v > 0.22) { col = skin.rgb; a = 0.62; }
	if (v > 0.52) { col = body.rgb; a = 0.80; }
	if (heart > 0.0) { col = pale.rgb; a = 0.90; }
	// Blue at the very foot, where gas burns first.
	if (h < 0.10 && heart <= 0.0) col = mix(col, vec3(0.24, 0.46, 0.80), 0.6);
	a *= fade;
	COLOR = vec4(min(col * bright, vec3(1.0)) * a, a * 0.80);
}

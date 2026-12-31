// The shadows of storm clouds over the whole town (Wrath of the Sky): two layers that drift, thickening from `cover` 0 (clear) to 1 (hardly a gap),
// in a few soft steps on whole art pixels, their edges torn; sheet lightning in the cloud (`flicker`) lifts them. And the storm's hard rain. The quad hangs over the map
// in world space, and the edge fades toward the quad's rim.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform vec4 dark : source_color = vec4(0.035, 0.045, 0.10, 1.0);
uniform float cover = 0.0;
uniform float flicker = 0.0;
// How dark the shadows are; less by night, so people can still be seen.
uniform float deep = 0.38;
// The storm's own hard rain, in front of the town's.
uniform float rain = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// One curtain of rain: streaks `tall` px long, one in a column `gap` px wide, falling `fast` px a second on a slant.
float curtain(vec2 s, float gap, float tall, float fast, float salt) {
	float col = floor((s.x + s.y * 0.24) / gap);
	float at = hash21(vec2(col, salt));
	float inside = mod(floor(s.x + s.y * 0.24), gap);
	float span = tall * 9.0;
	float y = s.y - u_time * fast * (0.85 + 0.3 * at) + at * 900.0;
	float drop = hash21(vec2(col, floor(y / span) + salt));
	return step(mod(y, span), tall * (0.6 + 0.8 * drop)) * step(abs(inside - floor(at * gap)), 0.5) * step(drop, 0.8);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float rim = 1.0 - smoothstep(0.55, 1.0, max(abs(p.x), abs(p.y)));
	vec2 q = floor(v_world) * vec2(1.0, 2.0) * 0.0042;
	float cloud = vnoise(q - vec2(u_time * 0.16, u_time * 0.05)) * 0.55 + vnoise(q * 2.3 - vec2(u_time * 0.30, u_time * 0.07) + 7.0) * 0.30
		+ vnoise(q * 6.0 - vec2(u_time * 0.5, 0.0) + 3.0) * 0.15;
	float v = smoothstep(0.86 - cover * 0.62, 1.06 - cover * 0.40, cloud) * rim * cover;
	v = floor(v * 9.0 + 0.35 * vnoise(floor(v_world) * 0.35)) / 9.0;
	vec4 col = vec4(dark.rgb, v * deep * (1.0 - 0.75 * flicker));
	if (rain > 0.0) {
		vec2 s = floor(v_world);
		float near = curtain(s, 23.0, 19.0, 760.0, 1.0);
		float far = max(curtain(s, 13.0, 11.0, 560.0, 5.0), curtain(s, 17.0, 9.0, 500.0, 8.0));
		float a = max(near * 0.50, far * 0.30) * rain * rim;
		// (over the cloud's shadow)
		col = vec4(mix(col.rgb * col.a, vec3(0.70, 0.78, 0.90), a) / max(col.a + a * (1.0 - col.a), 0.001), col.a + a * (1.0 - col.a));
	}
	if (col.a <= 0.01) discard;
	COLOR = col;
}

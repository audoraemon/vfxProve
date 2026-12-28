// One bank of a dawn's thick mist (TownMist.lay_banks()): a strip standing on the ground line `row` (world px), y-sorted among the houses, so that
// it hides the feet of what stands behind it and what stands before it hides it. Drifting noise, thickest at the ground, cut into dithered steps of
// world pixels like the mist on the ground (town_mist.gdshader).
shader_type canvas_item;

uniform vec4 mist_col : source_color = vec4(0.9, 0.92, 0.95, 0.3);
uniform vec4 zone = vec4(0.0);
uniform float edge_fade = 1.6;
uniform float row = 0.0;
uniform float tall = 86.0;
uniform float below = 12.0;
uniform float cell = 2.0;
uniform float scale = 104.0;
uniform vec2 drift = vec2(5.0, 0.0);
varying vec2 wpos;

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int b[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(b[i.y * 4 + i.x]) + 0.5) / 16.0;
}

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) * (1.0 / 4294967295.0);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(wpos / cell) * cell;
	float h = row - p.y;  // px over the ground line
	// Where its foot stands on the ground (Iso: x = (gx - gy) * 32, y = (gx + gy) * 16).
	float a = p.x / 32.0;
	float b = row / 16.0;
	vec2 g = vec2(a + b, b - a) * 0.5;
	float e = min(min(g.x - zone.x, zone.x + zone.z - g.x), min(g.y - zone.y, zone.y + zone.w - g.y));
	float m = clamp(e / edge_fade, 0.0, 1.0);
	// Every bank drifts at its own pace, so that no two rows show the same cloud.
	vec2 q = vec2(p.x, h * 1.7) + drift * TIME * (0.7 + 0.6 * hash(vec2(floor(row), 3.0))) + vec2(row * 7.3, row * 1.9);
	float n = 0.62 * vnoise(q / scale) + 0.38 * vnoise(q / (scale * 0.36) + vec2(17.0, 5.0));
	float up = tall * (0.2 + 1.05 * n);
	float v = smoothstep(-below, 2.0, h) * (1.0 - smoothstep(up * 0.12, up, h)) * (0.1 + 0.9 * smoothstep(0.32, 0.62, n)) * m;
	float level = floor(v * 8.0 + bayer4(floor(wpos))) / 8.0;
	COLOR = vec4(mist_col.rgb, min(level, 1.0) * mist_col.a);
}

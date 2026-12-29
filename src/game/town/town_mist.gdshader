// The mist of the DAY and NIGHT looks (TownMist): drifting value noise, snapped to a grid of world pixels and cut into a
// few hard alpha steps, so it stays crisp pixel art (no blur, no smooth gradient). A ring zone thins toward the town
// (keep_out, keep_out2: ground rects, and `fade` units out from them); a water zone thins toward its own edges (zone, edge_fade).
shader_type canvas_item;

uniform vec4 mist_col : source_color = vec4(0.9, 0.9, 0.9, 0.4);
uniform vec4 keep_out = vec4(0.0);
uniform vec4 keep_out2 = vec4(0.0);
uniform float fade = 5.0;
uniform vec4 zone = vec4(0.0);
uniform float edge_fade = 0.0;
uniform float cell = 3.0;
uniform float scale = 90.0;
uniform vec2 drift = vec2(7.0, 2.5);
uniform float steps = 3.0;
uniform float floor_level = 0.28;
// DAY's soft mist volumes: 0 = `steps` hard alpha steps; 1 = a soft edge, its alpha stepped through a 4x4 Bayer dither of
// world pixels (8 levels), so it is thick and soft-edged and still crisp pixel art.
uniform float dither = 0.0;
// CleanAir: the alpha steps of the dithered mist, and 1 = long flat banks lying along the ground instead of round clouds.
uniform float levels = 8.0;
uniform float flat_banks = 0.0;

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int b[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(b[i.y * 4 + i.x]) + 0.5) / 16.0;
}

varying vec2 wpos;
// The living water (TownWater, TownRelief.on()): the mist thins out toward the water it is cut along (ground rects), and its noise is made of
// whole numbers: with sin() two squares could work out the same corner differently, and the square showed as an edge.
uniform bool real = false;
uniform vec4 water[6];
uniform int waters = 0;


float hash(vec2 p) {
	if (!real) {
		return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
	}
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
	vec2 q = p + drift * TIME;
	if (flat_banks > 0.5) {
		q = vec2(q.x * 0.42, q.y * 1.5) + vec2(0.0, 26.0 * vnoise(q / 170.0));
	}
	float n = 0.62 * vnoise(q / scale) + 0.38 * vnoise(q / (scale * 0.37) + vec2(17.0, 5.0));
	// Ground units from world pixels (Iso: x = (gx - gy) * 32, y = (gx + gy) * 16).
	float a = p.x / 32.0;
	float b = p.y / 16.0;
	vec2 g = vec2(a + b, b - a) * 0.5;
	float m = 1.0;
	if (keep_out.z > 0.0) {
		vec2 dd = max(max(keep_out.xy - g, g - (keep_out.xy + keep_out.zw)), vec2(0.0));
		m *= clamp(max(dd.x, dd.y) / fade, 0.0, 1.0);
	}
	if (keep_out2.z > 0.0) {
		vec2 dd = max(max(keep_out2.xy - g, g - (keep_out2.xy + keep_out2.zw)), vec2(0.0));
		m *= clamp(max(dd.x, dd.y) / fade, 0.0, 1.0);
	}
	if (zone.z > 0.0 && edge_fade > 0.0) {
		float e = min(min(g.x - zone.x, zone.x + zone.z - g.x), min(g.y - zone.y, zone.y + zone.w - g.y));
		m *= clamp(e / edge_fade, 0.0, 1.0);
	}
	for (int i = 0; i < waters; i++) {
		vec2 dd = max(max(water[i].xy - g, g - water[i].zw), vec2(0.0));
		m *= smoothstep(0.0, 1.0, length(dd) / 2.4);
	}
	float v = clamp((n * (0.55 + 0.45 * m) - floor_level) / (1.0 - floor_level), 0.0, 0.999) * m;
	float level = floor(v * (steps + 1.0)) / steps;
	if (dither > 0.5) {
		float soft = smoothstep(0.0, 0.85, v);
		level = floor(soft * levels + bayer4(floor(wpos))) / levels;
	}
	COLOR = vec4(mist_col.rgb, min(level, 1.0) * mist_col.a);
}

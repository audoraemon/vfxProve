// A chimney's smoke in the DAY and NIGHT looks (ChimneySmoke): one still quad a chimney, the plume drawn in it pixel by pixel. It leaves
// the chimney narrow and thick, bends over with the wind, spreads, and breaks into rags. Colour: r the chimney's own phase, g how much
// smoke (House Life's level), b how high it goes. UV: px from the chimney's mouth, x to the right and y up.
shader_type canvas_item;
render_mode unshaded;

global uniform float idle_time;
uniform float night = 0.0;
uniform float ambient = 1.0;
varying vec3 own;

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

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int b[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(b[i.y * 4 + i.x]) + 0.5) / 16.0;
}

void vertex() {
	own = COLOR.rgb;
}

void fragment() {
	vec2 p = floor(UV);
	float seed = own.r * 97.0;
	float tall = own.b * 80.0;
	float h = p.y / tall;
	COLOR = vec4(0.0);
	if (h >= 0.0 && h < 1.0) {
		// The wind takes it over; the whole plume swings slowly, more the higher it is.
		float bend = 25.0 * h * h + (vnoise(vec2(seed, p.y / 15.0 - idle_time * 0.55)) - 0.5) * 13.0 * h + sin(idle_time * 0.35 + seed) * 5.0 * h;
		float wide = 2.3 + 9.5 * pow(h, 0.8);
		float x = (p.x - bend) / wide;
		vec2 up = vec2(p.x - bend * 0.5, p.y - idle_time * 12.0);
		float rag = 0.62 * vnoise(up / vec2(6.0, 7.0) + seed) + 0.38 * vnoise(up / vec2(2.7, 3.2) + seed * 1.7);
		float thick = (1.0 - x * x) * (1.35 - 0.75 * h) + (rag - 0.52) * (0.7 + 2.0 * h);
		float a = clamp(thick, 0.0, 1.0) * (1.0 - h * h) * own.g;
		a = floor(a * 5.0 + bayer4(p)) / 5.0;
		if (a > 0.0) {
			// Lit from the upper left; its right side and its underside lie in its own shade.
			float lit = clamp(0.62 - 0.42 * x + (rag - 0.5) * 0.9, 0.0, 1.0);
			lit = floor(lit * 3.0 + 0.5) / 3.0;
			vec3 day = mix(vec3(0.50, 0.49, 0.53), vec3(0.88, 0.86, 0.83), lit);
			vec3 dark = mix(vec3(0.62, 0.68, 0.82), vec3(0.95, 0.99, 1.0), lit);
			COLOR = vec4(mix(day, dark, night) * ambient, min(a, 1.0) * mix(0.80, 0.62, night));
		}
	}
}

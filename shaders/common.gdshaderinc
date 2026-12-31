// Shared helpers for pixel VFX shaders.
uniform float u_time = 0.0;

// The UV at the middle of the art pixel a fragment lies in, so an effect keeps one pixel size at any zoom, on the ground too. `world` is the
// fragment's place in the world: a varying set in vertex() to (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy.
#define ART_UV(uv, world) (uv + mat2(dFdx(uv), dFdy(uv)) * (inverse(mat2(dFdx(world), dFdy(world))) * (floor(world) + 0.5 - world)))

// Fire's tones, one table for every flame, jet and melt (the bake tool's FIRE): soot-red, dull red, red, orange, amber, yellow, pale, white-hot.
vec3 fire_tone(float v) {
	int i = int(clamp(v, 0.0, 0.999) * 8.0);
	if (i == 0) return vec3(0.20, 0.09, 0.06);
	if (i == 1) return vec3(0.43, 0.12, 0.04);
	if (i == 2) return vec3(0.70, 0.20, 0.04);
	if (i == 3) return vec3(0.89, 0.36, 0.06);
	if (i == 4) return vec3(0.98, 0.55, 0.12);
	if (i == 5) return vec3(1.00, 0.73, 0.26);
	if (i == 6) return vec3(1.00, 0.87, 0.50);
	return vec3(1.00, 0.98, 0.86);
}

// Palette ramp, darkest (c0) to brightest (c4).
uniform vec4 c0 : source_color = vec4(0.35, 0.04, 0.03, 0.55);
uniform vec4 c1 : source_color = vec4(0.70, 0.14, 0.06, 1.0);
uniform vec4 c2 : source_color = vec4(1.00, 0.42, 0.10, 1.0);
uniform vec4 c3 : source_color = vec4(1.00, 0.76, 0.29, 1.0);
uniform vec4 c4 : source_color = vec4(1.00, 0.96, 0.85, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// 0..1 for a whole cell. Worked out in whole numbers: a corner must come out the same from each of the four cells that share
// it. hash21 does not promise that (one rounding step apart it is another number), and fast noise then showed hard lines.
float lattice(ivec2 i) {
	uvec2 q = uvec2(i) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	return float(n >> 8u) / 16777216.0;
}

float vnoise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = p - floor(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = lattice(i);
	float b = lattice(i + ivec2(1, 0));
	float c = lattice(i + ivec2(0, 1));
	float d = lattice(i + ivec2(1, 1));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

float bayer4(vec2 fc) {
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	int x = int(mod(fc.x, 4.0));
	int y = int(mod(fc.y, 4.0));
	return (m[x + y * 4] + 0.5) / 16.0;
}

// Quantize 0..1 into `steps` levels.
float quant(float v, float steps) {
	return clamp(floor(v * steps + 0.5) / steps, 0.0, 1.0);
}

// Quantize with ordered dithering (pixel-art gradients).
float quant_d(float v, float steps, vec2 fc) {
	return clamp(floor(v * steps + bayer4(fc)) / steps, 0.0, 1.0);
}

// Map a 5-step quantized value to the palette. q == 0 is transparent.
vec4 ramp5(float q) {
	int i = int(round(q * 5.0));
	if (i <= 0) return vec4(0.0);
	if (i == 1) return c0;
	if (i == 2) return c1;
	if (i == 3) return c2;
	if (i == 4) return c3;
	return c4;
}

// Two numbers 0..1 for a whole cell `p`.
vec2 hash22c(vec2 p) {
	ivec2 i = ivec2(round(p));
	return vec2(lattice(i), lattice(i + ivec2(101, -57)));
}

// Cellular (Worley) border distance: small along cell borders. `t` animates the cell points.
float cell_edge(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.5 + 0.4 * sin(t * 0.8 + 6.2831 * hash22c(i + g));
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < f1) {
				f2 = f1;
				f1 = d;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return sqrt(f2) - sqrt(f1);
}

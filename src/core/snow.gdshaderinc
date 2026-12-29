// Snow lying on what stands (TownAir; docs/superpowers/specs/2026-12-30-weather.md). snow_lies 0-1 is one number for the whole picture: 0 costs
// a comparison and nothing else. Three tones, whole pixels, no gradient.
global uniform float snow_lies;

const vec3 SNOW_HIGH = vec3(0.86, 0.90, 0.97);
const vec3 SNOW_FLAT = vec3(0.77, 0.82, 0.92);
const vec3 SNOW_LOW = vec3(0.61, 0.68, 0.82);

float snow_hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) * (1.0 / 4294967295.0);
}

float snow_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(snow_hash(i), snow_hash(i + vec2(1.0, 0.0)), f.x), mix(snow_hash(i + vec2(0.0, 1.0)), snow_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// `c` with the snow that lies on it. up 0-1: how far it looks to the sky. p: its own pixel, the same each frame. The art's dark lines stay, and
// the light and dark of what is under it shows through as the snow's own light and dark, so tiles and leaves can still be told.
vec3 snow_over(vec3 c, float up, vec2 p) {
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float hold = up * min(snow_lies * 1.5, 1.0);
	float d = 0.58 * snow_noise(p / vec2(11.0, 6.0) + 40.0) + 0.42 * snow_noise(p / vec2(4.0, 2.5) + 80.0);
	float over = hold - d;
	if (up <= 0.0 || over <= 0.0 || lum < 0.09) {
		return c;
	}
	if (over < 0.07) {
		return SNOW_LOW;
	}
	return lum + 0.25 * d > 0.42 ? SNOW_HIGH : (lum > 0.17 ? SNOW_FLAT : SNOW_LOW);
}

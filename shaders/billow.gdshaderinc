// Heaped billows (foam, dust): round lumps with small lumps on them. Include after common.gdshaderinc. `p` in art pixels.

// Round lumps scattered on a loose grid: xy = from `p` toward the middle of the lump it lies on (between lumps the pull of
// both, so the valleys are soft and never straight), z = how deep in a valley it is, 0..1.
vec3 lump(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 pull = vec2(0.0);
	float all = 0.0001;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + 0.1 + 0.8 * hash22c(i + g) - f;
			float w = exp(-9.0 * dot(r, r));
			pull += r * w;
			all += w;
		}
	}
	return vec3(pull / all, clamp(1.0 - all * 1.15, 0.0, 1.0));
}

// How lit a heap of billows (foam, dust) is at `p` (y up): big ones with small ones on them, the light from the upper left.
float billow_light(vec2 p) {
	vec2 bent = p + (vec2(vnoise(p * 0.11), vnoise(p * 0.11 + 7.7)) - 0.5) * 7.0;
	vec3 a = lump(bent / vec2(17.0, 13.0));
	vec3 b = lump(bent / vec2(7.0, 5.5) + 7.3);
	vec2 n = a.xy * 0.95 + b.xy * 0.50;
	return 0.64 + dot(n, vec2(0.52, -0.80)) * 0.90 - a.z * 0.16 - b.z * 0.12;
}

// Open sky with drifting clouds, in whole art pixels: what Skylift opens onto and what Mirrorfold's glass gives back. Include after common.gdshaderinc and
// billow.gdshaderinc. `s` in px from the middle (y down), `edge` 0 at the middle to 1 at the rim, `t` the clouds' time.

float sky_heap(vec2 q) {
	return vnoise(q) * 0.58 + vnoise(q * 2.3 + 4.0) * 0.27 + vnoise(q * 5.2 + 8.0) * 0.15;
}

vec3 open_sky(vec2 s, float edge, float t, float by_night) {
	vec3 hi = mix(vec3(0.50, 0.68, 0.84), vec3(0.085, 0.13, 0.27), by_night);
	vec3 lo = mix(vec3(0.25, 0.44, 0.68), vec3(0.03, 0.05, 0.13), by_night);
	float g = floor(clamp(0.72 - edge * 0.55 - s.y * 0.0022 + 0.16 * vnoise(s * 0.05), 0.0, 0.99) * 6.0) / 5.0;
	vec3 c = mix(lo, hi, g);
	if (by_night > 0.5 && lattice(ivec2(floor(s)) + ivec2(3, 11)) > 0.992) {
		c = vec3(0.62, 0.70, 0.86);
	}
	// The far clouds, small and pale; then the near ones, heaped, lit from the upper left.
	for (int k = 0; k < 2; k++) {
		float near = float(k);
		vec2 p = s * vec2(1.0, 1.55) / mix(0.62, 1.0, near) - t * vec2(mix(4.0, 13.0, near), mix(1.5, 5.0, near)) + vec2(40.0, 91.0) * near;
		vec2 q = (p + (vec2(vnoise(p * 0.06), vnoise(p * 0.06 + 9.0)) - 0.5) * 16.0) * 0.024;
		float body = sky_heap(q);
		float at = mix(0.60, 0.555, near);
		if (body > at) {
			float lit = 0.50 + (body - sky_heap(q + vec2(-0.12, -0.16))) * 2.6 + (billow_light(vec2(p.x, -p.y) * 1.25) - 0.62) * 0.55;
			int v = int(clamp(lit, 0.0, 0.99) * 5.0);
			vec3 w = v == 0 ? vec3(0.43, 0.53, 0.71) : (v == 1 ? vec3(0.55, 0.64, 0.78) : (v == 2 ? vec3(0.68, 0.74, 0.82) : (v == 3 ? vec3(0.79, 0.81, 0.83) : vec3(0.88, 0.87, 0.83))));
			w = mix(w, w * vec3(0.52, 0.60, 0.80), by_night);
			c = mix(c, mix(w, hi, near > 0.5 ? 0.0 : 0.45), body > at + 0.035 ? 1.0 : 0.55);
		}
	}
	return c;
}

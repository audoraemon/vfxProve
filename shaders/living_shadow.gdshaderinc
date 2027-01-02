// The Dark of the Veil, one material for all its powers: shadow that has come loose from the town and run together on the paving. Nearly
// colourless. The stones stay visible in it, it is deepest in the middle, its edge is torn into fingers, and ahead of the edge the dark already
// runs in the joints between the stones. Needs common.gdshaderinc before it.

const vec3 DARK = vec3(0.030, 0.027, 0.045);

// Which paving stone the ground point `p` (stones are about one unit of it wide) lies on: its middle, and how near the joint is (0 at it).
vec3 stone_at(vec2 p) {
	vec2 i = floor(p);
	float f1 = 8.0;
	float f2 = 8.0;
	vec2 mid = p;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			c += 0.5 + 0.34 * (hash22c(c) * 2.0 - 1.0);
			float d = distance(c, p);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				mid = c;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec3(mid, f2 - f1);
}

// How far the torn edge has got past the plain one here (ground units, about -0.9 .. 1.1): slow lobes, tongues that feel their way out of them
// (`dir`, the way out, draws them long), and rags at their ends. Never a star: each scale runs its own way.
float dark_torn(vec2 g, vec2 dir, float seed, float time) {
	vec2 across = vec2(-dir.y, dir.x);
	vec2 bent = g + (vec2(vnoise(g * 0.8 + seed), vnoise(g * 0.8 - seed + 9.0)) - 0.5) * 1.6;
	float lobes = vnoise(g * 0.55 + seed + vec2(time, 0.0)) - 0.5;
	float tongues = vnoise(vec2(dot(bent, across) * 1.7 + seed, dot(bent, dir) * 0.55 - time)) - 0.5;
	float rags = vnoise(bent * 3.4 - vec2(seed, time * 1.5)) - 0.5;
	return lobes * 1.2 + tongues * 1.9 + rags * 0.6;
}

// The shade `e` units inside the torn edge: five tones, no dither, up to `deep`.
float dark_shade(float e, float deep) {
	if (e <= 0.0) return 0.0;
	if (e <= 0.22) return deep * 0.40;
	if (e <= 0.60) return deep * 0.60;
	if (e <= 1.25) return deep * 0.76;
	if (e <= 2.30) return deep * 0.89;
	return deep;
}

// The dark in the joints ahead of the edge: `e` as above (below 0 here), `joint` the joint's nearness from stone_at().
float dark_joint(vec2 g, float e, float joint, float seed) {
	float ahead = e + 1.5 * vnoise(g * 1.1 - seed) - 0.15;
	return e <= 0.0 && ahead > 0.0 && joint < 0.09 * clamp(ahead * 1.6, 0.2, 1.0) ? 0.55 : 0.0;
}

// What the shade leaves of the light on the ground, for a shader that multiplies (blend_mul, unshaded): the colour of the town's own shadows,
// deeper the more of it there is (`a` as from dark_shade()).
vec3 dark_left(float a) {
	return mix(vec3(1.0), vec3(0.055, 0.065, 0.130), a);
}

// One layer of round lumps on a ring of `ring` cells a turn (`p`.x runs round it): as lump() in billow.gdshaderinc, and it closes on itself.
vec3 ring_lump(vec2 p, int ring) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 pull = vec2(0.0);
	float all = 0.0001;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 c = ivec2(i) + ivec2(x, y);
			c.x = ((c.x % ring) + ring) % ring;
			vec2 r = vec2(float(x), float(y)) + 0.1 + 0.8 * vec2(lattice(c), lattice(c + ivec2(101, -57))) - f;
			float w = exp(-9.0 * dot(r, r));
			pull += r * w;
			all += w;
		}
	}
	return vec3(pull / all, clamp(1.0 - all * 1.15, 0.0, 1.0));
}

// How lit the whirl of black billows is at the ground point `g` from its middle, 0..1: heaped clouds drawn round and in, `inward` turns of its
// own clock; they grow smaller the nearer the middle, where it is black. The light is from the upper left.
float dark_whirl(vec2 g, float inward, float full) {
	float d = max(length(g), 0.05);
	float ang = atan(g.y, g.x) / 6.2831853 + 0.5;
	float deep = log(d) / 6.2831853;
	vec2 q = vec2(ang + deep * 0.55 - inward * 0.5, deep + inward);
	// Bent a little, so no row of them shows. (By direction: it must close on itself too.)
	vec2 dir = g / d;
	q += (vec2(vnoise(dir * 2.3 + deep * 9.0), vnoise(dir * 2.3 - deep * 9.0 + 5.0)) - 0.5) * 0.05;
	vec3 a = ring_lump(q * 17.0, 17);
	vec3 b = ring_lump(q * 41.0 + vec2(0.0, 3.7), 41);
	vec2 n = a.xy * 0.95 + b.xy * 0.55;
	// From round-and-out back to the ground, and from there to the screen (y down).
	vec2 on_ground = vec2(-dir.y, dir.x) * n.x + dir * n.y;
	vec2 on_screen = vec2(on_ground.x - on_ground.y, (on_ground.x + on_ground.y) * 0.5) * 0.9;
	float light = 0.56 + dot(on_screen, vec2(0.50, 0.95)) * 0.62 - a.z * 0.22 - b.z * 0.14;
	return clamp(light, 0.0, 1.0) * smoothstep(0.7, full, d);
}

// The black smoke's tones, by how lit it is: from almost nothing to the grey of a thundercloud at night.
vec3 dark_tone(float light) {
	float v = floor(clamp(light, 0.0, 0.999) * 7.0);
	if (v < 1.0) return vec3(0.012, 0.011, 0.020);
	if (v < 2.0) return vec3(0.026, 0.024, 0.038);
	if (v < 3.0) return vec3(0.047, 0.044, 0.064);
	if (v < 4.0) return vec3(0.075, 0.071, 0.098);
	if (v < 5.0) return vec3(0.110, 0.105, 0.140);
	if (v < 6.0) return vec3(0.152, 0.147, 0.190);
	return vec3(0.205, 0.200, 0.250);
}

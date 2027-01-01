// Paving that has given way over another place (Passage). Include after common.gdshaderinc. Points `s` are whole art pixels from the hole's middle, y down.
// The stones go one by one, so the hole's edge follows their joints; along its far side the cut edge of the paving and the earth under it are seen.

// Ground units: how far the hole reaches when `open` is 1.
uniform float radius = 2.5;
uniform float open = 0.0;
// 0..1: how loose the stones lie that still hold: their joints open and light comes up through them.
uniform float loose = 0.0;
uniform float night = 0.0;
// The other place's light on the rim, on the walls and in the joints.
uniform vec3 below = vec3(0.72, 0.86, 1.0);
// px of paving and earth seen along the far side.
uniform float thick = 8.0;
uniform vec3 stone_top = vec3(0.66, 0.60, 0.51);

const float STONES = 2.3;  // stones to a ground unit
const float CUT = 14.0;    // the most px the far wall may be high

vec2 to_ground(vec2 s) {
	return vec2(s.x / 64.0 + s.y / 32.0, s.y / 32.0 - s.x / 64.0);
}

// The stone at ground point `g`: xy its middle (ground units), z how far from its joint (0 on it).
vec3 stone_at(vec2 g) {
	vec2 q = g * STONES;
	vec2 i = floor(q);
	vec2 best = vec2(0.0);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 at = c + 0.18 + 0.64 * hash22c(c);
			vec2 r = abs(at - q);
			float d = max(r.x, r.y) * 0.65 + (r.x + r.y) * 0.35;
			if (d < d1) {
				d2 = d1;
				d1 = d;
				best = at;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(best / STONES, d2 - d1);
}

// Ground units from the hole's edge to the middle of a stone, below 0 where it is gone.
float holds(vec2 at) {
	return length(at) - radius * open * (0.93 + 0.12 * lattice(ivec2(round(at * 37.0)))) + 0.12;
}

bool gone(vec2 s) {
	vec2 g = to_ground(s);
	float r = length(g);
	if (open <= 0.0 || r > radius * open + 0.55) return false;
	if (r < radius * open - 0.75) return true;
	return holds(stone_at(g).xy) < 0.0;
}

// What is drawn over the ground at `s`: the far wall, the lip, loose stones and the light in their joints. `deep`: true where one looks into the other place,
// then only `fall` counts (px under the far lip, 99 far from it).
vec4 torn(vec2 s, out bool deep, out float fall) {
	fall = 99.0;
	deep = gone(s);
	vec2 g = to_ground(s);
	if (deep) {
		if (length(to_ground(s - vec2(0.0, CUT))) > radius * open - 0.75) {
			for (float i = 1.0; i < CUT; i += 1.0) {
				if (!gone(s - vec2(0.0, i))) {
					fall = i;
					break;
				}
			}
		}
		float wall = thick + floor(4.5 * vnoise(vec2(s.x * 0.13, 3.0))) - 2.0 * step(0.75, lattice(ivec2(int(s.x), 5)));
		if (fall > wall) {
			return vec4(0.0);
		}
		deep = false;
		vec3 c;
		if (fall <= 3.0) {
			c = stone_top * (fall <= 1.0 ? 1.0 : (fall <= 2.0 ? 0.71 : 0.55));
			if (stone_at(to_ground(s - vec2(0.0, fall))).z < 0.10) c *= 0.55;
		} else {
			float facet = vnoise(vec2(s.x * 0.31, fall * 0.42)) * 0.7 + lattice(ivec2(int(floor(s.x / 3.0)), int(fall / 2.0))) * 0.3;
			c = facet > 0.62 ? vec3(0.37, 0.27, 0.19) : (facet > 0.38 ? vec3(0.28, 0.20, 0.145) : vec3(0.20, 0.145, 0.115));
			c *= 1.05 - 0.05 * (fall - 3.0);
		}
		// Lit from below by the other place.
		c += below * mix(0.22, 0.12, night) * floor(fall * 0.4) / 4.0;
		return vec4(c, 1.0);
	}
	// Farther out no stone is loose and no light reaches: nothing to work out.
	if (length(g) > radius * max(open, 1.0) + 0.76 || (open <= 0.0 && loose <= 0.0)) return vec4(0.0);
	vec3 st = stone_at(g);
	float over = holds(st.xy);
	float out_r = length(g) - radius;
	float shaken = loose * (1.0 - smoothstep(-0.25, 0.55, out_r + 0.4 * (lattice(ivec2(round(st.xy * 53.0))) - 0.5)));
	vec4 col = vec4(0.0);
	if (shaken > 0.12 && st.z < 0.045 + 0.07 * shaken) {
		// The joint: dark, and lit from under where the ground is about to go.
		float up = floor(shaken * (1.0 - smoothstep(0.0, 1.5, over)) * 3.0 + 0.5) / 3.0;
		col = vec4(mix(vec3(0.13, 0.105, 0.10), below * 0.78, up), 0.30 + 0.6 * shaken);
	} else if (shaken > 0.3) {
		// A stone that has come loose leans: lit or shaded as a whole.
		float lean = lattice(ivec2(round(st.xy * 71.0)));
		col = lean > 0.55 ? vec4(1.0, 0.95, 0.84, 0.20 * shaken) : vec4(0.08, 0.07, 0.11, 0.28 * shaken);
	}
	if (open > 0.0) {
		// (One px on lies another stone only where the joint is near, or well inside the hole: the rest need not look.)
		if (over < 0.8 && (st.z < 0.2 || length(g) < radius * open - 0.6) && (gone(s + vec2(0.0, 1.0)) || gone(s - vec2(1.0, 0.0)) || gone(s + vec2(1.0, 0.0)))) {
			col = vec4(min(stone_top * 1.32, vec3(0.86)), 0.75);
		}
		float glow = floor(exp(-max(length(g) - radius * open + 0.1, 0.0) * 3.4) * 5.0 + 0.5) / 5.0 * mix(0.26, 0.34, night) * smoothstep(0.0, 0.3, open);
		float a = glow + col.a * (1.0 - glow);
		col = vec4(mix(col.rgb, below, glow / max(a, 0.001)), a);
	}
	return col;
}

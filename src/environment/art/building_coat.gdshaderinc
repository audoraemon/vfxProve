// A building's own coat (BuildingCoat): the same painted house with its own roof, plaster, shutters and flower boxes, and the town's
// wall with damp, moss, ivy and odd stones; a market stall under worn cloth. It only changes the colour of the art's own pixels, in whole pixels; `coat` 0 leaves all alone.
uniform int coat = 0;                    // 1 a house, 2 town stone, 3 a market stall
uniform vec2 coat_at = vec2(0.0);        // the front corner on the map (px), so neighbours differ and a wall runs on from piece to piece
uniform bool coat_loose = false;         // fallen (ruins, the fall): the map of its surfaces no longer fits, the colour alone tells
uniform vec3 roof_red = vec3(0.0);       // the colour red tiles take, and blue ones; 0 keeps the painted colour
uniform vec3 roof_blue = vec3(0.0);
uniform float roof_moss = 0.0;
uniform float roof_mend = 0.0;           // share of its tiles laid new or gone dark
uniform vec3 plaster = vec3(1.0);
uniform vec3 shutter = vec3(0.0);        // painted shutters beside its windows; 0 none
uniform vec3 stone_rows = vec3(4.7, 7.5, 0.0);  // town stone: a course's height, where the first starts, how high ivy may climb
uniform vec3 linen = vec3(0.76, 0.70, 0.58);  // a stall: its undyed cloth, how far its dyes have faded into that, and its own folds
uniform float cloth_fade = 0.0;
uniform float cloth_seed = 0.0;
uniform sampler2D coat_windows : filter_nearest, repeat_disable;

float coat_hash(vec2 v) {
	v = fract(v * vec2(0.1031, 0.1030));
	v += dot(v, v.yx + 33.33);
	return fract((v.x + v.y) * v.x * 7.13);
}

float coat_noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(coat_hash(i), coat_hash(i + vec2(1.0, 0.0)), f.x), mix(coat_hash(i + vec2(0.0, 1.0)), coat_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The nearest leaf clump of a loose grid `size` px wide: its distance, then the way to `v` from its middle.
vec3 clump(vec2 v, float size) {
	vec2 i = floor(v / size);
	vec3 best = vec3(99.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = i + vec2(float(x), float(y));
			vec2 d = v - (o + 0.2 + 0.6 * vec2(coat_hash(o + 1.0), coat_hash(o + 57.0))) * size;
			float l = length(d);
			best = l < best.x ? vec3(l, d) : best;
		}
	}
	return best;
}

float window_at(vec2 local) {
	return texture(coat_windows, (local + 0.5) / frame_size).a;
}

bool roof_at(vec2 local) {
	return abs(texture(face_map, (local + 0.5) / vec2(textureSize(face_map, 0))).a * 255.0 - 205.0) < 6.0;
}

// What cloth a stall's texel is painted as: 0 none, 1 cream, 2 red, 3 blue, 4 yellow (its red and yellow goods count as well).
int cloth_at(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.001);
	if (mx > 0.70 && sat < 0.42) {
		return 1;
	}
	if (c.r > 0.45 && c.g < c.r * 0.46 && c.b < c.r * 0.52) {
		return 2;
	}
	if (c.b > 0.34 && c.b > c.r * 1.45) {
		return 3;
	}
	return c.r > 0.70 && c.g > c.r * 0.60 && c.b < c.r * 0.50 ? 4 : 0;
}

// A stall's texel under its own cloth: linen and plant dyes gone pale in the sun, with folds down the slope and old stains; `shade`
// (0-1) is how deep it lies under the awning.
vec3 stall_coat(vec3 c, vec2 p, float shade) {
	p = floor(p);
	int cloth = cloth_at(c);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	if (cloth == 0 || (shade > 0.0 && cloth != 1 && cloth != 3)) {
		vec3 dull = mix(vec3(lum), c, 0.95);
		return dull * mix(1.0, 0.85, shade);
	}
	float worn = cloth_fade * (0.7 + 0.6 * coat_noise(p / 7.0 + cloth_seed));
	vec3 o = linen * lum / 0.84;
	if (cloth == 2) {
		o = mix(vec3(0.72, 0.13, 0.12) * (0.12 + lum) / 0.42, linen * 0.86, worn);
	} else if (cloth == 3) {
		o = mix(vec3(0.16, 0.36, 0.74) * (0.30 + lum) / 0.62, linen * 0.82, worn);
	} else if (cloth == 4) {
		o = mix(vec3(0.88, 0.63, 0.24) * lum / 0.66, linen * 0.92, worn);
	}
	float fold = coat_noise(vec2((p.x + p.y) / 3.2 + cloth_seed, (p.x - p.y) / 26.0));
	o *= fold > 0.68 ? 1.05 : (fold < 0.34 ? 0.89 : 1.0);
	float stain = coat_noise(p / 8.0 + cloth_seed * 3.0) * 0.8 + coat_noise(p / 2.5) * 0.2;
	o *= stain > 0.74 ? vec3(0.93, 0.90, 0.83) : vec3(1.0);
	return min(o, vec3(1.0)) * mix(1.0, 0.84, shade);
}

// `c` in its coat: `p` px from the front corner, `local` px in the frame.
vec3 coated(vec3 c, vec2 p, vec2 local) {
	p = floor(p);
	vec4 f = coat_loose ? vec4(0.0) : texture(face_map, (local + 0.5) / vec2(textureSize(face_map, 0)));
	float kind = f.a * 255.0;
	float mx = max(c.r, max(c.g, c.b));
	float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.001);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec2 map = coat_at + vec2(face_mirror ? -p.x : p.x, p.y);
	bool left = kind > 240.0;
	float side = left ? 0.5 : -0.5;
	float high = side * p.x - p.y;       // up the wall from its foot (px)
	if (coat == 2) {
		if (kind < 225.0 || sat > 0.30 || mx < 0.16) {
			return c;
		}
		float row = floor((high - stone_rows.y) / stone_rows.x);
		float along = map.x + coat_hash(vec2(row, 3.0)) * 11.0;
		float one = coat_hash(vec2(floor(along / 11.0), row + (left ? 0.0 : 91.0)));
		c *= one > 0.93 ? 1.20 : (one < 0.12 ? 0.76 : 0.93 + 0.12 * one);
		c = one > 0.975 ? c * vec3(1.08, 0.98, 0.86) : c;
		// Rain runs down from the battlements in thin dark lines, some long, some short.
		float runs = coat_hash(vec2(floor(map.x / 2.0), 17.0));
		float drop = coat_noise(vec2(map.x / 19.0, 5.0));
		if (runs > 0.74 && drop > 0.45 && high > 34.0 - 40.0 * (drop - 0.45)) {
			c *= 0.84;
		}
		// Damp rises from the ground, greener where it stays.
		float wet = coat_noise(vec2(map.x / 13.0, 9.0));
		float reach = 5.0 + 11.0 * wet;
		if (high < reach) {
			float k = high < reach * 0.55 ? 1.0 : (mod(map.x + map.y, 2.0) < 0.5 ? 1.0 : 0.0);
			c = mix(c, c * vec3(0.76, 0.84, 0.72), k);
		}
		// Ivy climbs in a few places.
		float grow = coat_noise(vec2(map.x / 23.0, 41.0)) * 0.75 + coat_noise(vec2(map.x / 5.0, 43.0)) * 0.25;
		float top = stone_rows.z * smoothstep(0.56, 0.86, grow);
		if (high < top) {
			vec3 leaf = clump(vec2(map.x, high), 4.0);
			float thin = high / max(top, 1.0);
			if (leaf.x < 3.1 - 1.9 * thin * thin) {
				float sun = leaf.z - leaf.y + coat_hash(vec2(map.x, high) + 0.5) * 1.4 - 0.7;
				vec3 g = sun > 1.1 ? vec3(0.40, 0.48, 0.22) : (sun > -0.6 ? vec3(0.27, 0.36, 0.17) : vec3(0.16, 0.23, 0.12));
				c = g * (left ? 1.0 : 0.82);
			}
		}
		return c;
	}
	bool red = c.r > c.g * 1.55 && sat > 0.45;
	bool blue = c.b > c.r * 1.18 && c.b > 0.14;
	bool roof = coat_loose ? (red && sat > 0.62 && c.g < c.r * 0.5) || (blue && c.b > c.r * 1.35) : abs(kind - 205.0) < 6.0 && (red || blue);
	if (roof) {
		vec3 to = red ? roof_red : roof_blue;
		if (max(to.r, max(to.g, to.b)) > 0.0) {
			c = mix(to * lum * (red ? 3.1 : 2.75), c, 0.16);
		}
		if (coat_loose) {
			return c;
		}
		// Its tiles in rows along the ridge: a few laid new, a few gone dark.
		float lean = f.y > f.x ? 0.5 : -0.5;
		float down = p.y - lean * p.x;
		float row = floor(down / 4.0);
		float one = coat_hash(vec2(floor((map.x + mod(row, 2.0) * 3.0) / 6.0), row + floor(coat_at.y)));
		if (one < roof_mend) {
			c *= one < roof_mend * 0.45 ? 1.20 : 0.76;
		}
		// Moss keeps to the shade: along the eave, and in a patch or two higher up.
		if (roof_moss > 0.0) {
			float eave = roof_at(local + vec2(0.0, 5.0)) ? 0.0 : 1.0;
			float grow = coat_noise(vec2(map.x / 6.0 + row * 1.7, row * 0.9 + coat_at.x * 0.13)) * 0.7 + coat_hash(map + 3.0) * 0.18 + 0.30 * eave;
			float edge = grow - (1.02 - roof_moss * 0.36);
			if (edge > 0.0) {
				vec3 m = (edge > 0.12 ? vec3(1.02, 1.16, 0.60) : vec3(0.94, 1.02, 0.62)) * lum * 1.12;
				c = mix(c, m, edge > 0.06 ? 0.74 : 0.45);
			}
		}
		return c;
	}
	if (coat_loose || kind < 225.0) {
		return c;
	}
	if (window_flicker) {
		float here = window_at(local);
		if (here < 0.5) {
			if (shutter.r > 0.0 && lum > 0.17) {
				float before = max(window_at(local - vec2(1.0, side)), window_at(local - vec2(2.0, 2.0 * side)));
				float after = max(window_at(local + vec2(1.0, side)), window_at(local + vec2(2.0, 2.0 * side)));
				float across = max(window_at(local - vec2(3.0, 3.0 * side)), window_at(local + vec2(3.0, 3.0 * side)));
				if (abs(before - after) > 0.5 && (before + after + across < 1.5)) {
					return shutter * (left ? 1.0 : 0.82) * (mod(p.y, 2.0) < 0.5 ? 1.0 : 0.86);
				}
			}
		} else {
			return c;
		}
	}
	if (lum > 0.56 && sat < 0.52 && c.r >= c.b) {
		c = min(c * plaster, vec3(1.0));
	}
	if (high < 6.0 && lum > 0.2) {
		c *= high < 3.0 || mod(map.x + map.y, 2.0) < 0.5 ? vec3(0.82, 0.83, 0.77) : vec3(1.0);
	}
	return c;
}

// The War Field's painted ground as the battle wears it (WarTread counts the feet): grass goes bent, thin, bare and at last to mud; wheat lies down
// where men walked and is trodden into the earth where many did. What lies at a pixel is read off its own colour, so the painted ground's ragged
// borders hold, and stone and water never wear. The painting's light and shade stay on it. Texels are drawn as pixel_aa.gdshader draws them.
shader_type canvas_item;

#include "res://src/core/pixel_aa.gdshaderinc"
#include "res://src/game/town/ground_noise.gdshaderinc"

uniform sampler2D worn : filter_linear, repeat_disable;
// x, y, width, depth (ground units).
uniform vec4 worn_rect;
uniform vec3 grass_pal[5];
uniform vec3 earth_pal[4];
uniform vec3 wheat_pal[4];
uniform vec3 mud_pal[3];
uniform bool night = false;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);
// How worn a spot is where it starts to look so: bent grass, thin grass, bare earth, mud; and flat wheat, wheat trodden into the earth.
const float BENT = 0.045;
const float THIN = 0.13;
const float BARE = 0.27;
const float MUD = 0.52;
const float FLAT = 0.05;
const float CHAFF = 0.30;

varying vec4 modulate;

void vertex() {
	modulate = COLOR;
	spot = VERTEX;
}

float worn_at(vec2 s) {
	return texture(worn, (to_ground(s) - worn_rect.xy) / worn_rect.zw).r;
}

vec3 earth(vec2 s, vec2 g) {
	float n = value_noise(g / vec2(0.9, 0.6), 301u) + (value_noise(s / vec2(4.0, 2.0), 302u) - 0.5) * 0.5;
	vec3 col = n < 0.36 ? earth_pal[1] : (n < 0.66 ? mix(earth_pal[1], earth_pal[2], 0.6) : earth_pal[2]);
	float grit = part(hash(ivec2(s), 303u), 0u);
	return col * (grit < 0.05 ? 0.84 : (grit > 0.965 ? 1.10 : 1.0));
}

// Cut-up mud: three tones in clods, and the prints of boots, each two px of shade with a lit rim under it.
vec3 mud(vec2 s, vec2 g) {
	float n = value_noise(g / vec2(0.55, 0.40), 311u) * 0.6 + value_noise(s / vec2(3.0, 1.6), 312u) * 0.4;
	vec3 col = n < 0.40 ? mud_pal[2] : (n < 0.60 ? mud_pal[1] : mud_pal[0]);
	ivec2 p = ivec2(s) + 8192;
	int row = p.y / 3;
	ivec2 cell = ivec2((p.x + (row & 1) * 3) / 6, row);
	uint h = hash(cell, 313u);
	if (part(h, 0u) < 0.36) {
		ivec2 in_cell = ivec2((p.x + (row & 1) * 3) % 6, p.y % 3) - ivec2(int(h >> 9u) & 3, 0);
		if (in_cell.x >= 0 && in_cell.x < 2) {
			col *= in_cell.y == 0 ? 0.76 : (in_cell.y == 1 ? 1.16 : 1.0);
		}
	}
	return col;
}

// Straw as it lies once it was walked over: short strokes along the way the armies go, laid criss-cross here and there.
vec3 straw(vec2 s, vec2 g) {
	ivec2 p = ivec2(s) + 8192;
	int lean = value_noise(g / 1.3, 321u) < 0.62 ? p.x - 2 * p.y : p.x + 2 * p.y;
	int line = lean >> 1;
	uint h = hash(ivec2(line, (p.x + int(hash(ivec2(line, 3), 322u) & 7u)) / 7), 323u);
	float k = part(h, 0u);
	vec3 col = k < 0.30 ? wheat_pal[3] : (k < 0.62 ? wheat_pal[1] : (k < 0.92 ? wheat_pal[0] : wheat_pal[2]));
	return k < 0.10 ? mix(col, earth_pal[2], 0.6) : col * 0.93;
}

vec3 ground(sampler2D painted, ivec2 texel) {
	vec3 col = texelFetch(painted, clamp(texel, ivec2(0), ivec2(size) - 1), 0).rgb;
	vec2 s = vec2(texel) + origin + 0.5;
	float v = worn_at(s);
	if (v < 0.012 || col.b > 0.80 * max(col.r, col.g)) {
		return col;
	}
	vec2 g = to_ground(s);
	float ragged = (value_noise(g / vec2(0.75, 0.55), 331u) - 0.5) * 0.9 + (value_noise(s / vec2(5.0, 2.5), 332u) - 0.5) * 0.7;
	float x = v * (1.0 + ragged);
	bool grassy = col.g > col.r;
	bool crop = !grassy && col.b < 0.47 * col.r;
	if (!grassy && !crop) {
		x *= 0.72;  // (a road is hard: it takes more feet to cut it up)
	}
	float luma = dot(col, LUMA);
	vec3 plain = grassy ? mix(grass_pal[2], grass_pal[3], 0.35) : (crop ? wheat_pal[1] : mix(earth_pal[1], earth_pal[2], 0.45));
	// The light and shade the painting has here: its rises and the shadows of trees, not its blades of grass.
	float shade = floor(clamp(luma / dot(plain, LUMA), 0.55, 1.15) * 6.0 + 0.5) / 6.0;
	shade = shade < 0.80 ? shade : mix(1.0, shade, 0.35);
	vec3 was = col;
	if (crop) {
		if (x < FLAT) {
			// Standing wheat beside a trodden way shows its stalks.
			return worn_at(s + vec2(0.0, 5.0)) * (1.0 + ragged) > FLAT * 1.6 ? wheat_pal[3] * 0.74 : col;
		}
		col = straw(s, g);
		if (x > CHAFF && part(hash(ivec2(s) / ivec2(2, 1), 341u), 0u) < (x - CHAFF) * 5.0) {
			col = x > MUD ? mud(s, g) : earth(s, g);
		}
	} else if (x > MUD) {
		col = mud(s, g);
	} else if (!grassy) {
		if (x < BARE) {
			return col;
		}
		col = earth(s, g) * 0.94;
	} else if (x > BARE) {
		col = earth(s, g);
	} else if (x > THIN && value_noise(s / vec2(3.2, 1.7), 342u) < (x - THIN) / (BARE - THIN) * 0.8 + 0.1) {
		col = earth(s, g);
	} else if (x > BENT) {
		// Bent grass: paler and calmer than what stands.
		return mix(was, plain * vec3(1.10, 1.03, 0.92) * shade, 0.60);
	} else {
		return was;
	}
	col *= shade;
	if (night) {
		// (war_land.gdshader: the night's grade keeps bright warm pixels lit, and earth is no lamp; a little lighter than by day, so the men's dark
		// outlines stand out on mud as they do on grass)
		col *= 1.16;
		col = crop && x < CHAFF ? min(dot(col, LUMA) * 0.90, 0.55) * vec3(1.13, 1.04, 0.42) : col * (col.r > 0.48 ? (0.48 + (col.r - 0.48) * 0.36) / col.r : 1.0);
	}
	return col;
}

void fragment() {
	vec2 t = pixel_aa(UV, TEXTURE_PIXEL_SIZE) / TEXTURE_PIXEL_SIZE - 0.5;
	ivec2 p = ivec2(floor(t + 0.001));
	vec2 f = clamp(t - vec2(p), 0.0, 1.0);
	f = mix(f, vec2(0.0), lessThan(f, vec2(0.004)));
	vec3 col = ground(TEXTURE, p) * (1.0 - f.x) * (1.0 - f.y);
	if (f.x > 0.0) {
		col += ground(TEXTURE, p + ivec2(1, 0)) * f.x * (1.0 - f.y);
	}
	if (f.y > 0.0) {
		col += ground(TEXTURE, p + ivec2(0, 1)) * (1.0 - f.x) * f.y;
	}
	if (f.x > 0.0 && f.y > 0.0) {
		col += ground(TEXTURE, p + ivec2(1, 1)) * f.x * f.y;
	}
	COLOR = vec4(col, 1.0) * modulate;
}

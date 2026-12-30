// The War Field's river (WarRiver): living water over the baked bed, the towns' own water (town_water.gdshader) in a bed below the meadow. It is
// drawn wherever the ground's picture holds WATER_KEY and nowhere else, so banks, boulders and leaning grass need no second drawing.
shader_type canvas_item;
render_mode unshaded;

const vec3 WATER_KEY = vec3(38.0, 66.0, 74.0) / 255.0;

// The baked ground, its size, and the screen point of its first pixel.
uniform sampler2D ground : filter_nearest, repeat_disable;
uniform vec2 size;
uniform vec2 origin;
uniform sampler2D banks : filter_linear, repeat_disable;
uniform vec2 bank_line;
uniform float stream_x = -12.0;
uniform float ford_y = 0.0;
uniform float night = 0.0;
// The fires over the water at NIGHT (WarAir.lamps()): the flame's place (screen px), how high it burns over the water, how far its light glitters there.
uniform vec4 lamps[4];
uniform int lamp_count = 0;
// How much of their light is left as the dawn comes.
uniform float lamp_light = 1.0;

const vec3 BED = vec3(0.40, 0.43, 0.30);
const vec3 SHALLOW = vec3(0.27, 0.47, 0.44);
const vec3 MID = vec3(0.17, 0.39, 0.45);
const vec3 DEEP = vec3(0.11, 0.28, 0.37);
const vec3 SKY = vec3(0.52, 0.68, 0.76);

varying vec2 wpos;
// How far under the battlefield's level this stretch of the river lies (px, from UV.x): less than nothing up on the high land's steps.
varying flat float sink;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) * (1.0 / 4294967295.0);
}

float vnoise(vec2 p) {
	vec2 c = floor(p);
	vec2 f = p - c;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(c), hash(c + vec2(1.0, 0.0)), f.x), mix(hash(c + vec2(0.0, 1.0)), hash(c + vec2(1.0)), f.x), f.y);
}

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int b[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(b[i.y * 4 + i.x]) + 0.5) / 16.0;
}

// The fires in the water: a flame's own image, drawn out into a broken streak toward the viewer, and its glitter on the ripples round it.
void firelight(vec2 p, float crest, inout vec3 col) {
	for (int i = 0; i < lamp_count; i++) {
		vec4 l = lamps[i];
		if (l.w <= 0.0) {
			continue;
		}
		vec2 d = p - vec2(l.x, l.y + l.z);
		float burns = 0.86 + 0.14 * sin(TIME * 7.0 + float(i) * 2.3) * sin(TIME * 4.1 + float(i));
		// The streak begins a little above the image and is longest below it: flat dashes, one to a ripple, shorter and farther apart the farther down.
		float down = (d.y - l.z + 10.0) / 62.0;
		if (down > 0.0 && down < 1.0) {
			float row = floor(p.y * 0.5);
			float swell = vnoise(vec2(float(i) * 13.0 + 0.5, row * 0.62 - TIME * 2.0));
			float wide = (2.6 + 7.0 * down) * (1.0 - 0.55 * down) * smoothstep(0.16 + 0.34 * down, 0.78, swell);
			float x = abs(d.x + (vnoise(vec2(float(i) * 5.0, row * 0.45 - TIME * 1.3)) - 0.5) * (3.0 + 9.0 * down));
			if (wide > 0.7 && x < wide) {
				col = x < wide * 0.55 && down < 0.5 ? mix(col, vec3(1.0, 0.76, 0.36) * burns, lamp_light) : mix(col, vec3(0.92, 0.48, 0.17), 0.85 * (1.0 - 0.7 * down) * burns * lamp_light);
				continue;
			}
		}
		float near = max(1.0 - length(d * vec2(1.0, 2.0)) / l.w, 0.0) * burns * lamp_light;
		col = mix(col, vec3(0.96, 0.58, 0.24), crest > 0.5 ? min(near * 1.3, 0.9) : near * near * 0.22);
	}
}

bool water(vec2 px) {
	vec3 c = texture(ground, (px + 0.5) / size).rgb;
	return all(lessThan(abs(c - WATER_KEY), vec3(0.002)));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	sink = UV.x;
}

void fragment() {
	vec2 p = floor(wpos);
	vec2 px = p - origin;
	if (!water(px)) {
		discard;
	}
	// The water's own ground point: it lies `sink` px under the meadow.
	vec2 c = p + 0.5 - vec2(0.0, sink);
	vec2 g = vec2(c.x / 32.0 + c.y / 16.0, c.y / 16.0 - c.x / 32.0) * 0.5;
	float n = float(textureSize(banks, 0).x);
	vec2 b = texture(banks, vec2(((g.y - bank_line.x) / bank_line.y + 0.5) / n, 0.5)).rg + stream_x;
	float west = g.x - b.x;
	float d = min(west, b.y - g.x);
	float dith = bayer4(p);
	// It flows down the field, toward the viewer's left.
	vec2 flow = vec2(-15.0, 7.5);
	vec2 q = p - flow * TIME;
	float bank = d + (vnoise(p / vec2(34.0, 17.0)) - 0.5) * 0.35;
	float deep = clamp(bank / 1.15, 0.0, 1.0);
	deep = floor(deep * 9.0 + dith) / 9.0;
	vec3 col = deep < 0.18 ? mix(BED, SHALLOW, deep / 0.18) : (deep < 0.5 ? mix(SHALLOW, MID, (deep - 0.18) / 0.32) : mix(MID, DEEP, (deep - 0.5) / 0.5));
	float sky = vnoise((p - flow * TIME * 0.25) / vec2(95.0, 26.0)) * 0.65 + vnoise(q / vec2(38.0, 9.0)) * 0.35;
	sky = floor(clamp((sky - 0.46) * 2.4, 0.0, 1.0) * 5.0 + dith) / 5.0;
	// The far bank stands in the water upside down: dark and green under its foot, broken by the ripples.
	float mirror = 1.0 - smoothstep(0.30, 0.62, west + (vnoise(vec2(q.x / 3.0, p.y / 1.5 + TIME)) - 0.5) * 0.34);
	mirror = floor(mirror * 4.0 + dith) / 4.0;
	col = mix(col, SKY, sky * mix(0.26, 0.16, night) * (1.0 - mirror));
	col = mix(col, vec3(0.13, 0.20, 0.15), mirror * 0.62);
	// So does the bridge's near side, and under and behind it the water lies in its shade.
	float by = g.y - ford_y;
	float ripple = (vnoise(vec2(p.x / 2.0, p.y / 3.0 + TIME * 1.6)) - 0.5) * 0.30;
	if (by > 0.0) {
		float stone = 1.0 - smoothstep(1.95, 2.55, by + ripple);
		stone = floor(stone * 4.0 + dith) / 4.0;
		col = mix(col, vec3(0.30, 0.31, 0.33), stone * 0.55);
	} else {
		float shade = smoothstep(-3.3, -2.8, by + ripple * 0.5);
		col *= 1.0 - 0.34 * floor(shade * 4.0 + dith) / 4.0;
	}
	// Ripples: thin crests lying flat on the screen, in gusts, each with a dark line under it.
	float gust = smoothstep(0.40, 0.72, vnoise((p - flow * TIME * 0.45) / vec2(70.0, 34.0)));
	float t = TIME * 0.55;
	float at = mix(0.86, 0.71, gust);
	float crest = step(at, vnoise(vec2(q.x / 21.0, q.y / 2.1 + t)) * 0.55 + vnoise(vec2(q.x / 12.0 + 40.0, q.y / 1.7 - t * 1.3)) * 0.45);
	float under = step(at, vnoise(vec2(q.x / 21.0, (q.y - 1.0) / 2.1 + t)) * 0.55 + vnoise(vec2(q.x / 12.0 + 40.0, (q.y - 1.0) / 1.7 - t * 1.3)) * 0.45);
	if (crest > 0.5) {
		col = mix(col, vec3(0.56, 0.75, 0.80), mix(0.46, 0.34, night) * (1.0 - 0.5 * mirror));
	} else if (under > 0.5) {
		col = mix(col, vec3(0.04, 0.13, 0.20), 0.28);
	}
	// Foam where the water meets anything: a broken line washing in and out, thicker upstream of a boulder.
	float wash = sin(TIME * 0.9 + (g.x + g.y) * 1.7) * 0.5 + 0.5;
	bool edge = !water(px + vec2(-1.0, 0.0)) || !water(px + vec2(1.0, 0.0)) || !water(px + vec2(0.0, -1.0));
	bool edge2 = !water(px + vec2(-2.0, 1.0)) || !water(px + vec2(2.0, -1.0)) || !water(px + vec2(0.0, -2.0));
	float broken = vnoise(q / vec2(4.0, 2.5) + 9.0);
	if (edge && broken > 0.44 - 0.12 * wash) {
		col = mix(col, vec3(0.80, 0.88, 0.86), mix(0.72, 0.40, night));
	} else if (edge2 && broken > 0.62 - 0.16 * wash) {
		col = mix(col, vec3(0.62, 0.76, 0.76), mix(0.42, 0.22, night));
	}
	// Glints: a pixel or three of light, gone in a blink.
	vec2 cell = floor(p / vec2(3.0, 1.0));
	float tick = floor(TIME * 3.0 + hash(cell + 77.0) * 3.0);
	if (hash(cell + vec2(tick * 13.0, tick * 7.0)) > 1.0 - mix(0.0011, 0.0005, night) * (0.4 + gust)) {
		col = mix(col, vec3(0.94, 0.98, 1.0), 0.85);
	}
	// At night the grade turns every dark tone blue: the water goes in greyer, so it comes out as dark as the land round it and no bluer.
	col = mix(col, vec3(dot(col, vec3(0.299, 0.587, 0.114))) * vec3(1.06, 1.02, 0.92), 0.55 * night);
	firelight(p, crest, col);
	COLOR = vec4(col, 1.0);
}

// The rivers' and the harbour's water (TownWater), locked to the world's pixels.
// layer 0: the water itself: a pale bed at the banks falling to deep water, broad patches of sky. layer 1, over the
// reflections: moving ripples, foam along the banks, glints.
shader_type canvas_item;
render_mode unshaded;

uniform int layer = 0;
// The water, ground rects (min x, min y, max x, max y); `south`: the index of a branch flowing toward +y, -1 none.
uniform vec4 water[6];
uniform int waters = 0;
uniform int south = -1;
// The rect this polygon is: where another holds the point deeper in, that one draws it.
uniform int own = 0;
uniform float night = 0.0;
// The south branch's fall: the floor's own white water shows above this ground y, and the river takes over below it.
uniform float head = -1000.0;
const vec3 BED = vec3(0.40, 0.43, 0.30);
const vec3 SHALLOW = vec3(0.27, 0.47, 0.44);
const vec3 MID = vec3(0.17, 0.39, 0.45);
const vec3 DEEP = vec3(0.11, 0.28, 0.37);
const vec3 SKY = vec3(0.52, 0.68, 0.76);
varying vec2 wpos;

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

// Ground units from the nearest bank (below 0 on land); which: the water it lies in.
float shore(vec2 g, out int which) {
	float d = -1.0;
	which = 0;
	for (int i = 0; i < waters; i++) {
		vec4 r = water[i];
		float e = min(min(g.x - r.x, r.z - g.x), min(g.y - r.y, r.w - g.y));
		if (e > d) {
			d = e;
			which = i;
		}
	}
	return d;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(wpos);
	vec2 c = p + 0.5;
	vec2 g = vec2(c.x / 32.0 + c.y / 16.0, c.y / 16.0 - c.x / 32.0) * 0.5;
	int which;
	float d = shore(g, which);
	if (d < 0.0 || which != own) {
		discard;
	}
	vec2 flow = which == south ? vec2(-15.0, 7.5) : vec2(15.0, 7.5);
	float dith = bayer4(p);
	if (which == south && clamp((g.y - head) / 0.8, 0.0, 1.0) <= dith) {
		discard;
	}
	// Along and across the stream (world px).
	vec2 q = p - flow * TIME;
	if (layer == 0) {
		float bank = d + (vnoise(p / vec2(34.0, 17.0)) - 0.5) * 0.35;
		float deep = clamp(bank / 1.45, 0.0, 1.0);
		deep = floor(deep * 9.0 + dith) / 9.0;
		vec3 col = deep < 0.18 ? mix(BED, SHALLOW, deep / 0.18) : (deep < 0.5 ? mix(SHALLOW, MID, (deep - 0.18) / 0.32) : mix(MID, DEEP, (deep - 0.5) / 0.5));
		// Sky lying on the water in long slow patches.
		float sky = vnoise((p - flow * TIME * 0.25) / vec2(95.0, 26.0)) * 0.65 + vnoise(q / vec2(38.0, 9.0)) * 0.35;
		sky = floor(clamp((sky - 0.46) * 2.4, 0.0, 1.0) * 5.0 + dith) / 5.0;
		col = mix(col, SKY, sky * mix(0.26, 0.16, night));
		COLOR = vec4(col, 1.0);
	} else {
		// Ripples: thin crests lying flat on the screen, in gusts, each with a dark line under it.
		float gust = smoothstep(0.40, 0.72, vnoise((p - flow * TIME * 0.45) / vec2(70.0, 34.0)));
		float t = TIME * 0.55;
		float a = vnoise(vec2(q.x / 21.0, q.y / 2.1 + t));
		float b = vnoise(vec2(q.x / 12.0 + 40.0, q.y / 1.7 - t * 1.3));
		float a2 = vnoise(vec2(q.x / 21.0, (q.y - 1.0) / 2.1 + t));
		float b2 = vnoise(vec2(q.x / 12.0 + 40.0, (q.y - 1.0) / 1.7 - t * 1.3));
		float crest = step(mix(0.86, 0.71, gust), a * 0.55 + b * 0.45);
		float under = step(mix(0.86, 0.71, gust), a2 * 0.55 + b2 * 0.45) * (1.0 - crest);
		vec4 o = vec4(0.0);
		if (under > 0.5) {
			o = vec4(0.04, 0.13, 0.20, 0.28);
		}
		if (crest > 0.5) {
			o = vec4(0.56, 0.75, 0.80, mix(0.46, 0.34, night));
		}
		// Foam: a broken line washing in and out along the bank.
		float wash = 0.045 + 0.035 * sin(TIME * 0.9 + (g.x + g.y) * 1.7) + 0.09 * vnoise(q / vec2(11.0, 6.0));
		if (d < wash && vnoise(q / vec2(4.0, 2.5) + 9.0) > 0.42) {
			o = vec4(0.80, 0.88, 0.86, mix(0.75, 0.42, night));
		} else if (d < wash + 0.06 && dith > 0.5) {
			o = vec4(0.62, 0.76, 0.76, mix(0.40, 0.22, night));
		}
		// Glints: a pixel or three of light, gone in a blink.
		vec2 cell = floor(p / vec2(3.0, 1.0));
		float tick = floor(TIME * 3.0 + hash(cell + 77.0) * 3.0);
		if (hash(cell + vec2(tick * 13.0, tick * 7.0)) > 1.0 - mix(0.0011, 0.0005, night) * (0.4 + gust)) {
			o = vec4(0.94, 0.98, 1.0, 0.85);
		}
		COLOR = o;
	}
}

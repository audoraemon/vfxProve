// Rain on the ground (TownAir), under everything that stands. The stones darken as they take the water, and where the paving dips puddles
// gather: a dark lip, the sky in them, rings where drops strike. They dry from the edge in. World pixels, no pattern on the screen.
// Snow (lies 0-1) covers the open ground first, from its hollows out, and the trodden paving last and thinnest.
shader_type canvas_item;
render_mode unshaded;

global uniform float idle_time;
uniform float wet = 0.0;
uniform float rain = 0.0;
uniform float night = 0.0;
uniform float lies = 0.0;
// A storm's sky (TownSky) is dark in the puddles too.
uniform float storm = 0.0;
// Where the ground is paved (TownAir.paving()), over `area` (ground units: x, y, w, h): there puddles gather; the open ground only darkens.
uniform sampler2D paving : filter_linear, repeat_disable;
uniform vec4 area;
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

float dip(vec2 p) {
	return 0.66 * vnoise(p / vec2(46.0, 23.0)) + 0.34 * vnoise(p / vec2(15.0, 7.5) + 9.0);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// The snow at p: rgb and how much of the ground it hides.
vec4 snow_at(vec2 p, float stone) {
	float hold = min(lies * 1.35, 1.0) * mix(1.0, 0.54, stone);
	float d = 0.50 * vnoise(p / vec2(38.0, 19.0) + 31.0) + 0.32 * vnoise(p / vec2(11.0, 5.5) + 3.0) + 0.18 * vnoise(p / vec2(4.0, 2.0) + 17.0);
	float over = d - (1.0 - hold);
	if (over <= 0.0) {
		return vec4(0.0);
	}
	// Three tones, no gradient: the thin rim, the cover, and the crests that catch the light from the upper left.
	float crest = d - (0.50 * vnoise((p + vec2(3.0, 2.0)) / vec2(38.0, 19.0) + 31.0) + 0.32 * vnoise((p + vec2(3.0, 2.0)) / vec2(11.0, 5.5) + 3.0)
		+ 0.18 * vnoise((p + vec2(3.0, 2.0)) / vec2(4.0, 2.0) + 17.0));
	vec3 day = over < 0.030 ? vec3(0.70, 0.77, 0.89) : (crest > 0.050 ? vec3(0.98, 0.99, 1.0) : vec3(0.90, 0.93, 0.98));
	vec3 dark = over < 0.030 ? vec3(0.46, 0.53, 0.68) : (crest > 0.050 ? vec3(0.80, 0.86, 0.97) : vec3(0.69, 0.75, 0.88));
	return vec4(mix(day, dark, night), 1.0);
}

void fragment() {
	vec2 p = floor(wpos);
	vec2 g = vec2(p.x / 32.0 + p.y / 16.0, p.y / 16.0 - p.x / 32.0) * 0.5;
	float stone = texture(paving, (g - area.xy) / area.zw).r;
	COLOR = vec4(mix(vec3(0.07, 0.08, 0.13), vec3(0.02, 0.03, 0.09), night), mix(0.16, 0.27, stone) * wet);
	float edge = mix(0.90, 0.650, wet) + 0.5 * (1.0 - smoothstep(0.45, 0.95, stone));
	if (edge < 0.95) {
		float d = dip(p);
		if (d > edge) {
			float deep = d - edge;
			// The sky, broken into long level bands that shiver while it rains.
			float band = vnoise(vec2(p.x / 21.0 + idle_time * 0.15, (p.y + sin(p.x / 9.0 + idle_time * 2.0) * rain) / 2.6));
			vec3 sky = mix(vec3(0.50, 0.57, 0.63), vec3(0.72, 0.77, 0.79), step(0.56, band));
			sky = mix(sky, mix(vec3(0.17, 0.23, 0.38), vec3(0.30, 0.38, 0.55), step(0.60, band)), night);
			sky *= 1.0 - 0.34 * storm * (1.0 - night);
			float a = 0.62;
			if (deep < 0.010) {
				sky = vec3(0.13, 0.13, 0.16);
				a = 0.42;
			} else if (dip(p + vec2(0.0, 2.0)) < edge) {
				sky *= 1.16;  // the near lip catches the light
			}
			// Rings: one drop at a time in each cell, its ring opening and gone.
			if (rain > 0.0 && deep >= 0.010) {
				vec2 cell = floor(p / vec2(12.0, 7.0));
				float own = hash(cell + 3.0);
				float t = idle_time * (1.0 + own) + own * 17.0;
				vec2 at = (cell + 0.25 + 0.5 * vec2(hash(cell + floor(t) * 5.0), hash(cell + floor(t) * 7.0 + 1.0))) * vec2(12.0, 7.0);
				float r = length((p - at) * vec2(1.0, 2.0));
				float ring = fract(t) * 7.0;
				if (hash(cell + floor(t) * 11.0) < rain && abs(r - ring) < 0.75 && ring < 5.5) {
					sky = mix(vec3(0.90, 0.94, 0.95), vec3(0.52, 0.62, 0.80), night);
					a = 0.72 * (1.0 - ring / 6.0);
				}
			}
			COLOR = vec4(sky, a * smoothstep(0.0, 0.25, wet));
		}
	}
	if (lies > 0.0) {
		vec4 s = snow_at(p, stone);
		if (s.a > 0.0) {
			COLOR = s;
		}
	}
}

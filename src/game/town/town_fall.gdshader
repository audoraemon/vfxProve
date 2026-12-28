// The river's source (TownFall), locked to the world's pixels. part 0: the cliff, its painted strip (assets/town/cliff.png) leaned
// along the ground, and its shade on the water. part 1: a spring that breaks out of a cave in it, falls in two steps, and boils.
shader_type canvas_item;
render_mode unshaded;

uniform int part = 0;
uniform sampler2D rock : filter_nearest, repeat_disable;
// The foot of the cliff at its west end (world px); it runs half a pixel down for each to the right.
uniform vec2 start = vec2(0.0);
// Lengths along it, px: to the water's east bank, to its end, and the fall's middle and half width.
uniform float bank = 100.0;
uniform float run = 140.0;
uniform float mid = 60.0;
uniform float half_w = 27.0;
uniform float night = 0.0;
const float FACE = 48.0;
// The cave's floor and the ledge the water strikes, px over the foot.
const float MOUTH = 26.0;
const float LEDGE = 11.0;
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

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec4 cliff(vec2 p, float u, float up) {
	// The east end sinks into the bank.
	float sink = floor(pow(clamp((u - bank + 26.0) / (run - bank + 26.0), 0.0, 1.0), 1.6) * FACE);
	float row = FACE - 1.0 - up - sink;
	vec4 c = vec4(0.0);
	if (row >= 0.0 && row < 60.0 && !(u > bank && up < 0.0)) {
		c = texelFetch(rock, ivec2(int(mod(u, 512.0)), int(row)), 0);
	}
	if (c.a < 0.5 && up < 1.0 && u < bank) {
		// The rock's image and shade on the water: broken rows that swim, thinner outward.
		float down = -up;
		float swim = floor(sin(p.y * 0.8 + TIME * 1.3) * 1.5 + vnoise(vec2(p.y / 3.0, TIME * 0.6)) * 2.0);
		vec4 image = texelFetch(rock, ivec2(int(mod(u + swim, 512.0)), int(clamp(FACE - 4.0 - down * 1.6, 6.0, 47.0))), 0);
		float a = 0.62 * (1.0 - down / 26.0);
		if (down < 26.0 && a > bayer4(p) * 0.55) {
			c = vec4(image.rgb * vec3(0.42, 0.55, 0.58), min(a, 0.55));
		}
	}
	return c;
}

vec4 fall(vec2 p, float u, float up) {
	float x = u - mid;
	float dith = bayer4(p);
	vec4 c = vec4(0.0);
	// The cave: a low arch, black inside.
	float cave = half_w * 0.86;
	float arch = MOUTH + 9.0 * sqrt(max(0.0, 1.0 - (x * x) / (cave * cave))) + floor(vnoise(vec2(u / 4.0, 3.0)) * 3.0) - 1.0;
	if (abs(x) < cave && up >= MOUTH - 2.0 && up < arch) {
		c = vec4(mix(vec3(0.05, 0.06, 0.07), vec3(0.14, 0.13, 0.12), step(arch - 2.0, up)), 1.0);
	}
	// The water: it leaves the cave smooth, frays as it falls, and spreads where it strikes the ledge.
	bool low = up < LEDGE;
	float spread = low ? half_w + 3.0 : half_w * (0.80 + 0.10 * (1.0 - (up - LEDGE) / (MOUTH - LEDGE)));
	float ragged = (vnoise(vec2(u / 2.0, up / 7.0 + TIME * 2.2)) - 0.5) * 5.0;
	if (abs(x) < spread + ragged && up < MOUTH + 3.0 && up > -3.0) {
		// Two teeth of rock part it; the water closes again under each.
		float tooth = min(abs(x + half_w * 0.34 - (low ? 4.0 : 0.0)), abs(x - half_w * 0.46 + (low ? 6.0 : 0.0)));
		float split = low ? step(tooth, 2.4) * step(2.0, up) : step(tooth, 1.6) * step(up, MOUTH - 7.0);
		float speed = low ? 3.4 : 2.7;
		float a = vnoise(vec2(u / 1.6, up / 12.0 + TIME * speed));
		float b = vnoise(vec2(u / 4.6 + 31.0, up / 21.0 + TIME * speed * 0.8));
		float t = a * 0.58 + b * 0.42;
		// Smooth and dark at the lip, white where it strikes.
		t += up > MOUTH - 1.0 ? -0.20 : 0.0;
		t += 0.24 * (1.0 - clamp((low ? up : up - LEDGE) / 6.0, 0.0, 1.0));
		t -= 0.16 * smoothstep(0.62, 1.0, abs(x) / spread);
		t += (dith - 0.5) * 0.10;
		vec3 w = t < 0.34 ? vec3(0.24, 0.43, 0.48) : (t < 0.48 ? vec3(0.42, 0.63, 0.67) : (t < 0.63 ? vec3(0.66, 0.82, 0.84) : vec3(0.91, 0.96, 0.95)));
		if (split < 0.5 || t > 0.60) {
			c = vec4(w, 1.0);
		}
	}
	// The pool: water that boils white under the fall and drifts off in broken rings.
	vec2 q = vec2(x, (up + 8.0) * 2.0);
	float d = length(q / vec2(half_w + 12.0, 30.0));
	float boil = up >= 3.0 || d >= 1.0 ? 0.0 : vnoise(vec2(p.x / 4.0 + sin(TIME) * 0.6, p.y / 2.4 - TIME * 1.9)) * 0.6 + vnoise(vec2(p.x / 2.0 - TIME * 1.3, p.y / 1.6 + TIME)) * 0.4;
	if (up < 3.0 && d < 1.0 && boil > 0.18 + 0.62 * d) {
		c = vec4(mix(vec3(0.64, 0.79, 0.80), vec3(0.93, 0.97, 0.96), step(0.42 + 0.4 * d, boil)), 1.0);
	} else if (up < -4.0 && d < 2.1 && c.a < 0.5) {
		float ring = sin(d * 13.0 - TIME * 2.6 + vnoise(p / vec2(9.0, 5.0)) * 3.0);
		if (ring > 0.55 && vnoise(p / vec2(5.0, 2.0) + 7.0) > 0.40 + 0.12 * d) {
			c = vec4(0.72, 0.85, 0.85, 0.80 * (1.0 - d / 2.2));
		}
	}
	// Drops thrown up at the ledge and the foot, and the mist that hangs over the pool.
	float foot = min(abs(up - 5.0) / 8.0, abs(up - LEDGE - 3.0) / 4.0);
	float tick = floor(TIME * 9.0);
	if (foot < 1.0 && abs(x) < half_w + 8.0 && hash(p + vec2(tick * 17.0, tick * 5.0)) > 0.955 + 0.04 * foot) {
		c = vec4(0.95, 0.98, 0.98, 0.9);
	}
	float mist = 1.0 - length(vec2(x / (half_w + 16.0), (up - 6.0) / 19.0));
	mist *= mist <= 0.0 ? 1.0 : 0.55 + 0.45 * vnoise(vec2(p.x / 17.0 + TIME * 0.25, p.y / 9.0 + TIME * 0.55));
	if (mist > 0.0) {
		float m = floor(mist * 5.0 + dith) / 5.0 * 0.42;
		c = vec4(mix(c.rgb, vec3(0.86, 0.92, 0.92), c.a > 0.0 ? m : 1.0), max(c.a, m));
	}
	c.rgb *= mix(1.0, 0.86, night);
	return c;
}

void fragment() {
	vec2 p = floor(wpos);
	float u = p.x - start.x;
	float up = floor(start.y + floor(u * 0.5)) - p.y;
	COLOR = part == 0 ? cliff(p, u, up) : fall(p, u, up);
}

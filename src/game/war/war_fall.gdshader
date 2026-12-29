// The War Field's falls (WarFall): the river coming down the high land's rock faces, one quad a fall. After the towns' fall (town_fall.gdshader).
//   UV     px from the fall's middle; px over the water it falls into
//   COLOR  red its height, green half its width (px / 256), blue which fall it is
shader_type canvas_item;
render_mode unshaded;

uniform float night = 0.0;
// The baked ground, its size and the screen point of its first pixel: the water falls only where the bake left the rock behind it open.
uniform sampler2D ground : filter_nearest, repeat_disable;
uniform vec2 size;
uniform vec2 origin;
const vec3 WATER_KEY = vec3(38.0, 66.0, 74.0) / 255.0;
const vec3 FALL_KEY = vec3(34.0, 39.0, 41.0) / 255.0;
varying vec2 wpos;
varying flat vec3 shape;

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
	shape = COLOR.rgb;
}

void fragment() {
	vec2 p = floor(wpos);
	float x = floor(UV.x);
	float up = floor(UV.y);
	float tall = floor(shape.r * 256.0 + 0.5);
	float half_w = floor(shape.g * 256.0 + 0.5);
	float own = floor(shape.b * 256.0 + 0.5) * 37.0;
	float dith = bayer4(p);
	vec4 c = vec4(0.0);
	// The sheet bends over the lip, tears into strands on the rock, strikes ledges that lie higher and lower along it, and closes again.
	float u = x + own;
	float ledge = floor(tall * (0.36 + 0.26 * (vnoise(vec2(u / 9.0, 3.0)) - 0.5)));
	float ledge2 = floor(tall * (0.70 + 0.22 * (vnoise(vec2(u / 7.0, 8.0)) - 0.5)));
	bool low = up < ledge;
	float from = low ? ledge : (up < ledge2 ? ledge2 : tall + 2.0);
	float under = low ? 0.0 : (up < ledge2 ? ledge : ledge2);
	float fell = clamp((from - up) / max(from - under, 1.0), 0.0, 1.0);
	float side = half_w - abs(x) + (vnoise(vec2(u / 3.0, up / 6.0)) - 0.5) * 5.0 + (low ? 1.0 : -2.0 * fell);
	vec3 behind = texture(ground, (p - origin + 0.5) / size).rgb;
	bool open = all(lessThan(abs(behind - FALL_KEY), vec3(0.002))) || (up < 4.0 && all(lessThan(abs(behind - WATER_KEY), vec3(0.002))));
	if (open && side > 0.0 && up <= tall + 1.0 && up > -3.0) {
		// It gathers speed as it falls: the way is bent, never the time (a speed of its own for each row would tear the rows apart as time goes on).
		float way = sqrt(max(tall - up, 0.0) + 16.0) * 0.75;
		float a = vnoise(vec2(u / 1.7, way * 1.25 - TIME * 3.2));
		float b = vnoise(vec2(u / 5.0 + 31.0, way * 0.7 - TIME * 1.8));
		// Where the strands run, and the gaps between them, which open as the water falls.
		float sway = u + (vnoise(vec2(up / 6.0, own + from)) - 0.5) * 5.0;
		float strand = vnoise(vec2(sway / 4.6, floor(from / 7.0) * 3.0)) * 0.72 + vnoise(vec2(sway / 1.9, 5.0 + up / 9.0)) * 0.28;
		float gap = smoothstep(0.05, 0.60, fell) * smoothstep(1.02, 0.80, fell) * 0.37;
		float t = a * 0.46 + b * 0.30 + strand * 0.30;
		t -= up > tall - 3.0 ? 0.26 : 0.0;
		t += 0.30 * smoothstep(0.55, 1.0, fell) - 0.12 * smoothstep(5.0, 0.0, side);
		t += (dith - 0.5) * 0.04;
		vec3 w = t < 0.36 ? vec3(0.22, 0.41, 0.47) : (t < 0.50 ? vec3(0.38, 0.59, 0.64) : (t < 0.64 ? vec3(0.62, 0.79, 0.82) : vec3(0.90, 0.95, 0.95)));
		if (strand > gap || t > 0.70) {
			c = vec4(w, 1.0);
		} else {
			// Wet rock, its beds still to be seen, with water running thin over it.
			float bed = vnoise(vec2(u / 6.0, up / 2.2));
			c = vec4(strand > gap - 0.08 ? vec3(0.21, 0.32, 0.35) : (bed > 0.62 ? vec3(0.36, 0.36, 0.33) : (bed > 0.34 ? vec3(0.27, 0.28, 0.26) : vec3(0.17, 0.19, 0.18))), 1.0);
		}
	} else if (open && up > 0.0) {
		c = vec4(vnoise(vec2(u / 6.0, up / 2.2)) > 0.5 ? vec3(0.32, 0.32, 0.29) : vec3(0.21, 0.23, 0.22), 1.0);
	}
	// The pool boils under it and drifts off in broken rings, down the river: toward the viewer's left.
	vec2 q = vec2(x + min(up, 0.0) * -0.9, (up + 7.0) * 2.0);
	float d = length(q / vec2(half_w + 6.0, 27.0));
	if (up < 3.0 && d < 1.0) {
		float boil = vnoise(vec2(p.x / 4.0 + sin(TIME) * 0.6, p.y / 2.4 - TIME * 1.9)) * 0.6 + vnoise(vec2(p.x / 2.0 - TIME * 1.3, p.y / 1.6 + TIME)) * 0.4;
		if (boil > 0.20 + 0.62 * d) {
			c = vec4(mix(vec3(0.64, 0.79, 0.80), vec3(0.93, 0.97, 0.96), step(0.42 + 0.4 * d, boil)), 1.0);
		}
	}
	// Drops thrown up where it strikes, and the mist that hangs there.
	float strike = min(abs(up - 5.0) / 8.0, abs(up - ledge - 3.0) / 4.0);
	float tick = floor(TIME * 9.0);
	if (strike < 1.0 && abs(x) < half_w + 5.0 && hash(p + vec2(tick * 17.0, tick * 5.0)) > 0.955 + 0.04 * strike) {
		c = vec4(0.95, 0.98, 0.98, 0.9);
	}
	float mist = 1.0 - length(vec2(x / (half_w + 13.0), (up - 7.0) / 21.0));
	mist *= mist <= 0.0 ? 1.0 : 0.55 + 0.45 * vnoise(vec2(p.x / 17.0 + TIME * 0.25, p.y / 9.0 + TIME * 0.55));
	if (mist > 0.0) {
		float m = floor(mist * 5.0 + dith) / 5.0 * 0.42;
		c = vec4(mix(c.rgb, vec3(0.86, 0.92, 0.92), c.a > 0.0 ? m : 1.0), max(c.a, m));
	}
	vec3 grey = vec3(dot(c.rgb, vec3(0.299, 0.587, 0.114))) * vec3(1.04, 1.01, 0.95);
	c.rgb = mix(c.rgb, grey * 0.84, 0.55 * night);
	COLOR = c;
}

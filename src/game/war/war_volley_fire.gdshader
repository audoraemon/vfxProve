// The arrows of a volley that burn (WarVolley, by night): the flame at the head of each with the sparks it leaves, or, with `glow` on, its light on the ground under it, for the
// light map. The same slots as war_volley.gdshader: INSTANCE_CUSTOM: when it was loosed, how long it flies, how high its arc is, 2 for one that burns. COLOR: its whole way in
// screen pixels, and how high over the ground its two ends are.
shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;

const float ROUND = 64.0;
const float WIDE = 30.0;
// The figures' pixel, in world pixels.
const float PIXEL = 0.65025;
const float HEAD = 5.0;

varying vec2 px;
varying flat vec2 along;
varying flat float own;

void vertex() {
	float age = clock - INSTANCE_CUSTOM.x;
	age += age < -ROUND * 0.5 ? ROUND : 0.0;
	float k = age / INSTANCE_CUSTOM.y;
	vec2 corner = VERTEX;
	VERTEX = vec2(0.0);
	if (INSTANCE_CUSTOM.w > 1.5 && k >= 0.0 && k < 1.0) {
		vec2 way = COLOR.xy;
		vec2 at = way * k - vec2(0.0, 4.0 * INSTANCE_CUSTOM.z * k * (1.0 - k));
		along = normalize(way - vec2(0.0, 4.0 * INSTANCE_CUSTOM.z * (1.0 - 2.0 * k)) + vec2(0.001));
		own = floor(age * 20.0) + INSTANCE_CUSTOM.z;
		px = corner * WIDE;
		VERTEX = px + floor(at + along * HEAD + 0.5);
	}
}

float chance(float a, float b) {
	return fract(sin(a * 12.9898 + b * 78.233) * 43758.5453);
}

void fragment() {
	vec2 p = (floor(px / PIXEL) + 0.5) * PIXEL;
	vec4 c = vec4(0.0);
	// The flame: hot at the head, redder and thinner behind it.
	for (int j = 5; j >= 0; j--) {
		float f = float(j);
		vec2 at = -along * f * 1.7 + vec2(0.0, -0.35 * f) + (vec2(chance(own, f), chance(own, f + 9.0)) - 0.5) * (0.4 + 0.3 * f);
		float r = 1.9 - 0.25 * f;
		if (dot(p - at, p - at) < r * r) {
			c = vec4(j < 1 ? vec3(1.0, 0.86, 0.42) : (j < 3 ? vec3(1.0, 0.56, 0.14) : vec3(0.84, 0.22, 0.07)), 1.0);
		}
	}
	// And three sparks it leaves.
	for (int j = 0; j < 3; j++) {
		float f = float(j);
		float gone = fract(own * 0.13 + f * 0.37);
		vec2 at = -along * (9.0 + 7.0 * gone) + vec2(chance(floor(own * 0.13 + f * 0.37), f) * 6.0 - 3.0, 3.0 * gone);
		vec2 far = abs(p - (floor(at / PIXEL) + 0.5) * PIXEL);
		if (c.a == 0.0 && max(far.x, far.y) < 0.5) {
			c = vec4(1.0, 0.62, 0.2, 1.0 - gone);
		}
	}
	COLOR = c;
}

// A cloak of night on one person (CloakOfNightFx.CloakShimmer): a hood and a long cloth from the shoulders to the ground, open down the front so
// that he is still known by his clothes, lit from the upper left, its hem running out into shade. In screen pixels round his feet.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// The quad (pixels), where his feet are in it, and how tall he is.
uniform vec2 span = vec2(40.0, 56.0);
uniform vec2 feet = vec2(20.0, 48.0);
uniform float head = 20.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
// 0..1: how far it has closed round him from the ground up.
uniform float shut = 1.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(ART_UV(UV, v_world) * span) + 0.5 - feet;
	float k = head / 20.0;
	float tall = head + 3.0;
	float y = -p.y;
	float u = clamp(y / tall, 0.0, 1.0);
	float sway = sin(clock * 1.7 + seed - u * 2.6) * (1.0 - u) * 1.3;
	float x = p.x - sway;
	// Its half width: the hood, the shoulders, then the cloth falling wider to the ground.
	float hood = tall * 0.72;
	float w = y > hood ? 5.0 * k * sqrt(max(1.0 - pow((y - hood) / (tall - hood), 2.0), 0.0)) : mix(7.4, 5.4, u / 0.72) * k;
	if (y > hood - 2.0 && y <= hood) w = 4.3 * k;
	w += 0.5 * sin(clock * 2.3 + seed * 1.7 + y * 0.5) * (1.0 - u);
	// The hem runs out in rags.
	float rag = 3.5 * hash21(vec2(floor(x * 0.5), seed)) + 1.2 * sin(clock * 1.9 + floor(x * 0.5) * 2.1);
	float a = 0.0;
	vec3 c = vec3(0.0);
	if (abs(x) < w && y < tall && y > -2.5 + rag * 0.55 && u <= shut + 0.02) {
		// The front stands open below the face: a slit that widens to the ground. In the hood the face is in shade.
		float open = (y > hood ? 2.9 : 0.5 + 2.3 * (1.0 - u / 0.72)) * k;
		float gap = open - abs(x - 0.8);
		float fold = sin(x * 1.35 / sqrt(k) + seed + 0.9 * sin(y * 0.16 + clock * 0.8 + seed)) + 0.35 * sin(x * 2.9 - y * 0.12);
		// The left side faces the light, the right side lies in its own shade.
		float light = 0.42 - 0.07 * x / k + 0.22 * fold * (0.4 + 0.6 * (1.0 - u)) + (y > hood ? 0.10 : 0.0);
		int tone = int(clamp(light, 0.0, 0.999) * 5.0);
		c = vec3(0.022, 0.024, 0.042);
		if (tone == 1) c = vec3(0.045, 0.048, 0.080);
		if (tone == 2) c = vec3(0.080, 0.086, 0.132);
		if (tone == 3) c = vec3(0.140, 0.148, 0.208);
		if (tone == 4) c = vec3(0.235, 0.245, 0.320);
		a = 0.84;
		if (gap > 0.0) { a = y > hood ? 0.50 : 0.34; c = vec3(0.020, 0.021, 0.038); }
		else if (gap > -1.0 && x < 0.8) c = vec3(0.235, 0.245, 0.320);
		// The outline: lit along the upper left, dark round the rest.
		if (w - abs(x) < 1.0 || tall - y < 1.0) { a = 0.92; c = x < 0.5 && y > 4.0 ? vec3(0.300, 0.312, 0.400) : vec3(0.016, 0.017, 0.030); }
		if (y < 1.5) a *= 0.66;
	} else if (y <= 2.0 && y > -4.0 && abs(x) < w + 2.0 && shut > 0.3) {
		// What the hem gives to the ground: shade in shreds, creeping.
		float s = vnoise(vec2(p.x * 0.34 - clock * 0.6, p.y * 0.8 + seed)) - 0.10 * abs(x) * 0.5 - 0.06 * (2.0 - y);
		if (s > 0.24) { a = s > 0.44 ? 0.56 : 0.34; c = vec3(0.022, 0.024, 0.042); }
	}
	if (a <= 0.0) discard;
	COLOR = vec4(c, a);
}

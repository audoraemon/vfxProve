// The winding sheet on one guised person (CorpseGuiseFx.GuiseMark): old grave linen over his head and round his body to the knees, bound across,
// open at the face, in rags below. Lit from the upper left. In screen pixels round his feet, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// The quad (pixels), where his feet are in it, and how tall he is.
uniform vec2 span = vec2(28.0, 40.0);
uniform vec2 feet = vec2(14.0, 34.0);
uniform float head = 17.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
// 0..1: how far it has wound round him, from the head down.
uniform float wound = 1.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(ART_UV(UV, v_world) * span) + 0.5 - feet;
	float k = head / 17.0;
	float tall = head + 1.0;
	float y = -p.y;
	float neck = tall * 0.56;
	float knee = tall * 0.20;
	// The loose ends below the knee swing a little.
	float x = p.x - sin(clock * 1.4 + seed) * 0.8 * clamp((neck - y) / neck, 0.0, 1.0);
	float w = 0.0;
	if (y > neck) {
		float h = (y - neck) / (tall - neck);
		w = 4.9 * k * sqrt(max(1.0 - pow(max(h - 0.35, 0.0) / 0.65, 2.0), 0.0)) - (h < 0.12 ? 0.8 : 0.0);
	} else {
		float d = 1.0 - y / neck;
		w = mix(4.4, 5.3, min(d * 3.0, 1.0)) * k;
	}
	float rag = 4.5 * hash21(vec2(floor(x * 0.5), seed)) - 1.0;
	float a = 0.0;
	vec3 c = vec3(0.0);
	if (abs(x) < w && y < tall && y > knee - rag && (tall - y) / tall <= wound + 0.02) {
		// Strip over strip, each a little askew: a dark line under every one, its upper edge in the light.
		float lay = y * 0.27 + x * (0.055 + 0.03 * sin(floor(y * 0.27) * 2.4 + seed)) + seed * 0.37;
		float in_strip = fract(lay);
		float light = 0.60 - 0.075 * x / k + 0.16 * (in_strip - 0.5) + 0.14 * (hash21(vec2(floor(lay), seed + 3.0)) - 0.5);
		if (y > neck) light += 0.08;
		int tone = int(clamp(light, 0.0, 0.999) * 5.0);
		c = vec3(0.400, 0.370, 0.340);
		if (tone == 1) c = vec3(0.560, 0.525, 0.470);
		if (tone == 2) c = vec3(0.730, 0.690, 0.610);
		if (tone == 3) c = vec3(0.880, 0.845, 0.755);
		if (tone == 4) c = vec3(0.980, 0.955, 0.870);
		a = 0.90;
		if (in_strip < 0.24) c *= 0.66;
		// His face in the opening, in the sheet's shade: he is still known by it. His clothes show where a strip has slipped.
		if (y > neck + 0.6 && y < tall - 3.4 * k && abs(x - 0.5) < 2.7 * k) { c = vec3(0.060, 0.060, 0.070); a = 0.30; }
		else if (y < neck && hash21(vec2(floor(lay), floor(x / 5.0) + seed)) > 0.88) a = 0.25;
		if (w - abs(x) < 1.0 || tall - y < 1.0) { a = 0.95; c = x < 0.5 ? vec3(0.340, 0.305, 0.290) : vec3(0.120, 0.105, 0.120); }
	}
	if (a <= 0.0) discard;
	COLOR = vec4(c, a);
}

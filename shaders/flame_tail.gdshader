// The fire a falling, burning stone drags behind it: UV.x 0 at the stone, 1 at the tail's end. It wraps the stone, tears into tongues and cools to
// soot-red. Whole art pixels whatever way it points.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform float length_px = 100.0;
uniform float width_px = 40.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 uv = ART_UV(UV, v_world);
	float x = uv.x;
	if (x < 0.0 || x > 1.0) discard;
	vec2 p = vec2(x * length_px - u_time * 210.0 + seed * 31.0, (uv.y - 0.5) * width_px);
	float big = vnoise(vec2(p.x * 0.045, p.y * 0.10 + seed));
	float small = vnoise(vec2(p.x * 0.11, p.y * 0.26 - seed));
	float wide = min(1.0, 0.72 + x * 2.4) * pow(1.0 - x, 0.75);  // round the stone, then to a point
	float off = abs((uv.y - 0.5) * 2.0 + (big - 0.5) * 0.7 * x) / max(wide, 0.001);
	float v = (1.0 - pow(off, 1.5)) * (1.18 - 0.85 * x) + ((big - 0.5) * 0.75 + (small - 0.5) * 0.65) * (0.35 + 1.1 * x);
	if (v < 0.10) discard;
	COLOR = vec4(fire_tone(v), 1.0);
}

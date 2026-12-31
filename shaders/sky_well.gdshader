// Skylift: the paving gives way to open sky, with clouds that drift deep under the feet of those it takes (torn_ground.gdshaderinc has the hole itself). On the
// ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/open_sky.gdshaderinc"
#include "res://shaders/torn_ground.gdshaderinc"

// The hole's middle in the world, px.
uniform vec2 middle = vec2(0.0);
uniform float bright = 1.0;
uniform float fade = 1.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(middle);
	if (length(to_ground(s)) > radius + 1.3) discard;
	bool deep;
	float fall;
	vec4 col = torn(s, deep, fall);
	if (deep) {
		col = vec4(open_sky(s, length(to_ground(s)) / radius, u_time, night) * bright, 1.0);
	}
	col.a *= fade;
	if (col.a <= 0.012) discard;
	COLOR = col;
}

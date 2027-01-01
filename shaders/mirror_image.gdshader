// What stands beside Mirrorfold's glass, upside down in it. mode 0: a building, each column hung from its own foot, so a long wall's image follows its base line
// (the river's way, town_reflect.gdshader). mode 1: people, already turned over by who draws them.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/lane_glass.gdshaderinc"

uniform int mode = 1;
uniform float strength = 0.86;
uniform vec3 silver = vec3(0.80, 0.88, 0.90);
uniform vec2 tex_size = vec2(1.0);
uniform vec2 anchor = vec2(0.0);
uniform vec2 src_at = vec2(0.0);
uniform vec2 src_size = vec2(1.0);
uniform vec2 fp = vec2(1.0);
uniform float mirror = 1.0;
varying vec2 v_world;
varying vec2 local;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	local = VERTEX;
}

void fragment() {
	vec2 w = floor(v_world) + 0.5;
	// (not on the cut edge)
	if (!glass(w) || !glass(w - vec2(0.0, 2.0)) || !glass(w + vec2(0.0, 2.0)) || !glass(w + vec2(2.0, 0.0)) || !glass(w - vec2(2.0, 0.0))) discard;
	vec2 push = ring_at(w).xy;
	vec4 px;
	float away = 0.0;
	if (mode == 0) {
		vec2 l = floor(local) + 0.5 + push;
		float foot = l.x < 0.0 ? -min(-l.x, 32.0 * fp.x) * 0.5 : -min(l.x, 32.0 * fp.y) * 0.5;
		float up = l.y - foot;
		if (up < 0.0) discard;
		away = clamp(up / 150.0, 0.0, 1.0);
		vec2 at = vec2(l.x * mirror, foot - up) + anchor;
		if (at.x < src_at.x || at.y < src_at.y || at.x > src_at.x + src_size.x || at.y > src_at.y + src_size.y) discard;
		px = texture(TEXTURE, at / tex_size);
	} else {
		px = COLOR;
	}
	if (px.a < 0.35) discard;
	COLOR = vec4(px.rgb * silver, strength * (1.0 - 0.35 * away));
}

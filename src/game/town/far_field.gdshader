shader_type canvas_item;
// Snow on what the farms past the map's edge draw themselves (FarFarms): a field takes it between what stands on it, as the town's own do
// (structure_sprite.gdshader's `plot`), so the fence, the stubble and the ridges of the furrows show; a haystack only on its top (`cap`).

#include "res://src/core/snow.gdshaderinc"

uniform sampler2D face_map : filter_nearest;
uniform bool use_face = false;
uniform float cap = 0.0;  // the share of the picture's height that holds snow; 0: a field

varying vec4 own;

void vertex() {
	own = COLOR;
}

void fragment() {
	if (snow_lies > 0.0 && COLOR.a > 0.5) {
		vec3 c = texture(TEXTURE, UV).rgb;
		vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
		float up;
		if (cap > 0.0) {
			up = UV.y < cap * (0.7 + 0.6 * snow_noise(vec2(p.x / 5.0, 7.0))) ? 0.95 : 0.0;
		} else {
			up = use_face ? smoothstep(0.25, 0.60, texture(face_map, UV).z) : 0.95;
			up *= smoothstep(0.36, 0.28, dot(c, vec3(0.299, 0.587, 0.114)));
		}
		COLOR.rgb = snow_over(c, up, p) * own.rgb;
	}
}

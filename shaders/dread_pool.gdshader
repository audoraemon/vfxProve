// The ground a Dread holds (DreadOfTheDarkFx.Pool): the dark that lay there already thickens, from the click outward, in the Dark of the Veil's own
// tones (living_shadow.gdshaderinc). Which ground is dark comes as a small picture, a point for each cell of it; its border is torn here, and ahead
// of the front the dark runs in the joints between the stones. On the ground plane: nobody who stands in it is darkened. Flat tones, whole art pixels.
shader_type canvas_item;
render_mode blend_mul, unshaded;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"
#include "res://shaders/stones.gdshaderinc"

uniform sampler2D dark : filter_linear, repeat_disable;
// The quad's side (ground units; the click is its middle), how far from the click the front is, and how far the farthest dark ground is.
uniform float span = 12.0;
uniform float front = 0.0;
uniform float far = 6.0;
uniform float shown = 1.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 uv = ART_UV(UV, v_world);
	vec2 g = (uv - 0.5) * span;
	float d = length(g);
	vec2 dir = g / max(d, 0.001);
	float step_uv = 0.55 / span;
	float m = texture(dark, uv).r * 0.28 + (texture(dark, uv + vec2(step_uv, 0.0)).r + texture(dark, uv - vec2(step_uv, 0.0)).r
		+ texture(dark, uv + vec2(0.0, step_uv)).r + texture(dark, uv - vec2(0.0, step_uv)).r) * 0.18;
	float torn = dark_torn(g, dir, seed, clock * 0.10);
	float ahead = front - d + torn * 0.9;
	float e = min((m - 0.42) * 1.8 + torn * 0.34, ahead);
	float a = 0.0;
	if (e > 0.0) a = 0.26;
	if (e > 0.16) a = 0.40;
	if (e > 0.42) a = 0.52;
	if (e > 0.85) a = 0.60;
	if (a <= 0.0 && front < far && m > 0.3 && on_stones(g)) a = dark_joint(g, ahead, stone_at(g * 2.5 + seed).z, seed) * 0.8;
	a *= floor(shown * 6.0 + 0.5) / 6.0;
	if (a <= 0.0) discard;
	COLOR = vec4(dark_left(a), 1.0);
}

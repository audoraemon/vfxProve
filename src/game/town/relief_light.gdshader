// A building's baked lamplight (TownRelief's atlas) laid into the light map over the ground's pools: a wall turned away hides
// the pool behind it, a wall turned to the lamp carries its light.
shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform sampler2D atlas : filter_nearest;
uniform float scale = 1.0;

void fragment() {
	vec4 l = texture(atlas, UV);
	COLOR = vec4(vec3(l.r * scale), step(0.5, l.a));
}

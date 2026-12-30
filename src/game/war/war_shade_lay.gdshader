// Lays the War Field's cast shadows on its ground: `shapes` is white where a shadow falls (war_shade.gdshader), all of it one flat `colour`.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D shapes : filter_nearest, repeat_disable;
uniform vec4 colour;

void fragment() {
	COLOR = vec4(colour.rgb, colour.a * step(0.5, texture(shapes, UV).r));
}

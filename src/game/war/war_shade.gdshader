// A cast shadow painted into the War Field's ground (WarFieldFloor.ShadePaint): the picture's shape, flat; the group it lies in gives it its darkness.
shader_type canvas_item;
render_mode unshaded;

void fragment() {
	COLOR = vec4(1.0, 1.0, 1.0, step(0.5, texture(TEXTURE, UV).a));
}

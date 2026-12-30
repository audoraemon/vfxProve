// The arrows that stand in the War Field's ground (WarArrows): INSTANCE_CUSTOM.x is the picture's number in the row of ten.
shader_type canvas_item;

void vertex() {
	UV = vec2((UV.x + floor(INSTANCE_CUSTOM.x + 0.5)) / 10.0, UV.y);
}

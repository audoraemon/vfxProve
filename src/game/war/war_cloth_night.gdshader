// What is no fire by night, though it has the colour of one: the gold of banners and knobs, yellow flowers, pale wood. The colour grade (town_grade.gdshader, keep_lit) saves
// every bright warm pixel from the night, for flames and lit windows; here each such pixel is taken down to where little of it is saved (WarNight.DULL), so gold is gold
// still and shines no more.
shader_type canvas_item;

const float DULL = 0.7;

void fragment() {
	vec4 c = COLOR;
	float warm = smoothstep(0.16, 0.24, c.r - c.b);
	c.rgb *= mix(1.0, min(DULL / max(c.r, 0.01), 1.0), warm);
	COLOR = c;
}

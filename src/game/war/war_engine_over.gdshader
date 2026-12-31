// A siege engine struck (white) or frozen (ice): its own picture, brought to one colour (WarEngineBody.tint).
shader_type canvas_item;

uniform vec4 over = vec4(1.0, 1.0, 1.0, 0.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, over.rgb, over.a);
}

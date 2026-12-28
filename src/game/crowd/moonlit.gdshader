// People and animals in the NIGHT look (Moonlit): their clothes and faces lifted out of the dark, their dark outline left as it is.
// The night's grade takes bright, strongly warm pixels for flames and lets them glow (town_grade.gdshader keep_lit), so a warm colour is
// lifted no further than `most_warm`: a yellow dress stays cloth.
// One material for everybody, so a crowd is still drawn in one batch.
shader_type canvas_item;

uniform float lift = 1.0;
uniform float most = 0.9;
uniform float most_warm = 0.66;

void fragment() {
	float top = max(COLOR.r, max(COLOR.g, COLOR.b));
	float warm = smoothstep(0.25, 0.5, (COLOR.r - COLOR.b) / max(top, 0.001));
	float room = max(mix(most, most_warm, warm) - top, 0.001);
	float more = top * (lift - 1.0) * smoothstep(0.08, 0.24, top);
	COLOR.rgb *= (top + room * (1.0 - exp(-more / room))) / max(top, 0.001);
}

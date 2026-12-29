// Sea water and foam shared by the tsunami's face, its back and the flood it leaves: one natural palette, and foam
// drawn as piled billows lit from the upper left (billow.gdshaderinc). Include after common and billow. All positions are whole art pixels.

const vec3 SEA_BLACK = vec3(0.030, 0.082, 0.137);
const vec3 SEA_DEEP = vec3(0.045, 0.142, 0.225);
const vec3 SEA_DARK = vec3(0.066, 0.214, 0.313);
const vec3 SEA_MID = vec3(0.098, 0.304, 0.408);
const vec3 SEA_BODY = vec3(0.150, 0.408, 0.502);
const vec3 SEA_GLASS = vec3(0.247, 0.541, 0.604);
const vec3 SEA_LIT = vec3(0.420, 0.702, 0.722);
const vec3 SEA_SHEEN = vec3(0.659, 0.859, 0.847);
const vec3 FOAM_DEEP = vec3(0.392, 0.557, 0.643);
const vec3 FOAM_SHADE = vec3(0.580, 0.729, 0.784);
const vec3 FOAM_MID = vec3(0.773, 0.878, 0.894);
const vec3 FOAM_LIT = vec3(0.933, 0.976, 0.965);

// Water from the darkest trough to the thin, lit lip: 0..1 in eight tones, `p` = the art pixel (for the dither).
vec3 sea_tone(float v, vec2 p) {
	int i = int(clamp(floor(v * 8.0 + (bayer4(p) - 0.5) * 0.55), 0.0, 7.0));
	if (i == 0) return SEA_BLACK;
	if (i == 1) return SEA_DEEP;
	if (i == 2) return SEA_DARK;
	if (i == 3) return SEA_MID;
	if (i == 4) return SEA_BODY;
	if (i == 5) return SEA_GLASS;
	if (i == 6) return SEA_LIT;
	return SEA_SHEEN;
}

vec3 foam_tone(float v) {
	if (v < 0.24) return FOAM_DEEP;
	if (v < 0.44) return FOAM_SHADE;
	if (v < 0.66) return FOAM_MID;
	return FOAM_LIT;
}

// Foam left on moving water as a torn lace: 1 on a thread, 0 between. `q` in cells, `t` slowly turns the cells.
float foam_lace(vec2 q, float t, float wide) {
	vec2 w = q + (vec2(vnoise(q * 1.7), vnoise(q * 1.7 + 5.2)) - 0.5) * 0.9;
	float torn = smoothstep(0.34, 0.62, vnoise(q * 0.9 + 3.0));
	return step(cell_edge(w, t), wide * torn);
}

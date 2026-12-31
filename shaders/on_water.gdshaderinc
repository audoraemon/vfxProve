// Where the town's river lies, for what is laid on the ground plane: there is no stone there to cut or to plough. Set by DecreeParts.mark_water().
const int WATERS = 6;
uniform int waters = 0;
uniform vec4 water[WATERS];  // ground rects: left, top, right, bottom

bool on_water(vec2 px) {
	if (waters == 0) return false;
	vec2 g = vec2(px.x / 32.0 + px.y / 16.0, px.y / 16.0 - px.x / 32.0) * 0.5;
	for (int i = 0; i < waters; i++) {
		if (g.x > water[i].x && g.y > water[i].y && g.x < water[i].z && g.y < water[i].w) return true;
	}
	return false;
}

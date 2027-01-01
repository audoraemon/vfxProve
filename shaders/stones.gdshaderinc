// Where the town's paving lies round a ground look, told by VeilCastLooks.tell_ground(): joints and broken slabs belong to stones, never to the
// river or the meadow. Rectangles in the same ground units as the point asked for: x0, y0, x1, y1.
uniform vec4 paving = vec4(-99999.0, -99999.0, 99999.0, 99999.0);
uniform vec4 water[4];
uniform int waters = 0;

bool in_rect(vec2 g, vec4 r) {
	return g.x >= r.x && g.y >= r.y && g.x < r.z && g.y < r.w;
}

bool on_water(vec2 g) {
	bool wet = false;
	for (int i = 0; i < waters; i++) wet = wet || in_rect(g, water[i]);
	return wet;
}

bool on_stones(vec2 g) {
	return in_rect(g, paving) && !on_water(g);
}

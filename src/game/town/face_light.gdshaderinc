// Where a texel of a building lies in space, from its face map's kind of surface (TownRelief, tools/dev/face_maps.py).

// Screen pixels to one ground unit of height.
const float TALL = 38.0;

// `d`: px from the front corner on screen (y down); `kind`: the face map's alpha, 0 to 255; `left`: it is on the left wall; `front`: the
// front corner on the ground, `foot` the footprint; `strip`: a stretch of a long wall; `top_px`: a flat top's height (px), 0 none.
vec3 face_point(vec2 d, float kind, bool left, vec2 front, vec2 foot, bool strip, float top_px) {
	if (top_px > 0.0 && kind > 195.0 && kind < 215.0) {
		vec2 q = vec2(d.x / 32.0, (d.y + top_px) / 16.0);
		return vec3(front + vec2(q.y + q.x, q.y - q.x) * 0.5, top_px / TALL);
	}
	if (kind > 215.0) {
		// A wall: along its foot by x, up it by y.
		float line = strip ? d.x * 0.5 : -abs(d.x) * 0.5;
		float up = max((line - d.y) / TALL, 0.0);
		return left ? vec3(front.x + d.x / 32.0, front.y, up) : vec3(front.x, front.y - d.x / 32.0, up);
	}
	// A roof, a top or a crown: over the middle of the footprint, as high as it is drawn.
	vec2 mid = front - foot * 0.5;
	float half_wide = 16.0 * (foot.x + foot.y);
	float side = clamp(d.x - (foot.y - foot.x) * 16.0, -half_wide, half_wide) / 64.0;
	return vec3(mid + vec2(side, -side), max((-(foot.x + foot.y) * 8.0 - d.y) / TALL, 0.0));
}

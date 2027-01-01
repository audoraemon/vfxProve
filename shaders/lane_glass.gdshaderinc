// A long pane of glass lying on the ground (Mirrorfold Passage): which art pixels it covers, and the ring a crossing sends through it. The pane itself
// (mirror_fold.gdshader) and all that stands upside down in it (mirror_image.gdshader) ask here. Include after common.gdshaderinc.

// The lane, ground units: the middle of its near end, the way it runs, its length and half its width.
uniform vec2 lane_at = vec2(0.0);
uniform vec2 lane_dir = vec2(1.0, 0.0);
uniform float lane_long = 4.0;
uniform float lane_half = 0.6;
// 0..1: how much of it has been laid: it runs out from its near end; and lifted off again the same way.
uniform float laid = 1.0;
uniform float lifted = 0.0;
// The last crossing: where (world px) and its ring's age, 0..1 (1: none).
uniform vec2 pulse_at = vec2(0.0);
uniform float pulse = 1.0;

vec2 ground_of(vec2 w) {
	return vec2(w.x / 64.0 + w.y / 32.0, w.y / 32.0 - w.x / 64.0);
}

// x along the lane, y across it, ground units, for the art pixel at world px `w`.
vec2 on_lane(vec2 w) {
	vec2 rel = ground_of(w) - lane_at;
	return vec2(dot(rel, lane_dir), dot(rel, vec2(-lane_dir.y, lane_dir.x)));
}

// Whether glass lies at world px `w`: laid from its near end with a torn lip, lifted the same way.
bool glass(vec2 w) {
	vec2 p = on_lane(w);
	float rag = 0.0;
	if (lifted + 1.0 - laid > 0.001) rag = 0.22 * (vnoise(vec2(p.y * 5.0, 1.0)) - 0.5);
	return abs(p.y) <= lane_half && p.x >= lifted * (lane_long + 0.3) - 0.15 * step(lifted, 0.0) + rag * step(0.001, lifted) - (lifted > 0.0 ? 0.0 : -0.15)
		&& p.x <= min(lane_long, laid * (lane_long + 0.3) + rag);
}

// px the image at `w` is pushed by the crossing's ring, and (z) how high the ring stands there.
vec3 ring_at(vec2 w) {
	if (pulse >= 1.0) return vec3(0.0);
	vec2 d = (w - pulse_at) * vec2(1.0, 2.0);
	float r = length(d);
	float h = 0.0;
	for (int i = 0; i < 2; i++) {
		float front = pulse * 74.0 - float(i) * 13.0;
		if (front > 0.0) h += exp(-pow((r - front) / 4.0, 2.0)) * (i == 0 ? 1.0 : 0.6);
	}
	h *= 1.0 - pulse;
	return vec3(r > 0.5 ? round(d / r * h * 5.0) : vec2(0.0), h);
}

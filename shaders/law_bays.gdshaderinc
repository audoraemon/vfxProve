// The bays of the Closing Cage's wall: how many stand in a ring that is `round_px` px across the half, and where their pillars are. As the ring
// closes, each second pillar slides to its neighbour and is one with it, and half as many go on: the wall never becomes solid and nothing jumps.
// Shared by the wall (law_arcade), its light on the ground (law_hem) and what its feet plough (furrows). LawArcade.bays_at() counts the same.
const float BAYS = 48.0;
const float BAY_LEAST = 44.0;
const float BAY_FOLD = 13.0;

// x: how many, y: how far each second pillar has slid (0 to 1).
vec2 bays_at(float round_px) {
	float n = BAYS;
	for (int k = 0; k < 3; k++) {
		if (TAU * round_px / n < BAY_LEAST) n *= 0.5;
	}
	return vec2(n, n > 6.0 ? clamp((BAY_LEAST + BAY_FOLD - TAU * round_px / n) / BAY_FOLD, 0.0, 1.0) : 0.0);
}

// The bay that angle `a` lies in: x, y its two pillars' angles, z the number of the first (counted from the near side, 0 to n - 1).
vec3 bay_of(float a, vec2 bays) {
	float two = 2.0 * TAU / bays.x;
	float ph = (a - PI * 0.5) / two;
	float k = floor(ph);
	float mid = (1.0 + bays.y) * 0.5;
	bool second = ph - k >= mid;
	float a0 = PI * 0.5 + (k + (second ? mid : 0.0)) * two;
	float a1 = PI * 0.5 + (k + (second ? 1.0 : mid)) * two;
	return vec3(a0, a1, mod(2.0 * k + (second ? 1.0 : 0.0), bays.x));
}

// How great pillar `g` is, 0 to 1: each fourth one, and all six at the end.
float greatness(float g, vec2 bays) {
	if (bays.x < 7.0) return 1.0;
	if (bays.x < 13.0) return mod(g, 4.0) < 0.5 ? 1.0 : (mod(g, 2.0) < 0.5 ? bays.y : 0.0);
	return mod(g, 8.0) < 0.5 ? 1.0 : (mod(g, 4.0) < 0.5 ? 1.0 - bays.y : 0.0);
}

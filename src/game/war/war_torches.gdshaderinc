// What a slot of WarTorches is, for its two shaders (the flames and their light). Transform: where the man's feet are, off his block's anchor. COLOR: how long it burns (0: until
// it is taken), the hand off the feet (x, y), how far he has faded in. INSTANCE_CUSTOM: the anchor, chance (+1: he walks, +2: he stands aloft), the row (WarTorches.Row; -1: nobody),
// when it was lit.
uniform vec2 anchors[128];
uniform float clock = 0.0;
// Dark powers: ground point, radius, how much they take (-1: all of it, up to the edge). And whether everywhere is dark.
uniform vec4 dark[16];
uniform int darks = 0;
uniform bool all_out = false;
// What may stand before a flame: left, top, right, lower edge; and the height of its foot at either side. The town's wall: its ground x and its height.
uniform vec4 box[12];
uniform vec2 foot_line[12];
uniform int boxes = 0;
uniform vec2 wall = vec2(1000.0, 0.0);

const float ROUND = 64.0;
const float SMOKE = 3.0;
const float OUT_BELOW = 0.35;

float age_of(float born) {
	float age = clock - born;
	return age < -ROUND * 0.5 ? age + ROUND : age;
}

// How much of its light a fire at the screen point `s` (on the ground) keeps.
float kept(vec2 s) {
	vec2 g = vec2(s.x / 32.0 + s.y / 16.0, s.y / 16.0 - s.x / 32.0) * 0.5;
	float k = all_out ? 0.0 : 1.0;
	for (int i = 0; i < darks; i++) {
		float d = distance(g, dark[i].xy);
		k *= d < dark[i].z ? (dark[i].w < 0.0 ? 0.0 : 1.0 - dark[i].w * (1.0 - d / dark[i].z)) : 1.0;
	}
	return k;
}

// Whether something stands between the eye and the flame `at` of one whose feet are at `s`.
bool behind(vec2 s, vec2 at) {
	for (int i = 0; i < boxes; i++) {
		if (at.x > box[i].x && at.x < box[i].z && at.y > box[i].y && at.y < box[i].w) {
			if (s.y < mix(foot_line[i].x, foot_line[i].y, (s.x - box[i].x) / (box[i].z - box[i].x)) - 1.0) {
				return true;
			}
		}
	}
	// (the wall runs along the ground's y: at the flame's column its foot is this high on the screen)
	float along = wall.x - at.x / 32.0;
	return s.x / 32.0 + s.y / 16.0 < wall.x * 2.0 && abs(along) < 25.0 && at.y > (wall.x + along) * 16.0 - wall.y;
}

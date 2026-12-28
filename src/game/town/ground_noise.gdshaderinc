// What both passes of the rich ground share (GroundSkin): the way between pixels and ground units, its noise, and the roads.

// The texture's size, and the screen point of its first pixel (whole pixels).
uniform vec2 size;
// The pixel's place in the texture (a pass paints it a strip at a time).
varying vec2 spot;
uniform vec2 origin;
// The roads: one column each piece. Row 0: from, to (ground units); row 1: half its width, its kind, how far along the road it starts.
// Kinds: 0 trail, 1 road, 2 gravel path, 3 a cart's track over paving (these come after the first way_count), 4 a foot path from a door.
uniform sampler2D ways : filter_nearest, repeat_disable;
uniform int way_count = 0;
// Where the woods grow (1), over forest_rect (x, y, width, depth).
uniform sampler2D forest_map : filter_linear, repeat_disable;
uniform vec4 forest_rect;

const int ID_MEADOW = 0;
const int ID_COBBLE = 2;
const int ID_FLAG = 3;
const int ID_BLOCK = 4;
const int ID_YARD = 5;
const int ID_FIELD = 6;
const int ID_SAND = 7;
const int ID_LAWN = 8;
const int ID_MUD = 9;
const int ID_STREET = 10;

const int KIND_EARTH = 0;
const int KIND_ROAD = 1;
const int KIND_TILTH = 2;
const int KIND_SAND = 3;
const int KIND_MUD = 4;
const int KIND_WOODS = 5;

vec2 to_ground(vec2 s) {
	return vec2(s.x / 32.0 + s.y / 16.0, s.y / 16.0 - s.x / 32.0) * 0.5;
}

vec2 to_screen(vec2 g) {
	return vec2((g.x - g.y) * 32.0, (g.x + g.y) * 16.0);
}

uint mix_bits(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return x;
}

uint hash(ivec2 p, uint salt) {
	return mix_bits(uint(p.x) * 73856093u ^ mix_bits(uint(p.y) * 19349663u + salt * 83492791u));
}

// One share of a hash: 0 to 1, from its bits `at` on.
float part(uint h, uint at) {
	return float((h >> at) & 255u) / 255.0;
}

float value_noise(vec2 p, uint salt) {
	vec2 c = floor(p);
	vec2 f = p - c;
	f = f * f * (3.0 - 2.0 * f);
	ivec2 i = ivec2(c);
	return mix(mix(part(hash(i, salt), 0u), part(hash(i + ivec2(1, 0), salt), 0u), f.x),
		mix(part(hash(i + ivec2(0, 1), salt), 0u), part(hash(i + ivec2(1, 1), salt), 0u), f.x), f.y);
}

float fbm(vec2 p, uint salt) {
	return value_noise(p, salt) * 0.62 + value_noise(p * 2.3 + 7.1, salt + 50u) * 0.27 + value_noise(p * 5.1 + 3.7, salt + 90u) * 0.11;
}

struct Way {
	int kind;
	int seg;
	float dist;
	float width;
	float along;
	float side;
};

// How deep in the woods `g` lies: 0 open, 1 under the trees, rising over about a unit and a half.
float woods_at(vec2 g) {
	float sum = texture(forest_map, (g - forest_rect.xy) / forest_rect.zw).r;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7853982;
		sum += texture(forest_map, (g + vec2(cos(a), sin(a)) * (i % 2 == 0 ? 0.45 : 0.8) - forest_rect.xy) / forest_rect.zw).r;
	}
	return sum / 9.0;
}

// The road that reaches furthest over `g` (kind -1: none). Cart tracks (kind 3) are asked for on their own.
Way nearest_way(vec2 g) {
	Way best = Way(-1, 0, 1e6, 0.0, 0.0, 0.0);
	float least = 1e6;
	for (int i = 0; i < way_count; i++) {
		vec4 ab = texelFetch(ways, ivec2(i, 0), 0);
		vec4 is = texelFetch(ways, ivec2(i, 1), 0);
		vec2 d = ab.zw - ab.xy;
		float t = clamp(dot(g - ab.xy, d) / max(dot(d, d), 1e-5), 0.0, 1.0);
		vec2 off = g - ab.xy - d * t;
		float dist = length(off);
		if (dist - is.x < least) {
			least = dist - is.x;
			float len = length(d);
			best = Way(int(is.y), i, dist, is.x, is.z + t * len, (d.x * off.y - d.y * off.x) / max(len, 1e-5));
		}
	}
	return best;
}

// The pieces of a blow (WarSparks): each is born once and moves by the clock alone. INSTANCE_CUSTOM: when it was born (it may lie ahead), how long it lives, its share of
// chance, and its kind (WarSparks.Kind), with a half more when the blow goes to the left.
shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;

const float ROUND = 64.0;
const float CELL = 40.0;
const float CELLS = 7.0;
const float GRAVITY = 300.0;

varying flat int kind;
varying flat vec4 tint;

float chance(float seed, float salt) {
	return fract(sin(seed * 91.7 + salt * 12.9898) * 43758.5453);
}

void vertex() {
	float age = clock - INSTANCE_CUSTOM.x;
	age += age < -ROUND * 0.5 ? ROUND : 0.0;
	float k = age / INSTANCE_CUSTOM.y;
	kind = int(INSTANCE_CUSTOM.w);
	float left = fract(INSTANCE_CUSTOM.w) > 0.25 ? -1.0 : 1.0;
	float seed = INSTANCE_CUSTOM.z;
	vec2 corner = VERTEX;  // -0.5 to 0.5
	vec2 at = vec2(0.0);
	float wide = 0.0;
	if (k >= 0.0 && k < 1.0) {
		if (kind <= 2) {
			float first = kind == 0 ? 0.0 : (kind == 1 ? 3.0 : 5.0);
			float many = kind == 0 ? 3.0 : 2.0;
			wide = CELL;
			UV = vec2((first + floor(k * many) + 0.5 + corner.x * left) / CELLS, corner.y + 0.5);
		} else {
			float way = chance(seed, 2.0) * 6.2832;
			float fast = kind == 3 ? mix(20.0, 58.0, chance(seed, 3.0)) : mix(7.0, 26.0, chance(seed, 3.0));
			float up = kind == 3 ? mix(18.0, 62.0, chance(seed, 1.0)) : mix(20.0, 52.0, chance(seed, 1.0));
			at = vec2(cos(way) * fast * age + left * 6.0 * age, -up * age + 0.5 * GRAVITY * age * age);
			at.y = min(at.y, 9.0);  // (on the ground)
			wide = kind == 4 && chance(seed, 4.0) > 0.6 ? 2.0 : 1.0;
			COLOR.a *= k > 0.7 ? (1.0 - k) / 0.3 : 1.0;
		}
	}
	tint = COLOR;
	VERTEX = corner * wide + floor(at + 0.5) + (kind > 2 && wide < 2.0 ? vec2(0.5) : vec2(0.0));
}

void fragment() {
	COLOR = kind <= 2 ? texture(TEXTURE, UV) * tint : tint;
}

// The War Field's dust, clods and splashes (WarDust): each is born once and moves by the clock alone. INSTANCE_CUSTOM: when it was born, how long it
// lives, its share of chance, and its kind (WarDust.Kind) with its size in px behind it as a share of WIDEST.
shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
// The puffs on the sheet (PuffArt): for each radius its first cell (x, y), the cell's side and the radius.
uniform vec4 cells[22];

const float ROUND = 64.0;
const float WIDEST = 64.0;
const float WIND = 7.0;
// The sheet's puffs are grey: dust is lighter than the ground it comes off.
const float GAIN = 1.28;

varying flat int kind;
varying flat float k;
varying vec2 px;
varying flat float wide;
varying flat vec4 tint;

float chance(float seed, float salt) {
	return fract(sin(seed * 91.7 + salt * 12.9898) * 43758.5453);
}

void vertex() {
	float age = clock - INSTANCE_CUSTOM.x;
	age += age < -ROUND * 0.5 ? ROUND : 0.0;
	k = age / INSTANCE_CUSTOM.y;
	kind = int(INSTANCE_CUSTOM.w);
	float size = floor(fract(INSTANCE_CUSTOM.w) * WIDEST + 0.5);
	float seed = INSTANCE_CUSTOM.z;
	vec2 corner = VERTEX;  // -0.5 to 0.5
	vec2 at = vec2(0.0);
	wide = 0.0;
	if (k >= 0.0 && k < 1.0) {
		if (kind == 0) {
			float r = size * (1.0 + 1.1 * sqrt(k));
			int best = 0;
			for (int i = 1; i < 22; i++) {
				best = abs(cells[i].w - r) < abs(cells[best].w - r) ? i : best;
			}
			float up = (3.0 + size * 1.1) * (1.0 - (1.0 - k) * (1.0 - k));
			at = vec2(WIND * age * clamp(up / 10.0, 0.0, 1.0), -up);
			wide = cells[best].z;
			int stage = k < 0.42 ? 0 : (k < 0.66 ? 1 : (k < 0.85 ? 2 : 3));
			float n = float(int(seed * 3.99) * 4 + stage);
			UV = (vec2(cells[best].x + n * (wide + 1.0), cells[best].y) + (corner + 0.5) * wide) * TEXTURE_PIXEL_SIZE;
			COLOR.rgb *= GAIN;
			COLOR.a *= min(k * 9.0, 1.0) * pow(1.0 - k, 0.9);
		} else if (kind == 3) {
			wide = floor(mix(3.0, size, sqrt(k))) * 2.0 + 1.0;
			COLOR.a *= 1.0 - k;
		} else {
			// Thrown up, and where it falls it lies.
			float up = mix(34.0, 78.0, chance(seed, 1.0)) * (kind == 1 ? 1.0 : 0.8);
			float over = (chance(seed, 2.0) - 0.5) * 56.0;
			float down = 2.0 * up / 260.0;
			float t = min(age, down);
			at = vec2(over * t, -(up * t - 130.0 * t * t));
			wide = age > down && kind == 2 ? 0.0 : size;
			COLOR.a *= k > 0.7 ? (1.0 - k) / 0.3 : 1.0;
		}
	}
	tint = COLOR;
	px = (corner + 0.5) * wide;
	VERTEX = corner * wide + floor(at + 0.5);
}

void fragment() {
	if (kind == 0) {
		COLOR = texture(TEXTURE, UV) * tint;
	} else if (kind == 3) {
		vec2 p = (floor(px) + 0.5 - wide * 0.5) * vec2(1.0, 2.0);
		float d = length(p) - wide * 0.5 + 1.0;
		COLOR = vec4(tint.rgb, abs(d) < 0.95 ? tint.a : 0.0);
	} else {
		COLOR = vec4(tint.rgb * (px.y < 1.0 ? 1.22 : 0.92), tint.a);
	}
}

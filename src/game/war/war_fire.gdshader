// The War Field's fire (WarFire): every slot is written once and moves by the clock alone. INSTANCE_CUSTOM: its kind (WarFire.Kind), its seed, its number (a flame's:
// the row of its size), and whether it burns.
shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform float night = 0.0;
// For each size of flame: where its rows begin on the sheet, and its cell.
uniform vec3 rows[4];

const float RATE = 15.0;
const float PICTURES = 16.0;
const float SEEDS = 4.0;
const float PUFFS = 13.0;
const float RISE = 150.0;
const float LEAN = 46.0;

varying flat int kind;
varying flat float wide;
varying flat vec4 tint;
varying vec2 px;

void vertex() {
	vec2 corner = VERTEX;  // -0.5 to 0.5
	kind = int(INSTANCE_CUSTOM.x + 0.5);
	float seed = INSTANCE_CUSTOM.y;
	float i = INSTANCE_CUSTOM.z;
	tint = vec4(1.0);
	wide = 0.0;
	if (INSTANCE_CUSTOM.w < 0.5) {
		VERTEX = vec2(0.0);
	} else if (kind == 1) {
		vec3 row = rows[int(i + 0.5)];
		float picture = mod(floor(clock * RATE) + seed * 5.0, PICTURES);
		float line = mod(seed, SEEDS);
		UV = (vec2(picture * row.y, row.x + line * row.z) + (corner + 0.5) * row.yz) * TEXTURE_PIXEL_SIZE;
		VERTEX = vec2(corner.x * row.y, (corner.y - 0.5) * row.z);
	} else if (kind == 0) {
		float ph = fract(clock * 0.085 + i / PUFFS + seed * 0.013);
		vec2 at = vec2(LEAN * ph * ph + sin(ph * 7.0 + i * 1.7) * 3.0, -ph * RISE);
		wide = floor(6.5 + ph * 20.0);
		tint.a = sin(ph * 3.14159265) * mix(0.62, 0.5, night);
		px = (corner + 0.5) * wide;
		VERTEX = floor(at + 0.5) - floor(vec2(wide * 0.5)) + px;
	} else {
		float ph = fract(clock * (0.3 + mod(i, 3.0) * 0.07) + i * 0.37 + seed * 0.017);
		vec2 at = vec2(sin(ph * 8.0 + i * 2.3) * 9.0 + ph * 26.0, -4.0 - ph * 78.0);
		tint = vec4(1.0, 0.62 + 0.3 * (1.0 - ph), 0.2, (1.0 - ph) * mix(0.6, 1.0, night));
		VERTEX = floor(at + 0.5) + (corner + 0.5) * (ph < 0.45 ? 2.0 : 1.0);
	}
}

// `over` laid on `under`, both with their own alpha.
vec4 lay(vec4 under, vec4 over) {
	float a = over.a + under.a * (1.0 - over.a);
	return vec4(a > 0.0 ? (over.rgb * over.a + under.rgb * under.a * (1.0 - over.a)) / a : vec3(0.0), a);
}

void fragment() {
	if (kind == 1) {
		COLOR = texture(TEXTURE, UV);
	} else if (kind == 0) {
		// A puff is a cross of two boxes, and a lighter one in its upper middle.
		vec2 p = floor(px);
		float q = floor(wide / 4.0);
		float h = floor(wide / 2.0);
		float t = floor(wide / 3.0);
		vec2 in_half = step(vec2(q), p) * (1.0 - step(vec2(q + h), p));
		vec4 dark = vec4(mix(vec3(0.27, 0.25, 0.26), vec3(0.10, 0.10, 0.14), night), tint.a);
		vec4 pale = vec4(mix(vec3(0.42, 0.40, 0.40), vec3(0.20, 0.19, 0.22), night), tint.a * 0.6);
		vec4 c = vec4(dark.rgb, dark.a * in_half.y);
		c = lay(c, vec4(dark.rgb, dark.a * in_half.x));
		COLOR = lay(c, vec4(pale.rgb, pale.a * in_half.x * in_half.y * (1.0 - step(q + t, p.y))));
	} else {
		COLOR = tint;
	}
}

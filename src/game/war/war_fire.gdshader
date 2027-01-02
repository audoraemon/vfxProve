// The War Field's fire (WarFire): every slot is written once and moves by the clock alone. INSTANCE_CUSTOM: its kind (WarFire.Kind), its seed, its number (a flame's:
// the row of its size), and whether it burns.
shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform float night = 0.0;
// For each size of flame: where its rows begin on the sheet, and its cell.
uniform vec3 rows[4];
// The sheet of puffs (PuffArt) and, for each radius, its first cell (x, y), the cell's side and the radius.
uniform sampler2D puffs : filter_nearest;
uniform vec4 cells[22];

const float RATE = 15.0;
const float PICTURES = 16.0;
const float SEEDS = 4.0;
const float PUFFS = 13.0;
const float RISE = 150.0;
const float LEAN = 46.0;

varying flat int kind;
varying flat vec4 tint;

void vertex() {
	vec2 corner = VERTEX;  // -0.5 to 0.5
	kind = int(INSTANCE_CUSTOM.x + 0.5);
	float seed = INSTANCE_CUSTOM.y;
	float i = INSTANCE_CUSTOM.z;
	tint = vec4(1.0);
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
		float r = floor(6.5 + ph * 20.0) * 0.5;
		int best = 0;
		for (int c = 1; c < 22; c++) {
			best = abs(cells[c].w - r) < abs(cells[best].w - r) ? c : best;
		}
		float side = cells[best].z;
		float k = ph * 0.9;
		float n = floor(fract((i * 7.0 + seed) * 0.618034) * 3.99) * 4.0 + (k < 0.42 ? 0.0 : (k < 0.66 ? 1.0 : (k < 0.85 ? 2.0 : 3.0)));
		UV = (vec2(cells[best].x + n * (side + 1.0), cells[best].y) + (corner + 0.5) * side) / vec2(textureSize(puffs, 0));
		tint = vec4(mix(vec3(0.40, 0.375, 0.38), vec3(0.17, 0.165, 0.21), night) * 1.25, sin(ph * 3.14159265) * mix(0.62, 0.5, night));
		VERTEX = floor(at + 0.5) - floor(vec2(side * 0.5)) + (corner + 0.5) * side;
	} else {
		float ph = fract(clock * (0.3 + mod(i, 3.0) * 0.07) + i * 0.37 + seed * 0.017);
		vec2 at = vec2(sin(ph * 8.0 + i * 2.3) * 9.0 + ph * 26.0, -4.0 - ph * 78.0);
		tint = vec4(1.0, 0.62 + 0.3 * (1.0 - ph), 0.2, (1.0 - ph) * mix(0.6, 1.0, night));
		VERTEX = floor(at + 0.5) + (corner + 0.5) * (ph < 0.45 ? 2.0 : 1.0);
	}
}

void fragment() {
	if (kind == 1) {
		COLOR = texture(TEXTURE, UV);
	} else if (kind == 0) {
		vec4 c = texture(puffs, UV);
		COLOR = vec4(c.rgb * tint.rgb, c.a * tint.a);
	} else {
		COLOR = tint;
	}
}

// The light of arrows that burn, on the ground under them (WarVolley): drawn into the towns' light map. The slots are war_volley.gdshader's.
shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float clock = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.22, 1.0);

const float ROUND = 64.0;
const float REACH = 42.0;
const float STRONG = 0.34;

varying vec2 d;
varying flat float strong;

void vertex() {
	float age = clock - INSTANCE_CUSTOM.x;
	age += age < -ROUND * 0.5 ? ROUND : 0.0;
	float k = age / INSTANCE_CUSTOM.y;
	vec2 corner = VERTEX;
	VERTEX = vec2(0.0);
	strong = 0.0;
	if (INSTANCE_CUSTOM.w > 1.5 && k >= 0.0 && k < 1.0) {
		float up = mix(COLOR.z, COLOR.w, k) + 4.0 * INSTANCE_CUSTOM.z * k * (1.0 - k);
		// Under it on the ground, the weaker the higher it flies.
		vec2 at = vec2(0.0, COLOR.z) + (COLOR.xy + vec2(0.0, COLOR.w - COLOR.z)) * k;
		strong = STRONG / (1.0 + up * 0.012);
		d = corner * 2.0;
		VERTEX = at + d * vec2(REACH, REACH * 0.5);
	}
}

void fragment() {
	float near = max(1.0 - dot(d, d), 0.0);
	COLOR = vec4(tint.rgb * near * near * strong, 1.0);
}

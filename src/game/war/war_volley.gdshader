// Arrows in the air (WarVolley). INSTANCE_CUSTOM: when it was loosed, how long it flies, how high its arc is, what it is (1: a bolt, 2: an arrow that burns). COLOR: its whole way in screen pixels,
// and how high over the ground its two ends are. The same instances drawn with `shadow` on are the shadows under them.
shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform bool shadow = false;
uniform vec4 shade = vec4(0.0, 0.0, 0.0, 0.3);

const float ROUND = 64.0;
const float CELL = 16.0;
const float WAYS = 32.0;

void vertex() {
	float age = clock - INSTANCE_CUSTOM.x;
	age += age < -ROUND * 0.5 ? ROUND : 0.0;
	float k = age / INSTANCE_CUSTOM.y;
	vec2 corner = VERTEX;
	vec2 at = vec2(0.0);
	float wide = 0.0;
	if (k >= 0.0 && k < 1.0) {
		vec2 way = COLOR.xy;
		vec2 along;
		if (shadow) {
			vec2 ground = way + vec2(0.0, COLOR.w - COLOR.z);
			at = vec2(0.0, COLOR.z) + ground * k;
			along = ground;
		} else {
			at = way * k - vec2(0.0, 4.0 * INSTANCE_CUSTOM.z * k * (1.0 - k));
			along = way - vec2(0.0, 4.0 * INSTANCE_CUSTOM.z * (1.0 - 2.0 * k));
		}
		float turn = mod(round(atan(along.y, along.x) / 6.28318530718 * WAYS), WAYS);
		wide = CELL;
		UV = vec2((turn + corner.x + 0.5) / WAYS, ((INSTANCE_CUSTOM.w == 1.0 ? 1.0 : 0.0) + corner.y + 0.5) * 0.5);
	}
	COLOR = vec4(1.0);
	VERTEX = corner * wide + floor(at + 0.5);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = shadow ? vec4(shade.rgb, shade.a * step(0.5, c.a)) : c;
}

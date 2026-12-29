// The War Field's ground, first pass (WarGround): the zone map (a texel a quarter unit) drawn in screen pixels, its borders ragged.
//   red    the ground's Id over 16, as the towns' ground_skin.gdshader reads it
//   green  how worn the grass is (0 to 1), round the road
//   blue   the War Field's own terrain (WarFieldTerrain.T_*) over 32
shader_type canvas_item;
render_mode blend_disabled, unshaded;

#include "res://src/game/town/ground_noise.gdshaderinc"

uniform sampler2D zones : filter_nearest, repeat_disable;
uniform sampler2D zones_soft : filter_linear, repeat_disable;
// x, y, width, depth (ground units).
uniform vec4 area;

bool town(int t) {
	return t == 14 || t >= 20 && t <= 22;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 s = floor(spot) + origin + 0.5;
	vec2 g = to_ground(s);
	vec2 bend = vec2(fbm(g * 1.7, 131u), fbm(g * 1.7, 132u)) - 0.5;
	bend += (vec2(value_noise(s / 3.0, 133u), value_noise(s / 3.0, 134u)) - 0.5) * 0.22;
	vec2 at = (g + bend * 0.62 - area.xy) / area.zw;
	int t = 3;
	float worn = 0.0;
	if (at.x > 0.0 && at.y > 0.0 && at.x < 1.0 && at.y < 1.0) {
		t = int(round(texture(zones, at).r * 255.0));
		worn = texture(zones_soft, (g - area.xy) / area.zw).g;
	}
	int here = int(round(texture(zones, (g - area.xy) / area.zw).r * 255.0));
	if (town(here) || town(t)) {
		// Masons laid the town's edges: they hardly wander.
		t = int(round(texture(zones, (g + bend * 0.07 - area.xy) / area.zw).r * 255.0));
	}
	int id = ID_MEADOW;
	if (t == 14) {
		id = ID_COBBLE;
	} else if (t == 20) {
		id = ID_FLAG;
	} else if (t == 21) {
		id = ID_YARD;
	} else if (t == 22) {
		id = ID_LAWN;
	} else if (t >= 9 && t <= 12) {
		id = ID_FIELD;
	} else if (t == 13) {
		id = ID_YARD;
	}
	COLOR = vec4(float(id) / 16.0, worn, float(t) / 32.0, 1.0);
}

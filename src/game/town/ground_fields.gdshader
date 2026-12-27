// The rich ground's first pass (GroundSkin): from the material map (one flat colour per kind of ground) to the two things the second
// pass asks about at any pixel: how grassy it is there, and which soil lies under it. Painted once per town.
//   red    how grassy: over 0.5 grass grows, under it the soil is bare; the way to the edge is smooth, so an edge has a near and a far
//   green  which soil (KIND_*, over 16)
//   blue   how close a building's foot is (0 far, 0.8 at the wall)
shader_type canvas_item;
render_mode blend_disabled, unshaded;

#include "res://src/game/town/ground_noise.gdshaderinc"

uniform sampler2D ids : filter_nearest, repeat_disable;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = floor(spot);
	vec2 s = px + origin + 0.5;
	vec2 g = to_ground(s);
	vec2 bend = vec2(value_noise(s / 7.0, 3u), value_noise(s / 7.0, 4u)) * 8.0 - 4.0;
	vec4 here = texture(ids, (px + bend + 0.5) / size);
	vec4 raw = texture(ids, (px + 0.5) / size);
	int id = int(round(here.r * 16.0));
	int kind = KIND_EARTH;
	float grass = 1.0;
	float v = fbm(g / 1.1, 11u);
	float fine = value_noise(s / 5.0, 12u) - 0.5;
	if (id == ID_MEADOW) {
		// Bare spots in the meadow, few and small.
		grass = (0.85 - fbm(g / 1.6, 14u) - fine * 0.16) * 5.0;
	} else if (id == ID_BLOCK) {
		grass = (v - 0.43) * 5.0;
	} else if (id == ID_LAWN) {
		grass = 1.0;
	} else if (id == ID_FIELD) {
		kind = KIND_TILTH;
		grass = (v - 0.66) * 5.0;
	} else if (id == ID_SAND) {
		kind = KIND_SAND;
		grass = (v - 0.80) * 5.0;
	} else if (id == ID_MUD) {
		kind = KIND_MUD;
		grass = (v - 0.50) * 4.0;
	} else {
		// A yard, and the soil that shows where a paving stone is gone.
		grass = (v - 0.68) * 5.0;
	}
	if (id == ID_MEADOW || id == ID_LAWN || id == ID_BLOCK) {
		if (id == ID_MEADOW && woods_at(g) + (fbm(g / 1.3, 18u) - 0.5) * 0.7 + fine * 0.16 > 0.5) {
			kind = KIND_WOODS;
			grass = min(grass, (0.62 - fbm(g / 0.8, 15u)) * 5.0);
		}
		// Roads, trails and paths: bare in the middle, ragged at the sides, grass between the wheel tracks here and there.
		Way w = nearest_way(g);
		if (w.kind >= 0 && !(id == ID_BLOCK && w.kind < 2)) {
			float wide = w.width * (1.0 + (value_noise(vec2(w.along / 0.7, float(w.seg)), 16u) - 0.5) * 0.45);
			float out_by = (w.dist - wide) / 0.32 + fine * 0.5;
			if (out_by < grass) {
				grass = out_by;
				kind = w.kind == 2 ? KIND_SAND : KIND_ROAD;
			}
			float ridge = w.kind == 0 ? 0.0 : 1.0;
			if (w.kind == 1 && abs(w.dist) < 0.09 + fine * 0.05) {
				grass = max(grass, (fbm(g / 0.7, 17u) - 0.52) * 6.0 * ridge);
			}
		}
	}
	COLOR = vec4(clamp(grass * 0.5 + 0.5, 0.0, 1.0), float(kind) / 16.0, raw.g, 1.0);
}

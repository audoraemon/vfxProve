// The War Field's ground, second pass (WarGround): how grassy each spot is and which soil lies there, for ground_skin.gdshader (the towns' own
// pass of this kind is ground_fields.gdshader; the meadow, the woods and the road follow its numbers).
//   red    how grassy: over 0.5 grass grows
//   green  which soil (KIND_*, over 16)
//   blue   how close the wall's foot is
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
	vec4 here = texture(ids, (px + 0.5) / size);
	int t = int(round(here.b * 32.0));
	float worn = here.g;
	int kind = KIND_EARTH;
	float grass = 1.0;
	float fine = value_noise(s / 5.0, 12u) - 0.5;
	if (t == 14 || t == 20) {
		grass = (fbm(g / 1.1, 11u) - 0.68) * 5.0;
	} else if (t >= 9 && t <= 12) {
		kind = KIND_TILTH;
		grass = (fbm(g / 1.1, 11u) - 0.74) * 5.0;
	} else {
		grass = (0.85 - fbm(g / 1.6, 14u) - fine * 0.16) * 5.0;
		if (t == 13 || t == 21) {
			// A camp's or a yard's trodden ground: grass is left in patches.
			grass = min(grass, (fbm(g / 1.5, 19u) - 0.60) * 4.0 + fine * 0.3);
		} else if (woods_at(g) + (fbm(g / 1.3, 18u) - 0.5) * 0.7 + fine * 0.16 > 0.5) {
			kind = KIND_WOODS;
			grass = min(grass, (0.62 - fbm(g / 0.8, 15u)) * 5.0);
		}
		if (worn > 0.02) {
			// Where armies walk the grass goes in patches, the more the nearer the road.
			float left = 0.74 - worn + (fbm(g / vec2(2.6, 1.7), 20u) - 0.5) * 1.15 + (fbm(g / 0.6, 21u) - 0.5) * 0.30 + fine * 0.10;
			grass = min(grass, left * 3.2);
		}
		Way w = nearest_way(g);
		if (w.kind >= 0) {
			float wide = w.width * (1.0 + (value_noise(vec2(w.along / 0.7, float(w.seg)), 16u) - 0.5) * 0.45);
			float out_by = (w.dist - wide) / 0.32 + fine * 0.5;
			if (w.dist < wide + 0.10 && kind != KIND_WOODS) {
				kind = w.kind == 2 ? KIND_SAND : KIND_ROAD;
			}
			if (out_by < grass) {
				grass = out_by;
				kind = w.kind == 2 ? KIND_SAND : KIND_ROAD;
			}
			if (w.kind == 1 && abs(w.dist) < 0.09 + fine * 0.05) {
				grass = max(grass, (fbm(g / 0.7, 17u) - 0.52) * 6.0);
			}
		}
	}
	float wall = 1.0 - smoothstep(0.0, 0.5, abs(g.x - 35.65) - 0.7);
	COLOR = vec4(clamp(grass * 0.5 + 0.5, 0.0, 1.0), float(kind) / 16.0, wall * 0.8, 1.0);
}

shader_type canvas_item;
render_mode unshaded;
// The War Field's ground, painted once into the floor's bake (Crusade War 3, spec 4.1): each pixel is mapped from the bake's screen position back to
// the ground (the inverse of Iso.BASIS), looks up the terrain in the CPU zone map (R = terrain id, G = wear, B = edge noise) and takes that terrain's
// picture from the swatch atlas at the screen position modulo the picture's size (the pictures repeat in screen space).

uniform sampler2D zone_map : filter_nearest, repeat_disable;
uniform sampler2D swatches : filter_nearest, repeat_disable, source_color;
// x, y, w, h in atlas pixels, by terrain id.
uniform vec4 swatch_rects[19];
// w = 1 for the crops, which take crop_night at night.
uniform vec4 swatch_crop[19];
uniform vec3 crop_night = vec3(0.92, 0.88, 0.96);
uniform vec2 area_origin;
uniform float cell = 0.25;
uniform vec2 area_cells;
uniform vec2 screen_origin;
uniform float night = 0.0;

varying vec2 vpos;

void vertex() {
	vpos = VERTEX;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

vec3 swatch(int id, vec2 s) {
	vec4 r = swatch_rects[id];
	ivec2 p = ivec2(mod(s, r.zw)) + ivec2(r.xy);
	vec3 c = texelFetch(swatches, p, 0).rgb;
	if (swatch_crop[id].w > 0.5) {
		c *= mix(vec3(1.0), crop_night, night);
	}
	return c;
}

int id_at(ivec2 ic) {
	ic = clamp(ic, ivec2(0), ivec2(area_cells) - ivec2(1));
	return int(texelFetch(zone_map, ic, 0).r * 255.0 + 0.5);
}

void fragment() {
	vec2 s = floor(vpos) + screen_origin;
	vec2 sc = s + 0.5;
	vec2 g = vec2((sc.x / 32.0 + sc.y / 16.0) * 0.5, (sc.y / 16.0 - sc.x / 32.0) * 0.5);
	vec2 cc = (g - area_origin) / cell;
	if (cc.x < 0.0 || cc.y < 0.0 || cc.x >= area_cells.x || cc.y >= area_cells.y) {
		discard;
	}
	ivec2 ic = ivec2(floor(cc));
	vec2 f = fract(cc);
	vec4 z = texelFetch(zone_map, ic, 0);
	int id = int(z.r * 255.0 + 0.5);
	// Ragged borders: near a cell's edge a pixel sometimes takes the neighbour's terrain, more where the edge noise (B) is high.
	vec2 d = min(f, 1.0 - f);
	ivec2 st = ivec2(f.x < 0.5 ? -1 : 1, f.y < 0.5 ? -1 : 1);
	float reach = 0.12 + z.b * 0.36;
	if (hash(s) < (reach - d.x) * 2.2) {
		id = id_at(ic + ivec2(st.x, 0));
	} else if (hash(s + 17.0) < (reach - d.y) * 2.2) {
		id = id_at(ic + ivec2(0, st.y));
	}
	// The ford melts into the stream: within four cells of the water up or down the stream a ford pixel is water, more often the nearer it lies.
	if (id == 6) {
		for (int k = 1; k <= 4; k++) {
			if ((id_at(ic + ivec2(0, -k)) == 5 || id_at(ic + ivec2(0, k)) == 5) && hash(s + 29.0) < 1.0 - float(k - 1) / 4.0 - 0.2) {
				id = 5;
				break;
			}
		}
	}
	// The broad grounds mix a second picture in by a hash of the cell block (6 x 6 cells), so their tone patches never line up.
	int pick = id;
	if ((id == 1 || id == 8) && hash(floor(cc / 6.0) + 7.0) < 0.5) {
		pick = id == 1 ? 16 : 17;
	}
	vec3 col = swatch(pick, s);
	// Wear: the meadow trodden toward trampled earth, by a dithered threshold (the lane fades out as it did in CW2).
	if (id == 1) {
		float w = z.g * 1.5 - 0.25 + (z.b - 0.5) * 0.8;
		if (w > 0.3 && hash(s + 41.0) < clamp((w - 0.25) / 0.45, 0.0, 1.0)) {
			col = swatch(2, s);
		}
	}
	COLOR = vec4(col, 1.0);
}

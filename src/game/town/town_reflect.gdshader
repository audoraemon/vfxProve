// What stands by the water, upside down in it (TownWater). Each column of a building hangs from its own foot, so a long wall's
// image follows its base line. mode 0: a building (its footprint's corners give the foot). 1: a tree, a reed (one foot; COLOR.a
// is how near the foot). 2: a boat (its hull's lowest pixel per column). 3: a lamp's broken streak of light.
shader_type canvas_item;
render_mode unshaded;

uniform int mode = 1;
uniform vec4 water[6];
uniform int waters = 0;
uniform float strength = 0.62;
uniform vec2 tex_size = vec2(1.0);
uniform vec2 anchor = vec2(0.0);
uniform vec2 src_at = vec2(0.0);
uniform vec2 src_size = vec2(1.0);
uniform vec2 fp = vec2(1.0);
uniform float mirror = 1.0;
uniform float up_max = 1000.0;
uniform sampler2D hull : filter_nearest;
varying vec2 wpos;
varying vec2 local;
varying vec4 tone;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) * (1.0 / 4294967295.0);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

bool wet(vec2 w) {
	vec2 g = vec2(w.x / 32.0 + w.y / 16.0, w.y / 16.0 - w.x / 32.0) * 0.5;
	for (int i = 0; i < waters; i++) {
		if (g.x > water[i].x && g.y > water[i].y && g.x < water[i].z && g.y < water[i].w) {
			return true;
		}
	}
	return false;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	local = VERTEX;
	tone = COLOR;
}

void fragment() {
	vec2 w = floor(wpos) + 0.5;
	if (!wet(w)) {
		discard;
	}
	float row = floor(w.y / 2.0);
	float sway = vnoise(vec2(row * 0.9 + 3.0, TIME * 1.6 + w.x / 60.0)) - 0.5;
	float gap = vnoise(vec2(w.x / 17.0 + 5.0, row * 1.3 - TIME * 1.1));
	if (mode == 3) {
		// UV.x across the streak, UV.y down from the lamp's image.
		float x = (UV.x - 0.5) * 2.0 + sway * (0.5 + UV.y * 1.6);
		float wide = (0.30 + 0.45 * UV.y) * (1.0 - UV.y * 0.5);
		float on = step(abs(x), wide) * step(0.20 + UV.y * 0.55, gap);
		float core = step(abs(x), wide * 0.55) * step(UV.y, 0.62);
		COLOR = core > 0.5 ? vec4(1.0, 0.74, 0.34, on * tone.a) : vec4(0.93, 0.50, 0.18, on * 0.55 * tone.a * (1.0 - UV.y));
	} else {
		vec4 px;
		float away;
		if (mode == 1) {
			away = 1.0 - tone.a;
			vec2 uv = UV + vec2(round(sway * (1.0 + 4.0 * away)), 0.0) * TEXTURE_PIXEL_SIZE;
			px = texture(TEXTURE, uv);
		} else {
			vec2 l = floor(local) + 0.5;
			float foot;
			if (mode == 0) {
				foot = l.x < 0.0 ? -min(-l.x, 32.0 * fp.x) * 0.5 : -min(l.x, 32.0 * fp.y) * 0.5;
			} else {
				float col = clamp(l.x + anchor.x, 0.5, src_size.x - 0.5);
				foot = texture(hull, vec2(col / src_size.x, 0.5)).r * 255.0 - anchor.y;
			}
			float up = l.y - foot;
			if (up < 0.0 || up > up_max) {
				discard;
			}
			away = clamp(up / 90.0, 0.0, 1.0);
			vec2 at = vec2((l.x + round(sway * (1.0 + 5.0 * away))) * mirror, foot - up) + anchor;
			if (at.x < src_at.x || at.y < src_at.y || at.x > src_at.x + src_size.x || at.y > src_at.y + src_size.y) {
				discard;
			}
			px = texture(TEXTURE, at / tex_size);
		}
		float a = strength * (1.0 - away * 0.55) * mix(0.55, 1.0, step(0.36 + away * 0.2, gap));
		COLOR = vec4(px.rgb * vec3(0.62, 0.74, 0.80) + vec3(0.02, 0.05, 0.07), px.a * a);
	}
}

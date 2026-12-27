// A sprite's shadow silhouette (TownShadows, round 4): its opaque texels in white, so the shadow group's colour
// (CanvasGroup self_modulate) gives the darkness once, however many silhouettes overlap. On the living water (TownWater) a
// shadow is faint: the water shows its own depth and the images on it.
shader_type canvas_item;

// The water, ground rects (min x, min y, max x, max y); waters 0: none.
uniform vec4 water[6];
uniform int waters = 0;
// The rich ground (GroundSkin): the mask's lightness is how high its shadow comes from; the higher, the softer its rim and the paler it is,
// in flat steps.
uniform bool soft = false;
const float ON_WATER = 0.35;
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float a = step(0.5, texture(TEXTURE, UV).a);
	if (soft && a > 0.0) {
		vec2 texel = (floor(UV / TEXTURE_PIXEL_SIZE) + 0.5) * TEXTURE_PIXEL_SIZE;
		float up = texture(TEXTURE, texel).r;
		vec2 reach = (1.0 + up * 5.0) * TEXTURE_PIXEL_SIZE;
		float full = 0.0;
		for (int i = 0; i < 8; i++) {
			float at = float(i) * 0.7853982 + 0.3;
			full += step(0.5, texture(TEXTURE, texel + vec2(cos(at), sin(at) * 0.6) * reach).a);
		}
		a = (0.25 + 0.25 * floor(full / 8.0 * 3.0 + 0.2)) * (1.0 - 0.36 * smoothstep(0.1, 1.0, up));
	}
	vec2 c = floor(wpos) + 0.5;
	vec2 g = vec2(c.x / 32.0 + c.y / 16.0, c.y / 16.0 - c.x / 32.0) * 0.5;
	for (int i = 0; i < waters; i++) {
		if (g.x > water[i].x && g.y > water[i].y && g.x < water[i].z && g.y < water[i].w) {
			a *= ON_WATER;
			break;
		}
	}
	COLOR = vec4(1.0, 1.0, 1.0, a);
}

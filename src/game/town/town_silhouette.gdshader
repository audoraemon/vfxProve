// A sprite's shadow silhouette (TownShadows, round 4): its opaque texels in white, so the shadow group's colour
// (CanvasGroup self_modulate) gives the darkness once, however many silhouettes overlap. On the living water (TownWater) a
// shadow is faint: the water shows its own depth and the images on it.
shader_type canvas_item;

// The water, ground rects (min x, min y, max x, max y); waters 0: none.
uniform vec4 water[6];
uniform int waters = 0;
const float ON_WATER = 0.35;
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float a = step(0.5, texture(TEXTURE, UV).a);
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

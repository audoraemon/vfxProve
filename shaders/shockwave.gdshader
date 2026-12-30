// The blow of an effect as it runs over the ground: a low roll of dust with round billows, thrown out behind a torn front, lit from the
// upper left and, while it is young, by what threw it. It lies on the ground plane and stands a few pixels above it: each art pixel looks down
// the screen for the dust that rises in front of it. The ramp gives the light its colour and tints the dust.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform float progress = 0.0;
uniform float thickness = 0.12;
uniform float fade = 1.0;
uniform float inner_heat = 0.18;
// One screen pixel (vertical) in normalized radius units.
uniform float px = 0.01;
// How much of the ramp's own colour is in the dust.
uniform float tint = 0.22;
varying flat float seed;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	seed = fract(sin(dot(MODEL_MATRIX[3].xy, vec2(12.9898, 78.233))) * 43758.5453) * 40.0;
}

// How far the blow gets in the direction of `p`: it is stopped here and thrown farther there, so its front is no circle.
float reach(vec2 p) {
	vec2 way = p / max(length(p), 0.001);
	return 0.70 + 0.30 * vnoise(way * 2.1 + seed) + 0.14 * (vnoise(way * 6.0 + seed * 1.7) - 0.5);
}

// The dust's height (px) over the ground point `p`, 0 with none.
float height(vec2 p, float wide, float high) {
	float d = (progress * reach(p) - length(p)) / px;
	if (d < -0.56 * wide || d > 3.16 * wide) return 0.0;  // no dust here, whatever its edge does
	d += (vnoise(p / px * 0.055 + 7.0) - 0.5) * wide * 1.1;
	if (d < 0.0 || d > wide * 2.6) return 0.0;
	float k = d < wide * 0.5 ? sqrt(d / (wide * 0.5)) : 1.0 - (d - wide * 0.5) / (wide * 2.1);
	float n = vnoise(p / px * 0.17 - u_time * 0.8) * 0.65 + vnoise(p / px * 0.36 + 3.0 + u_time * 1.3) * 0.35;
	return high * k * smoothstep(0.62 - 0.40 * fade, 0.92 - 0.40 * fade, n + 0.10) * (0.5 + n);
}

void fragment() {
	vec2 uv = ART_UV(UV, v_world);
	vec2 p = (uv - 0.5) * 2.0;
	if (progress <= 0.0 || fade <= 0.0) discard;
	float wide = clamp(thickness / px, 3.0, 26.0);
	float high = clamp(wide * 1.1, 3.0, 13.0) * (0.55 + 0.45 * fade);
	vec2 down = vec2(0.70711 * px);  // one pixel down the screen, on the ground
	float front = progress * reach(p);
	if (abs(length(p) - front) > (wide * 3.4 + high * 1.5) * px) {
		// What it leaves behind: a thin haze in rags.
		float r0 = length(p);
		float rag = vnoise(p / px * 0.05 + u_time * 0.3) + 0.35 * vnoise(p / px * 0.16);
		if (r0 > front || rag < 0.98 - 0.55 * inner_heat || inner_heat <= 0.0) discard;
		COLOR = vec4(mix(vec3(0.60, 0.53, 0.44), c2.rgb, tint), 0.20 * fade * (1.0 - 0.6 * progress));
	} else {
		float h = 0.0;
		float top = -1.0;
		float gap = high / 4.0;
		// From the highest down: the first that hides this place is the one that is seen.
		for (int i = 6; i >= 0; i--) {
			float up = float(i) * gap;
			float hq = height(p + down * up, wide, high);
			if (hq > up + 0.01) {
				h = hq;
				top = up;
				break;
			}
		}
		if (top < 0.0) discard;
		// To the pixel: between the last height that hides this place and the next that does not (whole steps alone showed as terraces).
		for (int i = 0; i < 3; i++) {
			gap *= 0.5;
			float hq = height(p + down * (top + gap), wide, high);
			if (hq > top + gap) {
				h = hq;
				top += gap;
			}
		}
		vec2 at = p + down * top;
		// The side that faces the upper left is lit; the far side of a billow lies in its own shade.
		float lit = 0.5 + 0.20 * (h - height(at + vec2(-px * 2.2, 0.0), wide, high)) + 0.05 * (h - high * 0.5);
		float tone = floor(clamp(lit, 0.0, 0.99) * 4.0) / 3.0;
		vec3 dust = mix(vec3(0.60, 0.53, 0.44), c2.rgb, tint) * (0.56 + 0.56 * tone);
		// Fire on its inner side while it is young.
		float young = clamp(1.0 - progress * 1.15, 0.0, 1.0) * clamp((progress * reach(at) - length(at)) / (wide * px * 1.4), 0.0, 1.0);
		dust += c3.rgb * floor(young * 4.0 + 0.5) / 4.0 * 0.75;
		COLOR = vec4(dust, h > high * 0.32 ? 0.88 : 0.55);
	}
}

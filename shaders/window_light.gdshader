// Sunlight on the ground as it falls through a church window: lit panes, and between and round them the shade of stone and lead. Both in one
// picture (blend_premul_alpha: the alpha takes light away, the colour adds it), so it reads on bright paving at noon and never burns out.
// It lies on the ground plane; the quad reaches `margin` window radii.
shader_type canvas_item;
render_mode blend_premul_alpha;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/window.gdshaderinc"

// How bright the light is on the paving; how deep the shade between.
uniform float gain = 1.0;
// More by night, whose own tone lies over the ground.
uniform float bright = 1.0;
// No light is brighter than this: past it the glow pass makes one white blot of all the panes.
uniform float most = 0.76;
uniform float shade = 0.3;
uniform float margin = 1.2;
// Read by the LightField, which lights the walls and the people with it.
uniform float intensity = 0.0;
// The window's half width in ground units, along ground x and y.
uniform vec2 half_size = vec2(4.0);
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = (ART_UV(UV, v_world) - 0.5) * 2.0 * margin / squeeze;
	vec2 w = floor(v_world) + 0.5;
	float px = 1.0 / (22.6 * min(half_size.x, half_size.y) * squeeze);  // one pixel down the screen in window units
	float deep;
	vec4 l = light_at(p, px * 1.6, deep);
	// Uneven glass, and air that is thicker here than there: slow patches, broken by the paving's own grain.
	float air = vnoise(w * 0.021 + vec2(u_time * 0.05, 0.0)) * 0.6 + vnoise(w * 0.075 - vec2(0.0, u_time * 0.07)) * 0.4;
	float grain = vnoise(w * 0.45);
	float v = l.a * (0.66 + 0.62 * air) * gain;
	v = floor(v * 5.0 + grain * 0.55 + 0.12) / 5.0;
	// The shade of the wall the window is in: whole inside, in rags outside its rim.
	float r = half_size.x == half_size.y ? length(p) : max(abs(p.x), abs(p.y));
	float out_ = (r - 1.0) / max(margin - 1.0, 0.01);
	float s = shade * smoothstep(0.0, 0.35, reveal) * (1.0 - shut);
	s *= 1.0 - smoothstep(0.0, 1.0, out_ + (vnoise(w * 0.05 + 11.0) - 0.45) * 0.9 * step(0.0, out_));
	s = floor(s * 14.0 + grain * 0.8) / 14.0;
	// The light goes over into the glass's own colour and never past it: added up it would burn out, and the glow pass would spread it.
	float lit = min(v, 1.4) * 0.46;
	s = mix(s, lit, min(v * 1.6, 1.0));
	vec3 rgb = l.rgb * min(0.94 * lit * bright, most);
	if (s <= 0.0 && v <= 0.0) discard;
	COLOR = vec4(rgb, clamp(s, 0.0, 0.9));
}

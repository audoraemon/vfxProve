// A ring of black smoke standing on the ground (EvernightSky.Wall): The Swallowing Dark's rim as it closes in, Evernight's front as it runs out. Heaped billows that roll up it, lit
// from the upper left, near-black at the foot; its crown stands in towers of different heights and comes away in rags. Drawn per pixel over one
// quad round the ring's bounds: for each pixel the shader finds where the ring's far and near sides stand at its x and how far up each it is, and
// lays the near one over the far one. Flat tones, whole art pixels. Keeps its own time (TIME).
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"

uniform float amount = 1.0;
// The ring on screen (the node's own pixels): its centre, its semi-axes, the wall's height.
uniform vec2 ring_c = vec2(0.0);
uniform float ring_a = 100.0;
uniform float ring_b = 50.0;
uniform float wall_h = 200.0;
// Its crown: how high its lowest place stands, how much the towers add to it (shares of wall_h) and how broad they are (1 / px); how deep its
// edge is thin, in px.
uniform float low = 0.30;
uniform float towers = 0.72;
uniform float broad = 0.013;
uniform float thin = 8.0;
varying vec2 v_local;

void vertex() {
	v_local = VERTEX;
}

// One side of the ring (sgn +1 near, -1 far) at the pixel `p`: colour and coverage.
vec4 side(float sgn, vec2 p) {
	float cx = (p.x - ring_c.x) / max(ring_a, 1.0);
	if (abs(cx) >= 1.0) return vec4(0.0);
	float foot = ring_c.y + ring_b * sqrt(1.0 - cx * cx) * sgn;
	float up = foot - p.y;
	// It rolls over the ground at its foot: no hard line there.
	float skirt = (vnoise(vec2(p.x * 0.05 + TIME * 0.5, sgn * 7.0)) * 0.7 + vnoise(vec2(p.x * 0.17 - TIME * 0.8, sgn * 3.0)) * 0.3) * 30.0 - 15.0;
	if (up < skirt || up > wall_h * 1.25) return vec4(0.0);
	float x = p.x + (sgn < 0.0 ? 311.0 : 0.0);
	// Towers, and the billows that make their outline.
	float crown = wall_h * (low + towers * vnoise(vec2(x * broad + TIME * 0.10, TIME * 0.25 + 3.0)));
	float lumps = (vnoise(vec2(x * 0.055, (up - TIME * 34.0) * 0.050)) - 0.5) * 34.0 + (vnoise(vec2(x * 0.16, (up - TIME * 46.0) * 0.14)) - 0.5) * 15.0;
	float ends = smoothstep(1.0, 0.72, abs(cx));
	float in_by = crown * ends + lumps * min(ends * 2.5, 1.0) - up;
	if (in_by <= 0.0) return vec4(0.0);
	// Great billows with lesser ones on them, slower the greater they are.
	float light = billow_light(vec2(x * 0.24, (up - TIME * 26.0) * 0.26)) * 0.68 + billow_light(vec2(x * 0.55 + 90.0, (up - TIME * 34.0) * 0.55)) * 0.32;
	float v = up / wall_h;
	light = (light - 0.20) * 1.12 * (0.30 + 0.80 * smoothstep(0.0, 0.7, v));
	float out_by = min(in_by, (up - skirt) * 1.5);
	return vec4(dark_tone(light), out_by < thin * 0.4 ? 0.4 : out_by < thin ? 0.75 : 1.0);
}

void fragment() {
	vec2 p = floor(v_local) + 0.5;
	vec4 near = side(1.0, p);
	vec4 far = near.a >= 1.0 ? vec4(0.0) : side(-1.0, p);
	float a = near.a + far.a * (1.0 - near.a);
	if (a * amount <= 0.02) discard;
	COLOR = vec4((near.rgb * near.a + far.rgb * far.a * (1.0 - near.a)) / a, a * floor(amount * 5.0 + 0.5) / 5.0);
}

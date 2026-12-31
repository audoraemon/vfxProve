// The light that the Closing Cage's wall throws on the ground at its feet, stronger the closer it has come, and the shadows of its pillars. On
// the ground, under houses and people. On the river the ripples break it up.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/on_water.gdshaderinc"
#include "res://shaders/law_bays.gdshaderinc"

uniform vec2 from = vec2(0.0);
// Half the ring's width on the screen, px.
uniform float round_px = 300.0;
uniform float flood = 0.3;
uniform float heat = 1.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = floor(v_world);
	vec2 q = (px + 0.5 - from) * vec2(1.0, 2.0);
	float r = length(q);
	float d = r - round_px;
	float reach = (d < 0.0 ? 70.0 : 34.0) * (0.55 + 0.95 * flood);
	if (heat <= 0.0 || abs(d) > reach) discard;
	float k = 1.0 - abs(d) / reach;
	bool wet = on_water(px);
	k += (vnoise(wet ? vec2(px.x * 0.07 + u_time * 0.5, px.y * 0.9) : px * 0.23) - 0.5) * (wet ? 0.75 : 0.22);
	float tone = floor(clamp(k, 0.0, 1.0) * 4.0 + 0.2) / 4.0;
	vec4 c = vec4(1.0, 0.70 + 0.16 * tone, 0.30 + 0.24 * tone, tone * (0.20 + 0.30 * flood) * heat);
	if (!wet) {
		// The pillars' shadows, away from the sun.
		vec3 bay = bay_of(atan(q.y, q.x), bays_at(round_px));
		float a = atan(q.y, q.x);
		float ai = a - bay.x < bay.y - a ? bay.x : bay.y;
		vec2 s = px + 0.5 - from - vec2(cos(ai), sin(ai) * 0.5) * round_px;
		if (s.x > 0.0 && s.x < 30.0 && abs(s.y - s.x * 0.30) < 2.6 - s.x * 0.05) c = vec4(0.05, 0.03, 0.05, 0.34 - 0.007 * s.x);
	}
	if (c.a <= 0.01) discard;
	COLOR = c;
}

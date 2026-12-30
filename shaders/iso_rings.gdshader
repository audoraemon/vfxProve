// Where a power will land: the paving heats up along the edge of the place. A broken, glowing line that keeps the true radius, a breath of
// light inside it, and a brighter stretch that runs round it. It lies on the ground plane (a quad of 2R x 2R ground units).
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 0.23, 0.16, 1.0);
uniform float reveal = 1.0;
uniform float alpha = 1.0;
uniform float fade = 1.0;
// Kept for the effects that set them; the line is one line, with nothing drawn inside it.
uniform float rings = 4.0;
uniform float dashes = 18.0;
uniform float crosshair = 1.0;
uniform float scan = 1.0;
uniform float pulse = 1.0;
uniform float fill = 0.12;
// One screen pixel (vertical) in normalized radius units.
uniform float px = 0.01;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = (ART_UV(UV, v_world) - 0.5) * 2.0;
	float outer = max(reveal, 0.001);
	vec2 g = p / px;  // pixels along the ground
	float wob = (vnoise(g * 0.09) - 0.5) * 4.0 + (vnoise(g * 0.33 + 9.0) - 0.5) * 2.0;
	float d = (outer - length(p)) / px - 2.6 + wob;  // px inside the line
	if (d < -3.0) discard;
	float an = atan(p.y, p.x) / TAU + 0.5;
	float run = scan * smoothstep(0.72, 1.0, fract(an - u_time * 0.35));
	float breathe = 1.0 - pulse * 0.22 * (0.5 + 0.5 * sin(u_time * 6.0));
	float heat = vnoise(g * 0.07 + u_time * 0.25) * 0.75 + vnoise(g * 0.28 - u_time * 0.4) * 0.45 + run * 0.45;
	heat *= breathe;
	float a = 0.0;
	vec3 rgb = color.rgb;
	if (abs(d) < 1.05 && heat > 0.34) {
		a = heat > 0.50 ? 1.0 : 0.65;
		rgb = heat > 0.78 ? mix(color.rgb, vec3(1.0, 0.97, 0.88), 0.72) : (heat > 0.50 ? mix(color.rgb, vec3(1.0, 0.93, 0.78), 0.25) : color.rgb * 0.72);
	} else if (d > -3.0) {
		float glow = exp(-abs(d) * 0.20) * (0.35 + 0.6 * heat) + fill * 0.45 * exp(-max(d, 0.0) * 0.03);
		a = floor(glow * 7.0) / 7.0 * 0.55;
	}
	a *= alpha * fade * color.a;
	if (a <= 0.012) discard;
	COLOR = vec4(rgb, a);
}

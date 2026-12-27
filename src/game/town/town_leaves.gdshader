// Leaves coming off the town's trees (TownAir): each a tiny quad that never moves in memory; the graphics card carries it from its crown to
// the ground, lets it lie, and starts again. Colour: r its phase, g how far it falls (px / 96), b which leaf colour. UV: its corner.
shader_type canvas_item;
render_mode unshaded;

global uniform float idle_time;
uniform float night = 0.0;
uniform float wind = 1.0;
// The leaves that lie on the ground (drawn in the ground plane), else those in the air.
uniform bool lying = false;
varying vec4 leaf;

void vertex() {
	float period = 9.0 + 7.0 * fract(COLOR.r * 13.7);
	float t = fract(idle_time / period + COLOR.r);
	float fall = clamp(t / 0.62, 0.0, 1.0);
	float s = idle_time * 2.1 + COLOR.r * 40.0;
	vec2 at = vec2(fall * 30.0 * wind + sin(s) * 6.0 * (1.0 - step(1.0, fall)), COLOR.g * 96.0 * fall + cos(s * 1.3) * 1.5 * (1.0 - step(1.0, fall)));
	// It turns as it comes down: flat, then on its edge.
	float turn = step(0.0, sin(s * 1.9)) * (1.0 - step(1.0, fall));
	VERTEX = floor(VERTEX + at) + UV * mix(vec2(2.0, 2.0), vec2(2.0, 1.0), max(turn, step(1.0, fall)));
	float a = smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.90, 1.0, t));
	if ((fall >= 1.0) != lying) {
		a = 0.0;
		VERTEX = vec2(0.0);  // no size, nothing drawn
	}
	float k = COLOR.b * 5.0;
	vec3 c = k < 1.0 ? vec3(0.86, 0.50, 0.20) : (k < 2.0 ? vec3(0.93, 0.70, 0.28) : (k < 3.0 ? vec3(0.74, 0.34, 0.18)
		: (k < 4.0 ? vec3(0.72, 0.74, 0.32) : vec3(0.52, 0.62, 0.28))));
	leaf = vec4(c * (turn > 0.5 ? 0.82 : 1.0) * mix(1.0, 0.72, night), a);
}

void fragment() {
	COLOR = leaf;
}

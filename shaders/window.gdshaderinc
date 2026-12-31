// A church window as the sun sees it (tools/dev/fx_sheets/windows.py): what light comes through at each place of it. The light on the paving
// and the shafts in the air ask the same window, so a shaft always stands over its own pane.
uniform sampler2D panes : filter_linear, repeat_disable;
uniform sampler2D panes_flat : filter_nearest, repeat_disable;
// Which of the sheet's windows (4 in a row, 2 rows).
uniform int window = 0;
// The six glasses: straw, honey, amber, rose, clear, blue.
uniform vec4 glass[6] : source_color;
// 0..1: the panes light up one after another, in the order the sheet gives them.
uniform float reveal = 1.0;
// 0..1: a cloud draws over the window, from the upper left.
uniform float shut = 0.0;
// 0..1: the panes die one after another; what is left of a dead one is a cold gleam along its lead.
uniform float dead = 0.0;
// The Schism: how far the window has broken in two along the screen's middle, and how far its right half has turned to blood-red glass.
uniform float split = 0.0;
uniform float sundered = 0.0;
// 1..0: the whole picture draws together on its middle (Saint or Sinner).
uniform float squeeze = 1.0;
// How much the glass ripples (the Clear Mind's).
uniform float ripple = 0.0;
const float RANGE = 0.10;

// The broken line down the screen (ground x = y): how far across the ground it lies at `along`.
float crack_at(float along) {
	return (abs(fract(along * 3.0) - 0.5) - 0.25) * 0.22 + (vnoise(vec2(along * 9.0, 1.3)) - 0.5) * 0.08;
}

vec2 on_sheet(vec2 p) {
	vec2 at = clamp(p * 0.5 + 0.5, 0.004, 0.996);
	return (at + vec2(float(window % 4), float(window / 4))) * vec2(0.25, 0.5);
}

// The light at `p` (-1..1 across the window): rgb the glass's colour, a how much comes through, 0 behind the lead. `soft`: how far (in window
// units) the edge of a pane's light is spread, as it is by the sun's own width.
vec4 light_at(vec2 p, float soft, out float deep) {
	deep = -1.0;
	float red = 0.0;
	if (split > 0.0 || sundered > 0.0) {
		float across = (p.x - p.y) * 0.70710678;
		float side = sign(across - crack_at((p.x + p.y) * 0.70710678));
		p -= vec2(0.70710678, -0.70710678) * side * split * 0.10;
		// The halves have been driven apart: between them there is no glass.
		float now = (p.x - p.y) * 0.70710678 - crack_at((p.x + p.y) * 0.70710678);
		if (now * side < 0.0) return vec4(0.0);
		red = side > 0.0 ? sundered : 0.0;
	}
	if (ripple > 0.0) {
		p += ripple * 0.012 * vec2(sin(p.y * 9.0 + u_time * 0.7), sin(p.x * 8.0 - u_time * 0.55));
	}
	if (abs(p.x) > 1.0 || abs(p.y) > 1.0) return vec4(0.0);
	vec2 uv = on_sheet(p);
	deep = (texture(panes, uv).r - 0.5) * 2.0 * RANGE;
	vec4 flat_ = texture(panes_flat, uv);
	float through = smoothstep(-soft, soft, deep);
	if (through <= 0.0) return vec4(0.0);
	float no = flat_.b;
	int kind = int(flat_.g * 6.375 + 0.5);
	vec3 rgb = glass[kind].rgb;
	rgb = mix(rgb, kind == 4 ? vec3(1.0, 0.50, 0.34) : (kind == 5 ? vec3(0.62, 0.10, 0.22) : vec3(0.95, 0.20, 0.13) * (0.75 + 0.5 * no)), red);
	// Lit one after another, each quickly.
	through *= smoothstep(no * 0.82, no * 0.82 + 0.18, reveal);
	// No two pieces of old glass are equally thick.
	through *= 0.74 + 0.40 * fract(no * 7.13);
	if (ripple > 0.0) {
		// Bull's-eyes: rings that run slowly inward.
		float ring = 0.5 + 0.5 * sin(deep * 95.0 - u_time * 1.6 + no * 6.0);
		through *= mix(1.0, 0.45 + 0.75 * ring, ripple);
	}
	if (dead > 0.0) {
		through *= 1.0 - smoothstep(fract(no * 3.7) * 0.8, fract(no * 3.7) * 0.8 + 0.2, dead);
	}
	if (shut > 0.0) {
		float c = 0.5 + 0.30 * (p.x + p.y) + (vnoise(p * 2.6 + 3.0) - 0.5) * 0.45;
		through *= smoothstep(-0.18, 0.18, c - (shut * 1.8 - 0.45));
	}
	return vec4(rgb, through);
}

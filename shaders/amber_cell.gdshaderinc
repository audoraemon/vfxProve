// A dome of golden amber over a circle of ground (Leaving Is Prohibited), worked out as a solid: thick at its rim and its foot, clear in the
// middle so the people inside are seen, veined, with bubbles caught in it, a hard glint on the upper left and the light gathered low on the
// right, as resin gathers it. `rise` grows it out of the ground, `hits` ring in it where someone is turned back, `crack` breaks it.
// Two passes: DYE is what the resin takes out of the light that comes through it (it multiplies), the other what shines on it.
#include "res://shaders/common.gdshaderinc"

// The middle of its foot (world px), the foot's half width and half height on the screen, and how high it stands.
uniform vec2 from = vec2(0.0);
uniform vec2 half_axes = vec2(135.0, 68.0);
uniform float up = 54.0;
uniform float rise = 1.0;
uniform float crack = 0.0;
// Each: where on the edge (an angle on the screen's ground), and seconds since (below 0: none).
uniform vec2 hits[8];
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 resin(float v) {
	int i = int(clamp(v, 0.0, 0.999) * 7.0);
	if (i == 0) return vec3(0.30, 0.12, 0.03);
	if (i == 1) return vec3(0.52, 0.24, 0.04);
	if (i == 2) return vec3(0.74, 0.39, 0.06);
	if (i == 3) return vec3(0.79, 0.48, 0.10);
	if (i == 4) return vec3(0.82, 0.60, 0.20);
	if (i == 5) return vec3(0.90, 0.76, 0.42);
	return vec3(1.00, 0.98, 0.86);
}

void fragment() {
	vec2 px = floor(v_world) + 0.5 - from;
	float tall = length(vec2(half_axes.y, up));
	float c = up / tall;
	float d = half_axes.y / tall;
	float nx = px.x / half_axes.x;
	float v = -px.y / tall;
	float ww = 1.0 - nx * nx - v * v;
	if (ww <= 0.0) discard;
	float w = sqrt(ww);
	// The near wall: x to the right, y towards us, z up.
	vec3 n = vec3(nx, c * w - d * v, d * w + c * v);
	if (n.z < 0.0) discard;
	float round_at = atan(n.x, n.y);
	float high = asin(clamp(n.z, 0.0, 1.0));
	// It grows out of the ground with a running, uneven lip.
	float lip = rise * 1.75 - high - 0.16 * vnoise(vec2(round_at * 7.0, 3.0)) - 0.02;
	if (lip < 0.0) discard;

	// How much resin the eye goes through: more at the rim, and at the foot where it ran down and set.
	float rim = 1.0 - w;
	float foot = smoothstep(0.30, 0.0, n.z + 0.10 * (vnoise(vec2(round_at * 9.0, 11.0)) - 0.5));
	float thick = 0.24 + 0.95 * rim * rim * rim + 0.36 * foot;
	// Veins: where one run of resin set over another.
	float run = vnoise(vec2(round_at * 2.2 + 0.8 * vnoise(vec2(high * 4.0, round_at * 1.7)), high * 6.0));
	float vein = abs(fract(run * 2.0) - 0.5);
	thick += (floor(run * 5.0) / 5.0 - 0.5) * 0.22;
	// Bubbles, rising very slowly.
	vec2 cell = vec2(27.0, 23.0);
	vec2 q = vec2(px.x, px.y + u_time * 1.3) / cell;
	vec2 h = hash22c(floor(q));
	vec2 b = floor((fract(q) - 0.3 - 0.4 * hash22c(floor(q) + 31.0)) * cell + 0.5);
	float br = h.x < 0.34 && n.z > 0.12 ? 1.0 + 2.0 * h.y : -9.0;
	float bl = length(b);
	bool skin = bl < br + 0.5 && bl > br - 0.7;
#ifdef DYE
	if (skin && b.x + b.y >= 0.0) thick += 0.5;
	if (vein < 0.09 && vein >= 0.035) thick += 0.16;
	float k = floor(clamp(thick, 0.0, 1.5) * 8.0 + 0.5) / 8.0;
	vec3 dye = pow(vec3(0.99, 0.72, 0.30), vec3(k));
	if (crack > 0.0 && 1.0 - n.z < crack * 1.25 && cell_edge(vec2(n.x, n.y) * 3.1 + 4.75, 0.0) < 0.055) dye *= vec3(0.55, 0.42, 0.30);
	COLOR = vec4(dye, 1.0);
#else
	float lit = 0.0;
	float a = 0.0;
	// The rim takes the light all round, more on the left; the far wall gathers it low on the right.
	float edge = rim * rim * (0.62 - 0.30 * n.x);
	float gather = pow(max(dot(n, normalize(vec3(0.78, 0.60, 0.18))), 0.0), 9.0) * (0.75 + 0.5 * vnoise(vec2(round_at * 14.0, high * 9.0)));
	a = max(edge * 0.75, gather * 0.60);
	lit = 0.50 + 0.30 * edge + 0.22 * gather;
	if (vein < 0.035) {
		a += 0.16;
		lit = 0.75;
	}
	if (skin && b.x + b.y < 0.0) {
		a = max(a, 0.62);
		lit = 0.90;
	}
	// Someone is turned back: the wall rings from where they touched it.
	for (int i = 0; i < 8; i++) {
		float since = hits[i].y;
		if (since < 0.0) continue;
		vec3 at = vec3(cos(hits[i].x) * 0.985, sin(hits[i].x) * 0.985, 0.17);
		float far = acos(clamp(dot(n, at), -1.0, 1.0));
		float left = 1.0 - since * 2.0;
		float gone = since * 1.15;
		float beat = max(max(step(abs(far - gone), 0.028), 0.55 * step(abs(far - gone + 0.12), 0.020)), step(far, 0.09)) * left;
		if (beat > 0.0) {
			a = max(a, beat * 0.85);
			lit = max(lit, 0.60 + 0.38 * beat);
		}
	}
	// The glint: a long one bent round its shoulder, and a drop beside it.
	float turn = round_at + 1.02;
	float bend = abs(high - 0.80 + 0.10 * turn * turn);
	float slim = 0.026 * (1.0 - pow(abs(turn) / 0.30, 2.0));
	if (bend < slim) {
		a = 0.72;
		lit = 0.99;
	} else if (bend < slim + 0.020 && abs(turn) < 0.33 || length(vec2(turn + 0.50, high - 0.76)) < 0.030) {
		a = max(a, 0.50);
		lit = 0.86;
	}
	if (crack > 0.0 && 1.0 - n.z < crack * 1.25 && cell_edge(vec2(n.x, n.y) * 3.1 + 4.7, 0.0) < 0.055) {
		a = 0.92;
		lit = 0.99;
	}
	// The wet lip while it grows.
	if (lip < 0.07 && rise < 1.0) {
		a = 0.85;
		lit = 0.92;
	}
	a = floor(clamp(a, 0.0, 0.95) * 8.0 + 0.4) / 8.0;
	if (a <= 0.0) discard;
	COLOR = vec4(resin(lit), a);
#endif
}

// The furrows a cage's bars plough in the paving as they close (the Closing Cage): one behind each foot, straight in to the middle, with broken
// stone thrown up on both sides. Only as many go on as there are bars in the ring that is left.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/on_water.gdshaderinc"

uniform vec2 from = vec2(0.0);
uniform float outer = 12.0;
uniform float inner = 12.0;
uniform float bars = 96.0;
uniform float fade = 1.0;
varying vec2 v_world;

const float MAJOR = 45.2548;
const float SPACING = 13.0;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = floor(v_world);
	vec2 s = px + 0.5 - from;
	vec2 q = vec2(s.x, s.y * 2.0);
	float r = length(q) / MAJOR;
	if (r > outer || r < inner) discard;
	// As CageFx.bars_at().
	float n = bars;
	float round_px = TAU * r * 22.6274 * 1.5811;
	for (int k = 0; k < 4; k++) {
		if (n > 6.0 && round_px / n < SPACING) n = floor(n * 0.5);
	}
	float a = atan(q.y, q.x);
	float i = round((a - PI) * n / TAU);
	float ai = PI + i * TAU / n;
	// The foot jumps and drags; it never runs quite true.
	float d = (a - ai) * r * MAJOR;
	d = (fract((d / (r * MAJOR) + PI) / TAU) * TAU - PI) * r * MAJOR;
	d += (vnoise(vec2(r * 5.0, i * 3.7)) - 0.5) * 4.0;
	float screen_d = d * length(vec2(sin(ai), cos(ai) * 0.5));
	// It skips here and there.
	float skip = vnoise(vec2(r * 3.1 + 7.0, i * 5.3));
	// Loose stone falls back in behind it: close to the bars a deep furrow, farther out scratches, and every second one gone.
	float old = smoothstep(0.6, 5.0, r - inner);
	if (skip < 0.20 + 0.30 * old) discard;
	if (old > 0.5 && mod(i, 2.0) > 0.5) discard;
	float broad = 1.3 - 0.8 * old;
	float grain = hash21(px);
	float fresh = smoothstep(1.2, 0.0, r - inner);
	if (on_water(px)) {
		// A foot dragged through water leaves a short wake of foam, and the water closes over it.
		float open = 1.0 + 5.0 * (r - inner);
		float foam = vnoise(vec2(px.x * 0.30, px.y * 0.95 - u_time * 1.6));
		if (fresh <= 0.0 || abs(abs(screen_d) - open) > 1.0 || foam < 0.30 + 0.35 * (1.0 - fresh)) discard;
		COLOR = vec4(0.78, 0.89, 0.93, (0.30 + 0.45 * floor(fresh * 3.0) / 3.0) * fade);
	} else {
		vec4 c = vec4(0.0);
		if (abs(screen_d) < broad) {
			c = vec4(mix(vec3(0.20, 0.17, 0.15), vec3(0.46, 0.21, 0.06), floor(fresh * 3.0) / 3.0), 0.90 - floor(old * 3.0) * 0.14);
		} else if (abs(screen_d) < broad + 1.0) {
			c = screen_d < 0.0 ? vec4(0.30, 0.26, 0.22, 0.60 - 0.25 * old) : vec4(0.93, 0.89, 0.80, 0.50 - 0.20 * old);
		} else if (abs(screen_d) < 5.5 && grain > 0.80 + 0.12 * old) {
			c = grain > 0.95 ? vec4(0.86, 0.81, 0.72, 0.75) : vec4(0.36, 0.32, 0.27, 0.60);
		}
		c.a *= fade;
		if (c.a <= 0.01) discard;
		COLOR = c;
	}
}

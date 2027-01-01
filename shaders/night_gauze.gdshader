// The gauze of the Unseen Hour: one thin dark sheet hung over a round of the town by nine points of its edge, seen from above. Each art pixel looks
// up the sheet under it (UnseenHourFx.Blanket.height(), the same numbers), and the sheet is lit by its own slope: pleats that run in from the points
// it hangs by, swags that sag between them, all light from the upper left. Thin where it lies single, darker where a pleat doubles it, so people
// and roofs stay readable through it. Its edge is frayed and lets threads hang. In screen pixels round the click.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// The quad (pixels), where the click is in it, and the sheet's half width and half height now.
uniform vec2 span = vec2(500.0, 340.0);
uniform vec2 click = vec2(250.0, 220.0);
uniform vec2 semi = vec2(226.0, 113.0);
// The sheet's height: its middle, how far its edge droops, the landing's ripple and where it is.
uniform float lift = 30.0;
uniform float droop = 16.0;
uniform float ripple = 0.0;
uniform float run = 0.0;
uniform float clock = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
varying vec2 v_world;

// How many points of its edge it hangs by.
uniform float points = 9.0;
// How much denser it is than the thinnest gauze.
uniform float dense = 0.0;
// How long its loose threads hang (1: as on the great sheet).
uniform float hang = 1.0;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float sag(float ang) {
	return 0.5 - 0.5 * cos(points * ang);
}

float height(vec2 q) {
	float rho = length(q);
	float ang = atan(q.y, q.x);
	return lift - droop * rho * rho * rho * (0.6 + 0.4 * sag(ang)) + ripple * sin(rho * 9.0 - run) * rho + 2.0 * sin(clock * 1.1 + rho * 4.0 + ang * 2.0) * rho;
}

// The cloth's own folds (pixels of height), over the sheet's big shape.
float folds(vec2 q) {
	float rho = length(q);
	float ang = atan(q.y, q.x);
	float s = sag(ang);
	float bend = vnoise(q * 3.1 + seed) - 0.5;
	// Pleats, tight at the points and opening toward the middle; no two alike.
	float k = ang * points / 6.2832;
	float own = hash21(vec2(floor(k + 0.5), seed + 3.0));
	float pleat = sin(ang * points * 3.0 + bend * (3.0 + 2.0 * own) + own * 5.0) * smoothstep(0.25, 0.95, rho) * (1.0 - 0.55 * s);
	// Swags from point to point, hanging lower the further from the points.
	float swag = sin((rho - 0.17 * s * rho) * 20.0 + bend * 3.4 + own * 2.0) * (0.25 + 0.75 * s) * smoothstep(0.15, 0.6, rho);
	float calm = sin(dot(q, vec2(3.3, 5.9)) + bend * 7.0 + clock * 0.35) * (1.0 - smoothstep(0.25, 0.7, rho));
	return pleat * 2.3 + swag * 2.1 + calm * 1.5;
}

vec2 under(vec2 p) {
	vec2 q = (p + vec2(0.0, lift)) / semi;
	for (int i = 0; i < 4; i++) q = vec2(p.x, p.y + height(q)) / semi;
	return q;
}

void fragment() {
	vec2 p = floor(ART_UV(UV, v_world) * span) + 0.5 - click;
	vec2 q = under(p);
	float rho = length(q);
	float ang = atan(q.y, q.x);
	float fray = 0.035 * (vnoise(vec2(ang * 9.0, seed)) - 0.5) + 0.02 * (hash21(floor(vec2(ang * 46.0, seed + 7.0))) - 0.5) - 0.03 * sag(ang);
	float rim = 1.0 + fray;
	float a = 0.0;
	vec3 c = vec3(0.0);
	if (rho < rim) {
		// The slope toward the upper left, over two pixels.
		vec2 d = vec2(1.6, 1.6) / semi;
		float slope = folds(q + d) - folds(q - d) + 0.35 * (height(q + d) - height(q - d));
		float light = clamp(0.44 - slope * 0.30, 0.0, 0.999);
		int tone = int(light * 6.0);
		c = vec3(0.022, 0.024, 0.042);
		if (tone == 1) c = vec3(0.045, 0.048, 0.078);
		if (tone == 2) c = vec3(0.075, 0.080, 0.122);
		if (tone == 3) c = vec3(0.125, 0.132, 0.185);
		if (tone == 4) c = vec3(0.190, 0.198, 0.262);
		if (tone == 5) c = vec3(0.275, 0.285, 0.355);
		a = 0.22 + 0.14 * floor(rho * rho * 4.0) / 4.0;
		// Where a pleat lies double it is denser.
		if (tone <= 1) a += 0.13;
		if (tone >= 5) a += 0.06;
		// The hem, rolled: lit above, dark below.
		float in_px = (rim - rho) * mix(semi.y, semi.x, abs(cos(ang)));
		if (in_px < 3.0) { a = 0.62; c = vec3(0.030, 0.032, 0.055); }
		if (in_px >= 1.6 && in_px < 3.0 && tone >= 2) c = vec3(0.235, 0.245, 0.315);
	} else {
		// Loose threads under the near edge.
		float x = p.x / semi.x;
		if (abs(x) < 0.985) {
			vec2 e = vec2(x, sqrt(1.0 - x * x));
			float y = e.y * semi.y * (1.0 + fray) - height(e);
			float drop = p.y - y;
			float col = floor(p.x);
			float len = (2.0 + 9.0 * hash21(vec2(col, seed + 1.0)) * (0.4 + 0.6 * sag(atan(e.y, e.x)))) * hang;
			if (drop >= -1.0 && drop < len && hash21(vec2(col, seed + 2.0)) > 0.62) { a = drop < len * 0.5 ? 0.55 : 0.34; c = vec3(0.045, 0.048, 0.078); }
		}
	}
	if (a > 0.0) a = min(a + dense, 0.94);
	a *= floor(fade * 6.0 + 0.5) / 6.0;
	if (a <= 0.01) discard;
	COLOR = vec4(c, a);
}

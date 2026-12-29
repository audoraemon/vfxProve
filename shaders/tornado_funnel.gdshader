// Tornado funnel volume: a column of wind-torn cloud and dust. The quad stands on the ground (bottom margin `base_margin`
// px below the ground point); every pixel row is a slice of a trumpet-shaped cone. Streaks of cloud wrap round it and race
// with the spin, those on its far side showing through the gaps; it is lit from the left like the town, brown with the
// town's dust at the foot, where a skirt of dust boils round it, and it spreads into a turning cloud at the top.
// Whole art pixels and hard tones throughout.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"

uniform vec2 size = vec2(400.0, 400.0);
uniform float base_margin = 30.0;
uniform float height_px = 300.0;
uniform float base_r = 16.0;
uniform float top_r = 150.0;
uniform float grow = 1.0;
uniform float fade = 1.0;
uniform float lean = 0.0;
uniform float spin = 1.0;

float center_x(float k, float t) {
	return sin(t * 1.3 + k * 2.4) * 8.0 * k + lean * k * k;
}

float radius(float k) {
	return mix(base_r, top_r, pow(clamp(k, 0.0, 1.2), 1.35)) * mix(0.35, 1.0, grow);
}

// Cloud from its shaded folds to its lit crowns, and the same light on dust.
vec3 cloud_tone(float v) {
	if (v < 0.16) return vec3(0.231, 0.239, 0.275);
	if (v < 0.30) return vec3(0.318, 0.329, 0.369);
	if (v < 0.44) return vec3(0.420, 0.435, 0.471);
	if (v < 0.58) return vec3(0.533, 0.549, 0.576);
	if (v < 0.72) return vec3(0.651, 0.663, 0.678);
	if (v < 0.86) return vec3(0.769, 0.776, 0.776);
	return vec3(0.886, 0.886, 0.867);
}

vec3 dust_tone(float v) {
	if (v < 0.20) return vec3(0.278, 0.224, 0.184);
	if (v < 0.36) return vec3(0.380, 0.310, 0.243);
	if (v < 0.52) return vec3(0.498, 0.412, 0.318);
	if (v < 0.68) return vec3(0.620, 0.525, 0.408);
	if (v < 0.84) return vec3(0.733, 0.639, 0.510);
	return vec3(0.839, 0.757, 0.627);
}

// The wind's streaks at angle `a` round the funnel (front: -pi/2..pi/2) and height `y`: long round it, thin up it, and
// climbing a little as they turn. 0..1.
float streaks(float y, float a, float r, float t) {
	float turn = a - t * spin * 1.9;
	float lie = y + r * 0.30 * cos(a) + a * 7.0;
	float broad = vnoise(vec2(turn * 0.9, lie * 0.055));
	float fine = vnoise(vec2(turn * 1.7 + 5.0, lie * 0.17));
	float hair = vnoise(vec2(turn * 2.6 + 11.0, lie * 0.42));
	return broad * 0.44 + fine * 0.36 + hair * 0.20;
}

void fragment() {
	float t = u_time;
	vec2 P = floor(vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y - base_margin));
	float h = height_px * grow;
	float k = P.y / max(h, 1.0);
	float dith = (bayer4(P + 512.0) - 0.5) * 0.10;
	vec4 col = vec4(0.0);

	if (k > -0.02 && k < 1.02) {
		float r = radius(k);
		float u = (P.x - center_x(k, t)) / r;
		// Wisps torn off its sides.
		float edge = (vnoise(vec2(k * 11.0 - t * 1.6, sign(u) * 3.0)) * 0.6 + vnoise(vec2(k * 34.0 - t * 3.1, sign(u) * 9.0)) * 0.4 - 0.55) * 0.42;
		if (abs(u) < 1.0 + edge) {
			float uc = clamp(u, -0.999, 0.999);
			float af = asin(uc);
			float front = streaks(P.y, af, r, t);
			float back = streaks(P.y + 40.0, 3.14159 - af, r, t);
			// Round, lit from the left; the far side is seen through the front's gaps, in shade.
			float shade = 0.50 - uc * 0.30 + 0.10 * k;
			float v = shade + (front - 0.5) * 1.05;
			if (front < 0.40) {
				v = shade * 0.55 + (back - 0.5) * 0.6;
			}
			float dusty = 1.0 - smoothstep(0.04, 0.46, k + (front - 0.5) * 0.24);
			vec3 c = dusty > 0.5 + dith * 3.0 ? dust_tone(v + dith) : cloud_tone(v + dith);
			// Thin where the wind has torn it, most at the sides.
			float a = 1.0;
			if (front < 0.34 && back < 0.52) {
				a = 0.62;
			}
			if (abs(u) > 0.90 + edge) {
				a = 0.55;
			}
			col = vec4(c, a);
		}
	}

	// The dust boiling round the foot.
	float skirt_r = base_r * 3.1 * grow;
	float sx = P.x / max(skirt_r, 1.0);
	float skirt_h = (0.42 + 0.58 * vnoise(vec2(P.x * 0.035 - t * 1.1, t * 0.9))) * base_r * 1.9 * grow * (1.0 - sx * sx);
	float low = -base_r * 0.85 * grow * sqrt(max(1.0 - sx * sx, 0.0)) * (0.8 + 0.3 * vnoise(vec2(P.x * 0.07, t * 1.4)));
	if (abs(sx) < 1.0 && P.y < skirt_h && P.y > low) {
		float v = billow_light(vec2(P.x - t * 34.0, P.y - t * 12.0)) - 0.10 - sx * 0.14 - 0.30 * (1.0 - smoothstep(low, skirt_h * 0.7, P.y));
		float a = P.y > skirt_h - 4.0 || abs(sx) > 0.86 ? 0.6 : 0.96;
		col = vec4(mix(col.rgb, dust_tone(v + dith), a), max(col.a, a));
	}

	// The turning cloud on top.
	vec2 cap_c = vec2(center_x(1.0, t), h);
	float rx = radius(1.0) * 1.35;
	vec2 d = (P - cap_c) / vec2(rx, rx * 0.3);
	float rr = length(d) + (vnoise(P * 0.05 + t * 0.5) - 0.5) * 0.22;
	if (rr < 1.0) {
		float ang = atan(d.y, d.x);
		float arm = vnoise(vec2(ang * 1.6 + log(rr + 0.10) * 3.4 - t * spin * 1.2, rr * 3.0)) * 0.6
			+ vnoise(vec2(ang * 3.0 + log(rr + 0.10) * 6.0 - t * spin * 2.0, rr * 9.0)) * 0.4;
		float a = rr < 0.62 ? 1.0 : (rr < 0.82 ? 0.72 : 0.42);
		if (arm > 0.30 + 0.35 * smoothstep(0.6, 1.0, rr)) {
			vec3 c = cloud_tone(0.34 + (arm - 0.4) * 1.1 - d.x * 0.12 + d.y * 0.16 + dith);
			// Front half of the cap covers the funnel top, the back half sits behind it.
			if (d.y < 0.0 || col.a < a) {
				col = vec4(mix(col.rgb, c, a), max(col.a, a));
			}
		}
	}
	col.a *= fade;
	if (col.a <= 0.02) discard;
	COLOR = col;
}

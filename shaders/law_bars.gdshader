// A ring of metal bars standing on the ground (Decree: the Closing Cage, the Fenced Rule): round bars, lit from the upper left and from the
// light in the cut at their feet, joined by riveted hoops; the far side behind and dimmer. One quad for the whole ring, worked out pixel by
// pixel, so it costs the same however many bars there are.
//   cage   `roof` bends the bars together over the middle, under a ring to hang it by;
//   fence  `point` gives each a spear's head, `drive` has them fall from above and driven in one after another.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

// The middle of the ring (world px), its half width and half height on the screen, how high a bar stands and how thick it is (half, px).
uniform vec2 from = vec2(0.0);
uniform vec2 half_axes = vec2(300.0, 150.0);
uniform float high = 56.0;
uniform float thick = 2.4;
uniform float bars = 48.0;
// How far they stand out of the ground (0 to 1), and how far they shiver (px).
uniform float standing = 1.0;
uniform float shiver = 0.0;
// The hoops' heights (px, below 0: none) and half their breadth.
uniform vec3 hoops = vec3(-1.0);
uniform float hoop = 2.2;
uniform float roof = 0.0;
uniform float point = 0.0;
// x: when the first is driven in, y: when the last is, z: from how high they fall (px), w: how long one falls. `now`: the effect's clock.
uniform vec4 drive = vec4(0.0);
uniform float now = 0.0;
// The light in the cut at their feet.
uniform float glow = 1.0;
uniform vec3 metal_dark : source_color = vec3(0.17, 0.11, 0.06);
uniform vec3 metal_mid : source_color = vec3(0.45, 0.30, 0.13);
uniform vec3 metal_light : source_color = vec3(0.78, 0.58, 0.27);
uniform vec3 metal_shine : source_color = vec3(1.0, 0.91, 0.66);
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 metal(float v) {
	if (v < 0.22) return metal_dark * 0.55;
	if (v < 0.42) return metal_dark;
	if (v < 0.62) return mix(metal_dark, metal_mid, 0.75);
	if (v < 0.78) return metal_mid;
	if (v < 0.985) return metal_light;
	return metal_shine;
}

// A round bar across `t` (-1 its left edge, 1 its right).
float round_bar(float t) {
	return clamp(0.60 + 0.42 * cos((t + 0.42) * 2.1) - 0.10 * t, 0.0, 1.0);
}

// How far bar `i` still is above its place, px (below 0: not there yet).
float above(float i) {
	if (drive.z <= 0.0) return 0.0;
	float home = drive.x + (drive.y - drive.x) * (i + 1.0) / bars;
	if (now >= home) return 0.0;
	float fall = (now - (home - drive.w)) / drive.w;
	return fall < 0.0 ? -1.0 : drive.z * (1.0 - fall * fall);
}

// One side of the ring (1 the near one, -1 the far): the colour there, alpha 0 for none.
vec4 side_of(vec2 p, float side) {
	vec4 hit = vec4(0.0);
	float up_all = high * standing;
	if (abs(p.x) <= half_axes.x + thick) {
		float a = acos(clamp(p.x / half_axes.x, -1.0, 1.0)) * side;
		// The fence is driven in from its left end round.
		float i = mod(round((a - PI) * bars / TAU) + bars * 2.0, bars);
		float ai = PI + i * TAU / bars;
		vec2 foot = vec2(cos(ai), sin(ai)) * half_axes;
		foot.x = floor(foot.x + shiver * sin(now * 37.0 + i * 1.7) + 0.5) + 0.5;
		foot.y = floor(foot.y) + 0.5;
		float lift = above(i);
		if (sin(ai) * side >= -0.0001 && lift >= 0.0) {
			float dx = p.x - foot.x;
			float u = foot.y - lift - p.y;
			float t = dx / thick;
			if (abs(t) <= 1.0 && u >= -0.5 && u <= up_all) {
				float v = round_bar(t);
				// Worn and pitted, a little, and a collar at its foot.
				v -= 0.10 * step(0.86, hash21(vec2(i * 3.0, floor(u * 0.5))));
				if (u < 3.0) v += 0.10 - 0.22 * step(2.0, u);
				vec3 c = metal(v);
				float warm = glow * exp(-u * 0.085) * step(lift, 0.5);
				c = mix(c, vec3(1.0, 0.62, 0.18) * (0.55 + 0.6 * v), floor(warm * 4.0 + 0.4) / 4.0 * 0.75);
				hit = vec4(c, 1.0);
			} else if (abs(t) <= 1.0 + 1.0 / thick && u >= -0.5 && u <= up_all + 0.5) {
				hit = vec4(metal_dark * 0.30, 0.80);
			} else if (point > 0.0 && u > up_all && u < up_all + point) {
				// A spear's head: broad low down, then drawn out to its point.
				float k = (u - up_all) / point;
				float w = k < 0.28 ? mix(thick * 0.8, thick * 1.9, k / 0.28) : thick * 1.9 * (1.0 - (k - 0.28) / 0.72);
				if (abs(dx) <= w) {
					hit = vec4(metal(dx < -0.4 ? 0.95 - 0.25 * k : (dx < 0.6 ? 0.80 : 0.45)), 1.0);
				} else if (abs(dx) <= w + 1.0) {
					hit = vec4(metal_dark * 0.30, 0.80);
				}
			} else if (lift <= 0.0 && dx > 0.0 && dx < 11.0 && abs(u + dx * 0.28) < 1.6) {
				hit = vec4(0.0, 0.0, 0.0, 0.30);  // its shadow, away from the light
			}
		}
	}
	// The hoops go round outside the bars, a rivet on each.
	for (int n = 0; n < 3; n++) {
		if (hoops[n] < 0.0 || hoops[n] > up_all) continue;
		vec2 q = vec2(p.x, p.y + hoops[n]);
		if (q.y * side < 0.0) continue;
		float r = length(q / half_axes);
		float d = (r - 1.0) * r / max(length(q / (half_axes * half_axes)), 1e-6);
		if (abs(d) > hoop + 1.0) continue;
		float a = atan(q.y / half_axes.y, q.x / half_axes.x);
		float i = mod(round((a - PI) * bars / TAU) + bars * 2.0, bars);
		if (drive.z > 0.0 && above(i) != 0.0) continue;
		if (abs(d) > hoop) {
			if (hit.a < 1.0) hit = vec4(metal_dark * 0.30, 0.80);
			continue;
		}
		float h = d * side / hoop;  // -1 its upper edge, 1 its lower one
		float v = h < -0.35 ? 0.86 : (h < 0.45 ? 0.66 : 0.34);
		float ai = PI + i * TAU / bars;
		vec2 riv = q - floor(vec2(cos(ai), sin(ai)) * half_axes) - 0.5;
		if (length(riv) < 1.6) v = riv.x + riv.y < 0.0 ? 1.0 : 0.30;
		hit = vec4(metal(v), 1.0);
	}
	// The roof: the bars bent together over the top.
	if (roof > 1.0 && standing > 0.98) {
		vec2 q = vec2(p.x, p.y + high);
		float tall = length(vec2(half_axes.y, roof));
		float nx = q.x / half_axes.x;
		float v = -q.y / tall;
		float ww = 1.0 - nx * nx - v * v;
		if (ww > 0.0) {
			float w = sqrt(ww) * side;
			float c = roof / tall;
			float s = half_axes.y / tall;
			vec3 n = vec3(nx, c * w - s * v, s * w + c * v);
			if (n.z > 0.0) {
				float out_r = length(n.xy);
				float a = atan(n.y, n.x);
				float ai = PI + round((a - PI) * bars / TAU) * TAU / bars;
				vec2 gap = vec2(cos(a) - cos(ai), sin(a) - sin(ai)) * out_r * half_axes;
				float t = (abs(gap.x) > abs(gap.y) ? gap.x : gap.y) / thick;
				if (length(gap) <= thick) {
					hit = vec4(metal(clamp(round_bar(t) + 0.10 * n.z, 0.0, 1.0)), 1.0);
				} else if (length(gap) <= thick + 1.0 && hit.a < 1.0) {
					hit = vec4(metal_dark * 0.30, 0.80);
				}
			}
		}
		vec2 ring = q + vec2(0.0, roof + 6.0);
		float rr = length(ring);
		if (side > 0.0 && abs(rr - 5.0) < 1.7) hit = vec4(metal(ring.x + ring.y < 0.0 ? 0.99 : 0.48), 1.0);
		if (side > 0.0 && length(q + vec2(0.0, roof)) < 3.2) hit = vec4(metal(q.x < 0.0 ? 0.85 : 0.40), 1.0);
	}
	return hit;
}

void fragment() {
	vec2 p = floor(v_world) + 0.5 - from;
	vec4 c = side_of(p, 1.0);
	if (c.a < 1.0) {
		vec4 far = side_of(p, -1.0);
		far.rgb *= 0.62;
		far.a *= 0.88;
		float a = c.a + far.a * (1.0 - c.a);
		c = vec4(a > 0.0 ? (c.rgb * c.a + far.rgb * far.a * (1.0 - c.a)) / a : vec3(0.0), a);
	}
	if (c.a <= 0.01) discard;
	COLOR = c;
}

// The wall of the Closing Cage (Decree): a ring of gilded bronze as a cathedral builds it. Pillars on plinths, pointed arches between them with
// two lancets and a rose in each, a broad band over all of it with the law's letters burning in it, and a pinnacle on every great pillar. Light
// comes up out of the cut at its feet and stands between the bars. At the end ribs close over the top. Lit from the upper left, whole art pixels.
// Drawn in pieces (LawArcade), each sorted among the houses and the people by where it stands: COLOR.r says which piece of the ring this is.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/law_bays.gdshaderinc"

uniform sampler2D sheet : filter_linear, repeat_disable;
// The middle of the ring (world px), its half width and half height on the screen.
uniform vec2 from = vec2(0.0);
uniform vec2 half_axes = vec2(300.0, 150.0);
// How far it stands out of the ground, 0 to 1.
uniform float standing = 1.0;
uniform float shiver = 0.0;
uniform float now = 0.0;
// How far round from the near side the letters burn, how hot; how high the light stands between the bars.
uniform float lit = 1.0;
uniform float heat = 1.0;
uniform float flood = 0.3;
// The ribs over the top: how high (px), and how far in they have grown.
uniform float roof = 0.0;
uniform float closed = 0.0;
// The blast at the end: its age, 0 to 1.
uniform float blast = 1.0;
// What the town's mood will make of a colour (TownMood: its light, and its saturation in w), and how far the wall holds its own against it.
uniform vec4 mood = vec4(1.0);
uniform float holds = 0.5;
varying vec2 v_world;
varying flat int piece;
varying flat vec2 v_bays;

const int PIECES = 48;
// Heights over the ground, px: where the arches spring, how high they reach at most, the band's lower and upper edge.
const float SPRING = 66.0;
const float APEX = 114.0;
const float BAND = 117.0;
const float TOP = 137.0;
const float SPIRE = 30.0;
const vec2 SHEET = vec2(640.0, 288.0);

void vertex() {
	piece = int(round(COLOR.r * 64.0));
	v_bays = bays_at(half_axes.x);
	vec2 at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	if (piece < PIECES) {
		// A piece shows only what stands between its two angles: its rectangle is drawn in to that (LawArcade's reaches past it on every side, so
		// it is never culled too soon). The four at the ring's ends also hold the pillar that stands out over the ring's width.
		float a0 = float(piece) * TAU / float(PIECES);
		float x0 = cos(a0) * half_axes.x;
		float x1 = cos(a0 + TAU / float(PIECES)) * half_axes.x;
		int end = piece % (PIECES / 2);
		float left = min(x0, x1) - (end == PIECES / 2 - 1 && piece < PIECES / 2 || piece == PIECES / 2 ? 12.0 : 2.0);
		float right = max(x0, x1) + (piece == 0 || piece == PIECES - 1 ? 12.0 : 2.0);
		// Its feet, and those of a neighbour's pillar whose half width reaches into it: near the ends of the ring they stand much lower or higher.
		vec2 k = clamp(vec2(min(abs(x0), abs(x1)) - 12.0, max(abs(x0), abs(x1)) + 12.0) / half_axes.x, 0.0, 1.0);
		vec2 feet = sqrt(1.0 - k * k) * half_axes.y;
		if (piece >= PIECES / 2) feet = -feet.yx;
		float high = feet.y - max((TOP + SPIRE) * standing + 9.0, 1.0);
		float low = feet.x + 2.0;
		at = floor(from + vec2(VERTEX.x < 0.0 ? left : right, VERTEX.y < 0.0 ? high : low)) + vec2(VERTEX.x < 0.0 ? 0.0 : 1.0, VERTEX.y < 0.0 ? 0.0 : 1.0);
		VERTEX = (at - MODEL_MATRIX[3].xy) / vec2(MODEL_MATRIX[0][0], MODEL_MATRIX[1][1]);
	}
	v_world = at;
}

vec3 bronze(float v) {
	int i = int(clamp(v, 0.0, 0.999) * 7.0);
	if (i == 0) return vec3(0.10, 0.065, 0.05);
	if (i == 1) return vec3(0.20, 0.125, 0.07);
	if (i == 2) return vec3(0.35, 0.215, 0.09);
	if (i == 3) return vec3(0.52, 0.33, 0.11);
	if (i == 4) return vec3(0.72, 0.48, 0.16);
	if (i == 5) return vec3(0.88, 0.66, 0.27);
	return vec3(1.00, 0.88, 0.55);
}

vec3 burning(float v) {
	int i = int(clamp(v, 0.0, 0.999) * 5.0);
	if (i == 0) return vec3(0.30, 0.15, 0.05);
	if (i == 1) return vec3(0.60, 0.31, 0.07);
	if (i == 2) return vec3(0.90, 0.55, 0.14);
	if (i == 3) return vec3(1.00, 0.77, 0.32);
	// (Its hottest is still gold: the town's grade takes anything paler for cloth, and greys it.)
	return vec3(1.00, 0.90, 0.53);
}

// A round shaft across `t` (-1 its left edge, 1 its right).
float round_bar(float t) {
	return clamp(0.52 + 0.44 * cos((t + 0.45) * 2.0) - 0.08 * t, 0.0, 1.0);
}

// A pointed arch over -1 to 1: x its height there (0 to 1), y its slope.
vec2 pointed(float t) {
	float k = abs(t) + 1.0;
	float s = sqrt(max(4.0 - k * k, 0.0004));
	return vec2(s, -k / s * sign(t)) / 1.7320508;
}

// How far `p` lies from an upright standing at angle `a`: x to its right, y over its foot.
vec2 at_shaft(vec2 p, float a) {
	vec2 foot = floor(vec2(cos(a), sin(a)) * half_axes) + 0.5;
	return vec2(p.x - foot.x, foot.y - p.y);
}

// The light from below on whatever stands in it.
vec3 warmed(vec3 c, float v, float up) {
	float w = floor(exp(-up * mix(0.055, 0.016, flood)) * heat * 4.0 + 0.35) / 4.0;
	return mix(c, burning(0.42 + 0.58 * v), w * 0.62);
}

vec4 wall(vec2 p, float side) {
	float under = (1.0 - standing) * (TOP + SPIRE);  // what is still in the ground
	float a = acos(clamp(p.x / half_axes.x, -1.0, 1.0));
	if (side < 0.0) a = TAU - a;
	float a_from = float(piece) * TAU / float(PIECES);
	if (a < a_from - 1e-5 || a > a_from + TAU / float(PIECES) + 1e-5) return vec4(0.0);
	vec2 way = vec2(cos(a), sin(a));
	float sn = max(abs(way.y), 0.04);
	float over = way.y * half_axes.y - p.y;
	float u = over + under;
	// Which way the face we see looks: outward on the near side, inward on the far one. The light comes from the upper left.
	float lean = 0.10 * dot(way * side, vec2(-0.75, 0.66)) - (side < 0.0 ? 0.06 : 0.0);
	vec2 bays = v_bays;
	vec3 bay = bay_of(a, bays);
	float w = (bay.y - bay.x) * 0.5 * half_axes.x;
	float t = (a - (bay.x + bay.y) * 0.5) / max((bay.y - bay.x) * 0.5, 1e-4);

	// The pillars stand in front of all the rest.
	bool first = t < 0.0;
	float g = mod(bay.z + (first ? 0.0 : 1.0), bays.x);
	float great = greatness(g, bays);
	vec2 s = at_shaft(p, first ? bay.x : bay.y);
	s.x -= floor(shiver * sin(now * 31.0 + g * 1.7) + 0.5);
	float up = s.y + under;
	if (s.y >= -0.5) {
		float thick = mix(3.5, 5.5, great);
		float wide = thick;
		float v_add = 0.0;
		if (up < 5.0) { wide += 3.0; v_add = up > 3.5 ? 0.22 : -0.06; }
		else if (up < 9.0) { wide += 1.5; v_add = up > 7.5 ? 0.18 : -0.02; }
		else if (up > SPRING - 3.0 && up < SPRING + 5.0) { wide += up > SPRING + 1.0 ? 2.5 : 1.0; v_add = up > SPRING + 3.5 ? 0.24 : -0.08; }
		else if (abs(up - 36.0) < 1.6) { wide += 1.0; v_add = up > 36.5 ? 0.2 : 0.0; }
		else if (up > BAND - 2.0 && up < TOP + 3.0) { wide += 1.5; v_add = up > TOP + 1.0 || abs(up - BAND) < 1.0 ? 0.2 : 0.0; }
		else if (up >= TOP + 3.0) {
			// The pinnacle: a spire with crockets and a burning ball on it; on the lesser ones a knob.
			float tall = mix(8.0, SPIRE, great);
			float k = (up - TOP - 3.0) / tall;
			wide = k > 1.0 ? -1.0 : (thick + 1.0) * (1.0 - k) + (great > 0.5 && mod(up, 7.0) < 2.0 && k < 0.8 ? 1.5 : 0.0);
			vec2 ball = vec2(s.x, up - TOP - 3.0 - tall);
			float bl = length(ball);
			if (great > 0.5 && bl < 3.2) return vec4(burning((ball.x - ball.y < 0.0 ? 0.95 : 0.62) * (0.4 + 0.6 * heat)), 1.0);
			if (great > 0.5 && bl < 4.2) return vec4(bronze(0.05), 0.85);
		}
		float d = abs(s.x);
		if (d <= wide) {
			float x = s.x / wide;
			float v = round_bar(x) + v_add + lean;
			// A great pillar is a bundle of shafts.
			if (great > 0.5 && wide == thick && up < TOP && (abs(s.x + 1.5) < 0.6 || abs(s.x - 2.5) < 0.6)) v -= 0.22;
			return vec4(warmed(bronze(v), clamp(v, 0.0, 1.0), up), 1.0);
		}
		if (d <= wide + 1.0 && wide > 0.0) return vec4(bronze(0.05), 0.85);
	}
	if (over < 0.0 || abs(p.x) > half_axes.x) return vec4(0.0);

	// The band with the law on it.
	if (u > BAND && u <= TOP) {
		float h = (u - BAND) / (TOP - BAND);
		float v = 0.36 + lean;
		if (u > TOP - 2.0) v = 0.93 + lean;
		else if (u > TOP - 3.0) v = 0.12;
		else if (u < BAND + 1.0) v = 0.16;
		else if (u < BAND + 3.0) v = 0.72 + lean;
		vec3 c = bronze(v);
		float round_half = abs(a - PI * 0.5);
		if (round_half > PI) round_half = TAU - round_half;
		float on = heat * step(round_half, lit * PI + 0.001);
		// The words go slowly round it.
		float at = -(a - PI * 0.5) * half_axes.x + floor(now * 5.0);
		float i = floor(at / 14.0);
		vec2 l = vec2((fract(at / 14.0) - 0.5) * 14.0 * side, (BAND + TOP) * 0.5 - u) / 13.0;
		if (abs(l.x) < 0.5 && abs(l.y) < 0.5) {
			float pick = floor(lattice(ivec2(int(i), 41)) * 15.99);
			float f = (textureLod(sheet, (vec2(pick * 32.0, 256.0) + (l + 0.5) * 32.0) / SHEET, 0.0).r - 0.5) * 24.0 * 13.0 / 32.0;
			if (f > -0.45) c = on > 0.0 ? burning((0.62 + 0.14 * f) * (0.5 + 0.5 * on)) : bronze(0.06);
			else if (f > -1.7 && on > 0.0) c = burning(0.24);
		}
		return vec4(c, 1.0);
	}
	if (u > TOP) return vec4(0.0);

	// One bay: the great arch, the plate over it, two lancets and a rose in it, bars in the lancets. Under the arches there are only the bars.
	float seen = w * sn;
	float low = SPRING - 6.0;
	if (seen > 4.0) {
		float d = -1e6;
		float d2 = -1e6;
		if (u > low) {
			float rise = min(w * 1.5, APEX - SPRING);
			vec2 arch = pointed(t);
			float curve = u - SPRING - rise * arch.x;
			float slope = rise * arch.y / seen;
			d = curve / sqrt(1.0 + slope * slope);
			if (u > SPRING && d > 1.7) {
				// The plate, pierced beside each pillar.
				vec2 eye = vec2((1.0 - abs(t)) * w - 9.0, u - BAND + 11.0);
				float e = length(eye);
				if (w > 20.0 && e < 4.6) {
					if (e > 3.4) return vec4(bronze(eye.y < 0.0 ? 0.78 : 0.10), 1.0);
				} else {
					float v = 0.30 + lean + (d < 2.8 ? -0.20 : 0.0) + (u > BAND - 1.5 ? -0.16 : 0.0);
					return vec4(warmed(bronze(v), 0.3, u), 1.0);
				}
			}
			if (u > SPRING && abs(d) <= 1.7) {
				float v = (d > 0.6 ? 0.86 : (d > -0.7 ? 0.62 : 0.30)) + (t < 0.0 == side > 0.0 ? -0.10 : 0.06) + lean;
				return vec4(warmed(bronze(v), v, u), 1.0);
			}
		}
		if (seen > 9.0) {
			if (u > low) {
				float rise2 = min(w * 0.72, 26.0);
				vec2 lancet = pointed((abs(t) - 0.5) * 2.0);
				float slope2 = rise2 * lancet.y * 2.0 / seen;
				d2 = (u - low - rise2 * lancet.x) / sqrt(1.0 + slope2 * slope2);
				if (abs(d2) < 1.1) return vec4(warmed(bronze((d2 > 0.0 ? 0.80 : 0.44) + lean), 0.6, u), 1.0);
				float r_rose = min(w * 0.30, 9.5);
				vec2 rose = vec2(t * w, u - low - rise2 - r_rose * 0.62);
				float e = length(rose);
				if (r_rose > 5.0 && e < r_rose + 1.1 && d < -1.7) {
					if (e > r_rose - 1.1) return vec4(bronze((rose.x * side + rose.y > 0.0 ? 0.62 : 0.86) + lean), 1.0);
					// Six petals of glass round a heart, leaded.
					float leaf = abs(sin(atan(rose.y, rose.x) * 3.0));
					if (e > 2.4 && leaf * e < 1.3) return vec4(bronze(0.34 + lean), 1.0);
					return vec4(burning(e < 2.4 ? 0.95 : 0.50 + 0.30 * leaf + 0.15 * flood), 0.45 + 0.45 * heat * step(0.01, lit));
				}
			}
			float mid_a = (bay.x + bay.y) * 0.5;
			if (u < low + 4.0) {
				vec2 m = at_shaft(p, mid_a);
				if (abs(m.x) <= 1.6) return vec4(warmed(bronze(round_bar(m.x / 1.8) + lean), 0.7, u), 1.0);
			}
			if (d2 < 0.0) {
				vec2 b = at_shaft(p, mid_a + (bay.y - bay.x) * 0.25 * sign(t));
				if (abs(b.x) <= 1.0) return vec4(warmed(bronze((b.x < 0.5 ? 0.74 : 0.36) + lean), 0.6, u), 1.0);
			}
		}
	}
	// The light that stands between the bars, in shafts; in the blast it fills all of it.
	float full = 1.0 - smoothstep(0.35, 0.9, blast);
	if (flood > 0.0 && standing > 0.2 && (full > 0.0 || over < (BAND - 3.0) * flood * 1.31)) {
		float col = floor(p.x * 0.5);
		float reach = (BAND - 3.0) * mix(flood * (0.50 + 0.80 * vnoise(vec2(col * 0.21 + 3.0, floor(now * 7.0) / 7.0 * 0.55))), 3.0, full);
		float k = over / max(reach, 1.0);
		if (k < 1.0) {
			float tone = floor((1.0 - k) * 4.0 + 0.6) / 4.0;
			float most = mix(0.40, side > 0.0 ? 0.62 : 0.80, flood);
			return vec4(burning(0.48 + 0.50 * max(tone, full)), max((0.10 + most * tone) * heat, full * (side > 0.0 ? 0.55 : 0.90)));
		}
	}
	return vec4(0.0);
}

// The ribs that close over the top, `side` 1 the near half of them, and the crown that ends them.
vec4 ribs(vec2 p, float side) {
	if (roof < 2.0 || closed <= 0.0 || standing < 0.02) return vec4(0.0);
	float under = (1.0 - standing) * (TOP + SPIRE);
	vec2 q = vec2(p.x, p.y + TOP - under);
	if (side > 0.0 && closed >= 1.0) {
		vec2 c = vec2(q.x, -q.y - roof);
		float len = length(c - vec2(0.0, 5.0));
		if (len < 5.0) return vec4(burning(c.x - c.y < -5.0 + 2.0 ? 0.97 : 0.70), 1.0);
		if (len < 6.2) return vec4(bronze(0.05), 0.9);
		// Its spire, and the four rays on it.
		if (c.y > 9.0 && c.y < 34.0 && abs(c.x) < 2.6 * (1.0 - (c.y - 9.0) / 25.0) + 0.5) return vec4(bronze(c.x < 0.0 ? 0.97 : 0.62), 1.0);
		vec2 star = abs(c - vec2(0.0, 27.0));
		if (star.x + star.y * 0.4 < 9.0 && star.y < 1.1 && star.x < 8.0) return vec4(burning(0.98), 1.0);
	}
	float tall = length(vec2(half_axes.y, roof));
	float nx = q.x / half_axes.x;
	float v = -q.y / tall;
	float ww = 1.0 - nx * nx - v * v;
	if (ww <= 0.0) return vec4(0.0);
	float w = sqrt(ww) * side;
	float c = roof / tall;
	float s = half_axes.y / tall;
	vec3 n = vec3(nx, c * w - s * v, s * w + c * v);
	if (n.z <= 0.0) return vec4(0.0);
	float out_r = length(n.xy);
	if (out_r < 1.0 - closed) return vec4(0.0);
	vec2 bays = v_bays;
	float a = atan(n.y, n.x);
	if (a < 0.0) a += TAU;
	vec3 bay = bay_of(a, bays);
	float ai = a - bay.x < bay.y - a ? bay.x : bay.y;
	vec2 gap = vec2(cos(a) - cos(ai), sin(a) - sin(ai)) * out_r * half_axes;
	float d = length(gap);
	float x = abs(gap.x) > abs(gap.y) ? gap.x : gap.y;
	if (d <= 2.6) return vec4(bronze(round_bar(x / 2.6) + 0.12 * n.z - (side < 0.0 ? 0.25 : 0.0)), 1.0);
	if (d <= 3.6) return vec4(bronze(0.05), 0.85);
	return side < 0.0 ? vec4(burning(0.75 + 0.2 * n.z), 0.55 * heat * flood) : vec4(burning(0.6 + 0.3 * n.z), 0.22 * heat * flood);
}

// The blast: a pillar of light that stands in the closed shrine, behind its near wall, and goes up and away.
vec4 pillar_of_light(vec2 p) {
	if (blast >= 1.0) return vec4(0.0);
	float u = half_axes.y - p.y;
	float high = 560.0;
	float gone = smoothstep(0.45, 1.0, blast) * high;
	if (u < gone || u > high) return vec4(0.0);
	float open = blast < 0.10 ? blast / 0.10 : 1.0 - 0.80 * smoothstep(0.15, 0.95, blast);
	float edge = (vnoise(vec2(floor(u / 4.0) * 0.30 - now * 24.0, p.x > 0.0 ? 3.0 : 9.0)) - 0.5) * 6.0;
	float wide = half_axes.x * mix(0.92, 0.42, smoothstep(0.0, 240.0, u)) * open + edge * open;
	float k = abs(p.x) / max(wide, 0.5);
	// It frays towards the top and at its lower end.
	float torn = vnoise(vec2(p.x * 0.20, u * 0.014 - now * 5.0)) + min(min((high - u) / 210.0, (u - gone) / 60.0 + (gone > 0.0 ? 0.0 : 1.0)), 1.0) - 0.98;
	if (k > 1.75 || torn < 0.0) return vec4(0.0);
	if (k > 1.0) return vec4(burning(0.55), k < 1.35 ? 0.34 : 0.16);
	return vec4(burning(k < 0.55 ? 0.99 : (k < 0.80 ? 0.79 : 0.55)), k < 0.80 ? 1.0 : 0.80);
}

void fragment() {
	vec2 p = floor(v_world) + 0.5 - from;
	vec4 c;
	if (piece < PIECES) c = wall(p, piece * 2 < PIECES ? 1.0 : -1.0);
	else if (piece == PIECES) c = ribs(p, 1.0);
	else if (piece == PIECES + 1) c = ribs(p, -1.0);
	else c = pillar_of_light(p);
	if (c.a <= 0.01) discard;
	// A holy thing keeps its own gold under a dark sky: what the mood will take from it is given back beforehand.
	vec3 own = c.rgb / max(mood.rgb, vec3(0.25));
	float lum = dot(own, vec3(0.299, 0.587, 0.114));
	own = max(vec3(lum) + (own - lum) / max(mood.w, 0.4), vec3(0.0));
	// (No channel runs into its end before the others, or gold turns to lemon.)
	own /= max(1.0, max(own.r, max(own.g, own.b)));
	c.rgb = mix(c.rgb, own, holds);
	COLOR = c;
}

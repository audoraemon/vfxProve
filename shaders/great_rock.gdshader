// A great rock (Windfall's meteor, and the boulder it leaves): a solid cut by eighteen planes, so its faces and its outline turn as a real stone's do. Light from the
// upper left, molten veins that cool to dark cracks. Flying (foot 0), or lying sunk in broken stone (foot 1). Quad round the rock's middle, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform float radius_px = 32.0;
uniform mat3 turn = mat3(1.0);
// 1 molten .. 0 cold.
uniform float heat = 1.0;
// The way it flies: that side burns (screen x, y down, z toward the eye).
uniform vec3 lead = vec3(0.0, 0.8, 0.3);
uniform float foot = 0.0;
uniform float seed = 0.0;
varying vec2 v_world;
varying vec2 v_mid;

const int PLANES = 18;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_mid = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

vec3 stone_tone(int i) {
	if (i <= 0) return vec3(0.115, 0.095, 0.105);
	if (i == 1) return vec3(0.190, 0.160, 0.165);
	if (i == 2) return vec3(0.285, 0.245, 0.235);
	if (i == 3) return vec3(0.370, 0.325, 0.310);
	if (i == 4) return vec3(0.465, 0.415, 0.390);
	return vec3(0.570, 0.520, 0.480);
}

void fragment() {
	vec2 s = floor(v_world) + 0.5 - floor(v_mid);
	if (foot > 0.5) s.y += floor(radius_px * 0.42);  // (its place is the middle of the ground it lies on)
	vec2 p = s / radius_px;
	vec4 col = vec4(0.0);
	// The solid along this line of sight: the nearest face that looks this way, cut off by the nearest that looks away.
	float front = 9.0;
	float second = 9.0;
	float back = -9.0;
	vec3 face = vec3(0.0, 0.0, 1.0);
	int which = 0;
	// The same for the four neighbours: a pixel with a neighbour outside is the outline.
	vec4 front_by = vec4(9.0);
	vec4 back_by = vec4(-9.0);
	for (int i = 0; i < PLANES; i++) {
		float up = 1.0 - (float(i) + 0.5) * 2.0 / float(PLANES);
		float a = float(i) * 2.39996 + seed + (lattice(ivec2(i, 3 + int(seed * 7.0))) - 0.5) * 0.7;
		float flat_r = sqrt(max(1.0 - up * up, 0.0));
		vec3 n = turn * vec3(flat_r * cos(a), flat_r * sin(a), up);
		float d = 0.76 + 0.20 * lattice(ivec2(i, 11 + int(seed * 7.0)));
		if (foot > 0.5) d *= mix(1.0, 0.86, abs(n.y));
		float deep = abs(n.z) < 0.001 ? 0.001 : n.z;
		float z = (d - dot(n.xy, p)) / deep;
		vec4 z_by = vec4(z) - vec4(n.x, -n.x, n.y, -n.y) / (radius_px * deep);
		if (n.z > 0.0) {
			front_by = min(front_by, z_by);
			if (z < front) {
				second = front;
				front = z;
				face = n;
				which = i;
			} else if (z < second) {
				second = z;
			}
		} else {
			back = max(back, z);
			back_by = max(back_by, z_by);
		}
	}
	bool in_rock = front > back && front < 8.0;
	// Where it lies, the ground closes over its foot in a broken line.
	float sunk = 0.50 + 0.22 * sqrt(max(1.0 - p.x * p.x, 0.0)) + 0.05 * (vnoise(vec2(s.x * 0.23, seed)) - 0.5);
	if (foot > 0.5 && p.y > sunk) in_rock = false;
	if (in_rock) {
		vec3 q = transpose(turn) * vec3(p, front);
		// The grain lies on the face itself, or it would run in streaks where a face falls away.
		vec3 own = abs(transpose(turn) * face);
		vec2 on = own.z > max(own.x, own.y) ? q.xy : (own.x > own.y ? q.yz : q.xz);
		float grain = vnoise(on * 7.0 + float(which) * 3.0);
		float fine = vnoise(on * 17.0 + float(which) * 5.0);
		float lit = 0.40 + 0.52 * dot(face, normalize(vec3(-0.52, -0.70, 0.50))) + (grain - 0.5) * 0.24 + (fine - 0.5) * 0.13;
		// The corner between two faces catches the light, or is chipped dark.
		float corner = (second - front) * radius_px;
		if (corner < 1.6) lit += 0.13 * sign(-face.y + 0.1);
		if (foot > 0.5) lit -= 0.28 * smoothstep(0.26, 0.0, sunk - p.y);
		vec3 c = stone_tone(int(clamp(lit, 0.0, 0.99) * 6.0));
		// Pits.
		if (fine < 0.20 && grain < 0.52) c *= 0.66;
		// Veins: melt while it is hot, dark cracks after.
		float v1 = abs(vnoise(q.xy * 2.6 + vec2(q.z * 2.1, seed + 2.0)) - 0.5);
		float v2 = abs(vnoise(q.yz * 2.9 + vec2(seed + 9.0, q.x * 2.3)) - 0.5);
		float vein = min(v1, v2 * 1.25);
		float wide = 0.020 + 0.030 * heat;
		float beat = 0.85 + 0.15 * vnoise(vec2(u_time * 5.0, seed));
		float burn = clamp(dot(face, normalize(lead)), 0.0, 1.0) * heat * (foot > 0.5 ? 0.0 : 1.0);
		if (vein < wide) {
			float core = 1.0 - vein / wide;
			c = heat > 0.06 ? mix(c * 0.4, fire_tone((0.34 + 0.50 * core) * mix(0.55, 1.0, heat) * beat), smoothstep(0.02, 0.30, heat)) : c * 0.42;
		} else if (vein < wide * 2.2 && heat > 0.15) {
			c = mix(c, vec3(0.52, 0.17, 0.07), 0.50 * heat);
		}
		// The side that meets the air glows red, brightest at its leading faces.
		float glow = burn * (0.75 + 0.5 * grain);
		if (glow > 1.02) c = mix(c, vec3(0.98, 0.55, 0.12), 0.62);
		else if (glow > 0.84) c = mix(c, vec3(0.86, 0.32, 0.07), 0.50);
		else if (glow > 0.62) c = mix(c, vec3(0.55, 0.16, 0.06), 0.42);
		if (any(lessThan(front_by, back_by))) c = mix(vec3(0.085, 0.065, 0.085), vec3(0.24, 0.07, 0.04), burn > 0.3 ? 0.8 : 0.0);
		col = vec4(c, 1.0);
	} else if (foot > 0.5) {
		// The broken stone heaped about it, back to front; its shadow falls to the lower right.
		vec2 ground = vec2(p.x, (p.y - 0.42) * 2.0);
		for (int i = 0; i < 26; i++) {
			float share = (float(i) + 0.5) / 26.0;
			float side = lattice(ivec2(i, 41)) < 0.5 ? -1.0 : 1.0;
			float a = -1.5708 + side * share * 3.1416;
			float far = 0.94 + 0.34 * lattice(ivec2(i, 43 + int(seed * 7.0)));
			vec2 at = vec2(cos(a), sin(a) * 0.5) * far + vec2(0.0, 0.42);
			float big = 0.05 + 0.11 * lattice(ivec2(i, 47 + int(seed * 7.0)));
			vec2 o = (p - at) / big;
			float bent = 0.35 * (lattice(ivec2(i, 53)) - 0.5);
			float edge = max(abs(o.x + bent * o.y) * 0.80 + abs(o.y) * 0.62, abs(o.y) * 1.12);
			if (edge < 1.0) {
				float t = 0.52 - 0.34 * o.y - 0.26 * o.x + 0.2 * (lattice(ivec2(i, 59)) - 0.5);
				if (o.y > 0.55) t = 0.12;
				vec3 warm = stone_tone(int(clamp(t, 0.0, 0.99) * 6.0)) * vec3(1.10, 1.03, 0.94);
				col = vec4(mix(warm, vec3(0.62, 0.22, 0.08), 0.35 * heat * step(at.y, 0.60)), 1.0);
			}
		}
		if (col.a < 0.5) {
			float r = length(ground);
			float torn = r + 0.22 * (vnoise(s * 0.16 + seed) - 0.5);
			float shade = length((ground - vec2(0.30, 0.22)) * vec2(0.86, 0.94));
			if (torn < 1.02) col = vec4(0.10, 0.075, 0.065, 0.80);
			else if (torn < 1.22) col = vec4(0.17, 0.13, 0.10, 0.45);
			if (shade < 1.12) col = vec4(mix(col.rgb, vec3(0.05, 0.045, 0.09), 0.6), max(col.a, 0.46));
		}
	}
	if (col.a <= 0.012) discard;
	COLOR = col;
}

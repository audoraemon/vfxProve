// Solar column: a wide pillar of sunfire standing on an iso ellipse. A white-hot heart, sheets and threads of fire pouring
// down round it, a torn edge of flame, and a foot where the fire rolls out over the ground. UV.x across, UV.y down
// (0 = the sky). The quad reaches `foot` of its height below the ellipse's centre line, and the pillar ends on the
// ellipse's near arc. Everything is cut into whole art pixels (size_px) and hard tones.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform vec2 size_px = vec2(200.0, 600.0);
// The quad's width over the pillar's own: room for the flames at its edge.
uniform float span = 1.0;
// 0..1: how far the pillar has opened, from a needle to its whole width.
uniform float intensity = 1.0;
uniform float foot = 0.08;
// How fast the fire pours down.
uniform float flow = 3.0;
uniform float seed = 0.0;

// Eight tones of fire, from the smoky edge to the heart. The last is GLARE (TownGrade): the night leaves it white-hot.
vec4 fire(int i) {
	if (i == 1) return vec4(0.46, 0.11, 0.03, 0.55);
	if (i == 2) return vec4(0.70, 0.20, 0.04, 0.92);
	if (i == 3) return vec4(0.89, 0.36, 0.06, 1.0);
	if (i == 4) return vec4(0.98, 0.55, 0.12, 1.0);
	if (i == 5) return vec4(1.00, 0.73, 0.26, 1.0);
	if (i == 6) return vec4(1.00, 0.87, 0.50, 1.0);
	return vec4(1.00, 0.98, 0.86, 1.0);
}

void fragment() {
	if (intensity <= 0.001) discard;
	float t = u_time * flow;
	vec2 px = floor(UV * size_px);
	float x = ((px.x + 0.5) / size_px.x - 0.5) * 2.0 * span;
	float side = sign(x);
	float w = clamp(intensity, 0.03, 1.0);
	// Art pixels over the ellipse's centre line; under it (< 0) the near half of the ground ellipse.
	float up = (1.0 - foot) * size_px.y - px.y;
	float rise = max(up, 0.0) / 30.0;
	float flare = 1.0 + 0.20 * exp(-rise * rise) * w;
	float d = abs(x) / (w * flare);
	// Tongues of flame torn off the edge, long ones and quick small ones.
	float tongue = vnoise(vec2(side * 7.0 + seed, px.y * 0.026 - t * 0.75)) * 0.60
		+ vnoise(vec2(side * 3.0 + seed, px.y * 0.085 - t * 2.0)) * 0.40;
	d += (tongue - 0.42) * 0.34 * smoothstep(0.25, 1.0, d);
	if (d >= 1.0) discard;
	if (up < 0.0) {
		float arc = sqrt(max(1.0 - d * d, 0.0)) * (0.90 + 0.22 * vnoise(vec2(x * 8.0 + seed, t * 1.3)));
		if (-up / (foot * size_px.y) > arc) discard;
	}

	// Broad sheets, then threads, then grain, all stretched along the fall.
	float sheet = fbm(vec2(x * 4.5 + seed * 3.1, px.y * 0.0085 - t * 0.55));
	float thread = vnoise(vec2(px.x * 0.17 + seed, px.y * 0.020 - t * 1.5));
	float grain = vnoise(vec2(px.x * 0.46, px.y * 0.050 - t * 2.9));
	float heat = 0.98 * pow(1.0 - d, 0.62) + (sheet - 0.44) * 0.95 + (thread - 0.5) * 0.30 + (grain - 0.5) * 0.16;
	// The heart never breaks up; threads of fire cross its edge.
	float heart = smoothstep(0.42, 0.08, d + (thread - 0.5) * 0.24 + (sheet - 0.45) * 0.4);
	heat = mix(heat, 0.955 + (thread - 0.5) * 0.24 + (grain - 0.5) * 0.10, heart);
	// The fire lands: brightest along the near rim of the ground ellipse.
	float over = (up + foot * size_px.y * sqrt(max(1.0 - d * d, 0.0))) / 26.0;
	heat += 0.20 * exp(-over * over) * (0.5 + grain);
	heat *= 1.0 - 0.06 * step(0.7, hash21(vec2(floor(u_time * 24.0), 4.2)));
	// Out of the sky: nothing at the very top, whole a little way down.
	heat *= smoothstep(0.0, 0.22, UV.y);
	heat *= 0.55 + 0.45 * intensity;
	int i = int(clamp(floor(heat * 7.0 + 0.45 + (bayer4(px) - 0.5) * 0.6), 0.0, 7.0));
	if (i <= 0) discard;
	COLOR = fire(i);
}

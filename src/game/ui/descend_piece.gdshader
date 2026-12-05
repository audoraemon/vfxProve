shader_type canvas_item;
// Descend transition (DescendTransition), art-direction pass A: one torn piece of a painted cloud layer. The node draws the layer (a region
// of it) where the piece flies, and this mask keeps only the piece's own pixels, chosen in the texture's uv, so the pieces fit back
// together exactly at rest and no new art is painted:
// - axis 0: a band across y (the cover walls torn into top, middle and bottom), axis 1: a band across x (the far band broken into puffs),
//   between `lo` and `hi` with a ragged cut (`rag`, `seed`); a band at 0 or 1 runs to the texture's edge;
// - axis 2: a ragged blob round `blob_c` with radii `blob_r` (a shredded puff of the walls);
// - `side` -1 keeps the left of the seam (the ragged line the walls rip along, DescendTransition.seam_x()), 1 its right, 0 both;
// - `strip` 1 keeps only the torn edge (the pixels within `strip_w` of the seam: the wisps that lag and curl), 0 everything but it, -1 both.
// The mask is taken on the texel grid (hard cut, one art pixel), as the art is drawn with nearest filtering.

uniform vec2 tex_px = vec2(1056.0, 594.0);
uniform int axis = 0;
uniform float lo = 0.0;
uniform float hi = 1.0;
uniform float rag = 0.035;
uniform float seed = 0.0;
uniform float side = 0.0;
uniform float seam_rag = 0.012;
uniform float strip = -1.0;
uniform float strip_w = 0.035;
uniform vec2 blob_c = vec2(0.5, 0.5);
uniform vec2 blob_r = vec2(0.08, 0.12);
uniform float seam_noise = 0.014;

// An integer hash to 0..1 (as DescendTransition._hash1(), bit for bit), and value noise from it: torn edges, not smooth curves.
float hash1(int i) {
	uint x = uint(i) * 747796405u + 2891336453u;
	x = ((x >> ((x >> 28u) + 4u)) ^ x) * 277803737u;
	x = (x >> 22u) ^ x;
	return float(x) / 4294967295.0;
}

float vnoise(float t) {
	float f = floor(t);
	return mix(hash1(int(f)), hash1(int(f) + 1), smoothstep(0.0, 1.0, t - f));
}

// A rough edge: a value-noise wobble plus a fine step every few texels.
float rough(float t, int salt) {
	return (vnoise(t * 30.0 + float(salt) * 13.0) - 0.5) + 0.5 * (hash1(int(floor(t * 150.0)) + salt * 1009) - 0.5);
}

float cut(float along, float at) {
	return at + rag * (0.55 * sin(along * 17.0 + seed + at * 9.0) + 0.3 * sin(along * 41.0 + seed * 1.7 + at * 5.0)
		+ 0.6 * rough(along, int(at * 100.0) + int(seed * 10.0)));
}

// The seam the walls rip along, in uv x at height v (as DescendTransition.seam_x()).
float seam_x(float v) {
	return 0.5 + seam_rag * (0.6 * sin(v * 23.0 + 1.1) + 0.4 * sin(v * 57.0 + 0.3)) + seam_noise * rough(v, 7);
}

void fragment() {
	vec2 uv = (floor(UV * tex_px) + 0.5) / tex_px;
	float keep = 1.0;
	if (axis == 2) {
		vec2 d = (uv - blob_c) / blob_r;
		float a = atan(d.y, d.x);
		float r = 1.0 + 0.16 * sin(a * 5.0 + seed) + 0.09 * sin(a * 11.0 + seed * 2.3) + 0.25 * rough(a * 0.15 + 2.0, int(seed * 10.0));
		keep = step(length(d), r);
	} else {
		float along = axis == 0 ? uv.x : uv.y;
		float across = axis == 0 ? uv.y : uv.x;
		float a0 = lo <= 0.0 ? -1.0 : cut(along, lo);
		float a1 = hi >= 1.0 ? 2.0 : cut(along, hi);
		keep = step(a0, across) * step(across, a1 - 0.0001);
	}
	float dx = uv.x - seam_x(uv.y);
	if (side != 0.0) {
		keep *= step(0.0, dx * side);
	}
	if (strip >= 0.0) {
		float w = strip_w * (1.0 + 0.35 * sin(uv.y * 31.0 + side * 2.0) + 0.9 * rough(uv.y, 20 + int(side * 3.0)));
		float edge = step(abs(dx), w);
		keep *= strip > 0.5 ? edge : 1.0 - edge;
	}
	COLOR.a *= keep;
}

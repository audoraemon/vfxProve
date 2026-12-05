shader_type canvas_item;
// Descend transition (DescendTransition), art-direction pass A: one piece of the painted far cloud band -- a far puff at its own depth, a
// mist puff, or the shape of a cloud's shadow on the town. The node draws the band (a region of it) where the piece goes, and this mask
// keeps only the piece's own pixels: a band across x (`axis` 1) or y (`axis` 0) between `lo` and `hi`, with a ragged cut (`rag`, `seed`;
// neighbours share their seed, so their cuts match); a band at 0 or 1 runs to the texture's edge. The mask is taken on the texel grid
// (hard cut, one art pixel), as the art is drawn with nearest filtering.

uniform vec2 tex_px = vec2(1056.0, 594.0);
uniform int axis = 1;
uniform float lo = 0.0;
uniform float hi = 1.0;
uniform float rag = 0.035;
uniform float seed = 0.0;

// An integer hash to 0..1, and value noise from it: rough cuts, not smooth curves.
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

void fragment() {
	vec2 uv = (floor(UV * tex_px) + 0.5) / tex_px;
	float along = axis == 0 ? uv.x : uv.y;
	float across = axis == 0 ? uv.y : uv.x;
	float a0 = lo <= 0.0 ? -1.0 : cut(along, lo);
	float a1 = hi >= 1.0 ? 2.0 : cut(along, hi);
	COLOR.a *= step(a0, across) * step(across, a1 - 0.0001);
}

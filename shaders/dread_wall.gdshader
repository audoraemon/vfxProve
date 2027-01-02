// Dread of the Dark's wall (VRG1; redrawn 2027-01-01 as heaped black smoke): every tongue of every pillar of one half of the wall is one instance
// of a unit strip (UV.x -1 left .. 1 right; UV.y the rung's share of the height, -1 for the soft foot below the ground line), drawn as one
// MultiMesh. The strip only makes room; the smoke's shape, its billows lit from the upper left and its torn edge are worked out for each art pixel
// from the instance's data:
//   INSTANCE_CUSTOM: x the tongue's phase, y when its pillar starts to rise (the shade's clock), z the pillar's full height (px),
//                    w its width (px) + 1000 x its kind (0 the low heap at the foot, 1 the left tongue, 2 the middle one, 3 the right).
//   COLOR (the instance's): its alpha is how dense the tongue is.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"

uniform float clock = 0.0;
// How much of the look shows (the shade's strength once lifted, else 1).
uniform float shown = 1.0;

const float RISE = 0.45;
const float FOOT = 6.0;
// How much wider and taller the strip is than the smoke, for its torn edge.
const float ROOM = 1.45;

varying vec2 v_at;
varying flat vec4 v_own;

void vertex() {
	float sp = INSTANCE_CUSTOM.x;
	float kind = floor(INSTANCE_CUSTOM.w / 1000.0 + 0.001);
	float w0 = INSTANCE_CUSTOM.w - kind * 1000.0;
	float up = smoothstep(0.0, 1.0, clamp((clock - INSTANCE_CUSTOM.y) / RISE, 0.0, 1.0)) * shown;
	float tall = INSTANCE_CUSTOM.z * up;
	float w = w0 * (0.7 + 0.3 * up);
	float wide = w * 0.78;
	float hi = tall;
	float xoff = 0.0;
	if (kind < 0.5) {
		// No two heaps alike, and wide enough to run into each other.
		wide = w * (1.75 + 0.45 * sin(sp * 5.3));
		hi = tall * (0.34 + 0.10 * sin(sp * 7.9)) + (6.0 + 3.0 * sin(sp * 3.1)) * up;
	} else if (kind < 1.5) {
		hi = tall * (0.62 + 0.30 * (0.5 + 0.5 * sin(clock * 0.9 + sp)));
		xoff = -w * 0.30;
	} else if (kind < 2.5) {
		wide = w * 0.92;
		hi = tall * (0.92 + 0.08 * sin(clock * 1.3 + sp - 2.1));
	} else {
		hi = tall * (0.62 + 0.30 * (0.5 + 0.5 * sin(clock * 1.5 + sp)));
		xoff = w * 0.30;
	}
	VERTEX = vec2(UV.x * wide * 0.5 * ROOM + xoff, UV.y < 0.0 ? FOOT : -hi * 1.15 * UV.y);
	v_at = vec2(VERTEX.x - xoff, -VERTEX.y);
	v_own = vec4(max(wide * 0.5, 1.0), max(hi, 1.0), sp, COLOR.a * up);
}

void fragment() {
	vec2 at = floor(v_at) + 0.5;
	float ph = v_own.z;
	float q = clamp(at.y / v_own.y, 0.0, 1.3);
	// It leans and curls as it climbs, and never stands still.
	float lean = 5.0 * sin(clock * 1.1 + ph + q * 2.7) * q * q;
	float wide = v_own.x * (1.0 - pow(min(q, 1.0), 2.4)) * (0.86 + 0.22 * sin(clock * 1.7 + ph + q * 6.0));
	float rag = (vnoise(vec2(at.x * 0.16 + ph * 7.0, at.y * 0.16 - clock * 1.5)) - 0.5) * 7.0 + (vnoise(vec2(at.x * 0.42 - ph * 3.0, at.y * 0.42 - clock * 3.2)) - 0.5) * 3.0;
	float e = wide - abs(at.x - lean) + rag * (0.5 + 0.5 * q) - max(-at.y - 1.0, 0.0) * 1.6;
	float a = 0.0;
	if (e > 0.0) a = 0.34;
	if (e > 1.4) a = 0.66;
	if (e > 3.0) a = 1.0;
	if (q > 0.72) a *= 0.72;
	// Heaps that roll upward; the foot lies in its own shade.
	float light = billow_light(vec2(at.x - lean + ph * 41.0, at.y - clock * 9.0 + ph * 17.0));
	float lit = clamp(light * (0.62 + 0.52 * q) - 0.06 + 0.07 * clamp(-at.x / v_own.x, -1.0, 1.0), 0.0, 1.0);
	a *= v_own.w;
	if (a <= 0.02) discard;
	COLOR = vec4(dark_tone(lit), a);
}

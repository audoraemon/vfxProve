// The dark ground the Veil leaves where it lands (Dusk): a light shade over the stones, the Dark of living_shadow.gdshaderinc at its thinnest,
// with a torn edge that creeps and shade in the joints round it. One quad for each patch, all in one batch: the quad's colour carries the
// patch's radius (/ 32), its seed (/ 64) and how much of it shows. On the ground plane, under the people.
shader_type canvas_item;
render_mode blend_mul, unshaded;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"
#include "res://shaders/stones.gdshaderinc"

// Ground units of room round the patch for its edge (Dusk.ROOM).
uniform float room = 0.7;
varying vec2 v_world;
varying flat vec3 v_patch;
varying vec2 v_ground;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_ground = VERTEX;
	v_patch = vec3(COLOR.r * 32.0, COLOR.g * 64.0, COLOR.b);
}

void fragment() {
	float r = v_patch.x;
	float seed = v_patch.y;
	float shown = v_patch.z;
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * (r + room);
	float d = length(g);
	float size = clamp(r / 3.2, 0.4, 1.0);
	// Its edge wanders little round the true circle: the player reads the patch off it.
	float torn = dark_torn(g / size, g / max(d, 0.001), seed, TIME * 0.05) * size * 0.7;
	float e = (r - d) + torn - (1.0 - shown) * 1.1 * size;
	float a = 0.0;
	if (e > 0.0) a = 0.20;
	if (e > 0.14) a = 0.34;
	if (e > 0.42 * size) a = 0.46;
	if (e > 1.60 * size) a = 0.52;
	if (a <= 0.0 && on_stones(v_ground)) a = dark_joint(g, e / size, stone_at(g * 2.5 + seed).z, seed) * 0.5;
	a *= floor(shown * 6.0 + 0.5) / 6.0;
	if (a <= 0.0) discard;
	COLOR = vec4(dark_left(a), 1.0);
}

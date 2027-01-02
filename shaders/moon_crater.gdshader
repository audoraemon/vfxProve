// The craters the closed dark leaves in the dead earth (MoonCraters): a lip of thrown-up clods, a steep wall of earth, and the Dark still standing
// in the bottom, turning slowly. Lit from the upper left: the lip is bright on that side outside and on the far side inside. One quad for each
// crater, all in one batch: the quad's colour carries its radius (/ 8) and its seed (/ 64). On the ground plane, whole art pixels, flat tones.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/living_shadow.gdshaderinc"

// Ground units of room round the crater's radius for its thrown earth (MoonCraters.ROOM).
uniform float room = 0.7;
varying vec2 v_world;
varying flat vec2 v_own;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_own = vec2(COLOR.r * 8.0, COLOR.g * 64.0);
}

void fragment() {
	float r = v_own.x;
	float seed = v_own.y;
	vec2 g = (ART_UV(UV, v_world) - 0.5) * 2.0 * (r + room);
	float d = length(g);
	vec2 dir = g / max(d, 0.001);
	vec3 clod = stone_at(g * 3.1 + seed);
	float own = lattice(ivec2(floor(clod.xy * 1.0)) + ivec2(3, 11));
	// The lip slumps in and out.
	float at = d - r * 0.10 * (vnoise(dir * 2.3 + seed) - 0.5) * 2.0 - 0.10 * (own - 0.5);
	float rho = at / r;
	// Which side faces the light: screen upper left is the ground's -x.
	float side = -dir.x;
	vec3 col = vec3(0.0);
	float a = 1.0;
	if (rho > 1.0) {
		// Clods thrown out over the earth, fewer the further out.
		float far = (at - r) / room;
		if (far > 0.20 && own < far * 1.15) discard;
		float lit = 0.46 + 0.34 * side + 0.16 * (own - 0.5) + (clod.z < 0.09 ? -0.24 : 0.0);
		col = mix(vec3(0.085, 0.066, 0.060), vec3(0.420, 0.345, 0.275), floor(clamp(lit, 0.0, 1.0) * 5.0 + 0.5) / 5.0);
		a = far > 0.62 ? 0.66 : 1.0;
	} else if (rho > 0.60) {
		// The wall: layers of earth, in the shade on the near side of the light, darker all the way down.
		float down = (1.0 - rho) / 0.40;
		float band = vnoise(vec2(down * 5.0 + 0.8 * vnoise(dir * 5.0 + seed), seed)) - 0.5;
		float lit = 0.40 - 0.34 * side + 0.22 * band + 0.10 * (own - 0.5) - 0.30 * down;
		if (rho > 0.95) lit += 0.16;
		col = mix(vec3(0.028, 0.024, 0.032), vec3(0.330, 0.250, 0.190), floor(clamp(lit, 0.0, 1.0) * 5.0 + 0.5) / 5.0);
		// The Dark laps up the wall.
		float e = (0.80 - rho) * r + 0.30 * (vnoise(g * 2.1 + vec2(seed, TIME * 0.18)) - 0.35);
		if (e > 0.0) col = mix(col, DARK, e > 0.16 ? 0.92 : 0.58);
	} else {
		float in_by = smoothstep(0.60, 0.30, rho);
		col = dark_tone(dark_whirl(g, TIME * 0.02 + seed, max(r * 0.42, 0.5)) * (0.34 + 0.50 * in_by));
	}
	COLOR = vec4(col, a);
}

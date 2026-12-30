// Additive light pool: dithered radial falloff that brightens whatever is underneath.
// On the ground plane it projects to an iso ellipse; in screen space it is a round bloom.
shader_type canvas_item;
render_mode blend_add;
#include "res://shaders/common.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0, 0.5, 0.15, 1.0);
uniform float intensity = 1.0;
uniform float falloff = 1.8;
uniform float flicker = 0.0;
// A permanent glow (a torch's, a lamp's) keeps its own time: the shader's TIME, offset by where it stands so no two
// flicker together, instead of a u_time fed every frame (QuadFx.run_on_shader_clock()).
uniform bool shader_clock = false;
// A power's light: many fine steps on whole art pixels, their edges broken by the paving, in place of few wide dotted ones. A lamp's stays as it is.
uniform bool soft = false;
varying float v_phase;
varying vec2 v_world;

void vertex() {
	vec2 at = MODEL_MATRIX[3].xy;
	v_phase = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453) * 64.0;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = ((soft ? ART_UV(UV, v_world) : UV) - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0 || intensity <= 0.0) discard;
	float v = pow(1.0 - r, falloff) * intensity;
	float t = shader_clock ? TIME + v_phase : u_time;
	v *= 1.0 - flicker * 0.25 * hash21(vec2(floor(t * 20.0), 3.1));
	float q = soft ? floor(min(v, 1.0) * 16.0 + vnoise(floor(v_world) * 0.31) * 1.3 - 0.15) / 16.0 : quant_d(v, 6.0, FRAGCOORD.xy);
	if (q <= 0.0) discard;
	COLOR = vec4(color.rgb * q, 1.0);
}

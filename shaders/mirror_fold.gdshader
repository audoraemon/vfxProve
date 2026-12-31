// Mirrorfold: a pane of old silvered glass, thin, lying a whole street long on the paving. It gives back the sky (what stands beside it is laid over that,
// upside down, by mirror_image.gdshader). A cut edge that catches the light, spots where the silver has gone, a slow sheen, and one ring from where someone
// stepped on it. On the ground plane, whole art pixels.
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/open_sky.gdshaderinc"
#include "res://shaders/lane_glass.gdshaderinc"

uniform float night = 0.0;
uniform float bright = 1.0;
// 0..1: the sheen crossing the pane; 0 and 1 are none.
uniform float shimmer = 0.0;
varying vec2 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 w = floor(v_world) + 0.5;
	bool pane = glass(w);
	// Its shadow on the paving, two px under the near edge: it lies on the stones, it is not painted on them.
	if (!pane && !glass(w - vec2(0.0, 1.0)) && !glass(w - vec2(0.0, 2.0)) && !glass(w - vec2(1.0, 2.0))) discard;
	vec3 ring = ring_at(w);
	vec2 s = w + ring.xy;
	vec3 c = open_sky(s + vec2(300.0, -140.0), 0.35, u_time * 0.35, night);
	// Silver: greyer than the sky itself, a touch green in the depth of the glass.
	float grey = dot(c, vec3(0.35, 0.45, 0.20));
	c = mix(c, vec3(grey) * vec3(0.96, 1.03, 1.02), 0.38) * mix(0.93, 1.0, night);
	vec2 p = on_lane(w);
	// Where the silver has gone: a few dark freckles, thicker toward the edge.
	float edge = min(lane_half - abs(p.y), min(p.x, lane_long - p.x));
	if (vnoise(w * 0.35) + 0.30 * smoothstep(0.22, 0.0, edge) > 0.93) c *= 0.66;
	// The sheen: two bands of light at a slant, a broad one and a thin one behind it.
	float along = p.x / lane_long + p.y * 0.35;
	float at = shimmer * 1.7 - 0.35;
	if (shimmer > 0.0 && shimmer < 1.0 && (abs(along - at) < 0.045 || abs(along - at + 0.085) < 0.014)) c = mix(c, vec3(0.86, 0.90, 0.90), 0.45);
	c += vec3(0.75, 0.85, 0.9) * floor(ring.z * 3.0 + 0.4) / 3.0 * 0.22;
	c *= bright;
	// The cut edge, two px: it catches the light on the far sides and shows the green of the glass on the near ones.
	bool up1 = !glass(w - vec2(0.0, 1.0)) || !glass(w - vec2(1.0, 0.0));
	bool up2 = !glass(w - vec2(0.0, 2.0)) || !glass(w - vec2(2.0, 0.0));
	bool low1 = !glass(w + vec2(0.0, 1.0)) || !glass(w + vec2(1.0, 0.0));
	bool low2 = !glass(w + vec2(0.0, 2.0)) || !glass(w + vec2(2.0, 0.0));
	vec3 lit = mix(vec3(0.86, 0.89, 0.85), vec3(0.56, 0.66, 0.84), night);
	vec3 deep = mix(vec3(0.24, 0.40, 0.38), vec3(0.10, 0.19, 0.27), night);
	if (low1) c = deep;
	else if (up1) c = lit;
	else if (low2) c = mix(c, lit, 0.55);
	else if (up2) c = mix(c, deep, 0.45);
	COLOR = pane ? vec4(min(c, vec3(0.9)), 1.0) : vec4(0.06, 0.05, 0.08, 0.55);
}

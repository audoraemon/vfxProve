shader_type canvas_item;
render_mode unshaded;
// The stream's flow (Crusade War 3, CW3-12): the water picture scrolls along the stream and two sparse rows of glints run with it. At TIME 0 it is the
// baked still water pixel for pixel, so the overlay's edge meets the bake.

uniform sampler2D swatches : filter_nearest, repeat_disable, source_color;
uniform vec4 water_rect;
uniform vec4 flow_rect;
// 1 when the finished glint layer (RGBA, alpha at the glints) is in the atlas; else the two rows of procedural glints below.
uniform float has_flow = 0.0;
uniform float flow = 6.0;
// The stream's direction on the screen (ground +y).
uniform vec2 flow_dir = vec2(-0.894427, 0.447214);

varying vec2 vpos;
varying float va;

void vertex() {
	vpos = VERTEX;
	va = COLOR.a;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 s = floor(vpos);
	vec2 sp = s - floor(flow_dir * flow * TIME + 0.5);
	ivec2 p = ivec2(mod(sp, water_rect.zw)) + ivec2(water_rect.xy);
	vec3 c = texelFetch(swatches, p, 0).rgb;
	if (has_flow > 0.5) {
		// The glint layer drifts a little faster than the water, so the glints slide over it.
		vec2 sg = s - floor(flow_dir * flow * 1.5 * TIME + 0.5);
		vec4 gl = texelFetch(swatches, ivec2(mod(sg, flow_rect.zw)) + ivec2(flow_rect.xy), 0);
		c = mix(c, gl.rgb, gl.a * 0.55);
	} else {
		// Two rows of glints, drifting with the water.
		float u = dot(sp, flow_dir);
		float v = dot(sp, vec2(flow_dir.y, -flow_dir.x));
		float row = mod(v, 64.0);
		for (int k = 0; k < 2; k++) {
			float at = k == 0 ? 12.0 : 41.0;
			if (abs(row - at) < 0.5 && hash(vec2(floor(u / 7.0), float(k) + floor(v / 64.0) * 3.0)) > 0.8) {
				c = mix(c, vec3(0.82, 0.94, 1.0), 0.55);
			}
		}
	}
	COLOR = vec4(c, va);
}

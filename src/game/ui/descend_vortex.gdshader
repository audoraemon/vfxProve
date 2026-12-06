shader_type canvas_item;
// Descend transition, beat 1 (DescendTransition): the pull-up vortex over a source picture (the God's Chamber, or a screenshot of the
// screen the player left). Drawn on a ColorRect that fills the transition's art viewport (one pixel per art unit), so every output pixel is
// one art pixel: the swirl is quantized to the 640x360 grid by construction. `progress` runs 0..1 over the pull: the picture swirls (the
// angle grows toward the centre and over time) and is pinched into the centre, spiral light streaks run in, and a dark core with a thin
// gold-to-violet ring grows until it covers the screen (from about 0.8). Stars show in the core: the god goes up into the night sky.

uniform sampler2D source : filter_nearest, repeat_disable;
uniform float progress = 0.0;
uniform float time = 0.0;
// The core's centre in uv (0..1 of the art viewport).
uniform vec2 centre = vec2(0.5, 0.42);
// The art viewport's size in art px (the UI area).
uniform vec2 area = vec2(640.0, 360.0);
uniform vec4 violet : source_color = vec4(0.541, 0.361, 1.0, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.824, 0.478, 1.0);
uniform vec4 core : source_color = vec4(0.027, 0.02, 0.055, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(UV * area) + 0.5;
	vec2 uv = px / area;
	float aspect = area.x / area.y;
	vec2 d = (uv - centre) * vec2(aspect, 1.0);
	float r = length(d);
	float ang = atan(d.y, d.x);
	float p = clamp(progress, 0.0, 1.0);
	float pull = smoothstep(0.0, 0.85, p);

	// The swirl and the pinch: what is seen at radius r comes from further out, turned further the nearer the centre. The room stays
	// readable at the screen's edges; the pull is strongest round the core.
	float swirl = pull * 5.5 * exp(-r * 3.0) + pull * pull * 0.9 + time * 0.3 * pull;
	float rs = r * (1.0 + pull * 1.1 * exp(-r * 3.2));
	float a2 = ang + swirl;
	vec2 suv = centre + vec2(cos(a2), sin(a2)) * rs / vec2(aspect, 1.0);
	suv = clamp(1.0 - abs(1.0 - abs(suv)), vec2(0.001), vec2(0.999));  // mirrored beyond the edges: no smeared edge pixels
	vec3 col = texture(source, suv).rgb;
	// The room darkens and cools as it is drawn in, most near the core.
	float near_core = 1.0 - smoothstep(0.0, 0.9, r);
	col = mix(col, col * vec3(0.5, 0.42, 0.95) * 0.65, clamp(pull * 0.55 + near_core * pull * 0.6, 0.0, 1.0));

	// The core: small while the room swirls (it opens over the World Table), then it widens to swallow the screen by about 0.85.
	float rc = 0.2 * smoothstep(0.03, 0.5, p) + 1.05 * pow(smoothstep(0.5, 0.86, p), 2.0);
	float wob = 1.0 + 0.08 * sin(ang * 5.0 + time * 5.0) + 0.05 * sin(ang * 11.0 - time * 7.0);
	float re = rc * wob;
	float ring = (2.0 + p * 2.0) / area.y;

	// Spiral light streaks, violet and gold: thin dashed arms running in toward the core.
	float spiral = sin(ang * 6.0 + log(r + 0.02) * 11.0 - time * 9.0 + swirl * 0.7);
	float dash = step(0.45, fract(log(r + 0.02) * 3.0 - time * 2.5 + ang * 0.8));
	float band = step(0.965, spiral) * dash * smoothstep(0.04, 0.18, p) * (1.0 - smoothstep(0.75, 0.9, p));
	float reach = exp(-max(r - re, 0.0) * 2.0) * step(re, r);
	vec3 streak = mix(violet.rgb, gold.rgb, step(0.3, sin(ang * 2.0 + log(r + 0.02) * 5.0 - time * 3.0)));
	col = mix(col, streak, band * reach);

	if (r < re) {
		col = core.rgb;
		float star = step(0.994, hash(px));
		col = mix(col, vec3(0.85, 0.82, 1.0), star * (0.5 + 0.5 * hash(px + 3.1)));
	} else if (r < re + ring) {
		col = mix(gold.rgb, violet.rgb, floor((r - re) / ring * 3.0) / 2.0);
	} else if (r < re + ring * 4.0 && rc > 0.0) {
		col = mix(col, violet.rgb * 0.8, 0.45);
	}
	COLOR = vec4(col, 1.0);
}

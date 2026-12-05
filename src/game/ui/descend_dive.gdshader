shader_type canvas_item;
// Descend transition, beat 3 (DescendTransition): the world's picture (WorldView.display, a TextureRect drawn STRETCH_SCALE, uv 0..1 over
// the rect) seen as a plane tilted away from the viewer by `tilt` radians, scaled by `zoom` about the screen centre: the top edge recedes
// toward a horizon. A projective warp done per pixel (inverse mapping: screen point -> point on the plane). tilt 0, zoom 1 and lift 0 are
// the identity, the picture exactly as without the material; the transition removes the material at the end. Beyond the plane the
// pixel is clear (the sky backdrop under the world shows); far rows are hazed toward `haze` and the plane's edges fade out.

uniform float tilt = 0.0;
uniform float zoom = 1.0;
// Vertical shift of the plane, in screen heights (negative: up).
uniform float lift = 0.0;
// The camera's distance from the plane's centre, in screen heights.
uniform float dist = 1.6;
uniform vec2 area = vec2(640.0, 360.0);
uniform vec4 haze : source_color = vec4(0.11, 0.14, 0.27, 1.0);
uniform float haze_amount = 0.0;
uniform float edge_fade = 0.0;

void fragment() {
	float aspect = area.x / area.y;
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	p.y -= lift;
	p /= max(zoom, 0.001);
	float s = sin(tilt);
	float c = cos(tilt);
	float den = dist * c + p.y * s;
	vec4 col = vec4(0.0);
	if (den > 0.0001) {
		float v = p.y * dist / den;
		float u = p.x * (dist - v * s) / dist;
		vec2 suv = vec2(u / aspect, v) + 0.5;
		if (suv.x >= 0.0 && suv.x <= 1.0 && suv.y >= 0.0 && suv.y <= 1.0) {
			col = texture(TEXTURE, suv);
			float depth = (dist - v * s) / dist;
			float hz = clamp(haze_amount * (1.0 + (depth - 1.0) * 0.8), 0.0, 1.0);
			col.rgb = mix(col.rgb, haze.rgb, hz);
			float e = min(min(suv.x, 1.0 - suv.x) * aspect, min(suv.y, 1.0 - suv.y));
			col.a *= mix(1.0, smoothstep(0.0, 0.14, e), edge_fade);
		}
	}
	COLOR = col * vec4(1.0, 1.0, 1.0, COLOR.a);
}

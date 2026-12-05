shader_type canvas_item;
// Descend transition (DescendTransition): the cloud sky's mask. The sky is drawn only inside `reveal` (it fades up from the vortex's core
// outward at the end of the pull) and outside `hole` (the clear opening that tears from the centre at the split). Both are radii in screen
// heights from `centre`, with a ragged edge; the cut is hard, one art pixel, as the sky is drawn in the art viewport.

uniform vec2 centre = vec2(0.5, 0.5);
uniform vec2 area = vec2(640.0, 360.0);
uniform float reveal = 10.0;
uniform float hole = 0.0;

void fragment() {
	vec2 px = floor(SCREEN_UV * area) + 0.5;
	vec2 d = (px / area - centre) * vec2(area.x / area.y, 1.0);
	float ang = atan(d.y, d.x);
	float edge = 1.0 + 0.10 * sin(ang * 7.0 + 1.3) + 0.06 * sin(ang * 13.0 - 0.7);
	float r = length(d) / edge;
	COLOR.a *= step(r, reveal) * step(hole, r);
}

// The stains under the fallen (WarStains). INSTANCE_CUSTOM: when it began, how large it grows, its shape, and whether it is there at all.
shader_type canvas_item;

uniform float clock = 0.0;
uniform vec4 blood = vec4(0.3, 0.07, 0.07, 0.66);
uniform vec4 dry = vec4(0.29, 0.19, 0.12, 0.34);
uniform float dries = 45.0;
uniform vec4 rim = vec4(0.2, 0.05, 0.05, 0.66);

const float SPREADS = 6.0;
const float SHAPES = 6.0;

varying flat float reach;
varying flat float old;

void vertex() {
	float k = clamp((clock - INSTANCE_CUSTOM.x) / SPREADS, 0.0, 1.0);
	reach = sqrt(k) * INSTANCE_CUSTOM.y;
	old = smoothstep(0.15, 1.0, (clock - INSTANCE_CUSTOM.x) / dries);
	UV.x = (UV.x + INSTANCE_CUSTOM.z) / SHAPES;
	VERTEX *= INSTANCE_CUSTOM.w;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = c.a < 0.5 || c.r >= reach ? vec4(0.0) : mix(c.r > reach - 0.16 ? rim : blood, dry, old);
}

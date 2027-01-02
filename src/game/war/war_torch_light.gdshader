// The light of the War Field's small fires (WarTorches), drawn into the towns' light map: for each a pool on the ground, and a weaker one that stands in it, for the men.
shader_type canvas_item;
render_mode unshaded, blend_add;

#include "res://src/game/war/war_torches.gdshaderinc"

// For each row (WarTorches.Row): how wide the pool is (px), how strong, how strong what stands in it is lit, and how high the fire is over the ground.
uniform vec4 pool[7];
uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.22, 1.0);
// How much of its light comes past what hides the flame.
const float PAST = 0.35;
const float TALL = 30.0;

varying vec2 d;
varying flat vec2 strong;
varying flat float wide;

void vertex() {
	vec2 corner = VERTEX;
	int row = int(INSTANCE_CUSTOM.z + 0.5);
	vec2 s = MODEL_MATRIX[3].xy + anchors[int(INSTANCE_CUSTOM.x + 0.5)];
	bool aloft = INSTANCE_CUSTOM.y >= 2.0;
	float life = COLOR.x;
	float k = INSTANCE_CUSTOM.z < 0.0 ? 0.0 : COLOR.w * kept(s);
	if (life > 0.0) {
		k *= 1.0 - smoothstep(life - 1.2, life, age_of(INSTANCE_CUSTOM.w));
	}
	if (k > 0.02) {
		vec4 p = pool[row];
		vec2 at = s + vec2(COLOR.y * 0.8, 0.0);
		k *= !aloft && behind(s, at - vec2(0.0, p.w)) ? PAST : 1.0;
		wide = p.x;
		strong = p.yz * k;
		// From the pool's near edge up to the top of what stands in it.
		float low = wide * 0.5;
		float high = max(wide * 0.5, p.w + TALL);
		d = vec2(corner.x * 2.0 * wide, mix(-high, low, corner.y + 0.5));
		VERTEX = at - MODEL_MATRIX[3].xy + d;
	} else {
		wide = 1.0;
		strong = vec2(0.0);
		VERTEX = vec2(0.0);
	}
}

void fragment() {
	vec2 on = vec2(d.x, d.y * 2.0) / wide;
	float flat_light = max(1.0 - dot(on, on), 0.0);
	vec2 up = vec2(d.x / (wide * 0.6), (d.y + 13.0) / TALL);
	float stands = max(1.0 - dot(up, up), 0.0);
	COLOR = vec4(tint.rgb * (flat_light * flat_light * strong.x + stands * stands * strong.y), 1.0);
}

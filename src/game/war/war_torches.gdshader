// The small fires of the War Field by night (WarTorches): the thing itself with its flame, over the figures.
shader_type canvas_item;
render_mode unshaded;

#include "res://src/game/war/war_torches.gdshaderinc"

const vec2 CELL = vec2(20.0, 34.0);
const float PICTURES = 8.0;
const float RATE = 12.0;
// The figures' pixel, in world pixels, and how high over the cell's lower edge a man's hand is (in the cell's).
const float PIXEL = 0.65025;
const float GRIP = 5.0;
// Over this much of the cell, from below, is shaft; the flame over it leans back when he walks.
const float TIP = 15.0;

varying vec2 px;
varying flat vec2 cell;
varying flat float lean;
varying flat float fade;

void vertex() {
	vec2 corner = VERTEX;
	float row = INSTANCE_CUSTOM.z;
	vec2 s = MODEL_MATRIX[3].xy + anchors[int(INSTANCE_CUSTOM.x + 0.5)];
	float chance = fract(INSTANCE_CUSTOM.y);
	bool walks = mod(floor(INSTANCE_CUSTOM.y), 2.0) > 0.5;
	bool aloft = INSTANCE_CUSTOM.y >= 2.0;
	vec2 hand = COLOR.yz;
	float life = COLOR.x;
	float age = age_of(INSTANCE_CUSTOM.w);
	fade = COLOR.w;
	float picture = mod(floor(clock * RATE) + floor(chance * 64.0), PICTURES);
	if (life > 0.0 && age > life) {
		// It has burnt down: a little smoke.
		row = 6.0;
		picture = floor(clamp((age - life) / SMOKE, 0.0, 0.999) * PICTURES);
	} else if (kept(s) < OUT_BELOW) {
		picture = PICTURES;
	}
	vec2 off = vec2(0.0);
	if (hand != vec2(0.0)) {
		off = hand + vec2(0.0, GRIP * PIXEL);
		off.y -= walks ? step(0.5, fract(clock * 2.4 + chance * 3.0)) * PIXEL : 0.0;
	}
	lean = walks && life == 0.0 ? sign(hand.x) : 0.0;
	px = (corner + 0.5) * CELL;
	cell = vec2(picture, row) * CELL;
	bool hidden = row < 0.0 || (!aloft && behind(s, s + off + vec2(0.0, -TIP * PIXEL)));
	// (his feet are on a whole pixel, and the hand is so many of the figure's own pixels off them)
	VERTEX = hidden ? vec2(0.0) : s - MODEL_MATRIX[3].xy + floor(off / PIXEL + 0.5) * PIXEL + vec2(corner.x * CELL.x, (corner.y - 0.5) * CELL.y) * PIXEL;
}

void fragment() {
	vec2 p = floor(px);
	float up = CELL.y - 1.0 - p.y - TIP;
	p.x += up > 2.0 ? floor(up * 0.22) * lean : 0.0;
	vec4 c = vec4(0.0);
	if (p.x >= 0.0 && p.x < CELL.x) {
		c = texelFetch(TEXTURE, ivec2(cell + p), 0);
	}
	c.a *= fade;
	COLOR = c;
}

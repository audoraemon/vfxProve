shader_type canvas_item;
// Wind for decor and the forest layer: vertices whose UV.y carries a weight (ArtKit.wind_*) move, the rest stay.
// The same motion as structure_art.gdshader's (keep the two in step): a positive weight is a slow sway, px across; a
// negative one a ripple (cloth, flags), mostly up and down along the edge. Offsets are whole pixels, and the phase
// comes from where the vertex's node stands, so neighbours do not move in step. `wind` 0 stills everything.
// A textured quad (ArtKit.tex, a decor sprite) carries the texture's UV instead: it sways by its height in the sprite,
// `sprite_sway` px at its top (per material: Decor.MOTION; 1.5 for trees and plants, so even a short plant's top
// rounds to a full px step), or with `bob` > 0 the whole quad rises and falls that many
// px instead (a boat on the water; no shear). Untextured (procedural) pieces move as before, whatever the material.
// An animated decor set (DecorSprites: a horizontal strip, `anim_frames` frames each `frame_u` wide in UV) draws frame
// 0's rect; its quad's UVs step along the strip to frame floor(idle_time * anim_fps + phase) mod anim_frames. The
// step runs on the idle clock (SpriteView.idle_time, advanced by EnvironmentField), so it holds while the mission is
// frozen; the phase is from where the node stands, so a herd does not step in time. It shifts UV.x only, so the sway
// weight (1 - UV.y) and a mirrored quad (its u's swapped within frame 0) hold.

#include "res://src/core/snow.gdshaderinc"
#include "res://src/core/pixel_aa.gdshaderinc"

global uniform float idle_time;
uniform float wind = 1.0;
uniform float sprite_sway = 1.5;
uniform float bob = 0.0;
uniform int anim_frames = 1;
uniform float anim_fps = 0.0;
uniform float frame_u = 0.0;

varying vec4 own;

void vertex() {
	own = COLOR;
	vec2 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	// The forest is one node: there its trees' own positions set their phases.
	float ph = at.x * 0.013 + at.y * 0.021 + VERTEX.x * 0.011 + VERTEX.y * 0.017;
	if (TEXTURE_PIXEL_SIZE.x < 1.0) {
		// A decor sprite's quad (ArtKit.tex): UV is the texture's, so the weight is the vertex's height in the sprite.
		if (anim_frames > 1) {
			// The node's own phase, the same at every corner (a hash: neighbours a few px apart step apart; folded to keep
			// sin()'s argument small, where GPUs agree).
			float aph = fract(sin(dot(mod(floor(at), 1024.0), vec2(12.9898, 78.233))) * 43758.5453) * float(anim_frames);
			UV.x += mod(floor(idle_time * anim_fps + aph), float(anim_frames)) * frame_u;
		}
		if (bob > 0.0) {
			// The node's phase only: ph's vertex terms differ corner to corner and would shear the quad.
			float bph = at.x * 0.013 + at.y * 0.021;
			VERTEX.y += round(bob * sin(TIME * 2.1 + bph) * wind);
		} else {
			VERTEX.x += round(sprite_sway * (1.0 - UV.y) * sin(TIME * 1.3 + ph) * wind);
		}
	} else if (UV.y != 0.0) {
		float w = abs(UV.y);
		vec2 off;
		if (UV.y > 0.0) {
			off = w * vec2(sin(TIME * 1.3 + ph), 0.0);
		} else {
			off = w * vec2(0.4 * sin(TIME * 2.1 + ph), sin(TIME * 6.0 + VERTEX.x * 0.45 + ph));
		}
		VERTEX += round(off * wind);
	}
}

void fragment() {
	if (TEXTURE_PIXEL_SIZE.x < 1.0) {
		COLOR = texture(TEXTURE, pixel_aa(UV, TEXTURE_PIXEL_SIZE)) * own;
	}
	// Snow on a painted tree or plant: on the leaves the light finds, and thick along its upper edge. A twig or a stalk is too thin to hold any.
	if (snow_lies > 0.0 && TEXTURE_PIXEL_SIZE.x < 1.0 && COLOR.a > 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec2 mid = (floor(UV / px) + 0.5) * px;  // the texel's middle: it takes snow whole or not at all
		vec3 c = texture(TEXTURE, mid).rgb;
		float round_it = texture(TEXTURE, mid + vec2(3.0 * px.x, 0.0)).a + texture(TEXTURE, mid - vec2(3.0 * px.x, 0.0)).a
			+ texture(TEXTURE, mid + vec2(0.0, 3.0 * px.y)).a + texture(TEXTURE, mid - vec2(0.0, 3.0 * px.y)).a;
		float lum = dot(c, vec3(0.299, 0.587, 0.114));
		float up = round_it > 2.5 ? smoothstep(0.20, 0.46, lum) * 0.92 : 0.0;
		bool thick = min(texture(TEXTURE, mid + vec2(0.0, px.y)).a, texture(TEXTURE, mid + vec2(0.0, 2.0 * px.y)).a) > 0.5
			&& max(min(texture(TEXTURE, mid + vec2(px.x, 0.0)).a, texture(TEXTURE, mid + vec2(2.0 * px.x, 0.0)).a),
			min(texture(TEXTURE, mid - vec2(px.x, 0.0)).a, texture(TEXTURE, mid - vec2(2.0 * px.x, 0.0)).a)) > 0.5;
		for (int k = 1; k <= 3 && thick && up < 0.95; k++) {
			up = texture(TEXTURE, mid - vec2(0.0, float(k) * px.y)).a < 0.5 ? 1.0 : up;
		}
		vec3 s = snow_over(c, up, floor(UV / px));
		// Snow takes the light of the plant's own colour, not the colour.
		COLOR.rgb = s != c ? s * dot(own.rgb, vec3(0.333)) : c * own.rgb;
	}
}

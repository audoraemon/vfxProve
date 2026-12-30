shader_type canvas_item;
// A building sprite (SpriteView), lit as structure_art.gdshader lights the procedural art, but with one even facing:
// a sprite has no per-face normals. Bright warm pixels (lit windows, a forge) glow: they skip the dim, the light and
// the char. cut_mode clips the sprite along its footprint's front ground line raised by cut_lift (sprite px): 1 keeps
// what is above the line (a building sinking into the ground, a sliced-off top), -1 what is below (the stump), whose
// top edge glows molten while `molten` lasts.

uniform vec3 light_col = vec3(0.0);
uniform float ambient = 1.0;
uniform float scorch = 0.0;
uniform float frost = 0.0;
// The world's light colour (LightField.tint).
uniform vec3 tint = vec3(1.0);
uniform int cut_mode = 0;
uniform float cut_lift = 0.0;
uniform float molten = 0.0;
// The drawn frame's top-left in the texture (px), the footprint's front corner within the frame (px), and the
// footprint's left and right corners relative to that front corner (px, the sprite's own unmirrored space).
uniform vec2 frame_origin = vec2(0.0);
uniform vec2 anchor = vec2(0.0);
uniform vec2 corner_left = vec2(-32.0, -16.0);
uniform vec2 corner_right = vec2(32.0, -16.0);
// A playing idle strip (SpriteView.play_idle()): the frame is floor(idle_time * idle_fps + idle_phase) mod idle_frames,
// stepped here from the shared clock so no view processes; the draw is frame 0's, shifted frame_w px per frame.
// idle_frames 1: a plain still or a held frame.
global uniform float idle_time;
uniform int idle_frames = 1;
uniform float idle_fps = 1.0;
uniform float idle_phase = 0.0;
uniform float frame_w = 0.0;
// Lit windows flicker (art animation round, Group B): glow_mask (SpriteArt "glow_mask", one frame's size, opaque on
// window pixels) marks them. Its alpha is read, not its red: the importer's fix_alpha_border bleeds the white into the
// clear pixels' colour. SpriteView turns window_flicker on for the intact still or its idle strip only. Each 3 px cell
// of window wavers on its own phase of the shared clock by up to window_amp, with a rare short dip.
uniform sampler2D glow_mask : filter_nearest, repeat_disable;
uniform bool window_flicker = false;
uniform float window_amp = 0.12;
// One frame's size (px): the mask's.
uniform vec2 frame_size = vec2(1.0);
// The town's DAY and NIGHT looks (SpriteView.window_boost): a window pixel of the mask is pushed this far toward a hot lamp
// colour and glows (skips the dim). 0 (CURRENT): the path is unchanged.
uniform float window_boost = 0.0;
const vec3 WINDOW_HOT = vec3(1.0, 0.80, 0.42);
// Round 3 (NIGHT, SpriteView.look_params): a window's hot core (window_hot of the way to WINDOW_CORE) and a one-pixel
// warm halo round it on the wall (WINDOW_HALO, window_hot of the way), so a house with a mask reads as glowing.
// Both stay saturated (red well over blue), so the NIGHT grade's keep_lit saves them whole.
// 0 (CURRENT, DAY): off.
uniform float window_hot = 0.0;
const vec3 WINDOW_CORE = vec3(1.0, 0.86, 0.42);
const vec3 WINDOW_HALO = vec3(0.95, 0.58, 0.26);

// Round 3 (DAY and NIGHT, SpriteView.look_params): a one-pixel rim on the silhouette facing the light: an opaque pixel
// on the silhouette toward rim_dir (texels; toward the sun, up-left on screen, mirrored with the sprite) is pulled up
// toward rim_col by rim_amt (DAY a warm sun rim, NIGHT a faint cool moon rim). 0 (CURRENT): off, the path unchanged.
uniform float rim_amt = 0.0;
uniform vec3 rim_col = vec3(1.0);
uniform vec2 rim_dir = vec2(-1.0, -1.0);

// House Life (DAY and NIGHT, SpriteView.sync_houses(), spec section 6): the mask's red numbers its windows (window_glow.py
// --slots: slot k is red (k + 1) * 16), and lit_slots of them are lit, the lowest slots (the ground floor) first. A window of
// a higher slot is a dark pane, lit like the wall. -1 (CURRENT, or a house HouseLife leaves alone): the path is unchanged
// and every mask pixel is lit as today. fear_dark (0-1) dims the lit windows (fear at night); shadow_t (0-1, -1 off) sweeps
// a shadow across them (someone walking past inside a full house); fast_flicker wavers them faster and further (frightened
// people in a shelter, never past 3 changes a second); day_strength (DAY: HouseLife.DAY_WINDOW) shows a lit window, in the
// lamp colour NIGHT's boost gives it, at that share of its night strength over the dark pane. The full cathedral's boost comes in through window_boost and window_hot.
uniform int lit_slots = -1;
uniform float fear_dark = 0.0;
uniform float shadow_t = -1.0;
uniform bool fast_flicker = false;
uniform float day_strength = 0.0;
const vec3 WINDOW_DARK = vec3(0.165, 0.133, 0.125);
// Stained glass (window_glow.py HAND_GLASS: the cathedral): a mask texel with blue under one half is a pane of painted
// glass, not a lamp. Lit by House Life or a look (lit_slots >= 0, window_boost or window_hot) it burns as candlelit glass,
// GLASS_LOW to GLASS_HIGH by the mask's green (brighter low in the window) and toward GLASS_ROSE by its blue (0-0.5),
// with no halo on the stone round it; unlit, by day and in CURRENT it keeps its painted glass, lit like the wall.
const vec3 GLASS_LOW = vec3(0.78, 0.40, 0.16);
const vec3 GLASS_HIGH = vec3(1.0, 0.86, 0.50);
const vec3 GLASS_ROSE = vec3(0.92, 0.36, 0.24);
// A shadow's width (px) as it crosses the frame.
const float SHADOW_W = 3.0;

// Round 7 (NIGHT, SpriteView.look_params): a glowing pixel with at most one glowing neighbour (4-way) on a still (no idle
// strip: a forge's or a tower's flames play one) is the art's warm highlight (an eave's orange pixel), not a light: it is
// dimmed with the rest, so the night grade does not save it as a bright speck on the dark roof. Window pixels of the mask
// still burn (the flicker relights them). false (CURRENT, DAY): off, the path unchanged.
uniform bool lone_glow_off = false;

const vec3 CHAR = vec3(0.078431, 0.066667, 0.070588);
const vec3 FROST = vec3(0.62, 0.78, 0.92);
const vec3 MOLTEN = vec3(1.0, 0.690196, 0.25098);
// Which way each of its surfaces faces (TownRelief.face_of(), DAY and NIGHT), so a power's light (light_col from light_dir, ground
// units toward it) falls on the walls turned to it. use_face false: one even facing, as before.
uniform sampler2D face_map : filter_nearest, repeat_disable;
uniform bool use_face = false;
uniform bool plot = false;  // a field of a farm: how snow lies on it
uniform vec2 light_dir = vec2(0.0);
uniform bool face_mirror = false;
// The lights of powers near it (TownPowerLight), each stone by its own place and turn: xyz from the front corner (ground units, then up),
// w the reach; rgb the colour, a the strength. power_night: the grade darkens the world after this, so the light is laid over the
// colour, not only added.
uniform int power_count = 0;
uniform vec4 power_at[4];
uniform vec4 power_col[4];
uniform vec2 face_fp = vec2(1.0);
uniform bool face_run = false;
uniform float face_deck = 0.0;
uniform bool power_night = false;

// DAY's sun, up and to the left (TownLook.sprite_params()): the faces turned to it warm, the others in the blue of the sky. 0: as painted.
uniform float sun_amt = 0.0;
// Noon's here; an evening and a dawn give their own (TownHour).
uniform vec3 sun_dir = vec3(-0.45, 0.45, 0.77);
uniform vec3 sun_warm = vec3(1.09, 1.02, 0.90);
uniform vec3 sun_cool = vec3(0.73, 0.86, 1.03);
const float SUN_PALE = 0.4;  // pale stone takes a tint far more than wood or tile does: this much of the sun's and the sky's colour

#include "res://src/game/town/face_light.gdshaderinc"
#include "res://src/core/snow.gdshaderinc"
// 0-1: how closed the sky is (TownAir). Under cloud no wall stands in the sun.
global uniform float sky_shut;


// The procedural art's facing is 0.35 away from a light and up to 1.25 toward it; a sprite takes the middle.
const float FACING = 0.62;

// How much of the light the texel at `local` (px in the frame) takes: 0.2 turned away, up to 1.35 turned to it.
float facing_at(vec2 local) {
	float sure = smoothstep(0.02, 0.25, length(light_dir));
	if (!use_face || sure <= 0.0) {
		return FACING;
	}
	vec4 f = texture(face_map, (local + 0.5) / vec2(textureSize(face_map, 0)));
	vec3 n = vec3(f.xy * 2.0 - 1.0, f.z);
	n = face_mirror ? n.yxz : n;
	float k = clamp(0.55 + 0.8 * dot(n, vec3(normalize(light_dir), 0.35)), 0.2, 1.35);
	return f.a > 0.5 ? mix(FACING, k, sure) : FACING;
}

// `c` in the sun or in the shade, by the way the texel at `local` faces.
vec3 sun_light(vec3 c, vec2 local) {
	vec4 f = texture(face_map, (local + 0.5) / vec2(textureSize(face_map, 0)));
	if (f.a < 0.5) {
		return c;
	}
	vec3 n = normalize(vec3(f.xy * 2.0 - 1.0, f.z));
	n = face_mirror ? n.yxz : n;
	float k = clamp((dot(n, sun_dir) - 0.12) / 0.5, -1.0, 1.0) * sun_amt;
	vec3 light = k > 0.0 ? mix(vec3(1.0), sun_warm, k) : mix(vec3(1.0), sun_cool, -k);
	float top = max(max(c.r, c.g), c.b);
	float hue = (top - min(min(c.r, c.g), c.b)) / max(top, 0.01);
	return c * mix(vec3(dot(light, vec3(0.299, 0.587, 0.114))), light, mix(SUN_PALE, 1.0, smoothstep(0.18, 0.42, hue)));
}

// `c` under the powers' light; `d` px from the front corner, `local` px in the frame.
vec3 power_light(vec3 c, vec2 d, vec2 local) {
	vec4 f = texture(face_map, (local + 0.5) / vec2(textureSize(face_map, 0)));
	if (f.a < 0.5) {
		return c;
	}
	vec3 n = normalize(vec3(f.xy * 2.0 - 1.0, f.z));
	float kind = f.a * 255.0;
	bool left = abs(kind - (face_mirror ? 230.0 : 255.0)) < 4.0;
	if (face_mirror) {
		d.x = -d.x;
		n = n.yxz;
	}
	vec3 at = face_point(d, kind, left, vec2(0.0), face_fp, face_run, face_deck);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < power_count; i++) {
		vec3 to = power_at[i].xyz - at;
		float r = length(to);
		float fall = max(1.0 - r * r / (power_at[i].w * power_at[i].w), 0.0);
		sum += power_col[i].rgb * power_col[i].a * fall * fall * clamp(dot(n, to / max(r, 0.05)) * 0.95 + 0.05, 0.0, 1.0);
	}
	float m = max(sum.r, max(sum.g, sum.b));
	if (m < 0.004) {
		return c;
	}
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec3 lit = min(mix(c, vec3(max(lum, 0.08)), 0.65) * mix(sum / m, vec3(1.0), 0.1) * 2.3, vec3(1.0));
	vec3 o = mix(c, lit, 1.0 - exp(-m * 1.8));
	return power_night ? o : max(c, o);
}

// The footprint's front edges: down from the left corner to the front corner, up to the right one; flat beyond.
float ground_y(float x) {
	if (x < 0.0) {
		return corner_left.y * clamp(x / corner_left.x, 0.0, 1.0);
	}
	return corner_right.y * clamp(x / corner_right.x, 0.0, 1.0);
}

// A lit window or a fire: warm (red strongest, some green), very bright and strongly saturated. Pale warm stone (the
// cathedral's sandstone, saturation ~0.5) must stay out, or whole walls ignore the dim and never char.
// tools/dev/check_sprite_glow.py holds the same rule: change both together.
bool glows(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	return c.r >= mx && mx > 0.93 && (mx - mn) / mx > 0.55 && c.g > 0.45;
}

// 1 if a texel is opaque and glows (the importer bleeds colour into clear texels: those never count).
float lit_at(vec4 t) {
	return t.a > 0.5 && glows(t.rgb) ? 1.0 : 0.0;
}

// The window slot a mask texel holds (window_glow.py --slots); a mask from before the slots (white) is slot 0.
int slot_of(vec4 m) {
	int k = int(floor(m.r * 255.0 / 16.0 + 0.5)) - 1;
	return (k < 0 || k >= 15) ? 0 : k;
}

// 1 if the mask texel at `local` (px in the frame) is a window that is lit now: every window while lit_slots is -1.
float mask_lit(vec2 local) {
	vec4 m = texture(glow_mask, (local + 0.5) / frame_size);
	if (m.a <= 0.5 || m.b < 0.5) {
		return 0.0;
	}
	return (lit_slots < 0 || slot_of(m) < lit_slots) ? 1.0 : 0.0;
}

#include "res://src/environment/art/building_coat.gdshaderinc"

// The draw's modulate (the blight's tint, a fade) alone: the fragment's COLOR comes in already multiplied by the
// texture, which the lighting below has used once.
varying vec4 modulate;

void vertex() {
	modulate = COLOR;
}

#include "res://src/core/pixel_aa.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	if (idle_frames > 1) {
		float f = mod(floor(idle_time * idle_fps + idle_phase), float(idle_frames));
		uv.x += f * frame_w * TEXTURE_PIXEL_SIZE.x;
	}
	vec4 px = texture(TEXTURE, pixel_aa(uv, TEXTURE_PIXEL_SIZE));
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5 - frame_origin - anchor;
	float line = ground_y(p.x) - cut_lift;
	if ((cut_mode == 1 && p.y > line) || (cut_mode == -1 && p.y < line)) {
		discard;
	}
	vec3 c = px.rgb;
	// Classed before the flicker, so a dimmed window never drops into the lit, dimmed and charred path.
	bool glow = glows(c);
	// Round 7: a lone glowing texel (at most one glowing 4-way neighbour) is a highlight, not a light. Window pixels of the
	// mask, and their halo, are lit again by the flicker below.
	if (lone_glow_off && glow && idle_frames <= 1) {
		float n = lit_at(texture(TEXTURE, uv + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)))
			+ lit_at(texture(TEXTURE, uv - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)))
			+ lit_at(texture(TEXTURE, uv + vec2(0.0, TEXTURE_PIXEL_SIZE.y)))
			+ lit_at(texture(TEXTURE, uv - vec2(0.0, TEXTURE_PIXEL_SIZE.y)));
		glow = n > 1.5;
	}
	if (coat == 3) {
		// Nothing on a stall is a light of its own: its brightest fruit only looks like one. Cloth over a texel shades it.
		float under = 0.0;
		for (int k = 1; k <= 6 && under <= 0.0; k++) {
			vec4 over = texture(TEXTURE, uv - vec2(0.0, 2.0 * float(k)) * TEXTURE_PIXEL_SIZE);
			if (over.a > 0.5 && cloth_at(over.rgb) > 0) {
				if (k == 1 && cloth_at(c) > 0) {
					break;  // the awning itself
				}
				under = 1.0 - float(k - 1) * 0.11;
			}
		}
		c = stall_coat(c, p, under);
		glow = false;
	} else if (coat > 0 && !glow) {
		c = coated(c, p, floor(UV / TEXTURE_PIXEL_SIZE) - frame_origin);
	}
	if (window_flicker) {
		// The pixel inside the drawn frame: a still's (or a held strip frame's) texel less its frame's origin; a playing
		// strip draws frame 0's rect (frame_origin 0), so the unshifted UV is already inside frame 0, the same pixel
		// every frame shows.
		vec2 local = floor(UV / TEXTURE_PIXEL_SIZE) - frame_origin;
		vec4 mt = texture(glow_mask, (local + 0.5) / frame_size);
		float m = mt.a;
		bool stained = mt.b < 0.5;
		// By day (day_strength) the sun outshines the candles: lit or not, the glass keeps its painted colour.
		bool glass = stained && day_strength <= 0.0 && (lit_slots >= 0 || window_boost > 0.0 || window_hot > 0.0);
		if (stained && !glass && !glows(px.rgb)) {
			m = 0.0;  // CURRENT and DAY: only the glass's painted sparks flicker, as before it was masked whole
		}
		if (m > 0.5 && lit_slots >= 0 && slot_of(mt) >= lit_slots) {
			// House Life: a window nobody inside lights, a dark pane lit like the wall.
			c = stained ? c : WINDOW_DARK;
			glow = false;
		} else if (m > 0.5) {
			vec2 cell = floor(local / 3.0);
			float ph = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453) * 6.2831;
			float f = 0.6 * sin(idle_time * 7.0 + ph) + 0.4 * sin(idle_time * 13.0 + ph * 1.7);
			float amp = window_amp;
			if (fast_flicker) {
				// Frightened people inside: faster (17 rad/s, 2.7 Hz: under 3 changes a second) and twice as far.
				f = 0.6 * sin(idle_time * 11.0 + ph) + 0.4 * sin(idle_time * 17.0 + ph * 1.7);
				amp = window_amp * 2.0;
			}
			f -= step(0.97, fract(sin(floor(idle_time * 3.0) + ph) * 9871.0)) * 0.8;
			// Never above the pixel's brightest channel x (1 + window_amp), nor past white.
			float cap = min(max(px.r, max(px.g, px.b)) * (1.0 + amp), 1.0);
			c = min(c * (1.0 + amp * f), vec3(cap));
			if (glass) {
				c = mix(mix(GLASS_LOW, GLASS_HIGH, mt.g), GLASS_ROSE, mt.b * 2.0) * (1.0 + amp * f);
				glow = true;
			}
			if (window_boost > 0.0 && !glass) {
				c = mix(c, max(c, WINDOW_HOT * (0.9 + 0.1 * f)), window_boost);
				glow = true;
			}
			if (window_hot > 0.0 && !glass) {
				c = mix(c, min(max(c, WINDOW_CORE) * (1.0 + 0.3 * f), vec3(1.0)), window_hot);
			}
			if (lit_slots >= 0) {
				c = mix(c, c * 0.35, clamp(fear_dark, 0.0, 1.0));
				if (shadow_t >= 0.0) {
					float sx = mix(-SHADOW_W, frame_size.x + SHADOW_W, shadow_t);
					c = mix(c, c * 0.3, step(abs(local.x + 0.5 - sx), SHADOW_W * 0.5));
				}
				if (day_strength > 0.0) {
					// DAY has no window_boost (no lamp by day) and the day art's panes are dark: the lamp colour NIGHT's
					// boost gives, at day_strength over the dark pane.
					vec3 lamp = max(c, WINDOW_HOT * (0.9 + 0.1 * f));
					c = mix(WINDOW_DARK * ambient * tint, lamp, day_strength);
				}
			}
		} else if (window_hot > 0.0 && lit_slots >= 0) {
			// House Life: the halo rings only the lit windows.
			float n = mask_lit(local + vec2(1.0, 0.0)) + mask_lit(local + vec2(-1.0, 0.0))
				+ mask_lit(local + vec2(0.0, 1.0)) + mask_lit(local + vec2(0.0, -1.0));
			if (n > 0.5) {
				c = mix(c, WINDOW_HALO, min(window_hot, 1.0));
				glow = true;
			}
		} else if (window_hot > 0.0) {
			float n = texture(glow_mask, (local + vec2(1.5, 0.5)) / frame_size).a
				+ texture(glow_mask, (local + vec2(-0.5, 0.5)) / frame_size).a
				+ texture(glow_mask, (local + vec2(0.5, 1.5)) / frame_size).a
				+ texture(glow_mask, (local + vec2(0.5, -0.5)) / frame_size).a;
			if (n > 0.5) {
				c = mix(c, WINDOW_HALO, min(window_hot, 1.0));
				glow = true;
			}
		}
	}
	bool white = false;
	if (snow_lies > 0.0 && !glow && px.a > 0.5) {
		// It lies on roofs and flat tops (the face map knows them) and along the upper edge of all that has none.
		vec2 local = floor(UV / TEXTURE_PIXEL_SIZE) - frame_origin;
		float up = 0.0;
		float side = 0.0;
		if (coat == 3) {
			// A stall: only on the cloth, and only near its top. What is sold under it stays bare.
			if (cloth_at(px.rgb) > 0) {
				float deep = 9.0 + 8.0 * snow_noise(vec2(p.x / 5.0, 7.0));
				for (int k = 1; k <= 17 && up <= 0.0; k++) {
					up = texture(TEXTURE, uv - vec2(0.0, float(k)) * TEXTURE_PIXEL_SIZE).a < 0.5 && float(k) <= deep ? 0.95 : 0.0;
				}
			}
		} else if (use_face) {
			vec2 wide = 1.0 / vec2(textureSize(face_map, 0));
			vec4 f = texture(face_map, (local + 0.5) * wide);
			// A ledge one pixel deep holds none: it would only draw a white line along the wall.
			float near = max(texture(face_map, (local + vec2(0.5, 1.5)) * wide).z, texture(face_map, (local + vec2(0.5, -0.5)) * wide).z);
			up = f.a > 0.5 ? smoothstep(0.25, 0.60, min(f.z, near)) : 0.0;
			side = (f.y - f.x) * (face_mirror ? -1.0 : 1.0);
			if (plot) {
				// A field: the snow lies between what stands on it. Its fence, its stubble and the ridges of its furrows show.
				up *= smoothstep(0.36, 0.28, dot(px.rgb, vec3(0.299, 0.587, 0.114)));
			}
		} else {
			// (what is thinner than three pixels, a twig, holds none)
			bool thick = min(texture(TEXTURE, uv + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a, texture(TEXTURE, uv + vec2(0.0, 2.0 * TEXTURE_PIXEL_SIZE.y)).a) > 0.5;
			for (int k = 1; k <= 2 && up <= 0.0 && thick; k++) {
				up = texture(TEXTURE, uv - vec2(0.0, float(k + 1)) * TEXTURE_PIXEL_SIZE).a < 0.5 ? 0.85 : 0.0;
			}
		}
		vec3 was = c;
		c = snow_over(c, up, p);
		white = c != was;
		// The slope away from the light lies a tone darker.
		c *= white && side < -0.15 ? vec3(0.83, 0.87, 0.93) : vec3(1.0);
	}
	if (!glow) {
		if (sun_amt > 0.0 && use_face && !white) {
			c = mix(sun_light(c, floor(UV / TEXTURE_PIXEL_SIZE) - frame_origin), c, 0.75 * sky_shut);
		}
		vec3 lit = light_col;
		if (max(lit.r, max(lit.g, lit.b)) > 0.0) {
			lit *= facing_at(floor(UV / TEXTURE_PIXEL_SIZE) - frame_origin);
		}
		lit = lit / (1.0 + lit);
		float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
		float head = 1.0 - lum;
		float t = clamp((lum - 0.25) / 0.4, 0.0, 1.0);
		float gain = mix(4.0, 1.2, t) * head;
		float add = mix(0.35, 0.12, t) * head;
		c = min(c * ambient * (1.0 + lit * gain) + lit * add, vec3(1.0));
		c = mix(c, CHAR, scorch * 0.65);
		c = mix(c, FROST, frost * 0.35) * tint;
		if (power_count > 0) {
			c = power_light(c, p, floor(UV / TEXTURE_PIXEL_SIZE) - frame_origin);
		}
	}
	if (rim_amt > 0.0 && !glow && px.a > 0.5) {
		// The art's dark outline is the silhouette's first pixel and stays as painted (lit, it read as a sticker's pale edge):
		// the pixel inside it takes the light in its own colour, less and less toward the ground.
		float a1 = texture(TEXTURE, uv + rim_dir * TEXTURE_PIXEL_SIZE).a;
		float a2 = texture(TEXTURE, uv + 2.0 * rim_dir * TEXTURE_PIXEL_SIZE).a;
		if (a1 >= 0.5 && a2 < 0.5) {
			float high = clamp((-4.0 - p.y) / 24.0, 0.0, 1.0);
			c += rim_col * (0.06 + 0.45 * dot(c, vec3(0.299, 0.587, 0.114))) * rim_amt * high;
		}
	}
	if (cut_mode == -1 && p.y < line + 2.0) {
		c = mix(c, MOLTEN, molten);
	}
	COLOR = vec4(c, px.a) * modulate;
}

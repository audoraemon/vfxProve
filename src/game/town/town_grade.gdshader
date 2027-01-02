// The DAY and NIGHT colour grade (TownGrade): a per-pixel colour transform of the finished world, so every edge stays
// as crisp as it was. Highlights take `warm`, darks take `cool`, split at `split` luminance; `gain` and `lift` set the
// overall light; calm greys the dark blues (water). keep_lit saves bright warm pixels (lit windows, flames) from the grade, so at night they still glow.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec3 lift = vec3(0.0);
uniform vec3 gain = vec3(1.0);
uniform vec3 warm = vec3(1.0);
uniform vec3 cool = vec3(1.0);
uniform float split = 0.5;
uniform float spread = 0.3;
uniform float keep_lit = 0.0;
// How far a power's own light -- the white-hot heart of a beam or a blast, and bright fire -- is left as drawn (fragment()).
uniform float keep_glare = 0.0;
// How far a power's fire keeps its own colours under an alarmed day sky (TownMood), however dark it is round it.
uniform float keep_fire = 0.0;
// Only where a power's own light falls, and in the column over it (TownGrade.glare_lights()): [world px x, y, reach px, strength]. Linen, a
// white cat and the paving under a lamp are as white, and take the night.
const int GLARES = 6;
uniform int glare_count = 0;
uniform vec4 glare_at[GLARES];
// calm: how far dark, strongly blue pixels (the river under the moon) are pulled toward a grey-blue of their own light.
uniform float calm = 0.0;
// shoulder: the brightest graded pixels are pulled down by up to this fraction (a soft shoulder from `knee` luminance up),
// keeping their hue, so sunlit paving does not clip to a flat yellow. 0 = off.
uniform float shoulder = 0.0;
uniform float knee = 0.45;
// DAY's sun (round 2): a tone split on lit content. Each pixel is measured against its neighbourhood (the screen's mip at
// local_lod, a few px wide): what is brighter than round it (a sprite's sunlit face, the art being lit from the left) is
// lifted toward local_warm, what is darker (its shaded face) pushed toward local_cool, by local_amt. Then a saturation and
// a contrast lift about `pivot`. All off by default (local_amt 0, saturation and contrast 1): NIGHT does not use them.
uniform sampler2D screen_mip : hint_screen_texture, filter_linear_mipmap;
uniform float local_amt = 0.0;
uniform float local_lod = 2.0;
uniform float local_dead = 0.0;
uniform vec3 local_warm = vec3(1.0);
uniform vec3 local_cool = vec3(1.0);
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float pivot = 0.45;
// The light map (TownPools' buffer, the view at half resolution; NIGHT only): every lamp, torch and lit window's light.
// Where it reaches, the pixel crossfades from its graded colour to its lamplit one (fragment()), so near a lamp a wall, a
// roof or a person turns warm while its dark side, dark in the art, stays dark. light_gain 0: off (DAY, CURRENT).
uniform sampler2D light_tex : hint_default_black, filter_linear;
uniform float light_gain = 0.0;
uniform vec3 light_warm = vec3(1.0);
// NIGHT: saturated amber on stone, not pink. Where the light falls it replaces up to light_replace of the cool moonlit
// grade, it lights the colour's luminance (light_mono of the way) rather than its own hue (pinkish paving), and never
// less than light_floor (dark timber still takes the light).
uniform float light_replace = 0.0;
uniform float light_mono = 0.0;
uniform float light_floor = 0.0;
// ... and that lamplit colour is light_boost times as bright as the art. 1: off.
uniform float light_boost = 1.0;
// A luminance shoulder on that light (hue kept): its luminance y becomes light_knee * (1 - exp(-y * light_bend)), so the
// pools stay saturated amber and under the glow's threshold instead of blowing out. 0: off.
uniform float light_knee = 0.0;
uniform float light_bend = 2.2;
// The crossfade's falloff is steepened to this power (pools concentrated round their lamps, cool dark between). 1: off.
uniform float light_pow = 1.0;
// The view (TownGrade.follow_view): the viewport's size and its canvas transform (origin, zoom), so the light map is read
// once per world pixel and cut into light_steps levels through a 4x4 Bayer dither locked to the world: crisp pixels, no
// rings. Below zoom 1 a dither cell is ceil(1 / zoom) world pixels, at least one screen pixel. light_steps 0: no steps, a
// smooth falloff (round 4: the dither read as blotches where pools fade).
uniform vec2 view_size = vec2(640.0, 360.0);
uniform vec2 view_origin = vec2(0.0);
uniform float view_zoom = 1.0;
uniform float light_steps = 16.0;
// The atmosphere (TownLook.atmosphere(), set per look and city by TownGrade). All off by default.
// Haze: a warm, half-desaturated fog thickening from haze_start to haze_end ground units outside the town (keep_out,
// keep_out2: ground rects, as the mist's), so the edge forest reads far away.
uniform vec4 keep_out = vec4(0.0);
uniform vec4 keep_out2 = vec4(0.0);
uniform float haze = 0.0;
uniform float haze_start = 3.0;
uniform float haze_end = 24.0;
uniform vec3 haze_col = vec3(0.95, 0.85, 0.66);
// How much of the colour's own saturation the haze keeps (0.5: half greyed).
uniform float haze_sat = 0.5;
// Sunbeams outside the town walls (the town's own beams lie in its ground plane, TownMist): wide warm stripes slanting
// down and right from the sun, one every beam_period world px across, laid out from beam_origin as TownLook.beam_stripe()
// does, cut out of the town's ground rect (beam_keep, grown by a pad) and stepped through the world-locked dither.
uniform float beam = 0.0;
uniform vec2 beam_origin = vec2(0.0);
uniform float beam_slant = 0.55;
uniform float beam_steps = 10.0;
// How far outside beam_keep (ground units) a beam is whole; 0 = it starts at once, on a hard line.
uniform float beam_fade = 0.0;
uniform float beam_period = 150.0;
uniform float beam_width = 40.0;
uniform vec4 beam_keep = vec4(0.0);
uniform vec3 beam_col = vec3(1.0, 0.9, 0.62);
// A smooth sun glow in the screen's top left corner (screen space), and a vignette (both looks; NIGHT's a little stronger).
uniform float sun = 0.0;
uniform vec2 sun_at = vec2(0.0, 0.0);
uniform float sun_radius = 0.45;
uniform vec3 sun_col = vec3(1.0, 0.86, 0.55);
uniform float vignette = 0.0;
// DAY's lift cap (round 6): what the beams and the sun glow add (a screen blend) is eased so no channel is lifted past this
// level (a soft shoulder, hue kept); a pixel already past it is left as it was. Overlapping beams and the glow on pale
// paving or grass can no longer clip toward white. 0: off.
uniform float lift_cap = 0.0;
// The living air (TownAir). cloud: how dark the shadows of drifting clouds are on the world (0: none). overcast 0-1: the sky closed before
// a rain, its light even, cool and dull. rain 0-1: streaks falling through the picture.
global uniform float idle_time;
uniform float cloud = 0.0;
// How far the clouds have drifted (ground units; TownAir keeps it: the idle clock starts over now and then, and they would jump).
uniform vec2 cloud_drift = vec2(0.0);
// The town's mood (TownMood). cloud_wide: how much more of the ground the clouds shade. blaze_at: the town's fires [world px x, y, reach px, strength],
// whose light falls on the streets round them. ash, embers 0-1: flakes that sink and sparks that rise through the picture. pall 0-1: a haze of pall_col.
uniform float cloud_wide = 0.0;
const int BLAZES = 8;
uniform int blaze_count = 0;
uniform vec4 blaze_at[BLAZES];
uniform float ash = 0.0;
uniform float embers = 0.0;
uniform float pall = 0.0;
uniform vec3 pall_col = vec3(0.5);
uniform float overcast = 0.0;
uniform float rain = 0.0;
// The war's mood (WarMood): a break in the closed sky. In a band round gap_line (world px, from end to end), gap_reach px wide on the ground, the mood's darkening is taken back: the
// darks are multiplied by gap_lo, the lights by gap_hi, the colours are as full again, and no cloud's shadow lies there. gap_open 0-1: how far it is open.
uniform float gap_open = 0.0;
uniform vec4 gap_line = vec4(0.0);
uniform float gap_reach = 200.0;
uniform vec3 gap_lo = vec3(1.0);
uniform vec3 gap_hi = vec3(1.0);
uniform float gap_sat = 1.0;
// A mission's sky (TownSky). storm 0-1: the sky darker, the rain harder and on a slant. snow 0-1: flakes falling. glow 0-1: a far lightning's
// light on everything.
uniform float storm = 0.0;
uniform float snow = 0.0;
uniform float glow = 0.0;
global uniform float snow_lies;
// 1 at NIGHT: the rain and the closed sky are the night's (an evening's and a dawn's lamps are lit under a day's sky).
uniform float night_sky = 0.0;

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int b[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(b[i.y * 4 + i.x]) + 0.5) / 16.0;
}

// The light at this fragment: the map read at its world cell's centre, then stepped through the dither.
vec3 light_at(vec2 screen_uv) {
	float k = max(ceil(1.0 / view_zoom - 0.001), 1.0);
	vec2 wp = (screen_uv * view_size - view_origin) / view_zoom;
	vec2 cell = floor(wp / k);
	vec2 uv = ((cell + 0.5) * k * view_zoom + view_origin) / view_size;
	vec3 l = texture(light_tex, uv).rgb;
	if (light_steps <= 0.0) {
		return l;
	}
	float m = max(l.r, max(l.g, l.b));
	if (m <= 0.0) {
		return vec3(0.0);
	}
	float q = floor(m * light_steps + bayer4(cell)) / light_steps;
	return l * (q / m);
}

// The sun's tone split (local_amt): `d` is how much brighter the pixel is than round it. TownGrade.grade_pixel() mirrors it.
vec3 tone_split(vec3 g, float d) {
	// A dead zone: fine texture (paving joints, plaster grain) is left alone; only whole faces split.
	float k = clamp(sign(d) * max(abs(d) - local_dead, 0.0) * local_amt, -0.35, 0.35);
	vec3 tint = k > 0.0 ? local_warm : local_cool;
	return max(g * (1.0 + k) * mix(vec3(1.0), tint, min(abs(k) * 4.0, 1.0)), vec3(0.0));
}

// How far a power's light falls here, 0-1. TownGrade.glare_near() mirrors it.
float glare_near(vec2 screen_uv) {
	vec2 wp = (screen_uv * view_size - view_origin) / view_zoom;
	float near = 0.0;
	for (int i = 0; i < glare_count; i++) {
		vec2 d = (wp - glare_at[i].xy) / glare_at[i].z;
		near = max(near, (1.0 - smoothstep(0.7, 1.0, length(vec2(d.x, max(d.y, 0.0) * 2.0)))) * glare_at[i].w);
	}
	return near;
}

float hash1(float k) {
	return fract(k * 0.6180340 + 0.31);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Whole-number noise (vnoise's sin() differs from card to card and shows its squares when spread this wide).
float ihash(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) * (1.0 / 4294967295.0);
}

float inoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ihash(i), ihash(i + vec2(1.0, 0.0)), f.x), mix(ihash(i + vec2(0.0, 1.0)), ihash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The world pixel this fragment shows (below zoom 1 a block of them, as everywhere here).
vec2 world_cell(vec2 screen_uv, out float k) {
	k = max(ceil(1.0 / view_zoom - 0.001), 1.0);
	return floor((screen_uv * view_size - view_origin) / view_zoom / k);
}

// How deep in a cloud's shadow the ground is there, 0-1: broad soft shapes that cross the town from the upper left.
float cloud_at(vec2 screen_uv) {
	float k;
	vec2 wp = (world_cell(screen_uv, k) + 0.5) * k;
	vec2 g = vec2(wp.x / 32.0 + wp.y / 16.0, wp.y / 16.0 - wp.x / 32.0) * 0.5;
	vec2 q = (g - cloud_drift) / 8.5;
	float n = 0.68 * inoise(q) + 0.24 * inoise(q * 2.7 + 5.0) + 0.08 * inoise(q * 7.0 + 11.0);
	return smoothstep(0.54 - cloud_wide, 0.64 - cloud_wide, n);
}

// How far the break in the clouds is open here, 0-1: whole along the line, soft at its edge, which the clouds make uneven.
float gap_on(vec2 screen_uv) {
	vec2 wp = (screen_uv * view_size - view_origin) / view_zoom;
	vec2 flat_ground = vec2(1.0, 2.0);
	vec2 p = (wp - gap_line.xy) * flat_ground;
	vec2 along = (gap_line.zw - gap_line.xy) * flat_ground;
	float d = length(p - along * clamp(dot(p, along) / max(dot(along, along), 1.0), 0.0, 1.0)) / gap_reach;
	if (d >= 1.3) {
		return 0.0;
	}
	vec2 g = vec2(wp.x / 32.0 + wp.y / 16.0, wp.y / 16.0 - wp.x / 32.0) * 0.5;
	d += 0.5 * (inoise((g - cloud_drift) / 4.0) - 0.5);
	return gap_open * (1.0 - smoothstep(0.20, 1.0, d));
}

// Rain falling through the picture: thin slanting streaks, near ones longer and brighter, and small splashes where drops strike.
vec3 rain_on(vec3 o, vec2 screen_uv, float dark) {
	float k;
	vec2 c = world_cell(screen_uv, k);
	float a = 0.0;
	for (int i = 0; i < 2; i++) {
		float far = float(i);
		float u = floor(c.x + c.y * (storm > 0.0 ? 0.46 : 0.22));
		float col = floor(u / 3.0) + far * 517.0;
		if (mod(u, 3.0) < 1.0) {
			float own = ihash(vec2(col, 7.0));
			float gap = mix(74.0, 52.0, far);
			float y = c.y - idle_time * mix(330.0, 240.0, far) * (0.9 + 0.2 * own) + own * 900.0;
			float n = floor(y / gap);
			float tail = mix(11.0, 7.0, far) * (1.0 + 0.55 * storm);
			float at = mod(y, gap);
			if (at < tail && ihash(vec2(col, n)) < 0.34 * rain * (1.0 + 0.9 * storm)) {
				a = max(a, mix(0.30, 0.17, far) * (0.35 + 0.65 * at / tail));
			}
		}
	}
	vec2 cell = floor(c / vec2(13.0, 9.0));
	float t = idle_time * 5.0 + ihash(cell) * 9.0;
	float turn = floor(t);
	if (ihash(cell + turn * 3.0) < 0.10 * rain * (1.0 + 1.6 * storm)) {
		vec2 at = floor(vec2(2.0 + 9.0 * ihash(cell + turn), 2.0 + 5.0 * ihash(cell + turn * 7.0)));
		vec2 d = c - cell * vec2(13.0, 9.0) - at;
		float open = floor(fract(t) * 2.0);
		if ((open < 1.0 && d == vec2(0.0)) || (open >= 1.0 && abs(d.x) == 1.0 && d.y == -1.0)) {
			a = max(a, 0.34);
		}
	}
	return mix(o, mix(vec3(0.86, 0.91, 0.94), vec3(0.48, 0.57, 0.76), dark), a);
}

// The light of the town's fires here, 0 and up: round each on the ground, a little up the walls behind it, unsteady as fire is.
float blaze_on(vec2 screen_uv) {
	vec2 wp = (screen_uv * view_size - view_origin) / view_zoom;
	float sum = 0.0;
	for (int i = 0; i < blaze_count; i++) {
		vec2 d = (wp - blaze_at[i].xy) / blaze_at[i].z;
		d.y *= d.y > 0.0 ? 1.8 : 1.9;
		float far = dot(d, d);
		if (far < 1.0) {
			float own = blaze_at[i].x * 0.013 + blaze_at[i].y * 0.029;
			float beat = 0.90 + 0.06 * sin(idle_time * 9.0 + own) + 0.04 * sin(idle_time * 23.0 + own * 3.0);
			sum += pow(1.0 - far, 2.6) * blaze_at[i].w * beat;
		}
	}
	return sum;
}

// Ash sinking through the picture, slow and swaying, dark flakes and pale; and embers that rise on the hot air and go out.
vec3 ash_on(vec3 o, vec2 screen_uv) {
	float k;
	vec2 c = world_cell(screen_uv, k);
	for (int i = 0; i < 2; i++) {
		float far = float(i);
		vec2 size = mix(vec2(34.0, 28.0), vec2(21.0, 17.0), far);
		vec2 p = c + vec2(-idle_time * mix(9.0, 5.0, far), -idle_time * mix(17.0, 10.0, far)) + far * 57.0;
		p.x += floor(sin(idle_time * 0.7 + floor(p.y / size.y) * 2.1 + far * 3.0) * 5.0);
		vec2 cell = floor(p / size);
		float own = ihash(cell + far * 211.0);
		if (own < 0.60 * ash) {
			vec2 at = floor(size * (0.15 + 0.7 * vec2(ihash(cell + 5.0 + far), ihash(cell + 9.0 + far))));
			vec2 d = floor(p - cell * size) - at;
			if (d.y == 0.0 && d.x >= 0.0 && d.x <= (i == 0 ? 1.0 : 0.0)) {
				o = mix(o, fract(own * 37.0) < 0.55 ? vec3(0.62, 0.59, 0.57) : vec3(0.16, 0.14, 0.15), mix(0.85, 0.55, far));
			}
		}
	}
	if (embers > 0.0) {
		vec2 size = vec2(29.0, 41.0);
		vec2 p = c + vec2(-idle_time * 13.0, idle_time * 34.0);
		p.x += floor(sin(idle_time * 1.9 + floor(p.y / size.y) * 1.3) * 4.0);
		vec2 cell = floor(p / size);
		float own = ihash(cell + 401.0);
		if (own < 0.55 * embers) {
			vec2 at = floor(size * (0.15 + 0.7 * vec2(ihash(cell + 15.0), ihash(cell + 19.0))));
			vec2 d = floor(p - cell * size) - at;
			if (d == vec2(0.0) || (d == vec2(0.0, 1.0) && fract(own * 91.0) < 0.5)) {
				float glowing = 0.55 + 0.45 * sin(idle_time * 6.0 + own * 40.0);
				o = mix(o, mix(vec3(0.86, 0.30, 0.10), vec3(1.0, 0.74, 0.32), glowing), 0.45 + 0.5 * glowing);
			}
		}
	}
	return o;
}

// The haze of a pall of smoke or of a pale morning: broad, soft, slowly drifting.
vec3 pall_on(vec3 o, vec2 screen_uv) {
	vec2 wp = (screen_uv * view_size - view_origin) / view_zoom;
	vec2 g = vec2(wp.x / 32.0 + wp.y / 16.0, wp.y / 16.0 - wp.x / 32.0) * 0.5;
	float n = 0.65 * inoise((g - cloud_drift * 1.6) / 7.0) + 0.35 * inoise((g - cloud_drift * 2.6) / 2.6 + 9.0);
	return mix(o, pall_col, pall * (0.35 + 0.95 * smoothstep(0.30, 0.75, n)));
}

// Snow falling through the picture: single pixels, the near ones two wide, each column of cells swaying as it comes down.
vec3 snow_on(vec3 o, vec2 screen_uv, float dark) {
	float k;
	vec2 c = world_cell(screen_uv, k);
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float far = float(i);
		vec2 size = mix(vec2(26.0, 30.0), vec2(13.0, 15.0), far * 0.5);
		vec2 p = c + vec2(-idle_time * mix(16.0, 7.0, far * 0.5), -idle_time * mix(38.0, 19.0, far * 0.5)) + far * 71.0;
		p.x += floor(sin(idle_time * 0.9 + floor(p.y / size.y) * 1.7 + far * 2.0) * 4.0);
		vec2 cell = floor(p / size);
		if (ihash(cell + far * 131.0) < 0.62 * snow) {
			vec2 at = floor(size * (0.15 + 0.7 * vec2(ihash(cell + 5.0 + far), ihash(cell + 9.0 + far))));
			vec2 d = floor(p - cell * size) - at;
			float wide = i == 0 ? 1.0 : 0.0;
			if (d.x >= 0.0 && d.x <= wide && d.y >= 0.0 && d.y <= wide) {
				a = max(a, mix(0.90, 0.50, far * 0.5));
			}
		}
	}
	return mix(o, mix(vec3(0.95, 0.97, 1.0), vec3(0.66, 0.73, 0.88), dark), a);
}

// Ground units outside a ground rect (Chebyshev; 0 inside), or a large number for no rect.
float outside(vec2 g, vec4 r) {
	if (r.z <= 0.0) {
		return 1.0e4;
	}
	vec2 dd = max(max(r.xy - g, g - (r.xy + r.zw)), vec2(0.0));
	return max(dd.x, dd.y);
}

// The haze, beams, sun and vignette over the graded colour `o`.
vec3 atmosphere(vec3 o, vec2 screen_uv) {
	float k = max(ceil(1.0 / view_zoom - 0.001), 1.0);
	vec2 cell = floor((screen_uv * view_size - view_origin) / view_zoom / k);
	vec2 wp = (cell + 0.5) * k;
	// Ground units from world pixels (Iso: x = (gx - gy) * 32, y = (gx + gy) * 16).
	vec2 g = vec2(wp.x / 32.0 + wp.y / 16.0, wp.y / 16.0 - wp.x / 32.0) * 0.5;
	float dith = bayer4(cell);
	if (haze > 0.0) {
		float d = min(outside(g, keep_out), outside(g, keep_out2));
		float h = smoothstep(haze_start, haze_end, d) * haze;
		h = floor(h * 24.0 + dith) / 24.0;
		float l = dot(o, vec3(0.299, 0.587, 0.114));
		o = mix(o, mix(vec3(l), o, haze_sat) * 0.45 + haze_col * 0.55, h);
	}
	vec3 o_dry = o;
	if (beam > 0.0 && outside(g, beam_keep) > 0.0) {
		float u = wp.x - beam_origin.x - (wp.y - beam_origin.y) * beam_slant;
		float n = floor(u / beam_period + 0.5);
		float centre = n * beam_period + (hash1(n) - 0.5) * beam_period * 0.3;
		float hw = beam_width * (0.6 + 0.8 * hash1(n + 3.0));
		float p = 1.0 - smoothstep(hw * 0.25, hw, abs(u - centre));
		// Brighter toward the sun, broken by the drifting mist it cuts through.
		float toward = 1.0 - smoothstep(0.25, 1.05, screen_uv.x * 0.55 + screen_uv.y * 0.75);
		toward *= 1.0 - overcast;
		float mist = 0.65 + 0.35 * vnoise(g * 0.35 + vec2(TIME * 0.05, 0.0));
		float a = p * (0.55 + 0.45 * hash1(n + 7.0)) * toward * mist * beam;
		if (beam_fade > 0.0) {
			a *= smoothstep(0.0, beam_fade, outside(g, beam_keep));
		}
		a = floor(a * beam_steps + dith) / beam_steps;
		o = 1.0 - (1.0 - o) * (1.0 - beam_col * a);
	}
	if (sun > 0.0) {
		vec2 q = (screen_uv - sun_at) * vec2(view_size.x / view_size.y, 1.0);
		float r = length(q) / sun_radius;
		// Smooth (round 7): it was cut into 24 steps through a dither fixed to the screen, so every pan slid the roofs
		// under the pattern and their pixels flickered (glints). A smooth screen-space glow changes by a hair per pixel.
		float s = sun * (1.0 - overcast) * (exp(-r * r * 2.5) * 0.85 + 0.15 * exp(-r * 6.0));
		o = 1.0 - (1.0 - o) * (1.0 - sun_col * s);
	}
	if (lift_cap > 0.0) {
		vec3 room = max(vec3(lift_cap) - o_dry, vec3(1.0e-4));
		o = o_dry + room * (1.0 - exp(-max(o - o_dry, vec3(0.0)) / room));
	}
	if (vignette > 0.0) {
		vec2 q = (screen_uv - 0.5) * 2.0;
		float v = smoothstep(0.55, 1.5, length(q * vec2(1.0, 0.92)));
		o *= 1.0 - vignette * v;
	}
	return o;
}

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float t = smoothstep(split - spread, split + spread, lum);
	float open = gap_open > 0.0 ? gap_on(SCREEN_UV) : 0.0;
	vec3 g = c * gain * mix(cool, warm, t) * mix(vec3(1.0), mix(gap_lo, gap_hi, t), open) + lift;
	float around = 0.0;
	if (local_amt > 0.0) {
		around = dot(textureLod(screen_mip, SCREEN_UV, local_lod).rgb, vec3(0.299, 0.587, 0.114));
		g = tone_split(g, lum - around);
	}
	g = mix(vec3(dot(g, vec3(0.299, 0.587, 0.114))), g, saturation * mix(1.0, gap_sat, open));
	g = (g - pivot) * contrast + pivot;
	g *= 1.0 - shoulder * smoothstep(knee, 1.0, dot(g, vec3(0.299, 0.587, 0.114)));
	float glum = dot(g, vec3(0.299, 0.587, 0.114));
	// Water is found on the ungraded colour: the night grade makes every mid-dark pixel blue, so measuring after it would
	// grey the whole scene. Only what was already saturated blue qualifies (TownGrade.grade_pixel is the same formula).
	float blueness = smoothstep(0.08, 0.22, c.b - max(c.r, c.g));
	float dark = 1.0 - smoothstep(0.55, 0.95, lum);
	g = mix(g, vec3(glum) * vec3(0.92, 1.0, 1.1), calm * blueness * dark);
	// The clouds' shadows, before the lamps: what a lamp lights stays lit. A closed sky has no single shadows left.
	// Nor do they fall on a power's own flames, which are light: the deep orange round a beam's heart went khaki there.
	float near = glare_count > 0 ? glare_near(SCREEN_UV) : 0.0;
	if (cloud > 0.0) {
		float s = cloud * cloud_at(SCREEN_UV) * (1.0 - overcast) * (1.0 - open);
		s *= 1.0 - near * smoothstep(0.55, 0.80, c.r) * smoothstep(0.25, 0.50, c.r - c.b);
		g *= vec3(1.0 - s, 1.0 - 0.90 * s, 1.0 - 0.62 * s);
		if (overcast > 0.0) {
			float y = dot(g, vec3(0.299, 0.587, 0.114));
			g = mix(g, mix(vec3(y), g, 0.80) * mix(vec3(0.87, 0.91, 0.97), vec3(0.84, 0.88, 0.93), night_sky), overcast);
			g *= 1.0 - storm * overcast * mix(vec3(0.17, 0.14, 0.09), vec3(0.08, 0.07, 0.04), night_sky);
			g += g * vec3(0.40, 0.48, 0.62) * glow * mix(0.55, 1.0, night_sky);
			// Snow throws the grey sky's light back up: a brighter, colder day.
			g *= 1.0 + vec3(0.03, 0.09, 0.17) * min(snow_lies * 1.7, 1.0) * overcast * (1.0 - night_sky);
		}
	}
	// The light map (round 4, NIGHT): each pixel crossfades from its moonlit grade to its lamplit colour by how much light
	// reaches it, a = 1 - exp(-light * light_gain) (overlapping pools add up smoothly toward 1, never past it), steepened
	// to light_pow and scaled by light_replace. Between the lights a stays 0: the town keeps the moon's dark blue-grey.
	// A crossfade, not an add, so a pool's fringe passes from blue-grey through brown to amber, never pink.
	if (light_gain > 0.0) {
		vec3 lmap = light_at(SCREEN_UV);
		float m = max(lmap.r, max(lmap.g, lmap.b));
		if (m > 0.0) {
			float a = pow(1.0 - exp(-m * light_gain), light_pow) * light_replace;
			// One amber for every light (the pools' own colours are all warm; tinting by them twice read red).
			vec3 lit = max(mix(c, vec3(lum), light_mono), vec3(light_floor)) * light_boost * light_warm;
			if (light_knee > 0.0) {
				float ly = max(dot(lit, vec3(0.299, 0.587, 0.114)), 1.0e-4);
				lit *= light_knee * (1.0 - exp(-ly * light_bend)) / ly;
			}
			g = mix(g, lit, a);
		}
	}
	// The town's own fires light the streets under a dark sky, as the lamps do.
	if (blaze_count > 0) {
		float b = blaze_on(SCREEN_UV);
		if (b > 0.0) {
			// Firelight has no blue in it: the thing's own colour under an orange lamp, hotter close by; never darker than it was.
			vec3 own = mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), 0.45);
			vec3 lit = max(own, vec3(0.05)) * mix(vec3(1.38, 0.68, 0.27), vec3(1.58, 0.92, 0.38), smoothstep(0.45, 1.3, b));
			g = mix(g, max(g * vec3(1.0, 0.78, 0.50), lit), 1.0 - exp(-b * 2.3));
		}
	}
	float ember = smoothstep(0.6, 0.9, c.r) * smoothstep(0.2, 0.45, c.r - c.b) * keep_lit;
	// The white-hot heart of a beam, a bolt or a blast is a light too: only what is drawn at (almost) full red and nearly
	// full green, which no lit wall, cloth or foam is. Without this it turned blue-grey at night, and dull beige by day.
	// So is the bright fire round it: by day a cloud's shadow turned it khaki. Market cloth and skin have a few pixels of
	// the same colours, so it counts only where everything round it is as bright (DAY, which knows how bright that is).
	if (near > 0.0) {
		float glare = smoothstep(0.975, 0.995, c.r) * smoothstep(0.90, 0.96, c.g);
		float fire = smoothstep(0.94, 0.99, c.r) * smoothstep(0.20, 0.45, c.r - c.b) * smoothstep(0.62, 0.78, around);
		ember = max(ember, max(glare, fire) * keep_glare * near);
	}
	if (keep_fire > 0.0 && near > 0.0) {
		// Orange and yellow flame and running lava. Its white heart is the glare above; linen in its light is paler, and takes the sky.
		ember = max(ember, smoothstep(0.50, 0.85, c.r) * smoothstep(0.38, 0.58, c.r - c.b) * keep_fire * near);
	}
	// Clamped as TownGrade.grade_pixel() is (the framebuffer would clamp it anyway).
	vec3 o = clamp(mix(g, c, ember), 0.0, 1.0);
	if (snow_lies > 0.0) {
		// Snow in the sun is the brightest thing there is, and still not a white hole: it keeps its own light and dark.
		float by_day = snow_lies * (1.0 - night_sky) * (1.0 - ember);
		o = mix(o, min(o, vec3(0.78)) + max(o - 0.78, vec3(0.0)) * 0.55, by_day);
		// The day's warm light turns it to cream: what is pale and has no colour of its own is taken back to white.
		float low = min(o.r, min(o.g, o.b));
		float pale = smoothstep(0.42, 0.66, low) * (1.0 - smoothstep(0.16, 0.30, max(o.r, max(o.g, o.b)) - low));
		o = mix(o, dot(o, vec3(0.299, 0.587, 0.114)) * vec3(0.985, 1.0, 1.045), 0.62 * pale * by_day * (1.0 - overcast));
	}
	o = atmosphere(o, SCREEN_UV);
	if (pall > 0.0) {
		o = pall_on(o, SCREEN_UV);
	}
	if (ash > 0.0 || embers > 0.0) {
		o = ash_on(o, SCREEN_UV);
	}
	if (rain > 0.0) {
		o = rain_on(o, SCREEN_UV, night_sky);
	}
	if (snow > 0.0) {
		o = snow_on(o, SCREEN_UV, night_sky);
	}
	COLOR = vec4(clamp(o, 0.0, 1.0), 1.0);
}

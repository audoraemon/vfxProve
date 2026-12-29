// The face of the tsunami: one long standing wall of sea, low at one end and tallest toward the other. Dark water is
// drawn up from the trough, thins and glows toward the top, and the crest breaks over it in heavy falling foam; torn
// foam lace runs up the face with the current and whitewater boils along the foot. Water and foam: sea.gdshaderinc.
// Quad: UV.x 0..1 along the wall (left -> right on screen), UV.y 0 top .. 1 bottom. Art pixels:
// x = UV.x * length_px, y = height above the baseline (negative below it, down to -bottom_px).
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/billow.gdshaderinc"
#include "res://shaders/sea.gdshaderinc"

uniform float length_px = 200.0;
uniform float top_px = 160.0;
uniform float bottom_px = 18.0;
uniform float max_height = 130.0;
// 0..1 rise and curl.
uniform float height = 1.0;
uniform float curl = 1.0;
uniform float hoods = 4.0;
uniform float fade = 1.0;
uniform float seed = 0.0;
// 1 mirrors the wall so its curls and tall end lean the way the wave travels on screen.
uniform float mirror = 0.0;
// 0 = face toward the camera (curls), 1 = the back of the wave as it travels away (smooth slope, foam over the top).
uniform float back_view = 0.0;

// Wall envelope along its length: low ramp on the left, tallest around 70-80%, short drop at the right.
// TsunamiWave._envelope() is the same line in GDScript.
float envelope(float u) {
	float ramp = mix(0.55, 1.0, smoothstep(0.0, 0.5, u));
	float right = sqrt(max(1.0 - pow(smoothstep(0.74, 1.0, u), 2.0), 0.0));
	return ramp * mix(0.12, 1.0, right) * smoothstep(0.0, 0.04, u) * smoothstep(1.0, 0.985, u);
}

// The crest over one roller (fx 0..1 left to right): a shallow swell. TsunamiWave._hood_shape() in GDScript.
float hood_shape(float fx) {
	return 0.8 + 0.2 * pow(sin(3.14159 * pow(fx, 1.4)), 0.7);
}

void fragment() {
	float t = u_time;
	float x = floor(UV.x * length_px);
	if (mirror > 0.5) {
		x = length_px - 1.0 - x;
	}
	float y = floor((1.0 - UV.y) * (top_px + bottom_px) - bottom_px);
	float u = x / length_px;
	float hmax = max_height * height;
	if (hmax < 2.0) discard;
	float cv = curl * (1.0 - back_view);

	float cells = u * hoods + seed;
	float fx = fract(cells);
	float env = envelope(u);
	float shape = mix(0.86, hood_shape(fx), mix(cv, curl * 0.5, back_view));
	float smooth_crest = max(hmax * env * shape, 1.0);
	// The torn top edge: heaps of foam riding the crest.
	float crest = smooth_crest + (fbm(vec2(x * 0.045 + seed * 3.0, t * 0.7)) - 0.42) * smooth_crest * 0.16;
	crest += (vnoise(vec2(x * 0.16 - t * 1.2, t * 1.6 + seed)) - 0.4) * 9.0 * env * height;
	vec2 p = vec2(x, y);
	if (env < 0.03) discard;

	if (y > crest) {
		// Spindrift blown back off the crest: thin veils and single drops.
		float above = (y - crest) / (max_height * 0.30 * max(height, 0.2));
		if (above > 1.0) discard;
		float veil = fbm(vec2(x * 0.045 + t * 1.3, y * 0.075 - t * 2.1));
		float drop_on = step(0.965, hash21(floor(vec2(x, y + floor(t * 40.0)) * 0.5)));
		if (veil > 0.50 + above * 0.34) {
			COLOR = vec4(FOAM_MID, 0.5 * fade);
		} else if (drop_on * step(above, 0.8) > 0.5) {
			COLOR = vec4(FOAM_LIT, 0.9 * fade);
		} else {
			discard;
		}
	} else {
		float d = crest - y;
		float yn = clamp(y / smooth_crest, 0.0, 1.0);
		// The water leans over toward the break as it is drawn up the face.
		float s = x - cv * smooth_crest * 0.42 * yn * yn;
		float up = y * 0.022 - t * 1.05;

		// Water: a pale skirt at the foot, the dark trough, then thinner and brighter to the lip.
		float light = 0.20 + 0.10 * (1.0 - smoothstep(0.0, 0.22, yn)) + 0.50 * smoothstep(0.26, 0.95, yn);
		light += (fbm(vec2(s * 0.022 + seed * 5.0, up * 0.55)) - 0.44) * 0.42;
		// Long threads of the current running up it.
		float thread = vnoise(vec2(s * 0.24, up * 1.6)) * 0.6 + vnoise(vec2(s * 0.52 + 9.0, up * 2.6)) * 0.4;
		light += (thread - 0.5) * 0.30 * mix(0.6, 1.0, yn);
		// Each roller turns from the light on its far side.
		light -= smoothstep(0.55, 1.0, fx) * 0.12 * cv;
		// The back of the wave is a long dark slope.
		light = mix(light, 0.16 + 0.34 * yn * yn + (thread - 0.5) * 0.16, back_view);

		// The breaking lip hangs in tongues of different lengths and shades the water under it.
		float tongue = fbm(vec2(s * 0.034 + seed * 7.0, t * 0.32));
		float lip = smooth_crest * mix(0.05, 0.10 + 0.46 * smoothstep(0.36, 0.72, tongue), max(cv, back_view * 0.6));
		lip += (vnoise(vec2(s * 0.21, t * 1.3 + y * 0.05)) - 0.35) * 12.0 * height;
		light -= (1.0 - smoothstep(lip, lip + smooth_crest * 0.20, d)) * 0.26 * cv;
		vec3 c = sea_tone(clamp(light, 0.0, 0.999), p);

		// Foam lace carried up the face, thicker toward the lip.
		vec2 q = vec2(s * 0.040 + seed * 11.0, up * 1.15);
		float wide = mix(0.045, 0.17, smoothstep(0.15, 0.9, yn));
		if (foam_lace(q, t * 0.5, wide) > 0.5) {
			c = yn > 0.62 ? FOAM_MID : (yn > 0.3 ? FOAM_SHADE : SEA_LIT);
		} else if (foam_lace(q * 2.1 + 4.0, t * 0.7, wide * 0.55) > 0.5) {
			c = yn > 0.55 ? FOAM_SHADE : SEA_GLASS;
		}

		// Strands falling out of the lip.
		float fall_n = vnoise(vec2(s * 0.34, y * 0.045 + t * 1.9));
		float strand = 1.0 - smoothstep(lip, lip + smooth_crest * 0.30, d);
		if (d > lip && fall_n > 1.0 - 0.52 * strand) {
			c = fall_n > 1.12 - 0.52 * strand ? FOAM_MID : FOAM_SHADE;
		}
		if (d <= lip) {
			// Foam tumbling down the front; the underside of each tongue is in shade.
			float under = smoothstep(0.45, 1.0, d / max(lip, 1.0));
			c = foam_tone(billow_light(vec2(s, y + t * 34.0)) + 0.10 - 0.34 * under);
		}

		// Whitewater at the foot: heaps that rise and fall, spilling forward over the ground.
		// It runs out to nothing at the wall's two ends.
		float ends = smoothstep(0.0, 0.10, u + (vnoise(vec2(y * 0.12, t)) - 0.5) * 0.03) * smoothstep(1.0, 0.90, u + (vnoise(vec2(y * 0.12, t + 5.0)) - 0.5) * 0.03);
		float heap = 7.0 + smooth_crest * 0.21 * (0.35 + fbm(vec2(x * 0.045 - t * 0.5, t * 0.8 + seed)));
		heap += (vnoise(vec2(x * 0.17 + t, t * 2.2)) - 0.5) * 7.0;
		heap *= ends;
		float reach = ends * bottom_px * (0.28 + 0.72 * vnoise(vec2(x * 0.075 + seed, t * 1.1)));
		if (y < -reach) discard;
		if (y < heap) {
			float low = 1.0 - smoothstep(-reach, heap * 0.5, y);
			float mist = smoothstep(heap - 5.0, heap, y);
			c = foam_tone(billow_light(vec2(x + t * 9.0, y - t * 11.0)) + 0.08 - 0.42 * low + 0.10 * mist);
			if (y < -reach + 2.0) {
				c = SEA_MID;
			}
		}
		COLOR = vec4(c, fade);
	}
	if (COLOR.a <= 0.01) discard;
}

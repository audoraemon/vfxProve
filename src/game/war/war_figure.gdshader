shader_type canvas_item;
// The War Field's palette-key shader (Crusade War spec 10.1, CW22, CW29): pixels of the flat key green (#3cff3c and its two shades) take the
// god's colour, scaled by the key pixel's value so the light and shade stay; every other pixel is unchanged and the alpha is never touched,
// so the white silhouette overlay still lines up. WarPalette.remap() is the same arithmetic in GDScript (the tests run that one).

uniform vec4 god_colour = vec4(0.82, 0.82, 0.82, 1.0);
uniform float key_hue = 0.333333;
uniform float hue_window = 0.033333;
uniform float sat_min = 0.7;

// COLOR in fragment() is already the texel times the draw colour: keep the draw colour apart (vertex COLOR) and multiply it in once.
varying vec4 draw_colour;

vec3 to_hsv(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float d = mx - mn;
	float h = 0.0;
	if (d > 0.00001) {
		if (mx == c.r) {
			h = mod((c.g - c.b) / d, 6.0);
		} else if (mx == c.g) {
			h = (c.b - c.r) / d + 2.0;
		} else {
			h = (c.r - c.g) / d + 4.0;
		}
		h /= 6.0;
	}
	return vec3(h, mx > 0.0 ? d / mx : 0.0, mx);
}

void vertex() {
	draw_colour = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 hsv = to_hsv(t.rgb);
	float dh = abs(hsv.x - key_hue);
	dh = min(dh, 1.0 - dh);
	if (t.a > 0.0 && dh <= hue_window && hsv.y > sat_min) {
		t.rgb = god_colour.rgb * hsv.z;
	}
	COLOR = t * draw_colour;
}

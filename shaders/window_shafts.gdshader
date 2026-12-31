// The shafts over a window's light: dusty air that the sun shines through. Each art pixel looks along the sun's way down to the ground and adds
// up the glass that way leads through, so a shaft stands over its own pane, and overlapping ones grow brighter. The quad lies on the screen; its
// foot is the window's ground ellipse, and it reaches `tall` px up the sun's way.
shader_type canvas_item;
render_mode blend_premul_alpha;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/window.gdshaderinc"

uniform float gain = 1.0;
// More by night, whose own tone lies over the picture.
uniform float bright = 1.0;
// How much of what lies behind a shaft the lit dust takes away. Low over a house by day: its colours stay, only brighter.
uniform float veil = 0.70;
uniform float shade = 0.10;
uniform float tall = 220.0;
uniform vec2 half_size = vec2(4.0);
// The quad: its size in px, and where the window's middle lies in it.
uniform vec2 size_px = vec2(400.0);
uniform vec2 middle = vec2(200.0, 300.0);
// px the light goes sideways and down the screen for each px it falls (TownShadows.SUN, and the fall itself).
const vec2 FALL = vec2(0.5, 1.24);
const int LOOKS = 14;

void fragment() {
	vec2 s = floor(UV * size_px) + 0.5 - middle;
	// The ground corner to corner: x - y across the screen, x + y down it.
	float lean = FALL.x / FALL.y;
	float u = s.x - lean * s.y;  // the way's place across the shafts
	vec2 ext = vec2((half_size.x + half_size.y) * 32.0, (half_size.x + half_size.y) * 16.0);
	// Where this way crosses the window on the ground: from y0 to y1 down the screen.
	float y0;
	float y1;
	if (half_size.x == half_size.y) {
		vec2 e = vec2(45.255, 22.627) * half_size.x;
		float a = lean * lean / (e.x * e.x) + 1.0 / (e.y * e.y);
		float b = lean * u / (e.x * e.x);
		float c = u * u / (e.x * e.x) - 1.0;
		float q = b * b - a * c;
		if (q <= 0.0) discard;
		y0 = (-b - sqrt(q)) / a;
		y1 = (-b + sqrt(q)) / a;
	} else {
		// The rectangle's corners: |gx| < hx and |gy| < hy with gx = (x/32 + y/16)/2, gy = (y/16 - x/32)/2, x = u + lean * y.
		float kx = (lean / 32.0 + 1.0 / 16.0) * 0.5;
		float ky = (1.0 / 16.0 - lean / 32.0) * 0.5;
		float bx = u / 64.0;
		y0 = max((-half_size.x - bx) / kx, (-half_size.y + bx) / ky);
		y1 = min((half_size.x - bx) / kx, (half_size.y + bx) / ky);
		if (y1 <= y0) discard;
	}
	if (s.y >= y1) discard;
	float dy = (y1 - y0) / float(LOOKS);
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int i = 0; i < LOOKS; i++) {
		float y = y0 + (float(i) + 0.5) * dy;
		float above = (y - s.y) / FALL.y;  // how high over the ground this way passes here
		float near = clamp((y - s.y) / dy + 0.5, 0.0, 1.0);
		if (near <= 0.0 || above > tall) continue;
		vec2 at = vec2(u + lean * y, y);
		vec2 g = vec2(at.x / 32.0 + at.y / 16.0, at.y / 16.0 - at.x / 32.0) * 0.5;
		float deep;
		vec4 l = light_at(g / half_size / squeeze, 0.012, deep);
		float high = 1.0 - above / tall;
		float w = near * high;
		sum += l.rgb * l.a * w;
		all += l.a * w;
	}
	if (all <= 0.0) discard;
	vec3 tint = sum / all;
	// As much air as the light has crossed, against a way through the whole window.
	float v = all * dy / (min(half_size.x, half_size.y) * 22.627);
	vec2 along = vec2(u, s.y);
	// Dust: long wreaths that drift across the shafts, and finer smoke in them.
	float dust = vnoise(vec2(along.x * 0.030 + u_time * 0.16, along.y * 0.011 - u_time * 0.10)) * 0.65
		+ vnoise(vec2(along.x * 0.095 - u_time * 0.12, along.y * 0.034 + u_time * 0.18)) * 0.35;
	v *= (0.35 + 1.30 * dust) * gain;
	float t = floor(v * 9.0 + 0.30 + (vnoise(s * 0.33) - 0.5) * 0.45) / 9.0;
	// Motes that catch the light, one here and there, sinking slowly.
	vec2 cell = floor((s + vec2(u_time * 3.0, -u_time * 5.0)) / 11.0);
	vec2 spot = floor((s + vec2(u_time * 3.0, -u_time * 5.0)) - cell * 11.0);
	vec2 h = hash22c(cell);
	bool mote = h.x > 0.80 && spot == floor(h * 97.0 - floor(h * 97.0 / 11.0) * 11.0) && v > 0.10;
	float glint = mote ? 0.5 + 0.5 * sin(u_time * 2.2 + h.y * 40.0) : 0.0;
	if (t <= 0.0 && glint <= 0.3) discard;
	t = clamp(t, 0.0, 1.0);
	// Over into the light's own colour and never past it, as on the ground.
	float c = t * 0.40;
	vec3 rgb = tint * 0.96 * min(c * bright, 0.45) + (glint > 0.3 ? vec3(0.42, 0.38, 0.28) * min(gain, 1.0) * min(v * 4.0, 1.0) : vec3(0.0));
	COLOR = vec4(rgb, max(c * veil, shade * t));
}

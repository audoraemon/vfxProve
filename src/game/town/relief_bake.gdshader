// One building's lamplight, pixel by pixel (TownRelief): every lamp near it, by how far the pixel is and how much its surface
// is turned to it (its face map: tools/dev/face_maps.py). Written into the light atlas, again only when one of its lamps changes: red the light, alpha the shape.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

const int MAX = 16;
uniform sampler2D art : filter_nearest;
uniform sampler2D face : filter_nearest;
uniform vec2 tex_size;
// The drawn part's top left and the front corner in the art (px), the front corner on the ground, the footprint's size.
uniform vec2 src_at;
uniform vec2 src_size;
uniform vec2 anchor;
uniform vec2 corner;
uniform vec2 fp;
uniform float mirror = 1.0;
uniform bool run = false;
// A flat top's height over the foot (px), 0 none; card: a tree or cart, upright and turned to us.
uniform float deck = 0.0;
uniform bool card = false;
uniform int count = 0;
// xyz: the lamp (ground x, y, height), w its reach; power its strength.
uniform vec4 lamp[MAX];
uniform float power[MAX];

#include "res://src/game/town/face_light.gdshaderinc"

void fragment() {
	vec2 at = floor(src_at + UV * src_size) + 0.5;
	vec2 uv = at / tex_size;
	vec4 f = card ? vec4(0.77, 0.77, 0.65, 180.0 / 255.0) : texture(face, uv);
	if (texture(art, uv).a < 0.5) {
		COLOR = vec4(0.0);
	} else {
		vec3 n = vec3(f.xy * 2.0 - 1.0, f.z);
		vec2 d = at - anchor;
		if (mirror < 0.0) {
			d.x = -d.x;
			n = n.yxz;
		}
		float kind = f.a * 255.0;
		bool left = mirror < 0.0 ? abs(kind - 230.0) < 4.0 : abs(kind - 255.0) < 4.0;
		vec3 p;
		if (card) {
			p = vec3(corner + vec2(d.x, -d.x) / 64.0 + 0.25, max(-d.y / TALL, 0.0));
		} else {
			p = face_point(d, kind, left, corner, fp, run, deck);
		}
		float v = 0.0;
		for (int i = 0; i < count; i++) {
			vec3 to = lamp[i].xyz - p;
			float r = length(to);
			float fall = max(1.0 - r * r / (lamp[i].w * lamp[i].w), 0.0);
			v += power[i] * fall * fall / (0.55 + 1.1 * r * r) * clamp(dot(normalize(n), to / max(r, 0.05)) * 0.95 + 0.05, 0.0, 1.0);
		}
		COLOR = vec4(clamp(v, 0.0, 1.0), 0.0, 0.0, 1.0);
	}
}

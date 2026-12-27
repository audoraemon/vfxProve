// One building's lamplight, pixel by pixel (TownRelief): every lamp near it, by how far the pixel is and how much its surface
// is turned to it (its face map: tools/dev/real_light/face_maps.py). Written once into the light atlas: red the light, alpha the shape.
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
// Screen pixels to one ground unit of height.
const float TALL = 38.0;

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
		} else if (deck > 0.0 && kind > 195.0 && kind < 215.0) {
			vec2 q = vec2(d.x / 32.0, (d.y + deck) / 16.0);
			p = vec3(corner + vec2(q.y + q.x, q.y - q.x) * 0.5, deck / TALL);
		} else if (kind > 215.0) {
			// A wall: along its foot by x, up it by y.
			float line = run ? d.x * 0.5 : -abs(d.x) * 0.5;
			float up = max((line - d.y) / TALL, 0.0);
			p = left ? vec3(corner.x + d.x / 32.0, corner.y, up) : vec3(corner.x, corner.y - d.x / 32.0, up);
		} else {
			// A roof, a top or a crown: over the middle of the footprint, as high as it is drawn.
			vec2 mid = corner - fp * 0.5;
			float side = clamp(d.x - (fp.y - fp.x) * 16.0, -32.0 * (fp.x + fp.y) * 0.5, 32.0 * (fp.x + fp.y) * 0.5) / 64.0;
			float up = max((-(fp.x + fp.y) * 8.0 - d.y) / TALL, 0.0);
			p = vec3(mid + vec2(side, -side), up);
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

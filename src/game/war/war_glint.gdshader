// The sun on steel (WarArrival.Glints): a star of single pixels that opens and closes once. INSTANCE_CUSTOM: when it was born, and whether it is a large one.
shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform float life = 0.5;
// World px to one of the star's: a view drawn small would leave its thin arms out.
uniform float grain = 1.0;

const float ROUND = 64.0;

varying flat float k;
varying flat float big;
varying vec2 px;

void vertex() {
	float age = clock - INSTANCE_CUSTOM.x;
	age += age < -ROUND * 0.5 ? ROUND : 0.0;
	k = age / life;
	big = INSTANCE_CUSTOM.y;
	px = VERTEX;
	VERTEX *= grain;
	if (k < 0.0 || k >= 1.0) {
		VERTEX = vec2(0.0);
	}
}

void fragment() {
	vec2 p = abs(floor(px + 0.5));
	float open = 1.0 - abs(k * 2.0 - 1.0);
	float arm = floor(open * (big > 0.5 ? 6.0 : 3.0) + 0.5);
	bool on_arm = (p.x == 0.0 && p.y <= arm) || (p.y == 0.0 && p.x <= arm) || (p.x == 1.0 && p.y == 1.0 && arm >= 3.0);
	float far = p.x + p.y;
	float halo = 0.5 * max(1.0 - length(p) / (arm + 1.0), 0.0);
	COLOR = vec4(mix(vec3(1.0, 1.0, 0.96), vec3(1.0, 0.88, 0.56), min(far / 5.0, 1.0)), (on_arm ? 1.0 - 0.10 * far : halo) * min(open * 3.0, 1.0));
}

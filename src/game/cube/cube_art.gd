class_name CubeArt
extends Node2D
## The Cube's Starlit Cloister art (Cube Awaken §4, §10 round B, §11): a tiled marble floor with the clearing's gold rings, the painted
## cloud void beyond the maze, the walls as iso prisms batched into a few chunks (never a node per wall) with a carved marble strip on
## their faces, entrance arches, the gate slots, two Believer Gates, eight prayer seats, the sacred tree (one sprite per stage, growing
## within it) and the Lantern stone. The pieces are Codex paintings fitted by tools/dev/ref_convert/cube_art.py (assets/cube/); a piece
## whose sprite is missing falls back to the round A shapes. Everything is drawn in screen space under the y-sorted world.

const WALL_H := 36.0
const CARVED := 4.0
const FLAT_Z := -8

## The round A shapes' colours (a piece whose painting is missing). Round B's surfaces carry their own (cube_art.py), under the Cube's
## own grade (CubeCity.look_grade(), about x0.87).
const MARBLE := Color(0.58, 0.61, 0.70)
const MARBLE_LIGHT := Color(0.68, 0.72, 0.82)
const MARBLE_INLAY := Color(0.46, 0.50, 0.62)
const TILE_LINE := Color(0.40, 0.44, 0.56, 0.5)
const WALL_EAST := Color(0.44, 0.48, 0.62)
const WALL_SOUTH := Color(0.36, 0.40, 0.54)
const WALL_TOP := Color(0.90, 0.84, 0.82)
const WALL_BAND := Color(0.98, 0.99, 1.0)
const VOID_BLUE := Color(0.05, 0.07, 0.17)
const VOID_FAR := Color(0.02, 0.03, 0.09)
const GOLD := Color(1.0, 0.82, 0.38)
const COLD := Color(0.46, 0.50, 0.58)
const STAR_COUNT := 160
## The painted pieces (assets/cube/, written with their anchors by cube_art.py).
const ART_DIR := "res://assets/cube/"
## The floor and wall textures repeat every FLOOR_SIZE / WALL_REPEAT screen px (cube_art.py's floor_tile(), wall_strip()).
const FLOOR_SIZE := Vector2(128.0, 64.0)
const WALL_REPEAT := 128.0
## Light from the upper left, as the paintings: the south (left) face lit, the east (right) face in shade.
const LIT_FACE := Color(1.0, 1.0, 1.0)
const SHADE_FACE := Color(0.70, 0.68, 0.80)
const STONE_GLOW := Color(0.70, 0.85, 1.0)
const PLATE := Color(0.88, 0.85, 0.86)
## The light the Cube's lanterns, braziers and tree cast (TownPools via CubeCity.look_lights()).
const FLAME := Color(1.0, 0.74, 0.40)
const TREE_LIGHT := Color(1.0, 0.82, 0.48)
## Each chamber's sky and light (higher Awakens §6). `void` the cloud sea's body, `far` its depths, `sky` its crests (The Sapling keeps
## the painting's own colours and `sky` is the tint over it), `island` the far islands, `mist` the mist and the fog's cast, `light` the
## lanterns', braziers' and tree's pools, `grade` the screen's (CubeCity.look_grade()), `hum` the pitch of the tree's hum. The Sapling's
## row is the look it always had.
const LOOKS := {
	CubeChamber.T1: {"void": VOID_BLUE, "far": VOID_FAR, "sky": Color(0.85, 0.85, 0.95), "island": ISLAND_TINT, "mist": MIST,
		"light": FLAME, "hum": 1.0, "grade": {"lift": Vector3(0.0, 0.01, 0.04), "gain": Vector3(0.74, 0.74, 0.86),
		"warm": Vector3(1.05, 1.0, 0.95), "cool": Vector3(0.96, 0.99, 1.06), "calm": 0.0, "vignette": 0.55}},
	# Deep blue, cool white gold.
	CubeChamber.T2: {"void": Color(0.03, 0.08, 0.24), "far": Color(0.01, 0.03, 0.13), "sky": Color(0.20, 0.38, 0.74),
		"island": Color(0.64, 0.78, 1.0, 0.92), "mist": Color(0.50, 0.64, 0.94),
		"light": Color(1.0, 0.90, 0.68), "hum": 0.891, "grade": {"lift": Vector3(0.0, 0.01, 0.04), "gain": Vector3(0.68, 0.74, 0.94),
		"warm": Vector3(1.05, 1.0, 0.95), "cool": Vector3(0.96, 0.99, 1.06), "calm": 0.0, "vignette": 0.55}},
	# Violet, rose gold.
	CubeChamber.T3: {"void": Color(0.11, 0.05, 0.22), "far": Color(0.05, 0.02, 0.12), "sky": Color(0.46, 0.26, 0.66),
		"island": Color(0.90, 0.72, 1.0, 0.92), "mist": Color(0.74, 0.54, 0.90),
		"light": Color(1.0, 0.66, 0.56), "hum": 0.794, "grade": {"lift": Vector3(0.0, 0.01, 0.04), "gain": Vector3(0.78, 0.68, 0.92),
		"warm": Vector3(1.05, 1.0, 0.95), "cool": Vector3(0.96, 0.99, 1.06), "calm": 0.0, "vignette": 0.55}},
	# The gold just before dawn, warm gold.
	CubeChamber.T4: {"void": Color(0.26, 0.17, 0.14), "far": Color(0.10, 0.07, 0.13), "sky": Color(0.86, 0.58, 0.32),
		"island": Color(1.0, 0.86, 0.72, 0.92), "mist": Color(0.92, 0.74, 0.58),
		"light": Color(1.0, 0.76, 0.34), "hum": 0.707, "grade": {"lift": Vector3(0.0, 0.01, 0.04), "gain": Vector3(0.90, 0.78, 0.70),
		"warm": Vector3(1.05, 1.0, 0.95), "cool": Vector3(0.96, 0.99, 1.06), "calm": 0.0, "vignette": 0.55}}}
## The one arch painting runs along ground y, so it fits the west and east walls only. It cannot be turned onto the north and south
## ones (mirrored it breaks the light's side, sheared its depth edges run the wrong way and its feet come to spikes), so those doors
## are built from the wall and pillar pieces: two jambs cut from the wall kit, a ring of the wall's stone over them, a lantern pillar
## each side. Ground units along the wall: the opening's half width (the whole gap in the outer wall, so nobody walks through a jamb), a
## jamb's width; px: the ring's rise over the jambs and its thickness. The door is several parts (the far jamb, each stone, the near jamb),
## each sorted where it stands, so a marcher goes under it and not through it.
const DOOR_HALF := 1.75
const DOOR_JAMB := 0.55
const DOOR_RISE := 34.0
const DOOR_BAND := 14.0
const DOOR_STONES := 15
## The door's depth (ground units), thinner than the wall so its top reads as an arch and not a vault.
const DOOR_DEEP := 0.5
const DOOR_STONE := Color(0.90, 0.85, 0.87)
## How often a wall piece (one ground unit) carries each decor, out of 100 (its hash, so the same every night): flowers on its top, a
## lantern on a wall's end piece, a vine or a banner on a face the camera sees.
const FLOWERS_BIG := 18
const FLOWERS_SMALL := 14
const LANTERN := 30
const VINE := 10
const BANNER := 5
## The court's corners, from the tree (ground units): a statue at the back, braziers at the other three.
const COURT_CORNER := 3.4
## The court corners that carry a piece: the back one the statue, the side ones braziers (the front one would stand on the wall).
const COURT_PIECES := 3
## The wall kit (art round C, cube_art.py wall_kit()): PANELS face panels of PANEL_W px over WALL_H rows, then the TOPS capstone
## diamonds (64 x 32) from KIT_TOP_Y. PANEL_WEIGHT: how often each panel stands on a face, out of its sum (in the sheet's order:
## statue niche, candle niche, angel, blind arches, star medallion, jasmine, sky window, plain).
const PANEL_W := 32.0
const PANELS := 8
const KIT_TOP_Y := 40.0
const TOPS := 4
const PANEL_WEIGHT := [12, 10, 7, 12, 8, 9, 8, 34]
## A wall end's pillar (out of 100 end pieces): a lantern pillar (lit), a flowered pillar, a domed pier.
const PILLAR_LANTERN := 52
const PILLAR_FLOWERS := 70
const PILLAR_DOME := 82
## Round D, the walls' read from above: the plain white texel of the kit (cube_art.py WHITE_TEXEL), a dark outline where a wall's top
## meets the floor behind it, a light rim on its lit front edge and a mid one on its shaded edge, a gold trim line low on each seen
## face; the shaded faces catch the moon toward their tops, every face darkens toward the floor.
const KIT_WHITE := Vector2(254.0, 38.0)
const RIM_DARK := Color(0.16, 0.12, 0.26)
const RIM_LIT := Color(1.0, 0.96, 0.88)
const RIM_MID := Color(0.80, 0.78, 0.90)
const TRIM := Color(0.92, 0.70, 0.36)
const TRIM_UP := 4.0
const MOON := Color(0.80, 0.86, 1.0)
const FACE_FOOT := 0.16
## The tree's radiance (additive): rays and a glow that swell with its growth; the seats' candles and halos; the gates' runes.
const RAYS := 9
const RAY_GOLD := Color(1.0, 0.82, 0.46)
const SEAT_CANDLE := Color(0.98, 0.94, 0.84)
const RUNE := Color(0.62, 0.86, 1.0)
## A quarter's salute (seconds the whole ring stands) and its wave of light over the court.
const SALUTE := 3.2
## The walk grid's cell (ground units).
const WALK_CELL := 0.5
const SALUTE_WAVE := 1.6
## Fireflies over the maze; the void's parallax (the share of the camera's travel it follows: farther looks slower).
const FIREFLIES := 46
## Round E, the Cube alive: a gate stone rises out of the floor (or sinks) over GATE_TIME seconds with a shudder and a puff of dust;
## the tree bursts gold at every GROWTH_STEP percent; the Lantern stone flares and smoulders while lit; an opening Believer Gate
## flashes; the kneeling believers' chant rises to the tree as motes, rings of light pulse out from the tree while it grows; wisps
## drift down the corridors; stars twinkle and fall in the sky.
const GATE_TIME := 0.6
## A moving gate stone sinks into a dark slot: drawn whole, shifted down by up to its wall height, and cut where it passes below its
## footprint's front edges (GATE_CLIP), so it goes into the floor along the iso floor line, not a flat screen line.
const GATE_SLOT := Color(0.07, 0.05, 0.14)
const GATE_CLIP := """shader_type canvas_item;
uniform vec2 d;
uniform vec2 c;
uniform vec2 b;
uniform float clip = 0.0;
varying vec2 lp;
void vertex() { lp = VERTEX; }
float front(float x) {
	if (x <= c.x) { return mix(d.y, c.y, clamp((x - d.x) / max(c.x - d.x, 0.001), 0.0, 1.0)); }
	return mix(c.y, b.y, clamp((x - c.x) / max(b.x - c.x, 0.001), 0.0, 1.0));
}
void fragment() {
	if (clip > 0.5 && (lp.y > front(lp.x) + 0.5 || lp.x < d.x - 0.5 || lp.x > b.x + 0.5)) { discard; }
}
"""
## The fog: the painted cloud sea drifting over the maze in two layers, a ground mist the walls rise out of (under the walls and the
## people) and a thin veil over everything that thickens toward the screen's edges, so the court stays clear.
const FOG_SHADER := """shader_type canvas_item;
uniform vec2 drift1;
uniform vec2 drift2;
uniform float strength;
uniform float edge;
uniform vec3 tint;
uniform vec2 court;
uniform float clear_r;
varying vec2 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float a1 = texture(TEXTURE, UV * 0.45 + TIME * drift1).r;
	float a2 = texture(TEXTURE, UV * 0.9 + vec2(0.37, 0.11) + TIME * drift2).r;
	float dens = smoothstep(0.10, 0.26, a1) * 0.75 + smoothstep(0.12, 0.30, a2) * 0.45;
	float rim = smoothstep(0.12, 0.72, length((SCREEN_UV - 0.5) * vec2(1.0, 1.3)) * 1.35);
	float open = smoothstep(clear_r * 0.55, clear_r * 1.25, length((lp - court) * vec2(1.0, 2.0)));
	COLOR = vec4(tint, clamp(dens * strength * mix(1.0, rim, edge) * open, 0.0, 1.0));
}
"""
## Round F. The counter-rite: while the Lantern stone burns a cold red creeps from it to the tree over BLIGHT_TIME seconds, the tree's
## light and the court dim (BLIGHT_DIM) and a choking ring closes on the tree. The tree's growth shows smoothly (its drawn percent eases
## toward the real one at SHOWN_RATE a second; a new painting fades in over FORM_TIME). The end: dawn with the tree ripe raises a pillar
## of light, warms the sky and clears the fog over END_TIME; dawn with it unripe withers the tree grey and thickens the fog. The party
## carries torches (a warm pool under each and a flame).
const BLIGHT_TIME := 1.6
const BLIGHT := Color(0.86, 0.16, 0.22)
const BLIGHT_DIM := 0.7
const SHOWN_RATE := 12.0
const FORM_TIME := 0.9
const END_TIME := 2.5
const DAWN_SKY := Color(1.32, 1.08, 1.0)
const WITHER := Color(0.55, 0.53, 0.6)
const TORCH := Color(1.0, 0.62, 0.28)
const MIST_LOW := 0.62
const MIST_HIGH := 0.40
const GATE_SHAKE := 1.0
const GROWTH_STEP := 10.0
const CHANT_MOTES := 3
const CHANT := Color(1.0, 0.86, 0.50)
const RING_PERIOD := 2.6
const WISPS := 10
const TWINKLES := 48
const SHOOT_PERIOD := 4.5
## Whether the hanging decor sways (a child a chunk: a draw call each).
const SWAY := true
const PARALLAX := 0.2
## The far islands: piece, a point on the floor's edge (in units of the maze's half width: the south-west edge y = 1, the south-east
## x = 1, the north-west x = -1, the north-east y = -1), how far straight down (+) or up (-) the screen from it they hang (px), scale.
const ISLANDS := [["island_0", Vector2(-0.6, 1.0), 300.0, 1.0], ["island_2", Vector2(0.15, 1.0), 270.0, 0.85],
	["island_1", Vector2(1.0, -0.6), 280.0, 0.9], ["island_3", Vector2(1.0, 0.25), 260.0, 1.0],
	["island_3", Vector2(-1.0, -0.3), -150.0, 0.8], ["island_1", Vector2(-0.3, -1.0), -170.0, 0.8]]
const ISLAND_TINT := Color(0.80, 0.84, 1.0, 0.92)
const MIST := Color(0.66, 0.66, 0.90)
## Floor details, per maze cell out of 100 (its hash): a gold star plate at its centre, a gold ring, a rosette slab, a cracked
## slab; a second roll scatters petals. Slabs are tinted into the night paving.
const DETAIL_TINT := Color(0.82, 0.80, 0.86)
## The Cube's people dressed for the cloister (art round C, step 6): every cloth pixel of the people atlas (not skin, not the
## white silhouette pass) is mapped by its brightness onto a three-stop ramp. One shared material a group, so they still batch.
const DRESS := {
	&"believer": [Color(0.17, 0.19, 0.46), Color(0.40, 0.48, 0.86), Color(1.0, 0.87, 0.52)],
	&"soldier": [Color(0.46, 0.48, 0.58), Color(0.80, 0.83, 0.92), Color(1.0, 1.0, 1.0)],
	&"inquisitor": [Color(0.42, 0.38, 0.46), Color(0.86, 0.84, 0.88), Color(1.0, 1.0, 1.0)],
}
const DRESS_SHADER := """shader_type canvas_item;
uniform vec3 dark;
uniform vec3 mid;
uniform vec3 light;
// 1: the ramp's own colours (the believers); 0: the ramp over the painting's (COLOR holds the texture already), as the Lantern's men were tuned.
uniform float whole = 0.0;
varying vec4 tone;
void vertex() {
	tone = COLOR;
}
vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 h = hsv(t.rgb);
	bool skin = h.x > 0.02 && h.x < 0.11 && h.y > 0.22 && h.y < 0.72 && h.z > 0.38;
	bool blank = h.y < 0.03 && h.z > 0.97;
	if (!skin && !blank) {
		float l = clamp(dot(t.rgb, vec3(0.299, 0.587, 0.114)) * 1.5, 0.0, 1.0);
		t.rgb = l < 0.6 ? mix(dark, mid, l / 0.6) : mix(mid, light, (l - 0.6) / 0.4);
	}
	COLOR = t * mix(COLOR, tone, whole);
}
"""
static var _dress := {}
## The golden motes over the tree and the drifting petals.
const MOTES := 26
const PETALS := 70

static var _tex := {}
static var _man := {}
## Every wall piece's origin (snapped to the half unit), for which faces show (wall_decor()); built in _build_chunks().
static var _wall_set := {}

var maze: CubeMaze
var _chunks: Array[Node2D] = []
var _parts: Array[Part] = []
var _percent := 0.0
var _stone_lit := false
## The kneeling believers' ground points and whether the tree grows (the director, CubeDirector._settle(); look only).
var _chanters: PackedVector2Array = PackedVector2Array()
var _growing := false
## One-shot bursts by name (CubeArt.burst()).
var _bursts := {}
## Round F: the counter-rite's reach (0 to 1), the tree's drawn percent, the painting it fades from and how far (0 to 1), the end
## (0 none, 1 dawn ripe, -1 dawn unripe) and its age (_end_t), the party's torches (ground points).
var _blight := 0.0
## An inquisitor in the court makes for the stone (second review): a dashed red line marches from it to the tree. _warn: 0 to 1, eased.
var _stone_warn := false
var _warn := 0.0
var _shown := 0.0
var _form_from := ""
var _form_t := 1.0
var _form_now := ""
var _end := 0
var _torches := PackedVector2Array()
var _last_ms := 0
## The first review's round: the kneelers by seat (Person or null; CubeBelievers.by_seat()), the chant's clock, the ring's mood and when it began,
## the seconds left of a quarter's salute, and the awakening scene (CubeAwakening) that takes the tree apart.
var _kneelers: Array = []
var _chant_t := 0.0
var _mood := CubeChant.Mood.REST
var _mood_t := 0.0
var _salute := 0.0
var _end_t := 0.0
var awakening: CubeAwakening
## The built doors' jambs (_door_jamb()), by their ground rect.
var _jamb_meshes := {}


## One piece that changes or sorts on its own: a gate, a Believer Gate, the tree, the stone, an arch or the seats.
class Part extends Node2D:
	var art: CubeArt
	var kind: StringName
	var index := 0
	var at := Vector2.ZERO
	var on := false
	## Redrawn every frame (candles, runes): set_process(true) with pulse.
	var pulse := false
	## A gate stone's height out of the floor, 0 (lowered) to 1 (raised), easing toward `on`.
	var lift := 0.0

	func _draw() -> void:
		art._draw_part(self)

	## A brazier's flame breathes (the light pool flickers with it, TownPools); a pulsing part redraws.
	func _process(delta: float) -> void:
		if kind == &"gate":
			lift = move_toward(lift, 1.0 if on else 0.0, delta / GATE_TIME)
		if pulse:
			queue_redraw()
			return
		var t := Time.get_ticks_msec() * 0.001 + float(index) * 1.7
		self_modulate = Color(1.0, 0.94 + 0.06 * sin(t * 7.0) * sin(t * 3.3), 0.9 + 0.1 * sin(t * 5.1), 1.0)


## A fog layer: the cloud painting, drifting, in a pale lavender (see FOG_SHADER). `high`: the veil over everything, else the ground mist.
class Fog extends Node2D:
	var art: CubeArt
	var high := false

	func _ready() -> void:
		var sh := Shader.new()
		sh.code = FOG_SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("drift1", Vector2(0.006, 0.002) if high else Vector2(-0.004, 0.003))
		mat.set_shader_parameter("drift2", Vector2(-0.003, 0.004) if high else Vector2(0.005, -0.002))
		mat.set_shader_parameter("strength", MIST_HIGH if high else MIST_LOW)
		mat.set_shader_parameter("edge", 0.85 if high else 0.35)
		var cast := CubeArt.look_of(art.maze.chamber).mist as Color
		var tint := Vector3(0.86, 0.86, 1.0) if high else Vector3(0.80, 0.80, 0.98)
		mat.set_shader_parameter("tint", tint * Vector3(cast.r / MIST.r, cast.g / MIST.g, cast.b / MIST.b))
		mat.set_shader_parameter("court", Iso.ground_to_screen(art.maze.court().get_center()))
		mat.set_shader_parameter("clear_r", art.maze.court().size.x * 32.0)
		material = mat

	## The end moves the fog: dawn clears it, the withering thickens it.
	func _process(_delta: float) -> void:
		if art._end == 0:
			return
		var f := clampf(art.end_age() / END_TIME, 0.0, 1.0)
		var base := MIST_HIGH if high else MIST_LOW
		(material as ShaderMaterial).set_shader_parameter("strength", base * (1.0 - f) if art._end > 0 else base * (1.0 + 0.7 * f))

	func _draw() -> void:
		var clouds := CubeArt.texture("clouds")
		if clouds == null:
			return
		var pts := CubeArt._poly(art.maze.chamber.map.grow(6.0))
		var uvs := PackedVector2Array()
		for q in pts:
			uvs.append(q / (clouds.get_size() * 2.0))
		draw_polygon(pts, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), uvs, clouds)


## The counter-rite (a floor-level node): a cold red shadow over the court, a wavering vein from the Lantern stone to the tree with red
## sparks running along it, and a ring choking the tree's foot; all scaled by CubeArt._blight.
class Blight extends Node2D:
	var art: CubeArt

	func _process(_delta: float) -> void:
		if art._blight > 0.0 or art._warn > 0.0 or visible:
			visible = art._blight > 0.001 or art._warn > 0.001
			queue_redraw()

	func _draw() -> void:
		var b := art._blight
		var t := Time.get_ticks_msec() * 0.001
		var tree := Iso.ground_to_screen(art.maze.tree_at())
		var stone := Iso.ground_to_screen(art.maze.stone_at())
		if art._warn > 0.001:
			_threat(stone, tree, t, art._warn * (1.0 - b))
		if b <= 0.001:
			return
		var reach := art.maze.court().size.x * 0.5 * 32.0
		draw_set_transform(tree, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, reach * 1.1, Color(0.22, 0.02, 0.12, 0.22 * b))
		draw_arc(Vector2.ZERO, 34.0 + 6.0 * sin(t * 2.4), 0.0, TAU, 48, Color(BLIGHT, 0.65 * b), 3.0)
		draw_arc(Vector2.ZERO, 46.0 + 4.0 * sin(t * 1.7 + 1.0), 0.0, TAU, 48, Color(BLIGHT, 0.35 * b), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var vein := PackedVector2Array()
		var steps := 28
		var side := (tree - stone).orthogonal().normalized()
		for k in steps + 1:
			var f := float(k) / float(steps)
			if f > b:
				break
			vein.append(stone.lerp(tree, f) + side * sin(f * 9.0 + t * 2.0) * 7.0 * sin(f * PI))
		if vein.size() >= 2:
			draw_polyline(vein, Color(BLIGHT, 0.25), 6.0)
			draw_polyline(vein, Color(BLIGHT, 0.8), 2.0)
			for k in 10:
				var f := fposmod(t * 0.4 + float(k) / 10.0, 1.0) * b
				var at := stone.lerp(tree, f) + side * sin(f * 9.0 + t * 2.0) * 7.0 * sin(f * PI)
				draw_rect(Rect2(at.round() - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.45, 0.45, 0.9 * sin(f / maxf(b, 0.01) * PI)))


	## What the stone would do, before it burns: red dashes marching from it to the tree, a ring at each end.
	func _threat(stone: Vector2, tree: Vector2, t: float, a: float) -> void:
		var beat := 0.75 + 0.25 * sin(t * 7.0)
		var long := stone.distance_to(tree)
		var dir := (tree - stone) / maxf(long, 0.001)
		var at := fposmod(t * 26.0, 14.0) - 14.0
		while at < long:
			var from := maxf(at, 0.0)
			var to := minf(at + 8.0, long)
			if to > from:
				draw_line(stone + dir * from, stone + dir * to, Color(0.16, 0.0, 0.05, 0.6 * a), 5.0)
				draw_line(stone + dir * from, stone + dir * to, Color(BLIGHT, 0.95 * a * beat), 3.0)
			at += 14.0
		for end: Vector2 in [stone, tree]:
			draw_set_transform(end, 0.0, Vector2(1.0, 0.5))
			draw_arc(Vector2.ZERO, 26.0 + 3.0 * sin(t * 7.0), 0.0, TAU, 40, Color(BLIGHT, 0.8 * a * beat), 2.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The party's torches: a warm pool of light under each (over walls and people alike, added light) and a small flame at the hand.
class Torches extends Node2D:
	var art: CubeArt
	var _dot: Texture2D

	func _ready() -> void:
		_dot = CubeArt._soft_dot()
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add

	func _process(_delta: float) -> void:
		if not art._torches.is_empty() or visible:
			visible = not art._torches.is_empty()
			queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() * 0.001
		for i in art._torches.size():
			var at := Iso.ground_to_screen(art._torches[i])
			var fl := 0.85 + 0.1 * sin(t * 9.0 + float(i) * 2.0) + 0.05 * sin(t * 23.0 + float(i))
			draw_texture_rect(_dot, Rect2(at - Vector2(84.0, 46.0) * fl, Vector2(168.0, 92.0) * fl), false, Color(TORCH, 0.30 * fl))
			var hand := at + Vector2(7.0, -24.0)
			draw_texture_rect(_dot, Rect2(hand - Vector2(14.0, 14.0), Vector2(28.0, 28.0)), false, Color(TORCH, 0.55 * fl))
			draw_rect(Rect2(hand.round() + Vector2(-1.0, -3.0 - roundf(fl * 2.0)), Vector2(2.0, 3.0 + roundf(fl * 2.0))), Color(1.0, 0.85, 0.5, 0.95))


## The chant: motes rising from each kneeling believer and arcing into the tree's crown while it grows (added light, one node).
class Chant extends Node2D:
	var art: CubeArt

	func _process(_delta: float) -> void:
		if art._growing or visible:
			queue_redraw()

	func _draw() -> void:
		if not art._growing:
			return
		var t := Time.get_ticks_msec() * 0.001
		var grow := 0.35 + 0.65 * art._percent / 100.0
		var crown := Iso.ground_to_screen(art.maze.tree_at() + Vector2(0.4, 0.4)) + Vector2(0.0, -52.0 * grow)
		for i in art._chanters.size():
			var up := CubeChant.height(CubeChant.round_at(i, art._chant_t, art.maze.seats().size())) if art._salute <= 0.0 else 1.0
			var head := Iso.ground_to_screen(art._chanters[i]) + Vector2(0.0, -12.0 - 12.0 * up)
			if up > 0.05:
				# The one whose turn it is: light between the hands and a thread of it running up into the crown.
				for j in 3:
					draw_circle(head, (9.0 - 2.5 * float(j)) * up, Color(CHANT, 0.10 * up))
				var from := head
				for s in 12:
					var fs := float(s + 1) / 12.0
					var to := head.lerp(crown, fs) + Vector2(0.0, -sin(fs * PI) * 26.0)
					draw_line(from, to, Color(CHANT, 0.32 * up * (0.7 + 0.3 * sin(t * 9.0 - fs * 9.0))), 1.0)
					from = to
			for k in CHANT_MOTES:
				var f := fposmod(t * 0.33 + float(i) * 0.37 + float(k) / float(CHANT_MOTES), 1.0)
				var at := head.lerp(crown, f) + Vector2(sin(f * TAU + float(i)) * 4.0, -sin(f * PI) * 26.0)
				var a := sin(f * PI) * 0.8
				var q := at.round()
				draw_rect(Rect2(q - Vector2(1.0, 0.0), Vector2(3.0, 1.0)), Color(CHANT, a * 0.45))
				draw_rect(Rect2(q - Vector2(0.0, 1.0), Vector2(1.0, 3.0)), Color(CHANT, a * 0.45))
				draw_rect(Rect2(q, Vector2(1.0, 1.0)), Color(1.0, 0.97, 0.85, a))


## The sky's life (a child of the Void, so it slides with it): stars twinkling over the clouds, and now and then a falling star.
class Starfall extends Node2D:
	var art: CubeArt

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() * 0.001
		var m := art.maze.chamber.map.grow(30.0)
		for k in TWINKLES:
			var g := Vector2(m.position.x + m.size.x * fposmod(float(k) * 0.61803 * 3.0, 1.0),
				m.position.y + m.size.y * fposmod(float(k) * 0.75487 * 7.0 + 0.11, 1.0))
			var at := Iso.ground_to_screen(g).round()
			var a := clampf(sin(t * (0.7 + 0.13 * float(k % 7)) + float(k) * 2.1), 0.0, 1.0)
			if a < 0.05:
				continue
			var c := Color(0.92, 0.94, 1.0, a)
			draw_rect(Rect2(at - Vector2(0.0, 2.0), Vector2(1.0, 5.0)), Color(c, a * 0.6))
			draw_rect(Rect2(at - Vector2(2.0, 0.0), Vector2(5.0, 1.0)), Color(c, a * 0.6))
			draw_rect(Rect2(at, Vector2(1.0, 1.0)), c)
		var n := floorf(t / SHOOT_PERIOD)
		var f := fposmod(t / SHOOT_PERIOD, 1.0)
		if f < 0.22:
			var h := CubeArt._hash(Vector2(n, n * 0.5))
			var g0 := Vector2(m.position.x + m.size.x * float(h % 1000) / 1000.0, m.position.y + m.size.y * float((h / 1000) % 1000) / 1000.0)
			var start := Iso.ground_to_screen(g0)
			var dir := Vector2(-1.0, 0.42).normalized()
			var head := start + dir * 900.0 * f
			var a := sin(f / 0.22 * PI)
			draw_line(head, head - dir * 70.0, Color(0.9, 0.92, 1.0, 0.0), 2.0)
			draw_polygon(PackedVector2Array([head + Vector2(0, -1), head + Vector2(0, 1), head - dir * 70.0]),
				PackedColorArray([Color(1, 1, 1, a), Color(1, 1, 1, a), Color(0.8, 0.85, 1.0, 0.0)]))


## The tree's radiance: soft rays and a glow, added over the night, swelling with the tree's growth and breathing.
class Radiance extends Node2D:
	var art: CubeArt

	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var grow := (0.35 + 0.65 * art._shown / 100.0) * (1.0 - BLIGHT_DIM * art._blight) * (0.0 if art._end < 0 else 1.0)
		var t := Time.get_ticks_msec() * 0.001
		var c := Vector2(0.0, -46.0 * grow)
		if art._end > 0 and art.awakening == null:
			# Dawn with the tree ripe: a pillar of light rises from it and holds, the rays doubled.
			var f := clampf(art.end_age() / END_TIME, 0.0, 1.0)
			var h := 900.0 * smoothstep(0.0, 0.5, f)
			var w := 26.0 + 30.0 * f
			var a := 0.35 * (0.85 + 0.15 * sin(t * 3.0))
			draw_polygon(PackedVector2Array([Vector2(-w, -20.0), Vector2(w, -20.0), Vector2(w * 0.4, -h), Vector2(-w * 0.4, -h)]),
				PackedColorArray([Color(RAY_GOLD, a), Color(RAY_GOLD, a), Color(RAY_GOLD, 0.0), Color(RAY_GOLD, 0.0)]))
			draw_polygon(PackedVector2Array([Vector2(-w * 0.35, -20.0), Vector2(w * 0.35, -20.0), Vector2(w * 0.12, -h), Vector2(-w * 0.12, -h)]),
				PackedColorArray([Color(1, 1, 0.9, a), Color(1, 1, 0.9, a), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))
			grow *= 1.0 + f
		for k in RAYS:
			var a := TAU * float(k) / float(RAYS) + 0.25 * sin(t * 0.21 + float(k))
			var dir := Vector2(cos(a), sin(a) * 0.62)
			var side := Vector2(-dir.y, dir.x)
			var length := (110.0 + 40.0 * sin(float(k) * 2.3)) * grow
			var alpha := (0.05 + 0.03 * sin(t * 0.9 + float(k) * 1.7)) * grow
			draw_polygon(PackedVector2Array([c + side * 5.0 * grow, c - side * 5.0 * grow, c + dir * length]),
				PackedColorArray([Color(RAY_GOLD, alpha), Color(RAY_GOLD, alpha), Color(RAY_GOLD, 0.0)]))
		for k in 4:
			draw_circle(c, (50.0 - 11.0 * float(k)) * grow, Color(RAY_GOLD, (0.012 + 0.008 * float(k)) * grow * (0.9 + 0.1 * sin(t * 1.3))))


## One batch of wall pieces with the same front depth, y-sorted at depth `front` (see _build_chunks()). `band` is that front * 2.
class Chunk extends Node2D:
	var rects: Array[Rect2] = []
	var front := 0.0
	var band := 0

	var _mesh: ArrayMesh
	var _decor: Array[Dictionary] = []

	## The walls are static: every face of every prism in one mesh with vertex colours, one draw call a chunk (Task 13: five polygons a
	## prism were five calls each).
	func _draw() -> void:
		var kit := CubeArt.texture("wall_kit")
		var tex := kit if kit != null else CubeArt.texture("wall")
		if _mesh == null:
			if kit != null:
				_mesh = CubeArt.kit_mesh(rects, WALL_H, Vector2(0.0, front * 16.0), kit.get_size(), CubeArt._wall_set)
			elif tex != null:
				_mesh = CubeArt.textured_mesh(rects, WALL_H, Vector2(0.0, front * 16.0), tex.get_size())
			else:
				_mesh = CubeArt.prism_mesh(rects, WALL_H, Vector2(0.0, front * 16.0), CubeArt.WALL_EAST, CubeArt.WALL_SOUTH, CubeArt.WALL_TOP, CubeArt.WALL_BAND)
		draw_mesh(_mesh, tex)
		_prep()
		CubeArt.draw_decor(self, _decor, false)
		if not SWAY:
			CubeArt.draw_decor(self, _decor, true)

	## The decor, grouped by piece (one draw call a texture), back to front within each; what hangs on the faces (vines, banners) goes
	## to a child that sways (drawn right after this chunk, so it sorts with it).
	func _prep() -> void:
		if not _decor.is_empty():
			return
		_decor = CubeArt.wall_decor(rects, CubeArt._wall_set)
		_decor.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return x.piece < y.piece if x.piece != y.piece else x.g.x + x.g.y < y.g.x + y.g.y)
		var hang := _decor.filter(func(d: Dictionary) -> bool: return d.hang)
		if SWAY and not hang.is_empty() and get_node_or_null("Sway") == null:
			var sway := Sway.new()
			sway.name = "Sway"
			sway.items = hang
			sway.material = CubeArt.sway_material()
			add_child.call_deferred(sway)


## A chunk's hanging decor (vines, banners), their lower ends swaying in the night air (a shared vertex shader).
class Sway extends Node2D:
	var items: Array = []

	func _draw() -> void:
		CubeArt.draw_decor(self, items, true)


## Draws `decor` (wall_decor() entries) on `ci`, a node placed at a chunk's origin: the hanging ones (`hang`) or the standing ones.
static func draw_decor(ci: CanvasItem, decor: Array, hang: bool) -> void:
	var origin: Vector2 = (ci as Node2D).position if ci is Chunk else (ci.get_parent() as Node2D).position + (ci as Node2D).position
	for d: Dictionary in decor:
		if bool(d.hang) != hang:
			continue
		var t := texture(d.piece)
		if t == null:
			continue
		var at: Vector2 = Iso.ground_to_screen(d.g) - origin + Vector2(0.0, -WALL_H)
		if d.hang:
			ci.draw_texture(t, (at + Vector2(-t.get_width() * 0.5, float(d.drop))).round(), d.tint)
		else:
			ci.draw_texture(t, (at - anchor(d.piece) + Vector2(0.0, float(d.drop))).round(), d.tint)


static var _sway: ShaderMaterial


## The hanging decor's material: each painting's lower end swings a pixel or two, slowly, out of step along the walls.
static func sway_material() -> ShaderMaterial:
	if _sway == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	VERTEX.x += sin(TIME * 1.1 + world.x * 0.031 + world.y * 0.017) * 1.8 * UV.y;
}
"""
		_sway = ShaderMaterial.new()
		_sway.shader = sh
	return _sway


## A painted piece's texture (null when the file is missing: the caller draws the round A shape).
static func texture(piece: String) -> Texture2D:
	if not _tex.has(piece):
		var path := ART_DIR + piece + ".png"
		_tex[piece] = load(path) if ResourceLoader.exists(path) else null
	return _tex[piece]


## A painted piece's ground point in its own pixels (cube_art.py's anchor: the bottom of its lowest row).
static func anchor(piece: String) -> Vector2:
	if _man.is_empty():
		var text := FileAccess.get_file_as_string(ART_DIR + "manifest.json")
		var parsed: Variant = JSON.parse_string(text) if text != "" else null
		_man = parsed if parsed is Dictionary else {"_none": true}
	var e: Variant = _man.get(piece)
	if e is Dictionary and (e as Dictionary).has("anchor"):
		var a: Array = e["anchor"]
		return Vector2(float(a[0]), float(a[1]))
	return Vector2.ZERO


func setup(m: CubeMaze) -> CubeArt:
	maze = m
	name = "CubeArt"
	# The chunks and parts sort with the people in the world layer (Battlefield's y-sorted WorldLayer): this node sorts its children into
	# the parent's order. z_index -8 parts and the floor (-9) leave the sort.
	y_sort_enabled = true
	var floor_node := Floor.new()
	floor_node.name = "CubeFloor"
	floor_node.art = self
	# Over the ground plane, under the dim layer: the town's own floor is covered.
	floor_node.z_index = -9
	floor_node.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(floor_node)
	var void_node := Void.new()
	void_node.name = "CubeVoid"
	void_node.art = self
	void_node.z_index = -10
	void_node.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(void_node)
	_build_chunks()
	var spawns := maze.entrance_spawns()
	for k in spawns.size():
		var at := Vector2(maze_half(), maze_half())
		match maze.entrance_side(k):
			&"west": at = Vector2(-at.x, spawns[k].y)
			&"east": at = Vector2(at.x, spawns[k].y)
			&"north": at = Vector2(spawns[k].x, -at.y)
			&"south": at = Vector2(spawns[k].x, at.y)
		_add_part(&"arch", k, at)
		if maze.entrance_side(k) == &"north" or maze.entrance_side(k) == &"south":
			_add_door(k)
	for i in maze.slots().size():
		var p := _add_part(&"gate", i, (maze.slots()[i].rect as Rect2).get_center())
		p.on = false
		p.z_index = FLAT_Z
		var clip := ShaderMaterial.new()
		clip.shader = _gate_clip()
		var foot := _poly(maze.slots()[i].rect, p.position)
		clip.set_shader_parameter("d", foot[3])
		clip.set_shader_parameter("c", foot[2])
		clip.set_shader_parameter("b", foot[1])
		p.material = clip
	for i in maze.believer_gates().size():
		var bg := _add_part(&"believer", i, maze.believer_gates()[i])
		var face := believer_face(i)
		if not face.is_empty():
			# Sorted at the wall face the painted door stands in, not the cell centre, so people in front of it pass over it.
			bg.position = Iso.ground_to_screen(face.sort)
	# Flat ground (the seat discs, a lowered gate's slab) lies under the y-sorted layer, over the floor, so it never paints over feet.
	_add_part(&"seats", 0, maze.tree_at()).z_index = FLAT_Z
	_add_part(&"tree", 0, maze.tree_at())
	_add_part(&"stone", 0, maze.stone_at())
	var corners := court_corners(maze)
	for i in COURT_PIECES:
		var piece := _add_part(&"statue" if i == 0 else &"brazier", i, corners[i])
		piece.set_process(piece.kind == &"brazier")
	for k: StringName in [&"seats", &"gate", &"tree"]:
		for c in get_children():
			if c is Part and (c as Part).kind == k:
				(c as Part).pulse = true
				c.set_process(true)
	_add_motion()
	return self


## The Cube's slow life (art round C): golden motes rising from the tree, jasmine petals drifting over the maze. Two particle nodes.
func _add_motion() -> void:
	var tree := _part(&"tree", 0)
	if tree != null:
		var rad := Radiance.new()
		rad.name = "Radiance"
		rad.art = self
		rad.position = Iso.ground_to_screen(maze.tree_at() + Vector2(0.4, 0.4)) - tree.position
		tree.add_child(rad)
		var motes := CPUParticles2D.new()
		motes.name = "Motes"
		motes.amount = MOTES
		motes.lifetime = 3.5
		motes.preprocess = 3.5
		motes.position = Vector2(0.0, -40.0)
		motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		motes.emission_rect_extents = Vector2(34.0, 30.0)
		motes.direction = Vector2(0.0, -1.0)
		motes.spread = 25.0
		motes.gravity = Vector2(0.0, -6.0)
		motes.initial_velocity_min = 4.0
		motes.initial_velocity_max = 10.0
		motes.scale_amount_min = 1.0
		motes.scale_amount_max = 2.0
		motes.color_ramp = _fade(Color(1.0, 0.86, 0.45))
		tree.add_child(motes)
	var petals := CPUParticles2D.new()
	petals.name = "Petals"
	petals.amount = PETALS
	petals.lifetime = 9.0
	petals.preprocess = 9.0
	petals.z_index = 2
	var half := maze_half()
	petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petals.emission_rect_extents = Vector2(half * 64.0, half * 32.0)
	petals.position = Vector2(0.0, -60.0)
	petals.direction = Vector2(0.6, 1.0)
	petals.spread = 20.0
	petals.gravity = Vector2(2.0, 4.0)
	petals.initial_velocity_min = 3.0
	petals.initial_velocity_max = 8.0
	petals.angular_velocity_min = -60.0
	petals.angular_velocity_max = 60.0
	petals.scale_amount_min = 1.0
	petals.scale_amount_max = 2.0
	petals.color_ramp = _fade(Color(0.96, 0.94, 0.98))
	add_child(petals)
	var flies := CPUParticles2D.new()
	flies.name = "Fireflies"
	flies.amount = FIREFLIES
	flies.lifetime = 6.0
	flies.preprocess = 6.0
	flies.z_index = 2
	flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flies.emission_rect_extents = Vector2(half * 64.0, half * 32.0)
	flies.position = Vector2(0.0, -14.0)
	flies.direction = Vector2(0.0, -1.0)
	flies.spread = 180.0
	flies.gravity = Vector2.ZERO
	flies.initial_velocity_min = 2.0
	flies.initial_velocity_max = 7.0
	flies.orbit_velocity_min = -0.02
	flies.orbit_velocity_max = 0.02
	flies.scale_amount_min = 1.0
	flies.scale_amount_max = 1.6
	flies.color_ramp = _fade(Color(0.95, 0.92, 0.55))
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	flies.material = add
	add_child(flies)
	var wisps := CPUParticles2D.new()
	wisps.name = "Wisps"
	wisps.amount = WISPS
	wisps.lifetime = 9.0
	wisps.preprocess = 9.0
	wisps.z_index = 2
	wisps.texture = _soft_dot()
	wisps.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	wisps.emission_rect_extents = Vector2(half * 64.0, half * 32.0)
	wisps.position = Vector2(0.0, -10.0)
	wisps.direction = Vector2(1.0, 0.5)
	wisps.spread = 180.0
	wisps.gravity = Vector2.ZERO
	wisps.initial_velocity_min = 4.0
	wisps.initial_velocity_max = 10.0
	wisps.scale_amount_min = 0.5
	wisps.scale_amount_max = 1.1
	wisps.color_ramp = _fade(Color(0.62, 0.72, 1.0, 0.5))
	wisps.material = add
	add_child(wisps)
	for high in [false, true]:
		var fog := Fog.new()
		fog.name = "FogHigh" if high else "FogLow"
		fog.art = self
		fog.high = high
		fog.z_index = 4 if high else FLAT_Z + 1
		fog.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		add_child(fog)
	var blight := Blight.new()
	blight.name = "Blight"
	blight.art = self
	blight.z_index = FLAT_Z + 2
	blight.visible = false
	add_child(blight)
	var torches := Torches.new()
	torches.name = "Torches"
	torches.art = self
	torches.z_index = 3
	torches.visible = false
	add_child(torches)
	var chant := Chant.new()
	chant.name = "Chant"
	chant.art = self
	chant.z_index = 3
	chant.material = add
	add_child(chant)
	var stone := _part(&"stone", 0)
	if stone != null:
		var embers := CPUParticles2D.new()
		embers.name = "Embers"
		embers.amount = 18
		embers.lifetime = 1.8
		embers.position = Vector2(0.0, -34.0)
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(8.0, 4.0)
		embers.direction = Vector2(0.0, -1.0)
		embers.spread = 25.0
		embers.gravity = Vector2(0.0, -12.0)
		embers.initial_velocity_min = 8.0
		embers.initial_velocity_max = 20.0
		embers.scale_amount_min = 1.0
		embers.scale_amount_max = 1.8
		embers.color_ramp = _fade(Color(1.0, 0.5, 0.2))
		embers.material = add
		embers.emitting = _stone_lit
		embers.visible = _stone_lit
		stone.add_child(embers)


## Dresses `who` as one of DRESS's groups (look only: a material on the person's node).
static func dress(who: CanvasItem, group: StringName) -> void:
	if not DRESS.has(group):
		return
	if not _dress.has(group):
		var sh := Shader.new()
		sh.code = DRESS_SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		var ramp: Array = DRESS[group]
		mat.set_shader_parameter("dark", Vector3(ramp[0].r, ramp[0].g, ramp[0].b))
		mat.set_shader_parameter("mid", Vector3(ramp[1].r, ramp[1].g, ramp[1].b))
		mat.set_shader_parameter("light", Vector3(ramp[2].r, ramp[2].g, ramp[2].b))
		mat.set_shader_parameter("whole", 1.0 if group == &"believer" else 0.0)
		_dress[group] = mat
	who.material = _dress[group]


static func _fade(c: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(c, 0.0))
	g.set_color(1, Color(c, 0.0))
	g.add_point(0.2, Color(c, 0.9))
	g.add_point(0.75, Color(c, 0.7))
	return g


## The court's four corners inside its walls, back corner (the statue's) first.
static func court_corners(m: CubeMaze) -> Array[Vector2]:
	var t := m.tree_at()
	var k := COURT_CORNER
	return [t + Vector2(-k, -k), t + Vector2(k, -k), t + Vector2(-k, k), t + Vector2(k, k)]


## A wall piece's decor (Chunk draws it after its walls): flowers or a lantern on its top, a vine or a banner hanging on a face the
## camera sees (south: no piece at y + 1; east: none at x + 1). {piece, g (ground: the top's centre, or the face's middle), hang
## (true: the sprite's top at the wall's top), drop (px down), tint, light (true: a lantern)}.
static func wall_decor(rects: Array[Rect2], walls: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in rects:
		var h := _hash(r.position)
		var c := r.get_center()
		var south := not _near(walls, r.position, Vector2(0.0, 1.0))
		var east := not _near(walls, r.position, Vector2(1.0, 0.0))
		var open_sides := int(not _near(walls, r.position, Vector2(-1.0, 0.0))) + int(not _near(walls, r.position, Vector2(0.0, -1.0))) \
			+ int(east) + int(south)
		if open_sides >= 3 and texture("pillar_lantern") != null and h % 100 < PILLAR_DOME:
			var pillar := "pillar_lantern" if h % 100 < PILLAR_LANTERN else ("pillar_flowers" if h % 100 < PILLAR_FLOWERS else "pier_dome")
			out.append({"piece": pillar, "g": c, "hang": false, "drop": 9, "tint": Color.WHITE, "light": pillar == "pillar_lantern"})
		elif open_sides >= 3 and h % 100 < LANTERN:
			out.append({"piece": "wall_lantern", "g": c, "hang": false, "drop": 6, "tint": Color.WHITE, "light": true})
		elif h % 100 < FLOWERS_BIG:
			out.append({"piece": "flowers_big", "g": c, "hang": false, "drop": 6, "tint": Color.WHITE, "light": false})
		elif h % 100 < FLOWERS_BIG + FLOWERS_SMALL:
			out.append({"piece": "flowers_small", "g": c, "hang": false, "drop": 5, "tint": Color.WHITE, "light": false})
		var h2 := (h / 100) % 100
		if south and h2 < VINE:
			out.append({"piece": "vine", "g": Vector2(c.x, r.end.y), "hang": true, "drop": -3, "tint": Color.WHITE, "light": false})
		elif east and h2 < VINE * 2:
			out.append({"piece": "vine", "g": Vector2(r.end.x, c.y), "hang": true, "drop": -3, "tint": SHADE_FACE, "light": false})
		elif south and h2 < VINE * 2 + BANNER:
			out.append({"piece": "banner_star", "g": Vector2(c.x, r.end.y), "hang": true, "drop": 1, "tint": Color.WHITE, "light": false})
	# One pillar a wall end: a short end piece and its neighbour both read as ends, the nearer-to-camera one stays.
	var kept: Array[Dictionary] = []
	for d in out:
		if String(d.piece).begins_with("pi"):
			var clash := false
			for e in out:
				if e != d and String(e.piece).begins_with("pi") and (e.g as Vector2).distance_to(d.g) < 1.3 \
						and (e.g.x + e.g.y > d.g.x + d.g.y or (e.g.x + e.g.y == d.g.x + d.g.y and e.g.x > d.g.x)):
					clash = true
			if clash:
				continue
		kept.append(d)
	return kept


## Whether a wall piece lies next to `at` toward `dir` (a unit step): also half a unit to either side, where two walls overlap at a
## corner or a junction (their pieces start on different half lines).
static func _near(walls: Dictionary, at: Vector2, dir: Vector2) -> bool:
	var side := Vector2(dir.y, dir.x) * 0.5
	for k: Vector2 in [at + dir, at + dir + side, at + dir - side, at + dir * 0.5 + side, at + dir * 0.5 - side]:
		if walls.has(_key(k)):
			return true
	return false


static func _key(g: Vector2) -> Vector2i:
	return Vector2i(roundi(g.x * 2.0), roundi(g.y * 2.0))


## A fixed hash of a ground point (the same every run and machine).
static func _hash(g: Vector2) -> int:
	var k := _key(g)
	var h := (k.x * 73856093) ^ (k.y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16)) % 1000000


## The Cube's light pools (CubeCity.look_lights(), TownPools): every wall lantern, the court's braziers and the tree. Drawn only.
static func lights(m: CubeMaze) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var light: Color = look_of(m.chamber).light
	var walls := wall_set(m)
	var rects: Array[Rect2] = []
	for r in m.walls():
		rects.append_array(pieces(r, m.chamber.wall))
	for d in wall_decor(rects, walls):
		if d.light:
			var pos := Iso.ground_to_screen(d.g) + Vector2(0.0, -WALL_H - (46.0 if d.piece == "pillar_lantern" else 18.0))
			out.append({"pos": pos, "g": d.g, "radius": 44.0, "color": light, "flicker": 0.6, "alpha": 0.55})
	var corners := court_corners(m)
	for i in range(1, COURT_PIECES):
		out.append({"pos": Iso.ground_to_screen(corners[i]) + Vector2(0.0, -30.0), "g": corners[i], "radius": 60.0, "color": light,
			"flicker": 1.0, "alpha": 0.7})
	out.append({"pos": Iso.ground_to_screen(m.tree_at()) + Vector2(0.0, -20.0), "g": m.tree_at(), "radius": 96.0,
		"color": TREE_LIGHT * (light / FLAME), "flicker": 0.2, "alpha": 0.65})
	return out


## How far a wall's shadow falls (ground units, toward +x: away from the upper-left light) and how deep it is; the contact line's
## width along the faces the camera sees.
const SHADOW_LEN := 0.9
const SHADOW := Color(0.10, 0.07, 0.22, 0.42)
const CONTACT_W := 0.16
const CONTACT := Color(0.06, 0.04, 0.14, 0.38)


## Every wall's shadow and contact line as one vertex-coloured mesh (the Floor draws it over the paving, under the walls).
static func shadow_mesh(walls: Array[Rect2]) -> ArrayMesh:
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	for w in walls:
		for f in [[Rect2(w.position + Vector2(w.size.x, 0.15), Vector2(SHADOW_LEN, w.size.y)), SHADOW],
				[Rect2(Vector2(w.position.x, w.end.y), Vector2(w.size.x + SHADOW_LEN * 0.5, CONTACT_W)), CONTACT],
				[Rect2(Vector2(w.end.x, w.position.y), Vector2(CONTACT_W, w.size.y)), CONTACT]]:
			var q := _poly(f[0])
			for i: int in [0, 1, 2, 0, 2, 3]:
				verts.append(q[i])
				cols.append(f[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Every wall piece's origin key (wall_decor()'s neighbour test).
static func wall_set(m: CubeMaze) -> Dictionary:
	var out := {}
	for r in m.walls():
		for piece in pieces(r, m.chamber.wall):
			out[_key(piece.position)] = true
	return out


func maze_half() -> float:
	return maze.chamber.cells * maze.chamber.pitch * 0.5


## The nodes the walls are drawn with: a handful of batches, never one per wall (§11).
func wall_chunks() -> Array[Node2D]:
	return _chunks


## Tree growth in percent (0-100): the placeholder tree's size and glow.
func set_stage(percent: float) -> void:
	var p := snappedf(clampf(percent, 0.0, 100.0), 0.5)
	if is_equal_approx(p, _percent):
		return
	var stage := stage_index(maze.chamber)
	var big := tree_piece(stage, p) != tree_piece(stage, _percent)
	# A new painting always bursts (a higher chamber's need not fall on a step of the growth).
	if (big or floorf(p / GROWTH_STEP) > floorf(_percent / GROWTH_STEP)) and p > _percent:
		burst(&"bloom", Iso.ground_to_screen(maze.tree_at()) + Vector2(0.0, -40.0), CHANT, 60 if big else 26, 60.0 if big else 34.0)
	_percent = p
	var tree := _part(&"tree", 0)
	if tree != null:
		tree.queue_redraw()


## The Lantern stone: cold grey, or lit gold.
func set_stone_lit(on: bool) -> void:
	if on == _stone_lit:
		return
	_stone_lit = on
	var p := _part(&"stone", 0)
	if p == null:
		return
	if on:
		burst(&"flare", Iso.ground_to_screen(maze.stone_at()) + Vector2(0.0, -30.0), Color(1.0, 0.55, 0.25), 40, 46.0)
	var embers := p.get_node_or_null("Embers") as CPUParticles2D
	if embers != null:
		embers.emitting = on
		embers.visible = on
	p.on = on
	p.queue_redraw()


## Whether an inquisitor in the court makes for the stone: the dashed line that says what he is about to stop.
func set_stone_warn(on: bool) -> void:
	_stone_warn = on


## Gate slot `i` raised (a block closing the corridor) or lowered (a floor slab).
func set_gate(i: int, raised: bool) -> void:
	var p := _part(&"gate", i)
	if p != null and p.on != raised:
		p.on = raised
		p.z_index = 0 if raised else FLAT_Z  # a raised block stands, y-sorted; a lowered slab is ground
		p.queue_redraw()
		burst(&"dust", Iso.ground_to_screen((maze.slots()[i].rect as Rect2).get_center()), Color(0.86, 0.82, 0.92), 22, 26.0)


## Believer Gate `i` is the open one, the other shut; below 0, both shut.
func set_believer_gate(i: int) -> void:
	for k in maze.believer_gates().size():
		var p := _part(&"believer", k)
		var open := k == i
		if p != null and p.on != open:
			p.on = open
			p.queue_redraw()
			if open:
				burst(&"door", p.position + Vector2(0.0, -24.0), Color(1.0, 0.9, 0.6), 30, 40.0)


# --- building ------------------------------------------------------------------------------------------------------------------

## Every wall is cut into pieces at most `wall` (1.0) long on both axes, from its start, so each piece's front F = end.x + end.y falls on
## a 0.5 step (walls lie on half-cell lines). One chunk per distinct F, sorted at depth F - wall. For a piece of length L along its axis
## and thickness t = wall the origin must lie in (F - t - 0.25, F - L + 0.25) for a person 0.25 off its faces (the closest a walker
## gets: blockers grow 0.25) to sort right; with L <= t = 1.0 that holds and F - 1.0 is the middle of it. The guarantee is: a person
## >= 0.25 off any face of a wall sorts correctly.
func _build_chunks() -> void:
	var cut := maze.chamber.wall
	_wall_set = wall_set(maze)
	var groups := {}
	for r in maze.walls():
		for piece in pieces(r, cut):
			var k := roundi((piece.end.x + piece.end.y) * 2.0)
			if not groups.has(k):
				groups[k] = []
			groups[k].append(piece)
	var keys: Array = groups.keys()
	keys.sort()
	for k: int in keys:
		var c := Chunk.new()
		c.name = "Walls%d" % k
		c.band = k
		c.front = float(k) * 0.5 - cut
		for r: Rect2 in groups[k]:
			c.rects.append(r)
		c.rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.end.x < b.end.x if a.end.x != b.end.x else a.end.y < b.end.y)
		c.position = Vector2(0.0, c.front * 16.0)
		# The round B strip repeats along every wall; the kit is an atlas, each face mapped inside its panel.
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED if texture("wall_kit") != null else CanvasItem.TEXTURE_REPEAT_ENABLED
		add_child(c)
		_chunks.append(c)


## `r` cut from its start into slices of `max_len` along each axis, the last one the remainder (walls lie on half-cell lines, so every
## piece edge does too).
static func pieces(r: Rect2, max_len: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var y := r.position.y
	while y < r.end.y - 0.0001:
		var h := minf(max_len, r.end.y - y)
		var x := r.position.x
		while x < r.end.x - 0.0001:
			var w := minf(max_len, r.end.x - x)
			out.append(Rect2(x, y, w, h))
			x += w
		y += h
	return out


## The party's torch bearers (ground points; empty with no party): CubeDirector.step() each frame.
func set_torches(at: PackedVector2Array) -> void:
	_torches = at


## The tree passed a quarter of its growth (1 to 3): see round G.
func set_quarter(q: int) -> void:
	_salute = SALUTE
	_mood_t = 0.0
	var tree := Iso.ground_to_screen(maze.tree_at())
	burst(&"quarter", tree + Vector2(0.0, -46.0), CHANT, 60 + 30 * q, 90.0 + 20.0 * float(q))


## The believers on their seats, by seat (Person or null).
func set_kneelers(by_seat: Array) -> void:
	_kneelers = by_seat


## The ring's look (CubeChant): called each frame with the real seconds passed.
func _step_chant(dt: float) -> void:
	_chant_t += dt
	_salute = maxf(_salute - dt, 0.0)
	var mood := CubeChant.Mood.REST
	if _end > 0 or _salute > 0.0:
		mood = CubeChant.Mood.RISEN
	elif _end < 0 or _stone_lit:
		mood = CubeChant.Mood.COWER
	elif _growing:
		mood = CubeChant.Mood.CHANT
	if mood != _mood:
		_mood = mood
		_mood_t = 0.0
	_mood_t += dt
	if awakening != null and awakening.bowed():
		mood = CubeChant.Mood.COWER
	if not PeopleArt.ready():
		return
	for i in _kneelers.size():
		var v: Variant = _kneelers[i]
		if v == null or not is_instance_valid(v):
			continue
		var p := v as Person
		var facing := CubeChant.facing_to(p.ground_pos, maze.tree_at())
		var frames: Array = PeopleArt.info(p._design())[4]
		p.rite_pose = CubeChant.pose(mood, CubeChant.round_at(i, _chant_t, maze.seats().size()), _mood_t, _chant_t, facing,
			int(frames[CubeChant.PRAY * 4 + facing]), int(frames[CubeChant.LOOKUP * 4 + facing]))


## The rite is over: dawn with the tree ripe (`won`) or unripe.
func set_end(won: bool) -> void:
	if _end != 0:
		return
	_end = 1 if won else -1
	_end_t = 0.0
	var tree := Iso.ground_to_screen(maze.tree_at())
	if won:
		burst(&"bloom", tree + Vector2(0.0, -50.0), CHANT, 140, 120.0)
	else:
		burst(&"flare", Iso.ground_to_screen(maze.stone_at()) + Vector2(0.0, -30.0), BLIGHT, 80, 70.0)
		burst(&"dust", tree + Vector2(0.0, -30.0), WITHER, 50, 40.0)
	var p := _part(&"tree", 0)
	if p != null:
		p.queue_redraw()


## Seconds since the end (real time, so the ending's slow motion does not stretch it).
func end_age() -> float:
	return _end_t if _end != 0 else 0.0


## Round F's easing, in real time: the counter-rite's reach, the tree's drawn percent and its painting's fade.
func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001)
	if _end != 0:
		_end_t += real
	if maze != null:
		_step_chant(real)
	var now := Time.get_ticks_msec()
	var dt := clampf(float(now - _last_ms) * 0.001, 0.0, 0.1) if _last_ms > 0 else 0.0
	_last_ms = now
	_warn = move_toward(_warn, 1.0 if _stone_warn and _end == 0 else 0.0, dt / 0.35)
	_blight = move_toward(_blight, 1.0 if _stone_lit and _end == 0 else 0.0, dt / BLIGHT_TIME)
	_shown = move_toward(_shown, _percent, maxf(SHOWN_RATE, absf(_percent - _shown) * 2.0) * dt)
	_form_t = move_toward(_form_t, 1.0, dt / FORM_TIME)
	if maze == null:
		return
	var form := tree_piece(stage_index(maze.chamber), _shown)
	if form != _form_now:
		if _form_now != "":
			_form_from = _form_now
			_form_t = 0.0
		_form_now = form


## The kneeling believers (ground points) and whether the tree grows: the chant's motes and the court's rings (look only).
func set_chant(chanters: PackedVector2Array, growing: bool) -> void:
	_chanters = chanters
	_growing = growing


## A one-shot burst of `amount` sparks of `color` from `at` (screen), flung about `speed` px/s, then falling away; one node a name,
## moved and restarted for each burst.
func burst(kind: StringName, at: Vector2, color: Color, amount: int, speed: float) -> void:
	var b: CPUParticles2D = _bursts.get(kind)
	if b == null:
		b = CPUParticles2D.new()
		b.name = "Burst_%s" % kind
		b.one_shot = true
		b.explosiveness = 0.85
		b.lifetime = 1.1
		b.z_index = 3
		b.direction = Vector2(0.0, -1.0)
		b.spread = 180.0
		b.gravity = Vector2(0.0, 40.0)
		b.damping_min = 20.0
		b.damping_max = 40.0
		b.scale_amount_min = 1.0
		b.scale_amount_max = 2.2
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		b.material = add
		add_child(b)
		_bursts[kind] = b
	b.amount = amount
	b.initial_velocity_min = speed * 0.4
	b.initial_velocity_max = speed
	b.color_ramp = _fade(color)
	b.position = at
	b.emitting = false
	b.restart()


static var _clip_shader: Shader


static func _gate_clip() -> Shader:
	if _clip_shader == null:
		_clip_shader = Shader.new()
		_clip_shader.code = GATE_CLIP
	return _clip_shader


## A soft round light (the wisps' texture).
static func _soft_dot() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	return t


func _add_part(kind: StringName, index: int, at: Vector2) -> Part:
	var p := Part.new()
	p.art = self
	p.kind = kind
	p.index = index
	p.at = at
	p.name = "%s%d" % [kind, index]
	# Sorted at its own front: the nearer ground corner of what it stands on.
	p.position = Iso.ground_to_screen(at)
	add_child(p)
	_parts.append(p)
	return p


func _part(kind: StringName, index: int) -> Part:
	for p in _parts:
		if p.kind == kind and p.index == index:
			return p
	return null


# --- drawing -------------------------------------------------------------------------------------------------------------------

## An iso prism: `r` on the ground, `h` tall, in screen coordinates relative to `base`. Plain faces, a lighter carved band at the top.
static func prism(ci: CanvasItem, r: Rect2, h: float, base: Vector2, east: Color, south: Color, top: Color, band: Color) -> void:
	var up := Vector2(0.0, -h)
	var a := Iso.ground_to_screen(r.position) - base
	var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y)) - base
	var c := Iso.ground_to_screen(r.end) - base
	var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y)) - base
	ci.draw_colored_polygon(PackedVector2Array([b, c, c + up, b + up]), east)
	ci.draw_colored_polygon(PackedVector2Array([d, c, c + up, d + up]), south)
	var cut := Vector2(0.0, -CARVED)
	ci.draw_colored_polygon(PackedVector2Array([b + up, c + up, c + up - cut, b + up - cut]), band)
	ci.draw_colored_polygon(PackedVector2Array([d + up, c + up, c + up - cut, d + up - cut]), band)
	ci.draw_colored_polygon(PackedVector2Array([a + up, b + up, c + up, d + up]), top)


## The same faces as prism() for every rect of `rects`, as one mesh of vertex-coloured triangles.
static func prism_mesh(rects: Array[Rect2], h: float, base: Vector2, east: Color, south: Color, top: Color, band: Color) -> ArrayMesh:
	var up := Vector2(0.0, -h)
	var cut := Vector2(0.0, -CARVED)
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	for r in rects:
		var a := Iso.ground_to_screen(r.position) - base
		var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y)) - base
		var c := Iso.ground_to_screen(r.end) - base
		var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y)) - base
		var faces := [[[b, c, c + up, b + up], east], [[d, c, c + up, d + up], south], [[b + up, c + up, c + up - cut, b + up - cut], band],
			[[d + up, c + up, c + up - cut, d + up - cut], band], [[a + up, b + up, c + up, d + up], top]]
		for f in faces:
			var q: Array = f[0]
			for i: int in [0, 1, 2, 0, 2, 3]:
				verts.append(q[i])
				cols.append(f[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## prism_mesh()'s walls with the carved strip on their faces: each side face maps the strip's WALL_H rows from top to bottom and runs
## along it at one strip pixel a screen pixel, measured from the ground origin, so neighbouring pieces continue it. The top samples
## the strip's last (white) row under WALL_TOP. Side faces are lit from the upper left (LIT_FACE south, SHADE_FACE east).
static func textured_mesh(rects: Array[Rect2], h: float, base: Vector2, size: Vector2) -> ArrayMesh:
	var up := Vector2(0.0, -h)
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var v_bottom := h / size.y
	var v_top_face := (size.y - 0.5) / size.y
	var k := 32.0 / WALL_REPEAT
	for r in rects:
		var a := Iso.ground_to_screen(r.position) - base
		var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y)) - base
		var c := Iso.ground_to_screen(r.end) - base
		var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y)) - base
		# east face: along y from b to c; south face: along x from d to c
		var east_u := [r.position.y * k, r.end.y * k]
		var south_u := [r.position.x * k, r.end.x * k]
		var faces := [
			[[b, c, c + up, b + up], [Vector2(east_u[0], v_bottom), Vector2(east_u[1], v_bottom), Vector2(east_u[1], 0.0), Vector2(east_u[0], 0.0)], SHADE_FACE],
			[[d, c, c + up, d + up], [Vector2(south_u[0], v_bottom), Vector2(south_u[1], v_bottom), Vector2(south_u[1], 0.0), Vector2(south_u[0], 0.0)], LIT_FACE],
			[[a + up, b + up, c + up, d + up], [Vector2(0.5 / size.x, v_top_face), Vector2(0.5 / size.x, v_top_face), Vector2(0.5 / size.x, v_top_face), Vector2(0.5 / size.x, v_top_face)], WALL_TOP]]
		for f in faces:
			var q: Array = f[0]
			var uv: Array = f[1]
			for i: int in [0, 1, 2, 0, 2, 3]:
				verts.append(q[i])
				uvs.append(uv[i])
				cols.append(f[2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The walls with the kit (round C): each piece's two seen faces show a panel picked by its hash (PANEL_WEIGHT), cut to the piece's
## length; its top one of the capstone diamonds, mapped by ground position within the piece. Faces lit from the upper left.
static func kit_mesh(rects: Array[Rect2], h: float, base: Vector2, size: Vector2, walls := {}) -> ArrayMesh:
	var up := Vector2(0.0, -h)
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var vb := h / size.y
	for r in rects:
		var a := Iso.ground_to_screen(r.position) - base
		var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y)) - base
		var c := Iso.ground_to_screen(r.end) - base
		var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y)) - base
		var hs := _hash(r.position)
		var se := float(panel_of(hs)) * PANEL_W
		var ee := float(panel_of(hs / 7 + 13)) * PANEL_W
		var su := [(se + 0.01) / size.x, (se + r.size.x * PANEL_W - 0.01) / size.x]
		var eu := [(ee + 0.01) / size.x, (ee + r.size.y * PANEL_W - 0.01) / size.x]
		var top := Vector2(float((hs / 3) % TOPS) * 64.0 + 32.0, KIT_TOP_Y)
		var tuv := func(fx: float, fy: float) -> Vector2:
			return (top + Vector2((fx - fy) * 32.0, (fx + fy) * 16.0)) / size
		var shade_foot := SHADE_FACE.darkened(FACE_FOOT)
		var shade_head := SHADE_FACE.lerp(MOON, 0.3)
		var lit_foot := LIT_FACE.darkened(FACE_FOOT)
		var faces := [
			[[b, c, c + up, b + up], [Vector2(eu[0], vb), Vector2(eu[1], vb), Vector2(eu[1], 0.0), Vector2(eu[0], 0.0)],
				[shade_foot, shade_foot, shade_head, shade_head]],
			[[d, c, c + up, d + up], [Vector2(su[0], vb), Vector2(su[1], vb), Vector2(su[1], 0.0), Vector2(su[0], 0.0)],
				[lit_foot, lit_foot, LIT_FACE, LIT_FACE]],
			[[a + up, b + up, c + up, d + up], [tuv.call(0.0, 0.0), tuv.call(r.size.x, 0.0), tuv.call(r.size.x, r.size.y), tuv.call(0.0, r.size.y)],
				[WALL_TOP, WALL_TOP, WALL_TOP, WALL_TOP]]]
		if not walls.is_empty():
			# The rims and trims: thin quads [from, to, thickness (screen), colour] on the plain texel.
			var south := not _near(walls, r.position, Vector2(0.0, 1.0))
			var east := not _near(walls, r.position, Vector2(1.0, 0.0))
			var strips: Array = []
			if not _near(walls, r.position, Vector2(-1.0, 0.0)):
				strips.append([a + up, d + up, Vector2(0.0, -1.0), RIM_DARK])
			if not _near(walls, r.position, Vector2(0.0, -1.0)):
				strips.append([a + up, b + up, Vector2(0.0, -1.0), RIM_DARK])
			if south:
				strips.append([d + up, c + up, Vector2(0.0, 1.0), RIM_LIT])
				strips.append([d + Vector2(0.0, -TRIM_UP), c + Vector2(0.0, -TRIM_UP), Vector2(0.0, 1.0), TRIM])
			if east:
				strips.append([b + up, c + up, Vector2(0.0, 1.0), RIM_MID])
				strips.append([b + Vector2(0.0, -TRIM_UP), c + Vector2(0.0, -TRIM_UP), Vector2(0.0, 1.0), TRIM.darkened(0.3)])
			var wuv := KIT_WHITE / size
			for st: Array in strips:
				var p0: Vector2 = st[0]
				var p1: Vector2 = st[1]
				var dv: Vector2 = st[2]
				faces.append([[p0, p1, p1 + dv, p0 + dv], [wuv, wuv, wuv, wuv], [st[3], st[3], st[3], st[3]]])
		for f in faces:
			var q: Array = f[0]
			var uv: Array = f[1]
			var fc: Array = f[2]
			for i: int in [0, 1, 2, 0, 2, 3]:
				verts.append(q[i])
				uvs.append(uv[i])
				cols.append(fc[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The panel a hash picks, by PANEL_WEIGHT.
static func panel_of(h: int) -> int:
	var total := 0
	for w: int in PANEL_WEIGHT:
		total += w
	var k := absi(h) % total
	for i in PANEL_WEIGHT.size():
		k -= int(PANEL_WEIGHT[i])
		if k < 0:
			return i
	return PANEL_WEIGHT.size() - 1


## The floor's painted details (art round C): {piece, g (ground), tint}, fixed per maze cell by its hash; in the clearing, golden
## leaves and petals round the tree.
static func floor_details(m: CubeMaze) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var n := m.chamber.cells
	var pitch := m.chamber.pitch
	var half := float(n) * pitch * 0.5
	var court := m.court()
	for i in n:
		for j in n:
			var c := Vector2(-half + pitch * (i + 0.5), -half + pitch * (j + 0.5))
			if court.has_point(c):
				continue
			var h := _hash(c + Vector2(0.25, 0.75))
			var off := Vector2(float((h / 100) % 5) - 2.0, float((h / 500) % 5) - 2.0) * 0.45
			var roll := h % 100
			var piece := ""
			var at := c
			if roll < 14:
				piece = "detail_star"
			elif roll < 20:
				piece = "detail_ring"
			elif roll < 27:
				piece = "detail_rosette"
			elif roll < 38:
				piece = "detail_cracks"
				at = c + off
			if piece != "":
				out.append({"piece": piece, "g": at, "tint": DETAIL_TINT})
			if (h / 2500) % 100 < 40:
				out.append({"piece": "detail_petals", "g": c - off, "tint": Color.WHITE})
	var t := m.tree_at()
	for k in 7:
		var ang := TAU * float(k) / 7.0 + 0.4
		out.append({"piece": "detail_leaves" if k % 2 == 0 else "detail_petals", "g": t + Vector2(cos(ang), sin(ang)) * (1.9 + 0.25 * float(k % 3)),
			"tint": Color.WHITE})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.piece < y.piece)
	return out


static func _poly(rect: Rect2, base := Vector2.ZERO) -> PackedVector2Array:
	return PackedVector2Array([Iso.ground_to_screen(rect.position) - base, Iso.ground_to_screen(Vector2(rect.end.x, rect.position.y)) - base,
		Iso.ground_to_screen(rect.end) - base, Iso.ground_to_screen(Vector2(rect.position.x, rect.end.y)) - base])


static func _ring(centre: Vector2, radius: float, steps := 32) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in steps + 1:
		var a := TAU * float(k) / float(steps)
		out.append(Iso.ground_to_screen(centre + Vector2(cos(a), sin(a)) * radius))
	return out


## The cloud sea under the Cube, drifting slowly (a shader moves its UVs; drawn once).
class Void extends Node2D:
	var art: CubeArt
	const DRIFT := Vector2(0.004, 0.0015)
	## The higher chambers' skies: the same cloud painting, its brightness mapped from `far` through `void` to `sky` (a tint alone
	## cannot turn the blue painting violet or gold).
	const SKY_SHADER := """shader_type canvas_item;
uniform vec2 drift;
uniform vec3 far_c;
uniform vec3 void_c;
uniform vec3 sky_c;
varying vec4 tone;
void vertex() {
	UV += TIME * drift;
	tone = COLOR;
}
void fragment() {
	float k = smoothstep(0.07, 0.36, dot(texture(TEXTURE, UV).rgb, vec3(0.299, 0.587, 0.114)));
	COLOR = vec4(k < 0.5 ? mix(far_c, void_c, k * 2.0) : mix(void_c, sky_c, k * 2.0 - 1.0), 1.0) * tone;
}
"""

	func _ready() -> void:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nuniform vec2 drift;\nvoid vertex() { UV += TIME * drift; }\n"
		var mat := ShaderMaterial.new()
		mat.shader = sh
		if CubeArt.look_of(art.maze.chamber).void != CubeArt.VOID_BLUE:
			sh.code = SKY_SHADER
			var look := CubeArt.look_of(art.maze.chamber)
			for key: String in ["far", "void", "sky"]:
				var c: Color = look[key]
				mat.set_shader_parameter(key + "_c", Vector3(c.r, c.g, c.b))
		mat.set_shader_parameter("drift", DRIFT)
		material = mat
		var isl := Islands.new()
		isl.name = "Islands"
		isl.art = art
		add_child(isl)
		var sky := Starfall.new()
		sky.name = "Sky"
		sky.art = art
		add_child(sky)

	## Farther than the maze: it follows part of the camera's travel, so it slides slower than the floor. Dawn with the tree ripe warms it.
	func _process(_delta: float) -> void:
		if art._end > 0:
			modulate = Color.WHITE.lerp(DAWN_SKY, clampf(art.end_age() / END_TIME, 0.0, 1.0))
		var cam := get_viewport().get_camera_2d()
		if cam != null:
			position = (cam.get_screen_center_position() * PARALLAX).round()

	func _draw() -> void:
		var clouds := CubeArt.texture("clouds")
		if clouds == null:
			return
		var pts := CubeArt._poly(art.maze.chamber.map.grow(60.0))
		var sapling: bool = CubeArt.look_of(art.maze.chamber).void == CubeArt.VOID_BLUE
		if sapling:  # the higher skies' shader would paint this plain ground too; their clouds are opaque over it
			draw_colored_polygon(pts, CubeArt.VOID_FAR)
		var uvs := PackedVector2Array()
		for q in pts:
			uvs.append(q / clouds.get_size())
		var tint: Color = CubeArt.look_of(art.maze.chamber).sky if sapling else Color.WHITE
		draw_polygon(pts, PackedColorArray([tint, tint, tint, tint]), uvs, clouds)


## The far floating islands over the cloud sea (a child of the Void: its parallax, not its drifting UVs).
class Islands extends Node2D:
	var art: CubeArt

	func _draw() -> void:
		var half := art.maze_half()
		for e: Array in ISLANDS:
			var t := CubeArt.texture(e[0])
			if t == null:
				continue
			var at := Iso.ground_to_screen((e[1] as Vector2) * half) + Vector2(0.0, e[2])
			var sc: float = e[3]
			draw_set_transform(at, 0.0, Vector2(sc, sc))
			draw_texture(t, -CubeArt.anchor(e[0]), CubeArt.look_of(art.maze.chamber).island)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The floor, the clearing's inlay and the cloud void with its stars.
class Floor extends Node2D:
	var art: CubeArt
	var _shade: ArrayMesh
	var _details: Array[Dictionary] = []

	func _draw() -> void:
		var m := art.maze.chamber.map
		var half := art.maze_half()
		var floor_rect := Rect2(-half, -half, half * 2.0, half * 2.0)
		var clouds := CubeArt.texture("clouds")
		var tiles := CubeArt.texture("floor")
		if clouds != null:
			# The painted cloud sea, drifting (CubeArt.Void, its own node under the floor); the stars over it.
			_stars(m, half)
		else:
			draw_colored_polygon(CubeArt._poly(m.grow(60.0)), CubeArt.look_of(art.maze.chamber).far)
			draw_colored_polygon(CubeArt._poly(m), CubeArt.look_of(art.maze.chamber).void)
			_stars(m, half)
		# The floor, and the entrance lanes (the walkable strips from each arch out to the map's edge, between the lane walls).
		var lanes: Array[Rect2] = [floor_rect]
		lanes.append_array(art.maze.lanes())
		# The aqueduct under the floor's near edges (south and east), the clouds showing through its arches; the floors cover what
		# hangs behind a neighbour.
		var arcade := CubeArt.texture("arcade")
		if arcade != null:
			for r in lanes:
				_arcade(r.grow(0.5), arcade)
			for r in lanes:
				_mist(r.grow(0.5), arcade.get_height())
		for r in lanes:
			if tiles != null:
				_textured(CubeArt._poly(r), tiles, CubeArt.FLOOR_SIZE, Color.WHITE)
			else:
				draw_colored_polygon(CubeArt._poly(r), CubeArt.MARBLE)
		# The clearing: the same tiles a shade lighter, gold rings round the tree and through the seats.
		var court_tiles := CubeArt.texture("court_floor")
		if court_tiles != null:
			_textured(CubeArt._poly(art.maze.court()), court_tiles, CubeArt.FLOOR_SIZE, Color(1.25, 1.18, 1.1))
		elif tiles != null:
			_textured(CubeArt._poly(art.maze.court()), tiles, CubeArt.FLOOR_SIZE, Color(1.3, 1.22, 1.12))
		else:
			draw_colored_polygon(CubeArt._poly(art.maze.court()), CubeArt.MARBLE_LIGHT)
		if _details.is_empty():
			_details = CubeArt.floor_details(art.maze)
		for d: Dictionary in _details:
			var t := CubeArt.texture(d.piece)
			if t != null:
				draw_texture(t, (Iso.ground_to_screen(d.g) - CubeArt.anchor(d.piece)).round(), d.tint)
		var tree := art.maze.tree_at()
		var ring := Color(CubeArt.GOLD, 0.75)
		draw_polyline(CubeArt._ring(tree, CubeArt.seat_spot(art.maze.seats()[0]).distance_to(tree)), ring, 2.0)
		draw_polyline(CubeArt._ring(tree, 1.4), ring, 2.0)
		draw_polyline(CubeArt._ring(tree, art.maze.court().size.x * 0.5 - 0.3), Color(CubeArt.GOLD, 0.5), 1.0)
		# The walls' shadows on the floor (light from the upper left) and the dark line where each meets it: one mesh.
		if _shade == null:
			_shade = CubeArt.shadow_mesh(art.maze.walls())
		draw_mesh(_shade, null)

	## A polygon filled with `tex` repeating in screen space every `period` px (one draw call).
	func _textured(pts: PackedVector2Array, tex: Texture2D, period: Vector2, tint: Color) -> void:
		var uvs := PackedVector2Array()
		for q in pts:
			uvs.append(q / period)
		draw_polygon(pts, PackedColorArray([tint, tint, tint, tint]), uvs, tex)

	## The arcade strip hung under `r`'s south and east edges: one period (64 px) two ground units, lit on the south, shaded east.
	func _arcade(r: Rect2, tex: Texture2D) -> void:
		var down := Vector2(0.0, tex.get_height())
		var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y))
		var c := Iso.ground_to_screen(r.end)
		var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y))
		var su := [r.position.x * 0.5, r.end.x * 0.5]
		var eu := [r.position.y * 0.5, r.end.y * 0.5]
		for f in [[d, c, su, CubeArt.LIT_FACE], [b, c, eu, CubeArt.SHADE_FACE]]:
			var p0: Vector2 = f[0]
			var p1: Vector2 = f[1]
			var u: Array = f[2]
			var col: Color = f[3]
			draw_polygon(PackedVector2Array([p0, p1, p1 + down, p0 + down]), PackedColorArray([col, col, col, col]),
				PackedVector2Array([Vector2(u[0], 0.0), Vector2(u[1], 0.0), Vector2(u[1], 1.0), Vector2(u[0], 1.0)]), tex)

	## A band of mist where the arcade's piers sink into the clouds, under `r`'s south and east edges.
	func _mist(r: Rect2, deep: float) -> void:
		var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y))
		var c := Iso.ground_to_screen(r.end)
		var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y))
		var cast: Color = CubeArt.look_of(art.maze.chamber).mist
		var clear := Color(cast, 0.0)
		var thick := Color(cast, 0.5)
		for e: Array in [[d, c], [c, b]]:
			var p0: Vector2 = e[0]
			var p1: Vector2 = e[1]
			var top := Vector2(0.0, deep * 0.35)
			var mid := Vector2(0.0, deep * 0.75)
			var low := Vector2(0.0, deep * 1.15)
			draw_polygon(PackedVector2Array([p0 + top, p1 + top, p1 + mid, p0 + mid]), PackedColorArray([clear, clear, thick, thick]))
			draw_polygon(PackedVector2Array([p0 + mid, p1 + mid, p1 + low, p0 + low]), PackedColorArray([thick, thick, clear, clear]))

	## The stars over the void (round A's alone, over the clouds in round B).
	func _stars(m: Rect2, half: float) -> void:
		var spread := m.grow(40.0)
		for k in CubeArt.STAR_COUNT:
			var g := Vector2(fposmod(float(k) * 0.6180339 * 7.0, 1.0), fposmod(float(k) * 0.7548777 * 5.0 + 0.3, 1.0))
			var at := spread.position + g * spread.size
			if Rect2(-half, -half, half * 2.0, half * 2.0).grow(1.0).has_point(at):
				continue
			var sp := Iso.ground_to_screen(at)
			var size := 1.0 + float(k % 3)
			draw_rect(Rect2(sp - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color(0.9, 0.93, 1.0, 0.55 + 0.15 * float(k % 4)))


func _draw_part(p: Part) -> void:
	match p.kind:
		&"arch": _draw_arch(p)
		&"door_stone": _draw_door_stone(p)
		&"door_near": _draw_door_near(p)
		&"gate": _draw_gate(p)
		&"believer": _draw_believer(p)
		&"seats": _draw_seats(p)
		&"tree": _draw_tree(p)
		&"stone": _draw_stone(p)
		&"statue": _sprite(p, "statue", p.at)
		&"brazier": _sprite(p, "brazier", p.at)


func _local(p: Part, g: Vector2) -> Vector2:
	return Iso.ground_to_screen(g) - p.position


## Draws painted `piece` with its anchor on ground point `g` (scaled about the anchor). False when the piece has no painting.
func _sprite(p: Part, piece: String, g: Vector2, scale := 1.0, tint := Color.WHITE) -> bool:
	var t := texture(piece)
	if t == null:
		return false
	var at := _local(p, g)
	p.draw_set_transform(at, 0.0, Vector2(scale, scale))
	p.draw_texture(t, -anchor(piece), tint)
	p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


## The ground under the front (lowest) end of a painted wall piece that runs along ground y with its face east (+x) at `face_x`,
## centred on `y`: the piece spans about its width / 32 - 0.5 ground units.
func _along_y(piece: String, face_x: float, y: float) -> Vector2:
	var t := texture(piece)
	var span := (t.get_width() / 32.0 - 0.5) if t != null else 2.0
	return Vector2(face_x, y + span * 0.5)


## The same for a piece that runs along ground x with its face south (+y) at `face_y`, centred on `x`.
func _along_x(piece: String, face_y: float, x: float) -> Vector2:
	var t := texture(piece)
	var span := (t.get_width() / 32.0 - 0.5) if t != null else 2.0
	return Vector2(x + span * 0.5, face_y)


## Where Believer Gate `i`'s painted door stands: in one of its cell's walls, on the face the camera sees (east faces take the _y
## paintings, south faces the _x ones). The cell's west and north walls show their inner face and come first; an east or south wall
## shows its outer face. Never across a corridor, where shut doors would read as a block on the path. {axis "y"|"x", face (ground:
## the face line), sort (ground)}; empty without the paintings or a wall (the round A posts are drawn).
func believer_face(i: int) -> Dictionary:
	if texture("believer_shut_y") == null or texture("believer_shut_x") == null:
		return {}
	var at := maze.believer_gates()[i]
	var h := maze.chamber.pitch * 0.5
	for side: Vector2 in [Vector2(-h, 0.0), Vector2(0.0, -h), Vector2(h, 0.0), Vector2(0.0, h)]:
		for w: Rect2 in maze.walls():
			if not w.has_point(at + side):
				continue
			if side.y == 0.0:
				return {"axis": "y", "face": w.end.x, "sort": Vector2(w.end.x, at.y)}
			return {"axis": "x", "face": w.end.y, "sort": Vector2(at.x, w.end.y)}
	return {}


## Where arch `k` stands: {built (false: the painting, on the west and east walls; true: put together from pieces, on the north and
## south), g (the ground under the painting's anchor, or the middle of the built door), on the outer wall's face line}.
func arch_placement(k: int) -> Dictionary:
	var at := _part(&"arch", k).at
	var side := maze.entrance_side(k)
	if side == &"west" or side == &"east":
		return {"built": false, "g": _along_y("arch", at.x + 0.5, at.y)}
	return {"built": true, "g": Vector2(at.x, at.y + 0.5)}


## The built door's two jambs (ground), the far one first: on the wall's line, either side of the opening round `g`.
func door_jambs(g: Vector2) -> Array[Rect2]:
	return [Rect2(g.x - DOOR_HALF - DOOR_JAMB, g.y - DOOR_DEEP, DOOR_JAMB, DOOR_DEEP), Rect2(g.x + DOOR_HALF, g.y - DOOR_DEEP, DOOR_JAMB, DOOR_DEEP)]


## The built door's other parts: its stones (&"door_stone", index k * DOOR_STONES + stone, far first) and its near jamb. The &"arch" part
## is the far jamb.
func _add_door(k: int) -> void:
	var g: Vector2 = arch_placement(k).g
	var jambs := door_jambs(g)
	# Sorted at its nearer corner, as what stands on it.
	var far := _part(&"arch", k)
	far.position = Iso.ground_to_screen(jambs[0].end)
	for i in DOOR_STONES:
		var x := g.x - cos(PI * (float(i) + 0.5) / float(DOOR_STONES)) * (DOOR_HALF + DOOR_JAMB * 0.5)
		_add_part(&"door_stone", k * DOOR_STONES + i, Vector2(x, g.y))
	_add_part(&"door_near", k, jambs[1].end)


## A door on a wall that runs along ground x: the camera sees its south face (lit) and the far jamb's side of the opening. The far jamb, its
## pillar and flowers.
func _draw_door(p: Part, g: Vector2) -> void:
	var jambs := door_jambs(g)
	_door_jamb(p, jambs[0])
	_sprite(p, "pillar_lantern", Vector2(jambs[0].position.x - 0.1, g.y + 0.1))
	_sprite_up(p, "flowers_big", Vector2(g.x - DOOR_HALF - 0.2, g.y - 0.15), WALL_H + 19.0)


func _draw_door_near(p: Part) -> void:
	var g: Vector2 = arch_placement(p.index).g
	var jambs := door_jambs(g)
	_door_jamb(p, jambs[1])
	_sprite(p, "pillar_lantern", Vector2(jambs[1].end.x + 0.1, g.y + 0.1))
	_sprite_up(p, "flowers_small", Vector2(g.x + DOOR_HALF + 0.25, g.y - 0.15), WALL_H + 9.0)


## _sprite(), `up` px above the ground.
func _sprite_up(p: Part, piece: String, g: Vector2, up: float) -> void:
	var t := texture(piece)
	if t != null:
		p.draw_texture(t, (_local(p, g) + Vector2(0.0, -up) - anchor(piece)).round())


func _door_jamb(p: Part, r: Rect2) -> void:
	var kit := texture("wall_kit")
	if kit != null:
		if not _jamb_meshes.has(r):
			# Kept: a canvas item holds only the mesh's id, and a dropped mesh draws nothing.
			var one: Array[Rect2] = [r]
			_jamb_meshes[r] = kit_mesh(one, WALL_H, p.position, kit.get_size(), {_key(r.position): true})
		p.draw_mesh(_jamb_meshes[r], kit)
	else:
		prism(p, r, WALL_H, p.position, WALL_EAST, WALL_SOUTH, WALL_TOP, GOLD)


## One stone of the ring over the jambs: its top, its underside where the camera sees it, its face; the keystone carries a gold star.
func _draw_door_stone(p: Part) -> void:
	@warning_ignore("integer_division")
	var g: Vector2 = arch_placement(p.index / DOOR_STONES).g
	var k := p.index % DOOR_STONES
	var back := Iso.ground_to_screen(Vector2(0.0, -DOOR_DEEP))
	var middle := _local(p, g) + Vector2(0.0, -WALL_H)
	var along := Iso.ground_to_screen(Vector2(1.0, 0.0))
	var at := func(a: float, half: float, rise: float) -> Vector2:
		return middle + along * (-cos(a) * half) + Vector2(0.0, -sin(a) * rise)
	var out_half := DOOR_HALF + DOOR_JAMB
	var out_rise := DOOR_RISE + DOOR_BAND
	var a0 := PI * float(k) / float(DOOR_STONES)
	var a1 := PI * float(k + 1) / float(DOOR_STONES)
	var i0: Vector2 = at.call(a0, DOOR_HALF, DOOR_RISE)
	var i1: Vector2 = at.call(a1, DOOR_HALF, DOOR_RISE)
	var o0: Vector2 = at.call(a0, out_half, out_rise)
	var o1: Vector2 = at.call(a1, out_half, out_rise)
	var shade := 0.06 * float(k % 2)
	p.draw_colored_polygon(PackedVector2Array([o0, o1, o1 + back, o0 + back]), WALL_TOP.darkened(shade + 0.06))
	p.draw_line(o0, o0 + back, Color(RIM_DARK, 0.4), 1.0)
	# The underside, seen on the far half only (the near half's faces away).
	if k < DOOR_STONES / 2:
		p.draw_colored_polygon(PackedVector2Array([i0, i1, i1 + back, i0 + back]), DOOR_STONE * SHADE_FACE)
	p.draw_colored_polygon(PackedVector2Array([i0, i1, o1, o0]), DOOR_STONE.darkened(shade + 0.10 * float(k) / float(DOOR_STONES)))
	p.draw_line(i0, o0, Color(RIM_DARK, 0.55), 1.0)
	p.draw_line(i0, i1, TRIM, 2.0)
	p.draw_line(i0.lerp(o0, 0.7), i1.lerp(o1, 0.7), TRIM, 1.0)
	p.draw_line(o0, o1, RIM_LIT, 1.0)
	p.draw_line(o0 + back, o1 + back, RIM_DARK, 1.0)
	@warning_ignore("integer_division")
	if k != DOOR_STONES / 2:
		return
	# The keystone's gold star.
	var c: Vector2 = at.call(PI * 0.5, DOOR_HALF + DOOR_JAMB * 0.5, DOOR_RISE + DOOR_BAND * 0.5)
	for d: Vector2 in [Vector2(0.0, -7.0), Vector2(0.0, 7.0), Vector2(-6.0, 0.0), Vector2(6.0, 0.0), Vector2(-3.0, -3.0), Vector2(3.0, 3.0)]:
		p.draw_line(c, c + d, GOLD, 1.0)
	p.draw_circle(c, 2.0, GOLD)


func _draw_arch(p: Part) -> void:
	var place := arch_placement(p.index)
	if place.built:
		_draw_door(p, place.g)
		return
	if _sprite(p, "arch", place.g):
		return
	# Two pillars either side of the entrance's opening and a lintel over it (the opening is one corridor wide).
	var half := maze.chamber.pitch * 0.5 - 0.5
	for side: float in [-1.0, 1.0]:
		var r := Rect2(p.at + Vector2(-0.5, side * half - 0.4), Vector2(1.0, 0.8))
		prism(p, r, WALL_H + 8.0, p.position, WALL_EAST, WALL_SOUTH, WALL_TOP, GOLD)
	var lintel := Rect2(p.at + Vector2(-0.5, -half), Vector2(1.0, half * 2.0))
	var up := Vector2(0.0, -(WALL_H + 8.0))
	var pts := PackedVector2Array()
	for g: Vector2 in [lintel.position, Vector2(lintel.end.x, lintel.position.y), lintel.end, Vector2(lintel.position.x, lintel.end.y)]:
		pts.append(_local(p, g) + up)
	p.draw_colored_polygon(pts, WALL_BAND)


func _draw_gate(p: Part) -> void:
	var rect: Rect2 = maze.slots()[p.index].rect
	# Raised: the carved slab painted along the corridor's cut (its lowest corner on the rect's far corner).
	var up_piece := "gate_up_x" if rect.size.x >= rect.size.y else "gate_up_y"
	var moving := (p.on and p.lift < 0.999) or (not p.on and p.lift > 0.001)
	var mat := p.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("clip", 1.0 if moving else 0.0)
	if moving and p.is_processing() and texture(up_piece) != null:
		# The slot opens dark; the stone, whole, stands in it shifted down by what is still under the floor, shuddering, and is cut
		# at the footprint's front edges (GATE_CLIP), so it rises out of the floor along the floor's own line.
		var foot := _poly(rect, p.position)
		p.draw_colored_polygon(foot, GATE_SLOT)
		var k := smoothstep(0.0, 1.0, p.lift)
		var shake := roundf(sin(Time.get_ticks_msec() * 0.09) * GATE_SHAKE) if k > 0.02 and k < 0.98 else 0.0
		var at := _local(p, rect.end) - anchor(up_piece) + Vector2(shake, roundf((WALL_H + 2.0) * (1.0 - k)))
		p.draw_texture(texture(up_piece), at)
		var rim := foot.duplicate()
		rim.append(rim[0])
		p.draw_polyline(rim, Color(GOLD, 0.5 + 0.5 * (1.0 - k)), 1.0)
		return
	if p.on and _sprite(p, up_piece, rect.end):
		# A rune breathing on the raised stone: a cold star and its glow.
		var t := Time.get_ticks_msec() * 0.001 + float(p.index) * 1.3
		var c := _local(p, rect.get_center()) + Vector2(0.0, -WALL_H * 0.5)
		var a := 0.55 + 0.3 * sin(t * 2.2)
		for j in 3:
			p.draw_circle(c, 13.0 - 4.0 * float(j), Color(RUNE, (0.05 + 0.04 * float(j)) * a))
		for d: Vector2 in [Vector2(0, -4), Vector2(0, 4), Vector2(-3, 0), Vector2(3, 0)]:
			p.draw_line(c, c + d, Color(RUNE, a), 1.0)
		return
	if not p.on and texture("floor") != null:
		# Lowered: a lighter marble plate with a gold edge and a gold star, flush with the floor.
		p.draw_colored_polygon(_poly(rect, p.position), Color(PLATE, 0.9))
		var rim := _poly(rect, p.position)
		rim.append(rim[0])
		p.draw_polyline(rim, GOLD, 1.0)
		var c := _local(p, rect.get_center())
		for d: Vector2 in [Vector2(0, -3), Vector2(0, 3), Vector2(-5, 0), Vector2(5, 0)]:
			p.draw_line(c, c + d, GOLD, 1.0)
		return
	if p.on:
		# Raised: a block as high as the walls, a cold light along its top.
		prism(p, rect.grow(0.15), WALL_H, p.position, Color(0.42, 0.50, 0.70), Color(0.34, 0.42, 0.62), Color(0.70, 0.80, 1.0), Color(0.55, 0.9, 1.0))
	else:
		# Lowered: a floor slab with a dark seam.
		p.draw_colored_polygon(_poly(rect, p.position), Color(0.50, 0.55, 0.70))
		var edge := _poly(rect, p.position)
		edge.append(edge[0])
		p.draw_polyline(edge, Color(0.4, 0.45, 0.58), 1.0)


func _draw_believer(p: Part) -> void:
	var face := believer_face(p.index)
	if not face.is_empty():
		var piece := "believer_%s_%s" % ["open" if p.on else "shut", face.axis]
		var at := maze.believer_gates()[p.index]
		var g := _along_y(piece, face.face, at.y) if face.axis == "y" else _along_x(piece, face.face, at.x)
		if _sprite(p, piece, g):
			if p.on:
				p.draw_circle(_local(p, g), 22.0, Color(GOLD, 0.10))
			return
	# A gate of two posts and a lintel across the corridor: gold when open, a dull shut slab when shut.
	var h := maze.chamber.pitch * 0.5 - 0.5
	var col := GOLD if p.on else COLD
	for side: float in [-1.0, 1.0]:
		prism(p, Rect2(p.at + Vector2(side * h - 0.25, -0.25), Vector2(0.5, 0.5)), WALL_H, p.position, col.darkened(0.15), col.darkened(0.3), col, col.lightened(0.3))
	if p.on:
		p.draw_circle(_local(p, p.at) + Vector2(0.0, -WALL_H * 0.6), 18.0, Color(GOLD, 0.12))
	else:
		prism(p, Rect2(p.at + Vector2(-h, -0.15), Vector2(h * 2.0, 0.3)), WALL_H * 0.7, p.position, COLD.darkened(0.1), COLD.darkened(0.25), COLD, COLD.lightened(0.2))


## Where the believer of the seat at `s` kneels: the middle of the seat's walk cell, where the road to it ends (first review: the inlays were
## painted on the seat's own point, a third of a unit off, and the believers knelt beside them).
static func seat_spot(s: Vector2) -> Vector2:
	return (s / WALK_CELL).floor() * WALK_CELL + Vector2.ONE * WALK_CELL * 0.5


## Where the seats' discs are painted: one a seat of the chamber.
static func seat_discs(m: CubeMaze) -> Array:
	return m.seats().map(seat_spot)


func _draw_seats(p: Part) -> void:
	if texture("seat_ring") != null:
		# The believers kneel on gold-ringed inlays (the concept's court), flush with the floor.
		# Grouped by kind (the rings, then the untextured halos and candles), so the seats stay a few draw calls.
		var t := Time.get_ticks_msec() * 0.001
		var seats := seat_discs(maze)
		for s: Vector2 in seats:
			_sprite(p, "seat_ring", s + Vector2(0.15, 0.15))
		if _growing:
			# Rings of light pulse out from the tree across the court while the chant holds.
			var tc := _local(p, maze.tree_at() + Vector2(0.4, 0.4))
			var reach := maze.court().size.x * 0.5 * 32.0
			for j in 2:
				var f := fposmod(t / RING_PERIOD + float(j) * 0.5, 1.0)
				p.draw_set_transform(tc, 0.0, Vector2(1.0, 0.5))
				p.draw_arc(Vector2.ZERO, 20.0 + reach * f, 0.0, TAU, 64, Color(RAY_GOLD, 0.55 * (1.0 - f)), 2.0)
			if _salute > SALUTE - SALUTE_WAVE:
				# A quarter grown: a broad wave of light rolls out over the court.
				var w := 1.0 - (_salute - (SALUTE - SALUTE_WAVE)) / SALUTE_WAVE
				p.draw_set_transform(tc, 0.0, Vector2(1.0, 0.5))
				p.draw_circle(Vector2.ZERO, reach * 1.3 * w, Color(RAY_GOLD, 0.16 * (1.0 - w)))
				for j in 3:
					p.draw_arc(Vector2.ZERO, reach * 1.3 * w * (1.0 - 0.07 * float(j)), 0.0, TAU, 64, Color(RAY_GOLD, 0.8 * (1.0 - w) / float(j + 1)), 4.0)
			p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# A warm halo where the believer kneels, and two candles at the ring's back, breathing.
		for s: Vector2 in seats:
			p.draw_set_transform(_local(p, s + Vector2(0.15, 0.15)), 0.0, Vector2(1.0, 0.5))
			p.draw_circle(Vector2.ZERO, 20.0, Color(RAY_GOLD, 0.05))
		p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in seats.size():
			for k in 2:
				var at := _local(p, seats[i] + (Vector2(-0.5, 0.05) if k == 0 else Vector2(0.05, -0.5))).round()
				var f := 0.5 + 0.5 * sin(t * 7.0 + float(i * 2 + k) * 1.9)
				p.draw_rect(Rect2(at + Vector2(-1.0, -4.0), Vector2(2.0, 4.0)), SEAT_CANDLE)
				p.draw_rect(Rect2(at + Vector2(-1.0, -6.0 - roundf(f)), Vector2(2.0, 2.0)), FLAME)
				p.draw_circle(at + Vector2(0.0, -6.0), 3.0 + f, Color(FLAME, 0.22))
		return
	for s: Vector2 in maze.seats():
		var ring := PackedVector2Array()
		for k in 13:
			var a := TAU * float(k) / 12.0
			ring.append(_local(p, s + Vector2(cos(a), sin(a)) * 0.45))
		p.draw_colored_polygon(ring, MARBLE_INLAY)
		p.draw_polyline(ring, MARBLE_LIGHT, 1.0)


func _draw_tree(p: Part) -> void:
	var stage := stage_index(maze.chamber)
	var piece := tree_piece(stage, _shown)
	if texture(piece) != null:
		# Its light is a pool (lights()); the painting carries its own glow. Round F: it breathes while it grows, dims under the
		# counter-rite, withers grey at a lost dawn, and a new painting fades in over the old one.
		var t := Time.get_ticks_msec() * 0.001
		var sc := tree_scale(stage, _shown) * (1.0 + (0.015 * sin(t * 1.7) if _growing else 0.0))
		var tint := Color.WHITE.lerp(Color(0.78, 0.68, 0.78), _blight * 0.6)
		if _end < 0:
			tint = tint.lerp(WITHER, clampf(end_age() / END_TIME, 0.0, 1.0))
			sc *= 1.0 - 0.06 * clampf(end_age() / END_TIME, 0.0, 1.0)
		if awakening != null:
			awakening.draw_tree(p, texture(piece), _local(p, p.at + Vector2(0.4, 0.4)), anchor(piece), sc)
		elif _form_t < 1.0 and _form_from != "" and texture(_form_from) != null:
			_sprite(p, _form_from, p.at + Vector2(0.4, 0.4), sc * 1.25, Color(tint, 1.0 - _form_t))
			_sprite(p, piece, p.at + Vector2(0.4, 0.4), sc * lerpf(0.85, 1.0, _form_t), Color(tint, _form_t))
		else:
			_sprite(p, piece, p.at + Vector2(0.4, 0.4), sc, tint)
		return
	var grow := 0.3 + 0.7 * _percent / 100.0
	var warm := Color(1.0, 0.78, 0.4)
	# The warmest light of the Cube: a soft glow that swells with the tree.
	for k in 4:
		p.draw_circle(Vector2(0.0, -40.0 * grow), (110.0 - 22.0 * float(k)) * grow, Color(warm, 0.05 + 0.03 * float(k)))
	var trunk := 5.0 + 5.0 * grow
	var th := 46.0 * grow
	p.draw_colored_polygon(PackedVector2Array([Vector2(-trunk, 0.0), Vector2(trunk, 0.0), Vector2(trunk * 0.6, -th), Vector2(-trunk * 0.6, -th)]), Color(0.36, 0.26, 0.2))
	var crown := Color(0.34, 0.62, 0.44).lerp(Color(0.5, 0.78, 0.5), _percent / 100.0)
	for off: Vector2 in [Vector2(-20, -10), Vector2(20, -10), Vector2(0, -26), Vector2(-10, 4), Vector2(12, 2)]:
		p.draw_circle(Vector2(0.0, -th) + off * grow, 26.0 * grow, crown)
	p.draw_circle(Vector2(0.0, -th - 14.0 * grow), 16.0 * grow, crown.lightened(0.18))


## The tree's painting at growth `percent` of a chamber whose tree is stage `stage`. The Sapling: its own, then from TREE_NEXT on
## the next stage's, so the night's growth shows. A higher chamber: from tree_0 (every rite starts from a new seed) one painting at a
## time up to its own stage's, each an even share of the growth.
const TREE_NEXT := 60.0


## A chamber with no row of its own (a test's) wears The Sapling's.
static func look_of(c: CubeChamber) -> Dictionary:
	return LOOKS.get(c.id, LOOKS[CubeChamber.T1])


static func stage_index(c: CubeChamber) -> int:
	return CubeChamber.STAGES.find(c.stage)


static func tree_piece(stage: int, percent: float) -> String:
	if stage == 0:
		return "tree_%d" % (1 if percent >= TREE_NEXT else 0)
	return "tree_%d" % _painting(stage, percent)


## The painting's scale: up to 1 over each painting's share of the night.
static func tree_scale(stage: int, percent: float) -> float:
	var from := 0.0
	var to := TREE_NEXT
	var first := percent < TREE_NEXT
	if stage == 0:
		if not first:
			from = TREE_NEXT
			to = 100.0
	else:
		var share := 100.0 / float(stage + 1)
		var k := _painting(stage, percent)
		from = share * k
		to = from + share
		first = k == 0
	var low := 0.75 if first else 0.8
	return low + (1.0 - low) * (percent - from) / (to - from)


## Which of a higher chamber's `stage` + 1 paintings shows at `percent`.
static func _painting(stage: int, percent: float) -> int:
	return clampi(int(percent * float(stage + 1) / 100.0), 0, stage)


func _draw_stone(p: Part) -> void:
	if _sprite(p, "stone_lit" if p.on else "stone_cold", p.at + Vector2(0.3, 0.3)):
		if p.on:
			for k in 3:
				p.draw_circle(Vector2(0.0, -40.0), 30.0 - 8.0 * float(k), Color(STONE_GLOW, 0.08 + 0.05 * float(k)))
		return
	var col := GOLD if p.on else COLD
	prism(p, Rect2(p.at + Vector2(-0.4, -0.4), Vector2(0.8, 0.8)), 12.0, p.position, col.darkened(0.15), col.darkened(0.3), col, col.lightened(0.25))
	if p.on:
		p.draw_circle(Vector2(0.0, -14.0), 26.0, Color(GOLD, 0.18))

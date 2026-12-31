class_name Decor
extends Node2D
## One small thing in town (a barrel, a garden, a tree...) standing in the y-sorted world. It has no per-frame
## work: it draws once through DecorArt and again only when a blast chars it or knocks it down. Its layer is dimmed
## with the ambient light (see Town), so it needs no lighting of its own. EnvironmentField hands it hits.

enum Kind {
	BARREL, CRATES, BENCH, FENCE, GARDEN, BUSH, ROCK, OAK, PINE, LAMP, BUNTING, SCARECROW, SIGNPOST, REEDS, FLOWERS,
	TABLE, SHIP, BOAT, DOCK, SHEEP, COW, CART, LOGS, PILE,
	## A captured Halcyon banner hung on a town wall (TownDecor.trophies; size.x names its cloth: 0 whole, 1 torn, 2 scorched).
	BANNER,
}
## Decor that belongs on the water, not the land.
const ON_WATER := [Kind.SHIP, Kind.BOAT, Kind.DOCK]

## A wall banner sorts SORT_NUDGE px lower than the ground point it hangs at, so the wall piece it hangs on (whose sort point is its front
## corner, up to a piece's length further on) never draws over it; its drawing is shifted back, so it shows where its ground point says.
const SORT_NUDGE := {Kind.BANNER: 20.0}

## A hit this strong (or any falling stone) knocks decor down; weaker hits char it by amount / CHAR_PER.
const KNOCK_AT := 30.0
const CHAR_PER := 60.0

var kind := Kind.BARREL
## Ground point it stands on (its sort corner), and its extent (a run's direction and length, a plot's size).
var at := Vector2.ZERO
var size := Vector2.ZERO
var seed_value := 0
## Its own size on top of its kind's tuning (ArtTuning.scale()): 1 for nearly everything; a city's piece may set it
## (CityDef.court_decor() "scale": the capital's practice dummies), about its ground point.
var scale_mul := 1.0
## 0..1 how burnt it is.
var char_amount := 0.0
var down := false
## Emitted once when a hit knocks it down (TownPools hides a lamp's light pool on it).
signal fell
## A PILE's pieces, back to front: {"kind", "at", "size", "seed"} each (TownDecor merges goods standing together
## into one node, one draw call instead of one each).
var parts: Array = []
## A stand-in for a piece drawn elsewhere while sprites are off: a baked piece (TownFloor) or a pile's part whose set
## is animated (DecorSprites.animated). It shows only while that set is drawn, and is no gameplay decor (the town
## never hands it to EnvironmentField: a blast reaches it only through the pile it belongs to, see `followers`).
var sprite_only := false
## A pile's animated parts, drawn by sprite_only nodes of their own: they char and fall with the pile.
var followers: Array[Decor] = []
## Multiplies the colour tuning: a baked piece's stand-in takes the floor's light (Town: GROUND_EVENING over the decor
## layer's EVENING, times the piece's own bake tint), so it matches the bake around it.
var tint_mul := Color.WHITE:
	set(v):
		tint_mul = v
		self_modulate = _tint()
var _glow: QuadFx
## A sprite lamp's lit glass (LampGlass), null for any other decor.
var _glass: LampGlass


## A sprite house lantern's lit glass, as a sprite street lamp's (Structure.draw_lamp_glass(): its colours, and its
## flicker, Structure.lamp_glass_step()) over the glass the sprite paints: its set's "glass" (DecorSprites.glass_rect()).
## One quad, coloured by lamp_glass.gdshader on the idle clock: no per-frame work. The shader writes its colour
## outright, so the decor layer's dimming (its modulate) never reaches it: it glows as the street lamps beside it do.
## It flickers on its own over the painted flame under it (lamp_house is a still: a strip's steps would be hidden).
class LampGlass extends Node2D:
	const SHADER := preload("res://shaders/lamp_glass.gdshader")
	## One material per (rect, phase): the town's lamps share a few.
	static var _materials := {}
	## The glass, local px about the lamp's ground point (unscaled: the node takes the lamp's ArtTuning scale).
	var rect := Rect2()
	## Its steps' phase: the lamp's seed % 5, as a street lamp's.
	var phase := 0

	## Show the glass at `r` (an empty rect hides it).
	func place(r: Rect2) -> void:
		rect = r
		visible = r.has_area()
		material = glass_material(r, phase) if visible else null
		queue_redraw()

	static func glass_material(r: Rect2, ph: int) -> ShaderMaterial:
		var key := "%s|%d" % [r, ph]
		if not _materials.has(key):
			var m := ShaderMaterial.new()
			m.shader = SHADER
			m.set_shader_parameter("rect", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
			m.set_shader_parameter("hz", Structure.LAMP_GLASS_HZ)
			m.set_shader_parameter("phase", float(ph))
			m.set_shader_parameter("core_color", Structure.COL_FLAME[0])
			m.set_shader_parameter("ring_color", Structure.COL_FLAME[1])
			m.set_shader_parameter("low_color", Structure.COL_FLAME[2])
			_materials[key] = m
		return _materials[key]

	func _draw() -> void:
		if rect.has_area():
			draw_rect(rect, Color.WHITE)

## Decor that moves in the wind (trees sway, bunting flutters, reeds and bushes stir; see ArtKit.wind_gain), and
## decor that rides the water (rises and falls a whole pixel; its sprite only, see wind.gdshader).
const SWAYS := [Kind.OAK, Kind.PINE, Kind.BUNTING, Kind.REEDS, Kind.BUSH, Kind.FLOWERS]
const BOBS := [Kind.SHIP, Kind.BOAT]
## Motion classes on the one wind shader: a sprite's top sways `sprite_sway` px; `bob` > 0 lifts the whole sprite
## instead (px, overrides the sway). Trees sway as the forest does. Plants take the same 1.5 px: the shader rounds the
## offset to whole px, so at 1.0 a plant's top stepped a px only while |sin| > 0.5, and a short plant in a taller plant
## atlas (PlantLayer: a 7 px flowerbed in the 10 px low atlas, weight 0.7) only while |sin| > 0.71, so short plants
## stirred less than tall ones; at 1.5 every plant's top takes a full px step either way most of the cycle.
const MOTION := {
	"tree": {"sprite_sway": 1.5, "bob": 0.0},
	"plant": {"sprite_sway": 1.5, "bob": 0.0},
	"bob": {"sprite_sway": 0.0, "bob": 1.0},
}
const PLANTS := [Kind.REEDS, Kind.BUSH, Kind.FLOWERS]
## One shared material per motion class (MOTION's keys), made on first use; and per (class, frames, fps) for an
## animated set ("<class>|<frames>|<fps>"; class "still" for kinds that do not move otherwise), so sheep and cows at
## one rate share one. A strip is exactly frames x frame width wide (test_decor_sprites), so frame_u = 1 / frames.
static var _motion: Dictionary = {}


## The wind shader every swaying tree, the bunting and the forest layer share (the "tree" class).
static func wind_material() -> ShaderMaterial:
	return _material("tree")


## The shared material for a decor kind's motion class, or null for decor that stands still. With `s`, the decor set
## the piece draws (DecorSprites.decor_set): an animated one (frames > 1) gets the class's motion plus frame stepping
## (wind.gdshader: anim_frames, anim_fps, frame_u, on the idle clock), one material per class, frames and fps; a still
## set changes nothing.
static func material_for(k: int, s: Dictionary = {}) -> ShaderMaterial:
	var c := _class(k)
	var frames := int(s.get("frames", 1))
	if frames <= 1 or s.get("tex") == null:
		return null if c == "" else _material(c)
	var fps := float(s.get("fps", 0.0))
	var frame_u := 1.0 / float(frames)
	var key := "%s|%d|%s" % [c if c != "" else "still", frames, fps]
	if not _motion.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/wind.gdshader")
		var still := {"sprite_sway": 0.0, "bob": 0.0}
		var motion: Dictionary = MOTION.get(c, still)
		for p: String in motion:
			m.set_shader_parameter(p, motion[p])
		m.set_shader_parameter("anim_frames", frames)
		m.set_shader_parameter("anim_fps", fps)
		m.set_shader_parameter("frame_u", frame_u)
		_motion[key] = m
	return _motion[key]


## A kind's motion class (MOTION's keys), or "" for one that stands still.
static func _class(k: int) -> String:
	if k in BOBS:
		return "bob"
	if k in PLANTS:
		return "plant"
	if k in SWAYS:
		return "tree"
	return ""


## Every motion class's material; set their `wind` to 0 to still all decor and the forest.
static func motion_materials() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for c: String in MOTION:
		out.append(_material(c))
	for key: String in _motion:
		if not MOTION.has(key):
			out.append(_motion[key])
	return out


static func _material(c: String) -> ShaderMaterial:
	if not _motion.has(c):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/wind.gdshader")
		for p: String in MOTION[c]:
			m.set_shader_parameter(p, MOTION[c][p])
		_motion[c] = m
	return _motion[c]


func setup(k: Kind, at_point: Vector2, extent: Vector2, s: int) -> Decor:
	kind = k
	at = at_point
	size = extent
	seed_value = s
	position = _sort_position()
	if kind == Kind.BUNTING:
		# Strung high over the street: above the people walking under it.
		z_index = 1
	return self


## The node's place: its ground point on screen, a SORT_NUDGE lower for a kind that has one (DecorArt paints about `position`, so the nudge
## changes only what it sorts behind).
func _sort_position() -> Vector2:
	return Iso.ground_to_screen(at) + Vector2(0.0, float(SORT_NUDGE.get(kind, 0.0)))


## This decor's key in ArtTuning ("barrel", "oak").
func tuning_key() -> String:
	return String(Kind.keys()[kind]).to_lower()


func _ready() -> void:
	add_to_group(&"decor_art")
	self_modulate = _tint()
	_art_state()
	if kind == Kind.LAMP:
		_glow = QuadFx.new().setup(FxParts.SH_LIGHT, Vector2(46, 23))
		_glow.set_param("color", Structure.TORCH_LIGHT)
		_glow.set_param("falloff", 1.6)
		_glow.set_param("intensity", 0.4)
		_glow.set_param("flicker", 0.6)
		_glow.run_on_shader_clock()
		_glow.z_as_relative = false
		_glow.z_index = -4
		add_child(_glow)
		_place_glow()
		_glass = LampGlass.new()
		_glass.phase = posmod(seed_value, 5)
		add_child(_glass)
		_sync_glass()


## The lamp's light pool: under its sprite's lantern ("glow" in its decor set) while it draws from one, else at its
## ground point; scaled with the drawing (ArtTuning).
func _place_glow() -> void:
	if is_instance_valid(_glow):
		_glow.position = DecorSprites.glow_offset(kind, seed_value, size) * ArtTuning.scale(tuning_key()) * scale_mul


## F7 switched the art (ArtToggle): draw again from the sprite or the polygons.
func art_changed() -> void:
	_art_state()
	self_modulate = _tint()
	_place_glow()
	_sync_glass()
	queue_redraw()


## The lamp's lit glass follows its sprite: at its set's glass while it draws from one and stands, else hidden.
func _sync_glass() -> void:
	if not is_instance_valid(_glass):
		return
	var n := DecorSprites.name_for(kind, seed_value, size, at) if not down else ""
	var r := DecorSprites.glass_rect(DecorSprites.decor_set(n), DecorSprites.flipped(kind, seed_value)) if n != "" 		else Rect2()
	if n.begins_with("street_lamp") and not GroundSkin.lamps_lit():
		r = Rect2()
	if is_instance_valid(_glow):
		_glow.visible = not n.begins_with("street_lamp") or r.has_area()
	_glass.scale = Vector2.ONE * ArtTuning.scale(tuning_key()) * scale_mul
	_glass.place(r)


## The material and, for a sprite_only stand-in, whether it shows (while sprites are on): both follow the art now.
## Trees and bunting keep their wind material either way (as before sprites: their polygons carry wind weights; a
## tree set is packed in an atlas, never a strip). Any other piece takes one only while it draws from a set (sprites
## on), and one that stands still draws through PixelAa's; drawn procedurally it has none, so it batches with the materialless decor around it.
func _art_state() -> void:
	var n := DecorSprites.name_for(kind, seed_value, size, at) if not kind in [Kind.PILE, Kind.OAK, Kind.PINE] else ""
	if n != "" or (kind == Kind.PILE and SpriteArt.on()):
		material = material_for(kind, DecorSprites.decor_set(n)) if n != "" else null
		if material == null:
			material = PixelAa.material()
	elif kind in [Kind.OAK, Kind.PINE, Kind.BUNTING]:
		material = material_for(kind)
	else:
		material = null
	PixelAa.blend(self)
	if sprite_only:
		visible = SpriteArt.on()


## Its colour now: its tuning, times tint_mul, charred by char_amount.
func _tint() -> Color:
	var own := ArtTuning.tint(tuning_key()) * tint_mul
	if kind == Kind.LAMP and not down and TownLook.active == Town.Look.NIGHT and GroundSkin.lamp_set() != "":
		own *= CleanAir.lamp_post()
	return own.lerp(Structure.COL_CHAR, char_amount * 0.7)


## Whether a piece ({kind, at, size, seed}) is drawn by a live node of its own now, not by the floor bake or a pile:
## sprites are on and its set is animated (DecorSprites.animated).
static func drawn_live(d: Dictionary) -> bool:
	return DecorSprites.animated(d.kind, d.seed, d.size, d.at)


## A pile's parts it draws itself: all but those drawn live (drawn_live), each by a sprite_only node of its own.
func pile_parts_drawn() -> Array:
	return parts.filter(func(p: Dictionary) -> bool: return not drawn_live(p))


## Moves the piece `by` ground units over the ground, a pile's parts and its stand-ins (followers) with it (The Far
## Gate draws the goods along the street). A decor piece bars no walk grid, so nothing else needs to know.
func shift(by: Vector2) -> void:
	at += by
	position = _sort_position()
	if not parts.is_empty():
		# The parts are copied before they move: the town's layout may share the dictionaries.
		var moved: Array = []
		for p: Dictionary in parts:
			var q := p.duplicate()
			q.at = Vector2(p.at) + by
			moved.append(q)
		parts = moved
	for f in followers:
		if is_instance_valid(f):
			f.shift(by)
	queue_redraw()


## A blast reached it: char it, or knock it down when the hit is strong enough.
func hit(amount: float, damage_kind: StringName) -> void:
	if down:
		return
	if amount >= KNOCK_AT or damage_kind == &"stone":
		down = true
		fell.emit()
		if is_instance_valid(_glow):
			_glow.queue_free()
		_sync_glass()
	else:
		char_amount = minf(char_amount + amount / CHAR_PER, 1.0)
	self_modulate = _tint()
	queue_redraw()
	for f in followers:
		if is_instance_valid(f):
			f.down = down
			f.char_amount = char_amount
			f._sync_glass()
			f.self_modulate = f._tint()
			f.queue_redraw()


func _draw() -> void:
	var sc := ArtTuning.scale(tuning_key()) * scale_mul
	if sc != 1.0:
		# Scaled about the ground point it stands on (this node's origin).
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
	ArtKit.begin()
	if kind == Kind.PILE:
		# Each piece in its own colour tuning (a pile only holds pieces drawn at their own size).
		for p: Dictionary in pile_parts_drawn():
			ArtKit.color_mul = ArtTuning.tint(String(Kind.keys()[p.kind]).to_lower())
			DecorArt.paint(p.kind, p.at, p.size, p.seed, position, down)
		ArtKit.color_mul = Color.WHITE
	else:
		DecorArt.paint(kind, at, size, seed_value, position, down)
	ArtKit.flush(self)

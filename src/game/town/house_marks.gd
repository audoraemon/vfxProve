class_name HouseMarks
extends Node2D
## Destruction leaves marks (docs/superpowers/specs/2026-12-29-homes-in-use.md). A house that burns or falls spoils the yards beside it, burnt or
## trampled, and leaves soot and its own pieces on the ground before its walls; a power that strikes a yard spoils that too. They stay for the night;
## a house that rises again takes its own away. One canvas item over the town's floor and its shadows, under all that stands, drawn anew only when
## something changed, from one sheet (tools/dev/small_decor/spoilt_yards.py). Drawing only: it reads the town and throws no dice. DAY and NIGHT.
## `--marks=off`: the ground stays clean, as before.

enum How { WHOLE, TRAMPLED, BURNT }

const SHEET := "res://assets/pixellab/decor/spoilt.png"
const PLACES := "res://assets/pixellab/decor/spoilt.json"
const NAMES: Array[String] = ["", "trampled", "burnt"]
## A yard this near a house that burns or falls is spoilt with it.
const BESIDE := 0.75
## So much damage in all spoils a yard: of fire, of anything that breaks things.
const BURN_AT := 20.0
const BREAK_AT := 30.0
## These leave a yard as it is: frost lies on it and melts.
const HARMLESS := [&"ice"]
## A house burning at this strength for so long has charred what stands beside it.
const FIERCE := 0.45
const CHARS_AFTER := 4.0
const LOOK_EVERY := 0.5
## The pieces of a house, by whether it burned; one for so many units of its two walls in sight, lying this far out: beyond what its ruin's own
## picture covers, most of them near.
const PIECES: Array[String] = ["stone", "beam", "tiles", "stones", "plaster", "beam_b", "stone", "tiles"]
const BURNT_PIECES: Array[String] = ["char", "ash", "stone", "char_b", "ash", "stones"]
const APART := 0.34
const OUT := Vector2(0.42, 1.25)
## The stain on the ground: one blot for so many units of wall, this far out; dust, where nothing burned, is this much fainter.
const SOOT_APART := 0.8
const SOOT_OUT := 0.42
const DUST := 0.55
const SOOTS := 3
const FALLS := [Structure.Kind.HOUSE, Structure.Kind.BARRACKS, Structure.Kind.TEMPLE]

static var _on := -1
static var _places := {}
static var _sheet: Texture2D

## [rect, set name, How, damage of fire, damage of force, the live Decor drawing it or null, the house that spoilt it or null]
var _yards: Array = []
## A structure's instance id (it may be freed) -> [[picture, screen point] ...]; `_soot` and `_dust` the same.
var _litter := {}
var _soot := {}
var _dust := {}
## The same -> seconds it has burned fiercely.
var _burning := {}
var _crowd: Crowd
var _poll := 0.0


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--marks=off" in OS.get_cmdline_user_args() else 1
	return _on == 1


## {picture: [x, y, wide, high, anchor x, anchor y]} in the sheet; empty without the art.
static func places() -> Dictionary:
	if _places.is_empty() and ResourceLoader.exists(SHEET):
		_places = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
		_sheet = load(SHEET)
	return _places


func setup(town: Town, env: EnvironmentField, crowd: Crowd) -> HouseMarks:
	_crowd = crowd
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	transform = Iso.BASIS.affine_inverse()  # (the ground plane it lies in is in ground units; these are pictures in screen pixels)
	if is_instance_valid(town.floor_node):
		modulate = town.floor_node.tint
	for g in City.current().gardens():
		var live: Decor = null
		for d in town.standing():
			if d.kind == Decor.Kind.GARDEN and d.at.is_equal_approx(g.position):
				live = d
		_yards.append([g, DecorSprites.name_for(Decor.Kind.GARDEN, 0, g.size, g.position, true), How.WHOLE, 0.0, 0.0, live, null])
	env.structure_destroyed.connect(_on_fallen)
	env.structure_restored.connect(_on_restored)
	env.ground_hit.connect(_on_ground_hit)
	env.lane_hit.connect(_on_lane_hit)
	return self


## What became of the yard on plot `g`.
func how(g: Rect2) -> How:
	for y: Array in _yards:
		if (y[0] as Rect2).is_equal_approx(g):
			return y[2]
	return How.WHOLE


## Yards spoilt, and houses with something of theirs on the ground.
func spoilt() -> int:
	return _yards.filter(func(y: Array) -> bool: return y[2] != How.WHOLE).size()


func littered() -> int:
	return _litter.size()


static func _gap(a: Rect2, b: Rect2) -> float:
	return Vector2(maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0),
		maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)).length()


func _spoil(y: Array, as_: How, by: Structure = null) -> void:
	if y[2] >= as_:
		return
	y[2] = as_
	y[6] = by
	if is_instance_valid(y[5]):
		(y[5] as Decor).visible = false
	queue_redraw()


func _spoil_beside(s: Structure, as_: How) -> void:
	for y: Array in _yards:
		if _gap(y[0], s.footprint) <= BESIDE:
			_spoil(y, as_, s)


func _on_fallen(s: Structure, kind: StringName) -> void:
	var id := s.get_instance_id()
	if not s.kind in FALLS or _litter.has(id):
		return
	var burnt := kind in FireManager.FIRE_KINDS or _burning.has(id) \
		or (is_instance_valid(_crowd) and _crowd.fires != null and _crowd.fires.is_burning(s))
	_spoil_beside(s, How.BURNT if burnt else How.TRAMPLED)
	_litter[id] = _pieces(s.footprint, BURNT_PIECES if burnt else PIECES)
	if burnt:
		_blacken(s)
	elif not _soot.has(id):
		_dust[id] = _stain(s.footprint)
	queue_redraw()


## Its pieces before the two walls in sight, spread evenly, each a little aside by the place it lies on.
static func _pieces(f: Rect2, of: Array[String]) -> Array:
	var out := []
	var seed := int(f.position.x * 97.0) * 31 + int(f.position.y * 89.0)
	for side in 2:
		var long := f.size.x if side == 0 else f.size.y
		var n := maxi(int(long / APART), 2)
		for i in n:
			var t := (i + 0.2 + 0.6 * ArtKit.hash01(seed, 40 + side * 50 + i)) / n
			var far := lerpf(OUT.x, OUT.y, pow(ArtKit.hash01(seed, 41 + side * 50 + i * 3), 1.6))
			var g := Vector2(f.position.x + long * t, f.end.y + far) if side == 0 else Vector2(f.end.x + far, f.position.y + long * t)
			if _dry(g, 0.25):
				out.append([of[(i + side * 3 + (seed & 7)) % of.size()], Iso.ground_to_screen(g).round()])
	return out


## Soot on the ground before its walls.
func _blacken(s: Structure) -> void:
	var id := s.get_instance_id()
	if _soot.has(id):
		return
	_dust.erase(id)
	_soot[id] = _stain(s.footprint)
	queue_redraw()


## Blots before the two walls in sight of what stands on `f`, and one round the corner between them.
static func _stain(f: Rect2) -> Array:
	var at := []
	if _dry(f.end, 0.75):
		at.append(["soot_%d" % posmod(int(f.end.x * 5.0), SOOTS), Iso.ground_to_screen(f.end + Vector2(0.2, 0.2)).round()])
	for side in 2:
		var long := f.size.x if side == 0 else f.size.y
		var n := maxi(roundi(long / SOOT_APART), 1)
		for i in n:
			var t := (i + 0.5) / n
			var g := Vector2(f.position.x + long * t, f.end.y + SOOT_OUT) if side == 0 else Vector2(f.end.x + SOOT_OUT, f.position.y + long * t)
			if _dry(g, 0.6):
				at.append(["soot_%d" % posmod(i + side + int(f.position.x * 7.0), SOOTS), Iso.ground_to_screen(g).round()])
	return at


## Whether no water comes within `clear` of the ground point `g`: nothing lies on a river.
static func _dry(g: Vector2, clear: float) -> bool:
	for w in TownMist.water_rects():
		if w.grow(clear).has_point(g):
			return false
	return true


func _on_restored(s: Structure) -> void:
	for of: Dictionary in [_litter, _soot, _dust, _burning]:
		of.erase(s.get_instance_id())
	for y: Array in _yards:
		if is_same(y[6], s):
			y[2] = How.WHOLE
			y[3] = 0.0
			y[4] = 0.0
			y[6] = null
			if is_instance_valid(y[5]):
				(y[5] as Decor).visible = true
	queue_redraw()


func _on_ground_hit(center: Vector2, radius: float, amount: float, kind: StringName) -> void:
	for y: Array in _yards:
		if y[2] != How.BURNT and center.distance_to(center.clamp((y[0] as Rect2).position, (y[0] as Rect2).end)) <= radius:
			_hurt(y, amount, kind)


func _on_lane_hit(origin: Vector2, dir: Vector2, half_width: float, along_min: float, along_max: float, kind: StringName) -> void:
	for y: Array in _yards:
		var rel := (y[0] as Rect2).get_center() - origin
		var along := rel.dot(dir)
		if y[2] != How.BURNT and along >= along_min and along <= along_max and absf(rel.dot(dir.orthogonal())) <= half_width + 0.3:
			_hurt(y, 99999.0, kind)


func _hurt(y: Array, amount: float, kind: StringName) -> void:
	if kind in HARMLESS:
		return
	var k := 3 if kind in FireManager.FIRE_KINDS else 4
	y[k] = float(y[k]) + amount
	if y[3] >= BURN_AT:
		_spoil(y, How.BURNT)
	elif y[4] >= BREAK_AT:
		_spoil(y, How.TRAMPLED)


func _process(delta: float) -> void:
	_poll += delta
	if _poll < LOOK_EVERY:
		return
	step(_poll)
	_poll = 0.0


## Looks at the fires `delta` seconds on: a house that has burned fiercely for a while has charred what is beside it.
func step(delta: float) -> void:
	if not is_instance_valid(_crowd) or _crowd.fires == null or _crowd.fires.fires.is_empty():
		return
	for k: Variant in _crowd.fires.fires:
		if not is_instance_valid(k) or not (k as Structure).kind in FALLS or _soot.has(k.get_instance_id()) or _crowd.fires.intensity(k) < FIERCE:
			continue
		var id: int = k.get_instance_id()
		_burning[id] = float(_burning.get(id, 0.0)) + delta
		if _burning[id] >= CHARS_AFTER:
			_spoil_beside(k, How.BURNT)
			_blacken(k)


func _draw() -> void:
	var at := places()
	if at.is_empty() or not SpriteArt.on():
		return
	for y: Array in _yards:
		if y[2] != How.WHOLE:
			_put(at, "%s/%s" % [y[1], NAMES[y[2]]], Iso.ground_to_screen((y[0] as Rect2).position).round())
	for list: Array in _dust.values():
		for one: Array in list:
			_put(at, one[0], one[1], Color(1.0, 1.0, 1.0, DUST))
	for list: Array in _soot.values():
		for one: Array in list:
			_put(at, one[0], one[1])
	for list: Array in _litter.values():
		for one: Array in list:
			_put(at, one[0], one[1])


func _put(at: Dictionary, picture: String, p: Vector2, tint := Color.WHITE) -> void:
	var r: Array = at.get(picture, [])
	if r.is_empty():
		return
	draw_texture_rect_region(_sheet, Rect2(p.x - float(r[4]), p.y - float(r[5]), r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]), tint, false, false)

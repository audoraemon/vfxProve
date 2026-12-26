class_name HouseHover
extends Node2D
const BPX139 := preload("res://src/core/bench_prof.gd")
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): hover a dwelling (section 9). When the mouse has rested
## HOLD seconds on a dwelling (its footprint, or the house as drawn: its outline on screen) and no power is being aimed, the house's
## outline glows softly and each living resident out in the town gets a soft ring at their feet in the same colour. Residents inside
## add nothing: the windows already show them. No numbers, no panel; it ends when the mouse leaves. Visual only: it reads the
## registry and the people's positions, nothing the player cannot already see.
## Town.attach_houses() makes it in the DAY and NIGHT looks while HouseLife.on. The mouse is the battlefield's mouse_ground(); the
## aiming state is the Targeting node of the battlefield's ground plane (a focused or aimed power): both can be replaced
## (`mouse_fn`, `targeting`) for tests and captures, and `pin()` shows a house at once for a capture.

## Seconds the mouse must rest on a house.
const HOLD := 0.3
## The glow's colour (ArtKit.GLOW) and the rings' size (screen px, half-width) and strengths.
const RING_R := 9.0
const OUTLINE_ALPHA := [0.12, 0.26, 0.6]
## The glow's three strokes, wide and faint to thin and strong (named, so UI tests see an explicit positive width).
const OUTLINE_WIDE := 5.0
const OUTLINE_MID := 3.0
const OUTLINE_THIN := 1.0
## The outline pulses gently in these stepped frames while the game moves.
const PULSE := 3.0
const DRAW_STEP := 0.125
## A node sorts just after its house (TownLookDecor.SORT_AFTER) and a ring just before its person.
const SORT_AFTER := 0.01

var registry: HouseRegistry
var town: Town
## The dwelling hovered now, or null.
var hovered: Structure
## Where the mouse is, in ground units (Vector2.INF: nowhere); null for the battlefield's mouse_ground().
var mouse_fn := Callable()
## The aiming state; null finds the battlefield's Targeting node.
var targeting: Targeting
var _cand: Structure
var _rest := 0.0
var _pinned := false
var _clock := 0.0
var _draw_in := 0.0
var _glow: Glow
var _rings: Array[Ring] = []
## Dwelling -> {"box": Rect2, "poly": PackedVector2Array}: its outline on screen (a house only moves when it falls).
var _shapes := {}


## The outline of the hovered house, in a node sorted just after it.
class Glow extends Node2D:
	var hover: HouseHover
	var poly := PackedVector2Array()
	var pulse := 1.0

	func _draw() -> void:
		var t__ := BPX139.begin()
		_draw__raw()
		BPX139.add(&"d:house_hover/in", t__)
		BPX139.count(&"nd:house_hover/in")


	func _draw__raw() -> void:
		var pts := poly
		var a: Array = HouseHover.OUTLINE_ALPHA
		draw_polyline(pts, Color(ArtKit.GLOW, float(a[0]) * pulse), HouseHover.OUTLINE_WIDE)
		draw_polyline(pts, Color(ArtKit.GLOW, float(a[1]) * pulse), HouseHover.OUTLINE_MID)
		draw_polyline(pts, Color(ArtKit.GLOW, float(a[2]) * pulse), HouseHover.OUTLINE_THIN)


## A resident's ring on the ground, in a node sorted just before them.
class Ring extends Node2D:
	var person: Person

	func _draw() -> void:
		var t__ := BPX139.begin()
		_draw__raw()
		BPX139.add(&"d:house_hover/in", t__)
		BPX139.count(&"nd:house_hover/in")


	func _draw__raw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, HouseHover.RING_R, 0.0, TAU, 20, Color(ArtKit.GLOW, 0.18), 4.0)
		draw_arc(Vector2.ZERO, HouseHover.RING_R, 0.0, TAU, 20, Color(ArtKit.GLOW, 0.65), 1.5)


func setup(reg: HouseRegistry, town_: Town) -> HouseHover:
	registry = reg
	town = town_
	y_sort_enabled = true
	if registry == null:
		return self
	for s in registry.houses():
		if registry.is_dwelling(s):
			_shape_of(s)
	var env: EnvironmentField = registry.env
	if is_instance_valid(env):
		env.structure_destroyed.connect(_on_destroyed)
		env.structure_removed.connect(_on_removed)
	return self


func _process(delta: float) -> void:
	var t__ := BPX139.begin()
	_process__raw(delta)
	BPX139.add(&"p:house_hover", t__)


func _process__raw(delta: float) -> void:
	step(delta)


## The living residents out in the town: the ones that get a ring.
func ring_targets() -> Array[Person]:
	var out: Array[Person] = []
	if hovered == null or not is_instance_valid(hovered) or registry == null:
		return out
	for p in registry.residents(hovered):
		if p.is_alive() and not p.inside and not p.night_indoors and not p.rest_indoors:
			out.append(p)
	return out


## How many rings are shown.
func ring_count() -> int:
	var n := 0
	for r in _rings:
		n += 1 if r.visible else 0
	return n


## Shows `s` hovered at once (a capture), until clear() or a mouse that moves off it.
func pin(s: Structure) -> void:
	_pinned = true
	_show(s)


func clear() -> void:
	_pinned = false
	_cand = null
	_rest = 0.0
	_show(null)


## The dwelling `at` (ground) is on: inside its footprint, or inside the house as drawn; the nearest the front when two overlap. Null
## for none, a ruin, or a shelter that is no dwelling.
func house_at(at: Vector2) -> Structure:
	if at == Vector2.INF or registry == null:
		return null
	var best: Structure = null
	var best_key := -INF
	var sp := Iso.ground_to_screen(at)
	for s: Structure in _shapes:
		if not is_instance_valid(s) or s.destroyed:
			continue
		var key := s.footprint.end.x + s.footprint.end.y
		if s.footprint.has_point(at):
			key += 1000.0
		elif not ((_shapes[s].box as Rect2).has_point(sp) and Geometry2D.is_point_in_polygon(sp, _shapes[s].poly)):
			continue
		if key > best_key:
			best_key = key
			best = s
	return best


func _shape_of(s: Structure) -> void:
	var poly: PackedVector2Array = TownDecor._silhouette(s.footprint, s.height)
	var box := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		box = box.expand(q)
	_shapes[s] = {"box": box, "poly": poly}


## Reads the mouse and the aiming state; times the rest on a house; keeps the rings on their people.
func step(dt: float) -> void:
	if registry == null:
		return
	_clock += dt
	if _aimed():
		if hovered != null:
			clear()
		_cand = null
		_rest = 0.0
		return
	if not _pinned:
		var s := house_at(_mouse())
		if s != _cand:
			_cand = s
			_rest = 0.0
			if s == null or s != hovered:
				_show(null)
		if s != null:
			_rest += dt
			if _rest >= HOLD and hovered != s:
				_show(s)
	elif hovered != null and (not is_instance_valid(hovered) or hovered.destroyed):
		clear()
	if hovered != null:
		_sync_rings()
		_draw_in -= dt
		if _draw_in <= 0.0:
			_draw_in = DRAW_STEP
			if _glow != null and HouseLife.moving:
				_glow.pulse = 0.88 + 0.12 * sin(_clock * PULSE)
				_glow.queue_redraw()


func _mouse() -> Vector2:
	if mouse_fn.is_valid():
		return mouse_fn.call()
	var bf: Battlefield = town.battlefield() if town != null else null
	return bf.mouse_ground() if bf != null else Vector2.INF


## Whether a power is focused or being aimed (Targeting.slot, aiming, placed).
func _aimed() -> bool:
	var t := targeting
	if t == null:
		var bf: Battlefield = town.battlefield() if town != null else null
		if bf != null and is_instance_valid(bf.ground_plane):
			t = bf.ground_plane.get_node_or_null("Targeting") as Targeting
	return t != null and is_instance_valid(t) and (t.slot >= 0 or t.aiming or t.placed)


func _show(s: Structure) -> void:
	if s == hovered:
		return
	hovered = s
	if s == null:
		if _glow != null:
			_glow.visible = false
		for r in _rings:
			r.visible = false
			r.person = null
		return
	if _glow == null:
		_glow = Glow.new()
		_glow.hover = self
		add_child(_glow)
	var shape: Dictionary = _shapes.get(s, {})
	if shape.is_empty():
		_shape_of(s)
		shape = _shapes[s]
	_glow.position = s.position + Vector2(0.0, SORT_AFTER)
	var local := PackedVector2Array()
	for q: Vector2 in shape.poly:
		local.append(q - _glow.position)
	local.append(local[0])
	_glow.poly = local
	_glow.pulse = 1.0
	_glow.visible = true
	_glow.queue_redraw()
	_sync_rings()


## One ring per living resident outside, at their feet.
func _sync_rings() -> void:
	var who := ring_targets()
	while _rings.size() < who.size():
		var r := Ring.new()
		add_child(r)
		_rings.append(r)
	for i in _rings.size():
		var r := _rings[i]
		if i < who.size():
			if r.person != who[i]:
				r.person = who[i]
				r.queue_redraw()
			r.position = who[i].foot_px() + Vector2(0.0, -SORT_AFTER)
			r.visible = true
		else:
			r.visible = false
			r.person = null


## A house that fell is no longer hovered (house_at() skips it until it is rebuilt).
func _on_destroyed(s: Structure, _kind = null) -> void:
	if s == hovered or s == _cand:
		clear()


func _on_removed(s: Structure) -> void:
	_shapes.erase(s)
	if s == hovered or s == _cand:
		clear()

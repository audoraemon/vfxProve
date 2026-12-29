class_name EnvironmentField
extends Node
## Registry of destructible structures with ground-space damage queries, like EnemyField for props.

const BenchProf := preload("res://src/core/bench_prof.gd")

## A structure was destroyed (any cause); the game's rules count these.
signal structure_destroyed(s: Structure, kind: StringName)
## Damage landed on a structure that still stands (FireManager lights fires from it).
signal structure_hit(s: Structure, amount: float, kind: StringName)
## A fallen structure was rebuilt (Structure.restore()).
signal structure_restored(s: Structure)
## A structure built after the town (v0.06's thorns), and one taken away again (remove()).
signal structure_added(s: Structure)
signal structure_removed(s: Structure)
## A structure was blighted (blight(); v0.05's Blight), or came clean again (unblight()).
signal structure_blighted(s: Structure)
signal structure_unblighted(s: Structure)
## A decor piece was taken out of the town (remove_decor()); emitted before the node is freed, so the town can
## forget it and its stand-ins (Decor.followers).
signal decor_removed(d: Decor)
## Damage landed on the ground round a point, or down a lane, whatever stood there (HouseMarks spoils the yards it reached).
signal ground_hit(center: Vector2, radius: float, amount: float, kind: StringName)
signal lane_hit(origin: Vector2, dir: Vector2, half_width: float, along_min: float, along_max: float, kind: StringName)

## Spatial index cell (ground units) for near() and the other area queries; blocked() uses the finer FINE_CELL
## index. Margins up to MAX_MARGIN are covered.
const CELL := 2.0
const MAX_MARGIN := 0.5
const _NONE: Array = []

var lights: LightField
## Y-sorted world layer structures are added to (null in headless tests).
var world_parent: Node
var fx_parent: Node
var fx_back: Node
var rng := RandomNumberGenerator.new()

var _structures: Array[Structure] = []
## Small things in town (barrels, gardens, trees...) that blasts char or knock down; empty in the sandbox.
var _decor: Array[Decor] = []
## Vector2i cell -> structures whose footprint, grown by MAX_MARGIN, touches that cell.
var _grid := {}
## Counts near() queries; see Structure.near_query.
var _near_query := 0
## Vector2i fine cell -> the structures people cannot walk through whose footprint, grown by MAX_MARGIN, touches
## it: blocked() asks for every step of every walker, and a 2-unit cell's list was long.
var _fine := {}
const FINE_CELL := 0.5
## Bumped whenever the set of structures changes (added, cleared, re-indexed): caches built from them are stale.
var layout_epoch := 0
## Structures idle in view (Structure.idle), visited round-robin so each is checked LIGHT_HZ times a second.
var _idle: Array[Structure] = []
var _idle_at := 0
var _idle_due := 0.0
## Bumped whenever a structure is destroyed or rebuilt.
var destroy_epoch := 0
## Walls that Hold (higher Awakens §5): every structure's damage_scale, those standing and those added later. Mission sets it from
## the def's gifts; clear() puts it back.
var damage_scale := 1.0:
	set(value):
		damage_scale = value
		for s in _structures:
			if is_instance_valid(s):
				s.damage_scale = value


## `tag` picks a variant of the kind's art (&"tavern", &"smithy", &"lamp"); see Structure.art_tag.
func add_structure(rect: Rect2, height: float, kind: Structure.Kind, role := &"", tag := &"") -> Structure:
	var s := Structure.new().setup(rect, height, kind, rng.randi(), role, tag)
	s.lights = lights
	s.fx_parent = fx_parent
	s.fx_back = fx_back
	s.damage_scale = damage_scale
	s.broken.connect(_on_structure_broken)
	s.idled.connect(_on_idled)
	s.restored.connect(_on_structure_restored)
	s.hit.connect(_on_structure_hit)
	if kind == Structure.Kind.TORCH and lights != null:
		s.light_id = lights.add_static(rect.get_center(), 2.4, Structure.TORCH_LIGHT, 0.55, 1.0)
	_structures.append(s)
	_index(s)
	layout_epoch += 1
	if world_parent != null:
		world_parent.add_child(s)
	structure_added.emit(s)
	return s


## A small ruined city block around the 14x14 sandbox, leaving the middle open for enemies.
func build_city() -> void:
	var T := Structure.Kind.TOWER
	var B := Structure.Kind.BLOCK
	var W := Structure.Kind.WALL
	var C := Structure.Kind.CRATES
	var layout := [
		[Rect2(-6.4, -6.4, 1.6, 1.6), 92.0, T], [Rect2(4.6, -6.3, 1.8, 1.4), 84.0, T],
		[Rect2(-6.3, 4.4, 1.5, 1.9), 78.0, T], [Rect2(4.9, 4.9, 1.4, 1.4), 30.0, B],
		[Rect2(-3.6, -6.0, 2.2, 1.2), 46.0, B], [Rect2(0.8, -6.1, 2.0, 1.2), 40.0, B],
		[Rect2(-6.2, -2.2, 1.2, 2.4), 44.0, B], [Rect2(5.3, -1.6, 1.2, 2.2), 50.0, B],
		[Rect2(-2.2, 5.0, 2.4, 1.2), 42.0, B], [Rect2(2.4, 5.2, 1.8, 1.2), 36.0, B],
		[Rect2(-3.4, -3.0, 1.8, 0.35), 14.0, W], [Rect2(2.0, 1.6, 0.35, 1.8), 14.0, W],
		[Rect2(1.8, -3.2, 1.6, 0.35), 14.0, W], [Rect2(-3.2, 1.8, 0.35, 1.6), 14.0, W],
		[Rect2(0.6, -1.8, 0.6, 0.6), 12.0, C], [Rect2(-1.9, 0.9, 0.7, 0.5), 10.0, C],
		[Rect2(3.4, 0.4, 0.6, 0.6), 12.0, C], [Rect2(-4.4, -0.6, 0.6, 0.6), 11.0, C],
	]
	for item in layout:
		add_structure(item[0], item[1], item[2])


## Castle courtyard: keeps on the corners, crenellated walls along the back edges, timber houses,
## barricades and torches, leaving the middle open for the horde.
func build_castle() -> void:
	var K := Structure.Kind.KEEP
	var W := Structure.Kind.CASTLE_WALL
	var H := Structure.Kind.HOUSE
	var T := Structure.Kind.TORCH
	var C := Structure.Kind.CRATES
	var layout := [
		[Rect2(-6.6, -6.6, 1.8, 1.8), 96.0, K], [Rect2(4.8, -6.6, 1.8, 1.8), 88.0, K],
		[Rect2(-6.6, 4.9, 1.6, 1.6), 80.0, K],
		[Rect2(-4.6, -6.5, 9.2, 0.7), 34.0, W], [Rect2(-6.5, -4.6, 0.7, 9.3), 34.0, W],
		[Rect2(-3.0, -4.9, 1.8, 1.2), 24.0, H], [Rect2(1.0, -5.0, 1.4, 1.4), 22.0, H],
		[Rect2(-5.2, 1.4, 1.2, 1.8), 24.0, H], [Rect2(4.8, 2.0, 1.4, 1.6), 22.0, H],
		[Rect2(2.2, 4.8, 1.8, 1.2), 22.0, H],
		[Rect2(-2.6, 2.6, 1.4, 0.4), 12.0, C], [Rect2(2.4, -1.8, 0.5, 1.2), 12.0, C],
		[Rect2(-3.4, -2.2, 0.5, 0.5), 10.0, C],
		[Rect2(-4.2, -5.6, 0.2, 0.2), 16.0, T], [Rect2(3.6, -5.6, 0.2, 0.2), 16.0, T],
		[Rect2(-5.6, -1.2, 0.2, 0.2), 16.0, T], [Rect2(-5.6, 3.4, 0.2, 0.2), 16.0, T],
		[Rect2(0.2, 3.2, 0.2, 0.2), 16.0, T], [Rect2(4.2, -0.6, 0.2, 0.2), 16.0, T],
	]
	for item in layout:
		add_structure(item[0], item[1], item[2])


func clear() -> void:
	for s in _structures:
		if not is_instance_valid(s):
			continue
		if s.is_inside_tree():
			s.queue_free()
		else:
			s.free()
	_structures.clear()
	_idle.clear()
	_grid.clear()
	_fine.clear()
	damage_scale = 1.0
	layout_epoch += 1


## Take one structure out of the field and free it (the town's teardown). The spatial index is rebuilt, so
## this is for the handful of times a map is torn down, not for destruction — destroyed buildings stay.
## `announce` (v0.06): tell the walk grid and the crowd (structure_removed) -- a thorn wall withering mid-mission;
## a town torn down for a restart does not, its grid and crowd go with it.
## `keep_node` (Eminent Domain clearing a street of ruins): the structure leaves the field just the same, but its node is
## hidden and stilled rather than freed, so whatever still holds it (a mission's house, a shelter's entry) holds a
## fallen building, not a freed object. It is marked taken and the field lets go of its signals: restore() on it does
## nothing (a mission's relight or rebuild raises no invisible building, and the walk grid closes no cell for it).
## `reindex` false (a batch: The Swallowing Dark's fold takes dozens in a few frames): instead of rebuilding the whole index, `s` is
## struck from just the cells its footprint covers (_unindex()), so the index is never stale in between; call reindex() once after
## the batch. The same list, index, walk grid and signals as single removes (test_environment). The closing reindex() may be skipped
## -- a fold cut short (The Swallowing Dark ended before its last removal) never makes it -- and that is safe: each _unindex() has
## already struck its structure from the same two indexes _reindex() rebuilds, so the index is already what a rebuild would give.
func remove(s: Structure, announce := true, keep_node := false, reindex := true) -> void:
	if keep_node and is_instance_valid(s):
		s.taken = true
		for pair: Array in [[s.broken, _on_structure_broken], [s.idled, _on_idled], [s.restored, _on_structure_restored],
				[s.hit, _on_structure_hit]]:
			if (pair[0] as Signal).is_connected(pair[1]):
				(pair[0] as Signal).disconnect(pair[1])
	if announce and _structures.has(s):
		structure_removed.emit(s)
	_structures.erase(s)
	_idle.erase(s)
	if not reindex:
		_unindex(s)  # before a free below: it reads the footprint
	if is_instance_valid(s):
		if s.light_id != 0 and lights != null:
			lights.remove(s.light_id)
			s.light_id = 0
		if keep_node:
			s.visible = false
			s.set_process(false)
		elif s.is_inside_tree():
			s.queue_free()
		else:
			s.free()
	if reindex:
		_reindex()


## Blight `s` (v0.05): its use is gone until unblight().
func blight(s: Structure) -> void:
	if not is_instance_valid(s) or s.blighted or s.destroyed:
		return
	s.set_blighted(true)
	structure_blighted.emit(s)


func unblight(s: Structure) -> void:
	if not is_instance_valid(s) or not s.blighted:
		return
	s.set_blighted(false)
	structure_unblighted.emit(s)


## Rebuild the spatial index (a structure's footprint or walkability changed).
func reindex() -> void:
	_reindex()


func _reindex() -> void:
	_grid.clear()
	_fine.clear()
	layout_epoch += 1
	for s in _structures:
		if is_instance_valid(s):
			_index(s)


## Wake every sleeping structure that has come into view (Structure.asleep): one loop here instead of every
## structure in town being processed each frame to find out it is still off screen.
func _process(delta: float) -> void:
	var t0 := BenchProf.begin()
	_step(delta)
	BenchProf.add(&"env_field", t0)


func _step(delta: float) -> void:
	# The sprites' idle strips run on this field's time: frozen with the mission, stopped with it.
	SpriteView.tick_clock(self, delta)
	var v := Structure.view
	tick_idle(delta, v)
	if not v.has_area():
		return
	for s in _structures:
		if s.asleep and not s.idle and is_instance_valid(s) and s.view_box().intersects(v):
			s.wake()


func _exit_tree() -> void:
	SpriteView.release_clock(self)


func _on_idled(s: Structure) -> void:
	_idle.append(s)


## Check the idle structures' light, a slice a frame so each is seen Structure.LIGHT_HZ times a second; drop any
## that woke, left the view or was freed.
func tick_idle(delta: float, v: Rect2) -> void:
	if _idle.is_empty():
		return
	_idle_due = minf(_idle_due + _idle.size() * Structure.LIGHT_HZ * delta, _idle.size())
	var n := int(_idle_due)
	_idle_due -= n
	for k in n:
		if _idle.is_empty():
			return
		if _idle_at >= _idle.size():
			_idle_at = 0
		var s := _idle[_idle_at]
		if is_instance_valid(s) and s.idle and s.idle_check(v):
			_idle_at += 1
		else:
			# Swapped out: the order does not matter, only that everyone gets their turn.
			_idle[_idle_at] = _idle[_idle.size() - 1]
			_idle.pop_back()


## Register a decor piece for blasts to reach.
func add_decor(d: Decor) -> void:
	_decor.append(d)


func decor() -> Array[Decor]:
	return _decor


## Take one decor piece out of the town for good (Skylift carries the goods off): the field forgets it, the town
## is told (decor_removed), and the node and its stand-ins (Decor.followers) are freed. Nothing is left lying.
func remove_decor(d: Decor) -> void:
	if not _decor.has(d):
		return
	_decor.erase(d)
	decor_removed.emit(d)
	if not is_instance_valid(d):
		return
	for f in d.followers:
		_free_node(f)
	_free_node(d)


static func _free_node(n: Node) -> void:
	if not is_instance_valid(n):
		return
	if n.is_inside_tree():
		n.queue_free()
	else:
		n.free()


## Forget every decor piece (the town is being torn down).
func clear_decor() -> void:
	_decor.clear()


func structures() -> Array[Structure]:
	return _structures


## Structures whose footprint comes within `r` of `g`, from the spatial index -- for a person deciding what it
## stands in front of. A radius beyond the index's margin still works; it just walks more cells.
func near(g: Vector2, r: float) -> Array[Structure]:
	var out: Array[Structure] = []
	# A structure spans several cells: the query stamp counts it once, where out.has() made this quadratic
	# (the busiest per-person query in the crowd, ten times a second each).
	_near_query += 1
	var q := _near_query
	var c0 := _cell(g - Vector2(r, r))
	var c1 := _cell(g + Vector2(r, r))
	for cx in range(c0.x, c1.x + 1):
		for cy in range(c0.y, c1.y + 1):
			for s: Structure in _grid.get(Vector2i(cx, cy), _NONE):
				if not is_instance_valid(s) or s.near_query == q:
					continue
				s.near_query = q
				if s.footprint.grow(r).has_point(g):
					out.append(s)
	return out


## True when a standing structure units cannot walk through occupies the ground point (rubble, gates, the bridge
## and fields are walkable). Only the structures indexed in g's cell are checked.
func blocked(g: Vector2, margin := 0.15) -> bool:
	var candidates: Array = _structures if margin > MAX_MARGIN \
		else _fine.get(Vector2i(floori(g.x / FINE_CELL), floori(g.y / FINE_CELL)), _NONE)
	for s in candidates:
		if is_instance_valid(s) and (not s.destroyed or s.leaves_ruin()) and not s.walkable and s.contains(g, margin):
			return true
	return false


func damage_radius(center: Vector2, radius: float, amount: float, kind: StringName) -> void:
	for s in _structures:
		if is_instance_valid(s) and not s.destroyed and s.distance_to(center) <= radius:
			s.damage(amount, center, kind)
	for d in _decor:
		if is_instance_valid(d) and d.at.distance_to(center) <= radius + 0.15:
			d.hit(amount, kind)
	ground_hit.emit(center, radius, amount, kind)


## Anything the lane band [along_min, along_max] x [-half_width, half_width] overlaps is cut down.
func damage_lane(origin: Vector2, dir: Vector2, half_width: float, along_min: float, along_max: float, kind: StringName) -> void:
	var side := dir.orthogonal()
	for s in _structures:
		if not is_instance_valid(s) or s.destroyed:
			continue
		var half := s.footprint.size * 0.5
		var rel := s.center() - origin
		var along := rel.dot(dir)
		var across := rel.dot(side)
		var ext_along := absf(half.x * dir.x) + absf(half.y * dir.y)
		var ext_side := absf(half.x * side.x) + absf(half.y * side.y)
		if along + ext_along >= along_min and along - ext_along <= along_max and absf(across) <= half_width + ext_side:
			s.damage(99999.0, s.center() - dir, kind)
	for d in _decor:
		if not is_instance_valid(d):
			continue
		var rel := d.at - origin
		var along := rel.dot(dir)
		if along >= along_min - 0.15 and along <= along_max + 0.15 and absf(rel.dot(side)) <= half_width + 0.15:
			d.hit(99999.0, kind)
	lane_hit.emit(origin, dir, half_width, along_min, along_max, kind)


func shake_radius(center: Vector2, radius: float, amount: float) -> void:
	for s in _structures:
		if is_instance_valid(s) and not s.destroyed and s.distance_to(center) <= radius:
			s.shake(amount)


func _on_structure_broken(s: Structure) -> void:
	destroy_epoch += 1
	structure_destroyed.emit(s, s.destroy_kind)


func _on_structure_hit(s: Structure, amount: float, kind: StringName) -> void:
	structure_hit.emit(s, amount, kind)


func _on_structure_restored(s: Structure) -> void:
	destroy_epoch += 1
	structure_restored.emit(s)


func _cell(g: Vector2) -> Vector2i:
	return Vector2i(floori(g.x / CELL), floori(g.y / CELL))


func _index(s: Structure) -> void:
	var r := s.footprint.grow(MAX_MARGIN)
	var c0 := _cell(r.position)
	var c1 := _cell(r.end)
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var key := Vector2i(x, y)
			if not _grid.has(key):
				_grid[key] = []
			_grid[key].append(s)
	if s.walkable:
		return
	var f0 := Vector2i(floori(r.position.x / FINE_CELL), floori(r.position.y / FINE_CELL))
	var f1 := Vector2i(floori(r.end.x / FINE_CELL), floori(r.end.y / FINE_CELL))
	for y in range(f0.y, f1.y + 1):
		for x in range(f0.x, f1.x + 1):
			var key := Vector2i(x, y)
			if not _fine.has(key):
				_fine[key] = []
			_fine[key].append(s)


## Strike `s` from the cells _index() put it in (its footprint and walkability are fixed once indexed: reindex() follows any change),
## keeping the others' order and dropping a cell left empty: what _reindex() would build without it.
func _unindex(s: Structure) -> void:
	layout_epoch += 1
	if not is_instance_valid(s):
		return
	var r := s.footprint.grow(MAX_MARGIN)
	var c0 := _cell(r.position)
	var c1 := _cell(r.end)
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			_strike(_grid, Vector2i(x, y), s)
	var f0 := Vector2i(floori(r.position.x / FINE_CELL), floori(r.position.y / FINE_CELL))
	var f1 := Vector2i(floori(r.end.x / FINE_CELL), floori(r.end.y / FINE_CELL))
	for y in range(f0.y, f1.y + 1):
		for x in range(f0.x, f1.x + 1):
			_strike(_fine, Vector2i(x, y), s)


static func _strike(cells: Dictionary, key: Vector2i, s: Structure) -> void:
	var at: Array = cells.get(key, _NONE)
	if at.is_empty():
		return
	at.erase(s)
	if at.is_empty():
		cells.erase(key)

class_name WarMarks
extends Node2D
## The War Field's side marks (Crusade War spec 10.1, CW30-CW32): one node, one `_draw` a frame, below the figures and above the ground.
## Every squad has a ground ring and a pennant in its side's colour (gold for Halcyon, the god's for ours); a figure away from its squad
## (the Champion, a priest, a bearer, the Prophet, the ram, a straggler over WarSquad.STRAGGLE) carries its own ring; a turned or raised
## figure is added with a `side_of` Callable that is read each draw, so a whisper's end gives the gold back. Rings and pennants keep a
## fixed screen size (the world size is the pixel size over the camera's zoom). A god colour that clashes with gold (WarPalette.clashes)
## gets a dark outline under each of its rings and its pennant, and a diamond glyph on its pennant. The sides also differ by shape, not only
## by hue: every Halcyon pennant carries the sun-cross glyph (art director's ruling, any god, any zoom). The buffers are reused: nothing is
## allocated per frame.
##
## Crusade War 2 (spec 6.3, 4.1): a catapult's ground shadow (add_shadow: a dark ellipse that darkens until its stone lands), drawn in this node's one _draw, never a node each.
## The shadows are a ring buffer of SHADOW_CAP; the polygon points are one reused buffer.
##
## Place it at the ORIGIN of the figures' parent (position 0, no rotation or scale): the marks are in the same screen space as the figures'
## own positions (Iso.ground_to_screen), below the figures and above the ground.

const RING_PX_SQUAD := 28.0
const RING_PX_FIGURE := 10.0
## The ring is a ground ellipse: this tall for its width.
const RING_FLAT := 0.5
const RING_LINE_PX := 1.5
const PENNANT_POLE_PX := 14.0
const PENNANT_FLAG_PX := Vector2(7.0, 5.0)
const OUTLINE := Color(0.05, 0.04, 0.06, 0.9)
const SEGMENTS := 24
const SHADOW_CAP := 8
const SHADOW_POINTS := 20
const SHADOW_COL := Color(0.04, 0.03, 0.05)
const SHADOW_RING := Color(0.86, 0.22, 0.18)

## When above 0, the camera's zoom as given (tests, a capture); else read from the canvas transform.
var zoom := 0.0

var _squads: Array[WarSquad] = []
var _figs: Array = []
var _sides: Array[Callable] = []
## The frame's plan, filled by _collect(): ring centres (in screen space, Iso.ground_to_screen of the ground point), their radius in screen px and colour; pennant feet and colour.
var _ring_pos := PackedVector2Array()
var _ring_px := PackedFloat32Array()
var _ring_col := PackedColorArray()
var _pen_pos := PackedVector2Array()
var _pen_col := PackedColorArray()
## Which rings and pennants take the dark outline (our marks under a god colour that clashes with gold), and each pennant's glyph.
var _ring_outline := PackedByteArray()
var _pen_outline := PackedByteArray()
var _pen_glyph := PackedByteArray()
## The marks' own clock (seconds stepped), what add_shadow's `until` is read against (now()).
var _clock := 0.0
var _shadow_at := PackedVector2Array()
var _shadow_r := PackedFloat32Array()
var _shadow_from := PackedFloat32Array()
var _shadow_until := PackedFloat32Array()
var _poly := PackedVector2Array()
## One squad's figures that may carry a ring of their own, while its roster is walked (reused).
var _fig_who: Array[Person] = []
## Who of a squad carries a mark is asked at every LOOK_EVERY-th picture, squad by squad in turn; between two of them its marks go with its lead, and a man's ring with him. By the squad's instance id:
## [its middle off its lead (INF: it has no mark), whether the squad itself has one, the men with a ring of their own].
const LOOK_EVERY := 4
var _found := {}
var _look := 0
var _fig_out := PackedInt32Array()  # (his rank place, -1 for a man of the front, -2 for a ring whatever: whether he straggles is asked once the squad is known to have a mark)

## The pennant glyphs: the sun-cross on Halcyon's, the diamond on ours under a clashing god colour, none otherwise.
enum Glyph { NONE, SUN_CROSS, DIAMOND }


func add_squad(s: WarSquad) -> void:
	if not _squads.has(s):
		_squads.append(s)


## A figure (a Person, the ram, a risen Visitor: anything with a ground_pos) that carries its own ring; `side_of.call() -> int` is read
## each draw (WarMarks.allegiance(p) for a Person).
func add_figure(p: Variant, side_of: Callable) -> void:
	for i in _figs.size():
		if _figs[i] == p:
			_sides[i] = side_of
			return
	_figs.append(p)
	_sides.append(side_of)


## Take a squad or a figure off the layer.
func remove(x: Variant) -> void:
	if x is WarSquad:
		_squads.erase(x)
		_found.erase((x as WarSquad).get_instance_id())
		return
	for i in _figs.size():
		if _figs[i] == x:
			_figs.remove_at(i)
			_sides.remove_at(i)
			return


func clear() -> void:
	_squads.clear()
	_found.clear()
	_figs.clear()
	_sides.clear()
	_shadow_at.clear()
	_shadow_r.clear()
	_shadow_from.clear()
	_shadow_until.clear()
	_wall_dirty = true


## The marks' clock now: add_shadow's `until` is a time on it (now() + the seconds to go).
func now() -> float:
	return _clock


## Advance the clock (the layer's own _process does it; a test calls it).
func step(delta: float) -> void:
	_clock += delta
	_drop_old_shadows()


## A ground shadow of world radius `r` at `at` (a ground point) until `until` on now()'s clock: it darkens from now to then, and goes out at `until`. The oldest is dropped past SHADOW_CAP.
func add_shadow(at: Vector2, r: float, until: float) -> void:
	_wall_dirty = true
	if _shadow_at.size() >= SHADOW_CAP:
		_shadow_at.remove_at(0)
		_shadow_r.remove_at(0)
		_shadow_from.remove_at(0)
		_shadow_until.remove_at(0)
	_shadow_at.append(at)
	_shadow_r.append(r)
	_shadow_from.append(_clock)
	_shadow_until.append(until)


## Keep the shadow at `at` up until at least `until` (a stone whose catapult is frozen has not fallen: its shadow waits with it).
func extend_shadow(at: Vector2, until: float) -> void:
	for i in _shadow_at.size():
		if _shadow_at[i].distance_to(at) < 0.01:
			_shadow_until[i] = maxf(_shadow_until[i], until)


## Take the shadow at `at` off at once (a stone that will not fall: its catapult was wrecked, or the battle ended).
func drop_shadow(at: Vector2) -> void:
	var i := 0
	_wall_dirty = true
	while i < _shadow_at.size():
		if _shadow_at[i].distance_to(at) < 0.01:
			_shadow_at.remove_at(i)
			_shadow_r.remove_at(i)
			_shadow_from.remove_at(i)
			_shadow_until.remove_at(i)
		else:
			i += 1


func shadow_count() -> int:
	return _shadow_at.size()


func shadow_at(i: int) -> Vector2:
	return _shadow_at[i]


func _drop_old_shadows() -> void:
	var i := 0
	while i < _shadow_at.size():
		if _clock >= _shadow_until[i]:
			_wall_dirty = true
			_shadow_at.remove_at(i)
			_shadow_r.remove_at(i)
			_shadow_from.remove_at(i)
			_shadow_until.remove_at(i)
		else:
			i += 1


## The side a Person's mark shows now: an override a director set (turned, raised) first; a whisper's order makes him ours; else his side.
static func allegiance(p: Person) -> int:
	if p.war_side_mark >= 0:
		return p.war_side_mark
	if p.whisper_held():
		return WarSquad.SIDE_OURS
	return p.side


func _zoom() -> float:
	if zoom > 0.0:
		return zoom
	if is_inside_tree():
		return maxf(get_canvas_transform().get_scale().x, 0.05)
	return 1.0


## The world radius of a ring of `px` screen pixels at the current zoom.
func world_radius(px: float) -> float:
	return px / _zoom()


func ring_count() -> int:
	return _ring_pos.size()


func pennant_count() -> int:
	return _pen_pos.size()


## The ring's centre as a ground point.
func ring_at(i: int) -> Vector2:
	return Iso.screen_to_ground(_ring_pos[i])


func ring_px(i: int) -> float:
	return _ring_px[i]


func ring_colour(i: int) -> Color:
	return _ring_col[i]


func pennant_colour(i: int) -> Color:
	return _pen_col[i]


## Work out this frame's rings and pennants into the reused buffers: everybody is asked (`all`), or a quarter of the squads (LOOK_EVERY).
func _collect(all := true) -> void:
	_ring_pos.resize(0)
	_ring_px.resize(0)
	_ring_col.resize(0)
	_pen_pos.resize(0)
	_pen_col.resize(0)
	_ring_outline.resize(0)
	_pen_outline.resize(0)
	_pen_glyph.resize(0)
	var clash := WarPalette.clashes(WarPalette.god_colour())
	_look += 1
	for at_squad in _squads.size():
		var s := _squads[at_squad]
		if s.offstage:
			continue  # (Crusade War 4: a body still beyond the map's edge has no mark)
		var id := s.get_instance_id()
		if not all and (at_squad + _look) % LOOK_EVERY != 0 and _found.has(id) and not _lays_ranks(s):
			_as_found(s, _found[id], clash)
			continue
		var ringed: Array = []
		_found[id] = [Vector2.INF, false, ringed]
		var men := s.roster()
		# A block's member has no ring or pennant of its own: the block's one banner (WarBanners) is its mark (CW2 round 2), and so is a company's; a column of one squad on the road keeps its own (CW4).
		var marked := (not s.in_battalion() or s.solo_block) and not s.in_company()
		var lead := s.lead()
		var none_out := s.none_out()
		var outs := s._out  # (s.out_place(p) and s.role_of(p), without a call for every man)
		var roles := s._role
		var parts := s.has_parts()
		var turns := s._turn_go
		var sum := Vector2.ZERO
		var n := 0
		# One walk of the roster (Crusade War 4 A5: the marks are collected every frame, over every figure): the squad's middle, and the figures that carry a ring of their own, kept
		# aside until the squad's own ring is laid (it comes first, as it always did). Most men have none, so a man is asked first whether he stands near his squad (the Battle Line, Task 14).
		_fig_who.clear()
		_fig_out.resize(0)
		if none_out and not parts:  # (most squads: whoever stands near his squad only counts in its middle, and no man is asked what is so for all of them)
			for p in men:
				if not is_instance_valid(p) or p.state == DummyEnemy.State.DEAD:
					continue
				var at := p.ground_pos
				if not p.parked or s.resting(p):  # (at rest: as below)
					sum += at
					n += 1
				if p.parked or at.distance_to(lead) <= WarSquad.STRAGGLE or turns.has(p.get_instance_id()):
					continue
				_fig_who.append(p)
				_fig_out.append(-1)
		else:
			for p in men:
				if not is_instance_valid(p) or p.state == DummyEnemy.State.DEAD:
					continue
				var at := p.ground_pos
				if p.parked:
					if s.resting(p):  # (Crusade War 4 A6: a front man at rest stands at his slot, drawn by the squad's rest layer: he counts in its middle as he did awake, and has no ring of his own)
						sum += at
						n += 1
					continue
				var out := -1
				if not none_out:
					var row: Variant = outs.get(p.get_instance_id())
					if row != null:
						out = int(row.i)
				if out < 0:  # (a man out of the ranks for a moment does not pull the squad's mark back to him)
					sum += at
					n += 1
				var plain: bool = not parts or roles.get(p, "") == ""
				if plain and out < 0 and at.distance_to(lead) <= WarSquad.STRAGGLE:
					continue  # (in his place: s.straggler(p), with his place read once)
				if plain and not turns.is_empty() and turns.has(p.get_instance_id()):
					continue  # (on his way to his place in a new front: he has not strayed)
				_fig_who.append(p)
				_fig_out.append(out if plain else -2)
		var c := sum / float(n) if n > 0 else (s.shown_centre() if men.is_empty() else Vector2.INF)  # (a column of ranks alone is marked at the middle of those on the map)
		if c == Vector2.INF:
			continue  # (before any straggler is weighed: his place is not read for a squad with no mark, A5 review)
		marked = marked and not WarWallWalk.on_walk(c)  # (Crusade War 4 A4 fix 1: men up on the wall walk have no mark: drawn on the ground it lay on the plaza at the foot of the wall, under nobody)
		_found[id][0] = c - lead
		_found[id][1] = marked
		if marked:
			_mark_squad(s, c, clash)
		var laid := false  # (whether the squad's ranks have been laid on their places for this frame: the first rank_world() does it for all of them)
		for j in _fig_who.size():
			var p := _fig_who[j]
			var o := _fig_out[j]
			if WarWallWalk.on_walk(p.ground_pos):
				continue
			if o >= 0:
				var place := s.ranks.pos[o] if laid and o < s.ranks.pos.size() else s.rank_world(o)
				laid = laid or place != Vector2.INF
				if p.ground_pos.distance_to(place) <= WarSquad.STRAGGLE:
					continue  # (a man out of the ranks straggles from his own place)
			ringed.append(p)
			_mark_man(p, clash)
	for i in _figs.size():
		var f: Variant = _figs[i]
		if not is_instance_valid(f) or not ("ground_pos" in f):
			continue
		if f.has_method("is_alive") and not f.is_alive():
			continue
		var side_of: Callable = _sides[i]
		var side := int(side_of.call()) if side_of.is_valid() else 0
		_ring_pos.append((f as DummyEnemy).foot_px() if f is DummyEnemy else Iso.ground_to_screen(f.ground_pos))
		_ring_px.append(RING_PX_FIGURE)
		_ring_col.append(WarPalette.side_colour(side))
		_ring_outline.append(1 if clash and side == WarSquad.SIDE_OURS else 0)


## Whether the marks lay `s`'s ranks on their places when they ask it (shown_centre(), rank_world()). The battle has its squads' ranks laid by this at every picture and plays otherwise without it:
## such a squad is asked every time.
static func _lays_ranks(s: WarSquad) -> bool:
	return s.ranks != null and (s._members.is_empty() or not s.none_out())


## The marks of a squad that was last asked a moment ago (its row of `_found`).
func _as_found(s: WarSquad, row: Array, clash: bool) -> void:
	var off: Vector2 = row[0]
	if off == Vector2.INF:
		return
	if row[1]:
		_mark_squad(s, s.lead() + off, clash)
	for p: Variant in row[2]:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD and not p.parked:
			_mark_man(p, clash)


func _mark_squad(s: WarSquad, at: Vector2, clash: bool) -> void:
	var col := WarPalette.side_colour(s.side)
	var ours := s.side == WarSquad.SIDE_OURS
	var px := Iso.ground_to_screen(at)
	_ring_pos.append(px)
	_ring_px.append(RING_PX_SQUAD)
	_ring_col.append(col)
	_pen_pos.append(px)
	_pen_col.append(col)
	_pen_outline.append(1 if clash and ours else 0)
	_pen_glyph.append(Glyph.SUN_CROSS if s.side == WarSquad.SIDE_HALCYON else (Glyph.DIAMOND if clash and ours else Glyph.NONE))
	_ring_outline.append(1 if clash and ours else 0)


func _mark_man(p: Person, clash: bool) -> void:
	_ring_pos.append(p.foot_px())
	_ring_px.append(RING_PX_FIGURE)
	var a := allegiance(p)
	_ring_col.append(WarPalette.side_colour(a))
	_ring_outline.append(1 if clash and a == WarSquad.SIDE_OURS else 0)


## The world radius ring `i` is drawn at: its screen pixels over the zoom (what _draw uses).
func draw_radius(i: int) -> float:
	return world_radius(_ring_px[i])


func ring_outlined(i: int) -> bool:
	return _ring_outline[i] != 0


func pennant_glyph(i: int) -> int:
	return _pen_glyph[i]


func pennant_outlined(i: int) -> bool:
	return _pen_outline[i] != 0


var _over: WallOver
var _over_drawn := false
## Whether the shadows changed since the wall count was taken (every add, drop and clear sets it); _wall_count is how many of them lie on the wall.
var _wall_dirty := true
var _wall_count := 0


func _ready() -> void:
	_over = WallOver.new()
	_over.name = "WallOver"
	_over.marks = self
	_over.z_as_relative = false
	_over.z_index = 1
	add_child(_over)


func _process(delta: float) -> void:
	step(delta)
	queue_redraw()


## A ground circle of world radius `r` at `at` as screen points in the reused buffer.
func _ground_circle(at: Vector2, r: float) -> void:
	_poly.resize(SHADOW_POINTS)
	for k in SHADOW_POINTS:
		var a := TAU * float(k) / float(SHADOW_POINTS)
		_poly[k] = Iso.ground_to_screen(at + Vector2(cos(a), sin(a)) * r)


## Whether a ground point stands on or behind the wall's front face: its marks would sit under the wall's sprite, so they are drawn on the wall walk instead.
static func on_wall(at: Vector2) -> bool:
	return at.x >= WarField.WALL.position.x


## A node over the wall's sprite (z_index 1) that draws the shadows lying on the wall at the walk's height (CW3 Task 12: the wall sprite hid them).
class WallOver:
	extends Node2D
	var marks: WarMarks

	func _draw() -> void:
		draw_set_transform(Vector2(0.0, -WarWallWalk.WALK_H))
		marks._draw_shadows(self, true)


## Whether any shadow lies on the wall now.
func _on_wall_any() -> bool:
	if _wall_dirty:  # (a count kept until something is added or dropped: no loop on a frame that changed nothing)
		_wall_dirty = false
		_wall_count = 0
		for at in _shadow_at:
			if on_wall(at):
				_wall_count += 1
	return _wall_count > 0


func _draw_shadows(c: CanvasItem, wall: bool) -> void:
	var z := _zoom()
	for i in _shadow_at.size():
		if on_wall(_shadow_at[i]) != wall:
			continue
		var span := maxf(_shadow_until[i] - _shadow_from[i], 0.001)
		var u := clampf((_clock - _shadow_from[i]) / span, 0.0, 1.0)
		_ground_circle(_shadow_at[i], _shadow_r[i])
		c.draw_colored_polygon(_poly, Color(SHADOW_COL, lerpf(0.2, 0.6, u)))
		_poly.append(_poly[0])
		c.draw_polyline(_poly, Color(SHADOW_RING, lerpf(0.5, 1.0, u)), 1.5 / z)


func _draw() -> void:
	_collect(false)
	var z := _zoom()
	if not _shadow_at.is_empty():
		_draw_shadows(self, false)
	if _over != null:
		var lying := _on_wall_any()
		if lying or _over_drawn:  # (CW3 fix wave: the layer over the wall redraws only while something lies on the wall, and once more to clear)
			_over.queue_redraw()
		_over_drawn = lying
	# Each mark is a shape laid out once in screen pixels, shrunk by the zoom and set down where it belongs: the rings of one size are copies of one mesh, all pennants one draw (the Battle Line, Task 14:
	# a line of its own for every ring was a draw call and a buffer each, half a hundred of them a frame). What lies outside the picture is recorded too: the info panel's pictures (InfoShot) and the
	# descent's dive look at this same record with another camera while the mission is frozen and nothing is drawn anew.
	for k in 2:
		_draw_rings(RING_PX_FIGURE if k == 0 else RING_PX_SQUAD, k, 1.0 / z)
	var at := PackedVector2Array()
	var cols := PackedColorArray()
	for i in _pen_pos.size():
		at.append_array(Transform2D(Vector2(1.0 / z, 0.0), Vector2(0.0, 1.0 / z), _pen_pos[i]) * _pennant_shape(_pen_outline[i] != 0, _pen_glyph[i]))
		cols.append_array(_pennant_colours(_pen_col[i]))
	if not at.is_empty():
		var n := at.size() / PEN_CORNERS
		if _pen_tris.size() < n * PEN_TRIS.size():
			_pen_tris = _enough(_pen_tris, PackedInt32Array(PEN_TRIS), PEN_CORNERS, n)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _pen_tris.slice(0, n * PEN_TRIS.size()), at, cols)


## A ring's band: SEGMENTS - 1 pieces (as draw_arc() cuts a circle of SEGMENTS points, the last on the first), an inner and an outer corner at each joint.
const RING_CORNERS := (SEGMENTS - 1) * 2
## A pennant's corners: four for the pole's dark edge, four for the pole, three for the flag, eight for the glyph; what a pennant has not lies in one point and shows nothing.
const PEN_CORNERS := 19
const PEN_TRIS: Array[int] = [0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7, 8, 9, 10, 11, 12, 13, 11, 13, 14, 15, 16, 17, 15, 17, 18]
## The shapes and the rows of one colour, made once each; and the triangles of as many rings and pennants as were ever drawn at once.
static var _shapes := {}
static var _colours := {}
var _pen_tris := PackedInt32Array()
## The rings of one size (the men's, the squads'), and what stands in them: a 2D transform of eight numbers and the colour of four for each.
var _bands: Array[MultiMesh] = [null, null]
const ROW := 12


## Draws the rings of `px` screen pixels (`k`: which of the bands), a pixel being `s` of the world. An outlined one is two: the dark one comes first.
func _draw_rings(px: float, k: int, s: float) -> void:
	var n := 0
	for i in _ring_px.size():
		if _ring_px[i] == px:
			n += 1 + 2 * _ring_outline[i]
	if n == 0:
		return
	var mm := _bands[k]
	if mm == null:
		mm = MultiMesh.new()
		mm.use_colors = true
		mm.mesh = _ring_mesh(px)
		mm.custom_aabb = AABB(Vector3(-4096.0, -2048.0, -1.0), Vector3(8192.0, 4096.0, 2.0))
		_bands[k] = mm
	if mm.instance_count < n:
		mm.instance_count = nearest_po2(maxi(n, 16))
	var buf := PackedFloat32Array()
	buf.resize(mm.instance_count * ROW)
	var o := 0
	for dark in 2:  # (a dark edge is the same ring a little wider and a little narrower, under the coloured ones)
		for i in _ring_px.size():
			if _ring_px[i] != px or (dark == 0 and _ring_outline[i] == 0):
				continue
			var at := _ring_pos[i]
			var col := OUTLINE if dark == 0 else _ring_col[i]
			for wide: float in ([(px + 1.0) / px, (px - 1.0) / px] if dark == 0 else [1.0]):
				buf[o] = s * wide
				buf[o + 3] = at.x
				buf[o + 5] = s * wide * RING_FLAT
				buf[o + 7] = at.y
				buf[o + 8] = col.r
				buf[o + 9] = col.g
				buf[o + 10] = col.b
				buf[o + 11] = col.a
				o += ROW
	mm.buffer = buf
	mm.visible_instance_count = n
	draw_multimesh(mm, null)


static func _ring_mesh(px: float) -> ArrayMesh:
	var key := [px]
	if not _shapes.has(key):
		var rows := []
		rows.resize(Mesh.ARRAY_MAX)
		rows[Mesh.ARRAY_VERTEX] = _ring_shape(px, RING_LINE_PX)
		rows[Mesh.ARRAY_INDEX] = _ring_band()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rows, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		_shapes[key] = mesh
	return _shapes[key]


## The corners of a ring of `px` screen pixels drawn with a line of `line` pixels, about its centre (inner and outer by turns, the joints mitred as a closed line's are).
static func _ring_shape(px: float, line: float) -> PackedVector2Array:
	var key := Vector2(px, line)
	if not _shapes.has(key):
		var n := SEGMENTS - 1
		var half := line * 0.5 / cos(PI / float(n))
		var out := PackedVector2Array()
		for k in n:
			var way := Vector2.from_angle(TAU * float(k) / float(n))
			out.append(way * (px - half))
			out.append(way * (px + half))
		_shapes[key] = out
	return _shapes[key]


static func _ring_band() -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in SEGMENTS - 1:
		var a := k * 2
		var b := (k + 1) % (SEGMENTS - 1) * 2
		out.append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b]))
	return out


## The corners of a pennant about its foot, in screen pixels: with a dark edge to its pole (`edged`) or not, and its glyph.
static func _pennant_shape(edged: bool, glyph: int) -> PackedVector2Array:
	var key := Vector2i(1 if edged else 0, glyph)
	if not _shapes.has(key):
		var top := -PENNANT_POLE_PX
		var fl := PENNANT_FLAG_PX
		var edge := 1.5 if edged else 0.0
		var out := PackedVector2Array([Vector2(-edge, 0.0), Vector2(edge, 0.0), Vector2(edge, top), Vector2(-edge, top),
			Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.5, top), Vector2(-0.5, top),
			Vector2(0.0, top), Vector2(fl.x, top + fl.y * 0.5), Vector2(0.0, top + fl.y)])
		var m := Vector2(fl.x * 0.3, top + fl.y * 0.5)
		match glyph:
			Glyph.SUN_CROSS:
				# Halcyon's sun-cross: a dark cross on the gold flag, so the sides differ by shape at any god colour.
				var g := fl.y * 0.3
				out.append_array([m + Vector2(-g, -0.5), m + Vector2(g, -0.5), m + Vector2(g, 0.5), m + Vector2(-g, 0.5),
					m + Vector2(-0.5, -g), m + Vector2(0.5, -g), m + Vector2(0.5, g), m + Vector2(-0.5, g)])
			Glyph.DIAMOND:
				var d := fl.y * 0.28
				out.append_array([m + Vector2(0.0, -d), m + Vector2(d, 0.0), m + Vector2(0.0, d), m + Vector2(-d, 0.0), m, m, m, m])
			_:
				out.append_array([m, m, m, m, m, m, m, m])
		_shapes[key] = out
	return _shapes[key]


## A pennant's corners in the colour of its side: the edge and the glyph are dark.
static func _pennant_colours(col: Color) -> PackedColorArray:
	var key := Vector2i(col.to_rgba32(), -1)
	if not _colours.has(key):
		var row := PackedColorArray()
		row.resize(PEN_CORNERS)
		row.fill(OUTLINE)
		for k in range(4, 11):
			row[k] = col
		_colours[key] = row
	return _colours[key]


## `all` made long enough for `n` shapes of `each` corners, cut by `tris`: a draw takes the first of them.
static func _enough(all: PackedInt32Array, tris: PackedInt32Array, each: int, n: int) -> PackedInt32Array:
	for i in range(all.size() / tris.size(), n):
		for k in tris:
			all.append(i * each + k)
	return all

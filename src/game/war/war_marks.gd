class_name WarMarks
extends Node2D
const BPFwar_marks := preload("res://src/core/bench_prof.gd")
const BPX165 := preload("res://src/core/bench_prof.gd")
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
## Who was away from his place at the last walk of a squad that has no mark of its own (its instance id -> an Array of them, freed ones maybe): between two walks they alone are asked (_collect). And the turn of the draw.
var _apart := {}
var _turn := 0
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
		_apart.erase((x as WarSquad).get_instance_id())
		return
	for i in _figs.size():
		if _figs[i] == x:
			_figs.remove_at(i)
			_sides.remove_at(i)
			return


func clear() -> void:
	_squads.clear()
	_apart.clear()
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


## Work out this frame's rings and pennants into the reused buffers. With a `turn` (the draw's count of its frames) every other squad of those without a mark of their own is only asked about the men who were
## away from their places a frame ago: whoever has strayed since has his ring one frame later. With none every man is asked.
func _collect(turn := -1) -> void:
	var t__ := BPFwar_marks.begin()
	_collect__war_marks(turn)
	BPFwar_marks.add(&"f:war_marks._collect", t__)
	BPFwar_marks.count(&"nf:war_marks._collect")


func _collect__war_marks(turn := -1) -> void:
	_ring_pos.resize(0)
	_ring_px.resize(0)
	_ring_col.resize(0)
	_pen_pos.resize(0)
	_pen_col.resize(0)
	_ring_outline.resize(0)
	_pen_outline.resize(0)
	_pen_glyph.resize(0)
	var clash := WarPalette.clashes(WarPalette.god_colour())
	for k in _squads.size():
		var s := _squads[k]
		if s.offstage:
			continue  # (Crusade War 4: a body still beyond the map's edge has no mark)
		var men := s.roster()
		# A block's member has no ring or pennant of its own: the block's one banner (WarBanners) is its mark (CW2 round 2), and so is a company's; a column of one squad on the road keeps its own (CW4).
		var marked := (not s.in_battalion() or s.solo_block) and not s.in_company()
		var lead := s.lead()
		var none_out := s.none_out()
		var roles := s._role  # (s.role_of(p), without a call for every man)
		var sum := Vector2.ZERO
		var n := 0
		# One walk of the roster (Crusade War 4 A5: the marks are collected every frame, over every figure): the squad's middle, and the figures that carry a ring of their own, kept
		# aside until the squad's own ring is laid (it comes first, as it always did). Most men have none, so a man is asked first whether he stands near his squad (the Battle Line, Task 14).
		_fig_who.clear()
		_fig_out.resize(0)
		if not marked and none_out and not men.is_empty():
			_collect_apart(s, men, lead, clash, turn >= 0, (k + turn) % 2 != 0)
			continue
		for p in men:
			if not is_instance_valid(p) or p.state == DummyEnemy.State.DEAD:
				continue
			var at := p.ground_pos
			if p.parked:
				if s.resting(p):  # (Crusade War 4 A6: a front man at rest stands at his slot, drawn by the squad's rest layer: he counts in its middle as he did awake, and has no ring of his own)
					sum += at
					n += 1
				continue
			var out := -1 if none_out else s.out_place(p)
			if out < 0:  # (a man out of the ranks for a moment does not pull the squad's mark back to him)
				sum += at
				n += 1
			var plain: bool = roles.get(p, "") == ""
			if plain and out < 0 and at.distance_to(lead) <= WarSquad.STRAGGLE:
				continue  # (in his place: s.straggler(p), with his place read once)
			_fig_who.append(p)
			_fig_out.append(out if plain else -2)
		var c := sum / float(n) if n > 0 else (s.shown_centre() if men.is_empty() else Vector2.INF)  # (a column of ranks alone is marked at the middle of those on the map)
		if c == Vector2.INF:
			continue  # (before any straggler is weighed: his place is not read for a squad with no mark, A5 review)
		if marked and not WarWallWalk.on_walk(c):  # (Crusade War 4 A4 fix 1: men up on the wall walk have no mark: drawn on the ground it lay on the plaza at the foot of the wall, under nobody)
			var col := WarPalette.side_colour(s.side)
			var ours := s.side == WarSquad.SIDE_OURS
			_ring_pos.append(Iso.ground_to_screen(c))
			_ring_px.append(RING_PX_SQUAD)
			_ring_col.append(col)
			_pen_pos.append(Iso.ground_to_screen(c))
			_pen_col.append(col)
			_pen_outline.append(1 if clash and ours else 0)
			_pen_glyph.append(Glyph.SUN_CROSS if s.side == WarSquad.SIDE_HALCYON else (Glyph.DIAMOND if clash and ours else Glyph.NONE))
			_ring_outline.append(1 if clash and ours else 0)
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
			_ring_pos.append(p.foot_px())
			_ring_px.append(RING_PX_FIGURE)
			var a := allegiance(p)
			_ring_col.append(WarPalette.side_colour(a))
			_ring_outline.append(1 if clash and a == WarSquad.SIDE_OURS else 0)
	_collect_figures(clash)


## The rings of a squad that has no mark of its own and none of its ranks out (most of both hosts): those of its `men` who are away from their places, or have a part of their own. `by_turns` and not `whole`: only
## those who were so at the last whole walk are asked.
func _collect_apart(s: WarSquad, men: Array[Person], lead: Vector2, clash: bool, by_turns: bool, whole: bool) -> void:
	var t__ := BPFwar_marks.begin()
	_collect_apart__war_marks(s, men, lead, clash, by_turns, whole)
	BPFwar_marks.add(&"f:war_marks._collect_apart", t__)
	BPFwar_marks.count(&"nf:war_marks._collect_apart")


func _collect_apart__war_marks(s: WarSquad, men: Array[Person], lead: Vector2, clash: bool, by_turns: bool, whole: bool) -> void:
	var id := s.get_instance_id()
	if by_turns and not whole and _apart.has(id):
		var kept: Array = _apart[id]
		if kept.is_empty():
			return
		men = []
		for v: Variant in kept:
			if is_instance_valid(v):
				men.append(v as Person)
	else:
		whole = true
	var parts := s.has_parts()
	var roles := s._role
	_fig_who.clear()
	for p in men:
		if not is_instance_valid(p) or p.state == DummyEnemy.State.DEAD or p.parked:
			continue
		var at := p.ground_pos
		if at.distance_to(lead) <= WarSquad.STRAGGLE and (not parts or roles.get(p, "") == ""):
			continue
		if WarWallWalk.on_walk(at):
			continue
		var a := allegiance(p)
		_ring_pos.append(p.foot_px())
		_ring_px.append(RING_PX_FIGURE)
		_ring_col.append(WarPalette.side_colour(a))
		_ring_outline.append(1 if clash and a == WarSquad.SIDE_OURS else 0)
		_fig_who.append(p)
	if by_turns and whole:
		_apart[id] = Array(_fig_who, TYPE_NIL, &"", null)


## The rings of the figures that were added by themselves (add_figure).
func _collect_figures(clash: bool) -> void:
	var t__ := BPFwar_marks.begin()
	_collect_figures__war_marks(clash)
	BPFwar_marks.add(&"f:war_marks._collect_figures", t__)
	BPFwar_marks.count(&"nf:war_marks._collect_figures")


func _collect_figures__war_marks(clash: bool) -> void:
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
	var t__ := BPX165.begin()
	_process__raw(delta)
	BPX165.add(&"p:war_marks", t__)


func _process__raw(delta: float) -> void:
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
		var t__ := BPX165.begin()
		_draw__raw()
		BPX165.add(&"d:war_marks/in", t__)
		BPX165.count(&"nd:war_marks/in")


	func _draw__raw() -> void:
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
	var t__ := BPX165.begin()
	_draw__raw()
	BPX165.add(&"d:war_marks", t__)
	BPX165.count(&"nd:war_marks")


func _draw__raw() -> void:
	_turn += 1
	_collect(_turn)
	var z := _zoom()
	BPX165.count(&"nrings", _ring_pos.size())
	BPX165.count(&"npennants", _pen_pos.size())
	if not _shadow_at.is_empty():
		_draw_shadows(self, false)
	if _over != null:
		var lying := _on_wall_any()
		if lying or _over_drawn:  # (CW3 fix wave: the layer over the wall redraws only while something lies on the wall, and once more to clear)
			_over.queue_redraw()
		_over_drawn = lying
	# Each mark is a shape laid out once in screen pixels, shrunk by the zoom and set down where it belongs: all rings are one draw, all pennants another (the Battle Line, Task 14: a line of its own for
	# every ring was a draw call and a buffer each, half a hundred of them a frame). What lies outside the picture is left out.
	var shown := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(RING_PX_SQUAD * 2.0 / z)
	var at := PackedVector2Array()
	var cols := PackedColorArray()
	for i in _ring_pos.size():
		if not shown.has_point(_ring_pos[i]):
			continue
		var xf := Transform2D(Vector2(1.0 / z, 0.0), Vector2(0.0, RING_FLAT / z), _ring_pos[i])
		if _ring_outline[i] != 0:
			at.append_array(xf * _ring_shape(_ring_px[i], RING_LINE_PX + 2.0))
			cols.append_array(_one_colour(OUTLINE, RING_CORNERS))
		at.append_array(xf * _ring_shape(_ring_px[i], RING_LINE_PX))
		cols.append_array(_one_colour(_ring_col[i], RING_CORNERS))
	if not at.is_empty():
		var n := at.size() / RING_CORNERS
		if _ring_tris.size() < n * RING_CORNERS * 3:
			_ring_tris = _enough(_ring_tris, _ring_band(), RING_CORNERS, n)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _ring_tris.slice(0, n * RING_CORNERS * 3), at, cols)
	at = PackedVector2Array()
	cols = PackedColorArray()
	for i in _pen_pos.size():
		if not shown.has_point(_pen_pos[i]):
			continue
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
var _ring_tris := PackedInt32Array()
var _pen_tris := PackedInt32Array()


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


## `n` corners of one colour (made once a colour).
static func _one_colour(col: Color, n: int) -> PackedColorArray:
	var key := Vector2i(col.to_rgba32(), n)
	if not _colours.has(key):
		var row := PackedColorArray()
		row.resize(n)
		row.fill(col)
		_colours[key] = row
	return _colours[key]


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

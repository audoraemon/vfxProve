class_name WarEngineBody
extends Node2D
## A siege engine on the field (battle visuals, round 1): a child of the engine that draws it in upright slices, each in the draw order at its own place on the ground, so a man beside a long engine stands
## in front of it or behind it all along it. With it: its shadow, the men who are only drawn (helpers), the arrows that stick in it, and its end. When the engine is wrecked the body leaves it and stays on
## the field: it burns, falls in on itself and lies there as a wreck for the rest of the battle; where the ground goes from under it, it goes too.
## Looks only: it reads the engine and tells it nothing, and its chance is its own.

const SLICE := 12
const SHADE_Z := WarFieldArt.FLAT_Z + 3
const SHADE := 0.40
const SHADE_NIGHT := 0.30
const ARROWS := 14
const SHAFT := Color("a58a62")
## The men on the tower's top.
const LOOKOUT := "crossbowman"
## The wreck: it stands burning this long, falls in over FALL seconds, burns lower until OUT and smoulders until COLD.
const STANDS := 5.0
const FALL := 1.3
const OUT := 34.0
const COLD := 80.0
## How strongly its flames light the ground by night, and how far (ground units) and how strongly what stands near.
const GLOW := 0.42
const LAMP_R := 4.2
const LAMP := 0.85
const GOES_DOWN := 1.4
const FPS := 15.0
## How often (s) the men at work are counted for those who are only drawn.
const COUNT_EVERY := 0.07
## The engines on the field and their wrecks by their instance ids, for the squads whose men are drawn in one batch (WarRankLayer._set_asides); and the part of the screen where a man's feet are when the
## picture and he may meet.
static var standing := {}
var cover := Rect2()
const MAN_HIGH := 18.0
const MAN_WIDE := 7.0
## The group of what outlives its engine on the field (CrusadeDirector.teardown() frees it).
const LEFT := &"war_engine_left"
const OVER := preload("res://src/game/war/war_engine_over.gdshader")

var kind := ""
var side := "se"
var pose := {"wheel": 0, "part": 0, "wreck": -1}
var over := Color(1, 1, 1, 0)
var sway := 0.0
var shift := Vector2.ZERO
## The arrows that stand in it: [place among the engine's `arrows`, which way the feathers point (px), the column whose slice draws it: the nearest of those it lies over].
var arrows: Array = []
var helpers: Array[WarEngineHand] = []
## Seconds since it was wrecked (-1: it is whole), and since the ground went from under it (-1: it holds).
var burnt := -1.0
var gone := -1.0
## Callable(ground point) -> bool: whether the ground there has fallen away.
var over_hole := Callable()
var lights: LightField

var _eng: DummyEnemy
var _ground := Vector2.ZERO
var _slices: Array[Slice] = []
var _shade: Shade
var _fire: Fire
var _glow: Glow
## The light it gives to what stands near, by night (LightField; 0: none), and how strong that is.
var _lamp := 0
var _lamp_hot := 0.0
var _top: Top
var _bridge: Bridge
var _ready_stones: Ready
var _flying: Flying
var _t := 0.0
## How many men stand on its top.
var lookouts := 0
var _behind: Behind
var _mat: ShaderMaterial
var _seen := []
var _acc := 0.0
var _look := 0.0
var _to := Vector2.ZERO
var _spin := 0.0
var _roped := []
var _left := 0.0
var _right := 0.0
var _high := 0.0
var _back := 0.0
var _fore := 0.0
## The crew as they last were (instance ids): when helpers go, as many fall as men of the crew died; the others only leave.
var _crew := PackedInt64Array()
var _crew_in := 0.0
var _count_in := 0.0
## What is the same as long as it shows this side: where its near side stands on the ground (column by column), and the helpers' places (whole px).
var _line: Array = []
var _places := PackedVector2Array()
var _tops := 0


## One upright slice of the engine.
class Slice extends Node2D:
	var body: WarEngineBody
	var x0 := 0.0
	var x1 := 0.0

	func _draw() -> void:
		body.paint(self, x0, x1, -position)


class Shade extends Node2D:
	var body: WarEngineBody

	func _draw() -> void:
		var e := WarEngineArt.engine(body.kind, body.side)
		var f: Array = e.frames.shadow[1 if int(body.pose.wreck) >= 3 else 0]
		draw_texture_rect_region(e.tex, Rect2(f[4], f[5], f[2], f[3]), Rect2(f[0], f[1], f[2], f[3]), Color(1, 1, 1, SHADE_NIGHT if TownLook.active == Town.Look.NIGHT else SHADE), false, false)


## The rope from the crew's hands, behind the engine.
class Behind extends Node2D:
	var body: WarEngineBody

	func _draw() -> void:
		var rope: WarRope = body._eng.get("rope") if is_instance_valid(body._eng) else null
		var at := body.rope_at()
		if rope != null and at != Vector2.INF and not rope.ends().is_empty():
			draw_set_transform(-position)
			rope.draw(self, at)


## The men on the tower's top, and the near side of its breastwork over their legs.
class Top extends Node2D:
	var body: WarEngineBody

	func _draw() -> void:
		var e := WarEngineArt.engine(body.kind, body.side)
		var at := body.lean(-position)
		for i in body.lookouts:
			var p := WarEngineArt.crew_px(body.kind, body.side, &"top", i)
			draw_set_transform_matrix(at)
			var info := PeopleArt.info(PeopleArt.look_name(LOOKOUT, i * 3 + 1))
			var row := int(PeopleArt.Facing.SW if body.side == "sw" else PeopleArt.Facing.SE)
			var c: Vector2 = info[3]
			var frame := int(body._t * 4.0 + 1.7 * float(i)) % maxi(int(info[4][row]), 1)
			draw_texture_rect_region(info[6], PeopleArt.dst(info, p.round()), Rect2((info[0] as Vector2) + Vector2(float(frame) * c.x, float(info[9][row]) * c.y), c), Color.WHITE, false, false)
		draw_set_transform_matrix(at)
		WarEngineArt._piece(self, e.tex, e.frames.fore[0], -4096.0, 4096.0)


## The tower's bridge once more, over the wall it lies on (the tower itself stands behind the wall).
class Bridge extends Node2D:
	var body: WarEngineBody

	func _draw() -> void:
		var e := WarEngineArt.engine(body.kind, body.side)
		draw_set_transform_matrix(body.lean(Vector2.ZERO))
		WarEngineArt._piece(self, e.tex, e.frames.part[int(body.pose.part)], -4096.0, 4096.0)


## The stones laid ready beside the catapult.
class Ready extends Node2D:
	var body: WarEngineBody

	func _draw() -> void:
		var e := WarEngineArt.engine(body.kind, body.side)
		var f: Array = e.frames.stones[0]
		draw_texture_rect_region(e.tex, Rect2(f[4], f[5], f[2], f[3]), Rect2(f[0], f[1], f[2], f[3]), Color.WHITE, false, false)


## The stone on its way from the loader's hands into the cup.
class Flying extends Node2D:
	var body: WarEngineBody
	var at := Vector2.INF

	func _draw() -> void:
		var s := WarEngineArt.stone(body.side)
		if at != Vector2.INF:
			var r: Rect2 = s.rect
			draw_texture_rect_region(s.tex, Rect2((at - (s.pivot as Vector2)).round() - position, r.size), r, Color.WHITE, false, false)


## The flames and the smoke of the wreck.
class Fire extends Node2D:
	var body: WarEngineBody

	func _draw() -> void:
		body.paint_fire(self)


## The light of its flames on the ground round it, by night.
class Glow extends Node2D:
	var body: WarEngineBody

	func _draw() -> void:
		var e := WarEngineArt.flames()
		if e.is_empty():
			return
		var f: Array = e.frames.glow[0]
		var hot := WarEngineBody.blaze(body.burnt) * (0.86 + 0.09 * sin(body.burnt * 11.0) + 0.05 * sin(body.burnt * 17.3))
		draw_texture_rect_region(e.tex, Rect2(f[4], f[5], f[2], f[3]), Rect2(f[0], f[1], f[2], f[3]), Color(1.0, 0.46, 0.16, GLOW * hot), false, false)


func setup(engine: DummyEnemy, engine_kind: String) -> WarEngineBody:
	_eng = engine
	kind = engine_kind
	name = "EngineBody"
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mat = ShaderMaterial.new()
	_mat.shader = OVER
	_shade = Shade.new()
	_shade.body = self
	_shade.z_as_relative = false
	_shade.z_index = SHADE_Z
	add_child(_shade)
	_behind = Behind.new()
	_behind.body = self
	add_child(_behind)
	if kind == "tower":
		_top = Top.new()
		_top.body = self
		add_child(_top)
		_bridge = Bridge.new()
		_bridge.body = self
		_bridge.z_as_relative = false
		_bridge.z_index = WarTower.DOCKED_Z
		_bridge.hide()
		add_child(_bridge)
	elif kind == "catapult":
		_ready_stones = Ready.new()
		_ready_stones.body = self
		_ready_stones.hide()
		add_child(_ready_stones)
		_flying = Flying.new()
		_flying.body = self
		add_child(_flying)
	_cut()
	standing[get_instance_id()] = self
	return self


## Cuts the engine into its slices for the side it shows.
func _cut() -> void:
	for s in _slices:
		s.queue_free()
	_slices.clear()
	var e := WarEngineArt.engine(kind, side)
	var ground: Array = e.ground
	_line = ground
	_places = PackedVector2Array()
	for k in WarEngineArt.crew_count(kind, side, &"help"):
		_places.append(WarEngineArt.crew_px(kind, side, &"help", k).round())
	_tops = WarEngineArt.crew_count(kind, side, &"top")
	var x := float(ground[0][0]) - 1.0
	var end := float(ground[-1][0]) + 3.0
	for f: Array in e.frames.wreck:
		x = minf(x, float(f[4]))
		end = maxf(end, float(f[4]) + float(f[2]))
	while x < end:
		var s := Slice.new()
		s.body = self
		s.x0 = x
		s.x1 = x + SLICE
		s.position = Vector2(0.0, ground_y(x + SLICE * 0.5))
		_slices.append(s)
		add_child(s)
		x += SLICE
	_left = _slices[0].x0
	_right = _slices[-1].x1
	_high = INF
	for key: String in ["base", "part", "wreck"]:
		for f: Array in e.frames[key]:
			_high = minf(_high, float(f[5]))
	_back = INF
	_fore = -INF
	for q in _slices:
		_back = minf(_back, q.position.y)
		_fore = maxf(_fore, q.position.y)
	for a: Array in arrows:
		a[2] = _nearest_column(a[0], a[1])
	_shade.queue_redraw()
	_behind.position.y = minf(ground_y(-4096.0), ground_y(4096.0)) - 12.0
	if _top != null:
		_top.position.y = _fore + 0.5
	if _ready_stones != null:
		_ready_stones.position = WarEngineArt.point(kind, side, "heap").round()
		_ready_stones.queue_redraw()
		_flying.position.y = _fore + 0.6


## How it leans and shakes, its foot at `origin`.
func lean(origin: Vector2) -> Transform2D:
	return Transform2D(Vector2(1.0, 0.0), Vector2(-tan(deg_to_rad(sway)), 1.0), origin + shift)


## How far below its foot the engine's near side stands on the ground at column `x` (px): what a slice is sorted by.
func ground_y(x: float) -> float:
	return roundf(float(_line[clampi(int((x - float(_line[0][0])) * 0.5), 0, _line.size() - 1)][1]))


## The same on the screen, for a man whose feet are at column `x` of it: he stands behind the engine if they are higher.
func line_y(x: float) -> float:
	var at := foot()
	return at.y + ground_y(x - at.x)


## A place in the draw order behind the whole engine, and one before it.
func behind_y() -> float:
	return foot().y + _back - 1.0


func before_y() -> float:
	return foot().y + _fore + 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		standing.erase(get_instance_id())
		if _lamp > 0 and lights != null:
			lights.remove(_lamp)


## Its foot on the field: an engine's body hangs from the engine, a wreck's from the field itself.
func foot() -> Vector2:
	var up := get_parent() as DummyEnemy
	return position + up.position if up != null else position


## What of the screen it covers (world px: left, top, right, lower edge; a little less than its picture, whose edge is ragged), and how high the ground is under it at either side: [Vector4, Vector2].
func extent() -> Array:
	var at := foot()
	return [Vector4(at.x + _left + 6.0, at.y + _high + 8.0, at.x + _right - 6.0, at.y + _fore), Vector2(at.y + ground_y(_left + 6.0), at.y + ground_y(_right - 6.0))]


## Draws the columns `x0` to `x1` on `ci`, the engine's foot at `origin` in its coordinates.
func paint(ci: CanvasItem, x0: float, x1: float, origin: Vector2) -> void:
	var e := WarEngineArt.engine(kind, side)
	var at := lean(origin)
	WarEngineArt.draw(ci, e, pose, at, x0, x1)
	if burnt >= 0.0:
		return
	ci.draw_set_transform_matrix(at)
	for a: Array in arrows:
		var p: Array = e.arrows[a[0]]
		if a[2] >= x0 and a[2] < x1:
			_arrow(ci, Vector2(p[0], p[1]), a[1])
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _arrow(ci: CanvasItem, p: Vector2, tail: Vector2) -> void:
	var end := p + tail
	var n := int(maxf(absf(tail.x), absf(tail.y)))
	var side_px := Vector2(0.0, 1.0) if absf(tail.x) >= absf(tail.y) else Vector2(1.0, 0.0)
	var way := PackedVector2Array()
	for i in n + 1:
		way.append(p.lerp(end, float(i) / float(maxi(n, 1))).round())
	for q in way:  # (dark on both sides, or it is lost on the planks)
		ci.draw_rect(Rect2(q - side_px, Vector2.ONE + side_px * 2.0), Color(0.07, 0.05, 0.08, 0.8))
	for i in way.size():
		if i > n - 2:  # (a pale vane on each side of the shaft)
			ci.draw_rect(Rect2(way[i] - side_px, Vector2.ONE), WarArrows.FLETCH)
			ci.draw_rect(Rect2(way[i] + side_px, Vector2.ONE), WarArrows.FLETCH_DARK)
		ci.draw_rect(Rect2(way[i], Vector2.ONE), SHAFT)
	ci.draw_rect(Rect2(p.round(), Vector2.ONE), WarArrows.WOOD)


## An arrow or a bolt that flew from `from` (a ground point) came down on it.
func stick(from: Vector2) -> void:
	if burnt >= 0.0 or arrows.size() >= (ARROWS if kind != "catapult" else ARROWS / 2):
		return
	var back := Iso.ground_to_screen(from - _ground).normalized()
	var k := float((arrows.size() * 5) % 7) / 7.0
	back = back.rotated(0.9 * (k - 0.5))  # (no two came down alike)
	var tail := (back * (6.4 + 1.8 * k) + Vector2(0.0, -2.8 - 2.2 * k)).round()
	if absf(tail.x) < 5.0:  # (one shot along the viewer's line would be a dot, and an upright one is lost among the planks)
		tail.x = 5.0 if tail.x > 0.0 or (tail.x == 0.0 and arrows.size() % 2 == 0) else -5.0
	var place := arrows.size()
	if kind == "tower":  # (the wall it leans on hides its foot, and it is there that it is shot at: the upper ones first)
		var list: Array = range(ARROWS)
		var at: Array = WarEngineArt.engine(kind, side).arrows
		list.sort_custom(func(a: int, b: int) -> bool: return float(at[a][1]) < float(at[b][1]))
		place = list[place]
	arrows.append([place, tail, _nearest_column(place, tail)])
	_redraw()


## Of the columns an arrow lies over, the one whose slice is drawn last: it draws the whole arrow, or the next slice would lie over its feathers.
func _nearest_column(place: int, tail: Vector2) -> float:
	var x := float(WarEngineArt.engine(kind, side).arrows[place][0])
	var best := x
	for i in int(absf(tail.x)) + 2:
		var c := clampf(minf(x, x + tail.x) + float(i), _left, _right - 1.0)
		if ground_y(c) > ground_y(best) or (ground_y(c) == ground_y(best) and c > best):
			best = c
	return best


## Whether the ground point `at` lies on the engine or within `near` ground units of it.
func covers(at: Vector2, near := 0.0) -> bool:
	if burnt >= 0.0 or gone >= 0.0:
		return false
	var hull := PackedVector2Array()
	for q: Array in WarEngineArt.engine(kind, side).outline:
		hull.append(Iso.screen_to_ground(Vector2(q[0], q[1])))
	var p := at - _ground
	if Geometry2D.is_point_in_polygon(p, hull):
		return true
	for i in hull.size():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, hull[i], hull[(i + 1) % hull.size()])) <= near:
			return true
	return false


func rope_at() -> Vector2:
	return _eng.call("rope_anchor") if is_instance_valid(_eng) and _eng.has_method("rope_anchor") else Vector2.INF


func _redraw() -> void:
	for s in _slices:
		s.queue_redraw()


func _process(delta: float) -> void:
	if burnt < 0.0 and gone < 0.0:
		follow(delta)
		return
	_burn(delta)
	_cover(gone < 0.0)


func _cover(meets: bool) -> void:
	cover = Rect2(foot() + Vector2(_left - MAN_WIDE, _high), Vector2(_right - _left + 2.0 * MAN_WIDE, _fore + MAN_HIGH - _high)) if meets else Rect2()


## Takes the engine's pose now, and draws again what it changed.
func follow(delta := 0.0) -> void:
	if not is_instance_valid(_eng):
		return
	_ground = _eng.ground_pos
	var now: Dictionary = _eng.call("engine_look")
	if String(now.side) != side:
		side = now.side
		_seen = []
		_cut()
	var seen := [now.wheel, now.part, now.shift, snappedf(now.sway, 0.05), now.over]
	if seen != _seen:
		_seen = seen
		pose = {"wheel": now.wheel, "part": now.part, "wreck": -1}
		shift = now.shift
		sway = seen[3]
		tint(now.over)
		_redraw()
		if _top != null:
			_top.queue_redraw()
			_bridge.queue_redraw()
	_t += delta
	var up := _eng.z_index > 0  # (it has docked: it stands behind the wall, and its bridge lies over it)
	z_as_relative = not up
	if _bridge != null:
		_bridge.visible = up
	if _ready_stones != null:
		_ready_stones.visible = bool(_eng.call("is_emplaced"))
		var at: Vector2 = _eng.call("lifted_stone")
		if at != _flying.at:
			_flying.at = at
			_flying.queue_redraw()
	_cover(not up)
	var rope: Variant = _eng.get("rope")
	var roped := [(rope as WarRope).signature(), rope_at()] if rope != null else []
	if roped != _roped:
		_roped = roped
		_behind.queue_redraw()
	_men(delta)


func tint(c: Color) -> void:
	if c == over:
		return
	over = c
	_mat.set_shader_parameter("over", c)
	for s in _slices:
		s.material = _mat if c.a > 0.01 else null
	for n: Node2D in [_top, _bridge]:
		if n != null:
			n.material = _mat if c.a > 0.01 else null


# --- the men who are only drawn ------------------------------------------------------------------------------------------------------

## The helpers stand for the crew: as many of their places are filled as the crew's own.
func _men(delta: float) -> void:
	_count_in -= delta
	if delta <= 0.0 or _count_in <= 0.0:
		_count_in = COUNT_EVERY
		_count(delta)
	if _top != null and int(_t * 4.0) != int((_t - delta) * 4.0):
		_top.queue_redraw()
	if helpers.is_empty():
		return
	var rolling: bool = _eng.call("engine_rolls")
	var left := side == "sw"
	for i in helpers.size():
		helpers[i].stand(_places[i % _places.size()], left, rolling, delta)


func _count(delta: float) -> void:
	var places := _places.size()
	var hands := float(_eng.call("engine_hands"))
	var want := roundi(float(places) * clampf(hands, 0.0, 1.0))
	if helpers.size() > want:
		var dead := 0
		for id: int in _crew:
			var p := instance_from_id(id) as Person
			dead += 1 if p == null or not p.is_alive() else 0
		var falls := ceili(float(dead * places) / float(maxi(_crew.size(), 1)))
		while helpers.size() > want:
			var h: WarEngineHand = helpers.pop_back()
			if falls > 0:
				h.fall(get_parent().get_parent(), _eng.lights)
			else:
				h.run_off(get_parent().get_parent(), side == "sw", _eng.lights)
			falls -= 1
		_crew_in = 0.0
	_crew_in -= maxf(delta, COUNT_EVERY)
	if _crew_in <= 0.0:
		_crew_in = 0.25
		_crew.clear()
		for p: Variant in _eng.get("crew"):
			if is_instance_valid(p) and p.is_alive():
				_crew.append(p.get_instance_id())
	while helpers.size() < want:
		var h := WarEngineHand.new().setup(helpers.size())
		helpers.append(h)
		add_child(h)
	if _top != null:
		var tops := roundi(float(_tops) * clampf(hands * 1.5, 0.0, 1.0))
		if tops != lookouts:
			lookouts = tops
			_top.queue_redraw()


# --- its end -------------------------------------------------------------------------------------------------------------------------

## The engine is wrecked: the body leaves it and stays on the field.
func wreck() -> void:
	if burnt >= 0.0 or gone >= 0.0:
		return
	burnt = 0.0
	_leave()
	pose = {"wheel": 0, "part": 0, "wreck": 0}
	shift = Vector2.ZERO
	sway = 0.0
	tint(Color(1, 1, 1, 0))
	_strip()
	_fire = Fire.new()
	_fire.body = self
	_fire.z_index = 2
	add_child(_fire)
	if TownLook.active == Town.Look.NIGHT:
		_glow = Glow.new()
		_glow.body = self
		_glow.z_as_relative = false
		_glow.z_index = SHADE_Z
		_glow.material = CanvasItemMaterial.new()
		(_glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		add_child(_glow)
	_light()
	_redraw()
	_shade.queue_redraw()


## What belongs to a working engine is put away.
func _strip() -> void:
	lookouts = 0
	for n: Node2D in [_behind, _top, _bridge, _flying]:
		if n != null:
			n.hide()


func _leave() -> void:
	var world := _eng.get_parent() if is_instance_valid(_eng) else null
	if world == null or get_parent() != _eng:
		return
	_ground = _eng.ground_pos
	z_as_relative = true
	lights = _eng.lights
	add_to_group(LEFT)
	for h in helpers:
		h.run_off(world, side == "sw", lights)
	for i in lookouts:  # (who stood on the top comes down with it)
		var h := WarEngineHand.new().setup(i)
		add_child(h)
		h.position = WarEngineArt.crew_px(kind, side, &"top", i).round()
		h.plunge(world, ground_y(h.position.x) + 5.0 + 4.0 * float(i) - h.position.y, lights)
	helpers.clear()
	_eng.remove_child(self)
	position = Iso.ground_to_screen(_ground).round()
	world.add_child(self)
	_light()


## The ground went from under it, toward `hole` (a ground point): it goes down, whole or wrecked.
func sink(hole: Vector2) -> void:
	if gone >= 0.0:
		return
	_leave()
	gone = 0.0
	_to = Iso.ground_to_screen(hole - _ground).limit_length(40.0) if hole != Vector2.INF else Vector2.ZERO
	_spin = 0.9 if _to.x >= 0.0 else -0.9
	for s in _slices:
		s.hide()
	_shade.hide()
	_strip()
	if _fire != null:
		_fire.hide()
	if _glow != null:
		_glow.hide()
	if lights != null:
		_lamp_now(0.0)
	queue_redraw()


func _draw() -> void:
	if gone < 0.0:
		return
	var k := clampf(gone / GOES_DOWN, 0.0, 1.0)
	var at := _to * minf(k * k * 1.3, 1.0) + Vector2(0.0, 14.0 * k * k)
	WarEngineArt.draw(self, WarEngineArt.engine(kind, side), pose, Transform2D(_spin * 0.3 * k * k, Vector2.ONE * maxf(1.0 - 0.95 * pow(k, 2.2), 0.01), 0.0, at.round()))


## Which frame of the wreck shows `t` seconds after its end.
static func wreck_frame(t: float) -> int:
	return clampi(ceili((t - STANDS) / FALL * 5.0), 0, 5)


## How strongly it burns then, 0 to 1.
static func blaze(t: float) -> float:
	if t < 0.8:
		return 0.35 + 0.65 * t / 0.8
	return 1.0 if t < STANDS + FALL else clampf(1.0 - (t - STANDS - FALL) / (OUT - STANDS - FALL), 0.0, 1.0) * 0.75


func _burn(delta: float) -> void:
	if gone >= 0.0:
		gone += delta
		queue_redraw()
		if gone >= GOES_DOWN:
			queue_free()
		return
	burnt += delta
	_acc += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		if over_hole.is_valid() and bool(over_hole.call(_ground)):
			sink(_ground)
			return
		_light()
	var f := wreck_frame(burnt)
	if f != int(pose.wreck):
		pose = {"wheel": 0, "part": 0, "wreck": f}
		_redraw()
		_shade.queue_redraw()
	if _fire != null and _acc >= 1.0 / FPS:
		_acc = 0.0
		if burnt < COLD:
			if not Person.view.has_area() or Person.view.has_point(position):
				_fire.queue_redraw()
				if _glow != null:
					_glow.queue_redraw()
		else:
			_fire.queue_free()
			_fire = null
			if _glow != null:
				_glow.queue_free()
				_glow = null


## The light where it lies.
func _light() -> void:
	if lights != null:
		_lamp_now(snappedf(blaze(burnt), 0.25) if _glow != null and gone < 0.0 else 0.0)
		modulate = DummyEnemy.lit(lights.sample(_ground), lights.ambient, lights.tint)
	if _fire != null:  # (flames give light: the night does not darken them)
		_fire.modulate = Color(1.0 / maxf(modulate.r, 0.05), 1.0 / maxf(modulate.g, 0.05), 1.0 / maxf(modulate.b, 0.05))
	if _glow != null:
		_glow.modulate = _fire.modulate


func _lamp_now(hot: float) -> void:
	if hot == _lamp_hot:
		return
	_lamp_hot = hot
	if _lamp > 0:
		lights.remove(_lamp)
	_lamp = lights.add_static(_ground, LAMP_R, Color(1.0, 0.52, 0.2), LAMP * hot, 0.25, true) if hot > 0.0 else 0


## The flames where the table puts them, sinking with the heap, and the smoke over them.
func paint_fire(ci: CanvasItem) -> void:
	var fires: Array = WarEngineArt.engine(kind, side).fires
	var hot := blaze(burnt)
	var low := float(pose.wreck) / 5.0
	var night: bool = TownLook.active == Town.Look.NIGHT
	var root := Vector2.ZERO
	for f: Array in fires:
		root += Vector2(f[0], f[1]) / float(fires.size())
	for i in 3:  # (three columns that run into one)
		WarFire.smoke(ci, Vector2(root.x + float(i - 1) * 7.0, lerpf(root.y, -8.0, low) - 6.0 + float(i % 2) * 5.0), 17 + i * 31, burnt * (1.0 + 0.13 * float(i)) + 20.0, night,
			clampf(minf(burnt / 1.5, (COLD - burnt) / 20.0), 0.0, 1.0) * (0.40 + 0.40 * hot))
	var e := WarEngineArt.flames()
	if e.is_empty():
		return
	for i in fires.size():
		var p := Vector2(fires[i][0], lerpf(float(fires[i][1]), float(fires[i][1]) * 0.22 - 3.0, low))
		var big := hot * (1.0 - 0.3 * low) - 0.07 * float(i % 3)
		for j in 3:  # (a large flame, and a small one on each side of its foot: they burn down one by one)
			var least := 0.55 if j == 0 else 0.12 + 0.16 * float(j)
			if big > least:
				_flame(ci, e, "big" if j == 0 and i % 2 == 0 else "big2" if j == 0 else "small" if j == 1 else "small2", p + Vector2([0.0, -8.0, 7.0][j], [0.0, 2.0, 3.0][j]), i * 5 + j * 3)
			elif j == 0 and big > 0.08:
				_flame(ci, e, "small", p, i * 5)


func _flame(ci: CanvasItem, e: Dictionary, which: String, p: Vector2, seed_: int) -> void:
	var list: Array = e.frames[which]
	var f: Array = list[(int(burnt * 12.0) + seed_ * 3) % list.size()]
	var turned := seed_ % 2 == 1
	var at := p.round() + Vector2(-float(f[4]) - float(f[2]) if turned else float(f[4]), f[5])
	ci.draw_texture_rect_region(e.tex, Rect2(at, Vector2(f[2], f[3])), Rect2(f[0], f[1], -float(f[2]) if turned else float(f[2]), f[3]), Color.WHITE, false, false)

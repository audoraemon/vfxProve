class_name AllRoadsLeadHereFx
extends FxTimeline
## All Roads Lead Here (Passage, Tier IV): the click lays a district of RADIUS about it, and for SPAN seconds every road
## in that district ends at the click. The MAX_PEOPLE living people nearest the click within RADIUS at the cast --
## citizens and soldiers alike, nearest first, the nearer of two at the same distance the earlier spawned -- are caught.
## They keep their own minds: they still mean to go home, to their errand, to the gate, to their post, away from a danger.
## But every route any of them plans leads to the click (Person.bend_roads()). They arrive, find they are not where they
## meant to be, plan again, and the new route brings them back. Nobody is compelled: no mark over the head, no mind
## changed; the roads lie. A danger still frightens them, and when they run from it they run here. The calm, milling
## about their street, mill about the click instead, within GATHER_R of it. Those waiting at a gate are let out of its
## crowd: their way out leads here. One inside a building is left alone until it comes out; if it is one of the caught,
## its roads are bent the moment it plans one. When the span ends everything runs true again and each plans its own
## way anew; one who dies is let go at once. Quiet: no danger and no fright from the cast itself (its alarm is the
## book's). Use it to gather a district under a great strike, to draw the responders into a trap, to mix the guard
## with the townsfolk. To the player the district's streets show thin gold lines that grow over T_BEND and all bend in
## to the click, a soft gold glow lies on the ground there, and a faint gold thread trails from each caught person
## toward it while it lasts; all of it fades at the end.
## Its level (PowerBook) widens the district (RADIUS), bends more people (MAX_PEOPLE) and holds longer (SPAN). Level 5's
## twist, The Last Mile: for the last LAST_MILE seconds of the span the end of every road opens -- The Far Gate's door of
## stars stands at the spot (TheFarGateFx, cast with extras: here, people only, a reach of GATHER_R) and every caught
## person the roads have brought within GATHER_R of it walks in, drawn as the door draws, and is gone for the night (kind
## gone, counted dead, no body). Whoever comes within GATHER_R while it stands is drawn too. When it shuts, with the span,
## those still on their way have come too late: they stand where they are, dazed DAZE.

const RADIUS := 10.0
const MAX_PEOPLE := 80
const SPAN := 25.0
const T_BEND := 0.8
const GATHER_R := 1.5
## The Last Mile (level 5): the door stands for the last LAST_MILE seconds of the span, taking LAST_OPEN to open; whoever
## of the caught it has not taken when it shuts stands dazed DAZE.
const LAST_MILE := 3.0
const LAST_OPEN := 0.5
const DAZE := 1.0
const FAR_GATE := "res://src/fx/control/the_far_gate.gd"

## The roads drawn: one from each of ROADS points round the district's edge, along the streets to the click.
const ROADS := 18
## Half the width a road is worn to at the district's edge and at the spot, and how near two of them run on as one.
const WORN := Vector2(0.30, 0.42)
const JOINS := 0.4
## Seconds it takes to fade away at the end.
const FADE := 1.0
const SH_ROAD := preload("res://shaders/worn_road.gdshader")
## The light deep in the ruts, on the walls; and the grains that leave a caught person's feet for the spot.
const WARM := Color(0.46, 0.33, 0.14)
const GRAIN := [Color("e8c27a"), Color("b98a48"), Color("8a6a3a")]

## Everyone caught at the cast who is still caught (the dead are let go).
var caught: Array[Person] = []
## Where every road leads: the click, on open ground.
var spot := Vector2.ZERO
var _ended := false
var _glow: QuadFx
var _worn: Roads
var _hub: QuadFx
## Its numbers at the cast's level (PowerBook.stat()).
var lv_radius := RADIUS
var lv_max_people := MAX_PEOPLE
var lv_span := SPAN
## The Last Mile: whether it opens, the door when it stands, and those it took.
var last_mile := false
var gate: TheFarGateFx
var taken: Array[Person] = []


## Who a cast at `at` catches: the living within RADIUS, nearest first (the earlier spawned first at the same distance),
## MAX_PEOPLE at most (`radius` and `most` at a level's numbers). Those inside a building count: their roads bend when
## they come out.
static func caught_by(field: EnemyField, at: Vector2, radius := RADIUS, most := MAX_PEOPLE) -> Array[Person]:
	var out: Array[Person] = []
	for e in field.in_radius(at, radius):
		var p := e as Person
		if p != null:
			out.append(p)
	out.sort_custom(func(a: Person, b: Person) -> bool:
		var da := a.ground_pos.distance_squared_to(at)
		var db := b.ground_pos.distance_squared_to(at)
		if da != db:
			return da < db
		return a.stagger_key() < b.stagger_key())
	return out.slice(0, most)


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "allroads", "RADIUS", RADIUS))
	lv_max_people = int(PowerBook.stat(extra, "allroads", "MAX_PEOPLE", MAX_PEOPLE))
	lv_span = float(PowerBook.stat(extra, "allroads", "SPAN", SPAN))
	last_mile = PowerBook.twist_at(extra, "allroads")
	duration = lv_span + 0.1
	busy = T_BEND
	var grid := _grid()
	spot = origin
	if grid != null and not grid.walkable(spot):
		var w := grid.nearest_walkable(spot, 8)
		if w != Vector2.INF:
			spot = w
	for p in caught_by(ctx.field, origin, lv_radius, lv_max_people):
		if p.bend_roads(spot, lv_span, GATHER_R):
			caught.append(p)
	if last_mile:
		at(maxf(lv_span - LAST_MILE, 0.0), _open_last_mile)
	at(lv_span, _release)
	if not last_mile:
		at(lv_span, func() -> void: ctx.play(&"ar_end", spot))
	ctx.play(&"q_allroads", origin, 0.0)
	if not DominionParts.staged(self):
		return
	PassageParts.flare(self, spot, GATHER_R * 2.4, WARM, 0.6, T_BEND + 0.4)
	PassageParts.dust_ring(self, spot, GATHER_R, 31, 22, Vector2(-70, -25), Vector2(3, 6))
	_glow = PassageParts.light(self, spot, GATHER_R * 1.8, WARM)
	_hub = FxParts.quad(self, SH_ROAD, Vector2.ONE * GATHER_R * 2.6, ctx.ground)
	_hub.position = spot
	_hub.z_index = 2
	_hub.set_param("hub", GATHER_R)
	_worn = Roads.new()
	_worn.setup(SH_ROAD, Vector2.ONE)
	_worn.lines = _roads(grid)
	_worn.spot = spot
	_worn.z_index = 3
	track(_worn, ctx.ground)
	for q: QuadFx in [_hub, _worn]:
		q.set_param("night", 1.0 if PassageParts.by_night() else 0.0)
	var drawn := Drawn.new()
	drawn.fx = self
	drawn.z_index = 4
	track(drawn, ctx.overhead)


## The Last Mile: the end of every road opens. The Far Gate's door stands at the spot until the span is over, drawing
## the caught within GATHER_R of it (and whoever of them comes so near while it stands).
func _open_last_mile() -> void:
	if _ended:
		return
	gate = FxTimeline.cast(load(FAR_GATE), ctx, spot, {"here": true, "open": LAST_OPEN,
		"span": maxf(lv_span - t - LAST_OPEN, 0.0), "only": caught, "draw_r": GATHER_R, "keep_drawing": true,
		"people_only": true}) as TheFarGateFx


## The span is over (or the effect cut short): the door of The Last Mile shuts (its drawn let go, dazed), every caught
## person's roads run true again, and under The Last Mile those still on their way stand where they are, dazed.
func _release() -> void:
	if _ended:
		return
	_ended = true
	var let_go: Array[Person] = []
	if gate != null and is_instance_valid(gate):
		taken.append_array(gate.gone_people)
		if gate.opened:
			gate._shut()
		else:
			gate.end_now()
		let_go = gate.released
	for p in caught:
		if not is_instance_valid(p):
			continue
		p.unbend_roads()
		# The door dazed those it drew itself; the rest stand where they are.
		if last_mile and p.is_alive() and not p.inside and not let_go.has(p):
			p.stun(DAZE)
			p.hesitate(DAZE)
	caught.clear()


func _finish() -> void:
	_release()
	super()


func _fx_process(_delta: float) -> void:
	# One who dies is let go at once.
	for i in range(caught.size() - 1, -1, -1):
		var p := caught[i]
		if not is_instance_valid(p) or not p.is_alive():
			if is_instance_valid(p):
				p.unbend_roads()
			caught.remove_at(i)
	if is_instance_valid(_glow):
		_glow.set_param("intensity", 0.45 * fade() * (0.85 + 0.15 * sin(t * 2.6)))
	for q: QuadFx in [_hub, _worn]:
		if is_instance_valid(q):
			q.set_param("grown", grown())
			q.set_param("fade", fade())


## How much of the drawing shows: the roads grow in over T_BEND, everything fades over the last FADE.
func fade() -> float:
	return curve([[0.0, 0.0], [T_BEND * 0.5, 1.0], [lv_span - FADE, 1.0], [lv_span, 0.0]])


## How far the roads have grown in from the district's edge (0..1).
func grown() -> float:
	return clampf(t / T_BEND, 0.0, 1.0)


## The town's walk grid, by way of anyone in it.
func _grid() -> WalkGrid:
	for e in ctx.field.alive():
		var p := e as Person
		if p != null and p.grid != null:
			return p.grid
	return null


## The roads drawn: from ROADS points round the district's edge along the walk grid to the spot, each smoothed, running
## from the edge in.
func _roads(grid: WalkGrid) -> Array:
	var out: Array = []
	if grid == null:
		return out
	for k in ROADS:
		var a := TAU * (float(k) + 0.5) / float(ROADS)
		var from := grid.nearest_walkable(spot + Vector2(cos(a), sin(a)) * lv_radius * 0.92, 8)
		if from == Vector2.INF:
			continue
		var way := grid.path(from, spot)
		if way.size() < 3:
			continue
		way.insert(0, from)
		way.append(spot)
		out.append(_smooth(way))
	return out


## Corners of the grid's steps rounded off (two passes of neighbour averaging, the ends kept).
static func _smooth(way: PackedVector2Array) -> PackedVector2Array:
	var w := way
	for _pass in 2:
		var s := PackedVector2Array(w)
		for i in range(1, w.size() - 1):
			s[i] = (w[i - 1] + w[i] * 2.0 + w[i + 1]) * 0.25
		w = s
	return w


## The worn streets: strips along every road from the district's edge to the spot, all in one draw. Where one comes on another it joins it and ends, as
## tracks do, so nothing is drawn twice. The look is worn_road.gdshader's.
class Roads extends QuadFx:
	## PackedVector2Array per road, from the district's edge to the spot.
	var lines: Array = []
	var spot := Vector2.ZERO

	func _draw() -> void:
		var taken := {}
		var at := PackedVector2Array()
		var say := PackedColorArray()
		var uv := PackedVector2Array()
		var tri := PackedInt32Array()
		for k in lines.size():
			var way: PackedVector2Array = lines[k]
			var total := 0.0
			for i in range(1, way.size()):
				total += way[i - 1].distance_to(way[i])
			var mine := {}
			var run := 0.0
			var before := -1
			for i in way.size():
				var p := way[i]
				if i > 0:
					run += way[i - 1].distance_to(p)
				var cell := Vector2i((p / JOINS).floor())
				var ends := taken.has(cell)
				mine[cell] = true
				var dir := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
				var left := total - run
				var wide := lerpf(WORN.y, WORN.x, clampf(left / 5.0, 0.0, 1.0)) * clampf(0.35 + run * 0.8, 0.0, 1.0)
				var c := Color(clampf(run / maxf(total, 0.01), 0.0, 0.999), wide, float(k) / 64.0)
				for side: float in [-1.0, 1.0]:
					at.append(p + dir.orthogonal() * wide * side)
					uv.append(Vector2(left, side))
					say.append(c)
				var n := at.size() - 2
				if before >= 0:
					tri.append_array([before, before + 1, n, before + 1, n + 1, n])
				before = n
				if ends:
					break
			taken.merge(mine)
		if not tri.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tri, at, say, uv)


## Grains that leave the feet of everyone caught for the spot: who goes there, and which way.
class Drawn extends Node2D:
	const GRAINS := 5
	const FAR := 34.0
	var fx: AllRoadsLeadHereFx

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var a := fx.fade()
		if a <= 0.0:
			return
		var to := Iso.ground_to_screen(fx.spot)
		for p in fx.caught:
			if not is_instance_valid(p) or p.inside or not p.is_alive():
				continue
			var from := p.foot_px() + Vector2(0, -1)
			var n := from.distance_to(to)
			if n < 6.0:
				continue
			var dir := (to - from) / n
			for s in GRAINS:
				var k := fposmod(fx.t * 0.9 + float(s) / GRAINS + from.x * 0.013, 1.0)
				var at := from + dir * minf(n, FAR) * k + Vector2(0, -3.0 * sin(k * PI) - float(s % 2))
				draw_rect(Rect2(at.round(), Vector2(2, 1) if s % 2 == 0 else Vector2.ONE), Color(GRAIN[mini(int(k * 3.0), 2)], a * (1.0 if k < 0.7 else 0.55)))

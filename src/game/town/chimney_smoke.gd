class_name ChimneySmoke
extends Node2D
## Smoke curling up from every standing cottage's chimney, all drawn by this one node in stepped 8 Hz frames:
## a few pale puffs per chimney rise, drift and fade on a loop, each chimney out of step with the rest. A house
## that falls stops smoking. It dims with the ambient light like everything else.

const BenchProf := preload("res://src/core/bench_prof.gd")
const STEP := 0.125
## Seconds a puff takes to rise and vanish, how high it goes (px) and how far it drifts.
const CYCLE := 2.8
const RISE := 18.0
const DRIFT := 5.0
const PUFFS := 4

var lights: LightField
## The town's DAY and NIGHT looks (set by Town.build): taller, fuller plumes with thin wisps between the puffs (TALL_*).
## Off (CURRENT): the plume is drawn exactly as before.
var tall := false
## The DAY look (set by Town.build): the sun washes a faint plume out against bright roofs and paving, so by day each puff is
## bigger (DAY_SIZE), near opaque by the chimney (DAY_ALPHA) and shaded: a darker edge (DAY_SHADE) under and right of it, away
## from the upper-left sun, so it reads on any ground and a few tell from a full house at a glance. NIGHT and CURRENT as before.
var day := false
const DAY_ALPHA := 1.0
const DAY_SIZE := 1.4
const DAY_SHADE := 0.62
const TALL_CYCLE := 4.2
const TALL_RISE := 34.0
const TALL_DRIFT := 11.0
const TALL_PUFFS := 7
## House Life (DAY and NIGHT): each house's smoke level from HouseLife, Structure -> int: 0 no smoke, 1 thin, 2 normal, 3 thick.
## A house with no entry (every house in CURRENT, where the map stays empty) smokes as today.
var levels := {}
## The looks' plume by level (puffs_for()): thin is THIN_PUFFS small, faint puffs that stop low; normal NORMAL_PUFFS that rise
## most of the way; thick (and no level) the full tall plume.
const THIN_PUFFS := 2
const NORMAL_PUFFS := 4
## Level 1 and 2 against the thick plume: [rise, size, alpha] multipliers.
const THIN := Vector3(0.55, 0.7, 0.7)
const NORMAL := Vector3(0.8, 0.85, 0.9)
## The living air (TownAir.on(), set by Town.build): each plume one still quad, its smoke drawn by chimney_plume.gdshader; drawn anew
## only when a house's smoke changes. PLUME_OF: a level's strength and height (px).
var plumes := false
const PLUME_OF := {0: Vector2(0.0, 30.0), 1: Vector2(0.55, 34.0), 2: Vector2(0.8, 48.0), 3: Vector2(1.0, 62.0)}
## Seconds for a hearth's smoke to swell or thin all the way.
const SWELL := 4.0
var _shown: Array[Vector2] = []
var _houses: Array[Structure] = []
var _time := 0.0
var _next := 0.0


func setup(houses: Array[Structure]) -> ChimneySmoke:
	_houses = houses.duplicate()
	return self


## Standing houses that have a chimney.
func wisp_count() -> int:
	var n := 0
	for h in _houses:
		if _smokes(h):
			n += 1
	return n


func _smokes(h: Structure) -> bool:
	return is_instance_valid(h) and not h.destroyed and not h.taken and h._collapse < 0.0 and tip_of(h) != Vector2.INF


## A house's smoke level (levels): 0-3, or -1 for none set (today's plume).
func level_of(h: Structure) -> int:
	return int(levels.get(h, -1))


## How many puffs a plume of `level` draws (level_of()): 0 none, 1 THIN_PUFFS, 2 NORMAL_PUFFS, 3 the tall plume's; -1 (none set)
## today's plume, tall in the looks.
static func puffs_for(level: int, tall_look: bool) -> int:
	match level:
		0:
			return 0
		1:
			return THIN_PUFFS
		2:
			return NORMAL_PUFFS
		3:
			return TALL_PUFFS
	return TALL_PUFFS if tall_look else PUFFS


## Where a house's smoke leaves its chimney (px from its front corner; INF for none): its sprite's chimney when it is
## drawn from a sprite (whose own smoke, if drawn in, means none here), else the procedural art's.
static func tip_of(h: Structure) -> Vector2:
	if h.sprite.is_empty():
		# Drawn procedurally, only a house has a chimney (a ChatGPT armoury or monastery without its sprite has none).
		return HouseArt.chimney_top(h) if h.kind == Structure.Kind.HOUSE else Vector2.INF
	var c: Vector2 = h.sprite.chimney
	if c == Vector2.INF:
		return c
	var at: Vector2 = h.sprite.anchor
	return Vector2((c.x - at.x) * (-1.0 if h.sprite.mirror else 1.0), c.y - at.y)


func _process(delta: float) -> void:
	_time += delta
	if _time >= _next:
		_next = _time + STEP
		if plumes:
			_step_plumes()
		else:
			queue_redraw()


## Turns the smoke into still plumes (plumes), for the DAY and NIGHT looks.
func as_plumes(night: bool) -> void:
	plumes = true
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/game/town/chimney_plume.gdshader")
	m.set_shader_parameter("night", 1.0 if night else 0.0)
	material = m
	_shown.clear()
	for h in _houses:
		_shown.append(_want(h))


## The strength and height a house's plume goes toward.
func _want(h: Structure) -> Vector2:
	if not _smokes(h):
		return Vector2.ZERO
	var level := level_of(h)
	return PLUME_OF[3 if level < 0 else clampi(level, 0, 3)]


func _step_plumes() -> void:
	var changed := false
	for i in _houses.size():
		var to := _want(_houses[i])
		if _shown[i] == to:
			continue
		changed = true
		# A house that fell has no chimney left; a hearth swells or dies down slowly.
		_shown[i] = to if to == Vector2.ZERO else Vector2(move_toward(_shown[i].x, to.x, STEP / SWELL), move_toward(_shown[i].y, to.y, 32.0 * STEP / SWELL))
	if changed:
		queue_redraw()
	var amb := maxf(lights.ambient, 0.3) if lights else 1.0
	if material is ShaderMaterial and not is_equal_approx(amb, float(get_meta(&"amb", -1.0))):
		set_meta(&"amb", amb)
		(material as ShaderMaterial).set_shader_parameter("ambient", amb)


func _draw_plumes() -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in _houses.size():
		var v := _shown[i]
		if v.x <= 0.0 or not is_instance_valid(_houses[i]) or _houses[i].destroyed:
			continue
		var tip := (_houses[i].position + tip_of(_houses[i]) - position).round()
		var n := pts.size()
		for c: Vector2 in [Vector2(-16, 0), Vector2(52, 0), Vector2(52, v.y), Vector2(-16, v.y)]:
			pts.append(tip + Vector2(c.x, -c.y))
			uvs.append(c)
			cols.append(Color(float(i * 37 % 100) / 100.0, v.x, v.y / 80.0))
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


func _draw() -> void:
	var t0 := BenchProf.begin()
	_draw_all()
	BenchProf.add(&"smoke_draw", t0)


func _draw_all() -> void:
	if plumes:
		_draw_plumes()
		return
	if tall:
		_draw_tall()
		return
	var amb := maxf(lights.ambient, 0.3) if lights else 1.0
	for i in _houses.size():
		var h := _houses[i]
		if not _smokes(h):
			continue
		var tip := h.position + tip_of(h) - position
		var phase := float(i * 37 % 100) / 100.0 * CYCLE
		for k in PUFFS:
			var t := fposmod(_time + phase + k * CYCLE / PUFFS, CYCLE) / CYCLE
			var size := roundf(lerpf(2.0, 5.0, t))
			var p := (tip + Vector2(sin(t * 5.0 + i) * 1.5 + t * DRIFT, -t * RISE)).round()
			var grey := lerpf(0.85, 0.7, t) * amb
			draw_rect(Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), Color(grey, grey, grey, 0.45 * (1.0 - t)))


## The looks' plume: more puffs rising higher and drifting further on a slower loop, each trailing a thin wisp (a 1 px
## line of fading pixels back toward the one below it).
## House Life's levels (level_of()): 0 draws nothing, 1 and 2 fewer, smaller, fainter puffs that stop lower (THIN, NORMAL), 3 and
## no level the full plume.
func _draw_tall() -> void:
	var amb := maxf(lights.ambient, 0.3) if lights else 1.0
	for i in _houses.size():
		var h := _houses[i]
		if not _smokes(h):
			continue
		var level := level_of(h)
		var puffs := puffs_for(level, true)
		if puffs <= 0:
			continue
		var m := THIN if level == 1 else (NORMAL if level == 2 else Vector3.ONE)
		var tip := h.position + tip_of(h) - position
		var phase := float(i * 37 % 100) / 100.0 * TALL_CYCLE
		for k in puffs:
			var t := fposmod(_time + phase + k * TALL_CYCLE / puffs, TALL_CYCLE) / TALL_CYCLE
			var size := roundf(lerpf(2.0, 6.0, t) * m.y * (DAY_SIZE if day else 1.0))
			var p := (tip + Vector2(sin(t * 4.0 + i) * 2.0 + t * t * TALL_DRIFT, -t * TALL_RISE * m.x)).round()
			var grey := lerpf(0.97, 0.8, t) * amb
			var a := (DAY_ALPHA if day else 0.72) * (1.0 - t * t) * m.z
			var box := Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size))
			if day and size >= 3.0:
				var sh := grey * DAY_SHADE
				draw_rect(Rect2(box.position + Vector2(1, 1), box.size), Color(sh, sh, sh, a))
			draw_rect(box, Color(grey, grey, grey, a))
			# The wisp: a thin trail of single pixels down toward where this puff came from.
			var t0 := maxf(t - 0.06, 0.0)
			var q := (tip + Vector2(sin(t0 * 4.0 + i) * 2.0 + t0 * t0 * TALL_DRIFT, -t0 * TALL_RISE * m.x)).round()
			var steps := int(maxf(absf(q.y - p.y), 1.0))
			for j in range(1, steps, 2):
				var w := p.lerp(q, float(j) / steps).round()
				draw_rect(Rect2(w, Vector2.ONE), Color(grey, grey, grey, a * 0.6))

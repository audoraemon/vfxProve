class_name Aftermath
extends Node2D
## The aftermath (docs/superpowers/specs/2026-12-31-drama.md): after the last blow a night in a town ends on a quiet view of what is left. The camera
## draws back over the place that suffered most, thin smoke stands over the ruins, crows circle and settle, and the people left alive there stop, kneel by
## a body or look about them; the light is TownMood's. How grim it is follows what was done. The night's result has been taken before (Mission), so
## nothing here counts; its dice are its own.

const SECONDS := 6.0
## The clock's share while it lasts.
const PACE := 0.75
## How far round the place (ground units) ruins, bodies and people count.
const AROUND := 9.0
## The camera: seconds to glide there, and the zoom it draws back from and to.
const GLIDE := 2.2
const FROM_ZOOM := 1.15
const TO_ZOOM := 0.92
## Of the town's stability, how much gone is all the grimness there is.
const GRIM_AT := 0.5
## No crows and no kneeling below this.
const HARDLY := 0.12
const CROWS := 20
## So much fallen and dead (worst_place()'s count) round the place is as grim as a town half lost.
const RUIN_AT := 14.0
const SMOKES := 18
const MOURNERS := 48
const BODY_REACH := 2.2
## Seconds one takes to kneel down, or to raise a hand to the head.
const SETTLE := 0.9
## A crow flying to the right, its wings up, level and down, and one sitting: `#` is its black, `o` the light on its back.
const BEATS := [
	["#.........#", ".##.....##.", "..##o.o##..", "...######..", "....###...."],
	["...........", "...........", "oo##...##oo", ".#########.", "....####..."],
	["...........", "...........", "...o###....", ".#########.", "##..###..##", "#.........#"],
	["...........", "...........", "oo##...##oo", ".#########.", "....####..."],
]
const SITS := ["....##..", "...o###.", "..o###..", ".o###...", "##.#...."]
const BLACK := Color(0.09, 0.08, 0.11)
const BACK := Color(0.30, 0.29, 0.38)

var mission: Mission
var place := Vector2.INF
var grim := 0.0
var time := 0.0
var skipped := false
var smokes: Smokes
var crows: Array[Dictionary] = []
var mourners: Array[Dictionary] = []
var _from := Vector2.ZERO
var _zoom := 1.0
var _to_zoom := TO_ZOOM
var _rng := RandomNumberGenerator.new()


## The thin smoke over the ruins: still quads, the smoke drawn by the chimneys' shader.
class Smokes extends Node2D:
	var tips: Array[Vector2] = []

	func setup(at: Array[Vector2], night: bool) -> Smokes:
		tips = at
		var m := ShaderMaterial.new()
		m.shader = preload("res://src/game/town/chimney_plume.gdshader")
		m.set_shader_parameter("night", 1.0 if night else 0.0)
		m.set_shader_parameter("ambient", 0.62)
		material = m
		modulate.a = 0.0
		return self

	func _draw() -> void:
		for i in tips.size():
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			var cols := PackedColorArray()
			var high := 74.0 + float(i * 29 % 31)
			for c: Vector2 in [Vector2(-16, 0), Vector2(56, 0), Vector2(56, high), Vector2(-16, high)]:
				pts.append(tips[i].round() + Vector2(c.x, -c.y))
				uvs.append(c)
				cols.append(Color(float(i * 37 % 100) / 100.0, 1.35, high / 80.0))
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), pts, cols, uvs)


## How grim the town looks, 0-1: what its stability has lost.
static func how_grim(stability: float) -> float:
	return clampf((1.0 - stability) / GRIM_AT, 0.0, 1.0)


## How much has fallen and died round `at`: each ruin counts by its size, each body one, less the farther off.
static func fallen_round(at: Vector2, ruins: Array[Rect2], bodies: Array[Vector2]) -> float:
	var sum := 0.0
	for r in ruins:
		sum += clampf(r.get_area() * 0.4, 0.5, 5.0) * maxf(1.0 - at.distance_to(r.get_center()) / AROUND, 0.0)
	for b in bodies:
		sum += maxf(1.0 - at.distance_to(b) / AROUND, 0.0)
	return sum


## The ground point round which most has fallen and died, Vector2.INF when nothing has: each ruin counts by its size, each body one, and those near
## `blow` (the last blow) more.
static func worst_place(ruins: Array[Rect2], bodies: Array[Vector2], blow := Vector2.INF) -> Vector2:
	var spots: Array[Vector2] = bodies.duplicate()
	for r in ruins:
		spots.append(r.get_center())
	var best := Vector2.INF
	var most := 0.0
	for here in spots:
		var sum := fallen_round(here, ruins, bodies)
		if blow != Vector2.INF:
			sum *= 1.0 + 0.6 * maxf(1.0 - here.distance_to(blow) / (AROUND * 2.0), 0.0)
		if sum > most:
			most = sum
			best = here
	return best


func setup(m: Mission, stability: float, blow: Vector2) -> Aftermath:
	name = "Aftermath"
	z_index = 1
	mission = m
	grim = how_grim(stability)
	_rng.seed = 20261231
	var bf := m.battlefield()
	var ruins: Array[Rect2] = []
	for s: Structure in bf.ctx.env.structures():
		if is_instance_valid(s) and s.destroyed and s.kind != Structure.Kind.TREE:
			ruins.append(s.footprint)
	var bodies: Array[Vector2] = []
	var living: Array[Person] = []
	for p: Variant in m.crowd().citizens + m.crowd().soldiers:
		if not is_instance_valid(p) or p.inside:
			continue
		if p.is_alive():
			living.append(p)
		elif p.is_inside_tree():
			bodies.append(p.ground_pos)
	place = worst_place(ruins, bodies, blow)
	if place != Vector2.INF:
		grim = maxf(grim, 0.9 * clampf(fallen_round(place, ruins, bodies) / RUIN_AT, 0.0, 1.0))
	_from = bf.camera.position
	_zoom = bf.camera.logical_zoom()
	_to_zoom = maxf(minf(TO_ZOOM, _zoom), Mission.zoom_min()) if place == Vector2.INF else clampf(TO_ZOOM, Mission.zoom_min(), Mission.ZOOM_MAX)
	if place == Vector2.INF:
		return self
	var tips: Array[Vector2] = []
	ruins.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.get_center().distance_squared_to(place) < b.get_center().distance_squared_to(place))
	for r in ruins:
		if tips.size() < SMOKES and r.get_center().distance_to(place) < AROUND * 1.6 and r.get_area() > 0.8:
			for k in 2 if r.get_area() > 2.0 else 1:
				tips.append(Iso.ground_to_screen(r.get_center() + Vector2(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.35, 0.35)) * r.size))
	_lights_out(bf)
	smokes = Smokes.new().setup(tips, m.town().look == Town.Look.NIGHT)
	if grim >= HARDLY:
		_flock(tips)
		_gather(living, bodies)
	return self


## The Lantern's search is over with the night: its beam would lie across the view.
static func _lights_out(under: Node) -> void:
	for n in under.get_children():
		if n is SearchlightFx:
			(n as SearchlightFx).end_now()
		else:
			_lights_out(n)


## The crows: they come in from the upper left, circle over the place, and some settle on the ruins.
func _flock(perches: Array[Vector2]) -> void:
	var over := Iso.ground_to_screen(place)
	for i in roundi(lerpf(5.0, CROWS, grim)):
		crows.append({"mid": over + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-105, -50)), "wide": _rng.randf_range(26.0, 78.0),
			"turn": _rng.randf_range(0.0, TAU), "speed": _rng.randf_range(0.7, 1.25) * (1.0 if _rng.randf() < 0.75 else -1.0), "beat": _rng.randf_range(9.0, 13.0),
			"late": _rng.randf_range(0.0, 1.6), "perch": perches[i % perches.size()] + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-9, 1)) if i % 3 == 0 and not perches.is_empty() else Vector2.INF})


## The living near the place: by a body they kneel, the others hold their heads, look up or stand. Each stops a little after the one before.
func _gather(living: Array[Person], bodies: Array[Vector2]) -> void:
	living.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_squared_to(place) < b.ground_pos.distance_squared_to(place))
	for p in living:
		if mourners.size() >= MOURNERS or p.ground_pos.distance_to(place) > AROUND * 1.3:
			break
		if p.is_down() or p.is_frozen():
			continue
		var near := Vector2.INF
		for b in bodies:
			if b.distance_to(p.ground_pos) < BODY_REACH and (near == Vector2.INF or b.distance_to(p.ground_pos) < near.distance_to(p.ground_pos)):
				near = b
		var roll := _rng.randf()
		var move := &"pray" if near != Vector2.INF else (&"cower" if roll < 0.2 else (&"lookup" if roll < 0.5 else &"idle"))
		if p.soldier and move == &"cower":
			move = &"idle"
		mourners.append({"who": p, "move": PeopleArt.ANIMS.find(move), "from": _rng.randf_range(0.2, 1.3), "at": Vector2.INF, "toward": near if near != Vector2.INF else place})


func over() -> bool:
	return skipped or time >= SECONDS


func skip() -> void:
	skipped = true


## `real`: seconds on the wall.
func step(real: float) -> void:
	time += real
	var k := smoothstep(0.0, 1.0, minf(time / GLIDE, 1.0))
	var cam := mission.battlefield().camera
	var zoom := lerpf(_zoom, FROM_ZOOM if place != Vector2.INF else _zoom, k)
	cam.zoom_to(lerpf(zoom, _to_zoom, smoothstep(0.0, 1.0, time / (SECONDS + 1.5))))
	if place != Vector2.INF:
		cam.position = mission.keep_view(_from.lerp(Iso.ground_to_screen(place) + Vector2(0.0, -14.0), k)).round()
	if is_instance_valid(smokes):
		smokes.modulate.a = smoothstep(0.0, 1.5, time)
	for m in mourners:
		var p: Variant = m.who
		if time < float(m.from) or not is_instance_valid(p) or not p.is_alive() or p.inside:
			continue
		if m.at == Vector2.INF:
			m.at = p.seen_ground()
			p.fall_silent()
		p.keep_at(m.at, facing((m.toward as Vector2) - (m.at as Vector2)))
		p.show_crew(m.move, 1.0, clampf((time - float(m.from)) / SETTLE, 0.0, 0.999) if m.move > 0 else -1.0)
	queue_redraw()


## The way one looks who turns to `d` (ground units).
static func facing(d: Vector2) -> int:
	var s := Iso.ground_to_screen(d)
	return (PeopleArt.Facing.SE if s.x >= 0.0 else PeopleArt.Facing.SW) if s.y >= 0.0 else (PeopleArt.Facing.NE if s.x >= 0.0 else PeopleArt.Facing.NW)


func _draw() -> void:
	for c in crows:
		var t := time - float(c.late)
		if t <= 0.0:
			continue
		var round_at: float = c.turn + t * float(c.speed)
		var at: Vector2 = c.mid + Vector2(cos(round_at) * float(c.wide), sin(round_at) * float(c.wide) * 0.42)
		at = (c.mid + Vector2(-330.0, -190.0)).lerp(at, smoothstep(0.0, 1.0, minf(t / 1.5, 1.0)))
		var high := 1.0
		var shape: Array = BEATS[1] if fmod(t * 0.45 + float(c.turn), 1.0) < 0.4 else BEATS[int(t * float(c.beat) + float(c.turn)) % BEATS.size()]  # it glides now and then
		if c.perch != Vector2.INF:
			var down := smoothstep(1.6, 3.0, t)
			at = at.lerp(c.perch, down)
			high = 1.0 - down
			if down >= 1.0:
				shape = SITS
		var left := sin(round_at) * float(c.speed) > 0.0
		if shape != SITS:  # its shadow on the ground, away from the light
			var ground := (at + Vector2(26.0, 74.0) * high).round()
			draw_rect(Rect2(ground + Vector2(-3, 0), Vector2(7, 1)), Color(0.05, 0.05, 0.12, 0.30))
			draw_rect(Rect2(ground + Vector2(-2, 1), Vector2(4, 1)), Color(0.05, 0.05, 0.12, 0.30))
		_crow(at.round(), shape, left)


func _crow(at: Vector2, shape: Array, left: bool) -> void:
	var wide: int = (shape[0] as String).length()
	for y in shape.size():
		var row: String = shape[y]
		for x in wide:
			var mark := row[wide - 1 - x if left else x]
			if mark != ".":
				draw_rect(Rect2(at + Vector2(x - floori(wide * 0.5), y - shape.size() + 1), Vector2.ONE), BLACK if mark == "#" else BACK)

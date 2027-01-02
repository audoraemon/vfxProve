class_name WarAftermath
extends Aftermath
## The field afterwards (docs/superpowers/specs/2027-01-02-war-drama.md): when the war's ending has been seen, the picture goes black for a moment and opens an hour later. The armies are gone; the fallen,
## the dropped standards, the ravens and the smoke are left, and a few of the town's people go from one to the next, look, and kneel. The camera stands where most have fallen and draws back. The night's
## result has been taken before (Mission), so nothing here counts. Off with the great moments.

const FIELD_SECONDS := 9.0
## Seconds into black and out of it.
const DARKENS := 0.8
const LIGHTENS := 1.0
const NEAR := 1.3
const WIDE := 0.9
## How the searchers are; how far one comes from, how fast he goes (ground units a second), and how far apart those are to whom they go.
const SEARCHERS := ["farmwife", "elder_a", "maiden", "resident_a", "clergy", "farmer", "youth", "caregiver_a"]
const KNEELS_ALREADY := 3
const COMES_FROM := Vector2(2.6, 4.4)
const GOES := 0.85
const APART := 2.4
const SMOULDERS := 3
## From the body's middle to the one who kneels by it.
const BESIDE := Vector2(0.62, 0.34)
const WALK := 1
const PRAY := 9
## A lantern's light on the ground at night, px.
const LANTERN := 150.0

var searchers: Array[Dictionary] = []
var opened := false
var _won := false
var _d: WeakRef
var _lights: Node2D
var _pools: TownPools
var _night := false


func setup_field(m: Mission, d: CrusadeDirector, won: bool) -> WarAftermath:
	name = "Aftermath"
	z_index = 2
	mission = m
	_won = won
	_d = weakref(d)
	_night = m.town().look == Town.Look.NIGHT
	grim = 1.0
	_rng.seed = 20270102
	var bodies := lying(d)
	var none: Array[Rect2] = []
	place = worst_place(none, bodies)
	if place == Vector2.INF:
		place = d.line_front()
	_from = m.battlefield().camera.position
	_zoom = m.battlefield().camera.logical_zoom()
	_send_out(bodies)
	var perches: Array[Vector2] = []
	for b in bodies:
		if b.distance_to(place) < AROUND and not searchers.any(func(s: Dictionary) -> bool: return b.distance_to(s.to) < 1.6):
			perches.append(Iso.ground_to_screen(b))
	_flock(perches)
	# The ground still smoulders where most of them lie.
	var tips: Array[Vector2] = []
	for k in mini(SMOULDERS, perches.size()):
		tips.append(perches[(k * 7 + 3) % perches.size()] + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-5.0, 5.0)))
	smokes = Smokes.new().setup(tips, _night)
	return self


## Where the fallen lie.
static func lying(d: CrusadeDirector) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if d._art != null and is_instance_valid(d._art.scars):
		out.append_array(d._art.scars.fallen())
	if d.crowd != null and d.crowd.remains != null:
		for r: Remains.Remain in d.crowd.remains.all():
			out.append(r.pos)
	return out


## Who goes to whom: some kneel by one already, the others come.
func _send_out(bodies: Array[Vector2]) -> void:
	var near := bodies.filter(func(b: Vector2) -> bool: return b.distance_to(place) < AROUND and not WarLand.wet(b))
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(place) < b.distance_squared_to(place))
	var dyes := PeopleArt.DYES.keys()
	for b: Vector2 in near:
		if searchers.size() >= SEARCHERS.size():
			break
		if searchers.any(func(s: Dictionary) -> bool: return b.distance_to(s.body) < APART):
			continue
		var k := searchers.size()
		var side := 1.0 if k % 2 == 0 else -1.0
		var to := b + BESIDE * side
		var way := Vector2.from_angle(_rng.randf_range(-0.9, 0.9) + (0.0 if k % 2 == 0 else PI * 0.5)) * _rng.randf_range(COMES_FROM.x, COMES_FROM.y)
		var look := "%s#%s" % [SEARCHERS[k], dyes[(k * 3 + 1) % dyes.size()]]
		searchers.append({"look": look, "body": b, "to": to, "from": to if k < KNEELS_ALREADY else to + way, "late": 0.0 if k < KNEELS_ALREADY else _rng.randf_range(0.0, 1.2)})


func over() -> bool:
	return skipped or time >= FIELD_SECONDS


func step(real: float) -> void:
	time += real
	var cam := mission.battlefield().camera
	if not opened and time >= DARKENS:
		opened = true
		_an_hour_later()
	if is_instance_valid(mission.moments()):
		mission.moments().darken(smoothstep(0.0, DARKENS, time) if not opened else 1.0 - smoothstep(DARKENS + 0.15, DARKENS + 0.15 + LIGHTENS, time))
	if opened:
		var k := smoothstep(0.0, 1.0, clampf((time - DARKENS) / (FIELD_SECONDS - DARKENS + 1.0), 0.0, 1.0))
		cam.zoom_to(clampf(lerpf(NEAR, WIDE, k), Mission.zoom_min(), Mission.ZOOM_MAX))
		cam.position = mission.keep_view(Iso.ground_to_screen(place) + Vector2(0.0, lerpf(6.0, -26.0, k))).round()
	if is_instance_valid(smokes):
		smokes.modulate.a = 0.85 * smoothstep(DARKENS, DARKENS + LIGHTENS, time)
	queue_redraw()
	if is_instance_valid(_lights):
		_lights.queue_redraw()
		_pools.touch_once()


## In the dark: the living of both hosts leave the field, and the lights they carried with them.
func _an_hour_later() -> void:
	var d: CrusadeDirector = _d.get_ref() if _d != null else null
	if d == null:
		return
	if mission.crowd() != null:
		if mission.crowd()._field != null:
			mission.crowd()._field.rank_hosts.clear()  # (a fire that still burns wakes nobody out of the ranks: he would stand there alone)
		for p: Variant in mission.crowd().citizens + mission.crowd().soldiers:
			if is_instance_valid(p) and p.is_alive() and not WarWallWalk.on_walk(p.ground_pos):
				p.visible = false
	# (who is only drawn: the men in rank and file, those too whose squad is in no list any more, and the engines' crews)
	for n in mission.battlefield().find_children("*", "Node2D", true, false):
		if n is WarRankLayer or n is WarEngineHand:
			(n as Node2D).visible = false
		elif n is WarEngineBody and (n as WarEngineBody).burnt < 0.0:  # (a whole one is left alone: at work it would see its crew gone, and have them run off)
			n.set_process(false)
			if is_instance_valid((n as WarEngineBody)._top):
				(n as WarEngineBody)._top.visible = false
	for n: Variant in [d.marks, d.banners, d._moments.fx if is_instance_valid(d._moments) else null, d.rout.holder() if d.rout != null else null, d._art.scars.crow_layer() if d._art != null and is_instance_valid(d._art.scars) else null]:
		if is_instance_valid(n):
			(n as CanvasItem).visible = false
	if is_instance_valid(d.folk):
		d.folk.gone_home()
	if is_instance_valid(d.works):
		d.works.cold = true
		d.works.queue_redraw()
	if is_instance_valid(d.torches):
		_pools = d.torches.pools()
		d.torches.put_away()
		if is_instance_valid(_pools):
			_lights = Node2D.new()
			_lights.draw.connect(_draw_lights.bind(TownPools.texture()))
			_pools.add_light(_lights)
			tree_exiting.connect(_lights.queue_free)
	if is_instance_valid(mission.moments()):
		mission.moments().say("%d lie on the field." % (d.fallen_ours() + d.fallen_theirs()))


## Where searcher `s` is now, and how: [ground point, the clip's row in ANIMS, its picture's share (0-1: a clip played once; under 0: it goes round), the facing].
func _now(s: Dictionary) -> Array:
	var t := maxf(time - DARKENS - float(s.late), 0.0)
	var from: Vector2 = s.from
	var to: Vector2 = s.to
	var far := from.distance_to(to)
	var gone := minf(t * GOES, far)
	if gone < far:
		return [from.lerp(to, gone / far), WALK, -1.0, facing(to - from)]
	var since := t - far / GOES
	return [to, PRAY, 1.0 if far <= 0.01 else clampf((since - 0.35) / SETTLE, 0.0, 1.0), facing((s.body as Vector2) - to)]


func _draw() -> void:
	if not opened:
		return
	super()
	var order := searchers.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Iso.ground_to_screen(a.to).y < Iso.ground_to_screen(b.to).y)
	for s: Dictionary in order:
		var how := _now(s)
		var info := PeopleArt.info(s.look)
		var row: int = int(how[1]) * 4 + int(how[3])
		var n := maxi(int(info[15][row]), 1)
		var picture := int(time * PeopleArt.FPS_AT[how[1]]) % n if float(how[2]) < 0.0 else mini(int(float(how[2]) * float(n)), n - 1)
		var at := Iso.ground_to_screen(how[0]).round()
		var cell: Vector2 = info[3]
		draw_rect(Rect2(at + Vector2(-5.0, -2.0), Vector2(10.0, 3.0)), DummyEnemy.COL_SHADOW)
		var dst := PeopleArt.dst(info, at)
		var light := Color(0.74, 0.70, 0.78) if _night else Color.WHITE
		draw_texture_rect_region(info[6], dst, Rect2((info[0] as Vector2) + Vector2(picture * cell.x, info[9][row] * cell.y), cell), light)
		PeopleArt.draw_cloth(self, info, row, picture, dst, light)
		if _night:
			var hand := at + Vector2(6.0 if int(how[3]) % 2 == 0 else -7.0, -7.0)
			draw_rect(Rect2(hand, Vector2(3.0, 4.0)), Color(0.20, 0.13, 0.08))
			draw_rect(Rect2(hand + Vector2(0.0, 1.0), Vector2(3.0, 2.0)), Color(1.0, 0.80, 0.38))


func _draw_lights(tex: Texture2D) -> void:
	for s in searchers:
		var at := Iso.ground_to_screen(_now(s)[0])
		_lights.draw_texture_rect(tex, Rect2(at - Vector2(LANTERN, LANTERN * 0.5) * 0.5, Vector2(LANTERN, LANTERN * 0.5)), false, Color(1.0, 0.72, 0.40, 0.75 + 0.06 * sin(time * 7.0 + at.x)))

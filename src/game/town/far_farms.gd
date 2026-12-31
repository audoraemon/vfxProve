class_name FarFarms
extends Node2D
## The farms past the map's edge (docs/superpowers/specs/2026-12-29-living-countryside.md), DAY and NIGHT: huts and farmhouses, orchards in
## rows, fields half cut with the sheaves on the stubble and people reaping, tracks from the road, and the ground of the flocks (Herds).
## Drawing only: no structures and no citizens, nothing counts, hides behind or stops at them, and like the woods there before them they take
## no damage. In winter (TownSeason) the corn is in: stubble where it was cut, no sheaves and nobody in the fields. The town's trees and shrubs on their ground are left out of the picture (clears()); none of them moves or changes its seed.
## This node holds what stands, in the y-sorted world; the fields lie in a layer of their own on the floor (flat).
## `--country=off`: meadow and woods, as before.

const FARM := "res://assets/pixellab/farm/"
## A farm's pieces: [painted set, the corner of its footprint from the farm's own corner]. "cut" is the field at harvest, "stack" a haystack.
const GRAIN := [
	["cut", Vector2(0.2, 0.4)], ["field_0_2", Vector2(0.2, 4.6)], ["gpt_farmhouse", Vector2(8.4, 0.5)], ["gpt_granary", Vector2(6.3, 0.5)],
	["stack", Vector2(5.7, 3.3)], ["stack", Vector2(6.5, 2.9)], ["gpt_wagon", Vector2(8.3, 2.7)], ["gpt_beehives", Vector2(10.4, 3.4)],
	["gpt_orchard", Vector2(6.2, 4.9)], ["gpt_orchard", Vector2(7.95, 4.9)], ["gpt_orchard", Vector2(9.7, 4.9)],
	["gpt_orchard", Vector2(6.2, 6.7)], ["gpt_orchard", Vector2(7.95, 6.7)], ["gpt_orchard", Vector2(9.7, 6.7)],
]
const HAMLET := [
	["gpt_hut", Vector2(0.4, 0.5)], ["gpt_hut", Vector2(2.7, 0.2)], ["gpt_farmhouse", Vector2(4.9, 0.4)], ["gpt_hut", Vector2(0.9, 3.2)],
	["gpt_dovecote", Vector2(3.1, 3.1)], ["well", Vector2(4.3, 2.5)], ["stack", Vector2(2.4, 4.4)],
	["gpt_vineyard", Vector2(5.2, 3.4)], ["gpt_vineyard", Vector2(5.2, 5.0)],
]
const ORCHARD := [["gpt_orchard", Vector2(0.0, 0.0)], ["gpt_orchard", Vector2(1.75, 0.0)], ["gpt_orchard", Vector2(0.0, 1.8)],
	["gpt_orchard", Vector2(1.75, 1.8)], ["gpt_hut", Vector2(3.8, 0.6)]]
const CROFT := [["gpt_hut", Vector2(0.0, 0.0)], ["stack", Vector2(1.5, 0.5)]]
const CABBAGES := [["field_1", Vector2(0.0, 0.0)]]
const CORN := [["field_0_2", Vector2(0.0, 0.0)]]
## Each city's farms: [what, its corner]; its tracks: [the points, half as wide as they are drawn]; its flocks: the ground, cows or sheep, how
## many, whether a dog goes with them, and the door the shepherd runs for.
const LAND := {
	&"aldermere": {
		"farms": [[GRAIN, Vector2(-11.4, 31.0)], [HAMLET, Vector2(4.6, 31.0)], [CABBAGES, Vector2(13.4, 31.6)], [CROFT, Vector2(-13.6, 32.6)],
			[HAMLET, Vector2(31.2, 0.6)], [CORN, Vector2(31.4, 12.2)], [ORCHARD, Vector2(31.6, 16.1)],
			[ORCHARD, Vector2(3.6, -35.4)], [CROFT, Vector2(-5.6, -32.6)], [CORN, Vector2(-11.6, -35.6)]],
		"tracks": [[[Vector2(2.6, 33.1), Vector2(-1.0, 33.0), Vector2(-5.2, 33.2)], 0.24], [[Vector2(2.6, 33.1), Vector2(6.0, 32.9), Vector2(11.6, 32.9)], 0.24],
			[[Vector2(-12.4, 33.9), Vector2(-14.6, 34.3), Vector2(-17.0, 34.0)], 0.18],
			[[Vector2(33.4, 8.9), Vector2(33.6, 5.6), Vector2(33.2, 2.9), Vector2(38.0, 2.7)], 0.24], [[Vector2(33.4, 8.9), Vector2(33.0, 11.8)], 0.2],
			[[Vector2(-2.5, -32.4), Vector2(1.0, -33.0), Vector2(7.0, -33.1)], 0.2]],
		"flocks": [{"area": Rect2(-25.0, 31.2, 9.4, 5.6), "cows": false, "count": 14, "dog": true, "home": Vector2(-12.9, 33.8)},
			{"area": Rect2(31.4, -9.6, 7.0, 7.4), "cows": true, "count": 6, "dog": false, "home": Vector2(32.2, 1.8)}]},
	&"capital": {
		"farms": [[GRAIN, Vector2(-7.0, 41.2)], [HAMLET, Vector2(9.0, 41.2)], [CABBAGES, Vector2(17.8, 41.6)], [CORN, Vector2(24.0, 41.4)], [CROFT, Vector2(-11.0, 42.6)],
			[HAMLET, Vector2(-49.4, 14.6)], [CORN, Vector2(-46.4, 22.8)], [ORCHARD, Vector2(-46.6, 27.2)],
			[ORCHARD, Vector2(41.6, -30.6)], [CROFT, Vector2(42.0, -25.6)]],
		"tracks": [[[Vector2(7.0, 43.3), Vector2(3.4, 43.2), Vector2(-0.8, 43.4)], 0.24], [[Vector2(7.0, 43.3), Vector2(10.4, 43.1), Vector2(16.0, 43.1)], 0.24],
			[[Vector2(-9.6, 43.9), Vector2(-12.0, 44.3), Vector2(-14.4, 44.0)], 0.18], [[Vector2(-41.0, 16.7), Vector2(-49.0, 16.7)], 0.24]],
		"flocks": [{"area": Rect2(-23.0, 41.6, 9.6, 5.8), "cows": false, "count": 14, "dog": true, "home": Vector2(-10.4, 43.8)},
			{"area": Rect2(-49.4, -11.2, 7.6, 5.6), "cows": true, "count": 6, "dog": false, "home": Vector2(-41.8, -8.0)}]},
}
## The painted size of what the harvest is made of.
const CUT_SIZE := Vector2(5.0, 3.45)
const CUT_ANCHOR := Vector2(163, 147)
## What lies there in winter, a field of the same size.
const STUBBLE := "field_0_2"
const STACK_SIZE := Vector2(0.7, 0.7)
const SHEAF := Vector2(0.3, 0.3)
## Trees before a field with people in it or before a flock's ground stand this far off, ground units: they are drawn under the living.
const OPEN := 1.9
## The reapers of a cut field: where the corn stands (its share of the field), their row, and the sheaves they leave.
const EDGE := 1.82
const REAPERS := [0.9, 1.75, 2.6]
const SWEEP := 2.1
const SWEEPS := 2
const ON := 0.34
const FAR_END := 4.5
const KILL_SHARE := 0.5
const FRIGHT := 4.0
const INDOORS := 25.0
const SMOKING := [&"gpt_hut", &"gpt_farmhouse"]
const PLUME := Vector2(0.62, 40.0)
## So much of a haystack's height can hold snow.
const SNOW_CAP := 0.42

static var _keep_city: CityDef = null
static var _keep_out: Array[Rect2] = []
static var _keep_trees: Array[Rect2] = []

var town: Town
var flat: Node2D
var smoke: Node2D
var reapers: Array[Reaper] = []
var _crowd: Crowd
var _lights: LightField
## The pictures that take the world's light through their own shader, as the town's houses do, so that a lamp in a window is not darkened by it.
var _homes: Array[SpriteView] = []
var _shown := Color(0.0, 0.0, 0.0, 0.0)


static func on() -> bool:
	return Herds.on() and LAND.has(City.current().id())


static func _land() -> Dictionary:
	return LAND[City.current().id()] if on() else {}


## The ground of the flocks past the edge (Herds).
static func flocks() -> Array:
	return _land().get("flocks", [])


## Every piece: {set, rect: its footprint, flat: it lies on the ground, art}.
static func pieces() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var homes := 0
	for f: Array in _land().get("farms", []):
		for p: Array in f[0]:
			var n: String = p[0]
			if n == "cut" and TownSeason.now == TownSeason.WINTER:
				n = STUBBLE
			var at: Vector2 = (f[1] as Vector2) + (p[1] as Vector2)
			var d := {"set": n, "flat": false}
			if n == "cut":
				d.merge({"rect": Rect2(at, CUT_SIZE), "tex": load(FARM + "field_cut.png"), "anchor": CUT_ANCHOR}, true)
				d.flat = true
				for g in _stooks(at):
					var sheaf: Texture2D = load(FARM + "stook_%d.png" % (1 + out.size() % 3))
					out.append({"set": "stook", "flat": false, "rect": Rect2(g - SHEAF, SHEAF), "tex": sheaf, "anchor": Vector2(7, 15)})
			elif n == "stack":
				var tex: Texture2D = load(FARM + "haystack.png")
				d.merge({"rect": Rect2(at, STACK_SIZE), "tex": tex, "anchor": Vector2(tex.get_width() * 0.5, tex.get_height() - 2.0)}, true)
			else:
				var art := SpriteArt.sprite(n)
				if art.is_empty():
					continue
				d.merge({"rect": Rect2(at, art.footprint), "tex": art.stills[&"intact"], "anchor": art.anchor, "art": art}, true)
				d.flat = n.begins_with("field")
				if StringName(n) in SMOKING:
					homes += 1
					d["awake"] = homes % 2 == 1  # every other home still has its lamps lit
			out.append(d)
	return out


## The sheaves set up on the stubble of the field at `at`.
static func _stooks(at: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for j in 2:
		for i in 6 - j:
			var n := i * 7 + j
			out.append(at + Vector2(0.55 + 0.76 * i + 0.38 * j, 2.42 + 0.56 * j) + Vector2(ArtKit.hash01(n, 3) - 0.5, ArtKit.hash01(n, 4) - 0.5) * 0.16)
	return out


## The farms' tracks, as TownFloor.border_roads() gives the roads that leave the map: [points, width, the ground beyond that edge].
static func tracks() -> Array:
	var out: Array = []
	if not on():
		return out
	var map := City.current().map()
	var big := TownFloor.drawn_area().grow(2.0)
	for t: Array in _land().tracks:
		var g: Vector2 = t[0][1]
		var beyond := Rect2(big.position.x, map.end.y, big.size.x, big.end.y - map.end.y)
		if g.y < map.position.y:
			beyond = Rect2(big.position.x, big.position.y, big.size.x, map.position.y - big.position.y)
		elif g.x > map.end.x:
			beyond = Rect2(map.end.x, big.position.y, big.end.x - map.end.x, big.size.y)
		elif g.x < map.position.x:
			beyond = Rect2(big.position.x, big.position.y, map.position.x - big.position.x, big.size.y)
		out.append([t[0], t[1], beyond])
	return out


static func _work_out() -> void:
	if _keep_city == City.current():
		return
	_keep_city = City.current()
	_keep_out = []
	_keep_trees = []
	for p in pieces():
		var r: Rect2 = p.rect
		_keep_out.append(r.grow(0.3))
		if p.flat:
			_keep_trees.append(r.grow(0.35) if p.set != "cut" else r.grow_individual(0.35, 0.35, OPEN, OPEN))
		else:
			# A tree whose crown would show before the building, or whose foot stands against it.
			var up := (p.anchor as Vector2).y / 32.0
			_keep_trees.append(r.grow_individual(0.5 + up * 0.35, 0.5 + up * 0.35, 1.5, 1.5))
	for t in tracks():
		for i in (t[0] as Array).size() - 1:
			var a: Vector2 = t[0][i]
			var b: Vector2 = t[0][i + 1]
			_keep_trees.append(Rect2(a, Vector2.ZERO).expand(b).grow(0.6))
	for f: Dictionary in flocks():
		_keep_trees.append((f.area as Rect2).grow_individual(0.3, 0.3, OPEN, OPEN))
	for p: Rect2 in City.current().pastures():
		_keep_trees.append(p.grow_individual(0.0, 0.0, OPEN - 0.4, OPEN - 0.4))


## Whether a painted tree (or a low plant, `low`) at `g` stands where the farms and the herds are.
static func clears(g: Vector2, low := false) -> bool:
	_work_out()
	for r in _keep_out if low else _keep_trees:
		if r.has_point(g):
			return true
	return false


## `list` without the pieces that stand there.
static func without(list: Array[Dictionary], low := false) -> Array[Dictionary]:
	if not Herds.on():
		return list
	var out: Array[Dictionary] = []
	for d in list:
		if not clears(d.at, low):
			out.append(d)
	return out


static func haze(g: Vector2) -> Color:
	return Color.WHITE.lerp(TownSeason.fade(), TownFloor.band_haze(g) / TownFloor.HAZE_MAX)


## By night a light burns in every other house: pools for TownPools.
static func lights() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in pieces():
		if not p.get("awake", false):
			continue
		var front: Vector2 = (p.rect as Rect2).end
		out.append({"pos": Iso.ground_to_screen(front) + Vector2(-8, -1), "radius": 26.0, "color": TownPools.WINDOW_COLOUR, "flicker": 0.5,
			"alpha": TownPools.WINDOW_ALPHA * TownLook.window_pool(Town.Look.NIGHT), "g": front})
	return out


## A field on the floor, a haystack, sorted by its front corner, or a sheaf, by its foot.
class Piece extends Node2D:
	var tex: Texture2D
	var anchor := Vector2.ZERO

	func _draw() -> void:
		draw_texture(tex, -anchor)


## The hearths' smoke, as the town's own (chimney_plume.gdshader).
class Plumes extends Node2D:
	var tips: Array[Vector2] = []

	func _draw() -> void:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in tips.size():
			var n := pts.size()
			for c: Vector2 in [Vector2(-16, 0), Vector2(52, 0), Vector2(52, FarFarms.PLUME.y), Vector2(-16, FarFarms.PLUME.y)]:
				pts.append(tips[i] + Vector2(c.x, -c.y))
				uvs.append(c)
				cols.append(Color(float((i * 37 + 19) % 100) / 100.0, FarFarms.PLUME.x, FarFarms.PLUME.y / 80.0))
			idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


## One who reaps: along the edge of the corn, sweep after sweep, and back again.
class Reaper extends Node2D:
	enum { REAPING, STEPPING, BACK, FLEEING, AWAY, RETURN, FALLEN }
	var design := ""
	var field := Rect2()
	var at := Vector2.ZERO
	var start := Vector2.ZERO
	var home := Vector2.INF
	var state := REAPING
	var t := 0.0
	var left := 0.0
	var facing := 0
	var sig := -1

	func step(dt: float) -> void:
		t += dt
		match state:
			REAPING:
				if t >= FarFarms.SWEEP * FarFarms.SWEEPS:
					_go(STEPPING if at.x < field.position.x + FarFarms.FAR_END else BACK)
			STEPPING:
				if _walk(Vector2(start.x + left + FarFarms.ON, start.y), 0.5, dt):
					left += FarFarms.ON
					_go(REAPING)
			BACK, RETURN:
				if _walk(start, 0.8, dt):
					left = 0.0
					_go(REAPING)
			FLEEING:
				if _walk(home, 2.2, dt):
					_go(AWAY)
					left = FarFarms.INDOORS
			AWAY:
				left -= dt
				if left <= 0.0:
					_go(RETURN)
		visible = state != AWAY
		position = Iso.ground_to_screen(at)
		var now := _anim() * 100000 + facing * 10000 + int(t * 12.0) % 1000
		if now != sig:
			sig = now
			queue_redraw()

	func _go(to: int) -> void:
		state = to
		t = 0.0
		if to == REAPING:
			facing = PeopleArt.Facing.SE

	func _walk(to: Vector2, pace: float, dt: float) -> bool:
		var way := to - at
		if way.length() <= pace * dt:
			at = to
			return true
		at += way.normalized() * pace * dt
		facing = FarFolk.turned(Iso.ground_to_screen(way), facing)
		return false

	func _anim() -> int:
		match state:
			REAPING: return 7  # (the arms of a blow, slowed: the clip of one at work has a hammer in it)
			FLEEING: return 2
			FALLEN: return 4
		return 1

	func _draw() -> void:
		var share := fmod(t, FarFarms.SWEEP) / FarFarms.SWEEP
		var up := facing >= PeopleArt.Facing.NE
		if state == REAPING and FarFolk.reap(self, design, PeopleArt.Reap.MOW, share * 12.0):
			return
		if state in [STEPPING, BACK, RETURN] and FarFolk.reap(self, design, PeopleArt.Reap.CARRY_NE if up else PeopleArt.Reap.CARRY_SE, t * PeopleArt.FPS_AT[1], facing & 1 == 1):
			return
		if state in [BACK, RETURN] and not up:
			FarFolk.shouldered(self, facing)
		FarFolk.paint(self, design, _anim(), facing, share * 8.0 / PeopleArt.FPS_AT[7] if state == REAPING else t)
		if state == REAPING:
			FarFolk.scythe(self, facing, share)
		elif state == STEPPING:
			FarFolk.scythe(self, facing, 0.0)  # (a step on along the row, the blade kept low)
		elif state in [BACK, RETURN] and up:
			FarFolk.shouldered(self, facing)


func setup(town_: Town, env: EnvironmentField) -> FarFarms:
	name = "FarFarms"
	town = town_
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flat = Node2D.new()
	flat.name = "FarFields"
	flat.transform = Iso.BASIS.affine_inverse()  # on the ground plane, drawn in screen pixels as the floor is
	flat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flat.modulate = TownLook.light_tint(TownLook.active)
	var capped := ShaderMaterial.new()
	capped.shader = preload("res://src/game/town/far_field.gdshader")
	capped.set_shader_parameter("cap", SNOW_CAP)
	var plots := {}
	var layer := Town.DecorLayer.new()
	layer.name = "FarStanding"
	layer.lights = env.lights
	_lights = env.lights
	add_child(layer)
	var night: bool = TownLook.active == Town.Look.NIGHT
	var tips: Array[Vector2] = []
	for p in pieces():
		var r: Rect2 = p.rect
		if p.flat:
			_lay(p, plots)
			if p.set == "cut" and not night:
				_harvest(r)
			continue
		var n: Node2D
		if p.has("art"):
			n = Node2D.new()
			var art: Dictionary = (p.art as Dictionary).duplicate()
			art["coat"] = BuildingCoat.of(art.name, r.end)
			var view := SpriteView.new().setup(art, Iso.ground_to_screen(Vector2(-r.size.x, 0.0)), Iso.ground_to_screen(Vector2(0.0, -r.size.y)))
			_homes.append(view)
			view.play_idle()
			if p.has("awake"):
				view.light_windows(SpriteArt.slot_count(art) if p.awake else 0)
			n.add_child(view)
		else:
			n = Piece.new()
			(n as Piece).tex = p.tex
			(n as Piece).anchor = p.anchor
			n.material = capped
		n.position = Iso.ground_to_screen(r.end).round()
		n.modulate = haze(r.get_center())
		if p.has("art"):
			add_child(n)
		else:
			layer.add_child(n)
		var c: Vector2 = (p.art as Dictionary).get("chimney", Vector2.INF) if p.has("art") else Vector2.INF
		if StringName(p.set) in SMOKING and c != Vector2.INF:
			tips.append((Iso.ground_to_screen(r.end) + c - (p.anchor as Vector2)).round())
	if TownAir.on():
		smoke = Plumes.new()
		smoke.name = "FarSmoke"
		(smoke as Plumes).tips = tips
		var m := ShaderMaterial.new()
		m.shader = preload("res://src/game/town/chimney_plume.gdshader")
		m.set_shader_parameter("night", 1.0 if night else 0.0)
		m.set_shader_parameter("ambient", 1.0)
		smoke.material = m
	_lit()
	return self


## The field `p` on the floor, with the snow's shader of its set.
func _lay(p: Dictionary, plots: Dictionary) -> void:
	if not plots.has(p.set):
		var m := ShaderMaterial.new()
		m.shader = preload("res://src/game/town/far_field.gdshader")
		var face := "%s%s.png" % [TownRelief.FACES, p.set]
		if ResourceLoader.exists(face):
			m.set_shader_parameter("face_map", load(face))
			m.set_shader_parameter("use_face", true)
		plots[p.set] = m
	var f := Piece.new()
	f.tex = p.tex
	f.anchor = p.anchor
	f.position = Iso.ground_to_screen((p.rect as Rect2).end).round()
	f.modulate = haze((p.rect as Rect2).get_center())
	f.material = plots[p.set]
	flat.add_child(f)


## The world's light on the homes, handed on only when it changes.
func _lit() -> void:
	var now := Color(_lights.tint, _lights.ambient) if is_instance_valid(_lights) else Color.WHITE
	if now == _shown:
		return
	_shown = now
	for v in _homes:
		v.set_light(Color.BLACK, now.a, 0.0, 0.0, Color(now, 1.0))


## The crowd whose dangers they run from.
func watch(crowd: Crowd) -> void:
	_let_go()
	_crowd = crowd
	if is_instance_valid(crowd):
		crowd.danger_landed.connect(_on_danger)


func _let_go() -> void:
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger):
		_crowd.danger_landed.disconnect(_on_danger)
	_crowd = null


func _exit_tree() -> void:
	_let_go()


## Those who cut the corn, by day.
func _harvest(r: Rect2) -> void:
	var door := r.position + Vector2(9.0, 1.9)
	for i in REAPERS.size():
		var p := Reaper.new()
		p.design = ["farmer#linen", "farmer#madder", "farmer#woad"][i]
		p.field = r
		p.start = r.position + Vector2(REAPERS[i] - 0.5, EDGE + 0.1 * (i % 2))
		p.left = [0.0, 1.02, 2.04][i]
		p.at = p.start + Vector2(p.left, 0.0)
		p.home = door
		p.t = 1.1 * i
		p.position = Iso.ground_to_screen(p.at)
		add_child(p)
		reapers.append(p)


func _process(delta: float) -> void:
	_lit()
	if not HouseLife.moving or reapers.is_empty():
		return
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	view = view.grow(60.0)
	for p in reapers:
		if view.has_point(p.position) or p.state == Reaper.AWAY:
			p.step(minf(delta, 0.1))


func _on_danger(_key: String, points: Array, radius: float) -> void:
	for p in reapers:
		if p.state in [Reaper.AWAY, Reaper.FALLEN]:
			continue
		for g: Vector2 in points:
			var far := p.at.distance_to(g)
			if far <= radius * KILL_SHARE:
				p._go(Reaper.FALLEN)
				break
			elif far <= radius + FRIGHT and p.state != Reaper.FLEEING:
				p._go(Reaper.FLEEING)

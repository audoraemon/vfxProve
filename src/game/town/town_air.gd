class_name TownAir
extends Node
## The living air of the DAY and NIGHT looks (docs/superpowers/specs/2026-12-28-living-air.md): the shadows of clouds drift over the town,
## leaves come off its trees, and now and then a light rain passes: the sky dulls, the stones darken, puddles gather and dry. Looks only:
## no rule reads the weather, and its own dice are apart from the game's. Rain keeps off a burning town, since it would promise to put the
## fire out. The clouds and the rain's streaks are drawn by the colour grade (town_grade.gdshader), which passes over the screen anyway.
## `--air=off` has none of it (chimneys smoke as before, too); `--rain=on` rains at once and does not stop, `--rain=quick` runs
## the weather HASTE times as fast, `--rain=off` never rains.
##
## A mission's sky (TownSky) may be other than fair: GREY stays closed, with a light rain more often; a STORM is dark, rains hard on a slant and
## lights up far off now and then (no bolt is drawn: bolts are the gods'); in SNOW flakes fall and lie on the ground.

## Seconds before a rain can come and between two, how long one lasts, and the share of times it stays dry instead.
const FIRST := Vector2(50.0, 200.0)
const BETWEEN := Vector2(220.0, 460.0)
const LASTS := Vector2(45.0, 80.0)
const DRY := 0.4
const HASTE := 7.0
## Seconds for the sky to dull, the rain to come and to go (quickly if the town takes fire), the ground to wet and to dry.
const DULL := 10.0
const COME := 7.0
const GO := 9.0
const FIRE_GO := 2.5
const SOAK := 16.0
const DRYING := 55.0
## Per sky (TownSky): how closed it stays between its rains, how hard it rains (0: never), the seconds between two rains and one's length.
const SKIES := {
	TownSky.GREY: {"closed": 0.72, "hard": 0.0, "between": Vector2(70.0, 170.0), "lasts": Vector2(50.0, 90.0)},
	TownSky.STORM: {"closed": 1.0, "hard": 1.0, "between": Vector2(18.0, 35.0), "lasts": Vector2(110.0, 200.0)},
	TownSky.SNOW: {"closed": 0.60, "hard": 0.0, "between": Vector2(30.0, 60.0), "lasts": Vector2(120.0, 240.0)},
}
## Seconds between two far lightnings, how long one glows, and seconds from the light to its thunder.
const LIGHTNING := Vector2(14.0, 34.0)
const GLOW := 0.55
const THUNDER := Vector2(1.6, 4.5)
## Seconds for the ground to whiten and for the snow to melt once none falls.
const LIE := 90.0
const MELT := 240.0
## How dark a cloud's shadow is, by day and by moonlight.
const CLOUD_DAY := 0.30
const CLOUD_NIGHT := 0.22
## How fast the clouds cross the town, ground units a second.
const WIND := Vector2(0.40, 0.13)
## The most leaves in one town, and how many of them an autumn tree lets go at a time (every second green one lets go of one).
const LEAVES_MAX := 800
const GOLD_LEAVES := 4
## The paving mask's size: px a ground unit.
const MASK := 3
const AUTUMN := ["tree_10", "forest_oak_7", "town_oak_7"]

## The snow on roofs, stalls and trees (src/core/snow.gdshaderinc): one number for every shader.
const SNOW_LIES := &"snow_lies"
## How closed the sky is: under cloud no wall stands in the sun (structure_sprite.gdshader).
const SKY_SHUT := &"sky_shut"

static var _on := -1
## How hard it rains now, 0-1, for who only listens (Ambience).
static var falling := 0.0
## Of that, how much is a storm's (0-1), and the thunders that have rolled since the town was built, for the same listener.
static var hard := 0.0
static var thunders := 0
## A god's own storm over the town (Wrath of the Sky), 0-1: its cloud, its rain and the glow in its cloud. The power sets them and takes them back;
## they only add to the weather that is there, and Ambience hears none of it: the power has sounds of its own.
static var wrath_cloud := 0.0
static var wrath_rain := 0.0
static var wrath_glow := 0.0
## Whether a town's air is there to show it.
static var shown := false
## Whose air that is: a town built anew comes in before the old one leaves, and the old one must not switch the new one's air off.
static var _whose := 0
## Seconds for a god's rain to soak the ground.
const WRATH_SOAK := 5.0

var town: Town
var look := 0
## 0-1: the sky dulled, the rain falling, the ground wet.
var overcast := 0.0
var rain := 0.0
var wet := 0.0
## 0-1: the snow falling, the snow lying, a far lightning's glow.
var snow := 0.0
var lies := 0.0
var glow := 0.0
## TownSky.
var sky := TownSky.FAIR
var _bolt := 0.0
var _rolls: Array[float] = []
## Seconds left of the rain now falling, or until the next is due.
var raining := false
var left := 0.0
## How far something else than the weather closes the sky (TownMood: an alarmed town), 0-1.
var closing := 0.0
var grade: TownGrade
var ground_wet: Polygon2D
## The leaves in the air, and the same ones lying on the ground.
var leaves: Array[Leaves] = []
var beams: Array[Polygon2D] = []
var shadows: Array[CanvasGroup] = []
var _trees := -1
var _rng := RandomNumberGenerator.new()
var _force := ""
var drift := Vector2.ZERO
var _look_at := 0.0
var _burns := false
var _sent: Array[float] = []


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--air=off" in OS.get_cmdline_user_args() else 1
	return _on == 1 and TownLook.active != Town.Look.CURRENT and not City.current().pocket()  # (the Cube and the war's field have skies of their own)


## Every leaf of the town in one draw call; the shader moves them.
class Leaves extends Node2D:
	var from: Array[Dictionary] = []

	func _draw() -> void:
		if from.is_empty():
			return
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for d in from:
			var n := pts.size()
			for c: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]:
				pts.append(d.at)
				uvs.append(c)
				cols.append(Color(d.phase, d.fall / 96.0, d.hue))
			idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


func setup(t: Town, look_value: int, sky_value: int = TownSky.FAIR) -> TownAir:
	name = "Air"
	town = t
	look = look_value
	sky = sky_value if TownSky.on() else TownSky.FAIR
	thunders = 0
	_rng.randomize()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rain="):
			_force = a.get_slice("=", 1)
			_rng.seed = 7  # the same sky each time, for pictures that are compared
	drift = Vector2(_rng.randf_range(0.0, 900.0), _rng.randf_range(0.0, 900.0))
	left = _rng.randf_range(FIRST.x, FIRST.y)
	if _force == "quick":
		left = 4.0 * HASTE
	elif _force == "on":
		raining = true
		overcast = 1.0
		rain = 1.0
		wet = 1.0
	if sky != TownSky.FAIR and _force != "off":
		# The sky is as it is when the mission opens; only what falls from it comes and goes.
		raining = true
		left = _rng.randf_range(SKIES[sky].lasts.x, SKIES[sky].lasts.y)
		overcast = SKIES[sky].closed
		if sky == TownSky.SNOW:
			snow = 1.0
			lies = 0.60
		elif sky == TownSky.STORM:
			rain = 1.0
			wet = 1.0
	if TownSeason.now == TownSeason.WINTER:
		lies = 1.0
		if sky != TownSky.SNOW:
			_force = "off"  # no rain on snow
			raining = false
			rain = 0.0
			wet = 0.0
	_bolt = _rng.randf_range(LIGHTNING.x, LIGHTNING.y) * 0.5
	return self


## The ground's wet: one sheet over the whole drawn ground (town_wet.gdshader), for the ground plane.
func make_wet() -> Polygon2D:
	var area := TownFloor.drawn_area()
	ground_wet = Polygon2D.new()
	ground_wet.name = "Wet"
	ground_wet.visible = false
	ground_wet.transform = Iso.BASIS.affine_inverse()  # drawn in screen pixels, as the mist is
	ground_wet.polygon = PackedVector2Array([Iso.ground_to_screen(area.position), Iso.ground_to_screen(Vector2(area.end.x, area.position.y)),
		Iso.ground_to_screen(area.end), Iso.ground_to_screen(Vector2(area.position.x, area.end.y))])
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/game/town/town_wet.gdshader")
	m.set_shader_parameter("night", 1.0 if look == Town.Look.NIGHT else 0.0)
	m.set_shader_parameter("area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	m.set_shader_parameter("paving", ImageTexture.create_from_image(paving(area)))
	ground_wet.material = m
	return ground_wet


## Where the ground is paved, white on black over `area`, MASK px a ground unit and soft at the edges.
static func paving(area: Rect2) -> Image:
	var fine := MASK * 4
	var img := Image.create_empty(ceili(area.size.x * fine), ceili(area.size.y * fine), false, Image.FORMAT_L8)
	var geo := TownFloor._geo()
	for list: Array in [geo.plazas, geo.gate_plazas, geo.roads]:
		for r: Rect2 in list:
			img.fill_rect(Rect2i(Rect2((r.position - area.position) * fine, r.size * fine)), Color.WHITE)
	img.resize(ceili(area.size.x * MASK), ceili(area.size.y * MASK), Image.INTERPOLATE_BILINEAR)
	return img


func make_leaves(lying: bool) -> Leaves:
	var l := Leaves.new()
	l.name = "LeavesLying" if lying else "Leaves"
	if lying:
		l.transform = Iso.BASIS.affine_inverse()
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/game/town/town_leaves.gdshader")
	m.set_shader_parameter("night", 1.0 if look == Town.Look.NIGHT else 0.0)
	m.set_shader_parameter("lying", lying)
	l.material = m
	l.from = leaf_spots()
	leaves.append(l)
	return l


## Where leaves come from: {at (screen px, in the crown), phase, fall (px), hue}: GOLD_LEAVES from an autumn tree, one from every second green one,
## each by the tree's own place. The town's trees come first, then its street trees and the woods.
func leaf_spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if TownSeason.now == TownSeason.WINTER:
		return out
	for s in town._built:
		if is_instance_valid(s) and s.kind == Structure.Kind.TREE and not s.destroyed:
			_shed(out, s.footprint.get_center(), str(s.sprite.get("name", "")) if s.sprite is Dictionary else "", 40.0)
	for d in town._decor:
		if is_instance_valid(d) and d.kind == Decor.Kind.OAK:
			_shed(out, d.at, str(DecorSprites.tree_set(d.kind, d.seed_value, 28.0).get("name", "")), 24.0)
	if is_instance_valid(town.forest):
		for d in town.forest.trees:
			if d.kind == Decor.Kind.OAK:
				_shed(out, d.at, str(DecorSprites.tree_set(d.kind, d.seed).get("name", "")), 30.0)
	return out


func _shed(out: Array[Dictionary], at: Vector2, set_name: String, tall: float) -> void:
	var k := int(at.x * 613.0) * 7919 + int(at.y * 421.0)
	var gold := set_name in AUTUMN or (TownSeason.now == TownSeason.AUTUMN and set_name != "" and not "pine" in set_name)
	if not gold and ArtKit.hash01(k, 501) > 0.5:
		return
	for i in GOLD_LEAVES if gold else 1:
		if out.size() >= LEAVES_MAX:
			return
		var up := tall * (0.55 + 0.45 * ArtKit.hash01(k + i, 502))
		out.append({"at": (Iso.ground_to_screen(at) + Vector2((ArtKit.hash01(k + i, 503) - 0.5) * tall * 0.7, -up)).round(),
			"phase": ArtKit.hash01(k + i, 504), "fall": up + 6.0 * ArtKit.hash01(k + i, 505),
			"hue": ArtKit.hash01(k + i, 506) * (0.6 if gold else 0.99)})


func _enter_tree() -> void:
	shown = true
	_whose = get_instance_id()
	wrath_cloud = 0.0
	wrath_rain = 0.0
	wrath_glow = 0.0


func _exit_tree() -> void:
	if _whose != get_instance_id() and _whose != 0:
		return
	_whose = 0
	shown = false
	RenderingServer.global_shader_parameter_set(SNOW_LIES, 0.0)
	RenderingServer.global_shader_parameter_set(SKY_SHUT, 0.0)
	falling = 0.0
	hard = 0.0


func _process(delta: float) -> void:
	step(delta)
	if wrath_rain > 0.35 and sky != TownSky.SNOW:
		wet = move_toward(wet, 1.0, delta / WRATH_SOAK)
	falling = rain
	hard = rain * _hard()
	_send()


func _hard() -> float:
	return SKIES[sky].hard if sky != TownSky.FAIR else 0.0


## Seconds until the next rain (or snowfall), and how long one lasts.
func _gap() -> float:
	var span: Vector2 = BETWEEN if sky == TownSky.FAIR else SKIES[sky].between
	return _rng.randf_range(span.x, span.y)


func _length() -> float:
	var span: Vector2 = LASTS if sky == TownSky.FAIR else SKIES[sky].lasts
	return _rng.randf_range(span.x, span.y)


## The weather's clock.
func step(delta: float) -> void:
	drift += WIND * delta
	_look_at -= delta
	if _look_at <= 0.0:
		_look_at = 1.0
		_burns = town_burns()
		_drop_fallen()
	if _force == "off":
		overcast = move_toward(overcast, closing, delta / DULL)
		return
	if _force == "quick":
		delta *= HASTE
	if _force != "on":
		left -= delta
		if raining and (left <= 0.0 or _burns):
			raining = false
			left = _gap()
		elif not raining and left <= 0.0:
			if _burns or (sky == TownSky.FAIR and _rng.randf() < DRY and _force != "quick"):
				left = _gap() * 0.5
			else:
				raining = true
				left = DULL + _length()
	var closed: float = SKIES[sky].closed if sky != TownSky.FAIR else 0.0
	overcast = move_toward(overcast, maxf(maxf(closed, closing), 1.0 if raining and sky != TownSky.SNOW else 0.0), delta / (DULL if raining or not _burns else FIRE_GO))
	if sky == TownSky.SNOW:
		_step_snow(delta)
		return
	if sky == TownSky.STORM:
		_step_lightning(delta)
	var fall := 1.0 if raining and overcast >= 0.7 else 0.0
	rain = move_toward(rain, fall, delta / (COME if fall > 0.0 else (FIRE_GO if _burns else GO)))
	wet = move_toward(wet, 1.0 if rain > 0.35 else 0.0, delta / (SOAK if rain > 0.35 else DRYING))


func _step_snow(delta: float) -> void:
	snow = move_toward(snow, 1.0 if raining else 0.0, delta / (COME if raining else (FIRE_GO if _burns else GO)))
	if TownSeason.now != TownSeason.WINTER:  # a winter's snow lies as long as the winter
		lies = move_toward(lies, 1.0 if snow > 0.35 else 0.0, delta / (LIE if snow > 0.35 else MELT))


## Lightning far off: the whole sky glows softly, once and fading, never quicker than LIGHTNING.x apart (a flicker hurts some eyes), and
## its thunder rolls in seconds later. No bolt is drawn: a bolt over the town is a god's.
func _step_lightning(delta: float) -> void:
	glow = move_toward(glow, 0.0, delta / GLOW)
	_bolt -= delta
	if _bolt <= 0.0:
		_bolt = _rng.randf_range(LIGHTNING.x, LIGHTNING.y)
		glow = 1.0
		_rolls.append(_rng.randf_range(THUNDER.x, THUNDER.y))
	for i in range(_rolls.size() - 1, -1, -1):
		_rolls[i] -= delta
		if _rolls[i] <= 0.0:
			_rolls.remove_at(i)
			thunders += 1


## Whether a building of this town burns now (Crowd.fires; none in a town with no crowd).
func town_burns() -> bool:
	if not is_instance_valid(town) or town.houses == null or not is_instance_valid(town.houses.crowd):
		return false
	var fires: FireManager = town.houses.crowd.fires
	return fires != null and not fires.fires.is_empty()


## A tree that came down sheds no more.
func _drop_fallen() -> void:
	var trees := 0
	for s in town._built:
		if is_instance_valid(s) and s.kind == Structure.Kind.TREE and not s.destroyed:
			trees += 1
	if trees != _trees and _trees >= 0:
		var spots := leaf_spots()
		for l in leaves:
			if is_instance_valid(l):
				l.from = spots
				l.queue_redraw()
	_trees = trees


## Hands the weather to what shows it: the grade (clouds, dull sky, streaks), the wet ground, the sunbeams and the cast shadows, which
## a covered sky takes away.
func _send() -> void:
	if is_instance_valid(grade):
		grade.mat.set_shader_parameter("cloud_drift", drift)
	var cloud := smoothstep(0.0, 1.0, maxf(overcast, wrath_cloud))
	var pour := maxf(rain, wrath_rain)
	var storm := maxf(_hard(), wrath_cloud)
	var shine := maxf(glow * glow, wrath_glow)
	var now: Array[float] = [cloud, pour, wet, snow, lies, shine, storm]
	if now == _sent:
		return
	_sent = now
	if is_instance_valid(grade):
		grade.mat.set_shader_parameter("overcast", cloud)
		grade.mat.set_shader_parameter("rain", pour)
		grade.mat.set_shader_parameter("storm", storm)
		grade.mat.set_shader_parameter("snow", snow)
		grade.mat.set_shader_parameter("glow", shine)
	RenderingServer.global_shader_parameter_set(SNOW_LIES, lies)
	RenderingServer.global_shader_parameter_set(SKY_SHUT, cloud)
	if is_instance_valid(ground_wet):
		ground_wet.visible = wet > 0.01 or lies > 0.01
		ground_wet.material.set_shader_parameter("lies", lies)
		ground_wet.material.set_shader_parameter("storm", storm)
		ground_wet.material.set_shader_parameter("wet", smoothstep(0.0, 1.0, wet))
		ground_wet.material.set_shader_parameter("rain", pour)
	for b in beams:
		if is_instance_valid(b):
			b.self_modulate.a = 1.0 - cloud
	for g in shadows:
		if is_instance_valid(g):
			g.modulate.a = 1.0 - 0.55 * cloud

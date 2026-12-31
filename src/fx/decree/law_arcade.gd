class_name LawArcade
extends Node2D
## The wall of the Closing Cage (shaders/law_arcade.gdshader): pillars, pointed arches, a band of burning letters, pinnacles, and at the end ribs
## over the top. It stands in the town: the ring is drawn in PIECES, each a child of the world's y-sorted layer at the place where its feet are, so
## houses and people in front of it hide it and those behind it are seen through it. One material for all of them, so a frame sets the ring's
## numbers once and moves the pieces. A look only: it takes nothing from the god's dice.

const SH := preload("res://shaders/law_arcade.gdshader")
const HEM := preload("res://shaders/law_hem.gdshader")
const PIECES := 48
## Its height without and with the pinnacles, px (the shader's TOP and SPIRE).
const TOP := 137.0
const HIGH := 176.0
## How far a piece reaches under its own middle, against its height over it.
const BELOW := 0.22
## The ribs grow in over the top between these two radii (ground units); how high they stand against the ring's half width, and at least.
const ROOF_FROM := 3.4
const ROOF_AT := 1.7
const ROOF := 0.62
const ROOF_LEAST := 44.0
## The blast at the end: how long, and how high (px).
const BLAST := 0.9
const BLAST_HIGH := 560.0

var mat: ShaderMaterial
var hem: QuadFx
var _pieces: Array[Piece] = []
var _blast := -1.0
var _mood := -1.0
## The ring the pieces were last laid round: its middle and its half width (px).
var _laid := Vector3(INF, INF, INF)


## One piece of it: a unit rectangle, stretched over its part of the ring.
class Piece extends Node2D:
	var no := 0

	func _draw() -> void:
		draw_rect(Rect2(-0.5, -1.0, 1.0, 1.0 + BELOW), Color(float(no) / 64.0, 0.0, 0.0, 1.0))


## Raise it for `fx`: its pieces go with the cast.
static func raise(fx: FxTimeline, at: Vector2, r: float) -> LawArcade:
	var w := LawArcade.new()
	w.mat = ShaderMaterial.new()
	w.mat.shader = SH
	w.mat.set_shader_parameter(&"sheet", LawCut.SHEET)
	var town: Node = fx.ctx.world if fx.ctx.world != null else fx.ctx.overhead_back
	for i in PIECES + 3:
		var p := Piece.new()
		p.no = i
		p.material = w.mat
		fx.track(p, town)
		w._pieces.append(p)
	w._pieces[PIECES + 2].visible = false
	w.hem = QuadFx.new().setup(HEM, Vector2.ONE)
	w.hem.z_index = 3
	DecreeParts.mark_water(w.hem)
	fx.track(w.hem, fx.ctx.ground)
	w.stand(at, r)
	return w


## How many bays stand in a ring of `r`, as law_bays.gdshaderinc counts them.
static func bays_at(r: float) -> int:
	var n := PIECES
	for k in 3:
		if TAU * r * FxParts.PX_PER_UNIT_MAJOR / float(n) < 44.0:
			n >>= 1
	return n


func tell(param: StringName, value: Variant) -> void:
	mat.set_shader_parameter(param, value)


## The ring stands round ground point `at` at radius `r`. The shader draws it to the pixel; the pieces reach well past what they show, so they
## are laid anew only when it has come a pixel closer, not every frame.
func stand(at: Vector2, r: float) -> void:
	var h := Vector2(r * 32.0 * sqrt(2.0), r * 16.0 * sqrt(2.0))
	var middle := Iso.ground_to_screen(at).round()
	tell(&"from", middle)
	tell(&"half_axes", h)
	var closed := clampf((ROOF_FROM - r) / (ROOF_FROM - ROOF_AT), 0.0, 1.0)
	var roof := maxf(h.x * ROOF, ROOF_LEAST)
	tell(&"closed", closed)
	tell(&"roof", roof)
	hem.position = at
	hem.scale = Vector2.ONE * (r + 2.6) * 2.0
	hem.set_param(&"from", middle)
	hem.set_param(&"round_px", h.x)
	if _laid.x == middle.x and _laid.y == middle.y and absf(_laid.z - h.x) < 1.0:
		return
	_laid = Vector3(middle.x, middle.y, h.x)
	var step := TAU / float(PIECES)
	for i in PIECES:
		var a := float(i) * step
		var p0 := Vector2(cos(a), sin(a)) * h
		var p1 := Vector2(cos(a + step), sin(a + step)) * h
		var tall := maxf(HIGH + absf(p1.y - p0.y) * 0.5, (absf(p1.y - p0.y) * 0.5 + 8.0) / BELOW)
		var piece := _pieces[i]
		piece.position = middle + (p0 + p1) * 0.5
		piece.scale = Vector2(absf(p1.x - p0.x) + 20.0, tall)
	for k in 2:
		var ribs := _pieces[PIECES + k]
		ribs.visible = closed > 0.0
		ribs.position = middle + Vector2(0.0, h.y + 1.0 if k == 0 else -h.y - 1.0)
		ribs.scale = Vector2(h.x * 2.0 + 12.0, TOP + roof + h.y * 2.0 + 50.0)


## A pillar of light goes up out of it: it stands in the middle, so the near wall is dark in front of it.
func blast() -> void:
	_blast = 0.0
	var h: Vector2 = mat.get_shader_parameter(&"half_axes")
	var p := _pieces[PIECES + 2]
	p.position = Vector2(mat.get_shader_parameter(&"from"))
	p.scale = Vector2(h.x * 3.6 + 16.0, BLAST_HIGH)
	p.visible = true


func _process(delta: float) -> void:
	# What the town's mood does to colours now, for the wall to hold its own against it (it changes over ten seconds).
	if absf(TownMood.heard_mood - _mood) > 0.02:
		_mood = TownMood.heard_mood
		var dials := TownMood.at_mood(_mood, TownLook.active == Town.Look.NIGHT)
		var light: Vector3 = dials.hi
		# Under a red sky it may turn a deeper gold; given back all its green, it would be lemon.
		light = light.lerp(Vector3.ONE * light.x, clampf((light.x - light.z) * 1.6, 0.0, 0.65))
		tell(&"mood", Vector4(light.x, light.y, light.z, dials.sat))
	if _blast < 0.0:
		return
	_blast += delta
	tell(&"blast", minf(_blast / BLAST, 1.0))
	if _blast >= BLAST:
		_blast = -1.0
		if is_instance_valid(_pieces[PIECES + 2]):
			_pieces[PIECES + 2].visible = false

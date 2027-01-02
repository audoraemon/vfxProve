class_name WarVolley
extends MultiMeshInstance2D
## Arrows and bolts one can follow (WarFight): each flies in an arc, points along its way, and has a small shadow on the ground under it. It is loosed before its blow falls and comes down with it
## (Person._take_aim). Each is written once, when it leaves the string; war_volley.gdshader flies it from its clock. For the eye alone. Ground points in, screen drawn (Iso).

const CAP := 192
## Ground units a second, and the shortest and the longest flight; one loosed with no time left before its blow flies QUICK.
const SPEED_ARROW := 11.0
const SPEED_BOLT := 17.0
const FLIGHT := Vector2(0.25, 0.9)
const QUICK := 0.22
## How high over the straight line, in screen pixels a unit of its way, and at most. One from the wall flies at half of it.
const ARC_ARROW := 7.5
const ARC_ARROW_MOST := 64.0
const ARC_BOLT := 1.8
const ARC_BOLT_MOST := 14.0
## From the hand, and to the breast.
const HAND := 11.0
const BREAST := 8.0
const ROUND := 64.0
## The sheet: an arrow's row and a bolt's, each in WAYS directions (the first to the right, then on round as the clock's hand goes).
const CELL := 16
const WAYS := 32
const LONG := Vector2i(12, 8)
const WOOD := Color("4a3426")
const WOOD_LIT := Color("8a6a48")
const HEAD := Color("e6ebf2")
const FLETCH := Color("efe7d6")
const SHADE := Color(0.06, 0.06, 0.10, 0.34)

static var _sheet: ImageTexture

var shade: MultiMeshInstance2D
## Told where each comes down, when it does: (from, to, kind).
var landed := Callable()
## By night every third arrow burns (ignite()); whether the one `landed` is told of now did.
var burning := false
var _burning_now := 0  # (how many of those in the air)
var last_burnt := false
var fire: MultiMeshInstance2D
var glow: MultiMeshInstance2D
var _serial := 0
var _clock := 0.0
var _head := 0
var _ends := PackedFloat32Array()
var _flying: Array[Dictionary] = []


func _init() -> void:
	name = "WarVolley"
	z_index = 1
	_ends.resize(CAP)
	if DisplayServer.get_name() == "headless":
		return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAP
	for i in CAP:
		multimesh.set_instance_custom_data(i, WarSparks.OVER)
	_dress(self, false)
	shade = MultiMeshInstance2D.new()
	shade.name = "shade"
	shade.multimesh = multimesh
	shade.z_as_relative = false
	shade.z_index = WarFieldArt.FLAT_Z + 2  # on the ground, under every figure
	_dress(shade, true)
	add_child(shade)


static func _dress(on: MultiMeshInstance2D, shadow: bool) -> void:
	on.texture = sheet()
	on.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/war/war_volley.gdshader")
	mat.set_shader_parameter(&"shadow", shadow)
	mat.set_shader_parameter(&"shade", SHADE)
	on.material = mat
	RenderingServer.canvas_item_set_custom_rect(on.get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))


## From now on every third arrow burns (WarNight.arrow_burns), and no bolt: a flame at its head, and a weak light under it in the towns' light map (null: none).
func ignite(pools: TownPools) -> void:
	burning = true
	if multimesh == null:
		return
	fire = _again(preload("res://src/game/war/war_volley_fire.gdshader"))
	add_child(fire)
	if pools != null:
		glow = _again(preload("res://src/game/war/war_volley_glow.gdshader"))
		pools.add_light(glow)


func _again(shader: Shader) -> MultiMeshInstance2D:
	var n := MultiMeshInstance2D.new()
	n.multimesh = multimesh
	var mat := ShaderMaterial.new()
	mat.shader = shader
	n.material = mat
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))
	return n


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(glow):
		if glow.is_inside_tree():
			glow.queue_free()
		else:
			glow.free()


## How many arrows that burn are in the air.
func burn() -> int:
	return _burning_now


## How long a shot over this way is in the air.
static func flight(from: Vector2, to: Vector2, kind: int) -> float:
	return clampf(from.distance_to(to) / (SPEED_BOLT if kind == WarShots.Kind.BOLT else SPEED_ARROW), FLIGHT.x, FLIGHT.y)


static func arc(from: Vector2, to: Vector2, kind: int, walled: bool) -> float:
	var far := from.distance_to(to)
	return (minf(far * ARC_BOLT, ARC_BOLT_MOST) if kind == WarShots.Kind.BOLT else minf(far * ARC_ARROW, ARC_ARROW_MOST)) * (0.5 if walled else 1.0)


## A shot leaves the string at `from` and comes down at `to` in `seconds`; the two ends are raised by `up_from` and `up_to` screen pixels (the wall walk).
func loose(from: Vector2, to: Vector2, kind: int, seconds: float, up_from := 0.0, up_to := 0.0) -> void:
	seconds = maxf(seconds, 0.05)
	var a := Iso.ground_to_screen(from) - Vector2(0.0, up_from + HAND)
	var way := Iso.ground_to_screen(to) - Vector2(0.0, up_to + BREAST) - a
	_ends[_head] = _clock + seconds
	var burns := false
	if burning and kind == WarShots.Kind.ARROW:
		_serial += 1
		burns = WarNight.arrow_burns(_serial)
	_flying.append({"from": from, "to": to, "kind": kind, "ends": _clock + seconds, "burns": burns})
	_burning_now += int(burns)
	if multimesh != null:
		multimesh.set_instance_transform_2d(_head, Transform2D(0.0, a.round()))
		multimesh.set_instance_color(_head, Color(way.x, way.y, up_from + HAND, up_to + BREAST))
		multimesh.set_instance_custom_data(_head, Color(fposmod(_clock, ROUND), seconds, arc(from, to, kind, up_from > 0.0), 1.0 if kind == WarShots.Kind.BOLT else (2.0 if burns else 0.0)))
	_head = (_head + 1) % CAP


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_clock += delta
	for i in range(_flying.size() - 1, -1, -1):
		var f := _flying[i]
		if _clock >= float(f.ends):
			_flying.remove_at(i)
			_burning_now -= int(f.burns)
			if landed.is_valid():
				last_burnt = f.burns
				landed.call(f.from, f.to, f.kind)
				last_burnt = false
	if multimesh == null:
		return
	# (the shader's clock goes round: a slot whose shot is over is wiped long before its time comes again)
	var k := Engine.get_process_frames() % CAP
	if _ends[k] > 0.0 and _clock > _ends[k]:
		_ends[k] = 0.0
		multimesh.set_instance_custom_data(k, WarSparks.OVER)
	var now := fposmod(_clock, ROUND)
	(material as ShaderMaterial).set_shader_parameter(&"clock", now)
	(shade.material as ShaderMaterial).set_shader_parameter(&"clock", now)
	if fire != null:
		fire.visible = _burning_now > 0
		if fire.visible:
			(fire.material as ShaderMaterial).set_shader_parameter(&"clock", now)
	if glow != null:
		glow.visible = _burning_now > 0
		if glow.visible:
			(glow.material as ShaderMaterial).set_shader_parameter(&"clock", now)


## How many are in the air.
func live() -> int:
	return _flying.size()


static func sheet() -> ImageTexture:
	if _sheet != null:
		return _sheet
	var img := Image.create_empty(CELL * WAYS, CELL * 2, false, Image.FORMAT_RGBA8)
	for bolt in 2:
		var long: int = LONG[bolt]
		for w in WAYS:
			var way := Vector2.from_angle(TAU * float(w) / float(WAYS))
			var mid := Vector2(w * CELL + CELL / 2, bolt * CELL + CELL / 2)
			var flat := absf(way.x) >= absf(way.y)
			for i in long:
				var s := float(i) - float(long - 1) * 0.5
				var p := Vector2i((mid + way * s).floor())
				var c := WOOD_LIT if i % 4 == 2 else WOOD
				if i >= long - 2:
					c = HEAD
				elif i < 3:
					c = FLETCH
					var beside := p + (Vector2i(0, 1) if flat else Vector2i(1, 0))
					if i < 2 and Rect2i(w * CELL, bolt * CELL, CELL, CELL).has_point(beside):
						img.set_pixelv(beside, FLETCH.darkened(0.25))
				img.set_pixelv(p, c)
	_sheet = ImageTexture.create_from_image(img)
	return _sheet

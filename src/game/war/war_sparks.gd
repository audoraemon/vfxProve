class_name WarSparks
extends MultiMeshInstance2D
## Blows one can read (WarFight): the streak of a blade, the line of a thrust, the glint where they meet, sparks off steel, splinters off a shield or a shaft. Each is written once, when the blow
## falls, for the moment the blade is down; war_sparks.gdshader shows it from its clock, so a melee of hundreds costs one draw and no work a frame. No random number is drawn: everything comes of a
## piece's serial. Over the figures. Ground points in, screen drawn (Iso).

enum Kind { STREAK, THRUST, GLINT, SPARK, CHIP }

const CAP := 800
## The longest that anything lives, with the wait before it.
const LIFE := 0.8
## The clock the shader reads goes round after this long, and a slot whose piece is over is wiped before that (WarDust says why).
const ROUND := 64.0
const SWEEP := 16.0
const OVER := Color(-1000.0, 1.0, 0.0, 0.0)
const STEEL := Color(0.93, 0.96, 1.0)
const HOT := Color(1.0, 0.97, 0.86)
const GOLD := Color(1.0, 0.82, 0.42)
const SHAFT := Color(0.50, 0.34, 0.21)
const BOARD := Color(0.84, 0.71, 0.45)
## The sheet: cells of CELL px in a row, a streak's three pictures, a thrust's two, the glint's two; all of them strike to the right (the shader turns them for the left).
const CELL := 40
const CELLS := 7
## How high over his feet a man's blade goes round, and where it meets the other.
const ARM_UP := 9.0
const MEET_UP := 9.0

static var _sheet: ImageTexture

var _born := PackedFloat32Array()
var _life := PackedFloat32Array()
var _head := 0
var _clock := 0.0
var _serial := 0
var _swept := 0
var _to_sweep := 0.0
## How many pieces were ever written (the tests read it).
var written := 0


func _init() -> void:
	name = "WarSparks"
	z_index = 2
	_born.resize(CAP)
	_life.resize(CAP)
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
		multimesh.set_instance_custom_data(i, OVER)
	texture = sheet()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/war/war_sparks.gdshader")
	material = mat
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))


## `by` has struck `foe` (ground points; the designs they wear): the streak now, and what flies where they meet once the blade is down. Says what the blow met, as it shows it (the ear hears the same).
func blow(by: Vector2, foe: Vector2, arm: WarFight.Arm, hit: WarFight.Hit, up := 0.0) -> WarFight.Hit:
	if arm == WarFight.Arm.NONE:
		return hit
	var a := Iso.ground_to_screen(by) - Vector2(0.0, up)
	var b := Iso.ground_to_screen(foe) - Vector2(0.0, up)
	var left := b.x < a.x
	if arm == WarFight.Arm.POINT:
		_put(Kind.THRUST, a.lerp(b, 0.5) - Vector2(0.0, ARM_UP - 1.0), left, STEEL, 0.10, WarFight.BLADE_DOWN - 0.05)
	else:
		_put(Kind.STREAK, a - Vector2(0.0, ARM_UP), left, STEEL, 0.15 if arm == WarFight.Arm.HEAVY else 0.13, WarFight.BLADE_DOWN - 0.05)
	var at := a.lerp(b, 0.66) - Vector2(0.0, MEET_UP)
	var n := 7 if arm == WarFight.Arm.HEAVY else 5
	if hit == WarFight.Hit.STEEL and _share(1) < 0.3:
		hit = WarFight.Hit.WOOD  # (the blade bites into the board instead)
	match hit:
		WarFight.Hit.STEEL:
			_put(Kind.GLINT, at, left, HOT, 0.10, WarFight.BLADE_DOWN)
			for k in n:
				_put(Kind.SPARK, at, left, HOT if k % 3 == 0 else GOLD, 0.20 + 0.16 * _share(2), WarFight.BLADE_DOWN)
		WarFight.Hit.WOOD:
			for k in n - 1:
				_put(Kind.CHIP, at, left, (SHAFT if k % 2 == 0 else BOARD).lightened(0.15 * _share(3)), 0.42 + 0.16 * _share(2), WarFight.BLADE_DOWN)
	return hit


## An arrow has struck a man at `to`, or a board: a few splinters.
func struck(to: Vector2, up := 0.0) -> void:
	for k in 2:
		_put(Kind.CHIP, Iso.ground_to_screen(to) - Vector2(0.0, MEET_UP + up), false, SHAFT.lightened(0.2 * _share(3)), 0.36, 0.0)


func _share(salt: int) -> float:
	return float(posmod((_serial + salt * 31) * 379 + salt * 7919, 1009)) / 1009.0


func _put(kind: Kind, at: Vector2, left: bool, tint: Color, life: float, wait: float) -> void:
	_serial += 1
	written += 1
	_born[_head] = _clock + wait
	_life[_head] = life
	if multimesh != null:
		multimesh.set_instance_transform_2d(_head, Transform2D(0.0, at.round()))
		multimesh.set_instance_color(_head, tint)
		multimesh.set_instance_custom_data(_head, Color(fposmod(_clock + wait, ROUND), life, float(posmod(_serial * 167, 997)) / 997.0, float(kind) + (0.5 if left else 0.0)))
	_head = (_head + 1) % CAP


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_clock += delta
	_to_sweep = minf(_to_sweep + delta / SWEEP * float(CAP), float(CAP))
	while _to_sweep >= 1.0:
		_to_sweep -= 1.0
		if _life[_swept] > 0.0 and _clock - _born[_swept] >= _life[_swept]:
			_life[_swept] = 0.0
			if multimesh != null:
				multimesh.set_instance_custom_data(_swept, OVER)
		_swept = (_swept + 1) % CAP
	if multimesh != null:
		(material as ShaderMaterial).set_shader_parameter("clock", fposmod(_clock, ROUND))


## How many pieces show now, those that still wait left out.
func live() -> int:
	var n := 0
	for i in CAP:
		n += int(_life[i] > 0.0 and _clock >= _born[i] and _clock - _born[i] < _life[i])
	return n


## The pictures, drawn once.
static func sheet() -> ImageTexture:
	if _sheet != null:
		return _sheet
	var img := Image.create_empty(CELL * CELLS, CELL, false, Image.FORMAT_RGBA8)
	var mid := Vector2(CELL, CELL) * 0.5
	for f in 3:  # a blade's way round: from behind the head over it and down before him; its tail goes first
		for j in 180:
			var u := float(j) / 179.0
			var from: float = [0.0, 0.34, 0.70][f]
			var to: float = [0.62, 1.0, 1.0][f]
			if u < from or u > to:
				continue
			var a := deg_to_rad(lerpf(-130.0, 40.0, u))
			var along := (u - from) / (to - from)
			var thick: float = [2.6, 3.0, 1.6][f] * sin(PI * minf(along * 0.9 + 0.1, 1.0))
			for w in int(ceilf(thick)):
				var r := 13.0 - float(w)
				var p := Vector2i((mid + Vector2(cos(a) * r, sin(a) * r * 0.85)).floor())
				var alpha := along * (0.95 if w == 0 else 0.5)
				if img.get_pixelv(p + Vector2i(f * CELL, 0)).a < alpha:
					img.set_pixelv(p + Vector2i(f * CELL, 0), Color(1.0, 1.0, 1.0, alpha))
	for f in 2:  # a thrust: a short line that thins out behind the point
		for j in 13 - f * 4:
			var p := Vector2i(mid) + Vector2i(6 - j, roundi((6.0 - float(j)) * 0.5))
			img.set_pixelv(p + Vector2i((3 + f) * CELL, 0), Color(1.0, 1.0, 1.0, (0.95 - 0.06 * float(j)) * (1.0 - 0.4 * float(f))))
	for f in 2:
		var c := Vector2i(mid) + Vector2i((5 + f) * CELL, 0)
		for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			img.set_pixelv(c + d * (1 + f * 2), Color(1.0, 1.0, 1.0, 1.0 - 0.35 * float(f)))
			if f == 0:
				img.set_pixelv(c + d * 2, Color.WHITE)
				img.set_pixelv(c + Vector2i(d.x + d.y, d.y - d.x) * 1, Color(1.0, 1.0, 1.0, 0.7))
	_sheet = ImageTexture.create_from_image(img)
	return _sheet

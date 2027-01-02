class_name WarArrows
extends MultiMeshInstance2D
## The arrows and bolts that missed: they stand in the War Field's ground, leaning the way they came, for the rest of the battle; where feet go over
## them they break and lie flat. The last CAP of them, in one draw. WarShots tells where each lands (through WarMoments). Look only; no random number.

const CAP := 300
## This share of what is loosed goes past its man and is found again, up to PAST ground units behind him and SIDE beside him.
const FOUND := 0.55
const PAST := 1.7
const SIDE := 0.8
## An arrow breaks once its spot was trodden this much more than when it came down.
const BREAKS := 0.12
const TICK := 0.5
## The picture: a row of cells, three ways to lean and two broken ones; then the same for bolts, which are shorter.
const CELL := 21
const LEANS: Array[Vector2i] = [Vector2i(3, -12), Vector2i(6, -11), Vector2i(9, -8)]
const WOOD := Color("3a2a22")
const FLETCH := Color("d9d0bd")
const FLETCH_DARK := Color("a89f8e")
const SHADE := Color(0.10, 0.08, 0.10, 0.45)

static var _sheet: ImageTexture

## [{at, way, bolt, lean, worn}], the oldest first to go.
var arrows: Array[Dictionary] = []
var _tread: WarTread
var _floor: WarFieldFloor
var _head := 0
var _serial := 0
var _wait := 0.0
var _look := 0


func setup(floor_node: WarFieldFloor, tread: WarTread) -> WarArrows:
	name = "WarArrows"
	z_index = WarFieldArt.FLAT_Z + 2  # in the ground, under every figure
	_floor = floor_node
	_tread = tread
	if DisplayServer.get_name() == "headless":
		return self
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, -1.0)
	multimesh = MultiMesh.new()
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAP
	multimesh.visible_instance_count = 0
	texture = sheet()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/war/war_arrows.gdshader")
	material = mat
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))
	return self


## A shot from `from` came down at `to` (ground points). Gives where it stands now, or INF when it is not found again.
func land(from: Vector2, to: Vector2, bolt: bool) -> Vector2:
	_serial += 1
	if _share(1) >= FOUND:
		return Vector2.INF
	var way := (to - from).normalized()
	var at := to + way * (0.35 + PAST * _share(2)) + way.orthogonal() * (SIDE * (_share(3) * 2.0 - 1.0))
	if not _soft(at):
		return Vector2.INF
	var a := {"at": at, "way": way, "bolt": bolt, "lean": _serial % LEANS.size(), "worn": _tread.at(at) if _tread != null else 0.0}
	if arrows.size() < CAP:
		arrows.append(a)
		_show(arrows.size() - 1)
	else:
		arrows[_head] = a
		_show(_head)
		_head = (_head + 1) % CAP
	return at


## Whether an arrow can stand at `at`: on the field before the wall, in earth or grass.
func _soft(at: Vector2) -> bool:
	if not WarField.MAP.has_point(at) or at.x > WarFieldFloor.WALL_X - 0.6 or WarLand.wet(at):
		return false
	return _floor == null or _floor.zones == null or _floor.dry(at) > 0.0


func _share(salt: int) -> float:
	return float(posmod(_serial * 379 + salt * 7919 + (_serial / 7) * 131, 1009)) / 1009.0


func _show(i: int) -> void:
	if multimesh == null:
		return
	var a := arrows[i]
	var s := Iso.ground_to_screen(a.at).round()
	var back := Iso.ground_to_screen(-(a.way as Vector2))  # (the feathers point back to the archer)
	multimesh.set_instance_transform_2d(i, Transform2D(Vector2(CELL if back.x >= 0.0 else -CELL, 0.0), Vector2(0.0, CELL), s + Vector2(0.5, 0.5 - float(CELL) * 0.5 + 2.0)))
	multimesh.set_instance_custom_data(i, Color(float(a.lean) + (5.0 if a.bolt else 0.0), 0.0, 0.0, 0.0))
	multimesh.visible_instance_count = arrows.size()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _tread == null or arrows.is_empty():
		return
	_wait = TICK
	tread_on()


## Looks at a quarter of the arrows: those that feet went over break.
func tread_on() -> void:
	_look = (_look + 1) % 4
	for i in range(_look, arrows.size(), 4):
		var a := arrows[i]
		if int(a.lean) < LEANS.size() and _tread.at(a.at) > float(a.worn) + BREAKS:
			a.lean = LEANS.size() + i % 2
			_show(i)


## How many stand, and how many lie broken.
func counts() -> Vector2i:
	var broken := 0
	for a in arrows:
		broken += int(int(a.lean) >= LEANS.size())
	return Vector2i(arrows.size() - broken, broken)


## The ten pictures, drawn once: the foot in the middle of the third row from below, feathers to the right.
static func sheet() -> ImageTexture:
	if _sheet != null:
		return _sheet
	var img := Image.create(CELL * 10, CELL, false, Image.FORMAT_RGBA8)
	for bolt in 2:
		for k in 5:
			var foot := Vector2i((bolt * 5 + k) * CELL + CELL / 2, CELL - 3)
			var tip := LEANS[k] if k < LEANS.size() else (Vector2i(9, -3) if k == 3 else Vector2i(8, 1))
			if bolt == 1:
				tip = Vector2i((Vector2(tip) * 0.7).round())
			if k < LEANS.size():
				for x in range(1, 7):
					img.set_pixelv(foot + Vector2i(x, 1), SHADE)
			var n := maxi(absi(tip.x), absi(tip.y))
			for i in n + 1:
				if k == 3 and i == 4:
					continue  # (snapped in the middle)
				var p := foot + Vector2i((Vector2(tip) * float(i) / float(n)).round())
				var feathers := i >= n - 3
				img.set_pixelv(p, FLETCH if feathers else WOOD)
				if feathers and i < n:
					img.set_pixelv(p + Vector2i(1, 0) if absi(tip.y) > absi(tip.x) else p + Vector2i(0, 1), FLETCH_DARK)
	_sheet = ImageTexture.create_from_image(img)
	return _sheet

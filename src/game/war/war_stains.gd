class_name WarStains
extends MultiMeshInstance2D
## Blood on the Crusade's field (WarFight; the user's choice, 2027-01-01: a little): one dark stain under each man whom a blade or an arrow killed. It spreads slowly and stays. Written once; its
## shader spreads it from the clock. On the ground, under the bodies; none in the river, on the wall or over a hole. For the eye alone.

const CAP := 900
const SPREADS := 6.0
## The sheet: SHAPES stains in a row, each pixel's red the share of the time it takes the blood to reach it.
const SHAPES := 6
const CELL := Vector2i(15, 7)
const BLOOD := Color("561a14")
const RIM := Color("40130f")
const DENSE := 0.55
## So many are looked at a tick when the ground gives way somewhere.
const LOOKS := 90

static var _sheet: ImageTexture

var _at := PackedVector2Array()
var _head := 0
var _count := 0
var _clock := 0.0
var _dry_at := 0.0
var _look := 0


func _init() -> void:
	name = "WarStains"
	_at.resize(CAP)
	_at.fill(Vector2.INF)
	if DisplayServer.get_name() == "headless":
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(CELL)
	multimesh = MultiMesh.new()
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAP
	multimesh.visible_instance_count = 0
	texture = sheet()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/war/war_stains.gdshader")
	mat.set_shader_parameter("blood", Color(BLOOD, DENSE))
	mat.set_shader_parameter("rim", Color(RIM, DENSE))
	material = mat
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))


## A man fell at the ground point `at`, or a rider with his horse (`big`).
func add(at: Vector2, big := false) -> void:
	var h := absi(hash(Vector2i((at * 16.0).round())))
	_at[_head] = at
	if multimesh != null:
		var k := 1.0 if big else 0.55 + 0.12 * float(h % 4)
		var feet := Iso.ground_to_screen(at) + Vector2(float(h / 7 % 7) - 3.0, float(h / 49 % 3) - 2.0)
		multimesh.set_instance_transform_2d(_head, Transform2D(Vector2(-1.0 if h & 1 == 1 else 1.0, 0.0), Vector2(0.0, 1.0), feet.round()))
		multimesh.set_instance_custom_data(_head, Color(_clock + 0.5, k, float(h % SHAPES), 1.0))
	_head = (_head + 1) % CAP
	_count = mini(_count + 1, CAP)
	_dry_at = _clock + SPREADS + 0.6
	if multimesh != null:
		multimesh.visible_instance_count = _count


func count() -> int:
	var n := 0
	for at in _at:
		n += int(at != Vector2.INF)
	return n


## Where `gone` says the ground has fallen away, the stain went with it: a part of them is asked about each time.
func sink(gone: Callable) -> void:
	for k in mini(LOOKS, _count):
		_look = (_look + 1) % _count
		if _at[_look] != Vector2.INF and gone.call(_at[_look]):
			_at[_look] = Vector2.INF
			if multimesh != null:
				multimesh.set_instance_custom_data(_look, Color(0.0, 0.0, 0.0, 0.0))


func _process(delta: float) -> void:
	_clock += delta
	if multimesh != null and _clock < _dry_at:
		(material as ShaderMaterial).set_shader_parameter("clock", _clock)


static func sheet() -> ImageTexture:
	if _sheet != null:
		return _sheet
	var img := Image.create_empty(CELL.x * SHAPES, CELL.y, false, Image.FORMAT_RGBA8)
	for s in SHAPES:
		for y in CELL.y:
			for x in CELL.x:
				var d := Vector2((float(x) + 0.5 - CELL.x * 0.5) / (CELL.x * 0.5), (float(y) + 0.5 - CELL.y * 0.5) / (CELL.y * 0.5))
				var a := d.angle()
				var far := d.length() * (1.25 + 0.20 * sin(a * 3.0 + float(s) * 1.9) + 0.14 * sin(a * 5.0 + float(s) * 3.7) + 0.08 * sin(a * 9.0 + float(s)))
				if far < 1.0:
					img.set_pixel(s * CELL.x + x, y, Color(far, 0.0, 0.0, 1.0))
	_sheet = ImageTexture.create_from_image(img)
	return _sheet

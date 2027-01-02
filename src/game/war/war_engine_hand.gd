class_name WarEngineHand
extends Node2D
## One of the men at a siege engine who are only drawn (WarEngineBody): he pushes while it rolls and rests while it stands, falls when the crew he stands for loses a man, and runs when the engine is lost.
## Nobody can strike him, and he counts for nothing.

const DESIGN := "crusader_footman"
const COMES := 0.8
const RUNS := 2.6
const LIES := 26.0

static var _pushes := PeopleArt.ANIMS.find(&"push")
static var _rests := PeopleArt.ANIMS.find(&"idle")

var _k := 0
## What he wears, and how many pictures the move `_of` (its index and the way he faces) has in it.
var _look := ""
var _n := 1
var _of := -1
var _t := 0.0
var _anim := 0
var _face := 0
var _in := 0.0
var _seen := -1
## How high over the ground he still is (px), and how fast he falls.
var _high := 0.0
var _drop := 0.0
## What became of him: &"" at work, &"falls", &"runs".
var fate := &""
## The light on him once he has left the engine (it lit him till then).
var _lit := Color.WHITE


func setup(k: int) -> WarEngineHand:
	_k = k
	_look = PeopleArt.look_name(DESIGN, k * 7 + 2)
	name = "Hand%d" % k
	_t = float(k) * 0.37
	material = WarPalette.material()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modulate.a = 0.0
	return self


## He stands at `at` (whole px from the engine's foot), pushing if it is `rolling`.
func stand(at: Vector2, left: bool, rolling: bool, delta: float) -> void:
	if at != position:
		position = at
	_face = PeopleArt.Facing.SW if left else PeopleArt.Facing.SE
	_anim = _pushes if rolling else _rests
	_t += delta
	if _in < COMES:
		_in += delta
		modulate.a = clampf(_in / COMES, 0.0, 1.0)
	_show()


## He falls where he is, and lies on the field `world` a while.
func fall(world: Node, lights: LightField = null) -> void:
	_go(world, &"falls", &"death", lights)
	z_index = -1 if _high <= 0.0 else 0


## He falls from the top of the tower, `high` px to the ground.
func plunge(world: Node, high: float, lights: LightField = null) -> void:
	_high = high
	position.y += high
	fall(world, lights)


## He runs from the lost engine, back the way it came.
func run_off(world: Node, left: bool, lights: LightField = null) -> void:
	_face = PeopleArt.Facing.NE if left else PeopleArt.Facing.NW
	_go(world, &"runs", &"run", lights)


func _go(world: Node, how: StringName, clip: StringName, lights: LightField) -> void:
	fate = how
	_t = 0.0
	_anim = PeopleArt.ANIMS.find(clip)
	add_to_group(WarEngineBody.LEFT)
	var old := get_parent()
	if old != null and world != null:
		var at := global_position
		old.remove_child(self)
		world.add_child(self)
		global_position = at
	if lights != null:
		_lit = DummyEnemy.lit(lights.sample(Iso.screen_to_ground(position)), lights.ambient, lights.tint)
	modulate = Color(_lit, 1.0)
	_show()


func _ready() -> void:
	set_process(fate != &"")  # (at work the engine's body moves him: stand())


func _process(delta: float) -> void:
	if _high > 0.0:
		_drop += 260.0 * delta
		_high = maxf(_high - _drop * delta, 0.0)
		if _high <= 0.0:
			z_index = -1
		queue_redraw()
	_t += delta
	if fate == &"runs":
		position += Vector2(34.0 if _face == PeopleArt.Facing.NE else -34.0, -17.0) * delta * (1.0 + 0.12 * float(_k))
		modulate.a = clampf((RUNS - _t) / 0.8, 0.0, 1.0)
		if _t >= RUNS:
			queue_free()
	else:
		modulate.a = clampf((LIES - _t) / 4.0, 0.0, 1.0)
		if _t >= LIES:
			queue_free()
	_show()


func _frame() -> int:
	var row := _anim * 4 + _face
	if row != _of:
		_of = row
		_n = PeopleArt.info(_worn())[4][row]
	var f := int(_t * PeopleArt.FPS_AT[_anim])
	return mini(f, _n - 1) if fate == &"falls" else f % _n


func _show() -> void:
	var now := (_frame() * 32 + _anim) * 4 + _face
	if now != _seen:
		_seen = now
		queue_redraw()


func _draw() -> void:
	draw_man(self, _worn(), _anim, _face, _frame(), Vector2(0.0, -roundf(_high)))


func _worn() -> String:
	return _look


## A figure of `design` with its feet at `at`: frame `frame` of the move `anim` (PeopleArt.ANIMS), and the shadow under him unless he lies.
static func draw_man(ci: CanvasItem, design: String, anim: int, face: int, frame: int, at: Vector2, shaded := true) -> void:
	if not PeopleArt.has(design):
		return
	var info := PeopleArt.info(design)
	var row := anim * 4 + face
	if shaded and PeopleArt.ANIMS[anim] != &"death":
		var under := PeopleArt.under(info, row, Rect2(-4, -1, 9, 2))
		var shadow := Person.foot_shadow(Rect2(under.position + at, under.size), DummyEnemy.COL_SHADOW)
		ci.draw_texture_rect_region(info[8][0], shadow[0], info[8][1], shadow[1], false, false)
	var c: Vector2 = info[3]
	ci.draw_texture_rect_region(info[6], PeopleArt.dst(info, at), Rect2((info[0] as Vector2) + Vector2(float(frame) * c.x, float(info[9][row]) * c.y), c), Color.WHITE, false, false)

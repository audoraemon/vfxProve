class_name WarDust
extends Node2D
const BPX158 := preload("res://src/core/bench_prof.gd")
## The dust a marching column kicks up (Crusade War polish round, lane F): soft puffs at the rear of every squad that is on the march or charging,
## in one ring buffer of CAP puffs drawn by one `_draw` a frame (one texture, so one batch), under the figures. Nothing is allocated per frame and no
## random number is drawn: a puff's drift comes from its serial. Ground points in, screen drawn (Iso).

const CAP := 96
const LIFE := 1.3
## A squad leaves a puff this often (seconds); a charge or a mounted squad twice as often.
const EMIT := 0.24
const RISE_PX := 9.0
const GROW_PX := 12.0
const START_PX := 7.0
const ALPHA := 0.34
## The dust of a dry day and of a night field.
const DAY_DUST := Color(0.8, 0.7, 0.54)
const NIGHT_DUST := Color(0.5, 0.52, 0.62)

static var _tex: ImageTexture

var colour := DAY_DUST
var _pos := PackedVector2Array()
var _born := PackedFloat32Array()
var _size := PackedFloat32Array()
var _head := 0
var _count := 0
var _clock := 0.0
var _serial := 0
## squad -> the clock second of its next puff.
var _next := {}
var _d: CrusadeDirector
## How many times the layer has drawn (a test pins one call a frame).
var draws := 0


func _init() -> void:
	_pos.resize(CAP)
	_born.resize(CAP)
	_size.resize(CAP)


func setup(d: CrusadeDirector, night: bool) -> WarDust:
	_d = d
	colour = NIGHT_DUST if night else DAY_DUST
	return self


## A shared soft round puff, made once.
static func texture() -> ImageTexture:
	if _tex == null:
		var n := 24
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var c := (float(n) - 1.0) * 0.5
		for y in n:
			for x in n:
				var r := Vector2(float(x) - c, float(y) - c).length() / c
				var a := clampf(1.0 - r, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
		_tex = ImageTexture.create_from_image(img)
	return _tex


## A puff at ground point `at`, `big` for a charge's or a rider's.
func add(at: Vector2, big := false) -> void:
	_serial += 1
	var jitter := Vector2(float(posmod(_serial * 37, 11)) - 5.0, float(posmod(_serial * 53, 7)) - 3.0) * 0.12
	_pos[_head] = at + jitter
	_born[_head] = _clock
	_size[_head] = START_PX * (1.5 if big else 1.0)
	_head = (_head + 1) % CAP
	_count = mini(_count + 1, CAP)
	queue_redraw()


## Age the puffs and let each marching squad leave its trail.
func step(delta: float) -> void:
	_clock += delta
	if _d != null:
		for list: Array in [_d.halcyon, _d.ours]:
			for sq: WarSquad in list:
				if _clock < float(_next.get(sq, 0.0)):
					continue  # (its next puff is not due: where it would rise is not asked, a walk down a column's trail; Crusade War 4 A5. This skip holds only while dust_point() is a pure read, with no side effect: one added there would stop when no puff is due.)
				var at := sq.dust_point()
				if at == Vector2.INF:
					continue
				var charge := sq.current_order == WarSquad.Order.CHARGE or sq.mounted()
				_next[sq] = _clock + (EMIT * 0.5 if charge else EMIT)
				add(at, charge)
	if _any_live():
		queue_redraw()


func _process(delta: float) -> void:
	var t__ := BPX158.begin()
	_process__raw(delta)
	BPX158.add(&"p:war_dust", t__)


func _process__raw(delta: float) -> void:
	step(delta)


## Whether any puff is alive now (live() > 0, stopping at the first: asked every frame; Crusade War 4 A5).
func _any_live() -> bool:
	for i in _count:
		if _clock - _born[i] < LIFE:
			return true
	return false


## How many puffs are alive now.
func live() -> int:
	var n := 0
	for i in _count:
		if _clock - _born[i] < LIFE:
			n += 1
	return n


func _draw() -> void:
	var t__ := BPX158.begin()
	_draw__raw()
	BPX158.add(&"d:war_dust", t__)
	BPX158.count(&"nd:war_dust")


func _draw__raw() -> void:
	draws += 1
	var tex := texture()
	for i in _count:
		var age := (_clock - _born[i]) / LIFE
		if age >= 1.0:
			continue
		var s := _size[i] + GROW_PX * age
		var centre := Iso.ground_to_screen(_pos[i]) + Vector2(0.0, -2.0 - RISE_PX * age)
		var a := ALPHA * pow(1.0 - age, 1.5)
		draw_texture_rect(tex, Rect2(centre - Vector2(s, s * 0.7) * 0.5, Vector2(s, s * 0.7)), false, Color(colour.r, colour.g, colour.b, a))

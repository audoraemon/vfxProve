class_name GroundMarks
extends Node2D
## What blows and fires leave on the paving: soot whose joints still glow, cool, and stay dark for a while before they fade. One node on the
## ground layer draws them all from one sheet (FireArt), so a hundred marks are one draw call. A look only: nothing asks it anything, and it never
## draws the god's random numbers. Battlefield.clear_effects() clears it.

const NAME := "GroundMarks"
## When a mark goes from hot to glowing, to embers, to cold (seconds), how long it then stays, and its fading, in STEPS.
const COOLS := [0.7, 2.0, 4.6]
const STAYS := 45.0
const FADES := 12.0
const STEPS := 6
## The oldest gives way to a new one past this many.
const MOST := 90

var _marks: Array[Dictionary] = []


static func of(ctx: FxContext) -> GroundMarks:
	var had := ctx.ground.get_node_or_null(NAME) as GroundMarks
	if had != null:
		return had
	var m := GroundMarks.new()
	m.name = NAME
	m.z_index = 1
	m.transform = Iso.BASIS.affine_inverse()  # the ground layer's own children are in ground units: this one draws in px
	ctx.ground.add_child(m)
	return m


## A mark `radius` (ground units) wide at `at`, chosen by the place itself; `heat` 0-1: how hot it is at first.
func add(at: Vector2, radius: float, heat := 1.0, alpha := 1.0) -> void:
	var pick := fposmod(at.x * 0.731 + at.y * 1.377, 1.0)
	if _marks.size() >= MOST:
		_marks.pop_front()
	_marks.append({"at": Iso.ground_to_screen(at).round(), "frames": FireArt.frames_of("soots", radius * FxParts.PX_PER_UNIT_MAJOR, pick),
		"age": (1.0 - heat) * float(COOLS[2]), "alpha": alpha, "shown": -1})
	set_process(true)
	queue_redraw()


func clear() -> void:
	_marks.clear()
	queue_redraw()


func count() -> int:
	return _marks.size()


## The picture a mark of this age shows (0-3), and past that its steps of fading; -1 when it is gone.
static func look_at_age(age: float) -> int:
	for i in COOLS.size():
		if age < float(COOLS[i]):
			return i
	var over := age - float(COOLS[-1]) - STAYS
	if over < 0.0:
		return COOLS.size()
	var step := int(over / FADES * STEPS) + 1
	return COOLS.size() + step if step < STEPS else -1


func _process(delta: float) -> void:
	var changed := false
	for i in range(_marks.size() - 1, -1, -1):
		var m := _marks[i]
		m.age += delta
		var now := look_at_age(m.age)
		if now < 0:
			_marks.remove_at(i)
			changed = true
		elif now != m.shown:
			m.shown = now
			changed = true
	if changed:
		queue_redraw()
	if _marks.is_empty():
		set_process(false)


func _draw() -> void:
	for m in _marks:
		var now := look_at_age(m.age)
		if now >= 0:
			var frames: Array[PackedVector2Array] = m.frames
			var gone := float(maxi(now - COOLS.size(), 0)) / STEPS
			FireArt.draw(self, frames[mini(now, frames.size() - 1)], m.at, Color(1, 1, 1, m.alpha * (1.0 - gone)))

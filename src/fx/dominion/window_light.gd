class_name WindowLight
extends RefCounted
## Dominion's sign: sunlight that falls on the ground as through a church window, and its shafts in the dusty air over it. Two quads that ask the
## same window (tools/dev/fx_sheets/windows.py): the light and the shade on the paving, and the shafts, which come down the way the towns' own
## shadows fall. A look only: nothing here draws from the god's dice, and no light the crowd or the war asks about is new (glow() is the old
## pulse, unseen).

enum Kind { ROSE, WHEEL, MEDALLION, ROUNDELS, CLOISTER, HALL, SMALL, QUARRIES }

const SH_GROUND := preload("res://shaders/window_light.gdshader")
const SH_SHAFTS := preload("res://shaders/window_shafts.gdshader")
const PANES := preload("res://assets/fx/windows.png")
## Glass, in the sheet's order: straw, honey, amber, rose, clear, blue.
const GOLD := [Color(1.0, 0.86, 0.56), Color(1.0, 0.74, 0.36), Color(1.0, 0.57, 0.22), Color(0.95, 0.40, 0.27), Color(1.0, 0.94, 0.78), Color(0.46, 0.62, 0.95)]
## Pale daylight through bottle glass.
const PALE := [Color(0.80, 0.90, 1.0), Color(0.66, 0.80, 0.98), Color(0.60, 0.82, 0.86), Color(0.72, 0.70, 0.96), Color(0.94, 0.98, 1.0), Color(0.50, 0.66, 1.0)]
const BLOOD := [Color(0.98, 0.26, 0.16), Color(0.86, 0.16, 0.12), Color(1.0, 0.40, 0.18), Color(0.70, 0.08, 0.14), Color(1.0, 0.56, 0.38), Color(0.55, 0.10, 0.26)]
## Winter light through grey glass, before it dies (Anathema).
const COLD := [Color(0.74, 0.74, 0.88), Color(0.58, 0.57, 0.78), Color(0.50, 0.45, 0.72), Color(0.62, 0.38, 0.62), Color(0.84, 0.86, 0.96), Color(0.38, 0.43, 0.74)]
## The ground quad over the window's own size: room for the shade's torn edge.
const MARGIN := 1.18
## px a shaft goes across and down the screen for each px the light falls.
const FALL := Vector2(0.5, 1.24)

var fx: FxTimeline
var ground: QuadFx
var air: QuadFx


## A window's light on the ground at `at`, `half` ground units to each side, its shafts `tall` px high (0: none). It is dark until its "reveal" is
## driven to 1.
static func fall(owner: FxTimeline, at: Vector2, half: Vector2, kind: Kind, glass: Array = GOLD, tall := 220.0) -> WindowLight:
	var w := WindowLight.new()
	w.fx = owner
	var night := by_night()
	w.ground = FxParts.quad(owner, SH_GROUND, half * 2.0 * MARGIN, owner.ctx.ground)
	w.ground.z_index = 3
	w.ground.set_param("margin", MARGIN)
	w.ground.set_param("shade", 0.16 if night else 0.34)
	w.ground.set_param("bright", 1.75 if night else 1.0)  # (the night's own tone lies over the ground and takes most of it back)
	w.ground.set_param("most", 0.56 if night else 0.76)
	if tall > 0.0:
		var foot := Vector2(half.x * 45.255, half.x * 22.627) if half.x == half.y else Vector2((half.x + half.y) * 32.0, (half.x + half.y) * 16.0)
		var up := FALL * tall
		var size := (foot * 2.0 + up).ceil()
		var middle := (foot + up).ceil()
		w.air = FxParts.quad(owner, SH_SHAFTS, size, owner.ctx.overhead, middle / size)
		w.air.z_index = 5
		w.air.set_param("size_px", size)
		w.air.set_param("middle", middle)
		w.air.set_param("tall", tall)
		w.air.set_param("shade", 0.05 if night else 0.16)
		w.air.set_param("bright", 1.3 if night else 1.0)
	w.put("panes", PANES)
	w.put("panes_flat", PANES)
	w.put("window", int(kind))
	w.put("glass", PackedColorArray(glass))
	w.put("half_size", half)
	w.put("reveal", 0.0)
	w.move(at)
	return w


## Sets a parameter of the light and of its shafts.
func put(param: StringName, value: Variant) -> void:
	if is_instance_valid(ground):
		ground.set_param(param, value)
	if is_instance_valid(air):
		air.set_param(param, value)


## Drives one of both.
func drive(param: StringName, from: Variant, to: Variant, seconds: float, delay := 0.0, trans := Tween.TRANS_LINEAR, ease_type := Tween.EASE_IN_OUT) -> void:
	if is_instance_valid(ground):
		ground.tween_param(param, from, to, seconds, delay, trans, ease_type)
	if is_instance_valid(air):
		air.tween_param(param, from, to, seconds, delay, trans, ease_type)


func move(at: Vector2) -> void:
	if is_instance_valid(ground):
		ground.position = at
	if is_instance_valid(air):
		air.position = Iso.ground_to_screen(at).round()


## A cloud draws over it `delay` seconds from now, and it is gone `seconds` later.
func close(seconds: float, delay := 0.0) -> void:
	drive("shut", 0.0, 1.0, seconds, delay, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	for q: QuadFx in [ground, air]:
		if is_instance_valid(q):
			q.life = q.age + delay + seconds + 0.05


## Call it with glow(), for the same time: by night a registered light lifts the town's darkness from the ground it falls on, so the window's own
## answer to that darkness must give way as long as it burns, or every pane turns white.
func give_way(seconds: float) -> void:
	if not by_night():
		return
	if is_instance_valid(ground):
		ground.tween_param("bright", 1.3, 1.75, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
		ground.tween_param("most", 0.50, 0.56, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	if is_instance_valid(air):
		air.tween_param("bright", 1.0, 1.3, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)


## What the walls and the people take of a blow of light: the pulse of light the powers always gave them (DominionParts.pulse()), without its pool on
## the ground, for the window is that pool now.
static func glow(owner: FxTimeline, at: Vector2, radius: float, color: Color, strength := 0.7, seconds := 1.2) -> void:
	var l := FxParts.ground_light(owner, at, radius, color, strength)
	l.visible = false
	l.tween_param("intensity", strength, 0.0, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	l.life = seconds + 0.05


## Whether the town stands in its night, where a little light goes far.
static func by_night() -> bool:
	return TownLook.active == Town.Look.NIGHT


## A short ray on each one the power takes: add() them.
static func rays(owner: FxTimeline) -> Rays:
	var r := Rays.new()
	r.z_index = 5
	owner.track(r, owner.ctx.overhead)
	return r


## A short ray of sun on each one the power takes: it falls, stands a moment and thins out. All of them are one draw call.
class Rays extends Node2D:
	const LIFE := 1.1
	const TALL := 58
	const WIDE := 11
	static var _tex: ImageTexture
	## [person, colour, born]
	var _on: Array = []
	var _clock := 0.0

	func _init() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func add(who: Person, color: Color) -> void:
		_on.append([who, color, _clock])

	func _process(delta: float) -> void:
		_clock += delta
		if not _on.is_empty():
			_on = _on.filter(func(r: Array) -> bool: return _clock - float(r[2]) < LIFE and is_instance_valid(r[0]))
			queue_redraw()

	## The ray and its spot on the ground, white, in hard tones; its foot is the picture's middle at TALL px down.
	static func picture() -> ImageTexture:
		if _tex != null:
			return _tex
		var lean := int(TALL * 0.5 / 1.24)
		var img := Image.create(lean + WIDE * 2, TALL + 7, false, Image.FORMAT_RGBA8)
		for y in TALL:
			var mid := float(lean) * float(y) / TALL + WIDE * 0.5
			var up := float(y) / TALL
			for x in img.get_width():
				var d := absf(float(x) + 0.5 - mid) / (WIDE * 0.5)
				if d < 1.0:
					var v := (1.0 - d * d) * up * up * (0.72 + 0.28 * sin(float(x) - mid * 0.99))
					img.set_pixel(x, y, Color(1, 1, 1, floorf(v * 5.0 + 0.4) / 5.0 * 0.55))
		var c := Vector2(float(lean) + WIDE * 0.5, TALL)
		for y in range(TALL - 6, TALL + 7):
			for x in img.get_width():
				var r := Vector2((float(x) + 0.5 - c.x) / 11.0, (float(y) + 0.5 - c.y) / 5.5).length()
				if r < 1.0:
					var was := img.get_pixel(x, y).a
					img.set_pixel(x, y, Color(1, 1, 1, maxf(was, floorf((1.0 - r) * 4.0 + 0.7) / 4.0 * 0.6)))
		_tex = ImageTexture.create_from_image(img)
		return _tex

	func _draw() -> void:
		var tex := picture()
		var foot := Vector2(floorf(TALL * 0.5 / 1.24) + WIDE * 0.5, TALL).floor()
		for r: Array in _on:
			if not is_instance_valid(r[0]):
				continue
			var k := (_clock - float(r[2])) / LIFE
			var a := floorf(minf(k / 0.12, (1.0 - k) / 0.55) * 5.0 + 0.5) / 5.0
			if a > 0.0:
				draw_texture(tex, (r[0] as Person).foot_px().round() - foot, Color(r[1], minf(a, 1.0)))

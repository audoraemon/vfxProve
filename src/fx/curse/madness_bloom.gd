class_name MadnessBloomFx
extends FxTimeline
## Madness Bloom (Disorder): a small circle of RADIUS. Everyone in it catches a madness that starts at SEED and grows
## on its own (MadnessManager: Uneasy, Disturbed, Unstable, Broken; the crowd steps it), unless they resist. Nothing
## happens to them now: the cast is almost nothing to see -- small dark flowers push out of the paving's joints, open, breathe
## out and wither -- and unsettles the town only by its book entry's "alarm". The chaos comes later, and the alarm with it. The cast
## locks the other slots for 0.8 s.

const RADIUS := 1.5
const SEED := 0.02
## A dog or cat in the circle goes mad ANIMAL_DELAY seconds after the cast, for ANIMAL_RAGE seconds.
const ANIMAL_DELAY := 1.5
const ANIMAL_RAGE := 18.0
const DUSK := [Color("3a1838"), Color("6a2a58"), Color("a04060"), Color(0.2, 0.05, 0.15, 0.5)]
const DUSK_LIGHT := Color(0.45, 0.15, 0.35)

## Who caught it.
var afflicted: Array[Person] = []
var resisted := 0


## Who it would take at `at`: everyone living in the circle, out in the open, not yet mad.
static func victims_at(field: EnemyField, at: Vector2, r := RADIUS) -> Array[Person]:
	var out: Array[Person] = []
	for e in field.in_radius(at, r):
		var p := e as Person
		if p != null and not p.inside and not p.statuses.has(MadnessManager.STATUS):
			out.append(p)
	return out


## This cast's circle and starting madness at its ability level (RADIUS and SEED at level 1).
var lv_radius := RADIUS
var lv_seed := SEED


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "madness", "RADIUS", RADIUS))
	lv_seed = float(PowerBook.stat(extra, "madness", "SEED", SEED))
	duration = 1.8
	busy = 0.8
	for p in victims_at(ctx.field, origin, lv_radius):
		if MadnessManager.resists(p, ctx.rng):
			resisted += 1
			continue
		p.statuses[MadnessManager.STATUS] = lv_seed
		afflicted.append(p)
	if PowerBook.twist_at(extra, "madness") and ctx.crowd != null and ctx.crowd.madness != null:
		for p in afflicted:
			ctx.crowd.madness.direct(p)  # Directed Frenzy: the seeds frenzy at Broken, on the nearest soldier first
	# Dogs and cats in the circle turn on whoever is near once the madness has had a moment (AnimalPack).
	at(ANIMAL_DELAY, func() -> void: AnimalPack.cast(ctx, origin, lv_radius, Animal.Spell.ATTACK, ANIMAL_RAGE))
	ctx.play(&"q_madness", origin)
	if not afflicted.is_empty():
		# The seed taking, heard once at the middle of those who caught it, after the cast's breath.
		var mid := Vector2.ZERO
		for p in afflicted:
			mid += p.ground_pos
		mid /= float(afflicted.size())
		at(0.6, func() -> void: ctx.play(&"md_seed", mid))
	if ctx.impact == null or not is_inside_tree():
		return
	var sp := Iso.ground_to_screen(origin)
	var flowers := Flowers.new()
	flowers.place(origin, lv_radius)
	flowers.z_index = 5
	track(flowers, ctx.ground)
	var haze := FxParts.heat_haze(self, sp, FxParts.particle_radius(lv_radius), 1.2)
	haze.set_param("speed", 1.5)
	haze.tween_param("strength", 1.2, 0.0, 1.4, 0.3)
	haze.life = 1.75
	var dusk := FxParts.ground_light(self, origin, lv_radius * 1.2, DUSK_LIGHT, 0.5)
	dusk.tween_param("intensity", 0.5, 0.0, 1.5)
	var motes := FxParts.particles(self, ctx.overhead, sp, PixelParticles.Shape.SQUARE, DUSK)
	motes.drag = 0.6
	motes.gravity = -12.0
	motes.burst(26, {"radius": FxParts.particle_radius(lv_radius), "speed": Vector2(10, 30), "dir": PixelParticles.Dir.INWARD,
		"alt": Vector2(0, 10), "alt_speed": Vector2(2, 10), "life": Vector2(0.7, 1.3), "size": Vector2(1, 2)})


## The bloom itself: small night flowers out of the paving's joints, each at its own moment. They live as long as the cast (1.8 s).
class Flowers extends Node2D:
	## How it grows, a picture a step: shoot, bud, half open, open, drooping, withered. Drawn from the foot up; the letters are INK's.
	const STEPS := [
		["   s   ", "   s   "],
		["   p   ", "  pPd  ", "   s   ", "   s   ", "  ls   ", "   s   "],
		["  P P  ", "  PpPd ", "  ppPd ", "   dd  ", "   s   ", "  ls   ", "   sl  "],
		[" PP PP ", " PpPpPd", "  Phypd", " PpyhPd", " Pp ppd", "  d s  ", "   s   ", " lls   ", "   sll "],
		["  PPd  ", " PpyPpd", " pd hpd", " d   dd", "   s d ", "   s   ", " lls   ", "   sl  "],
		["   d   ", "  ddd  ", " d  dd ", "    s  ", "   s   ", "  lsl  "],
	]
	const INK := {"s": Color("35482c"), "l": Color("5a7044"), "d": Color("32143a"), "p": Color("702a62"), "P": Color("b44c84"),
		"h": Color("f08a80"), "y": Color("ffd88a")}
	const STEP_AT := [0.0, 0.14, 0.30, 0.46, 1.05, 1.32]
	const COUNT := 17
	## One picture of a step on the sheet, px.
	const CELL := Vector2i(7, 9)
	## Every step in a row, the mirrored ones in a second row. Made once: seventeen flowers pixel by pixel are three hundred rectangles a frame.
	static var _sheet: ImageTexture = null
	## [px from the middle, when it starts, mirrored]
	var _plants: Array = []
	var _t := 0.0

	func place(at: Vector2, radius: float) -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		transform = Iso.BASIS.affine_inverse()
		position = Iso.BASIS.affine_inverse() * Iso.ground_to_screen(at).round()
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(at)
		for i in COUNT:
			# Spread like seeds in a sunflower, so they fill the circle and never stand in rows.
			var r := radius * 0.94 * sqrt((float(i) + 0.5) / COUNT)
			var p := Vector2.from_angle(float(i) * 2.39996 + dice.randf_range(-0.25, 0.25)) * r
			_plants.append([Iso.ground_to_screen(p).round(), 0.22 * r / radius + dice.randf_range(0.0, 0.12), dice.randf() < 0.5])
		_plants.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)

	static func sheet() -> ImageTexture:
		if _sheet == null:
			var img := Image.create_empty(CELL.x * STEPS.size(), CELL.y * 2, false, Image.FORMAT_RGBA8)
			for step in STEPS.size():
				var rows: Array = STEPS[step]
				for y in rows.size():
					var row: String = rows[y]
					for x in row.length():
						if row[x] == " ":
							continue
						var foot := CELL.y - rows.size() + y
						img.set_pixel(step * CELL.x + x, foot, INK[row[x]])
						img.set_pixel(step * CELL.x + CELL.x - 1 - x, CELL.y + foot, INK[row[x]])
			_sheet = ImageTexture.create_from_image(img)
		return _sheet

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var a := clampf((1.74 - _t) / 0.25, 0.0, 1.0)
		var steps: Array[int] = []
		for plant: Array in _plants:
			var since := _t - float(plant[1])
			var step := -1
			for i in STEP_AT.size():
				if since >= STEP_AT[i]:
					step = i
			steps.append(step)
			# It stands on the ground: its shade falls to the lower right. All shades first, so the flowers go out in one draw call.
			if step >= 0:
				draw_rect(Rect2(plant[0] as Vector2, Vector2(mini(step + 2, 5), 1)), Color(0.04, 0.02, 0.05, 0.42 * a))
		for i in _plants.size():
			if steps[i] < 0:
				continue
			var cell := Rect2(Vector2(steps[i] * CELL.x, CELL.y if _plants[i][2] else 0), CELL)
			draw_texture_rect_region(sheet(), Rect2((_plants[i][0] as Vector2) + Vector2(-3, -CELL.y), CELL), cell, Color(1, 1, 1, a))

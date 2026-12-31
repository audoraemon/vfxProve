class_name DiscordFx
extends FxTimeline
## Discord (v0.06): a small eddy of dust, straw and scraps turns once round the aim, and every citizen within DISCORD_R forgets what it was doing for
## DISCORD_TIME (Person.confuse()) -- clergy step out of the rite's ring, the bellkeeper drops the climb, engineers
## down tools, fire crews leave the fire, evacuees stop in the queue and wander. Then they pick up again. No danger and
## no alarm; soldiers lose theirs as citizens do (v0.11.1) and go back to their posts. The cast locks the other slots for 0.6 s.

const DISCORD_R := 1.2
const DISCORD_TIME := 15.0
## Tangled Threads (level 5): for TANGLE_TIME seconds after the cast, every TANGLE_EVERY seconds, anyone within TANGLE_R of a person this cast confused
## who is still confused is confused for the full forgetting too. The caught pass nothing on.
const TANGLE_TIME := 5.0
const TANGLE_EVERY := 0.1
const TANGLE_R := 1.0
## The least gap between two of the caught heard losing their thought (sound only).
const FORGET_GAP := 0.5
const SWIRL := [Color(0.80, 0.74, 0.70, 0.8), Color(0.66, 0.58, 0.60, 0.7), Color(0.48, 0.41, 0.47, 0.6), Color(0.32, 0.27, 0.34, 0.4)]


## Who it would take at `at`: the living within reach, soldiers too.
static func taken(field: EnemyField, at: Vector2, r := DISCORD_R) -> Array[Person]:
	var out: Array[Person] = []
	for e in field.in_radius(at, r):
		var p := e as Person
		if p != null and not p.resists_mind() and not p.inside:
			out.append(p)
	return out


## This cast's circle and forgetting at its ability level (DISCORD_R and DISCORD_TIME at level 1).
var lv_discord_r := DISCORD_R
var lv_discord_time := DISCORD_TIME
## Tangled Threads: those the cast itself confused, those the threads caught since, and when the threads last ran.
var confused: Array[Person] = []
var caught := {}
var _tangle := false
var _last_scan := 0.0
## Tangled Threads: when the next one caught may be heard losing his thought (ds_forget, at most every FORGET_GAP s).
var _next_forget := 0.0


func _build() -> void:
	lv_discord_r = float(PowerBook.stat(extra, "discord", "DISCORD_R", DISCORD_R))
	lv_discord_time = float(PowerBook.stat(extra, "discord", "DISCORD_TIME", DISCORD_TIME))
	duration = 1.2
	busy = 0.6
	ctx.play(&"q_discord", origin)
	var swirl := FxParts.particles(self, ctx.overhead, Iso.ground_to_screen(origin), PixelParticles.Shape.SQUARE, SWIRL)
	swirl.drag = 0.6
	swirl.gravity = -30.0
	swirl.burst(28, {"radius": 26.0, "speed": Vector2(20, 40), "dir": PixelParticles.Dir.INWARD, "alt": Vector2(4, 18),
		"alt_speed": Vector2(4, 16), "life": Vector2(0.5, 0.9), "size": Vector2(1, 2)})
	var eddy := Eddy.new()
	eddy.place(origin, lv_discord_r)
	eddy.z_index = 4
	track(eddy, ctx.overhead)
	# Confuses at once, in the cast's own frame -- before Rules.cast_made reaches the missions: The Informer's contacts read "confused with their
	# full DISCORD_TIME left" at that signal (InformerDirector._speaks_to()). A delay here would silently kill that route.
	confused = taken(ctx.field, origin, lv_discord_r)
	for p in confused:
		p.confuse(lv_discord_time)
	if not confused.is_empty():
		# Their thoughts lost, heard once at the middle of them a moment after the swirl.
		var mid := Vector2.ZERO
		for p in confused:
			mid += p.ground_pos
		mid /= float(confused.size())
		at(0.35, func() -> void: ctx.play(&"ds_forget", mid))
		_next_forget = 0.35 + FORGET_GAP
	if PowerBook.twist_at(extra, "discord"):
		_tangle = true
		duration = TANGLE_TIME + 0.2


func _fx_process(_delta: float) -> void:
	if not _tangle or t >= TANGLE_TIME or t - _last_scan < TANGLE_EVERY - 0.0001:
		return
	_last_scan = t
	for src in confused:
		if not is_instance_valid(src) or src.mind != Person.Mind.CONFUSED:
			continue
		for p in taken(ctx.field, src.ground_pos, TANGLE_R):
			if p in confused or caught.has(p):
				continue
			p.confuse(lv_discord_time)
			caught[p] = true
			if t >= _next_forget:
				_next_forget = t + FORGET_GAP
				ctx.play(&"ds_forget", p.ground_pos, -3.0)


## The eddy: what lies about in a street, taken up, carried once round and dropped. Straw and scraps turn as they fly, dust runs under them; a few
## of the scraps are violet, the power's own colour. It lasts 1.2 s.
class Eddy extends Node2D:
	const LASTS := 1.2
	const STRAW := [Color("e2c878"), Color("b8964e"), Color("7c6236")]
	const CLOTH := [Color("d8cfc0"), Color("a89c8c"), Color("b486d8"), Color("7c50a4"), Color("8c6a4a")]
	## [first angle, share of the radius, how high (px), when it is taken up, kind (0 straw, 1 scrap, 2 dust), colour, turn]
	var _bits: Array = []
	var _r := 40.0
	var _t := 0.0

	func place(at: Vector2, radius: float) -> void:
		position = Iso.ground_to_screen(at).round()
		_r = radius * 45.255
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(at) + 7
		for i in 92:
			var kind := 0 if i < 28 else (1 if i < 52 else 2)
			var share := sqrt(dice.randf_range(0.10, 1.0))
			_bits.append([dice.randf() * TAU, share, dice.randf_range(5.0, 30.0) * (1.25 - share * 0.75) if kind < 2 else dice.randf_range(0.0, 5.0),
				dice.randf_range(0.0, 0.16), kind, STRAW[dice.randi() % 3] if kind == 0 else CLOTH[dice.randi() % 5], dice.randf() * TAU])

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# The dust the wind sweeps over the stones: three streaks that wind round the place.
		var show := floorf(clampf(minf(_t / 0.2, (LASTS - _t) / 0.45), 0.0, 1.0) * 4.0) / 4.0
		for arm in 3:
			for n in 26:
				var far := float(n) / 26.0
				var ang := TAU * float(arm) / 3.0 + _t * 6.4 - far * 2.6
				var p := Vector2(cos(ang), sin(ang) * 0.5) * _r * (0.30 + 0.72 * far)
				draw_rect(Rect2(p.round(), Vector2(3 - int(far * 2.0), 1)), Color(0.90, 0.84, 0.77, 0.55 * show * (1.0 - far)))
		# All straws go down in one line call at the end: a line between two rectangles costs a draw call each time.
		var straws := PackedVector2Array()
		var straw_cols := PackedColorArray()
		var tips: Array[Rect2] = []
		var tip_cols: Array[Color] = []
		for b: Array in _bits:
			var k := (_t - float(b[3])) / (LASTS - 0.18)
			if k <= 0.0 or k >= 1.0:
				continue
			# Up and round fast, then slower, then down; the inner ones turn faster.
			var turn := (1.0 - (1.0 - k) * (1.0 - k)) * TAU * (1.35 - 0.55 * float(b[1]))
			var ang := float(b[0]) + turn
			var r := _r * float(b[1]) * (0.72 + 0.28 * k)
			var foot := Vector2(cos(ang) * r, sin(ang) * r * 0.5)
			var up := float(b[2]) * sin(minf(k * 1.25, 1.0) * PI)
			var at := (foot + Vector2(0, -up)).round()
			var a := floorf(minf(minf(k / 0.12, (1.0 - k) / 0.22), 1.0) * 4.0 + 0.5) / 4.0
			if int(b[4]) == 2 and PuffArt.on():
				PuffArt.draw_puff(self, at, 3.5 + 3.5 * k, fposmod(float(b[6]), 1.0), k, Color(0.74, 0.67, 0.62, 0.42 * a))
				continue
			draw_rect(Rect2(foot.round(), Vector2(2, 1)), Color(0.05, 0.03, 0.06, 0.30 * a))
			var col: Color = b[5]
			var spin := float(b[6]) + turn * 2.6
			if int(b[4]) == 0:
				# A straw: three or four px along the way it flies, lit at its upper end.
				var way := Vector2(cos(spin), sin(spin) * 0.7) * 2.8
				straws.append(at - way)
				straws.append(at + way)
				straw_cols.append(Color(col, a))
				tips.append(Rect2((at - way if way.y > 0.0 else at + way).round(), Vector2.ONE))
				tip_cols.append(Color(col.lightened(0.35), a))
			else:
				# A scrap: broad, then on its edge, then broad again.
				var broad := absf(cos(spin))
				var size := Vector2(4 if broad > 0.7 else (3 if broad > 0.35 else 1), 3 if broad > 0.35 else 4)
				draw_rect(Rect2(at, size), Color(col if cos(spin) > 0.0 else col.darkened(0.28), a))
				draw_rect(Rect2(at, Vector2(size.x, 1)), Color(col.lightened(0.18), a))
		if not straws.is_empty():
			draw_multiline_colors(straws, straw_cols, 1.0)
			for i in tips.size():
				draw_rect(tips[i], tip_cols[i])

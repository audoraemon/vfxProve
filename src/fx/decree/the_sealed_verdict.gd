class_name SealedFx
extends FxTimeline
## The Sealed Verdict (Decree, Tier V; spec 5.10; the Judge's death verdict, a law that holds once written): a district
## of RADIUS round the click is written into the brass ledger. Only the player sees it: everything before the stroke is
## drawn on the god's overlay (ctx.overhead) -- its circle, cut like every law of the Judge's, with a letter for each second that goes dark as
## it is spent, an hourglass in its middle, the ledger page inside it inking a tally of the souls inside, and over the last DUSK seconds
## the light going out of the district while a bronze bell comes down on its chain over its middle. The town sees nothing -- the cast is quiet
## (no alarm, no danger, no fright), no law is laid for its choices to ask, nobody is marked -- and goes on, walking in and out.
## At COUNTDOWN the bell strikes once (q_sealed_hit), a great seal stamps down on the middle, and everyone inside at that
## moment dies in that one frame, where he stands, without a cry (kill kind verdict, a quiet death:
## DeathVoices.QUIET_KINDS):
##   out of doors  every living person standing within RADIUS (soldiers and inquisitors too);
##   sheltering    everyone sheltering in a house whose place (its middle, where they stand) lies inside: a house inside
##                 the circle is inside. They are brought out at its door and die there, for the town to find;
##   at home       one kept indoors for the night (NightRules) whose place lies inside dies at home.
## Whoever another system holds indoors -- a director's charge "untouchable until brought out", the trapped under rubble
## (RescueManager), those aboard the ferry -- is that system's to keep, and is passed by; so are hounds and other Visitors
## (the verdict is on people). After the stroke the bodies are found like any other dead (Crowd._on_killed: the alarm, an
## incident, the investigation); the verdict is carried out once, and whoever walks in afterwards lives. Cut short before
## the stroke (end_now: an act of the night ends), it is never carried out. Who dies is where each stands at the stroke,
## never a roll, and nothing in its look is rolled either. Once a descent (PowerBook cooldown 999).

const RADIUS := 10.0
const COUNTDOWN := 30.0
const KIND := &"verdict"
## The quill writes the district into the ledger; the other slots wait this long.
const WRITE := 0.6
## The ledger's circle fades out after the stroke (look only).
const FADE := 1.5
## Over the last seconds the circle beats with each one (look only).
const TOLL_FROM := 10.0
## At most this many of the dead get a gilt line from the seal and a soul rising from them (look only; the rest fall
## just the same).
const FLECKS := 24
## Over the last DUSK seconds the district darkens and the bell comes down over its middle (look only).
const DUSK := 5.0
## The seal's fall onto the middle, ending at the stroke (look only).
const DROP := 0.12
## The seal burnt into the ground fades over BURN after the stroke; the effect lasts until it has (look only).
const BURN := 4.0
## The ledger page counts the souls inside this often (look only).
const TALLY_EVERY := 0.5

## Whether the bell has struck (the verdict is carried out), and how many it took.
var struck := false
var dead := 0
var _ledger: Ledger
var _next_tally := 0.0
## Level 5, The Ledger Remembers (DL14): the instance ids of everyone whose ground position lay inside the district at any step
## of the countdown (one frame counts); at the bell each listed one still alive dies by verdict wherever he is.
var _twist := false
var _listed := {}
## The countdown heard (sound only): the last whole second ticked, whether the bell has begun to come down, and its voice.
var _last_tick := -1
var _dusk_heard := false
var _dusk: Node


func _finish() -> void:
	_listed.clear()
	_hush_dusk()
	super._finish()


func _exit_tree() -> void:
	_listed.clear()
	_hush_dusk()
	super._exit_tree()


## Cut short before the stroke: the bell's coming down is not heard to the end.
func _hush_dusk() -> void:
	if not struck and _dusk != null and is_instance_valid(_dusk) and _dusk.get_meta(&"cue", &"") == &"sv_dusk":
		ctx.fade_out(_dusk, 0.3)
	_dusk = null


## Seconds until the stroke (0 once it has struck).
func left() -> float:
	return maxf(lv_countdown - t, 0.0)


## This cast's numbers at its ability level (the consts at level 1). The circle is the level's RADIUS times the share of it the aim's
## mouse wheel sized it to (extra "area", Targeting.wheel_area(); whole when not given).
var lv_radius := RADIUS
var lv_countdown := COUNTDOWN


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "sealed", "RADIUS", RADIUS)) * float(extra.get("area", 1.0))
	lv_countdown = float(PowerBook.stat(extra, "sealed", "COUNTDOWN", COUNTDOWN))
	_twist = PowerBook.twist_at(extra, "sealed")
	duration = lv_countdown + BURN
	busy = WRITE
	at(lv_countdown, _stroke)
	ctx.play(&"q_sealed", origin)
	if not DominionParts.staged(self):
		return
	_ledger = Ledger.new()
	_ledger.fx = self
	# The circle and the hourglass lie in the paving itself, under the houses.
	_ledger.cut = DecreeParts.engrave(self, origin, lv_radius, LawCut.Sign.HOURGLASS, minf(1.7, lv_radius * 0.3), WRITE)
	_ledger.position = Iso.ground_to_screen(origin).round()
	_ledger.z_index = 3
	track(_ledger, ctx.overhead)


## The ledger page's tally, counted every TALLY_EVERY until the stroke (only when it is drawn).
func _fx_process(_delta: float) -> void:
	if not struck and not finished:
		_count_down()
	if _twist and not struck and not finished:
		# One query a step, a set of ids: no scan of the town; quiet (no alarm, fright or on_cast).
		for e in ctx.field.in_radius(origin, lv_radius):
			if e is Person:
				_listed[e.get_instance_id()] = true
		# Those sheltering in a house of the district are out of the field: found as the bell finds them, a few buildings only.
		for house in shelters_at(ctx.crowd, origin, lv_radius):
			for v in ctx.crowd.shelters.shelters[house].inside:
				if is_instance_valid(v) and v is Person:
					_listed[(v as Person).get_instance_id()] = true
	if _ledger == null or struck or t < _next_tally:
		return
	_next_tally = t + TALLY_EVERY
	_ledger.souls = souls_at(ctx.crowd, ctx.field, origin, lv_radius)


## The last TOLL_FROM seconds heard: a heavy tick on each whole second left, louder toward the stroke; and once, DUSK seconds
## out, the bell lowered over the district (sv_dusk, which ends just short of the stroke). Sound only.
func _count_down() -> void:
	var sec := ceili(left())
	if sec >= 1 and sec <= int(TOLL_FROM) and sec != _last_tick:
		_last_tick = sec
		var tick_db := -6.0 * float(sec - 1) / (TOLL_FROM - 1.0)
		ctx.play(&"sv_tick", origin, tick_db)
	if not _dusk_heard and left() <= DUSK and lv_countdown > DUSK:
		_dusk_heard = true
		_dusk = ctx.play(&"sv_dusk", origin)


## Everyone the verdict takes at `at`, but those sheltering (their houses are found by shelters_at()): every living person
## out of doors within RADIUS, then those kept at home for the night whose place lies inside; nearest first, a tie to the
## earlier instance.
static func doomed_at(crowd: Crowd, field: EnemyField, at: Vector2, r := RADIUS) -> Array[Person]:
	var out: Array[Person] = []
	for e in field.in_radius(at, r):
		var p := e as Person
		if p != null and p.is_alive() and not p.inside:
			out.append(p)
	if crowd != null:
		for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
			for p in group:
				if is_instance_valid(p) and p.is_alive() and p.inside and p.night_indoors \
						and p.ground_pos.distance_squared_to(at) <= r * r:
					out.append(p)
	out.sort_custom(func(a: Person, b: Person) -> bool:
		var da := a.ground_pos.distance_squared_to(at)
		var db := b.ground_pos.distance_squared_to(at)
		return da < db if da != db else a.get_instance_id() < b.get_instance_id())
	return out


## The shelters with people in them whose place lies within RADIUS of `at`, in the town's order.
static func shelters_at(crowd: Crowd, at: Vector2, r := RADIUS) -> Array[Structure]:
	var out: Array[Structure] = []
	if crowd == null or crowd.shelters == null:
		return out
	for s: Structure in crowd.shelters.shelters:
		if is_instance_valid(s) and crowd.shelters.occupants(s) > 0 and s.center().distance_squared_to(at) <= r * r:
			out.append(s)
	return out


## How many the verdict would take if the bell struck now: those doomed_at() and everyone sheltering in shelters_at().
static func souls_at(crowd: Crowd, field: EnemyField, at: Vector2, r := RADIUS) -> int:
	var n := doomed_at(crowd, field, at, r).size()
	for s in shelters_at(crowd, at, r):
		n += crowd.shelters.occupants(s)
	return n


## The bell strikes once: everyone inside dies in this frame. Who is taken is settled before the first falls, so the town's
## reaction to one death never changes who else dies.
func _stroke() -> void:
	if struck:
		return
	struck = true
	ctx.play(&"q_sealed_hit", origin)
	var doomed := doomed_at(ctx.crowd, ctx.field, origin, lv_radius)
	for s in shelters_at(ctx.crowd, origin, lv_radius):
		doomed.append_array(ctx.crowd.shelters.throw_out_of(s, 0.0))  # brought out at the door, where the body is found
	var listed: Array[Person] = []
	var taken := {}
	for p in doomed:
		taken[p.get_instance_id()] = true
	if _twist:
		var ids := _listed.keys()
		ids.sort()
		for id in ids:
			var o := instance_from_id(id)  # null for one freed since
			if o != null and is_instance_valid(o) and o is Person and (o as Person).is_alive() and not taken.has(id):
				listed.append(o)
		_listed.clear()
	doomed.append_array(listed)
	var staged := _ledger != null and DominionParts.staged(self)
	for p in doomed:
		if p.inside and ctx.crowd.shelters != null:
			ctx.crowd.shelters.release(p)  # a listed one sheltering elsewhere is let out first, as the base game does
		var at_g := p.ground_pos
		if not ctx.field.kill(p, KIND, at_g):
			continue
		dead += 1
		if staged and dead <= FLECKS:
			_ledger.taken(Iso.ground_to_screen(at_g))
			if not p.inside:
				DecreeParts.chip_off(self, at_g, 3, 6.0)
	if not staged:
		return
	_ledger.souls = dead
	DecreeParts.dust_ring(self, origin, 3.4, 54, Vector2(3, 6))
	var glow := FxParts.bloom(self, _ledger.position, 110.0, DecreeParts.GILT, 1.6, 0.6)
	glow.tween_param("intensity", 1.6, 0.0, 0.6, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	glow.life = 0.65
	if ctx.flash.is_valid():
		ctx.flash.call(Color(1.0, 0.9, 0.6, 0.3), 0.25)
	if ctx.shake != null:
		ctx.shake.add_trauma(0.3)
	# What the stamp leaves: its face pressed into the paving, glowing, then cold.
	var brand := LawCut.lay(self, origin, 1.62, LawCut.Sign.HOURGLASS, 0.95, 0.01)
	brand.set_param(&"band", 0.36)
	brand.z_index = 4
	_ledger.stamped(brand)
	var cracks := Cracks.new()
	cracks.fx = self
	cracks.position = Vector2.ZERO
	cracks.z_index = 2
	cracks.lay(origin, _ledger.dead_at())
	cracks.add_to_group(SolarisPit.GROUP)
	ctx.ground.add_child(cracks)


## How much of the ledger's circle shows: written in over WRITE, whole until the stroke, gone over FADE after it.
func shown() -> float:
	if t < lv_countdown:
		return clampf(t / WRITE, 0.0, 1.0)
	return clampf(1.0 - (t - lv_countdown) / FADE, 0.0, 1.0)


## How dark the district is drawn: none until the last DUSK seconds, deepening to the stroke, lifted just after it.
func dusk() -> float:
	if t < lv_countdown:
		var k := clampf((t - (lv_countdown - DUSK)) / DUSK, 0.0, 1.0)
		return k * k * (3.0 - 2.0 * k)
	return clampf(1.0 - (t - lv_countdown) / 0.8, 0.0, 1.0)


## The ledger's entry, drawn for the player alone on the god's overlay: the circle of the law (LawCut, laid over the roofs), with a letter for
## each of the COUNTDOWN seconds, from its far side round, each going dark as its second is spent; over the middle the seconds left, on a leaf of
## parchment; and inside the circle, east of the middle, the ledger's page, where a tally of the souls inside is inked in as it changes. Over the
## last TOLL_FROM seconds the light in the cut beats with each one; over the last DUSK it grows dark and a bronze bell is let down on its chain
## over the middle, swinging. At the stroke the bell is gone, and the great seal falls (DROP) on the middle, stands a moment and is drawn up; a
## breath leaves each of the dead it took (FLECKS at most). Its shapes are laid out once; the texts are made only when they change.
class Ledger extends Node2D:
	const MARKS := 30  # one letter a second: COUNTDOWN
	## One letter a second of this cast's countdown (MARKS at level 1).
	var _letters: LawArt.Layer
	var _over: LawArt.Layer
	var marks := MARKS
	const SIZE := 20
	## The tally page: where it hangs inside the circle, east of its middle (PAGE_IN of the way to the rim, so it stays
	## on screen at play zoom), its size, and the most marks it holds.
	const PAGE_IN := 0.5
	const PAGE_SIZE := Vector2(128, 100)
	## The page's words, as big as the seconds' (the town is played zoomed out: Mission.PLAY_ZOOM).
	const PAGE_TEXT := 20
	const TALLY_MAX := 40
	## Marks inked per second as the tally changes.
	const INK_RATE := 10.0
	## Where the ring on the bell's crown starts and where it stops, px over the middle; its lip hangs 60 px lower.
	const BELL_FROM := -420.0
	const BELL_TO := -92.0
	## How high the great seal falls from; how long it stands on the ground, and how long it takes to be drawn up.
	const SEAL_FALL := 140.0
	const SEAL_STANDS := 0.45
	const SEAL_LIFTS := 0.5
	## A breath rises this high over this long.
	const WISP_UP := 72.0
	const WISP_LIFE := 2.6
	const BREATH := Color(1.0, 0.95, 0.82)

	var fx: SealedFx
	## The souls inside, as last counted (the dead taken, once struck).
	var souls := 0
	const TRACE := 0.30
	## The law in the paving; and a faint trace of its circle over the roofs, so that how far it reaches is seen behind them too.
	var cut: LawCut
	var _trace: LawCut
	var _dark: QuadFx
	var _brand: LawCut
	var _tally := PackedVector2Array()
	## The dead the seal reaches (FLECKS at most), in this node's pixels.
	var _dead := PackedVector2Array()
	var _page_at := Vector2.ZERO
	var _inked := 0.0
	var _secs := -1
	var _text := ""
	var _w := 0.0
	var _count := -1
	var _count_text := ""
	var _count_w := 0.0
	var _head := ""

	## The ground circle of RADIUS's half width and half height on screen.
	static func half_axes(r := RADIUS) -> Vector2:
		return Vector2(r * 32.0 * sqrt(2.0), r * 16.0 * sqrt(2.0))

	func _ready() -> void:
		_letters = LawArt.layer(self, _draw_words, true)
		_over = LawArt.layer(self, _draw_over)
		var h := half_axes(fx.lv_radius)
		marks = ceili(fx.lv_countdown)
		_dark = QuadFx.new()
		_dark.setup(preload("res://shaders/verdict_dusk.gdshader"), h * 2.0 + Vector2(4.0, 4.0))
		_dark.set_param(&"from", position)
		_dark.set_param(&"half_axes", h)
		_dark.show_behind_parent = true
		_dark.visible = false
		add_child(_dark)
		_trace = LawCut.lay(fx, fx.origin, fx.lv_radius, LawCut.Sign.HOURGLASS, 0.0, WRITE, fx.ctx.overhead)
		_trace.z_index = z_index - 1
		_trace.set_param(&"fade", TRACE)
		for c: LawCut in [cut, _trace]:
			c.set_param(&"letters", float(marks))
			# As broad as the letters have room to be.
			c.set_param(&"band", clampf(TAU * fx.lv_radius / float(marks) / 1.5, 0.4, 1.25))
		_page_at = Vector2(h.x * PAGE_IN, -PAGE_SIZE.y * 0.5).round()
		# Groups of five, four groups a row: four strokes and one across them.
		for m in TALLY_MAX:
			@warning_ignore("integer_division")
			var g := m / 5
			var j := m % 5
			@warning_ignore("integer_division")
			var o := _page_at + Vector2(14.0 + float(g % 4) * 27.0, 40.0 + float(g / 4) * 28.0)
			if j < 4:
				_tally.append_array(PackedVector2Array([o + Vector2(j * 5.0, 0.0), o + Vector2(j * 5.0 - 1.0, 17.0)]))
			else:
				_tally.append_array(PackedVector2Array([o + Vector2(-3.0, 14.0), o + Vector2(18.0, 3.0)]))

	## One of the dead, at `screen` (a screen point), for a rising breath.
	func taken(screen: Vector2) -> void:
		_dead.append(screen - position)

	## The trace over the roofs goes with the ledger; the cut in the paving goes cold and stays a while.
	func _exit_tree() -> void:
		if is_instance_valid(_trace):
			_trace.queue_free()

	func dead_at() -> PackedVector2Array:
		var out := PackedVector2Array()
		for d in _dead:
			out.append(Iso.screen_to_ground(d + position))
		return out

	## The seal has come down on the hourglass: `brand` is what it leaves there.
	func stamped(brand: LawCut) -> void:
		_brand = brand
		if is_instance_valid(cut):
			cut.set_param(&"sign_r", 0.0)

	func _process(delta: float) -> void:
		if fx.t > fx.duration:
			queue_free()
			return
		# The tally is inked in a mark at a time, and struck off as quickly.
		var want := float(mini(souls, TALLY_MAX))
		_inked = move_toward(_inked, want, INK_RATE * delta)
		var d := fx.dusk()
		_dark.visible = d > 0.0
		if d > 0.0:
			_dark.set_param(&"k", d)
		for c: Variant in [cut, _trace]:
			if not is_instance_valid(c):
				continue
			(c as LawCut).set_param(&"spent", minf(fx.t, float(marks)))
			if fx.struck:
				(c as LawCut).cool()
			elif not (c as LawCut).cooling():
				(c as LawCut).set_param(&"heat", 1.0 + 0.55 * _beat())
		if fx.struck and is_instance_valid(_trace):
			_trace.set_param(&"fade", TRACE * ceilf(fx.shown() * 5.0) / 5.0)
			if fx.shown() <= 0.0:
				_trace.queue_free()
		if is_instance_valid(_brand) and fx.t > fx.lv_countdown + 1.2:
			_brand.cool()
		queue_redraw()
		_letters.queue_redraw()
		_over.queue_redraw()

	## Over the last TOLL_FROM seconds: 1 as each second strikes, dying away until the next.
	func _beat() -> float:
		var left := fx.left()
		if left >= TOLL_FROM or left <= 0.0:
			return 0.0
		var b := fposmod(left, 1.0)
		return b * b

	func _draw() -> void:
		var a := fx.shown()
		if a > 0.0:
			_draw_page(minf(a * 1.3, 1.0) * 0.96)
		if not fx.struck:
			_draw_bell()
			if a > 0.0:
				LawArt.middle(self, &"leaf", 0, Vector2(0.0, -14.0), Color(1.0, 1.0, 1.0, minf(a * 1.3, 1.0)))

	## What is written on the page and on the leaf.
	func _draw_words(on: CanvasItem) -> void:
		var a := fx.shown()
		if a <= 0.0:
			return
		_write_page(on, minf(a * 1.3, 1.0) * 0.96)
		if not fx.struck:
			_write_seconds(on, minf(a * 1.3, 1.0), fx.left())

	## What comes down over all of it, and what rises out of it.
	func _draw_over(on: CanvasItem) -> void:
		_draw_seal(on)
		if fx.struck:
			_draw_dead(on)

	## The ledger's page inside the circle, east of the middle: who is inside, as a tally inked in.
	func _draw_page(a: float) -> void:
		draw_rect(Rect2(_page_at + Vector2(4.0, 5.0), PAGE_SIZE - Vector2(4.0, 3.0)), Color(0.0, 0.0, 0.0, 0.30 * a))
		LawArt.put(self, &"page", 0, _page_at, Color(1.0, 1.0, 1.0, a))
		LawArt.middle(self, &"wax", 0, _page_at + PAGE_SIZE - Vector2(13.0, 4.0), Color(1.0, 1.0, 1.0, a))
		var whole := int(floor(_inked))
		if whole > 0:
			draw_multiline(_tally.slice(0, whole * 2), Color(LawArt.PARCHMENT_INK, a), 2.0)
		if whole < TALLY_MAX and _inked > float(whole):
			# The mark being inked, drawn in from its start.
			var from := _tally[whole * 2]
			draw_line(from, from.lerp(_tally[whole * 2 + 1], _inked - float(whole)), Color(LawArt.PARCHMENT_INK, a), 2.0)

	func _write_page(on: CanvasItem, a: float) -> void:
		var head := "TAKEN" if fx.struck else "INSIDE"
		if souls != _count or head != _head:
			_count = souls
			_head = head
			_count_text = str(souls)
			_count_w = UiTheme.width(_count_text, PAGE_TEXT)
		var red := Color("8a1713")
		LawArt.ink(on, _page_at + Vector2(9.0, 26.0), _head, PAGE_TEXT, a, red if fx.struck else LawArt.PARCHMENT_INK)
		LawArt.ink(on, _page_at + Vector2(PAGE_SIZE.x - 10.0 - _count_w, 26.0), _count_text, PAGE_TEXT, a, red)

	## The seconds left, on a leaf over the middle.
	func _write_seconds(on: CanvasItem, a: float, left: float) -> void:
		var secs := ceili(left)
		if secs != _secs:
			_secs = secs
			_text = str(secs)
			_w = UiTheme.width(_text, SIZE)
		LawArt.ink(on, Vector2(-_w * 0.5, -7.0), _text, SIZE, a, Color("8a1713") if left <= TOLL_FROM else LawArt.PARCHMENT_INK)

	## Over the last DUSK seconds the bell comes down on its chain over the middle, swinging out its last seconds.
	func _draw_bell() -> void:
		var k := clampf((fx.t - (fx.lv_countdown - DUSK)) / DUSK, 0.0, 1.0)
		if k <= 0.0:
			return
		var a := clampf(k * DUSK / 0.4, 0.0, 1.0)
		var down := 1.0 - pow(1.0 - k, 3.0)
		var ring := Vector2(0.0, lerpf(BELL_FROM, BELL_TO, down)).round()
		var c := Color(1.0, 1.0, 1.0, a)
		LawArt.shade(self, Vector2.ZERO, 30.0 + 14.0 * down, 0.45 * a * down)
		LawArt.chain_up(self, ring, 56, c)
		LawArt.bell(self, ring, LawArt.SWING * sin(fx.t * PI) * (0.35 + 0.65 * down), false, c)

	## The great seal: it falls over DROP onto the middle, landing at the stroke, stands there while the dust runs out from under it, and is
	## drawn up again; its face is left in the paving.
	func _draw_seal(on: CanvasItem) -> void:
		var s := fx.t - fx.lv_countdown
		if s < -DROP or s > SEAL_STANDS + SEAL_LIFTS:
			return
		var fall := clampf(-s / DROP, 0.0, 1.0)
		var lift := maxf(s - SEAL_STANDS, 0.0)
		var up := SEAL_FALL * fall * fall + 900.0 * lift * lift
		var a := ceilf(clampf((SEAL_LIFTS - lift) / 0.3, 0.0, 1.0) * 4.0) / 4.0
		LawArt.shade(on, Vector2.ZERO, 66.0 - minf(up * 0.15, 30.0), 0.5 * a)
		LawArt.put(on, &"stamp", 0, -LawArt.STAMP_FOOT - Vector2(0.0, roundf(up)), Color(1.0, 1.0, 1.0, a))

	## The breath that leaves each of the dead: a pale wisp that rises, sways and frays.
	func _draw_dead(on: CanvasItem) -> void:
		var s := fx.t - fx.lv_countdown
		if not PuffArt.on():
			return
		for i in _dead.size():
			# Each rises a little after the one before it, nearest first, swaying as it goes.
			var w := (s - 0.15 - float(i) * 0.04) / WISP_LIFE
			if w <= 0.0 or w >= 1.0:
				continue
			var wa := minf(w / 0.15, 1.0) * (1.0 - maxf(w - 0.6, 0.0) / 0.4)
			var rise := 1.0 - (1.0 - w) * (1.0 - w)
			var base := _dead[i] + Vector2(0.0, -10.0)
			for j in 4:
				var lag := maxf(rise - float(j) * 0.07, 0.0)
				var at := base + Vector2(sin(lag * 7.0 + float(i) * 1.7) * 6.0, -WISP_UP * lag)
				PuffArt.draw_puff(on, at.round(), 5.0 - float(j), fposmod(float(i * 4 + j) * 0.618034, 1.0), clampf(w * 0.9 + float(j) * 0.06, 0.0, 1.0),
					Color(BREATH, 0.75 * wa * (1.0 - float(j) * 0.2)))


## Cracks the seal sends through the paving from the middle to each of the dead (in ground units): they run out in a blink, glow, go black, and
## fill again. On the ground, under the houses and the people. They outlive the cast a little (SolarisPit.GROUP).
class Cracks extends Node2D:
	const RUNS := 0.14
	const GLOWS := 1.6
	const LASTS := 6.0
	const FILLS := 2.0
	var fx: SealedFx
	## Pairs of points, and how far out the first of each pair lies (0 the middle, 1 the farthest).
	var _lines := PackedVector2Array()
	var _far := PackedFloat32Array()
	var _age := 0.0
	var _shown := -1

	func lay(from: Vector2, to: PackedVector2Array) -> void:
		for i in to.size():
			var run := to[i] - from
			var n := maxi(int(run.length() / 0.17), 1)
			var side := run.orthogonal().normalized()
			var last := from + run.normalized() * minf(1.6, run.length() * 0.9)
			var off := 0.0
			for k in range(1, n + 1):
				var at := float(k) / float(n)
				if run.length() * at < 1.7:
					continue
				# It wanders, one step after the other, and comes home to whom it is for.
				off = off * 0.86 + (fposmod(float(k * k + i * 11) * 0.7548777, 1.0) - 0.5) * 0.26
				var next := from + run * at + side * off * minf((1.0 - at) * 6.0, 1.0)
				if DecreeParts.wet(next):
					last = next
					continue
				_lines.append(last)
				_lines.append(next)
				_far.append(at)
				if (k + i * 3) % 9 == 0 and k < n - 2:
					# A short one off to the side.
					var way := (run.normalized() + side * (1.0 if off > 0.0 else -1.0)) * (0.16 + 0.05 * float(k % 4))
					_lines.append(next)
					_lines.append(next + way)
					_far.append(at)
				last = next

	func _process(delta: float) -> void:
		_age += delta
		if _age > LASTS + FILLS:
			queue_free()
			return
		var step := int(_age * 30.0) if _age < GLOWS + 0.2 else 1000 + int(maxf(_age - LASTS, 0.0) * 4.0)
		if step != _shown:
			_shown = step
			queue_redraw()

	func _draw() -> void:
		var run := _age / RUNS
		var now := PackedVector2Array()
		if run >= 1.0:
			now = _lines
		else:
			for i in _far.size():
				if _far[i] <= run:
					now.append(_lines[i * 2])
					now.append(_lines[i * 2 + 1])
		if now.is_empty():
			return
		var a := ceilf(clampf(1.0 - (_age - LASTS) / FILLS, 0.0, 1.0) * 4.0) / 4.0
		var hot := ceilf(clampf(1.0 - _age / GLOWS, 0.0, 1.0) * 5.0) / 5.0
		draw_multiline(now, Color(0.17, 0.13, 0.10, 0.80 * a), 0.065)
		if hot > 0.0:
			draw_multiline(now, Color(1.0, 0.55 + 0.35 * hot, 0.14 + 0.5 * hot * hot, hot), 0.035)

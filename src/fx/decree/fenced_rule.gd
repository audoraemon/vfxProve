class_name FencedFx
extends FxTimeline
## Fenced Rule (Decree, Tier IV; spec 5.8): a fence of iron posts is driven in round a district of RADIUS about the click,
## and for HOLD_TIME two of five rules hold inside it -- the cast's mode names the pair (Q/E, the ten pairs in order):
##   NO RUNNING  everyone walks: the law holds each one inside to a walk (LawZone; Person.hold_pace() at walk_share()).
##   NO ARMS     no guard strikes or seizes there (Person's blow, EscortDirector._seen_by, the Harvest's guard).
##   NO DOORS    nobody goes into a building there, and nobody inside one comes out (ShelterManager).
##   NO SIGHT    nobody sees farther than LawZone.SIGHT_CAP into it or out of it (Crowd.sight(): MissionDirector._sees,
##               EscortDirector._seen_by, LawMark's hunt, Person's fight pick).
##   NO LEAVING  as Leaving Is Prohibited, at the fence (the LawZone itself holds it).
## Both rules hold for everyone inside, the god's own faithful too. The effect only lays the law (one LawZone of the two
## kinds, T_LAND after the cast, stepped on the effect's own clock) and shows where it holds; the town's own choice points
## ask it. Nothing is rolled. Loud: the posts are driven in with a ring of iron, and that is when its danger lands
## (PowerBook.IMPACT), so whoever it frightens is already bound. The law shows for its 30 s: the ring of iron posts and
## the two rules' words in gilt on the ground.

const RADIUS := 7.0
const HOLD_TIME := 30.0
## The posts are driven in, one after another round the ring, from T_DRIVE; the last is in at T_LAND, and the law holds.
const T_DRIVE := 0.2
const T_LAND := 0.8
## The posts sink and the words fade this long once the law lifts (look only).
const FADE := 0.8
## The five rules, in the modes' order, the kind of law each lays, and its words.
const RULES := ["run", "arms", "doors", "sight", "leave"]
const KINDS := {"run": LawZone.NO_RUNNING, "arms": LawZone.NO_ARMS, "doors": LawZone.NO_DOORS, "sight": LawZone.NO_SIGHT,
	"leave": LawZone.NO_LEAVING}
const WORDS := {"run": "NO RUNNING", "arms": "NO ARMS", "doors": "NO DOORS", "sight": "NO SIGHT", "leave": "NO LEAVING"}

## The wheel's words for the rules (the wheel upper-cases them; short, so three fit its slices): each reads as the rule, never as a command.
const ORDER_WORDS := {"run": "no run", "arms": "no arms", "doors": "no doors", "sight": "no sight", "leave": "no exit"}

## The cast's mode: its two rules joined by "_" (run_arms .. sight_leave).
var mode := "run_arms"
## Its two rules (RULES' keys), in order.
var rules := PackedStringArray(["run", "arms"])
## The law on the place (LawZone, the two kinds): laid at T_LAND, lifted at the end. null before.
var law: LawZone
## Third Clause (level 5): the rule (a RULES key) the player added through the order wheel, "" until then; and when (the cast's
## clock). One only; it lifts with the fence (it is a kind of the same LawZone, which is lifted whole).
var third := ""
var third_at := 0.0
## The fence's centre sigil (level 5): the subject the order wheel opens on. Tracked, so it goes with the cast.
var sigil: Node2D
var _twist := false
## The law's hum while it holds (a looping cue, faded at the lift), and when the next turn at the fence may sound (NO LEAVING):
## one ting at most every TURN_SOUND_GAP.
const TURN_SOUND_GAP := 0.5
var _hum: Node
var _next_turn := 0.0


## The two rules a mode names, in order; a mode that names no two of them is NO RUNNING + NO ARMS.
static func rules_of(m: String) -> PackedStringArray:
	var parts := m.split("_")
	if parts.size() != 2 or not KINDS.has(parts[0]) or not KINDS.has(parts[1]) or parts[0] == parts[1]:
		return PackedStringArray(["run", "arms"])
	return parts


## The two kinds of law a mode lays.
static func kinds_of(m: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for r in rules_of(m):
		out.append(KINDS[r])
	return out


## This cast's numbers at its ability level (the consts at level 1). The circle is the level's RADIUS times the share of it the aim's
## mouse wheel sized it to (extra "area", Targeting.wheel_area(); whole when not given).
var lv_radius := RADIUS
var lv_hold_time := HOLD_TIME


## The law cut into the paving under the fence (look only).
var _cut: LawCut


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "fenced", "RADIUS", RADIUS)) * float(extra.get("area", 1.0))
	lv_hold_time = float(PowerBook.stat(extra, "fenced", "HOLD_TIME", HOLD_TIME))
	_twist = PowerBook.twist_at(extra, "fenced")
	rules = rules_of(String(extra.get("mode", "run_arms")))
	mode = "_".join(rules)
	duration = T_LAND + lv_hold_time + FADE
	busy = T_LAND
	at(T_LAND, _land)
	at(T_LAND + lv_hold_time, _lift)
	ctx.play(&"fe_posts", origin)
	if _twist and ctx.overhead != null:
		var s := Sigil.new()
		s.fx = self
		s.ground_pos = origin
		s.position = Iso.ground_to_screen(origin).round()
		s.z_index = 5
		sigil = track(s, ctx.overhead) as Node2D
	if not DominionParts.staged(self):
		return
	_cut = DecreeParts.carve(self, origin, lv_radius, LawCut.Sign.FENCE, minf(1.5, lv_radius * 0.4), T_LAND)
	# The fence: its posts, its rails and its notices, drawn from the first post's fall to the last one sinking.
	var fence := Fence.new()
	fence.fx = self
	fence.position = Iso.ground_to_screen(origin).round()
	fence.z_index = 4
	track(fence, ctx.overhead_back)


## The last post is in: the two rules hold from now.
func _land() -> void:
	law = LawZone.circle(origin, lv_radius, kinds_of(mode), lv_hold_time)
	law.stepped_by_holder = true
	if ctx.crowd != null:
		ctx.crowd.add_law(law, self)
		ctx.crowd.step_law(law, 0.0)  # whoever stands inside is bound from this frame
	else:
		law.hold_by(self)
	_hum = ctx.play(&"law_hum", origin)
	if not DominionParts.staged(self):
		return
	DecreeParts.dust_ring(self, origin, lv_radius, 40, Vector2(2, 4))


## The law lifts: both rules end, and whoever they held is let go.
func _lift() -> void:
	if law != null:
		if ctx.crowd != null:
			ctx.crowd.remove_law(law)
		else:
			law.lift()
	_hush(0.6)
	if t >= T_LAND + lv_hold_time:
		ctx.play(&"fe_sink", origin)
	if is_instance_valid(_cut):
		_cut.cool()
	if DominionParts.staged(self):
		DecreeParts.dust_ring(self, origin, lv_radius, 30, Vector2(2, 4))


## The hum fades over `seconds`, if the voice is still this fence's.
func _hush(seconds: float) -> void:
	if _hum != null and is_instance_valid(_hum) and _hum.get_meta(&"cue", &"") == &"law_hum":
		ctx.fade_out(_hum, seconds)
	_hum = null


func _finish() -> void:
	_hush(0.3)
	super()


func _exit_tree() -> void:
	_hush(0.3)
	super()


## Third Clause (level 5): the law holds now and no third rule has been added.
func can_follow_up() -> bool:
	return _twist and not finished and third == "" and law != null and law.alive()


## The wheel opens on the fence's centre sigil.
func follow_up_wheel() -> bool:
	return true


func follow_up_subject() -> Node2D:
	return sigil if is_instance_valid(sigil) else null


## The wheel's words (ORDER_WORDS) of the rules not in force, in RULES' order: three while the cast's two hold, none once a third is added.
func follow_up_orders() -> Array:
	var out: Array = []
	for r in RULES:
		if not rules.has(r) and r != third:
			out.append(ORDER_WORDS[r])
	return out


## An order from the wheel: {"order": the wheel's word of a rule not in force}. It joins the live law for the time it has left, once; anything else
## (a rule already in force, an unknown word, a second clause, no law) is refused and changes nothing.
func follow_up(_at: Vector2, extra_data: Dictionary) -> bool:
	if not can_follow_up():
		return false
	var shown := String(extra_data.get("order", ""))
	if not follow_up_orders().has(shown):
		return false
	var word: String = ORDER_WORDS.find_key(shown)
	third = word
	third_at = t
	var kind: StringName = KINDS[word]
	if not law.kinds.has(kind):
		law.kinds.append(kind)
	if DominionParts.staged(self):
		if is_instance_valid(_cut):
			_cut.flare()
		ctx.play(&"fe_posts", origin)
	return true


## Cut short (an act of the night ends): the law is lifted with it.
func end_now() -> void:
	if not finished and law != null and law.alive():
		_lift()
	super()


func _fx_process(delta: float) -> void:
	if law == null or not law.alive():
		return
	# The law's clock starts when the last post is in, so it holds to the last frame before the lift.
	var dt := minf(delta, t - T_LAND)
	if ctx.crowd != null:
		ctx.crowd.step_law(law, dt)
	else:
		law.step(dt, [], [])
	if not law.turned.is_empty() and t >= _next_turn:
		_next_turn = t + TURN_SOUND_GAP
		ctx.play(&"law_turn", law.turned[0][1])


## When post `i` of `n` is driven home: one after another round the ring, the last at T_LAND.
static func driven_at(i: int, n: int) -> float:
	return T_DRIVE + (T_LAND - T_DRIVE) * float(i + 1) / float(n)


## How far the posts stand out of the ground (0..1): each driven home in its turn, all of them while the law holds,
## sinking as it lifts.
func standing(i: int, n: int) -> float:
	if t >= T_LAND + lv_hold_time:
		return clampf(1.0 - (t - T_LAND - lv_hold_time) / FADE, 0.0, 1.0)
	return 1.0 if t >= driven_at(i, n) else 0.0


## How much of the words shows: written in after the posts are in, whole while the law holds, gone as it lifts.
func shown() -> float:
	if t < T_LAND:
		return 0.0
	if t < T_LAND + lv_hold_time:
		return clampf((t - T_LAND) / 0.4, 0.0, 1.0)
	return clampf(1.0 - (t - T_LAND - lv_hold_time) / FADE, 0.0, 1.0)


## The fence: a ring of wrought iron bars with spear heads (LawBars), each dropped from above in its turn and driven home into the cut with dust
## and sparks, joined by two rails; and on its near side a notice for each rule, parchment nailed to the bars and sealed with wax, over every
## roof, so that what the law forbids can be read whatever stands inside it.
class Fence extends Node2D:
	const POSTS := 36
	## A bar's height and half thickness, its spear's head, its two rails, how high it falls from as it is driven (px); how long it falls.
	const HIGH := 34.0
	const HALF := 2.0
	const POINT := 11.0
	const RAILS := Vector3(9.0, 27.0, -1.0)
	const DROP := 60.0
	const FALL := 0.12
	## The notices' writing; how a new one is slapped on.
	const SIZE := 16
	const NAIL := 0.14
	const SPARK := [Color("fff3c4"), Color("ffc24a"), Color("e07a1e"), Color("8a3d12")]
	var fx: FencedFx
	var _letters: LawArt.Layer
	var _bars: LawBars
	var _dust: PixelParticles
	var _sparks: PixelParticles
	var _driven := 0
	## Each notice: [its words, their width, where its middle hangs (px from this node), when it is nailed up].
	var _notes: Array = []

	## The ground circle's half width and half height on screen.
	static func half_axes(r := RADIUS) -> Vector2:
		return Vector2(r * 32.0 * sqrt(2.0), r * 16.0 * sqrt(2.0))

	func _ready() -> void:
		_bars = LawBars.ring_of(LawBars.IRON, HIGH, HALF)
		_bars.set_param(&"hoops", RAILS)
		_bars.set_param(&"hoop", 1.6)
		_bars.set_param(&"point", POINT)
		_bars.set_param(&"bars", float(POSTS))
		_bars.set_param(&"drive", Vector4(T_DRIVE, T_LAND, DROP, FALL))
		_bars.show_behind_parent = true
		add_child(_bars)
		_bars.stand(position, fx.lv_radius, DROP + POINT + 6.0)
		_bars.position -= position
		_dust = DecreeParts.grains(fx, fx.ctx.overhead_back, position, PixelParticles.Shape.PUFF, DecreeParts.STONE_DUST)
		_dust.auto_free = false
		_dust.drag = 1.8
		_dust.wind = FxParts.WIND
		_sparks = DecreeParts.grains(fx, fx.ctx.overhead_back, position, PixelParticles.Shape.SQUARE, SPARK)
		_sparks.auto_free = false
		_sparks.gravity = 260.0
		for i in fx.rules.size():
			_note(fx.rules[i], (float(i) - float(fx.rules.size() - 1) * 0.5) * 0.62, T_LAND + 0.12 * float(i))
		_letters = LawArt.layer(self, _draw_words, true)
		_look()

	## A notice of `rule` at `turn` (radians round from the ring's nearest point).
	func _note(rule: String, turn: float, when: float) -> void:
		var h := half_axes(fx.lv_radius)
		var words := String(WORDS[rule])
		_notes.append([words, UiTheme.width(words, SIZE), Vector2(sin(turn) * h.x, cos(turn) * h.y - HIGH * 0.52).round(), when])

	func _look() -> void:
		_bars.set_param(&"now", fx.t)
		_bars.set_param(&"standing", fx.standing(0, POSTS) if fx.t >= T_LAND else 1.0)
		_bars.set_param(&"glow", fx.shown() if fx.t >= T_LAND else 0.7)

	func _process(_delta: float) -> void:
		if fx.t > fx.duration:
			queue_free()
			return
		_look()
		var h := half_axes(fx.lv_radius)
		while _driven < POSTS and fx.t >= FencedFx.driven_at(_driven, POSTS):
			var foot := Vector2.from_angle(PI + TAU * float(_driven) / float(POSTS)) * h
			_driven += 1
			_dust.burst(3, {"offset": foot, "radius": 4.0, "speed": Vector2(8, 34), "alt_speed": Vector2(8, 26), "life": Vector2(0.5, 1.0),
				"size": Vector2(2, 4), "size_end_mul": 1.7})
			_sparks.burst(4, {"offset": foot, "radius": 1.0, "speed": Vector2(20, 80), "alt": Vector2(1, 4), "alt_speed": Vector2(30, 90),
				"life": Vector2(0.15, 0.35), "size": Vector2(1, 1.6)})
		if fx.third != "" and _notes.size() == fx.rules.size():
			_note(fx.third, 0.0 if fx.rules.size() % 2 == 0 else 0.62, fx.third_at)
		queue_redraw()
		_letters.queue_redraw()

	func _draw() -> void:
		var a := fx.shown()
		if a <= 0.0:
			return
		var sink := HIGH * (1.0 - fx.standing(0, POSTS))
		for n: Array in _notes:
			var since: float = fx.t - float(n[3])
			if since < 0.0:
				continue
			var w := float(n[1]) + 6.0
			var broad := w + LawArt.TAG_END * 2.0
			# Slapped on from a little above, then still.
			var at := ((n[2] as Vector2) + Vector2(-broad * 0.5, -LawArt.TAG_H * 0.5 - 9.0 * (1.0 - clampf(since / NAIL, 0.0, 1.0)) + sink)).round()
			var c := Color(1.0, 1.0, 1.0, minf(a * 1.4, 1.0))
			draw_rect(Rect2(at + Vector2(3.0, LawArt.TAG_H - 1.0), Vector2(broad - 4.0, 3.0)), Color(0.0, 0.0, 0.0, 0.35 * c.a))
			LawArt.tag(self, at, w, c)
			LawArt.middle(self, &"wax", 0, at + Vector2(broad - 9.0, LawArt.TAG_H), c)

	## What is written on them.
	func _draw_words(on: CanvasItem) -> void:
		var a := fx.shown()
		if a <= 0.0:
			return
		var sink := HIGH * (1.0 - fx.standing(0, POSTS))
		for n: Array in _notes:
			if fx.t >= float(n[3]) + NAIL:
				LawArt.ink(on, (n[2] as Vector2) + Vector2(-float(n[1]) * 0.5, 5.0 + sink), n[0], SIZE, minf(a * 1.4, 1.0))


## Third Clause's place in the fence's middle (level 5): a leaf of parchment nobody has written on yet, its seal already set, hanging over the
## sign, where the order wheel opens. A subject for Targeting (ground_pos, is_alive()); drawn only, no simulation state. It is there while the
## cast can take the clause (the law holds, none added yet), and is freed with the cast.
class Sigil extends Node2D:
	const UP := 16.0
	var fx: FencedFx
	var ground_pos := Vector2.ZERO

	func is_alive() -> bool:
		return is_instance_valid(fx) and fx.can_follow_up()

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(fx) or fx.law == null or fx.third != "":
			return
		var a := clampf(fx.shown(), 0.0, 1.0)
		if a <= 0.0:
			return
		var up := UP + roundf(1.5 * sin(fx.t * 2.0))
		# Its shadow, and the light of the sign on its foot.
		LawArt.shade(self, Vector2.ZERO, 22.0, 0.40 * a)
		var warm := 1.0 + 0.14 * roundf(1.0 + sin(fx.t * 4.0))
		LawArt.middle(self, &"leaf", 0, Vector2(0.0, -up - 12.0), Color(warm, warm * 0.99, warm * 0.94, a))
		LawArt.middle(self, &"wax", 1, Vector2(15.0, -up - 1.0), Color(1.0, 1.0, 1.0, a))
		# A line for the clause still to be written.
		draw_rect(Rect2(-16.0, -up - 11.0, 25.0, 1.0), Color(LawArt.PARCHMENT_INK, 0.7 * a))

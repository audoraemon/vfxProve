class_name RedefineFx
extends FxTimeline
## Redefine (Decree, Tier II; spec 5.3): say what a person is and, for SPAN, the law agrees. The MAX_NAMED living people
## nearest the click within PICK_R, out of doors, are named what the cast's mode says -- nearest first, a tie to the
## earlier instance, never a roll -- each by LawMark under this effect's own owner id, and a tag of parchment with the word hangs over each:
##   CRIMINAL  everyone within 4 cells runs from him, and every guard within 8 goes for him and keeps at it until the law ends or he
##             dies (LawMark: a TARGET_ONLY fight); a soldier named so is hunted by his own.
##   OFFICER   one of the garrison: no guard takes him for a suspect (a believer walks past an inquisitor unseized).
##   NOBODY    nobody sees him, strikes him or heeds what he saw.
## Perception only: no count changes (a believer named so still counts). What each law means is LawMark's, asked by every
## sight, seizure, fight and witness check; this effect only names and lifts. At SPAN every mark it set is lifted, and
## when it is cut short or leaves the tree too -- only its own: another power's law on the same man stays. Quiet: its
## own q_redefine cue (a gilt scratch of a quill), no alarm.

const PICK_R := 1.5
const MAX_NAMED := 3
## Precedent (level 5): how many copies of a name a cast may give, and how near a named one the new name must stand to the click.
const COPIES := 3
const COPY_R := 2.0
const SPAN := 25.0
## The quill's stroke under each word as it is written (look only).
const WRITE := 0.35
## The words fade out over this long once the law lifts (look only).
const FADE := 0.6
const KINDS := {"criminal": LawMark.CRIMINAL, "officer": LawMark.OFFICER, "nobody": LawMark.NOBODY}
const WORDS := {"criminal": "CRIMINAL", "officer": "OFFICER", "nobody": "NOBODY"}

var mode := "criminal"
## What the law says they are now: KINDS[mode].
var kind := LawMark.CRIMINAL
## Whom it named, nearest first (Persons; any may since have been freed, so untyped).
var named: Array = []
## The marks are lifted (at SPAN, or cut short).
var lifted := false
## Level 5 (Precedent): the people a follow-up click gave a copy of the name, in order; lifted with the rest.
var copied: Array = []
var _twist := false


## The MAX_NAMED living people out of doors within PICK_R of `at`, nearest first, a tie to the earlier instance.
static func named_at(field: EnemyField, at: Vector2, most := MAX_NAMED) -> Array[Person]:
	var out: Array[Person] = []
	if field == null:
		return out
	for e in field.in_radius(at, PICK_R):
		var p := e as Person
		if p != null and p.is_alive() and not p.inside:
			out.append(p)
	out.sort_custom(func(a: Person, b: Person) -> bool:
		var da := a.ground_pos.distance_squared_to(at)
		var db := b.ground_pos.distance_squared_to(at)
		return da < db if da != db else a.get_instance_id() < b.get_instance_id())
	return out.slice(0, most)


## This cast's numbers at its ability level (the consts at level 1).
var lv_max_named := MAX_NAMED
var lv_span := SPAN


## The sign in the paving (look only).
var _cut: LawCut


func _build() -> void:
	lv_max_named = int(PowerBook.stat(extra, "redefine", "MAX_NAMED", MAX_NAMED))
	lv_span = float(PowerBook.stat(extra, "redefine", "SPAN", SPAN))
	_twist = PowerBook.twist_at(extra, "redefine")
	mode = String(extra.get("mode", "criminal"))
	if not KINDS.has(mode):
		mode = "criminal"
	kind = KINDS[mode]
	duration = lv_span + FADE
	busy = WRITE
	named.assign(named_at(ctx.field, origin, lv_max_named))
	for p: Variant in named:
		LawMark.set_law(p, kind, lv_span, get_instance_id())
	at(lv_span, _lift)
	ctx.play(&"q_redefine", origin)
	if DominionParts.staged(self):
		_show()


## The law's word is withdrawn: every mark this cast set is lifted (another owner's stays).
func _lift() -> void:
	if lifted:
		return
	lifted = true
	if is_instance_valid(_cut):
		_cut.cool()
	for p: Variant in named:
		LawMark.lift(p, get_instance_id())
	for p: Variant in copied:
		LawMark.lift(p, get_instance_id())
	if t >= lv_span:
		ctx.play(&"rd_lift", origin)  # the word withdrawn at its time (not when cut short)


## Precedent (level 5): the names still hold and fewer than COPIES copies are given.
func can_follow_up() -> bool:
	return _twist and not finished and not lifted and copied.size() < COPIES


## Precedent: the click names the living, unnamed person out of doors nearest it who stands within COPY_R of a living named one,
## with that name for what time the named one's has left (ties to the earlier instance, no roll). False when the click is not within
## COPY_R of a named one or no such person stands there.
func follow_up(at_pos: Vector2, _extra: Dictionary) -> bool:
	if not can_follow_up():
		return false
	var sources: Array[Person] = []
	for v: Variant in named:
		if is_instance_valid(v) and (v as Person).is_alive() and not (v as Person).inside 				and (v as Person).ground_pos.distance_to(at_pos) <= COPY_R:
			sources.append(v as Person)
	if sources.is_empty() or ctx.field == null:
		return false
	var best: Person = null
	var best_src: Person = null
	for e in ctx.field.in_radius(at_pos, COPY_R * 2.0):
		var p := e as Person
		if p == null or not p.is_alive() or p.inside or named.has(p) or copied.has(p):
			continue
		var src: Person = null
		for s in sources:
			if s.ground_pos.distance_to(p.ground_pos) <= COPY_R:
				src = s
				break
		if src == null:
			continue
		if best == null:
			best = p
			best_src = src
			continue
		var da := p.ground_pos.distance_squared_to(at_pos)
		var db := best.ground_pos.distance_squared_to(at_pos)
		if da < db or (da == db and p.get_instance_id() < best.get_instance_id()):
			best = p
			best_src = src
	if best == null:
		return false
	var left := lv_span - t
	if best_src.law != null and best_src.law.laws.has(get_instance_id()):
		left = float(best_src.law.laws[get_instance_id()][1])
	if left <= 0.0:
		return false
	LawMark.set_law(best, kind, left, get_instance_id())
	copied.append(best)
	ctx.play(&"rd_write", best.ground_pos)
	if DominionParts.staged(self):
		_scraps(best.ground_pos)
	return true


## Precedent's preview: the circle in which a named one must stand to be copied from.
func follow_up_area() -> Dictionary:
	return {"shape": "circle", "r": COPY_R}


## Cut short (an act of the night ends): the marks are lifted with it.
func end_now() -> void:
	if not finished:
		_lift()
	super()


func _exit_tree() -> void:
	_lift()
	super()


## The writing: the quill's sign cut small into the paving where it touched, scraps of parchment and ink off each one named, and the tags.
func _show() -> void:
	_cut = DecreeParts.engrave(self, origin, 0.0, LawCut.Sign.QUILL, 0.85, WRITE)
	for p: Variant in named:
		_scraps((p as Person).ground_pos)
	var words := Words.new()
	words.fx = self
	words.z_index = 8
	track(words, ctx.overhead)


## Scraps of parchment and drops of ink about someone's head as he is named.
func _scraps(at_g: Vector2) -> void:
	DecreeParts.chip_off(self, at_g, 6, Words.HEAD, [Color("f8eed2"), Color("e2cda3"), Color("cdb084"), Color("a88a5c")],
		[Color(0.16, 0.09, 0.05, 0.8), Color(0.16, 0.09, 0.05, 0.55), Color(0.16, 0.09, 0.05, 0.3)])


## How much of the words shows: written in over WRITE, whole while the law holds, gone over FADE once it lifts.
func shown() -> float:
	if lifted:
		return clampf(1.0 - (t - lv_span) / FADE, 0.0, 1.0) if t >= lv_span else 0.0
	return clampf(t / WRITE, 0.0, 1.0)


## A tag of parchment over each one named, bobbing a little on its thread, the word on it in ink, sealed with wax: CRIMINAL in red, its word as
## red as the wax; OFFICER in gold; NOBODY on a tag so faded that the ink has almost gone. The word is written letter by letter. A tag goes when
## the man dies, goes indoors or another law is set over him. Its sizes are measured once; each frame only draws.
class Words extends Node2D:
	## How high over a person's feet his tag's foot hangs.
	const HEAD := 38.0
	const SIZE := 11
	const RED := Color("8a1713")
	const FADED := Color(0.23, 0.14, 0.07, 0.52)
	var fx: RedefineFx
	var _text := ""
	var _w := 0.0
	var _seal := 0
	var _ink := LawArt.PARCHMENT_INK
	var _paper := Color.WHITE
	## Where each tag hangs (screen px), and how far it has moved up out of the way of the one below it, by its bearer's place in the list.
	var _tags: PackedVector2Array = []
	var _up := {}
	var _letters: LawArt.Layer

	func _ready() -> void:
		_letters = LawArt.layer(self, _draw_words, true)
		_text = String(WORDS[fx.mode])
		_w = UiTheme.width(_text, SIZE)
		match fx.mode:
			"criminal":
				_ink = RED
			"officer":
				_seal = 1
			"nobody":
				_seal = 2
				_ink = FADED
				_paper = Color(0.90, 0.92, 1.0, 0.80)

	func _process(delta: float) -> void:
		if fx.t > fx.duration:
			queue_free()
			return
		_hang(delta)
		queue_redraw()
		_letters.queue_redraw()

	## Every tag over its bearer's head; where two would cover each other, the one farther back moves up over the nearer one.
	func _hang(delta: float) -> void:
		var broad := _w + 2.0 + LawArt.TAG_END * 2.0
		var heads: Array[Vector3] = []  # x, y, place in the list
		var shown_all: Array = fx.named + fx.copied
		for body: Variant in shown_all:
			if not is_instance_valid(body):
				continue
			var p := body as Person
			if not p.is_alive() or p.inside or (not fx.lifted and LawMark.kind_of(p) != fx.kind):
				continue
			var at := p.foot_px()
			heads.append(Vector3(at.x, at.y - HEAD - LawArt.TAG_H * 0.5, float(shown_all.find(body))))
		heads.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y if a.y != b.y else a.z < b.z)
		_tags.clear()
		for h in heads:
			var y := h.y
			for c in _tags:
				if absf(c.x - h.x) < broad and absf(c.y - y) < LawArt.TAG_H + 3.0:
					y = c.y - LawArt.TAG_H - 3.0
			var who := int(h.z)
			_up[who] = move_toward(float(_up.get(who, h.y - y)), h.y - y, 70.0 * delta)
			_tags.append(Vector2(h.x, h.y - float(_up[who])).round() + Vector2(0.0, roundf(sin(fx.t * 2.2 + h.z * 1.9))))

	func _draw() -> void:
		var a := fx.shown()
		if a <= 0.0:
			return
		# Every tag first, then every word (_draw_words): one picture sheet, then one font.
		var a_tag := minf(a * 3.0, 1.0) if not fx.lifted else a
		var broad := _w + 2.0 + LawArt.TAG_END * 2.0
		for c in _tags:
			LawArt.tag(self, c + Vector2(-broad * 0.5, -LawArt.TAG_H * 0.5), _w + 2.0, Color(_paper, _paper.a * a_tag))
			LawArt.middle(self, &"wax", _seal, c + Vector2(broad * 0.5 - 7.0, LawArt.TAG_H * 0.5), Color(1.0, 1.0, 1.0, a_tag))

	func _draw_words(on: CanvasItem) -> void:
		var a := fx.shown()
		if a <= 0.0:
			return
		var written := clampi(ceili(clampf(fx.t / WRITE, 0.0, 1.0) * float(_text.length())), 0, _text.length())
		var a_tag := minf(a * 3.0, 1.0) if not fx.lifted else a
		for c in _tags:
			LawArt.ink(on, c + Vector2(-_w * 0.5, 4.0), _text.left(written), SIZE, a_tag, _ink)

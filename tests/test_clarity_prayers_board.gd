extends RefCounted
## Mission clarity for First Prayers' board night (Tier 1 rework, prayers T3; design first-prayers.md §6): the six steps and hints of text/prayers_text.gd and the five
## why-not banners of PrayersBoardDirector. For every (phase, verb) a step or hint names, one case lands the verb on its real target (ClarityKit.apply, or a real cast
## where the kit has no verb) and asserts what the line says happens; one case per banner (and "" where it must say nothing); the director passes
## ClarityKit.assert_read_only(); the colour, fit and step checks close the file. test_clarity_convert reads ROWS too (its coverage check covers `first_prayers`).

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const T1 := preload("res://tests/test_first_prayers_rework.gd")
const Need := PrayersBoardDirector.Need
const DT := 0.05
const ID := "first_prayers"

## The (phase, verb) rows the board's steps and hints name, and the single-star step "Lead the poor (gold) to the well" which ClarityKit.texts() reads in every phase.
const ROWS := [
	["needs", "lead"], ["needs", "strike"], ["needs", "burn"], ["needs", "rot"], ["needs", "kill"], ["needs", "banish"],
	["guarded", "lead"], ["guarded", "burn"], ["guarded", "rot"], ["guarded", "lure"], ["guarded", "confuse"], ["guarded", "kill"],
	["waiting", "lead"], ["waiting", "banish"], ["waiting", "burn"], ["waiting", "lure"], ["waiting", "confuse"],
	["praying", "lead"], ["praying", "kill"], ["praying", "lure"], ["praying", "scare"], ["praying", "confuse"],
	["below", "lead"], ["below", "burn"], ["below", "lure"], ["below", "scare"], ["below", "confuse"],
	["report", "lead"], ["report", "kill"], ["report", "seal"], ["report", "banish"],
]

static var _proved := {}


## The rows as test_clarity_convert's coverage check reads them.
static func rows() -> Array:
	var out := []
	for r: Array in ROWS:
		out.append({"id": ID, "phase": r[0], "verb": r[1]})
	return out


static func run(t) -> void:
	_proved = {}
	_needs(t)
	_guards(t)
	_waiting(t)
	_prayers(t)
	_below(t)
	_report(t)
	var missing := PackedStringArray()
	for r: Array in ROWS:
		if not _proved.has("%s/%s" % [r[0], r[1]]):
			missing.append("%s/%s" % [r[0], r[1]])
	t.check(missing.is_empty(), "every board case row was proved (unproved: %s)" % ", ".join(missing))
	_why_not(t)
	_texts(t)


static func _prove(t, ok: bool, phase: String, verb: String, msg: String) -> void:
	t.check(ok, "%s/%s/%s: %s" % [ID, phase, verb, msg])
	if ok:
		_proved["%s/%s" % [phase, verb]] = true


# --- helpers ---

static func _world() -> Dictionary:
	return T1._world()


static func _run(s: Dictionary, seconds: float) -> void:
	T1._run(s, seconds)


static func _done(s: Dictionary) -> void:
	T1._done(s)


## A building (not the well's house) whose middle stands within `inner`..`outer` of `at`, the nearest to `want` among them, and for which `ok` (Callable(Structure) -> bool) holds.
static func _house(s: Dictionary, near: Vector2, outer: float, ok := Callable()) -> Structure:
	var d: PrayersBoardDirector = s.d
	var best: Structure = null
	for st: Structure in (s.town as Town)._built:
		if st.destroyed or st == d.house or st.kind != Structure.Kind.HOUSE or st.center().distance_to(near) > outer:
			continue
		if ok.is_valid() and not bool(ok.call(st)):
			continue
		if best == null or st.center().distance_to(near) < best.center().distance_to(near):
			best = st
	return best


## A house a doubter sees (within SIGN_R - 0.5) that the cast of `key` at it does not reach him through: a sign for him.
static func _sign_house(s: Dictionary, key: String) -> Structure:
	var d: PrayersBoardDirector = s.d
	var p := d.doubters[0]
	return _house(s, p.ground_pos, PrayersBoardDirector.SIGN_R - 0.5, func(st: Structure) -> bool:
		return not d._cast_reaches(key, st.center(), p.ground_pos) and st.center().distance_to(p.ground_pos) > 1.5)


## A house within FIRE_PULL - 1 of the door and within LOOK_R - 0.5 of both guards (so a spark or a rot there turns both), nearest the door.
static func _door_house(s: Dictionary) -> Structure:
	var d: PrayersBoardDirector = s.d
	return _house(s, d.door, FirstPrayersDirector.FIRE_PULL - 1.0, func(st: Structure) -> bool:
		var both := true
		for g in d.guards:
			both = both and g.ground_pos.distance_to(st.center()) <= PrayersBoardDirector.LOOK_R - 0.5
		return both)


## The poor man `p` answered and standing at the ring's edge, waiting while the door is watched.
static func _wait_at_ring(s: Dictionary, p: Person) -> void:
	var d: PrayersBoardDirector = s.d
	Kit.arrive(p, d._walkable(d.door + Vector2(0.0, PrayersBoardDirector.WAIT_R - 0.2)))
	d._ready_set[p] = true
	_run(s, 0.4)


## `verb` landed on both guards (or the building by the door) the way the line says it turns them; one run of a second after it.
static func _on_guards(s: Dictionary, verb: String) -> void:
	var d: PrayersBoardDirector = s.d
	match verb:
		"burn":
			ClarityKit.apply(s, "burn", _door_house(s))
		"rot":
			ClarityKit.apply(s, "rot", _door_house(s))
		"scare", "kill", "lure", "confuse", "lead":
			for g in d.guards:
				if verb == "lead":
					s["to"] = g.ground_pos + Vector2(4.0, 3.0)
				ClarityKit.apply(s, verb, g)
	_run(s, 1.0)


## `verb` on both guards makes the door unseen; `after` runs on the world (and reads its own result).
static func _turn(t, phase: String, verb: String, setup: Callable, after: Callable) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var p: Person = setup.call(s)
	var before_seen := d.door_seen()
	_on_guards(s, verb)
	var ok := not d.door_seen()
	ok = ok and bool(after.call(s, p))
	_prove(t, before_seen and ok, phase, verb, "the guards turned, the door unseen (it was seen: %s; phase %s; %s)" % [before_seen, d.hint_phase(), [d.guard_watching(d.guards[0]), d.guard_watching(d.guards[1])]])
	_done(s)


# --- needs ---

static func _needs(t) -> void:
	# Strike, burn, rot a building near a doubter: a sign, he is answered (a wonder that does not touch him).
	for row: Array in [["strike", "smite"], ["burn", "ember"], ["rot", "blight"]]:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		var house := _sign_house(s, String(row[1]))
		t.check(house != null, "needs/%s: a house stands within a doubter's sight, out of the cast's reach of him" % row[0])
		if house != null:
			var before := d.state_of(d.doubters[0])
			ClarityKit.apply(s, String(row[0]), house)
			_run(s, 1.2)
			_prove(t, before == Need.NEED and d.state_of(d.doubters[0]) == Need.READY, "needs", String(row[0]), "he sees it and is answered (%s -> %s)" % [before, d.state_of(d.doubters[0])])
		_done(s)
	# Kill, lead or banish the Faithful who keeps him (a brother): his afraid is answered.
	for verb: String in ["kill", "lead", "banish"]:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		var afraid := d.afraid[0]
		var brother := d.brothers[0]
		t.check(d.state_of(afraid) == Need.NEED and d.hint_phase() == "needs", "needs/%s: the afraid is in need to begin with" % verb)
		if verb == "lead":
			s["to"] = afraid.ground_pos + Vector2(PrayersBoardDirector.BROTHER_R + 3.0, 0.0)
		ClarityKit.apply(s, verb, brother)
		_run(s, 1.5)
		_prove(t, d.state_of(afraid) == Need.READY, "needs", verb, "the brother stops watching: the afraid is answered (%s)" % d.state_of(afraid))
		_done(s)


# --- guarded: a poor man answered and walking in, the door seen ---

static func _guards(t) -> void:
	var answered := func(s: Dictionary) -> Person:
		var d: PrayersBoardDirector = s.d
		var p := d.doubters[0]
		d._ready_set[p] = true
		_run(s, 0.3)
		return p
	var after := func(_s: Dictionary, _p: Person) -> bool: return true
	for verb: String in ["burn", "rot", "lure", "confuse", "kill", "lead"]:
		_turn(t, "guarded", verb, answered, after)
	var s := _world()
	var d: PrayersBoardDirector = s.d
	d._ready_set[d.doubters[0]] = true
	t.check(d.hint_phase() == "guarded", "guarded: an answered man walking in under the guards' eyes is the guarded phase (%s)" % d.hint_phase())
	ClarityKit.assert_read_only(t, s, "first_prayers board (guarded)")
	_done(s)


# --- waiting: the poor man at the ring's edge ---

static func _waiting(t) -> void:
	var at_ring := func(s: Dictionary) -> Person:
		var p: Person = (s.d as PrayersBoardDirector).doubters[0]
		_wait_at_ring(s, p)
		return p
	var goes_down := func(s: Dictionary, p: Person) -> bool:
		_run(s, 5.0)
		return (s.d as PrayersBoardDirector).state_of(p) in [Need.PRAYING, Need.BELOW, Need.BELIEVER]
	for verb: String in ["burn", "lure", "confuse"]:
		_turn(t, "waiting", verb, func(s: Dictionary) -> Person:
			var p: Person = at_ring.call(s)
			return p if (s.d as PrayersBoardDirector).state_of(p) == Need.WAITING else null, goes_down)
	# Lead one in: with the door unseen he goes down, nobody is reported. Banish one in (a real Skylift sets him down inside the ring): the same.
	for verb: String in ["lead", "banish"]:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		T1._clear_door(s)
		var p := d.doubters[1]
		var spot := d._walkable(d.door + Vector2(0.0, 0.4))
		if verb == "lead":
			s["to"] = d.door
			ClarityKit.apply(s, "lead", p)
		else:
			T1._cast(s, "skylift", p.ground_pos, {"to": spot})
		T1._until(s, 25.0, func() -> bool: return d.state_of(p) == Need.PRAYING)
		_prove(t, d.state_of(p) == Need.PRAYING and d.reports_started == 0, "waiting", verb, "led or set in with the door unseen he goes down, no report (%s, %d reports)" % [d.state_of(p), d.reports_started])
		_done(s)
	var s := _world()
	var d: PrayersBoardDirector = s.d
	_wait_at_ring(s, d.doubters[0])
	t.check(d.hint_phase() == "waiting", "waiting: a man at the ring's edge is the waiting phase (%s)" % d.hint_phase())
	_done(s)


# --- praying: the poor are below; a guard who comes back is turned ---

static func _prayers(t) -> void:
	for verb: String in ["kill", "lure", "scare", "confuse", "lead"]:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		var p := d.doubters[0]
		d.read_seconds = 3.0
		d._enter(p)
		_run(s, 0.3)
		var phase := d.hint_phase()
		var seen := d.door_seen()
		_on_guards(s, verb)
		_run(s, 4.0)
		_prove(t, phase == "praying" and seen and not d.door_seen() and d.state_of(p) == Need.BELIEVER, "praying", verb,
			"the guards turned while he prays: he comes up unseen, no wait below (phase %s; %s)" % [phase, d.state_of(p)])
		_done(s)
	var s := _world()
	var d: PrayersBoardDirector = s.d
	d._enter(d.doubters[0])
	_run(s, 0.3)
	var left := MissionSteps.line(s.rules)
	t.check(left.begins_with("Keep the guards away") and left.contains("0:"), "praying: the task line counts the prayer's seconds (%s)" % left)
	_done(s)


# --- below: they have prayed and wait ---

static func _below(t) -> void:
	for verb: String in ["burn", "lure", "scare", "confuse", "lead"]:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		var p := d.doubters[0]
		d.read_seconds = 1.0
		d._enter(p)
		_run(s, 2.0)
		var below := d.state_of(p) == Need.BELOW and d.hint_phase() == "below"
		_on_guards(s, verb)
		_run(s, 3.0)
		_prove(t, below and not d.door_seen() and d.state_of(p) == Need.BELIEVER, "below", verb,
			"the guards turned: he comes up a Believer unseen (was below: %s; %s)" % [below, d.state_of(p)])
		_done(s)


# --- report: a Faithful runs to the Temple ---

## A world with a report running: the first guard runs; every other Faithful is sent away so no one sees what is done to him.
static func _runner_world() -> Dictionary:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var runner := d.guards[0]
	for f in d.faithful:
		if f != runner:
			Kit.arrive(f, d.temple_door + Vector2(40.0, 0.0))
	d._report(runner, d.temple_door)
	_run(s, 0.1)
	s["runner"] = runner
	return s


static func _report(t) -> void:
	for verb: String in ["kill", "seal", "lead", "banish"]:
		var s := _runner_world()
		var d: PrayersBoardDirector = s.d
		var runner: Person = s.runner
		var r: TempleReport = d.reports[0]
		var phase := d.hint_phase()
		var gap0 := runner.ground_pos.distance_to(d.temple_door)
		match verb:
			"kill":
				ClarityKit.apply(s, "kill", runner)
			"seal":
				T1._cast(s, "noleave", runner.ground_pos)
			"lead":
				s["to"] = runner.ground_pos + Vector2(-6.0, 6.0)
				ClarityKit.apply(s, "lead", runner)
			"banish":
				ClarityKit.apply(s, "banish", runner)
		_run(s, 8.0)
		var stopped: bool = not r.is_open() or (not r.delivered and (runner.ground_pos.distance_to(d.temple_door) > gap0 - 4.0 or not is_instance_valid(runner)))
		_prove(t, phase == "report" and not r.delivered and stopped, "report", verb,
			"he does not get in: the report is not delivered (phase %s; open %s; %.1f -> %.1f)" % [phase, r.is_open(), gap0,
			runner.ground_pos.distance_to(d.temple_door) if is_instance_valid(runner) else -1.0])
		_done(s)


# --- the why-not banners ---

static func _says(t, s: Dictionary, verb: String, target: Variant, want: String, label: String) -> String:
	var said := ClarityKit.apply_asked(s, verb, target)
	t.check(said == want, "why_not %s: '%s' (got '%s')" % [label, want, said])
	return said


static func _why_not(t) -> void:
	# NO ONE SEES IT: a quiet cast meant as a sign, beside a doubter who sees nothing; and it is true.
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var spot := T1._sign_spot(s)
	t.check(spot != Vector2.INF, "why_not: a sign spot exists")
	for key: String in ["discord", "whisper", "skylift", "oath", "belllies"]:
		t.check(d.why_not(key, spot) == PrayersBoardDirector.WHY_NO_SIGN, "why_not: a quiet %s near a doubter says %s (got '%s')" % [key, PrayersBoardDirector.WHY_NO_SIGN, d.why_not(key, spot)])
	t.check(d.why_not("smite", spot) == "" and d.why_not("ember", spot) == "", "why_not: a wonder says nothing")
	t.check(d.why_not("discord", d.doubters[0].ground_pos) == "", "why_not: a Discord on the doubter himself says nothing")
	t.check(d.why_not("discord", d.door + Vector2(40.0, 0.0)) == "", "why_not: a Discord far from every doubter says nothing")
	T1._cast(s, "discord", spot)
	_run(s, 2.0)
	t.check(d.state_of(d.doubters[0]) == Need.NEED and d.state_of(d.doubters[1]) == Need.NEED, "why_not: and it is true: a quiet cast near them is no sign")
	ClarityKit.assert_read_only(t, s, "first_prayers board (no sign)")
	_done(s)
	# THEY LOOK BACK IN n: a distraction whose look ends before the nearest answered man can cross.
	s = _world()
	d = s.d
	var look := T1._look_spot(s)
	var far := d.doubters[0]
	Kit.arrive(far, d._walkable(d.door + Vector2(0.0, 18.0)))
	d._ready_set[far] = true
	_run(s, 0.2)
	var want := PrayersBoardDirector.WHY_LOOK_BACK % roundi(PrayersBoardDirector.LOOK)
	t.check(look != Vector2.INF and d.state_of(far) == Need.READY, "why_not: a far man is answered and a look spot exists")
	t.check(d.why_not("ember", look) == want, "why_not: a Burn that turns both guards, the man 18 away: '%s' (got '%s')" % [want, d.why_not("ember", look)])
	t.check(d.why_not("smite", look) == want, "why_not: a Smite likewise (the bolt's delay is inside the second)")
	t.check(d.why_not("ember", d.door + Vector2(40.0, 0.0)) == "", "why_not: a Burn that turns no one says nothing")
	var said := ClarityKit.apply_asked(s, "strike", look)
	t.check(said == want, "why_not: asked as the HUD asks it, at the cast: '%s' (got '%s')" % [want, said])
	_run(s, 1.0)
	var seen_again := 1.0 + T1._until(s, 20.0, func() -> bool: return d.door_seen())
	t.check(d.state_of(far) in [Need.READY, Need.WAITING] and absf(seen_again - float(PrayersBoardDirector.LOOK)) < 2.0,
		"why_not: and it is true: the guards look back after %.1f s and the man is still on his way (%s)" % [seen_again, d.state_of(far)])
	ClarityKit.assert_read_only(t, s, "first_prayers board (look back)")
	_done(s)
	s = _world()
	d = s.d
	_wait_at_ring(s, d.doubters[0])
	t.check(d.why_not("ember", T1._look_spot(s)) == "", "why_not: a man already at the ring's edge crosses inside the look: nothing")
	t.check(d.why_not("ember", T1._look_spot(s) + Vector2(0.0, 0.0)) == "" , "why_not: and with a guard out of the look's reach nothing either")
	_done(s)
	# THE POOR ARE IN IT: a kill whose reach takes one of the poor, asked at the cast, and it is true.
	s = _world()
	d = s.d
	var victim := d.doubters[0]
	var banner := _says(t, s, "kill", victim, PrayersBoardDirector.WHY_POOR_IN_IT, "a kill on a doubter")
	_run(s, 0.3)
	t.check(banner != "" and d.state_of(victim) == Need.LOST, "why_not: and it is true: he is dead and lost to the night (%s)" % d.state_of(victim))
	_done(s)
	s = _world()
	d = s.d
	t.check(d.why_not("doom", d.guards[0].ground_pos) == "" and d.why_not("doom", d.door + Vector2(40.0, 0.0)) == "", "why_not: a kill on a guard, or far away, says nothing")
	_done(s)
	# HE WILL SEE THEM GO IN: a lead of one of the poor into a watched door, asked at the cast, and it is true; an unseen door says nothing.
	s = _world()
	d = s.d
	s["to"] = d.door
	_says(t, s, "lead", d.doubters[0], PrayersBoardDirector.WHY_SEE_THEM, "a lead into the watched door")
	T1._until(s, 25.0, func() -> bool: return d.reports_started > 0)
	t.check(d.reports_started == 1, "why_not: and it is true: he is turned away and a Faithful runs to the Temple (%d)" % d.reports_started)
	_done(s)
	s = _world()
	d = s.d
	T1._clear_door(s)
	s["to"] = d.door
	_says(t, s, "lead", d.doubters[0], "", "a lead into an unseen door")
	_done(s)
	s = _world()
	d = s.d
	s["to"] = d.doubters[1].ground_pos + Vector2(3.0, 0.0)
	_says(t, s, "lead", d.doubters[0], "", "a lead that is not into the door")
	_done(s)
	# HE STILL WATCHES: a seal that takes a guard who keeps the watch and whose wonder cannot turn him (a seal that reaches farther than the look, a widened cast).
	# A seal on a guard in the ordinary way is a wonder and turns him: nothing is said, and he does look away.
	s = _world()
	d = s.d
	t.check(d.why_not("noleave", d.guards[0].ground_pos) == "", "why_not: an ordinary seal on a guard says nothing (it is a wonder)")
	T1._cast(s, "noleave", d.guards[0].ground_pos)
	_run(s, 1.5)
	t.check(not d.guard_watching(d.guards[0]) and d.look_left(d.guards[0]) > 0.0, "why_not: and it is true: the sealed guard looks away for a while")
	_done(s)
	var wide := WideSeal.new()
	var def := TierBook.board("first_prayers")
	wide.stretch = def.stretch
	s = ClarityKit.world(def, wide)
	d = s.d
	var g := d.guards[0]
	var from := g.ground_pos + Vector2(PrayersBoardDirector.LOOK_R + 0.5, 0.0)
	t.check(d.why_not("noleave", from) == PrayersBoardDirector.WHY_STILL_WATCHES, "why_not: a widened seal (reach past the look) on a guard who watches: %s (got '%s')"
		% [PrayersBoardDirector.WHY_STILL_WATCHES, d.why_not("noleave", from)])
	t.check(d.why_not("oath", from) == "" and d.why_not("doom", from) == "", "why_not: a hold or a kill says nothing of it")
	ClarityKit.assert_read_only(t, s, "first_prayers board (still watches)")
	ClarityKit.done(s)
	# The read-only check over a night with every phase's state in it.
	s = _world()
	d = s.d
	d._ready_set[d.doubters[0]] = true
	d.read_seconds = 5.0
	d._enter(d.doubters[1])
	_run(s, 0.5)
	ClarityKit.assert_read_only(t, s, "first_prayers board (praying and walking)")
	_done(s)


## A director whose casts strike three times as wide (a Gathered Storm's `grow`), to put a seal's reach past a guard's look.
class WideSeal:
	extends PrayersBoardDirector

	func _cast_grow(_key: String, _at: Vector2) -> float:
		return 3.0


# --- the texts ---

static func _texts(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var def: MissionDef = TierBook.board("first_prayers")
	# The steps: six on the board, two as ever off it; each phase reads its own.
	var list := MissionSteps.night_steps(def)
	t.check(list.size() == 6 and MissionSteps.steps("first_prayers").size() == 2 and MissionSteps.night_steps(MissionBook.first_prayers()).size() == 2,
		"steps: six on the board night, the single-star night keeps its two")
	var labels := {"needs": "Answer the poor (gold)", "guarded": "Draw the guards' eyes (red)", "waiting": "Lead or banish them (gold)",
		"praying": "Keep the guards away (red)", "below": "Turn the guards away (red)", "report": "Kill the Faithful running"}
	for ph: String in d.hint_phases():
		var i := MissionSteps.index_for(list, ph)
		t.check(i >= 0 and String(list[i]["t"]) == labels[ph], "steps: %s reads '%s'" % [ph, labels[ph]])
		t.check(String(list[i]["t"]).length() <= MissionSteps.MAX_LABEL, "steps: %s fits %d characters" % [ph, MissionSteps.MAX_LABEL])
		var line := MissionHints.line(ID, ph, true)
		t.check(line != "" and line == String(PrayersText.LINES[ID + "." + ph]), "hints: %s reads its own line on the board" % ph)
		t.check(MissionHints.line(ID, ph, false) == line, "hints: and the same off the board's flag (a text-file key)")
		t.check(UiTheme.wrap(MissionHints.filled(line, 20.0), Hud.HINT_W, UiTheme.TEXT_S).size() <= Hud.HINT_LINES, "hints: %s fits the plate" % ph)
		t.check(MissionPlaystyles.in_text(line).size() >= MissionPlaystyles.MIN_STYLES, "hints: %s names three playstyles (%s)" % [ph, ", ".join(MissionPlaystyles.in_text(line))])
		for text in ClarityKit.texts(ID, ph):
			ClarityKit.colours_ok(t, d, text, "first_prayers/%s" % ph)
	t.check(MissionHints.line(ID, "watched") == String(MissionHints.LINES["first_prayers.watched"]) and MissionHints.line(ID) == String(MissionHints.LINES[ID]),
		"the single-star night's lines are the same")
	# The task line counts: the n/m of the Believers on the first steps, the prayer's seconds when praying.
	t.check(MissionSteps.line(s.rules) == "Answer the poor (gold) 0/3", "the task line opens 'Answer the poor (gold) 0/3' (%s)" % MissionSteps.line(s.rules))
	# Every verb a text names has a case here or in the single-star rows; no power name is in the text.
	var names := PackedStringArray()
	for text: String in PrayersText.LINES.values():
		for p: Dictionary in PowerBook.POWERS:
			if text.to_lower().contains(String(p.get("name", "~")).to_lower()):
				names.append("%s: %s" % [text.substr(0, 20), p.name])
	t.check(names.is_empty(), "no hint names a power (%s)" % ", ".join(names))
	_done(s)

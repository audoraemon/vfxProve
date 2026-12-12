extends RefCounted
## First Prayers at Tier 2 (Mission Cards §6.5, review fix 1): every verb the Tier 2 night's steps and lines name ("first_prayers.board_t2",
## "first_prayers.t2_*") does in its phase what the line says, by the game's own entry points (ClarityKit.apply, real casts). The rows are read by
## tests/test_clarity_convert.gd's coverage check; each is proved here. Patrol verbs (kill, confuse, banish) are proved on the patrol in every phase that names them.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const T1 := preload("res://tests/test_first_prayers_rework.gd")
const Board := preload("res://tests/test_clarity_prayers_board.gd")
const Need := PrayersBoardDirector.Need
const ID := "first_prayers"

## The (phase, verb) rows the Tier 2 steps and lines name.
const ROWS := [
	["t2_needs", "strike"], ["t2_needs", "kill"], ["t2_needs", "lead"],
	["t2_keeper", "kill"], ["t2_keeper", "confuse"], ["t2_keeper", "banish"],
	["t2_waiting", "kill"], ["t2_waiting", "confuse"], ["t2_waiting", "banish"],
	["t2_praying", "kill"], ["t2_praying", "confuse"], ["t2_praying", "banish"],
	["t2_patrol", "kill"], ["t2_patrol", "confuse"], ["t2_patrol", "banish"],
	["t2_report", "kill"], ["t2_report", "seal"], ["t2_report", "lead"],
]
const PATROL_VERBS := ["kill", "confuse", "banish"]

static var _proved := {}


static func rows() -> Array:
	var out := []
	for r: Array in ROWS:
		out.append({"id": ID, "phase": r[0], "verb": r[1]})
	return out


static func run(t) -> void:
	_proved = {}
	_needs(t)
	_keeper(t)
	_waiting(t)
	_praying(t)
	_patrol(t)
	_report(t)
	var missing := PackedStringArray()
	for r: Array in ROWS:
		if not _proved.has("%s/%s" % [r[0], r[1]]):
			missing.append("%s/%s" % [r[0], r[1]])
	t.check(missing.is_empty(), "every Tier 2 case row was proved (unproved: %s)" % ", ".join(missing))


static func _prove(t, ok: bool, phase: String, verb: String, msg: String) -> void:
	t.check(ok, "%s/%s/%s: %s" % [ID, phase, verb, msg])
	if ok:
		_proved["%s/%s" % [phase, verb]] = true


static func _world() -> Dictionary:
	return T1._world2()


static func _done(s: Dictionary) -> void:
	T1._done(s)


## Patrol guard `g` keeps no watch and will not see the shrine.
static func _off(d: PrayersBoardDirector, g: Person) -> bool:
	return not d.guard_watching(g) and d.patrol_eta(g) == INF


## `verb` on patrol guard `g`, the way the kit lands it.
static func _on(s: Dictionary, verb: String, g: Person) -> void:
	ClarityKit.apply(s, verb, g)
	T1._run(s, 5.0 if verb == "banish" else 1.0)  # (a lift takes him, then sets him down past the walls)


# --- t2_needs: strike near a doubter; kill or lead a brother away ---

static func _needs(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var house := Board._sign_house(s, "smite")
	t.check(house != null and d.hint_phase() == "t2_needs", "t2_needs/strike: the night opens in t2_needs, a house stands in a doubter's sight")
	if house != null:
		ClarityKit.apply(s, "strike", house)
		T1._run(s, 1.2)
		_prove(t, d.state_of(d.doubters[0]) == Need.READY, "t2_needs", "strike", "he sees it and is answered (%s)" % d.state_of(d.doubters[0]))
	_done(s)
	for verb: String in ["kill", "lead"]:
		s = _world()
		d = s.d
		var afraid := d.afraid[0]
		if verb == "lead":
			s["to"] = afraid.ground_pos + Vector2(PrayersBoardDirector.BROTHER_R + 3.0, 0.0)
		ClarityKit.apply(s, verb, d.brothers[0])
		T1._run(s, 1.5)
		_prove(t, d.state_of(afraid) == Need.READY, "t2_needs", verb, "the brother stops watching: the afraid is answered (%s)" % d.state_of(afraid))
		_done(s)


# --- t2_keeper: the answered wait for the shrine; the patrol is drawn off ---

static func _keeper(t) -> void:
	for verb: String in PATROL_VERBS:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		d._ready_set[d.doubters[0]] = true
		T1._run(s, 0.5)
		var phase := d.hint_phase()
		var g: Person = d.guards[0]
		var before := d.guard_watching(g)
		_on(s, verb, g)
		_prove(t, phase == "t2_keeper" and before and _off(d, g), "t2_keeper", verb, "the patrol guard is drawn off: he keeps no watch (phase %s; %s)" % [phase, _why(d, g)])
		_done(s)


# --- t2_waiting: the shrine stands, a patrol guard close by keeps the poor out; turned, they go in ---

static func _waiting(t) -> void:
	for verb: String in PATROL_VERBS:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		T1._raised(s)
		var g: Person = d.guards[0]
		Kit.arrive(g, d._walkable(d.door + Vector2(3.6, 0.0)))
		g.go_duty(g.ground_pos)
		d._leg[g] = d.beat.find(d.door)
		d._dwell[g] = -1000.0  # he stays by the shrine
		var p: Person = d.doubters[0]
		Board._wait_at_ring(s, p)
		T1._run(s, 2.0)
		var phase := d.hint_phase()
		var kept := d.state_of(p) in [Need.READY, Need.WAITING] and d.patrol_near()
		_on(s, verb, g)
		T1._until(s, 10.0, func() -> bool: return d.state_of(p) == Need.PRAYING)
		_prove(t, phase == "t2_waiting" and kept and d.state_of(p) == Need.PRAYING, "t2_waiting", verb,
			"kept out while he stood close; turned, the poor man goes in (phase %s, kept %s, now %s)" % [phase, kept, d.state_of(p)])
		_done(s)


# --- t2_praying: one prays; the patrol drawn off can never see it ---

static func _praying(t) -> void:
	for verb: String in PATROL_VERBS:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		T1._raised(s)
		T1._one_prays(s)
		var phase := d.hint_phase()
		var g: Person = d.guards[0]
		var before := d.guard_watching(g)
		_on(s, verb, g)
		_prove(t, phase in ["t2_praying", "t2_patrol"] and before and _off(d, g), "t2_praying", verb, "the patrol guard keeps no watch and will not come to see it (phase %s)" % phase)
		_done(s)


# --- t2_patrol: a patrol guard nears the shrine in use; turned, he never tears it down ---

static func _patrol(t) -> void:
	for verb: String in PATROL_VERBS:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		T1._raised(s)
		var p := T1._one_prays(s)
		var g: Person = d.guards[0]
		Kit.arrive(g, d._walkable(d.door + Vector2(9.0, 0.0)))
		T1._send_patrol(d, g)
		T1._until(s, 40.0, func() -> bool: return d.hint_phase() == "t2_patrol" or not d.shrine_up())
		var phase := d.hint_phase()
		_on(s, verb, g)
		T1._until(s, PrayersBoardDirector.PRAY + 2.0, func() -> bool: return d.believers.has(p) or not d.shrine_up())
		_prove(t, phase == "t2_patrol" and d.shrine_up() and d.torn == 0 and d.believers.has(p), "t2_patrol", verb,
			"turned, he never tears it down: the prayer ends and the man comes up a Believer (phase %s, torn %d)" % [phase, d.torn])
		_done(s)


# --- t2_report: a Faithful runs to the Temple ---

static func _report(t) -> void:
	for verb: String in ["kill", "seal", "lead"]:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		var runner: Person = d.guards[0]
		for f in d.faithful:
			if f != runner:
				Kit.arrive(f, d.temple_door + Vector2(40.0, 0.0))
		d._report(runner, d.temple_door)
		T1._run(s, 0.1)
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
		T1._run(s, 8.0)
		var stopped: bool = not r.is_open() or (not r.delivered and (not is_instance_valid(runner) or runner.ground_pos.distance_to(d.temple_door) > gap0 - 4.0))
		_prove(t, phase == "t2_report" and not r.delivered and stopped, "t2_report", verb, "he does not get in (phase %s, open %s)" % [phase, r.is_open()])
		_done(s)


static func _why(d: PrayersBoardDirector, g: Person) -> String:
	return "alive %s leaving %s outside %s mind %d watching %s eta %.1f dreamt %s at %s" % [g.is_alive(), d.is_leaving(g), Walls.outside(g.ground_pos), g.mind,
		d.guard_watching(g), d.patrol_eta(g), d.dreamt(g), g.ground_pos]

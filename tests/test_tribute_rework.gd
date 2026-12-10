extends RefCounted
## The King's Tribute rework (Tier 1 rework, Task 1): the board night's director (TributeDirector), its apply (TributeBoard), its text (TributeText) and the
## flags it adds to AssassinateDirector (visit_outdoors, no_hide, _start_at(), _knock_begin(), _knock_done()), every one off by default.
## Three collectors walk from 0:00, knock out of doors for COLLECT s, carry the coin to the Treasury; a QuotaLedger counts it (quota 50 of 100) and each counter
## of the design (§3.4) is one event: a kill, a way out of the walls, a sick-bed, a confusion at the door, a fright with coin, a burning, rotting or sealed house.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const State := AssassinateDirector.State
const DT := 0.05

## Verb proofs run once per process (the shared clarity test reads them too): "phase/verb" -> [ok, message].
static var _verb_cache: Dictionary = {}


static func run(t) -> void:
	# No camera: a view an earlier suite's battlefield left (test_mission_conquest) puts collectors off screen, and off screen a person
	# steps only on his own frames, which a headless loop that never advances a frame never reaches (he would stand still).
	var views := [Person.view, Structure.view]
	Person.view = Rect2()
	Structure.view = Rect2()
	_flags_default_off(t)
	_board_def(t)
	_setup(t)
	_knock(t)
	_kill_hands_over(t)
	_tie_and_nearest(t)
	_last_falls(t)
	_out_of_walls(t)
	_sick(t)
	_removed_once(t)
	_confused_at_door(t)
	_fright(t)
	_house_lost(t)
	_sealed(t)
	_treasury(t)
	_win_and_loss(t)
	_tags_and_hints(t)
	_why_not(t)
	_text(t)
	_nothing_loses(t)
	_variety(t)
	_proofs(t)
	_capital(t)
	_t1_knobs_default(t)
	_t1_stretch_unchanged(t)
	_t2_four_teams(t)
	_t2_guards(t)
	_t2_quota(t)
	_t2_guard_takes_over(t)
	_t2_nothing_loses(t)
	Person.view = views[0]
	Structure.view = views[1]


# ---------------------------------------------------------------- helpers

## The identity layout (T1-R14 picks: quota 50, each round as the design orders it): the tests below that name a house or a number use it.
const IDENTITY := [1, 0, 0, 0, 0, 0, 0]


static func _world(picks: Array = IDENTITY) -> Dictionary:
	var d := TributeDirector.new()
	d.variety = NightVariety.fixed(picks, 0, "tax_collector")
	return ClarityKit.world(TierBook.board("tax_collector"), d)


static func _run(s: Dictionary, seconds: float, walk := true) -> void:
	for i in roundi(seconds / DT):
		(s.crowd as Crowd).advance(DT)
		if walk:
			(s.crowd as Crowd).step_people(DT)
		(s.rules as Rules).advance(DT)


static func _banners(s: Dictionary, text: String) -> int:
	var n := 0
	for b: String in s.banners:
		n += 1 if b == text else 0
	return n


## `q` stands at the door of his current stop and has knocked: the knock has begun.
static func _knock_at(s: Dictionary, q: AssassinateDirector.Quarry) -> void:
	Kit.arrive(q.target, q.stop_doors[q.leg])
	_run(s, AssassinateDirector.TICK + DT * 2.0, false)


## Collector `q` has knocked at his first `n` doors and carries their coin: his round walked, the others' clocks held back (they stand where they are).
static func _carrying(s: Dictionary, q: AssassinateDirector.Quarry, n := 1) -> void:
	var d: TributeDirector = s.d
	for i in n:
		_knock_at(s, q)
		_run(s, TributeDirector.COLLECT + 0.5, false)
	d._tick_in = 0.0


## Everyone out of doors but `who` moved away, so a death at `who` has no witness.
static func _clear_round(crowd: Crowd, who: Person) -> void:
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if is_instance_valid(p) and p != who and not (p.profile != null and p.profile.role == CitizenProfile.Role.NOBLE) and p.ground_pos.distance_to(who.ground_pos) <= 5.0:
				p.ground_pos = who.ground_pos + Vector2(14.0, 0.0)


static func _kill(s: Dictionary, q: AssassinateDirector.Quarry) -> void:
	(s.crowd as Crowd)._field.kill(q.target, &"doom", q.target.ground_pos)
	_run(s, DT * 2.0, false)


# ---------------------------------------------------------------- the flags default off

static func _flags_default_off(t) -> void:
	var a := AssassinateDirector.new()
	var tc := TaxCollectorDirector.new()
	var inf := InformerDirector.new()
	var bi := BishopDirector.new()
	var ok := true
	for d: AssassinateDirector in [a, tc, inf, bi]:
		ok = ok and not d.visit_outdoors and not d.no_hide
	t.check(ok, "visit_outdoors and no_hide are off in the base, the single-star Tax Collector, The Informer and The Bishop")
	t.check(a._knock_begin(null) and a._start_at(null) == Vector2.INF, "the hooks do nothing by default: every door is knocked at, and a target is set down at the hideout's door")
	var tr := TributeDirector.new()
	t.check(tr is TaxCollectorDirector and tr.visit_outdoors and tr.no_hide and tr.walls_stop and tr.visit_seconds == TributeDirector.COLLECT
		and tr.guards == [0, 0, 0], "the board director is a TaxCollectorDirector with both flags on, the walls stopping, no guards")


# ---------------------------------------------------------------- the board def

static func _board_def(t) -> void:
	var single := MissionBook.tax_collector()
	var single_ok := single.director == TaxCollectorDirector and single.make_objectives.call()[0] is AssassinateObjective \
		and single.goal == "Stop the tax collector and his two deputies before the taxes reach the Citadel" and single.lose == "A collector reaches the Citadel, or dawn comes"
	t.check(single_ok, "the single-star def is unchanged (TaxCollectorDirector, AssassinateObjective, its goal and lose)")
	var m := TierBook.board("tax_collector")
	t.check(m != null and m.director == TributeDirector, "the board def runs a TributeDirector")
	var objs: Array = m.make_objectives.call()
	var has_assassinate := false
	for o: Objective in objs:
		has_assassinate = has_assassinate or o is AssassinateObjective
	t.check(objs.size() == 2 and objs[0] is QuotaObjective and objs[1] is ClockObjective and not has_assassinate,
		"its objectives are the quota and the dawn clock, no kill count")
	var bonuses: Array = m.make_bonuses.call()
	var unseen := false
	for b: Objective in bonuses:
		unseen = unseen or b is UnseenObjective
	t.check(unseen, "the shared Unseen reward is on the board night")
	t.check(m.goal != "" and m.lose != "" and m.brief.size() == 2 and m.goal_label != "", "goal, lose, brief and goal label are set (%s)" % m.goal)
	t.check(TierBook.board("tax_collector").goal == m.goal and MissionBook.tax_collector().director == TaxCollectorDirector,
		"building the board def twice, and the single star again, changes nothing")
	var all_text := (m.goal + " " + m.lose + " " + " ".join(m.brief)).to_lower()
	var named := PackedStringArray()
	for p: Dictionary in PowerBook.POWERS:
		var n := String(p.get("name", "")).to_lower()
		if n != "" and all_text.contains(n):
			named.append(n)
	t.check(named.is_empty(), "the goal, lose and brief name no power (%s)" % ", ".join(named))


# ---------------------------------------------------------------- 0:00

static func _setup(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var seen := {}
	var coin := 0
	for q in d.quarries:
		for h in q.stops:
			seen[h] = true
	for id in d.ledger.sources():
		coin += d.ledger.units(id)
	t.check(d.quarries.size() == 3 and seen.size() == 9 and d.ledger.sources().size() == 9, "three collectors, nine distinct houses (%d)" % seen.size())
	t.check(coin == 100 and d.ledger.quota == 50 and d.ledger.attainable() == 100, "100 coin in the houses, quota 50 (%d)" % coin)
	var by_house := PackedStringArray()
	for q in d.quarries:
		var row := []
		for h in q.stops:
			row.append(d.house_coin(h))
		by_house.append(str(row))
	t.check(by_house == PackedStringArray(["[15, 15, 10]", "[10, 10, 10]", "[10, 10, 10]"]), "coin per house as designed (%s)" % ", ".join(by_house))
	var walking := true
	var names := {}
	for q in d.quarries:
		walking = walking and q.state == State.WALKING and not q.target.inside and q.target.mind == Person.Mind.DUTY and q.guards.is_empty() \
			and q.target.goal().distance_to(q.stop_doors[0]) < 0.6 and q.target.profile.role == CitizenProfile.Role.NOBLE
		names[q.target] = true
	t.check(walking and names.size() == 3, "all three walk to their first door at 0:00, out of doors, with no guard")
	t.check(d.hideout == null, "no hideout")
	var starts_ok := true
	for i in 3:
		starts_ok = starts_ok and d.quarries[i].target.ground_pos.distance_to(TributeDirector.STARTS[i]) < 3.0
	t.check(starts_ok, "each collector was set down at his own start")
	t.check(d.quota_ledger() == d.ledger and d.hint_phase() == "round", "the ledger is the director's; the opening phase is the round")
	ClarityKit.done(s)


# ---------------------------------------------------------------- a knock

static func _knock(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	_clear_round(s.crowd, q.target)
	var door := q.stop_doors[0]
	var first := q.stops[0]
	_knock_at(s, q)
	t.check(q.state == State.VISITING and not q.target.inside and q.target.visible and d.knocking(q), "he arrives and knocks out of doors")
	t.check(absf(d.knock_left(q) - (TributeDirector.COLLECT - AssassinateDirector.TICK - DT * 2.0)) < 1.0 or d.knock_left(q) <= TributeDirector.COLLECT,
		"the knock counts down from COLLECT (%.1f)" % d.knock_left(q))
	t.check(d.ledger.carried_by(q.index) == 0 and d.house_coin(first) == 15, "the coin is not his until the knock is done")
	t.check(d._rings.held_by.call().has(q.index) and d._rings.spot(q.index).distance_to(door) < 1.5 and d._rings.r == TributeDirector.KNOCK_R,
		"the doorstep hush is held at his door while he knocks (ring %.1f)" % d._rings.r)
	t.check(TributeDirector.KNOCK_R > Crowd.DOOM_WITNESS, "the ring is wider than a Doom's witness reach")
	# Somebody idle on the step is turned away: no witness is left near the door.
	var bystander: Person = null
	for p in (s.crowd as Crowd).citizens:
		if is_instance_valid(p) and p != q.target and not p.inside and not d.busy(p):
			bystander = p
			break
	Kit.arrive(bystander, door + Vector2(1.2, 0.0))
	_run(s, 3.0)
	t.check(bystander.goal() != Vector2.INF and bystander.goal().distance_to(door) > TributeDirector.KNOCK_R, "a bystander on the step is turned away by the hush (sent to %s)" % bystander.goal())
	_run(s, TributeDirector.COLLECT + 1.0, false)
	t.check(q.state == State.WALKING and q.leg == 1 and d.ledger.carried_by(q.index) == 15 and d.house_coin(first) == 0 and d.satchel(q) == 15,
		"the knock done: the 15 coin are in his satchel and he walks to the next door")
	t.check(not d._rings.held_by.call().has(q.index), "the hush is let go when the knock ends")
	t.check(d.ledger.attainable() == 100 and d.ledger.secured == 0, "carried coin is still attainable")
	ClarityKit.done(s)


# ---------------------------------------------------------------- a kill hands his doors on

static func _kill_hands_over(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	_carrying(s, a, 1)
	var b_before := d.quarries[1].stops.size()
	var c_before := d.quarries[2].stops.size()
	_clear_round(s.crowd, a.target)
	var from := a.target.ground_pos
	_kill(s, a)
	var near_b := from.distance_to(d.quarries[1].target.ground_pos) <= from.distance_to(d.quarries[2].target.ground_pos)
	var taker := d.quarries[1] if near_b else d.quarries[2]
	var other := d.quarries[2] if near_b else d.quarries[1]
	t.check(a.dead and d.removed(a) and d.ledger.carried_by(a.index) == 0, "he falls: his satchel is lost")
	t.check(d.ledger.attainable() == 85 and not d.ledger.won(), "85 coin are still attainable: the quota is not out of reach")
	t.check(taker.stops.size() == (b_before if near_b else c_before) + 2 and taker.stop_doors.size() == taker.stops.size(), "his two unvisited houses go to the nearest living collector")
	t.check(taker.stops[taker.stops.size() - 2] == a.stops[1] and taker.stops[taker.stops.size() - 1] == a.stops[2], "appended in his order")
	t.check(other.stops.size() == (c_before if near_b else b_before), "the other collector's round is not touched")
	t.check(_banners(s, "A DEPUTY TAKES UP HIS ROUND") == 1 and _banners(s, "THE LAST COLLECTOR FALLS") == 0, "one banner: a deputy takes up his round")
	_run(s, 1.0, false)
	t.check(_banners(s, "A DEPUTY TAKES UP HIS ROUND") == 1 and d.collectors().size() == 2, "removed once: no second hand-over")
	ClarityKit.done(s)


## Equal distance: the lower index takes the doors (TR-4).
static func _tie_and_nearest(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	var at := Vector2(0.0, 0.0)
	Kit.arrive(a.target, at)
	Kit.arrive(d.quarries[1].target, at + Vector2(3.0, 0.0))
	Kit.arrive(d.quarries[2].target, at + Vector2(-3.0, 0.0))
	_clear_round(s.crowd, a.target)
	var before := d.quarries[1].stops.size()
	_kill(s, a)
	t.check(d.quarries[1].stops.size() == before + 3 and d.quarries[2].stops.size() == 3, "a tie goes to the lower index (B takes A's three houses)")
	ClarityKit.done(s)
	# The nearest by straight distance, not by round order.
	s = _world()
	d = s.d
	a = d.quarries[0]
	Kit.arrive(a.target, Vector2(0.0, 0.0))
	Kit.arrive(d.quarries[1].target, Vector2(9.0, 0.0))
	Kit.arrive(d.quarries[2].target, Vector2(-2.0, 0.0))
	_clear_round(s.crowd, a.target)
	_kill(s, a)
	t.check(d.quarries[2].stops.size() == 6 and d.quarries[1].stops.size() == 3, "the nearer collector (C, 2 away against B's 9) takes the doors")
	ClarityKit.done(s)


# ---------------------------------------------------------------- the last one falls

static func _last_falls(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var rules: Rules = s.rules
	for q in d.quarries:
		_clear_round(s.crowd, q.target)
	for i in 3:
		_kill(s, d.quarries[i])
	t.check(d.stopped() == 3 and d.ledger.won() and d.ledger.attainable() == 0, "all three removed: every house is lost and the quota is out of reach")
	t.check(_banners(s, "THE LAST COLLECTOR FALLS") == 1 and _banners(s, "A DEPUTY TAKES UP HIS ROUND") == 2, "two hand-overs, then the last falls")
	_run(s, DT * 3.0, false)
	t.check(rules.main_done or rules.finished, "the night is won at once")
	ClarityKit.done(s)


# ---------------------------------------------------------------- out of the walls, sick, once

static func _out_of_walls(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	_carrying(s, a, 1)
	Kit.arrive(a.target, ClarityKit.outside_point(a.target.ground_pos))
	_run(s, 0.6, false)
	t.check(a.state == State.OUT and d.removed(a) and d.satchel(a) == 0 and d.ledger.attainable() == 85, "out of the walls: stopped, his satchel lost")
	t.check(_banners(s, "A COLLECTOR LEAVES TOWN - HIS TAXES ARE LOST") == 1 and _banners(s, "A DEPUTY TAKES UP HIS ROUND") == 1, "banners: he leaves town, a deputy takes up his round")
	ClarityKit.done(s)


static func _sick(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var b := d.quarries[1]
	_carrying(s, b, 1)
	t.check(not d.quarry(b.target), "on the board the collector is no quarry: Blight sends him home sick")
	b.target.send_home_sick()
	_run(s, 0.6, false)
	t.check(b.state == State.OUT and d.removed(b) and d.satchel(b) == 0 and d.ledger.attainable() == 90,
		"sent home sick: removed, his satchel lost, his doors passed on (attainable %d)" % d.ledger.attainable())
	t.check(_banners(s, "A DEPUTY TAKES UP HIS ROUND") == 1, "banner as for a kill")
	ClarityKit.done(s)


static func _removed_once(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	_clear_round(s.crowd, a.target)
	Kit.arrive(a.target, ClarityKit.outside_point(a.target.ground_pos))
	_run(s, 0.6, false)
	var after_out := _banners(s, "A DEPUTY TAKES UP HIS ROUND")
	a.target.send_home_sick()
	_kill(s, a)
	_run(s, 1.0, false)
	t.check(after_out == 1 and _banners(s, "A DEPUTY TAKES UP HIS ROUND") == 1, "a collector removed one way and struck another is removed once")
	ClarityKit.done(s)


# ---------------------------------------------------------------- confused, frightened

static func _confused_at_door(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	_clear_round(s.crowd, q.target)
	_knock_at(s, q)
	var house := q.stops[0]
	ClarityKit.apply(s, "confuse", q.target)
	_run(s, DT * 3.0, false)
	t.check(d.house_coin(house) == 0 and d.ledger.attainable() == 85 and _banners(s, "THE DEBTOR SHUTS HIS DOOR") == 1,
		"confused at the door: that house is lost, the debtor shuts his door")
	t.check(q.state == State.WALKING and q.leg == 1 and not d.knocking(q) and not d._rings.held_by.call().has(q.index), "the knock ends and he is to walk on")
	_run(s, 0.5, false)
	t.check(_banners(s, "THE DEBTOR SHUTS HIS DOOR") == 1, "bannered once")
	ClarityKit.done(s)
	# Confused while walking: time only.
	s = _world()
	d = s.d
	q = d.quarries[0]
	_carrying(s, q, 1)
	var before := d.ledger.attainable()
	ClarityKit.apply(s, "confuse", q.target)
	_run(s, 0.6, false)
	t.check(d.ledger.attainable() == before and d.satchel(q) == 15 and _banners(s, "THE DEBTOR SHUTS HIS DOOR") == 0, "confused in the street: time only, he keeps the satchel")
	ClarityKit.done(s)


static func _fright(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	_carrying(s, q, 1)
	_clear_round(s.crowd, q.target)
	ClarityKit.apply(s, "scare", q.target)
	_run(s, 0.6, false)
	t.check(d.satchel(q) == 0 and d.ledger.attainable() == 85 and _banners(s, "THE COLLECTOR DROPS HIS SATCHEL") == 1,
		"frightened with coin: he drops the satchel (attainable %d)" % d.ledger.attainable())
	t.check(q.state == State.WALKING and q.alarms == 0 and d.dropped == 1, "he is not sent to hide: his round goes on")
	ClarityKit.done(s)
	# Frightened with an empty satchel: nothing.
	s = _world()
	d = s.d
	q = d.quarries[1]
	_clear_round(s.crowd, q.target)
	ClarityKit.apply(s, "scare", q.target)
	_run(s, 0.6, false)
	t.check(d.ledger.attainable() == 100 and _banners(s, "THE COLLECTOR DROPS HIS SATCHEL") == 0 and q.state == State.WALKING, "frightened with nothing in the satchel: no change")
	# With no_hide he resumes his round once the fright passes.
	_run(s, 25.0)
	t.check(q.state == State.WALKING and q.target.mind != Person.Mind.PANIC and q.target.goal() != Vector2.INF, "the fright passes and he resumes his round (%s)" % Person.Mind.keys()[q.target.mind])
	ClarityKit.done(s)


# ---------------------------------------------------------------- the houses

static func _house_lost(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var house := d.quarries[1].stops[2]
	(s.crowd as Crowd).fires.ignite(house, 0.6)
	_run(s, DT * 4.0, false)
	t.check(d.house_coin(house) == 0 and d.ledger.attainable() == 90 and _banners(s, "THE DEBTOR'S COIN IS LOST") == 1, "a house set alight: its coin is lost")
	ClarityKit.done(s)
	s = _world()
	d = s.d
	house = d.quarries[2].stops[1]
	house.set_blighted(true)
	_run(s, DT * 4.0, false)
	t.check(d.house_coin(house) == 0 and d.ledger.attainable() == 90 and _banners(s, "THE DEBTOR'S COIN IS LOST") == 1, "a house rotted: its coin is lost")
	# A collector whose house was lost walks on with nothing to take: no knock, no second loss.
	var q := d.quarries[2]
	q.leg = 1
	_knock_at(s, q)
	t.check(q.state != State.VISITING and q.leg == 2 and _banners(s, "THE DEBTOR'S COIN IS LOST") == 1, "he does not knock at a lost door")
	ClarityKit.done(s)
	# A house whose coin was taken is not lost again by a fire.
	s = _world()
	d = s.d
	var a := d.quarries[0]
	_carrying(s, a, 1)
	(s.crowd as Crowd).fires.ignite(a.stops[0], 0.6)
	_run(s, DT * 4.0, false)
	t.check(d.ledger.attainable() == 100 and _banners(s, "THE DEBTOR'S COIN IS LOST") == 0, "a house already paid burns for nothing")
	ClarityKit.done(s)


## A sealed NoLeaveFx centred on `at`, as the game's cast leaves it (ClarityKit.apply "seal").
static func _seal(s: Dictionary, at: Vector2) -> void:
	s["door"] = at
	ClarityKit.apply(s, "seal", at)
	(s.fx as NoLeaveFx).origin = at


static func _sealed(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	_clear_round(s.crowd, q.target)
	_seal(s, q.stop_doors[0])
	t.check(d.door_sealed(q.stop_doors[0]), "a sealed law over the door is read")
	_knock_at(s, q)
	t.check(q.state != State.VISITING and q.leg == 1 and d.house_coin(q.stops[0]) == 0 and d.ledger.attainable() == 85
		and _banners(s, "NO ONE COMES TO THE DOOR") == 1, "a door sealed when he arrives: that house is lost, nobody comes out, he walks on")
	ClarityKit.done(s)
	# Sealed while he knocks.
	s = _world()
	d = s.d
	q = d.quarries[1]
	_clear_round(s.crowd, q.target)
	_knock_at(s, q)
	_seal(s, q.stop_doors[0])
	_run(s, DT * 3.0, false)
	t.check(d.house_coin(q.stops[0]) == 0 and d.ledger.attainable() == 90 and _banners(s, "NO ONE COMES TO THE DOOR") == 1 and q.leg == 1,
		"sealed while he knocks: the house is lost and the knock ends")
	ClarityKit.done(s)
	# An unsealed (cast but not yet closed) law does not count.
	s = _world()
	d = s.d
	q = d.quarries[0]
	_clear_round(s.crowd, q.target)
	ClarityKit.apply(s, "seal", q.stop_doors[0])
	(s.fx as NoLeaveFx).origin = q.stop_doors[0]
	(s.fx as NoLeaveFx).sealed = false
	_knock_at(s, q)
	t.check(q.state == State.VISITING, "a law not yet sealed does not close the door")
	ClarityKit.done(s)


# ---------------------------------------------------------------- the Treasury

static func _treasury(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	var rules: Rules = s.rules
	_carrying(s, a, 3)
	t.check(a.leg == 3 and d.satchel(a) == 40 and d.hint_phase() == "treasury", "his round done: 40 coin in the satchel, bound for the Treasury")
	_clear_round(s.crowd, a.target)
	Kit.arrive(a.target, d.safe_at)
	_run(s, AssassinateDirector.TICK + DT * 2.0, false)
	t.check(a.state == State.SAFE and a.target.inside and d.ledger.secured == 40 and d.satchel(a) == 0 and _banners(s, "THE TRIBUTE IS IN") == 1,
		"at the Treasury he secures the 40 and is done for the night")
	t.check(not rules.finished and d.ledger.attainable() == 100 and not d.ledger.lost(), "no instant loss: 40 is under the quota")
	# (final review) One already in the Treasury who dies there later is removed of nothing: no banner, the ledger unchanged.
	a.dead = true
	_run(s, DT * 2.0, false)
	t.check(_banners(s, "THE LAST COLLECTOR FALLS") == 0 and _banners(s, "A DEPUTY TAKES UP HIS ROUND") == 0 and d.ledger.secured == 40
		and d.ledger.attainable() == 100, "a death in the Treasury after securing banners nothing and loses nothing")
	# A removal now hands nothing to the collector already safe.
	var b := d.quarries[1]
	_clear_round(s.crowd, b.target)
	_kill(s, b)
	var c := d.quarries[2]
	t.check(c.stops.size() == 6 and a.stops.size() == 3, "his doors go to a collector still on his rounds, never to one who is safe")
	ClarityKit.done(s)
	# The last on a round when the others are safe: his removal loses the houses.
	s = _world()
	d = s.d
	a = d.quarries[0]
	_carrying(s, a, 3)
	Kit.arrive(a.target, d.safe_at)
	_run(s, AssassinateDirector.TICK + DT * 2.0, false)
	for i in [1, 2]:
		_clear_round(s.crowd, d.quarries[i].target)
	_kill(s, d.quarries[1])
	_kill(s, d.quarries[2])
	t.check(d.lost_houses == 6, "the last fall counts the six houses lost (%d)" % d.lost_houses)
	t.check(d.ledger.attainable() == 40 and d.ledger.won() and _banners(s, "THE LAST COLLECTOR FALLS") == 1, "with one safe and the others removed, the houses are lost: won with 40 secured")
	ClarityKit.done(s)


static func _win_and_loss(t) -> void:
	# Six houses burn: 60 coin are lost at once, attainable 40: won.
	var s := _world()
	var d: TributeDirector = s.d
	var rules: Rules = s.rules
	var n := 0
	for q in d.quarries:
		for h in q.stops:
			if n < 6:
				(s.crowd as Crowd).fires.ignite(h, 0.6)
				n += 1
	_run(s, DT * 6.0, false)
	t.check(d.ledger.attainable() < 50 and d.ledger.won() and rules.objectives[0].check(rules) == Objective.Status.DONE, "attainable below 50: won at once")
	t.check(rules.main_done or rules.finished, "the night is decided")
	ClarityKit.done(s)
	# Secured 50 or more: lost at once.
	s = _world()
	d = s.d
	rules = s.rules
	for i in [0, 1]:
		var q := d.quarries[i]
		for h in q.stops:
			d.ledger.carry(d._id_of[h.get_instance_id()], q.index, d.house_coin(h))
		q.leg = q.stops.size()
		_clear_round(s.crowd, q.target)
		Kit.arrive(q.target, d.safe_at)
		_run(s, AssassinateDirector.TICK + DT * 2.0, false)
	t.check(d.ledger.secured == 70 and d.ledger.lost() and rules.finished and not rules.won, "secured 70 of a 50 quota: the night is lost")
	ClarityKit.done(s)


# ---------------------------------------------------------------- tags, phases

static func _tags_and_hints(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	var labels := Kit.labels(d)
	var collectors := 0
	var debtors := 0
	var treasury := 0
	for l: String in labels:
		collectors += 1 if l.begins_with("COLLECTOR - SATCHEL 0 - NEXT DOOR ") else 0
		debtors += 1 if l.begins_with("DEBTOR - ") else 0
		treasury += 1 if l == "TREASURY" else 0
	t.check(collectors == 3 and debtors == 9 and treasury == 1, "three collectors, nine debtors and the Treasury are tagged (%s)" % ", ".join(labels))
	t.check(Kit.edged(d, "COLLECTOR - SATCHEL 0 - NEXT DOOR " + UiTheme.clock(d.next_eta(q))) or d.tags()[0].edge, "a collector is pointed out from the edge")
	var eta := d.next_eta(q)
	t.check(eta > 5.0 and eta < 120.0 and d.hint_phase() == "round" and d.hint_seconds() == 0.0, "the walk to his door has an honest ETA (%.0f s) and the phase is the round" % eta)
	var before := d.next_eta(q)
	_run(s, 5.0)
	t.check(d.next_eta(q) < before - 1.0, "the ETA falls as he walks (%.1f -> %.1f)" % [before, d.next_eta(q)])
	_clear_round(s.crowd, q.target)
	_knock_at(s, q)
	var knock_label := ""
	for l: String in Kit.labels(d):
		if l.contains("KNOCKS"):
			knock_label = l
	t.check(knock_label.begins_with("COLLECTOR - SATCHEL 0 - KNOCKS 0:0"), "a knocking collector's tag counts the knock (%s)" % knock_label)
	t.check(d.hint_phase() == "knocking" and d.hint_seconds() > 0.0 and d.hint_seconds() <= TributeDirector.COLLECT, "phase knocking, the seconds are the knock left (%.1f)" % d.hint_seconds())
	_run(s, TributeDirector.COLLECT + 1.0, false)
	t.check(d.hint_phase() == "carrying" and d.hint_seconds() == 0.0, "carrying: a satchel, none knocking")
	var carry_label := ""
	for l: String in Kit.labels(d):
		if l.begins_with("COLLECTOR - SATCHEL 15 - NEXT DOOR "):
			carry_label = l
	t.check(carry_label != "", "his tag shows the satchel (%s)" % ", ".join(Kit.labels(d)))
	var house_label := false
	for l: String in Kit.labels(d):
		house_label = house_label or l == "DEBTOR - 15"
	t.check(house_label, "a debtor's tag shows his coin")
	# Priority: knocking > treasury > carrying > round.
	var b := d.quarries[1]
	_clear_round(s.crowd, b.target)
	_knock_at(s, b)
	t.check(d.hint_phase() == "knocking", "knocking outranks carrying")
	var phases := d.hint_phases()
	t.check(phases.has("round") and phases.has("knocking") and phases.has("carrying") and phases.has("treasury") and phases.has(""), "hint_phases lists the four board phases and the empty one")
	ClarityKit.done(s)
	# Treasury and decided.
	s = _world()
	d = s.d
	var a := d.quarries[0]
	_carrying(s, a, 3)
	var tl := Kit.labels(d)
	var bound := false
	for l: String in tl:
		bound = bound or l.begins_with("COLLECTOR - SATCHEL 40 - TREASURY ")
	t.check(bound and d.hint_phase() == "treasury", "bound for the Treasury: the tag says so and the phase is treasury")
	for id in d.ledger.sources():
		d.ledger.lose_source(id)
	d.ledger.lose_carried(a.index)
	t.check(d.ledger.won() and d.hint_phase() == "", "once decided the phase is empty")
	ClarityKit.done(s)


# ---------------------------------------------------------------- why-not banners

static func _why_not(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	_clear_round(s.crowd, a.target)
	ClarityKit.assert_read_only(t, s, "tribute round")
	# Confuse, lead, hold, lure on a walking collector with coin: he stops but keeps the satchel.
	_carrying(s, a, 1)
	_clear_round(s.crowd, a.target)
	for verb: String in ["confuse", "hold", "lure"]:
		var said := ClarityKit.apply_asked(s, verb, a.target)
		t.check(said == "HE STOPS, BUT KEEPS THE SATCHEL", "%s on a walking collector with coin: %s" % [verb, said])
		_run(s, 0.2, false)
		a.target.mind = Person.Mind.DUTY
		a.target.statuses.clear()
	# A scare on an empty satchel: nothing to take.
	var b := d.quarries[1]
	_clear_round(s.crowd, b.target)
	var said := ClarityKit.apply_asked(s, "scare", b.target)
	t.check(said == "NOTHING TO TAKE YET", "a scare on an empty satchel: %s" % said)
	# A scare on a full one counts.
	said = ClarityKit.apply_asked(s, "scare", a.target)
	t.check(said == "", "a scare on a satchel with coin counts: %s" % said)
	# A spark on a collector: he runs burning.
	said = ClarityKit.apply_asked(s, "burn", b.target, "ember")
	t.check(said == MissionDirector.BURN_BANNER, "a spark on a collector: %s" % said)
	# A kill on a collector who is not the last: his doors pass on.
	said = ClarityKit.apply_asked(s, "kill", b.target)
	t.check(said == "HIS DOORS PASS ON", "a kill on an empty-satchelled collector while others walk: %s" % said)
	ClarityKit.done(s)
	# A kill on a collector with coin in his satchel counts (the satchel is lost): no banner.
	s = _world()
	d = s.d
	a = d.quarries[0]
	_carrying(s, a, 1)
	_clear_round(s.crowd, a.target)
	said = ClarityKit.apply_asked(s, "kill", a.target)
	t.check(said == "", "a kill on a loaded satchel counts: %s" % said)
	ClarityKit.done(s)
	# A paid door: burn, rot or seal reaching only a house already collected.
	s = _world()
	d = s.d
	a = d.quarries[0]
	_carrying(s, a, 1)
	_clear_round(s.crowd, a.target)
	Kit.arrive(a.target, a.stops[0].center() + Vector2(30.0, 0.0))
	for verb: String in ["burn", "rot", "seal"]:
		var at: Vector2 = a.stops[0].center() if verb != "seal" else d._door_of[d._id_of[a.stops[0].get_instance_id()]]
		said = d.why_not(ClarityKit.DEFAULT_KEY[verb], at)
		t.check(said == "THE DOOR IS ALREADY PAID", "%s on a house already paid: %s" % [verb, said])
	# ... but on a house still holding coin it counts.
	for verb: String in ["burn", "rot", "seal"]:
		var at2: Vector2 = a.stops[1].center() if verb != "seal" else a.stop_doors[1]
		t.check(d.why_not(ClarityKit.DEFAULT_KEY[verb], at2) == "", "%s on a house with coin counts" % verb)
	t.check(d.why_not("ember", Vector2(-40.0, -40.0)) == "" and d.why_not("blight", Vector2(-40.0, -40.0)) == "", "a cast far from everything says nothing")
	ClarityKit.assert_read_only(t, s, "tribute carrying")
	ClarityKit.done(s)
	# The last collector's kill counts, no pass-on banner.
	s = _world()
	d = s.d
	for q in d.quarries:
		_clear_round(s.crowd, q.target)
	_kill(s, d.quarries[1])
	_kill(s, d.quarries[2])
	said = ClarityKit.apply_asked(s, "kill", d.quarries[0].target)
	t.check(said == "", "a kill on the last collector says nothing: %s" % said)
	ClarityKit.done(s)


# ---------------------------------------------------------------- text

const PHASES := ["round", "knocking", "carrying", "treasury"]


static func _text(t) -> void:
	var lines := PackedStringArray()
	var thin := PackedStringArray()
	var long := PackedStringArray()
	var named := PackedStringArray()
	for ph: String in PHASES:
		var key := "tax_collector." + ph
		var text := MissionHints.line("tax_collector", ph)
		if not MissionHints.has_line("tax_collector", ph):
			lines.append(ph)
			continue
		if MissionPlaystyles.in_text(text).size() < MissionPlaystyles.MIN_STYLES:
			thin.append(key)
		if UiTheme.wrap(MissionHints.filled(text, 999.0), Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			long.append(key)
		var low := text.to_lower()
		for p: Dictionary in PowerBook.POWERS:
			var n := String(p.get("name", "")).to_lower()
			if n != "" and low.contains(n):
				named.append(key + ":" + n)
	t.check(lines.is_empty(), "every board phase has a hint line (missing %s)" % ", ".join(lines))
	t.check(thin.is_empty(), "every board hint names verbs of at least three playstyles (%s)" % ", ".join(thin))
	t.check(long.is_empty(), "every board hint fits the plate filled with 999 (%s)" % ", ".join(long))
	t.check(named.is_empty(), "no hint names a power (%s)" % ", ".join(named))
	var steps := MissionSteps.board_steps("tax_collector")
	t.check(MissionSteps.steps("tax_collector").size() == 6 and steps.size() == 4 and MissionSteps.board_steps("warning").is_empty(),
		"the single-star mission keeps its six steps; the board has its own four")
	var board_def := TierBook.board("tax_collector")
	var single_def := MissionBook.tax_collector()
	t.check(MissionSteps.night_steps(board_def) == steps and MissionSteps.night_steps(single_def) == MissionSteps.steps("tax_collector"),
		"a board night reads the board steps, the single-star night its own")
	var step_ok := true
	var bad := PackedStringArray()
	for ph: String in PHASES:
		var i := MissionSteps.index_for(steps, ph)
		var ph_claimed: bool = i >= 0 and MissionSteps._claims(steps[i], ph)
		if not ph_claimed or String(steps[i]["t"]).length() > MissionSteps.MAX_LABEL:
			step_ok = false
			bad.append(ph)
	t.check(step_ok, "every board phase has its own step of at most %d characters (%s)" % [MissionSteps.MAX_LABEL, ", ".join(bad)])
	t.check(MissionSteps.steps("tax_collector")[0]["t"] == "Kill the collector (gold)" and MissionHints.line("tax_collector", "ready").begins_with("The first collector (gold) leaves"),
		"the single-star step and hint are unchanged")
	# The colours each line names are tags drawn in that phase.
	var s := _world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	_clear_round(s.crowd, q.target)
	ClarityKit.colours_ok(t, d, MissionHints.line("tax_collector", "round") + " " + String(steps[MissionSteps.index_for(steps, "round")]["t"]), "tribute round")
	_knock_at(s, q)
	ClarityKit.colours_ok(t, d, MissionHints.line("tax_collector", "knocking") + " " + String(steps[MissionSteps.index_for(steps, "knocking")]["t"]), "tribute knocking")
	_run(s, TributeDirector.COLLECT + 1.0, false)
	ClarityKit.colours_ok(t, d, MissionHints.line("tax_collector", "carrying") + " " + String(steps[MissionSteps.index_for(steps, "carrying")]["t"]), "tribute carrying")
	_carrying(s, q, 2)
	ClarityKit.colours_ok(t, d, MissionHints.line("tax_collector", "treasury") + " " + String(steps[MissionSteps.index_for(steps, "treasury")]["t"]), "tribute treasury")
	ClarityKit.done(s)


# ---------------------------------------------------------------- doing nothing

static func _nothing_loses(t) -> void:
	var s := _world()
	var d: TributeDirector = s.d
	var rules: Rules = s.rules
	_run(s, 150.0)
	t.check(rules.finished and not rules.won and d.ledger.lost() and d.ledger.secured >= 50 and rules.time_left > 0.0,
		"doing nothing loses before dawn: %d coin secured with %.0f s left" % [d.ledger.secured, rules.time_left])
	ClarityKit.done(s)


# ---------------------------------------------------------------- night-to-night variety (T1-R14, TR-14)

## The houses of each round, by where they stand (each world builds its own town), in the order the night walks them.
static func _rounds_of(d: TributeDirector) -> Array:
	var out := []
	for q in d.quarries:
		var ids := []
		for h in q.stops:
			ids.append(_key(h))
		out.append(ids)
	return out


static func _key(h: Structure) -> String:
	return str(h.center().snapped(Vector2(0.01, 0.01)))


static func _variety(t) -> void:
	# The text names no number: the quota is drawn, and the HUD shows the drawn one.
	var m := TierBook.board("tax_collector")
	var words := m.goal + " " + m.lose + " " + " ".join(m.brief)
	var digits := false
	for ch in words:
		digits = digits or (ch >= "0" and ch <= "9")
	t.check(not digits, "the goal, lose and brief name no number (%s)" % m.goal)
	# The identity layout: the design's rounds in order, quota 50.
	var s := _world()
	var d: TributeDirector = s.d
	var base := _rounds_of(d)
	var coin_of := {}
	for q in d.quarries:
		for h in q.stops:
			coin_of[_key(h)] = d.house_coin(h)
	t.check(d.quota == 50 and d.ledger.quota == 50 and d.round_orders == [[0, 1, 2], [0, 1, 2], [0, 1, 2]], "the identity picks give quota 50 and the design's order")
	ClarityKit.done(s)
	# Every quota: the ledger and the HUD carry it.
	for qi in TributeDirector.QUOTAS.size():
		var picks := IDENTITY.duplicate()
		picks[0] = qi
		s = _world(picks)
		d = s.d
		var want: int = TributeDirector.QUOTAS[qi]
		var hud := (s.rules as Rules).objectives[0].hud_text(s.rules)
		t.check(d.ledger.quota == want and d.ledger.attainable() == 100 and hud.contains("/%d " % want), "quota %d drawn: the ledger and the HUD carry it (%s)" % [want, hud])
		_run(s, 200.0)
		t.check((s.rules as Rules).finished and not (s.rules as Rules).won and d.ledger.secured >= want,
			"quota %d: doing nothing loses before dawn (%d secured, %.0f s left)" % [want, d.ledger.secured, (s.rules as Rules).time_left])
		ClarityKit.done(s)
	# Every round order (each collector's first house, then the rest either way), with the quota hardest for the town to meet: the same houses and coin, all three
	# on their way at 0:00 to the drawn first door, and doing nothing still loses before dawn.
	var hard := TributeDirector.QUOTAS.find(TributeDirector.QUOTAS.max())
	for first in 3:
		for flip in 2:
			# Each collector draws a different first house, and the flips alternate, so every collector meets every choice and mixed nights are built.
			var firsts := [first, (first + 1) % 3, (first + 2) % 3]
			var flips := [flip, 1 - flip, flip]
			var picks := [hard, firsts[0], flips[0], firsts[1], flips[1], firsts[2], flips[2]]
			s = _world(picks)
			d = s.d
			var rules: Rules = s.rules
			var got := _rounds_of(d)
			var same := true
			var coin_ok := d.ledger.attainable() == 100
			for i in 3:
				var rest: Array = [0, 1, 2].filter(func(k: int) -> bool: return k != firsts[i])
				if flips[i] == 1:
					rest.reverse()
				var want := []
				for k: int in [firsts[i]] + rest:
					want.append(base[i][k])
				same = same and got[i] == want and d.round_orders[i] == [firsts[i]] + rest
				for h in d.quarries[i].stops:
					coin_ok = coin_ok and d.house_coin(h) == int(coin_of.get(_key(h), -1))
			t.check(same and coin_ok, "picks %s: each round walks its houses in the drawn order, each with its own coin" % [picks])
			_run(s, 1.0)
			var out := true
			for q in d.quarries:
				out = out and q.state == State.WALKING and d.on_round(q) and q.target.goal().distance_to(q.stop_doors[0]) < 0.6
			t.check(out, "picks %s: all three are on their rounds at 0:00, each to his drawn first door" % [picks])
			_run(s, 199.0)
			t.check(rules.finished and not rules.won and d.ledger.lost(),
				"picks %s, quota %d: doing nothing loses before dawn (%d secured, %.0f s left)" % [picks, d.ledger.quota, d.ledger.secured, rules.time_left])
			ClarityKit.done(s)
	# The live path: with no stream set, the director draws its own from the crowd's night seed.
	s = ClarityKit.world(TierBook.board("tax_collector"))
	d = s.d
	t.check(d.variety != null and d.quota in TributeDirector.QUOTAS and d.ledger.quota == d.quota and d.round_orders.size() == 3,
		"with no stream set, the night draws its own (quota %d, orders %s)" % [d.quota, d.round_orders])
	ClarityKit.done(s)
	# The stream: a seed always gives the same night, and seeds spread over the choices.
	var seen := {}
	var quotas := {}
	for n in [1, 2, 3, 4, 5, 6]:
		var a := TributeDirector.new()
		a.variety = NightVariety.seeded(n, "tax_collector")
		s = ClarityKit.world(TierBook.board("tax_collector"), a)
		var key := "%d %s" % [a.quota, a.round_orders]
		ClarityKit.done(s)
		var b := TributeDirector.new()
		b.variety = NightVariety.seeded(n, "tax_collector")
		s = ClarityKit.world(TierBook.board("tax_collector"), b)
		t.check("%d %s" % [b.quota, b.round_orders] == key, "seed %d gives the same night twice (%s)" % [n, key])
		ClarityKit.done(s)
		seen[key] = true
		quotas[a.quota] = true
	t.check(seen.size() >= 4 and quotas.size() >= 2, "six seeds give %d layouts and %d quotas" % [seen.size(), quotas.size()])


# ---------------------------------------------------------------- the verbs each board line names (ClarityKit)

## Every verb a board hint names, proved by the game's own path (the shared clarity test reads these too). `sink` is Callable(ok, phase, verb, msg).
static func verb_proofs(t, sink: Callable) -> void:
	if _verb_cache.is_empty():
		_verb_cache = _prove_all()
	for key: String in _verb_cache:
		var row: Array = _verb_cache[key]
		sink.call(bool(row[0]), key.get_slice("/", 0), key.get_slice("/", 1), String(row[1]))


static func _proofs(t) -> void:
	var proved := PackedStringArray()
	verb_proofs(t, func(ok: bool, phase: String, verb: String, msg: String) -> void:
		proved.append("%s/%s" % [phase, verb])
		t.check(ok, "tax_collector/%s/%s: %s" % [phase, verb, msg]))
	var missing := PackedStringArray()
	for ph: String in PHASES:
		for text in ClarityKit.texts("tax_collector", ph):
			for verb in MissionVerbs.named_in(text):
				if not proved.has("%s/%s" % [ph, verb]):
					missing.append("%s/%s" % [ph, verb])
	t.check(missing.is_empty(), "every verb a board step or hint names has a proof (missing %s)" % ", ".join(missing))


static func _prove_all() -> Dictionary:
	var out := {}
	var rows := {}
	for ph: String in PHASES:
		for text in ClarityKit.texts("tax_collector", ph):
			for verb in MissionVerbs.named_in(text):
				rows["%s/%s" % [ph, verb]] = true
	for key: String in rows:
		out[key] = _prove_one(key.get_slice("/", 0), key.get_slice("/", 1))
	return out


## A world in `phase` ("round": every collector walking; "knocking": the first at his door; "carrying": the first with 15; "treasury": the first with his round done).
static func _phase_world(phase: String) -> Dictionary:
	var s := _world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	_clear_round(s.crowd, q.target)
	match phase:
		"knocking":
			_knock_at(s, q)
		"carrying":
			_carrying(s, q, 1)
		"treasury":
			_carrying(s, q, 3)
	_clear_round(s.crowd, q.target)
	return s


## [ok, message] for one "phase/verb": the verb lands on a collector (or a house) the way the game lands it, and what the line promises happens.
static func _prove_one(phase: String, verb: String) -> Array:
	var s := _phase_world(phase)
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	var ok := false
	var msg := ""
	var crowd: Crowd = s.crowd
	match verb:
		"kill":
			ClarityKit.apply(s, "kill", q.target)
			_run(s, DT * 3.0, false)
			ok = q.dead and d.removed(q) and d.satchel(q) == 0
			msg = "a kill on the collector removes him and his satchel"
		"banish":
			ClarityKit.apply(s, "banish", q.target)
			_run(s, 0.6, false)
			ok = q.state == State.OUT and d.removed(q)
			msg = "a banish sets him down outside the walls: stopped"
		"scare":
			var held := d.satchel(q)
			ClarityKit.apply(s, "scare", q.target)
			_run(s, 0.6, false)
			ok = d.satchel(q) == 0 and (held == 0 or d.dropped == 1) and q.state != State.OUT
			msg = "a scare makes him drop what he carries (%d)" % held
		"confuse":
			var house := q.stops[q.leg]
			ClarityKit.apply(s, "confuse", q.target)
			_run(s, DT * 3.0, false)
			ok = d.house_coin(house) == 0 and not d.knocking(q) and d.ledger.attainable() == 85
			msg = "a Discord at the door shuts it: the house is lost"
		"seal":
			if phase == "knocking":
				_seal(s, q.stop_doors[q.leg])
				_run(s, DT * 3.0, false)
				ok = d.ledger.attainable() == 85 and not d.knocking(q)
				msg = "a seal over the door he knocks at loses the house"
			else:
				var target := d.quarries[1]
				_seal(s, target.stop_doors[0])
				Kit.arrive(target.target, target.stop_doors[0])
				_run(s, AssassinateDirector.TICK + DT * 2.0, false)
				ok = d.ledger.attainable() == 90 and target.leg == 1 and not d.knocking(target)
				msg = "a seal over a door ahead of him loses the house before he knocks"
		"burn":
			var h := d.quarries[1].stops[0]
			crowd.fires.ignite(h, 0.6)
			_run(s, DT * 4.0, false)
			ok = d.house_coin(h) == 0 and d.ledger.attainable() == 90
			msg = "a fire in a house loses its coin"
		"rot":
			var h2 := d.quarries[1].stops[1]
			h2.set_blighted(true)
			_run(s, DT * 4.0, false)
			ok = d.house_coin(h2) == 0 and d.ledger.attainable() == 90
			msg = "a rotted house loses its coin"
		"lead":
			var near := q.target.ground_pos
			var out := ClarityKit.outside_point(near)
			var steps := 0
			Kit.arrive(q.target, near)
			s["to"] = out
			ClarityKit.apply(s, "lead", q.target)
			while steps < 4000 and not d.removed(q):
				_run(s, 0.5)
				steps += 10
				if not Walls.outside(q.target.ground_pos):
					continue
			ok = d.removed(q) and q.state == State.OUT
			msg = "a whisper that leads him out of the walls stops him (%s)" % State.keys()[q.state]
	ClarityKit.done(s)
	return [ok, msg]


# ---------------------------------------------------------------- the Capital (dev-only, final review)

## The board night played in the Capital (Mission.def_for: the board def moved into the town): three collectors walk from 0:00, every house of the
## town's rounds is a distinct source, and a short night runs without error.
static func _capital(t) -> void:
	City.use(&"capital")
	var def := MissionBook.in_city(TierBook.board("tax_collector", null), &"capital")
	var s := ClarityKit.world(def)
	var d := s.d as TributeDirector
	t.check(d != null, "the Capital's board night has the Tribute's director")
	if d != null:
		var houses := {}
		var walking := 0
		for q in d.quarries:
			walking += 1 if q.state == State.WALKING else 0
			for h in q.stops:
				houses[h.get_instance_id()] = true
		_run(s, 1.0)
		t.check(d.quarries.size() == 3 and houses.size() == d.ledger.sources().size() and houses.size() >= 6
			and d.ledger.attainable() >= TributeDirector.QUOTAS.max(), "Capital: three collectors, %d distinct houses, %d coin" % [houses.size(), d.ledger.attainable()])
		_run(s, 20.0)
		t.check(not (s.rules as Rules).finished or d.ledger.lost(), "Capital: twenty seconds of the night run")
	ClarityKit.done(s)
	City.use(&"aldermere")
	t.check(City.current().id() == &"aldermere", "the Capital Tribute test leaves Aldermere the active city")


# ---------------------------------------------------------------- Tier 2: four guarded teams (Mission Cards §6.2)

## A Tier 2 night (the board built at tier 2, so the profile's knobs tune the director) with the variety stream fixed to `picks` (identity by default: quota draw 1, every round as found).
const IDENTITY_T2 := [1, 0, 0, 0, 0, 0, 0, 0, 0]


static func _world_t2(picks: Array = IDENTITY_T2) -> Dictionary:
	var before := func(d: MissionDirector, _rules: Rules) -> void:
		(d as TributeDirector).variety = NightVariety.fixed(picks, 0, "tax_collector")
	return ClarityKit.world(TierBook.board("tax_collector", null, 2), null, before)


static func _t1_knobs_default(t) -> void:
	var d := TributeDirector.new()
	t.check(d.teams == 3 and d.guards_per_collector == 0 and d.coin_total == 100 and d.quota == TributeDirector.QUOTA, "the director's knobs default to Tier 1's: three teams, no guards, 100 coin, quota 50")
	var s := _world()
	var dd: TributeDirector = s.d
	t.check(dd.quarries.size() == 3 and dd.ledger.attainable() == 100 and dd.ledger.quota == 50, "a Tier 1 night is three teams, 100 coin, quota 50 though the tables now hold a 4th row")
	var guarded := false
	for q in dd.quarries:
		guarded = guarded or not q.guards.is_empty()
	t.check(not guarded, "a Tier 1 night has no guard with any collector")
	ClarityKit.done(s)


static func _t1_stretch_unchanged(t) -> void:
	var m1 := TierBook.board("tax_collector")
	var own := MissionBook.tax_collector().clock
	t.check(is_equal_approx(m1.stretch, TierBook.clock(1) / own), "tier 1's stretch is today's: the tier clock over the mission's own (%f)" % m1.stretch)
	var m2 := TierBook.board("tax_collector", null, 2)
	t.check(m2.stretch == 1.0 and m2.clock == TierBook.clock(2), "tier 2 keeps the Tier 1 event times (stretch 1.0) and moves only dawn (clock %f)" % m2.clock)


static func _t2_four_teams(t) -> void:
	var s := _world_t2()
	var d: TributeDirector = s.d
	var seen := {}
	var coin := 0
	for q in d.quarries:
		for h in q.stops:
			seen[h] = true
	for id in d.ledger.sources():
		coin += d.ledger.units(id)
	t.check(d.teams == 4 and d.quarries.size() == 4 and seen.size() == 12 and d.ledger.sources().size() == 12, "tier 2: four collectors, twelve distinct houses (%d)" % seen.size())
	t.check(coin == 130 and d.coin_total == 130 and d.ledger.attainable() == 130, "130 coin in the houses (%d)" % coin)
	var walking := true
	var names := {}
	for q in d.quarries:
		walking = walking and q.state == State.WALKING and not q.target.inside and q.stops.size() == 3 and q.target.goal().distance_to(q.stop_doors[0]) < 0.6
		names[q.target] = true
	t.check(walking and names.size() == 4, "all four walk to their first door at 0:00, out of doors, each with three doors")
	t.check(d.quarries[3].target.ground_pos.distance_to(TributeDirector.STARTS[3]) < 3.0, "the 4th team was set down at its own start")
	ClarityKit.done(s)
	# Every choice the night may draw keeps all four rounds walkable and the coin whole.
	for first in 3:
		for flip in 2:
			var picks := [0, first, flip, (first + 1) % 3, 1 - flip, (first + 2) % 3, flip, (first + 1) % 3, 1 - flip]
			s = _world_t2(picks)
			d = s.d
			var ok := d.quarries.size() == 4 and d.ledger.attainable() == 130
			for q in d.quarries:
				ok = ok and q.stops.size() == 3 and d.on_round(q) and q.target.goal().distance_to(q.stop_doors[0]) < 0.6
			t.check(ok, "tier 2 picks %s: four walkable rounds of three, 130 coin" % [picks])
			ClarityKit.done(s)


static func _t2_guards(t) -> void:
	var s := _world_t2()
	var d: TributeDirector = s.d
	var all := {}
	var one := true
	var near := true
	for q in d.quarries:
		one = one and q.guards.size() == 1
		for g in q.guards:
			all[g] = true
			near = near and (g as Person).ground_pos.distance_to(q.target.ground_pos) < 6.0
	t.check(d.guards_per_collector == 1 and one and all.size() == 4, "tier 2: one soldier walks with each collector, four different men")
	t.check(near, "each guard stands by his own collector at 0:00")
	_run(s, 8.0)
	var follow := true
	for q in d.quarries:
		var g: Person = q.guards[0]
		follow = follow and g.anchor.distance_to(q.target.ground_pos) < 3.0 and q.target.ground_pos.distance_to(TributeDirector.STARTS[q.index]) > 1.0
	t.check(follow, "the collectors set off and each guard is sent after him (his place follows the collector)")
	# A collector indoors (the base's door ring): his guard is sent to stand at the door he is in, not at his own ground position.
	var q0 := d.quarries[0]
	var h := q0.stops[q0.leg]
	q0.inside_of = h
	q0.target.inside = true
	q0.target.ground_pos = q0.stop_doors[q0.leg] + Vector2(0.0, -6.0)
	d._send_guards()
	t.check(q0.guards[0].anchor.distance_to(q0.stop_doors[q0.leg]) <= TributeDirector.DOOR_GUARD_R + 0.6, "a guard of a collector indoors stands at his door (%s vs %s)" % [q0.guards[0].anchor, q0.stop_doors[q0.leg]])
	q0.target.inside = false
	q0.inside_of = null
	ClarityKit.done(s)


static func _t2_quota(t) -> void:
	var s := _world_t2()
	var d: TributeDirector = s.d
	t.check(d.quota == 60 and d.ledger.quota == 60 and d.ledger.attainable() == 130, "tier 2: the crown needs 60 of 130 on the middle draw (quota %d)" % d.quota)
	var hud := (s.rules as Rules).objectives[0].hud_text(s.rules)
	t.check(hud.contains("/60 "), "the HUD carries the drawn quota (%s)" % hud)
	ClarityKit.done(s)
	for qi in 3:
		var picks := IDENTITY_T2.duplicate()
		picks[0] = qi
		s = _world_t2(picks)
		var want: int = [55, 60, 65][qi]
		t.check(s.d.ledger.quota == want and 130 - want + 1 >= 66, "draw %d: quota %d, so at least 66 of 130 (Tier 1's half) must be stopped (R10 b)" % [qi, want])
		ClarityKit.done(s)
	var u := TributeDirector.new()
	u.coin_total = 130
	u.variety = NightVariety.fixed([2, 0, 0], 0, "tax_collector")
	s = ClarityKit.world(TierBook.board("tax_collector"), u)
	t.check(u.quota == roundi(TributeDirector.QUOTAS[2] * 1.3), "with no quota tuned, the draw is scaled by coin_total / 100 (%d)" % u.quota)
	ClarityKit.done(s)


## R10 c: a collector who falls in his guard's sight leaves his satchel and unvisited doors to that guard, once per team.
static func _t2_guard_takes_over(t) -> void:
	var s := _world_t2()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	_carrying(s, q, 1)
	var coin := d.satchel(q)
	var guard: Person = q.guards[0]
	var left := d.houses_left(q).size()
	guard.ground_pos = q.target.ground_pos + Vector2(0.6, 0.0)  # (the test set the collector down at his door: his guard stands beside him)
	_kill(s, q)
	_run(s, 1.0, false)
	t.check(d.quarries.size() == 5 and d.quarries[4].target == guard and d.on_round(d.quarries[4]) and not d.on_round(q), "the guard who saw him fall becomes a collector of his own")
	t.check(d.satchel(d.quarries[4]) == coin and coin > 0 and d.houses_left(d.quarries[4]).size() == left, "he carries the satchel and the doors still due (%d coin, %d doors)" % [coin, left])
	t.check(_banners(s, TributeDirector.B_GUARD) == 1, "a plain banner says so")
	var tagged := false
	for tag: MapTag in d.tags():
		tagged = tagged or (tag.label.begins_with("DEPUTY") and tag.edge)
	t.check(tagged, "he is tagged like a collector, with an edge arrow")
	_kill(s, d.quarries[4])
	_run(s, 1.0, false)
	t.check(d.quarries.size() == 5 and d.satchel(d.quarries[4]) == 0, "a second fall in that team is final: no second replacement, the satchel is lost")
	ClarityKit.done(s)
	# A guard who fell with him takes nothing up.
	s = _world_t2()
	d = s.d
	q = d.quarries[1]
	q.guards[0].ground_pos = q.target.ground_pos + Vector2(0.6, 0.0)
	(s.crowd as Crowd)._field.kill(q.guards[0], &"doom", q.guards[0].ground_pos)
	_kill(s, q)
	_run(s, 1.0, false)
	t.check(d.quarries.size() == 4 and d.removed(q), "with the guard gone first, the ordinary removal follows")
	ClarityKit.done(s)


static func _t2_nothing_loses(t) -> void:
	var s := _world_t2()
	var d: TributeDirector = s.d
	var rules: Rules = s.rules
	_run(s, 280.0)
	t.check(rules.finished and not rules.won and d.ledger.lost() and d.ledger.secured >= d.ledger.quota, "tier 2: doing nothing loses (%d coin secured, %.0f s left)" % [d.ledger.secured, rules.time_left])
	ClarityKit.done(s)

extends RefCounted
## Powers that keep a dictionary of the people they hold, over a span in which some of them are freed and new ones come (Crowd.add_soldier()).
## In Godot two freed objects that stood at one address are equal dictionary keys: a loop over a dictionary with two such keys never ends, and a
## lookup by one finds the other's entry (2026-12-21: WarSquad.tally() took 46 GB). Each power here must keep every key apart from the others.
## Each check walks the dictionary with a cap before the power's own loops run on it, so a power that fails is reported and not left to hang.

const S = preload("res://tests/test_schism.gd")
const WISP := "res://src/fx/control/will_o_wisp.gd"
const MIND := "res://src/fx/dominion/clear_mind.gd"
const SCHISM := "res://src/fx/dominion/divine_schism.gd"
## New soldiers a round, and the rounds: the memory of a round's freed goes to the next round's.
const FRESH := 6
const ROUNDS := 12


static func run(t) -> void:
	_wisp(t)
	_clear_mind(t)
	_schism(t)


## Whether a loop over `d` takes one step a key and ends.
static func _ends(d: Dictionary) -> bool:
	var n := 0
	for k: Variant in d:
		n += 1
		if n > d.size():
			return false
	return n == d.size()


## FRESH new soldiers round `at`.
static func _come(crowd: Crowd, at: Vector2) -> Array[Person]:
	var out: Array[Person] = []
	for k in FRESH:
		var p := crowd.add_soldier(at)
		p.ground_pos = at + Vector2.RIGHT.rotated(TAU * float(k) / float(FRESH)) * 0.6
		out.append(p)
	return out


## They are gone from the town, their bodies freed.
static func _go(crowd: Crowd, people: Array[Person]) -> void:
	for p in people:
		crowd.soldiers.erase(p)
		crowd._field.remove(p)
		p.free()
	people.clear()


static func _wisp(t) -> void:
	var made := S._setup()
	var crowd: Crowd = made[0]
	S._scatter(crowd)
	var at: Vector2 = (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var fx: WillOWisp = FxTimeline.cast(load(WISP), made[5], at, {"mode": "enthrall"})
	var plain := {}  # the same people, keyed by themselves and never dropped: it shows that addresses did come back
	var took := 0
	var ok := true
	for r in ROUNDS:
		var fresh := _come(crowd, at)
		fx._process(WillOWisp.ENTHRALL_SCAN + 0.01)
		for p in fresh:
			took += int(p.mind == Person.Mind.COMPELLED)
			plain[p] = true
		_go(crowd, fresh)
		ok = _ends(fx._held)
		if not ok:
			break
	t.check(ok and took == FRESH * ROUNDS, "Will-o'-Wisp: the light's list of the held ends when many were freed (%d taken)" % took)
	t.check(not _ends(plain), "(some of them had stood at one address)")
	if ok:
		var last := _come(crowd, at)
		fx._process(WillOWisp.ENTHRALL_SCAN + 0.01)
		var held := last.filter(func(p: Person) -> bool: return p.mind == Person.Mind.COMPELLED).size()
		fx.end_now()
		var left := last.filter(func(p: Person) -> bool: return p.mind == Person.Mind.COMPELLED).size()
		t.check(held == FRESH and left == 0, "and the light going out lets go of those it still holds (%d held, %d left)" % [held, left])
	fx._held.clear()
	fx.free()
	S._done(made)


static func _clear_mind(t) -> void:
	var made := S._setup()
	var crowd: Crowd = made[0]
	S._scatter(crowd)
	var at: Vector2 = (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var fx: ClearMindFx = FxTimeline.cast(load(MIND), made[5], at, {"level": 5})
	fx._process(ClearMindFx.T_CAST + 0.01)
	var plain := {}
	var ok := true
	var ok_walk := true
	var sent := 0
	for r in ROUNDS:
		var fresh := _come(crowd, at)
		fx._process(ClearMindFx.JOIN_EVERY + 0.01)
		fx.follow_up(at, {})
		for p in fresh:
			sent += int(p.mind == Person.Mind.COMPELLED)
			plain[p] = true
		_go(crowd, fresh)
		ok = _ends(fx.entranced)
		ok_walk = _ends(fx.walkers)
		if not ok or not ok_walk:
			break
	t.check(ok, "Clear Mind: the list of the entranced ends when many were freed (%d taken)" % fx.taken)
	t.check(ok_walk and sent == FRESH * ROUNDS, "and so does the list of those sent walking (%d sent)" % sent)
	t.check(not _ends(plain), "(some of them had stood at one address)")
	if ok and ok_walk:
		var last := _come(crowd, at)
		fx._process(ClearMindFx.JOIN_EVERY + 0.01)
		var again := fx.follow_up(at, {})
		var held := last.filter(func(p: Person) -> bool: return p.mind == Person.Mind.COMPELLED).size()
		fx.end_now()
		var left := last.filter(func(p: Person) -> bool: return p.mind == Person.Mind.COMPELLED).size()
		t.check(again and held == FRESH and left == 0, "and the next click still sends the living, the end lets go of them (%d sent, %d left)" % [held, left])
	fx.entranced.clear()
	fx.walkers.clear()
	fx.free()
	S._done(made)


## Spreading Conflict draws in whoever stands beside a fighter, for as long as the schism lasts.
static func _schism(t) -> void:
	var made := S._setup()
	var crowd: Crowd = made[0]
	S._scatter(crowd)
	var at: Vector2 = (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var seed_: Person = S._fighter(crowd, 0)
	seed_.ground_pos = at
	var fx: DivineSchismFx = FxTimeline.cast(load(SCHISM), made[5], at, {"mode": "spreading"})
	fx._process(DivineSchismFx.T_BREAK + 0.5)
	var plain := {}
	var ok := true
	var drawn := 0
	for r in ROUNDS:
		var fresh := _come(crowd, at)
		fx._process(DivineSchismFx.RECRUIT_EVERY)
		for p in fresh:
			if p.side != 0:
				drawn += 1
				plain[p] = true
		_go(crowd, fresh)
		ok = _ends(fx._joined)
		if not ok:
			break
	t.check(ok and drawn > FRESH, "Divine Schism: the list of the threads ends when many were freed (%d drawn in)" % drawn)
	t.check(not _ends(plain), "(some of them had stood at one address)")
	if ok:
		fx._process(DivineSchismFx.THREAD_SECONDS)  # every thread has faded: nothing to draw, only the list to walk
		var threads := DivineSchismFx.Threads.new()
		threads.fx = fx
		threads._draw()
		threads.free()
		t.check(seed_.side != 0 and fx.members.has(seed_), "and the threads are looked through to the end, the first of them still on his side")
	fx._joined.clear()
	fx.free()
	S._done(made)

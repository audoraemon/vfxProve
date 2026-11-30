extends RefCounted
## The Death Mark adjustment (2026-11-28, the user's choices): a 2 s cooldown and 4.5 s to death at every level, and from level 2 the
## mark passes on (LEAPS 0, 1, 2, 3, 3): when a marked one dies of the mark it leaps to the nearest gawker standing at his body (ties
## by instance id), or after LEAP_WAIT to the nearest in the open within LOOK_R; none, and the chain ends. Never to someone inside,
## guised or already marked; a marked one inside or killed otherwise ends the chain; the Wake raises the last body; two casts run
## apart; one cast's lures are capped.

const DM := preload("res://tests/test_death_twist_deathmark.gd")
const RD := preload("res://tests/test_raise_dead.gd")
const DT := 0.05
const SCRIPT := "res://src/fx/death/death_mark.gd"


static func run(t) -> void:
	_numbers(t)
	_level_one(t)
	_leaps_per_level(t)
	_nearest(t)
	_tie(t)
	_fallback(t)
	_none(t)
	_never_takes(t)
	_inside_ends(t)
	_killed_ends(t)
	_wake_last(t)
	_two_casts(t)
	_one_mark(t)
	_cap(t)
	_text(t)
	_freed_gawker(t)
	_cut_short(t)


# --- Helpers ------------------------------------------------------------------------------------------------------------------

## A clear town with the nth citizen set calm at `at`.
static func _put(made: Array, n: int, at: Vector2) -> Person:
	var p: Person = (made[0] as Crowd).citizens[n]
	p.ground_pos = (made[1] as WalkGrid).nearest_walkable(at)
	p.mind = Person.Mind.CALM
	return p


## A cast at `level` on the 2nd citizen at the market, with `around` calm citizens (40 on) 2.0-3.0 off; runs to the first death and
## the first look. Returns [made, fx, first, around].
static func _start(level: int, around := 6) -> Array:
	var made := DM._setup()
	DM._clear_town(made[0])
	var spot := DM._spot(made)
	var first := _put(made, 2, spot)
	var ring: Array[Person] = []
	for k in around:
		var a := TAU * float(k) / float(around)
		ring.append(_put(made, 40 + k, spot + Vector2(cos(a), sin(a)) * (2.0 + 0.15 * float(k))))
	var fx: DeathMarkFx = FxTimeline.cast(load(SCRIPT), made[2], spot, {"level": level})
	fx._process(fx.lv_mark_time + 0.05)
	fx._process(0.6)
	return [made, fx, first, ring]


## The first gawker of the newest body that can take the mark, set down `off` from it (by default half a step back toward the
## cast, so the chain's bodies stay by the click and the ring 2.0 out never stands at one); one step.
static func _bring(fx: DeathMarkFx, off := Vector2.INF) -> Person:
	if off == Vector2.INF:
		var back := fx.origin - fx.body_at
		off = back.normalized() * 0.5 if back.length() > 0.01 else Vector2(0.0, 0.5)
	for p in fx._looked:
		if DeathMarkFx.can_take(p):
			p.ground_pos = fx.body_at + off
			fx._process(DT)
			return p
	return null


## The newest marked one runs to his death, and the first look at his body.
static func _due(fx: DeathMarkFx) -> void:
	fx._process(fx.lv_mark_time + 0.05)
	fx._process(0.6)


static func _end(made: Array, fx: DeathMarkFx) -> void:
	fx.end_now()
	fx.free()
	DM._done(made)


# --- The numbers --------------------------------------------------------------------------------------------------------------

static func _numbers(t) -> void:
	var want_leaps := [0, 1, 2, 3, 3]
	var all := true
	for lv in range(1, 6):
		all = all and is_equal_approx(PowerBook.cooldown("deathmark", lv), 2.0) \
			and is_equal_approx(float(PowerBook.level_stat("deathmark", lv, "MARK_TIME", 0.0)), 4.5) \
			and int(PowerBook.level_stat("deathmark", lv, "LEAPS", -1)) == want_leaps[lv - 1]
	t.check(all, "cooldown 2.0 and MARK_TIME 4.5 at every level; LEAPS 0, 1, 2, 3, 3")
	t.check(DeathMarkFx.MARK_TIME == 4.5 and DeathMarkFx.LEAPS == 0 and float(PowerBook.get_power("deathmark").cooldown) == 2.0,
		"level 1 is the effect's own consts and the row's cooldown")
	for lv in [1, 3, 5]:
		var made := DM._setup()
		DM._clear_town(made[0])
		var spot := DM._spot(made)
		_put(made, 2, spot)
		var fx: DeathMarkFx = FxTimeline.cast(load(SCRIPT), made[2], spot, {"level": lv})
		t.check(is_equal_approx(fx.lv_mark_time, 4.5) and fx.lv_leaps == want_leaps[lv - 1] and is_equal_approx(fx.duration, 4.5 + DummyEnemy.BODY_HOLD),
			"a level %d cast reads 4.5 s and %d leaps (%s, %d)" % [lv, want_leaps[lv - 1], fx.lv_mark_time, fx.lv_leaps])
		_end(made, fx)
	t.check(DeathMarkFx.LEAP_WAIT > 0.5 and DeathMarkFx.STAND_R >= DeathMarkFx.RING.y
		and DeathMarkFx.GAWKERS * DeathMarkFx.LURE_ROUNDS > DeathMarkFx.GAWKERS * ceili(DummyEnemy.BODY_HOLD / DeathMarkFx.LOOK_EVERY),
		"LEAP_WAIT outlasts the first look; the ring's gawkers stand within STAND_R; a lone body never meets the lure cap")


# --- The chain ----------------------------------------------------------------------------------------------------------------

static func _level_one(t) -> void:
	var s := _start(1)
	var fx: DeathMarkFx = s[1]
	var ring: Array = s[3]
	t.check(not (s[2] as Person).is_alive() and fx.chain_over and fx._seek_until < 0.0, "level 1: the marked dies at 4.5 s, and the chain is over")
	(ring[0] as Person).ground_pos = fx.body_at + Vector2(0.0, 0.4)
	fx._process(DeathMarkFx.LEAP_WAIT + 1.0)
	var frail := 0
	for p in ring:
		frail += 1 if DeathMarkFx.is_marked(p) else 0
	t.check(fx.leaps == 0 and frail == 0 and fx.bodies.size() == 1, "level 1 never leaps (a gawker at the body, and the wait over)")
	_end(s[0], fx)


static func _leaps_per_level(t) -> void:
	for lv in [2, 3, 4]:
		var s := _start(lv, 8)
		var fx: DeathMarkFx = s[1]
		var dead: Array[Person] = [s[2]]
		var ok := true
		for k in fx.lv_leaps:
			var g := _bring(fx)
			ok = ok and g != null and fx.leaps == k + 1 and DeathMarkFx.is_marked(g) and g.is_alive() and fx.marked == g and g.badge_left > 0.0
			var spot := g.ground_pos if g != null else Vector2.ZERO
			_due(fx)
			ok = ok and g != null and not g.is_alive() and g._kind == &"deathmark" and fx.body_at == spot
			dead.append(g)
		t.check(ok and fx.bodies.size() == lv, "level %d: the mark passes on %d times, each new one dies where he stands of the mark (%d bodies)"
			% [lv, fx.lv_leaps, fx.bodies.size()])
		var more := _bring(fx)
		fx._process(DeathMarkFx.LEAP_WAIT + 1.0)
		t.check(fx.chain_over and fx.leaps == fx.lv_leaps and (more == null or not DeathMarkFx.is_marked(more)),
			"level %d: and then it stops (a gawker at the last body stays unmarked)" % lv)
		_end(s[0], fx)


## The nearest gawker standing at the body takes it, not one further off, nor one still on his way.
static func _nearest(t) -> void:
	var s := _start(2)
	var fx: DeathMarkFx = s[1]
	var got: Array[Person] = []
	for p in fx._looked:
		if DeathMarkFx.can_take(p) and not got.has(p):
			got.append(p)
	t.check(got.size() >= 3, "(three gawkers come: %d)" % got.size())
	got[0].ground_pos = fx.body_at + Vector2(1.1, 0.0)
	got[1].ground_pos = fx.body_at + Vector2(0.0, 0.7)
	got[2].ground_pos = fx.body_at + Vector2(1.6, 0.0)  # still walking over
	fx._process(DT)
	t.check(fx.leaps == 1 and DeathMarkFx.is_marked(got[1]) and not DeathMarkFx.is_marked(got[0]) and not DeathMarkFx.is_marked(got[2]),
		"the nearest of the gawkers standing at the body takes the mark")
	_end(s[0], fx)


static func _tie(t) -> void:
	var s := _start(2)
	var fx: DeathMarkFx = s[1]
	var got: Array[Person] = []
	for p in fx._looked:
		if DeathMarkFx.can_take(p) and not got.has(p):
			got.append(p)
	var a := got[0]
	var b := got[1]
	a.ground_pos = fx.body_at + Vector2(0.5, 0.5)
	b.ground_pos = a.ground_pos
	fx._process(DT)
	var low := a if a.get_instance_id() < b.get_instance_id() else b
	var high := b if low == a else a
	t.check(DeathMarkFx.is_marked(low) and not DeathMarkFx.is_marked(high), "two at the same distance: the lower instance id takes it")
	_end(s[0], fx)


## No gawker stands at the body within LEAP_WAIT: the nearest in the open within LOOK_R takes it then, not before.
static func _fallback(t) -> void:
	var s := _start(2)
	var fx: DeathMarkFx = s[1]
	var made: Array = s[0]
	# One who never came to look (afraid: no lure takes him), nearer than every gawker.
	var afraid := _put(made, 70, fx.body_at + Vector2(-1.6, 0.0))
	afraid.mind = Person.Mind.PANIC
	var far := _put(made, 71, fx.body_at + Vector2(0.0, fx.lv_look_r + 0.5))
	far.mind = Person.Mind.PANIC
	fx._process(DeathMarkFx.LEAP_WAIT - 0.6 - DT * 2.0)
	t.check(fx.leaps == 0 and not DeathMarkFx.is_marked(afraid), "before LEAP_WAIT nobody takes it (the gawkers are still on their way)")
	fx._process(DT * 4.0)
	t.check(fx.leaps == 1 and DeathMarkFx.is_marked(afraid) and fx.marked == afraid,
		"after LEAP_WAIT the nearest in the open within LOOK_R takes it, gawker or not")
	t.check(not DeathMarkFx.is_marked(far), "one beyond LOOK_R is never taken")
	_end(made, fx)


static func _none(t) -> void:
	var s := _start(3, 0)
	var fx: DeathMarkFx = s[1]
	var made: Array = s[0]
	var far := _put(made, 71, fx.body_at + Vector2(fx.lv_look_r + 0.6, 0.0))
	fx._process(DeathMarkFx.LEAP_WAIT + DT)
	t.check(fx.chain_over and fx.leaps == 0 and not DeathMarkFx.is_marked(far), "nobody within LOOK_R: the chain ends")
	far.ground_pos = fx.body_at + Vector2(0.4, 0.0)
	fx._process(1.0)
	t.check(fx.leaps == 0 and not DeathMarkFx.is_marked(far), "and one who comes later is not taken")
	t.check(fx.duration <= fx._hold_end + 0.01, "the effect lasts the body's hold, no longer")
	_end(made, fx)


## Nobody inside, guised or already marked is taken: not as a gawker at the body, not as the nearest in the open.
static func _never_takes(t) -> void:
	var s := _start(2)
	var fx: DeathMarkFx = s[1]
	var made: Array = s[0]
	var got: Array[Person] = []
	for p in fx._looked:
		if DeathMarkFx.can_take(p) and not got.has(p):
			got.append(p)
	got[0].statuses[&"guise"] = 10.0
	got[0].ground_pos = fx.body_at + Vector2(0.3, 0.0)
	got[1].statuses[&"frail"] = 1.0  # another cast's mark
	got[1].ground_pos = fx.body_at + Vector2(0.4, 0.0)
	got[2].inside = true
	got[2].ground_pos = fx.body_at + Vector2(0.5, 0.0)
	fx._process(DT)
	t.check(fx.leaps == 0, "a guised, a marked and an indoor gawker at the body take nothing")
	for k in range(3, got.size()):
		got[k].ground_pos = fx.body_at + Vector2(0.0, 3.0)
		got[k].mind = Person.Mind.PANIC
	var open := _put(made, 72, fx.body_at + Vector2(-1.5, 0.0))
	open.mind = Person.Mind.PANIC
	fx._process(DeathMarkFx.LEAP_WAIT)
	t.check(fx.leaps == 1 and fx.marked == open and not DeathMarkFx.is_marked(got[0]) and not DeathMarkFx.is_marked(got[2]),
		"the nearest in the open is taken past them (%s)" % [fx.marked == open])
	got[0].statuses.erase(&"guise")
	got[1].statuses.erase(&"frail")
	got[2].inside = false
	_end(made, fx)


static func _inside_ends(t) -> void:
	var s := _start(3)
	var fx: DeathMarkFx = s[1]
	var g := _bring(fx)
	t.check(fx.leaps == 1 and DeathMarkFx.is_marked(g), "(the mark leaps once)")
	g.inside = true
	_due(fx)
	g.inside = false
	t.check(g.is_alive() and not DeathMarkFx.is_marked(g) and fx.chain_over and fx.bodies.size() == 1, "one gone inside before his time lives, and the chain ends")
	var more := _bring(fx)
	fx._process(DeathMarkFx.LEAP_WAIT + 1.0)
	t.check(fx.leaps == 1 and (more == null or not DeathMarkFx.is_marked(more)), "no leap from him, none from the old body")
	_end(s[0], fx)


static func _killed_ends(t) -> void:
	var s := _start(3)
	var fx: DeathMarkFx = s[1]
	var made: Array = s[0]
	var g := _bring(fx)
	(made[4] as EnemyField).kill(g, &"frenzy")
	_due(fx)
	t.check(not g.is_alive() and g._kind == &"frenzy" and fx.chain_over and fx.bodies.size() == 1 and fx.leaps == 1,
		"one killed by something else ends the chain (his is no mark death)")
	fx._process(DeathMarkFx.LEAP_WAIT + 1.0)
	var frail := 0
	for p in (made[0] as Crowd).citizens:
		frail += 1 if p.is_alive() and DeathMarkFx.is_marked(p) else 0
	t.check(frail == 0, "and nobody is marked after")
	_end(made, fx)


## Level 5: the chain's bodies do not rise on the way; the last one does.
static func _wake_last(t) -> void:
	var s := _start(5, 8)
	var fx: DeathMarkFx = s[1]
	var made: Array = s[0]
	var offs: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(-0.5, 0.0)]
	var ok := (made[0] as Crowd).remains.enabled
	for k in fx.lv_leaps:
		var g := _bring(fx, offs[k])
		ok = ok and g != null and fx.visitors == null
		_due(fx)
	t.check(ok and fx.leaps == 3 and fx.chain_over and fx.visitors == null and fx.bodies.size() == 4,
		"level 5: three leaps, four bodies, none risen on the way")
	var w: Person = null
	for p in fx._looked:
		if is_instance_valid(p) and p.is_alive():
			w = p
			break
	w.ground_pos = fx.body_at + Vector2(0.4, 0.0)
	fx._process(DT)
	t.check(fx.visitors != null and fx.raised == 1 and fx.visitors.living()[0].ground_pos.distance_to(fx.body_at) < 0.3,
		"a gawker at the last body sees it rise: the Wake raises the last body")
	_end(made, fx)


## Two casts at once, apart: each runs its own chain.
static func _two_casts(t) -> void:
	var made := DM._setup()
	DM._clear_town(made[0])
	var spot := DM._spot(made)
	var spot2 := (made[1] as WalkGrid).nearest_walkable(spot + Vector2(12.0, 0.0))
	var a1 := _put(made, 2, spot)
	var b1 := _put(made, 3, spot2)
	var ga := _put(made, 40, spot + Vector2(2.0, 0.5))
	var gb := _put(made, 41, spot2 + Vector2(2.0, 0.5))
	var fa: DeathMarkFx = FxTimeline.cast(load(SCRIPT), made[2], spot, {"level": 2})
	var fb: DeathMarkFx = FxTimeline.cast(load(SCRIPT), made[2], spot2, {"level": 2})
	t.check(fa.marked == a1 and fb.marked == b1, "two casts, two marked")
	for f in [fa, fb]:
		f._process(f.lv_mark_time + 0.05)
		f._process(0.6)
	t.check(fa._looked.has(ga) and not fa._looked.has(gb) and fb._looked.has(gb) and not fb._looked.has(ga), "each body draws its own gawkers")
	ga.ground_pos = fa.body_at + Vector2(0.4, 0.0)
	gb.ground_pos = fb.body_at + Vector2(0.4, 0.0)
	fa._process(DT)
	fb._process(DT)
	t.check(fa.marked == ga and fb.marked == gb and fa.leaps == 1 and fb.leaps == 1, "and each leaps to its own")
	fa.free()
	fb.free()
	DM._done(made)


## A person carries one mark (the user's ruling, 2026-11-29): a cast whose nearest is already marked is refused -- the effect cast
## directly marks no one, and the one beside him is not taken in his place.
static func _one_mark(t) -> void:
	var made := DM._setup()
	DM._clear_town(made[0])
	var spot := DM._spot(made)
	var p := _put(made, 2, spot)
	var fa: DeathMarkFx = FxTimeline.cast(load(SCRIPT), made[2], spot, {})
	var q := _put(made, 3, spot + Vector2(0.5, 0.0))
	t.check(fa.marked == p and DeathMarkFx.target_at(made[4], spot) == p and DeathMarkFx.refusal(made[4], spot) == "marked",
		"the aim still names the marked one, and the cast is refused (%s)" % DeathMarkFx.refusal(made[4], spot))
	var fb: DeathMarkFx = FxTimeline.cast(load(SCRIPT), made[2], spot, {})
	t.check(fb.marked == null and is_equal_approx(fb.duration, 1.0) and not DeathMarkFx.is_marked(q), "cast anyway, it marks no one: not the one beside him")
	t.check(DeathMarkFx.refusal(made[4], q.ground_pos + Vector2(0.3, 0.0)) == "", "a click nearest someone unmarked is not refused")
	fa.free()
	fb.free()
	DM._done(made)
	_refused(t)


## Through Rules.cast(), as Mind Whisper's recast: a Death Mark on the marked spends no Might, starts no cooldown, casts nothing and
## marks nobody; cast_refused says "marked" and refused_who names him.
static func _refused(t) -> void:
	var made := RD._setup()
	RD._clear_all(made)
	var crowd: Crowd = made[0]
	var ctx: FxContext = made[5]
	var spot := (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var p: Person = crowd.citizens[2]
	p.ground_pos = spot
	p.mind = Person.Mind.CALM
	var q: Person = crowd.citizens[3]
	q.ground_pos = spot + Vector2(0.5, 0.0)
	q.mind = Person.Mind.CALM
	var rules := Rules.new().setup(PackedStringArray(["deathmark"]), null, made[1], made[3], made[0], made[6], MissionBook.last_judgement())
	var made_fx: Array = []
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		var fx := FxTimeline.cast(sc, ctx, g, e)
		made_fx.append(fx)
		return fx
	rules.might = MightPool.make(6)
	var refused: Array = []
	rules.cast_refused.connect(func(slot: int, reason: String): refused.append([slot, reason]))
	var first := rules.cast(0, spot, {})
	var paid := rules.might.value
	t.check(first != null and DeathMarkFx.is_marked(p) and is_equal_approx(rules.cooldown_left(0), 2.0) and paid < 6.0,
		"(the first cast marks him, pays Might, and waits its 2 s)")
	rules._cooldowns.fill(0.0)
	first._process(1.0)  # past the cast's 0.8 s lock on the slots, still 3.5 s from its due
	var again := rules.cast(0, spot, {})
	t.check(again == null and refused == [[0, "marked"]] and rules.refused_who == p, "a recast on the marked is refused: \"marked\" (%s)" % [refused])
	t.check(rules.cooldown_left(0) == 0.0 and is_equal_approx(rules.might.value, paid) and made_fx.size() == 1,
		"no cooldown starts, no Might is spent, nothing is cast")
	t.check(not DeathMarkFx.is_marked(q), "and the one beside him is not marked")
	for fx in made_fx:
		(fx as Node).free()
	rules.free()
	RD._done(made)


## One cast lures at most GAWKERS x LURE_ROUNDS times, all its bodies together.
static func _cap(t) -> void:
	var s := _start(4, 10)
	var fx: DeathMarkFx = s[1]
	var cap := fx.lure_cap()
	t.check(cap == 11 * DeathMarkFx.LURE_ROUNDS and fx.gawked > 0, "(the level 4 cap is %d; %d came at the first look)" % [cap, fx.gawked])
	fx.gawked = cap - 3
	fx._look_in = 0.0
	fx._process(DT)
	t.check(fx.gawked == cap, "a look near the cap lures only up to it (%d of %d)" % [fx.gawked, cap])
	fx._look_in = 0.0
	fx._process(DT)
	t.check(fx.gawked == cap, "and past it no body draws anyone")
	_end(s[0], fx)


static func _text(t) -> void:
	t.check(PowerBook.level_change("deathmark", 2) == "leaps 0 -> 1, gawkers 8 -> 9, drawn from 4.0 -> 4.25",
		"level 2 reads the leap (%s)" % PowerBook.level_change("deathmark", 2))
	t.check(PowerBook.level_change("deathmark", 4) == "leaps 2 -> 3, gawkers 10 -> 11, drawn from 4.5 -> 4.75",
		"level 4 (%s)" % PowerBook.level_change("deathmark", 4))
	t.check(PowerBook.level_change("deathmark", 5) == "gawkers 11 -> 12, drawn from 4.75 -> 5.0, The Wake: the last body rises as a zombie",
		"level 5 keeps its three leaps and adds the Wake (%s)" % PowerBook.level_change("deathmark", 5))
	var row := PowerBook.get_power("deathmark")
	t.check(String(row.shape).contains("4.5 s") and String(row.shape).contains("passes to one who comes to look") and String(row.blurb).contains("pass"),
		"the shape and the blurb say the new numbers and the leap")


## Fix round 1 (C1): a gawker killed and freed by something else during the seek window is dropped, not a script error every frame:
## the chain still leaps to the next one, or (he was the only one) ends after LEAP_WAIT.
static func _freed_gawker(t) -> void:
	var s := _start(2)
	var fx: DeathMarkFx = s[1]
	var made: Array = s[0]
	var got: Array[Person] = []
	for p in fx._looked:
		if DeathMarkFx.can_take(p) and not got.has(p):
			got.append(p)
	var gone: Person = got[0]
	(made[4] as EnemyField).kill(gone, &"frenzy")
	gone.free()
	fx._process(DT)
	t.check(fx.leaps == 0 and fx._seek_until >= 0.0 and not fx._looked.any(func(q: Variant) -> bool: return not is_instance_valid(q)),
		"a freed gawker is dropped from the body's gawkers; the body still waits")
	got[1].ground_pos = fx.body_at + Vector2(0.4, 0.0)
	fx._process(DT)
	t.check(fx.leaps == 1 and fx.marked == got[1], "and the mark still leaps to the next gawker at the body")
	_end(made, fx)
	# The only gawker freed: the chain falls back after LEAP_WAIT and, with nobody in reach, ends cleanly.
	var s2 := _start(3, 1)
	var fx2: DeathMarkFx = s2[1]
	var made2: Array = s2[0]
	var only: Person = s2[3][0]
	t.check(fx2._looked.has(only), "(the one gawker came)")
	(made2[4] as EnemyField).kill(only, &"frenzy")
	only.free()
	fx2._process(DeathMarkFx.LEAP_WAIT + DT)
	t.check(fx2.chain_over and fx2.leaps == 0 and fx2._seek_until < 0.0, "the only gawker freed: the chain ends at LEAP_WAIT, no hang")
	_end(made2, fx2)
	# Level 5: a freed gawker at the last body does not stop the Wake.
	var s3 := _start(5, 8)
	var fx3: DeathMarkFx = s3[1]
	var offs: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(-0.5, 0.0)]
	for k in fx3.lv_leaps:
		_bring(fx3, offs[k])
		_due(fx3)
	var alive: Array[Person] = []
	for p in fx3._looked:
		if DeathMarkFx.can_take(p) and not alive.has(p):
			alive.append(p)
	(s3[0][4] as EnemyField).kill(alive[0], &"frenzy")
	alive[0].free()
	alive[1].ground_pos = fx3.body_at + Vector2(0.4, 0.0)
	fx3._process(DT)
	t.check(fx3.chain_over and fx3.visitors != null and fx3.raised == 1, "level 5: with a freed gawker among them, the Wake still raises the last body")
	_end(s3[0], fx3)


## Fix round 1 (I1): a mark cut short before it comes due (end_now at an act's end, a reset freeing the effect) is lifted: the one
## it was on is not frail, not slow, wears no skull, walks at his own pace and may be marked again. One that came due is left be.
static func _cut_short(t) -> void:
	var made := DM._setup()
	DM._clear_town(made[0])
	var spot := DM._spot(made)
	var p := _put(made, 2, spot)
	var pace := p._mind_speed()
	var fx: DeathMarkFx = FxTimeline.cast(load(SCRIPT), made[2], spot, {})
	t.check(DeathMarkFx.is_marked(p) and p.statuses.has(&"slow") and p.badge_left > 0.0, "(marked: frail, slow, the skull)")
	fx._process(1.0)
	fx.end_now()
	t.check(p.is_alive() and not DeathMarkFx.is_marked(p) and not p.statuses.has(&"slow") and p.badge_left == 0.0
		and is_equal_approx(p.walk_speed, pace) and is_equal_approx(p._mind_speed(), pace),
		"end_now mid-fuse lifts the mark: not frail, not slow, no skull, his own pace")
	var again: DeathMarkFx = FxTimeline.cast(load(SCRIPT), made[2], spot, {})
	t.check(again.marked == p, "and he may be marked again")
	# Torn down without end_now (a reset frees it inside a live tree: _exit_tree).
	again._exit_tree()
	again.free()
	t.check(not DeathMarkFx.is_marked(p) and not p.statuses.has(&"slow"), "freed without end_now (_exit_tree): the mark is lifted too")
	fx.free()
	# A chain's carrier mid-fuse at the act's end is lifted as well; the first, already dead of the mark, is left as he lies.
	DM._done(made)
	var s := _start(2)
	var fx2: DeathMarkFx = s[1]
	var g := _bring(fx2)
	t.check(DeathMarkFx.is_marked(g), "(the mark leapt)")
	fx2.end_now()
	t.check(g.is_alive() and not DeathMarkFx.is_marked(g) and not g.statuses.has(&"slow") and not (s[2] as Person).is_alive(),
		"end_now lifts a leapt mark too, and the dead stay dead")
	fx2.free()
	DM._done(s[0])

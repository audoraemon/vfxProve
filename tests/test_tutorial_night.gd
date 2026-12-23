extends RefCounted
## The guided first night (tutorial Task 8; spec 7, TUT-2, TUT-7..TUT-10, TUT-14, TUT-15): TutorialNight.dress() on a fresh god's Warning, and
## TutorialNightDirector -- one watchman at the Main Gate, held (no clock, cooldown or Might moves, no cast) until release(), then his countdown
## of SET_OFF_AFTER; lost as The Warning is (a Herald in the Temple, never a toll alone); no Father's Return; out_spot(); and each god type's
## Warning policy casts the key its m_arm card arms.

const DT := 0.05
const GodT1 := preload("res://tools/dev/routes/god_t1.gd")
const Routes := preload("res://tests/test_god_routes.gd")


static func run(t) -> void:
	_def(t)
	_one_watchman(t)
	_held_then_lost(t)
	_not_guided(t)
	_relay(t)
	_wishes(t)
	_out_spot(t)
	_m_arm_casts(t)


## The fresh god of `type`'s guided def (GodNight.def_for with TutorialNight.ID).
static func _tut_def(type := "ruin") -> MissionDef:
	return GodNight.def_for(GodSlot.make(1, type, TutorialNight.SEED), TutorialNight.ID)


## The guided night's world (as tests/test_starfall.gd's _world, on the tutorial def), its casts recorded (none reach the town), `guided` set
## before the first step; with `lantern` the night's Lantern (a Herald night) is attached, so the night can be lost in the Temple.
static func _world(type := "ruin", guided := false, lantern := false, look := Town.Look.DAY) -> Dictionary:
	var def := _tut_def(type)
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = def.response_profile(ResponseProfile.DEFAULT)
	crowd.spawn()
	var loadout := GodT1.loadout(type)
	var rules := Rules.new().setup(loadout, null, env, field, crowd, town, def)
	var calls: Array = []
	var cells: Array[FxTimeline] = []
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		calls.append({"at": g, "extra": e})
		if sc == NoLeaveFx:  # (Decree's policy waits on the cell it laid, as tests/test_god_routes.gd's recorder hands it one)
			var fx := NoLeaveFx.new()
			fx.origin = g
			cells.append(fx)
			return fx
		return null
	var keys: Array[String] = []
	rules.cast_made.connect(func(_slot: int, key: String, _at: Vector2) -> void: keys.append(key))
	var director := def.make_director() as TutorialNightDirector
	director.setup(rules, crowd, town, null)
	director.guided = guided
	rules.director = director
	if lantern:
		rules.lantern = LanternWatch.new().setup(rules, crowd, town, null, def.lantern)
	NightRules.apply(crowd, look, director.reserved.duplicate(), 5, director)
	var banners: Array[String] = []
	rules.banner.connect(func(text: String) -> void: banners.append(text))
	var slots := {}
	for i in loadout.size():
		slots[loadout[i]] = i
	return {"env": env, "town": town, "field": field, "world": world, "crowd": crowd, "rules": rules, "d": director, "def": def,
		"banners": banners, "calls": calls, "cells": cells, "keys": keys, "slots": slots}


static func _done(s: Dictionary) -> void:
	for fx: FxTimeline in s.cells:
		if is_instance_valid(fx):
			fx.free()
	var rules: Rules = s.rules
	rules.teardown()
	rules.free()
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()


## One frame of the night: the crowd thinks and walks, then the Rules (and through them the director).
static func _step(s: Dictionary) -> void:
	Person.frame_no += 1
	(s.crowd as Crowd).advance(DT)
	(s.crowd as Crowd).step_people(DT)
	(s.rules as Rules).advance(DT)


static func _run(s: Dictionary, seconds: float) -> void:
	for i in roundi(seconds / DT):
		_step(s)


## TUT-7: the guided def is The Warning's board def re-dressed: id "warning", the director, 1.5 x the Tier 1 clock, the words for one warning, and the
## night lost as The Warning is (TUT-15). The ordinary Warning's def is untouched.
static func _def(t) -> void:
	var def := _tut_def()
	t.check(def.id == "warning" and def.director == TutorialNightDirector and is_equal_approx(def.clock, 450.0),
		"the guided def: id warning, TutorialNightDirector, 450 s (%s, %.1f)" % [def.id, def.clock])
	t.check(def.brief == PackedStringArray(["One star falls over the town.", "One watchman saw it. He will run to wake the bell."]), "its brief: one watchman (%s)" % [def.brief])
	t.check(def.goal == "Stop the warning before it reaches the Temple" and def.goal_label == "The warning dies", "its goal: one warning (%s / %s)" % [def.goal, def.goal_label])
	t.check(def.lose == "The warning reaches the Temple, or dawn comes with it alive", "TUT-15: lost in the Temple or at dawn, never by a toll alone (%s)" % def.lose)
	var faith := GodSlot.make(1, "ruin", TutorialNight.SEED)
	faith.bought["clock"] = 1
	t.check(is_equal_approx(TutorialNight.dress(TierBook.board("warning"), faith).clock, 450.0 + faith.extra_clock()) and faith.extra_clock() > 0.0,
		"the god's Faith clock is added to the guided clock")
	var plain := GodNight.def_for(GodSlot.make(1, "ruin", TutorialNight.SEED), "warning")
	t.check(plain.director == StarfallDirector and is_equal_approx(plain.clock, TierBook.clock(1)), "the ordinary Warning keeps its director and clock")
	t.check(TutorialNight.SEED == 1 and is_equal_approx(TutorialNight.CLOCK_MULT, 1.5), "the guided night's seed and clock factor")


## TUT-9: one watchman at the Main Gate's post, no layout drawn (the default night, no NightVariety stream).
static func _one_watchman(t) -> void:
	var s := _world()
	var d: TutorialNightDirector = s.d
	t.check(d.stars_total() == 1 and d.layout.is_empty() and d.post_of(0).distance_to(StarfallDirector.STARS[1][1]) < 1.0,
		"one star, no layout, his post the Main Gate's (%d, %s, %s)" % [d.stars_total(), d.layout, d.post_of(0)])
	t.check(d.stars[0].post_name == "THE MAIN GATE", "he keeps the Main Gate")
	_done(s)


## A guided night never released: 120 s and nothing moves but the town; then release() (once) starts his countdown, and with nothing done he sets off,
## the bell tolls (not a loss, TUT-15), and the night is lost when the Herald reaches the Temple, before dawn.
static func _held_then_lost(t) -> void:
	var s := _world("ruin", true, true)
	var d: TutorialNightDirector = s.d
	var rules: Rules = s.rules
	rules.might = MightPool.for_tier(1)
	rules.might.value = 1.0
	rules._cooldowns[1] = 5.0
	var cools := rules._cooldowns.duplicate()
	_run(s, 120.0)
	t.check(not d.night_released and d.holds_time() and not d.casts_open() and d.at_post(0), "120 s guided: still held, his post kept")
	t.check(is_equal_approx(rules.time_left, 450.0) and rules._cooldowns == cools and is_equal_approx(rules.might.value, 1.0),
		"no clock, cooldown or Might moved (%.1f, %s, %.2f)" % [rules.time_left, rules._cooldowns, rules.might.value])
	t.check(not rules.finished and d.threats().is_empty() and d.step_seconds() == 0.0 and d.sets_off_in(0) == INF, "not finished, nothing threatens, no countdown")
	t.check(rules.refusal(0) == "plan" and d.refused_words(0, "plan") == TutorialNightDirector.REFUSED and d.refused_words(0, "cooldown") == "",
		"a cast is refused while held, with the card's words")
	var held := false
	for m in d.tags():
		held = held or (m.label == TutorialNightDirector.HELD_TAG and m.who == d.watchman(0))
	t.check(held, "his tag reads %s" % TutorialNightDirector.HELD_TAG)
	var stops := d.tour()
	var clean := stops.size() == 3
	for st: Array in stops:
		var text := String(st[1])
		clean = clean and not text.to_lower().contains("inf") and not text.contains("-")
	t.check(clean and String(stops[0][1]) == TutorialNightDirector.HELD_TOUR and String(stops[2][1]).contains("Temple"),
		"the tour: his post (no clock), the bellkeeper, the Temple (%s)" % [stops])
	var said := s.banners as Array
	t.check(said.has(TutorialNightDirector.STOP_BANNER) and not said.has("STOP THE WARNINGS"), "one warning's banner (%s)" % [said])
	d.release()
	t.near(d.sets_off_in(0), 40.0, 0.1, "released: he sets off in SET_OFF_AFTER")
	d.release()
	t.near(d.sets_off_in(0), 40.0, 0.1, "a second release changes nothing")
	t.check(d.casts_open() and not d.holds_time() and rules.refusal(0) == "", "released: the night runs and powers may be cast")
	var tag := ""
	for m in d.tags():
		if m.who == d.watchman(0):
			tag = m.label
	t.check(tag == "WATCHMAN - SETS OFF IN %s" % UiTheme.clock(d.sets_off_in(0)) and tag != TutorialNightDirector.HELD_TAG, "his tag counts down (%s)" % tag)
	var off := -1.0
	var tolled_finished := true
	var tolled := false
	var elapsed := 0.0
	while not rules.finished and elapsed < 460.0:
		_step(s)
		elapsed += DT
		if off < 0.0 and not d.at_post(0):
			off = elapsed
		if not tolled and rules.lantern.tolled:
			tolled = true
			tolled_finished = rules.finished
	t.check(off > 0.0 and off <= 41.0, "with nothing done he sets off by 41 s (%.2f)" % off)
	t.check(tolled and not tolled_finished, "TUT-15: the bell tolled and the night was not lost by it")
	t.check(rules.finished and not rules.won and rules.over_reason == "lantern" and rules.time_left > 0.0,
		"lost when the Herald reaches the Temple, before dawn (%s, %.0f s left)" % [rules.over_reason, rules.time_left])
	_done(s)


## Not guided: released on the first step, his countdown from 0:00.
static func _not_guided(t) -> void:
	var s := _world()
	var d: TutorialNightDirector = s.d
	t.check(not d.night_released and d.holds_time(), "before the first step the night holds")
	_step(s)
	t.check(d.night_released and d.casts_open(), "not guided: released on the first step")
	t.near(d.sets_off_in(0), 40.0, 0.1, "his countdown runs from 0:00")
	_done(s)


## A seen kill at his post relays, as on the board's Warning (tests/test_starfall.gd's relays == 1 cases): the warning lives on in the witness.
static func _relay(t) -> void:
	var s := _world()
	var d: TutorialNightDirector = s.d
	var crowd: Crowd = s.crowd
	_run(s, 0.3)
	var w := d.stars[0]
	var m := w.messenger
	t.check(d.at_post(0) and m != null, "he holds his post")
	var witness: Person = null
	for p in crowd.citizens:
		if p != m and p != crowd.bell.keeper and p.profile != null and p.profile.role == CitizenProfile.Role.RESIDENT and not p.inside:
			witness = p
			break
	var keep: Array = [m, witness]
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		var n := 0
		for p in group:
			if is_instance_valid(p) and not keep.has(p) and p.ground_pos.distance_to(m.ground_pos) <= Crowd.DOOM_WITNESS + 4.0:
				n += 1
				p.ground_pos = m.ground_pos + Vector2(Crowd.DOOM_WITNESS + 8.0, 0.0).rotated(float(n))
	witness.ground_pos = m.ground_pos + Vector2(1.0, 0.0)
	(s.field as EnemyField).kill(m, &"doom", m.ground_pos)
	_run(s, 0.3)
	t.check(not w.warning_dead and w.relays == 1 and w.messenger == witness and not (s.rules as Rules).finished,
		"a seen kill: the witness carries the warning on (relays %d, dead %s)" % [w.relays, w.warning_dead])
	_done(s)


## TUT-10: A Father's Return is refused (it asks the player to let the warning go by); Eyes of the Crown fits the lesson and stays.
static func _wishes(t) -> void:
	var s := _world()
	var d: TutorialNightDirector = s.d
	var father := WishPool.find("fathers_return")
	var eyes := WishPool.find("eyes_of_the_crown")
	t.check(father != null and eyes != null, "both wishes are in the pool")
	t.check(not d.wish_fits(father) and d.wish_fits(eyes) and d.wish_fits(null) and d.wish_fits(WishPool.find("sacred_mercy")),
		"no Father's Return; the Crown's eye and the rest fit")
	_done(s)


## Passage's target (Task 9): walkable ground outside the walls, near his post.
static func _out_spot(t) -> void:
	var s := _world()
	var d: TutorialNightDirector = s.d
	var at := d.out_spot()
	t.check(Walls.outside(at) and at.distance_to(d.post_of(0)) < 10.0 and (s.crowd as Crowd)._grid.walkable(at),
		"out_spot: walkable, outside the walls, %.1f from his post" % at.distance_to(d.post_of(0)))
	_done(s)


## TUT-14 (F14): for each god type, the Warning policy's first look at the guided night (released, he holds his post) casts the key m_arm arms.
static func _m_arm_casts(t) -> void:
	for type: String in GodTree.RING:
		var s := _world(type, false, false, Town.Look.NIGHT)
		var d: TutorialNightDirector = s.d
		_run(s, 1.2)
		var armed := String(TipBook.resolved(&"m_arm", type).until).trim_prefix("armed:")
		var did := GodT1.act("warning", type, Routes.FakeBc.new(), {"rules": s.rules, "slots": s.slots, "d": d, "crowd": s.crowd, "memo": {}, "mission": null})
		var keys: Array[String] = s.keys
		t.check(d.at_post(0) and did != "" and not keys.is_empty() and keys[0] == armed,
			"%s: the policy's first cast is %s, the key m_arm arms (%s: %s)" % [type, armed, keys, did])
		_done(s)

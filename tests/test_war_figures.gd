extends RefCounted
## Crusade War figures (Task 4): a named design with its stand-in, a per-person reach, swing and blow scale, streaks in one
## batched layer, sides under FightRule.OTHER_SIDE, and the risen passing over a director's spared side. Every default leaves a
## town person as it was.

const CDT := preload("res://tests/test_crusade_director.gd")
const DT := 0.05
const PIN := 4242
const NAMES := ["crusader_footman", "pikeman", "crossbowman", "holy_knight", "flagellant", "war_priest", "standard_bearer",
	"champion", "militia_spear", "militia_archer", "zealot_brawler", "shield_veteran", "prophet", "halcyon_rider", "halcyon_rider_captain"]


static func _setup() -> Array:
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn()
	var visitors := Visitors.new().setup(field, crowd, grid, world)
	return [crowd, env, grid, field, world, visitors]


static func _done(made: Array) -> void:
	(made[5] as Visitors).clear()
	(made[0] as Crowd).clear()
	(made[4] as Node).free()


static func _clear_town(crowd: Crowd) -> void:
	var i := 0
	for person in crowd.citizens + crowd.soldiers:
		person.ground_pos = Vector2(-27.0 + float(i % 20) * 0.3, -27.0 + float(i / 20) * 0.3)
		person.mind = Person.Mind.CALM
		person.hold_pace(PIN, 0.0)
		i += 1


static func run(t) -> void:
	_designs(t)
	_new_moves(t)
	_engine_crews(t)
	_shots(t)
	var made := _setup()
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	_clear_town(crowd)
	_sides(t, crowd, at)
	_reach(t, crowd, at)
	_scale(t, crowd, at)
	_risen(t, made, at)
	_done(made)


## A named design wears its own art (the war atlas has all 13 since Task 12); empty picks today's design for every role and corps.
static func _designs(t) -> void:
	for n in NAMES:
		t.check(PeopleArt.has(n) and not PeopleArt.STAND_INS.has(n), "'%s' is in an atlas and needs no stand-in" % n)
		t.check(PeopleArt.design_named(n, true) == n, "design_named('%s') is its own design" % n)
	t.check(PeopleArt.design_named("no_such_figure", true) == PeopleArt.FALLBACK_SOLDIER
		and PeopleArt.design_named("no_such_figure", false) == PeopleArt.FALLBACK_CITIZEN, "an unknown name falls back to the soldier's or citizen's")
	t.check(PeopleArt.design_named("guard", false) == "guard", "a design the atlas has is worn as it is")
	var world := Node2D.new()
	var p := Person.new()
	world.add_child(p)
	p.soldier = true
	p.design_wanted = "crusader_footman"
	t.check(p._design() == "crusader_footman", "design_wanted 'crusader_footman' wears its own design")
	# A name the atlas lacks wears the soldier's fallback until it is there.
	p.design_wanted = "no_such_figure"
	t.check(p._design() == PeopleArt.FALLBACK_SOLDIER, "an unknown design_wanted wears the soldier's fallback")
	var designs: Dictionary = PeopleArt.manifest().designs
	designs["crusader_fixture"] = designs["escort"]
	PeopleArt._info = {}
	PeopleArt.generation += 1
	p.design_wanted = "crusader_fixture"
	t.check(PeopleArt.design_named("crusader_fixture", true) == "crusader_fixture", "a fixture entry in the manifest is worn as its own")
	t.check(p._design() == "crusader_fixture", "and the person wears it (the cache follows the wanted name)")
	designs.erase("crusader_fixture")
	PeopleArt._info = {}
	PeopleArt.generation += 1
	p.design_wanted = ""
	t.check(p._design() == "guard", "empty design_wanted is back to the corps' design")
	# Every role and corps: no name set picks exactly today's design.
	var same := true
	for corps in Person.Corps.values():
		for role in CitizenProfile.Role.values():
			for sol in [false, true]:
				var q := Person.new()
				world.add_child(q)
				q.soldier = sol
				q.corps = corps
				q.profile = CitizenProfile.new()
				q.profile.role = role
				q._look = 0.4
				if q._design() != PeopleArt.design_for(sol, role, corps, 0.4):
					same = false
	t.check(same, "no design_wanted picks today's design for every role and corps")
	world.free()


static func _shots(t) -> void:
	var w := WarShots.new()
	for i in 100:
		w.add(Vector2(float(i), 0.0), Vector2(float(i), 5.0), i % 2)
	t.check(w.live() == WarShots.CAP, "100 streaks leave %d alive: the buffer holds no more than %d" % [w.live(), WarShots.CAP])
	t.check(w.segments().size() == 2 * WarShots.CAP and w._colours().size() == WarShots.CAP, "one segment and one colour per live streak, for one draw call")
	w.step(0.1)
	t.check(w.live() == WarShots.CAP, "still alive 0.1 s on")
	w.step(0.2)
	t.check(w.live() == 0 and w.segments().is_empty(), "every streak is gone after %.2f s" % WarShots.LIFE)
	w.add(Vector2.ZERO, Vector2(4.0, 0.0))
	w.step(0.05)
	var seg := w.segments()
	t.check(seg.size() == 2 and seg[1].distance_to(Iso.ground_to_screen(Vector2.ZERO)) > 0.0, "a fresh streak is on its way")
	w.free()


## Two sides fight each other; side-0 bystanders are never picked.
static func _sides(t, crowd: Crowd, at: Vector2) -> void:
	var a: Person = crowd.soldiers[0]
	var b: Person = crowd.soldiers[1]
	var by: Person = crowd.soldiers[2]
	for p in [a, b, by]:
		p.free_pace(PIN)
		p.state = DummyEnemy.State.WANDER
	a.ground_pos = at
	b.ground_pos = at + Vector2(1.5, 0.0)
	by.ground_pos = at + Vector2(0.5, 0.0)  # nearer than the foe, on no side
	a.side = 1
	b.side = 2
	by.side = 0
	a.fight(null, 20.0, Person.SOLDIER_BLOW, Person.FightRule.OTHER_SIDE, 6.0)
	a.tick(DT)
	a.tick(DT)
	t.check(a.fight_target == b, "a side-1 fighter goes for the side-2 one, past a nearer bystander on no side")
	var before := by.health
	for i in 60:
		a.tick(DT)
	t.check(is_equal_approx(by.health, before), "the bystander is never struck")
	a.stop_fighting()
	for p in [a, b, by]:
		p.side = 0
		p.hold_pace(PIN, 0.0)


## A ranged fighter strikes from afar, once per swing, with a streak each time; the default reach does not.
static func _reach(t, crowd: Crowd, at: Vector2) -> void:
	var a: Person = crowd.soldiers[0]
	var b: Person = crowd.soldiers[1]
	for p in [a, b]:
		p.free_pace(PIN)
		p.state = DummyEnemy.State.WANDER
		p.stop_fighting()
		p.health = 100.0
		p.side = 0
	a.side = 1
	b.side = 2
	t.check(a.fight_reach == Person.FIGHT_REACH and a.fight_swing == Person.FIGHT_SWING and a.blow_scale == 1.0 and a.draw_scale == 1.0
		and a.shot_layer == null and a.design_wanted == "", "every default is today's")
	var shots := WarShots.new()
	a.ground_pos = at
	b.ground_pos = at + Vector2(6.0, 0.0)
	a.fight_reach = 7.0
	a.fight_swing = 2.0
	a.shot_layer = shots
	a.shot_kind = WarShots.Kind.BOLT
	a.fight(b, 20.0, 0.35, Person.FightRule.TARGET_ONLY, 8.0)
	var hits := 0
	var last := b.health
	var swings := 0.0
	for i in roundi(4.5 / DT):
		a.tick(DT)
		b.ground_pos = at + Vector2(6.0, 0.0)
		if b.health < last:
			hits += 1
			last = b.health
	swings = 4.5
	t.check(hits >= 2 and hits <= 3 and shots.live() >= 1 and a.ground_pos.distance_to(at) < 0.5,
		"from 6 units, with a reach of 7 and a swing of 2 s, it shot %d times in %.1f s without stepping up (%s)" % [hits, swings, a.ground_pos])
	t.check(is_equal_approx(100.0 - b.health, 0.35 * hits), "each hit took the blow (%.2f)" % (100.0 - b.health))
	t.check(shots._count == hits, "one streak per swing (%d streaks, %d hits)" % [shots._count, hits])
	# The default reach: out of 6 units it walks up rather than strike.
	a.stop_fighting()
	a.fight_reach = Person.FIGHT_REACH
	a.shot_layer = null
	a.ground_pos = at
	b.ground_pos = at + Vector2(6.0, 0.0)
	last = b.health
	a.fight(b, 20.0, 0.35, Person.FightRule.TARGET_ONLY, 8.0)
	for i in 10:
		a.tick(DT)
	t.check(b.health == last, "a fighter at the default reach does not strike from 6 units")
	a.stop_fighting()
	shots.free()
	for p in [a, b]:
		p.fight_swing = Person.FIGHT_SWING
		p.side = 0
		p.hold_pace(PIN, 0.0)


## The aura multiplies the blow; the draw scale widens the sprite's rect.
static func _scale(t, crowd: Crowd, at: Vector2) -> void:
	var a: Person = crowd.soldiers[0]
	var b: Person = crowd.soldiers[1]
	for p in [a, b]:
		p.free_pace(PIN)
		p.state = DummyEnemy.State.WANDER
		p.stop_fighting()
		p.health = 100.0
	a.ground_pos = at
	b.ground_pos = at + Vector2(0.3, 0.0)
	a.blow_scale = 1.25
	a.fight(b, 20.0, 0.5, Person.FightRule.TARGET_ONLY)
	for i in 4:
		a.tick(DT)
	t.near(100.0 - b.health, 0.5 * 1.25, 0.0001, "blow_scale 1.25 hurts by 1.25 x the blow")
	a.stop_fighting()
	a.blow_scale = 1.0
	for p in [a, b]:
		p.hold_pace(PIN, 0.0)


## A risen zombie under a director that spares side 1 never targets a side-1 person while a side-2 one is within reach.
static func _risen(t, made: Array, at: Vector2) -> void:
	var crowd: Crowd = made[0]
	var v: Visitors = made[5]
	_clear_town(crowd)
	var c1: Person = crowd.citizens[0]
	var c2: Person = crowd.citizens[1]
	c1.ground_pos = at + Vector2(1.0, 0.0)
	c2.ground_pos = at + Vector2(4.0, 0.0)
	c1.side = 1
	c2.side = 2
	var r := Remains.Remain.new()
	r.pos = at
	r.design = PeopleArt.design_for(false, 0, 0, 0.1)
	r.kind = &"frenzy"
	var z := DeathParts.zombie(v, r, false)
	v.give(z, {"no_bite": true})
	for i in 12:
		v.step(DT)
	t.check(z.target == c1, "with no director's hook the zombie hunts the nearest living (side 1, 1 unit off)")
	v.clear()
	v = Visitors.new().setup(made[3], crowd, made[2], made[4])
	made[5] = v
	var director := MissionDirector.new()
	t.check(not director.spares_from_risen(c1), "a plain director spares nobody")
	crowd.mission_risen.append(func(p: Person) -> bool: return p.side == 1)
	z = DeathParts.zombie(v, r, false)
	v.give(z, {"no_bite": true})
	for i in 4:
		v.step(DT)
	t.check(z.target == c2, "under a director that spares side 1 it hunts the side-2 person 4 units off, not the side-1 one at 1")
	c2.ground_pos = at + Vector2(40.0, 0.0)
	for i in 14:
		v.step(DT)
	t.check(z.target == null, "with only the spared side in reach it hunts nobody")
	crowd.mission_risen.clear()
	c1.side = 0
	c2.side = 0


## Crusade War 4 C2: push, haul and load are appended to ANIMS; the 17 old moves keep their indices; a design without art for one draws `work`.
static func _new_moves(t) -> void:
	var old := [&"idle", &"walk", &"run", &"stumble", &"death", &"scream", &"lurch", &"swing", &"getup", &"pray", &"point", &"lookup", &"cower", &"talk", &"work", &"dig", &"douse"]
	var same := true
	for i in old.size():
		same = same and PeopleArt.ANIMS[i] == old[i]
	t.check(same and PeopleArt.ANIMS.size() == 20 and PeopleArt.ANIMS[17] == &"push" and PeopleArt.ANIMS[18] == &"haul" and PeopleArt.ANIMS[19] == &"load", "the 17 old moves keep their indices; push, haul and load come after")
	t.check(PeopleArt.FPS_AT.size() == 20 and PeopleArt.ONCE_AT.size() == 20 and PeopleArt.FPS[&"push"] == PeopleArt.FPS_AT[17] and PeopleArt.ONCE_AT[19] and not PeopleArt.ONCE_AT[17] and not PeopleArt.ONCE_AT[18], "each new move has its rate and hold flag (the load plays once)")
	SpriteArt.set_enabled(true)
	var made := _setup()
	var crowd: Crowd = made[0]
	var at := (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var p := crowd.add_soldier(at)
	p.design_wanted = "crusader_footman"
	var design := p._design()
	var push := PeopleArt.ANIMS.find(&"push")
	var haul := PeopleArt.ANIMS.find(&"haul")
	var load_i := PeopleArt.ANIMS.find(&"load")
	var work := PeopleArt.ANIMS.find(&"work")
	# CW4 C3: the footman's sheet owns the crew clips: each move is his own art, in all four facings (the west two are the east two mirrored).
	t.check(design == "crusader_footman", "the soldier wears the crusader footman (%s)" % design)
	for mv in [push, haul, load_i]:
		t.check(PeopleArt.has_anim(design, mv), "%s has art of its own for %s" % [design, PeopleArt.ANIMS[mv]])
		var counts := []
		for f in 4:
			counts.append(PeopleArt.frame_count(design, PeopleArt.ANIMS[mv], f))
		t.check(counts.min() >= 4 and counts[0] == counts[1] and counts[2] == counts[3], "%s has frames in all four facings (%s)" % [PeopleArt.ANIMS[mv], str(counts)])
	t.check(not PeopleArt.has_anim("no_such_design", work) and not PeopleArt.has_anim(design, 99), "an unknown design or move has none")
	t.check(not PeopleArt.has_anim(design, 14), "%s has no art of its own for work (has_anim is false)" % design)
	p.show_crew(push, 1.0, 0.5)
	t.check((p._sprite_pose_code() >> 2 & 31) == push, "shown, the footman draws push at the phase he is given")
	p.show_crew(push, 0.0)
	# A design with work art but none of push (a townsman) still draws `work` when his crew shows push; one with neither keeps what he did.
	var worker := ""
	for d in PeopleArt.manifest().designs:
		if PeopleArt.has_anim(d, work) and not PeopleArt.has_anim(d, push):
			worker = d
			break
	t.check(worker != "", "some design has work art and no push art (%s)" % worker)
	var q := crowd.add_soldier(at)
	q.design_wanted = worker
	var before := q._sprite_pose_code()
	q.show_crew(push, 1.0)
	t.check((q._sprite_pose_code() >> 2 & 31) == work, "a design without push draws work (%s)" % worker)
	q.show_crew(push, 0.0)
	t.check(q._sprite_pose_code() == before, "when the show runs out the pose is as before")
	q.free()
	p.free()
	_done(made)


## The crews at their engines in a real crusade: the ram's crew stand behind it, push as it rolls, and two haul the swing rope in the wind-up's phase.
static func _engine_crews(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	CDT._run(s, 30.0)
	var ram := d.ram
	t.check(ram != null and d._crew_squad != null and d._crew_squad.crew_stand.is_valid(), "the ram's crew take their stand points from the director")
	if ram == null or d._crew_squad == null:
		CDT._done(s)
		return
	var push := PeopleArt.ANIMS.find(&"push")
	var pushing := 0
	var ahead := 0
	var behind := 0
	for p in d._crew_squad.members():
		if p.crew_show_left > 0.0 and p.crew_anim == push:
			pushing += 1
		var dx := (Iso.ground_to_screen(p.ground_pos) - Iso.ground_to_screen(ram.ground_pos)).x * (-1.0 if ram.drawn_left() else 1.0)  # along the drawn facing: the art's axis, not the road's
		if dx > 1.0:
			ahead += 1
		elif dx < -4.0:
			behind += 1
	t.check(pushing >= 2, "the ram rolling, its crew show the push move (%d of them)" % pushing)
	t.check(ahead == 0 and behind >= 2, "they push from behind it, never ahead (CW4 C3: %d ahead, %d behind)" % [ahead, behind])
	t.check(WarRig.crew_offset(&"ram", 0, 4, Vector2.RIGHT) != WarRig.crew_offset(&"ram", 1, 4, Vector2.RIGHT) and WarRig.crew_offset(&"ram", 0, 4, Vector2.RIGHT).y * WarRig.crew_offset(&"ram", 1, 4, Vector2.RIGHT).y < 0.0, "pusher offsets lie on opposite sides")
	t.check(WarRig.crew_offset(&"ram", 3, 4, Vector2.RIGHT).x < -1.0 and WarRig.crew_offset(&"tower", 2, 4, Vector2.RIGHT).x < -1.0, "the rope's haulers and the tower's pushers stand behind")
	var near := true
	for kind in [&"ram", &"tower", &"catapult"]:
		for n in [2, 3, 4]:
			for k in n:
				near = near and WarRig.crew_offset(kind, k, n, Vector2(1.0, 0.7)).length() <= 1.45
	t.check(near, "every stand point is within 1.45 of its engine, so a walking crew stays beside it (CREW_NEAR %.1f)" % WarRam.CREW_NEAR)
	CDT._done(s)

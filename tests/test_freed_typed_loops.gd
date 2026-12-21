extends RefCounted
## Loops with a typed variable over people some of whom were freed. In Godot `for p: Person in d` over an untyped dictionary or array raises
## a script error at the first freed one and leaves the function, so a check inside the loop comes too late; a typed lambda errors too: filter()
## then gives back an empty array, and sort_custom() a wrong order. Each check frees one of the people a power or a director still holds, and
## asks that the others are handled as if he had never been there.

const S = preload("res://tests/test_schism.gd")
const TUMULT = preload("res://tests/test_schism_tumult.gd")
const PRAYERS = preload("res://tests/test_first_prayers.gd")
const SANCTUARY := "res://src/fx/dominion/sacred_sanctuary.gd"
const SAINT := "res://src/fx/dominion/saint_or_sinner.gd"


static func run(t) -> void:
	_tumult(t)
	_sanctuary(t)
	_sanctuary_nearest(t)
	_saint_nearest(t)
	_prayers(t)


## `p` is gone from the town, his body freed.
static func _go(crowd: Crowd, p: Person) -> void:
	crowd.citizens.erase(p)
	crowd.soldiers.erase(p)
	crowd._field.remove(p)
	p.free()


static func _market(made: Array) -> Vector2:
	return (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())


static func _tumult(t) -> void:
	var made := S._setup()
	var crowd: Crowd = made[0]
	S._scatter(crowd)
	var at := _market(made)
	var group: Array = TUMULT._everyone(crowd).filter(func(p: Person) -> bool: return DivineSchismFx.fights(p)).slice(0, 12)
	TUMULT._place(group, at, 6.0)
	var fx := TUMULT._cast(made[5], at, 11)
	fx._process(DivineSchismFx.T_BREAK + 1.0)
	var first: Person = fx.states.keys()[0]
	var struck := fx.states.size()
	group.erase(first)
	_go(crowd, first)
	var standing := fx.struck_standing()
	t.check(struck == 12 and standing.size() == 3 and standing[0] + standing[1] + standing[2] == struck - 1,
		"Divine Schism, TUMULT: one of the struck freed, the count is of all the others (%s of %d)" % [standing, struck - 1])
	fx._process(DivineSchismFx.DURATION + 1.0)
	var held := 0
	for p: Person in group:
		held += int(p.mind == Person.Mind.FIGHT or p.mind == Person.Mind.COMPELLED or p.badge_left > 0.0)
	t.check(held == 0, "and at its end every one of them is let go (%d still held)" % held)
	fx.free()
	S._done(made)


## A Sanctuary raised at the market with `n` citizens for its wall, `under` standing beneath it when it rose.
static func _raise(made: Array, n: int, under: Array) -> SacredSanctuaryFx:
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	S._scatter(crowd)
	var from := _market(made)
	var site := from + Vector2(0.0, 9.0)
	for k in n:
		crowd.citizens[k].ground_pos = grid.nearest_walkable(from + Vector2(0.6 * float(k) - 1.5, 0.5))
	for k in under.size():
		(under[k] as Person).ground_pos = site + Vector2(0.5 * float(k), 0.0)
	var fx: SacredSanctuaryFx = FxTimeline.cast(load(SANCTUARY), made[5], from, {"mode": "circle", "to": site})
	fx._process(SacredSanctuaryFx.T_CAST + 0.05)
	for g in fx.guards:
		g.ground_pos = g.goal()
	return fx


## Someone under it flees out of the town (his body is freed at once, before the wall looks again).
static func _sanctuary(t) -> void:
	var made := S._setup()
	var crowd: Crowd = made[0]
	var gone: Person = crowd.citizens[10]
	var leaver: Person = crowd.citizens[11]
	var stranger: Person = crowd.citizens[12]
	var fx := _raise(made, 6, [gone, leaver])
	t.check(fx.guards.size() == 6 and fx.sheltered.keys() == [gone, leaver], "Sacred Sanctuary: two are under it")
	_go(crowd, gone)
	leaver.ground_pos = fx.site + Vector2(SacredSanctuaryFx.CIRCLE_R + 2.0, 0.0)
	stranger.ground_pos = fx.site + Vector2(0.0, 1.0)
	fx._process(SacredSanctuaryFx.RETHINK + 0.05)
	t.check(not fx.sheltered.has(leaver), "one of them freed, the other leaves: he is under it no longer")
	t.check(fx.repelled == 1, "and the wall still sets on a stranger who walks in")
	fx.free()
	S._done(made)


## Puts the six `men` round `foe`, the second far off and the third gone. Returns the `n` nearest of the others, in the order of `men`.
static func _one_gone(crowd: Crowd, men: Array[Person], foe: Person, n: int) -> Array[Person]:
	var reach := [0.6, 3.4, 3.0, 1.2, 1.6, 3.2]
	for i in men.size():
		men[i].ground_pos = foe.ground_pos + Vector2.RIGHT.rotated(TAU * float(i) / float(men.size())) * reach[i]
	_go(crowd, men[2])
	return ([men[0], men[3], men[4]] as Array[Person]).slice(0, n)


static func _on(men: Array[Person], foe: Person) -> Array[Person]:
	var out: Array[Person] = []
	for g in men:
		if is_instance_valid(g) and g.mind == Person.Mind.FIGHT and g.fight_target == foe:
			out.append(g)
	return out


static func _sanctuary_nearest(t) -> void:
	var made := S._setup()
	var crowd: Crowd = made[0]
	var stranger: Person = crowd.citizens[12]
	var fx := _raise(made, 6, [])
	stranger.ground_pos = fx.site + Vector2(0.0, 0.5)
	var near := _one_gone(crowd, fx.guards, stranger, SacredSanctuaryFx.GUARDS_PER_INTRUDER)
	fx._process(SacredSanctuaryFx.RETHINK + 0.05)
	var on := _on(fx.guards, stranger)
	t.check(near.size() == SacredSanctuaryFx.GUARDS_PER_INTRUDER and on == near, "Sacred Sanctuary: a guard freed, the nearest of the others set on the stranger (%d on him)" % on.size())
	fx.free()
	S._done(made)


static func _saint_nearest(t) -> void:
	var made := S._setup()
	var crowd: Crowd = made[0]
	S._scatter(crowd)
	var at := _market(made)
	var chosen: Person = crowd.citizens[0]
	chosen.ground_pos = at
	for k in 6:
		crowd.citizens[1 + k].ground_pos = (made[2] as WalkGrid).nearest_walkable(at + Vector2.RIGHT.rotated(float(k)) * 2.0)
	var fx: SaintFx = FxTimeline.cast(load(SAINT), made[5], at, {"mode": "saint"})
	fx._process(SaintFx.T_CAST + 0.05)
	t.check(fx.chosen == chosen and fx.people.size() == 6, "Saint: six guard the chosen")
	var foe: Person = crowd.citizens[12]
	foe.ground_pos = at + Vector2(1.0, 0.0)
	foe.fight(chosen, 20.0, SaintFx.CIVIL_BLOW, Person.FightRule.TARGET_ONLY)
	var near := _one_gone(crowd, fx.people, foe, SaintFx.GUARDS_PER_THREAT)
	fx._process(SaintFx.RETHINK + 0.05)
	var on := _on(fx.people, foe)
	t.check(near.size() == SaintFx.GUARDS_PER_THREAT and on == near, "one of them freed, the nearest of the others set on whoever goes for the chosen (%d on him)" % on.size())
	fx.free()
	S._done(made)


## First Prayers F2: two Faithful run to a fire, one of them dies there and is freed; a line forms at the door while it burns.
static func _prayers(t) -> void:
	var s := PRAYERS._world()
	var d: FirstPrayersDirector = s.d
	var crowd: Crowd = s.crowd
	var house := PRAYERS._house_by_door(s)
	PRAYERS._run_blind(s, FirstPrayersDirector.MARKET_AT - 3.0)
	var dead: Person = d.faithful[0]
	var f: Person = d.faithful[1]
	var liner: Person = d.faithful[2]
	for g in d.faithful:
		PRAYERS._arrive(g, d.door + Vector2(40.0, 40.0))
	var side := (d.door - house.center()).normalized()
	for g: Person in [dead, f]:
		PRAYERS._arrive(g, d._walkable(d.door + side * 5.0))
		g.mind = Person.Mind.CALM
	crowd.fires.ignite(house, 0.4)
	PRAYERS._run(s, PRAYERS.DT * 3.0)
	t.check(d._pulled == ([dead, f] as Array[Person]) and f.mind == Person.Mind.DUTY, "First Prayers: the fire pulls two of the Faithful")
	_go(crowd, dead)
	d._line_door([liner] as Array[Person], MirasHouseDirector.LINE_SPOTS, 20.0)
	t.check(d._pulled.has(f) and not d._pulled.has(liner), "one of them freed, a line forms at the door: the other is still at the fire")
	crowd.fires.fires.erase(house)
	PRAYERS._run(s, PRAYERS.DT * 2.0)
	t.check(f.mind != Person.Mind.DUTY, "and the fire out, he goes back to his day")
	PRAYERS._done(s)

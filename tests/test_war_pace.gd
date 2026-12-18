extends RefCounted
## WarPace (Crusade War 3 Task 1, spec 3.1): the pace table, and Person.speed_cap, a cap that is applied last, never raises a speed and changes nothing at INF.

static func run(t) -> void:
	_table(t)
	_cap_is_neutral(t)
	_cap_applies_last(t)


static func _table(t) -> void:
	var wave1 := 2.5  # a wave-1 footman's pace (1.0 x WAVE_PACE x 1.25)
	t.near(WarPace.lead_speed(wave1, 1.0, WarSquad.Order.MARCH, false, 40.0), 1.2, 0.001, "a wave-1 footman block marches at 1.2 u/s")
	t.near(WarPace.lead_speed(wave1, 1.0, WarSquad.Order.CHARGE, false, 10.0), 1.2, 0.001, "a foot charge keeps the march speed 10 from its point")
	t.near(WarPace.lead_speed(wave1, 1.0, WarSquad.Order.CHARGE, false, 6.0), 1.44, 0.001, "a foot charge goes at 1.2x within the last 6")
	t.near(WarPace.lead_speed(wave1, 1.0, WarSquad.Order.CHARGE, false, 1.0), 1.44, 0.001, "a foot charge goes at 1.2x at the end too")
	t.near(WarPace.lead_speed(1.8, 1.0, WarSquad.Order.CHARGE, true, 30.0), 0.6 * 1.8 * 1.6, 0.001, "riders gallop at 0.6 x pace x 1.6 far out")
	t.near(WarPace.lead_speed(1.8, 1.0, WarSquad.Order.CHARGE, true, 2.0), 0.6 * 1.8 * 1.6, 0.001, "riders gallop at the same speed at the end")
	t.near(WarPace.lead_speed(1.8, 1.0, WarSquad.Order.MARCH, true, 30.0), 0.6 * 1.8 * 0.8, 0.001, "riders only march on a march")
	t.near(WarPace.lead_speed(wave1, 0.6, WarSquad.Order.MARCH, false, 40.0), 1.2 * 0.6, 0.001, "a straggling block marches slower by its pace share")
	t.near(WarPace.lead_speed(wave1, 1.0, WarSquad.Order.HOLD, false, 5.0), 0.0, 0.001, "a hold moves no lead")
	t.near(WarPace.dress_cap(1.2), 1.38, 0.001, "a figure dresses at 1.15x his lead")
	t.near(WarPace.dress_cap(0.0), WarPace.DRESS_MIN, 0.001, "a standing block still dresses at DRESS_MIN")
	t.near(WarPace.contact_cap(1.2), 1.2, 0.001, "contact is at the march speed")
	t.near(WarPace.rout_speed(1.2), 1.56, 0.001, "a rout runs at 1.3x the march")
	t.near(WarPace.crew_cap(0.4, 1.5, 2.0), maxf(WarPace.DRESS_MIN, 0.5), 0.001, "a crew beside its engine goes at 1.25x it (floor DRESS_MIN)")
	t.near(WarPace.crew_cap(0.8, 1.5, 2.0), 1.0, 0.001, "a crew beside a quick engine goes at 1.25x it")
	t.near(WarPace.crew_cap(0.4, 1.5, 5.0), 1.5, 0.001, "a crew further than 3 from its engine goes at its own walk")


static func _person() -> Person:
	var p := Person.new()
	p.pace = 1.7
	return p


static func _cap_is_neutral(t) -> void:
	var ok := true
	for mind in Person.Mind.values():
		var p := _person()
		p.mind = mind
		var before := p._mind_speed()
		p.speed_cap = INF
		ok = ok and is_equal_approx(p._mind_speed(), before)
		p.free()
	t.check(ok, "speed_cap INF changes no mind's speed")
	var q := _person()
	t.check(q.speed_cap == INF, "speed_cap is INF by default")
	q.free()


static func _cap_applies_last(t) -> void:
	var p := _person()
	p.mind = Person.Mind.POST
	p.hurrying = true
	var free_speed := p._mind_speed()
	p.speed_cap = free_speed * 0.5
	t.near(p._mind_speed(), free_speed * 0.5, 0.0001, "a cap lowers a hurried figure's speed")
	p.statuses[&"slow"] = 0.25
	var slowed := p._mind_speed()
	t.check(slowed <= free_speed * 0.25 + 0.0001, "Death Mark's slow still lowers a capped figure")
	p.statuses.erase(&"slow")
	p.speed_cap = free_speed * 4.0
	t.near(p._mind_speed(), free_speed, 0.0001, "a cap never raises a speed")
	p.hold_pace(7, 0.5)
	p.speed_cap = INF
	var held := p._mind_speed()
	p.speed_cap = held * 4.0
	t.near(p._mind_speed(), held, 0.0001, "a pace hold is never raised by a cap")
	p.free_pace(7)
	p.mind = Person.Mind.PANIC
	p.speed_cap = 0.1
	t.near(p._mind_speed(), Person.PANIC_SPEED * p.pace, 0.0001, "a power's panic is not capped")
	p.mind = Person.Mind.FLEE
	t.near(p._mind_speed(), Person.FLEE_SPEED * p.pace, 0.0001, "a power's flee is not capped")
	p.mind = Person.Mind.FIGHT
	t.near(p._mind_speed(), 0.1, 0.0001, "a fight is capped")
	p.free()

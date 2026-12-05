extends RefCounted
## House Life Task 3 (Track B) (docs/superpowers/plans/2026-12-01-kak-house-life.md; spec section 3a): resting indoors. A calm
## eligible resident who arrives home for a routine stay goes in on a hashed REST_INSIDE share of stays (Person.rest_indoors: inside,
## hidden, out of the field, never night_indoors) and comes out through the door when the stay ends; fright near the house, the
## evacuation, the house burning or hit under FLUSH_HP bring everyone out running; a collapse kills or traps them as a shelter's does;
## a director's reserved or busy person never goes in, and one it takes later comes out; CURRENT, and the switch off, leave the routine
## exactly as before (a recorded digest of a minute of the calm town).

## Digests of DIGEST_SECONDS of the calm Aldermere crowd (seed 5, no children, no animals), recorded on feat/house-life ffaaaf5a before
## resting indoors existed: CURRENT, and DAY (the switch off must give DAY's).
const DIGEST_SECONDS := 60.0
const DIGEST_CURRENT := "c98b8c57279cbd0dfc7cf7c0b73b3ed6"
const DIGEST_DAY := "c98b8c57279cbd0dfc7cf7c0b73b3ed6"  # the looks do not change the calm crowd: the same as CURRENT


static func _world(look: Town.Look) -> Dictionary:
	var env := EnvironmentField.new()
	var town := Town.new()
	town.look = look
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.spawn()
	return {"env": env, "town": town, "grid": grid, "field": field, "world": world, "crowd": crowd}


static func _done(w: Dictionary) -> void:
	(w.town as Town).teardown()
	(w.crowd as Crowd).clear()
	(w.field as EnemyField).clear()
	(w.field as EnemyField).free()
	(w.env as EnvironmentField).clear()
	(w.env as EnvironmentField).free()
	(w.town as Town).free()
	(w.crowd as Crowd).free()
	(w.world as Node).free()


static func run(t) -> void:
	var was_on := HouseLife.on
	var was_rest := HouseLife.rest_indoors
	HouseLife.on = true
	HouseLife.rest_indoors = true
	_roll(t)
	_arrive(t)
	_flushes(t)
	_collapse(t)
	_held(t)
	_digests(t)
	HouseLife.on = was_on
	HouseLife.rest_indoors = was_rest


## Eligible residents of a dwelling, in roster order.
static func _residents(w: Dictionary) -> Array[Person]:
	var c: Crowd = w.crowd
	var out: Array[Person] = []
	for p in c.citizens:
		if c.houses.house_of(p) != null and NightRules.eligible(p, [], null):
			out.append(p)
	return out


## Sends `p` home by the routine (visits until it picks HOME), stands it at its home and lets the routine look at it once more:
## the arrival. Returns its stay count then (-1 when the routine never picked HOME in 60 tries).
static func _home_stay(w: Dictionary, p: Person) -> int:
	var c: Crowd = w.crowd
	var i := c.citizens.find(p)
	for k in 60:
		p.stay_left = 0.0
		p.mind = Person.Mind.CALM
		c.routine.visit(i, 1.0)
		var home := p.last_place == RoutineManager.Place.HOME
		p.ground_pos = p.profile.home if home else p.ground_pos
		p._goal = Vector2.INF
		p._path = PackedVector2Array()
		if home:
			c.routine.visit(i, 1.0)  # the first look after arriving
			return c.routine.stays(p)
		# Not home: come back out of wherever it went (a rest must not hold it).
		if p.rest_indoors:
			c.routine.rest_out(p)
	return -1


## Puts `p` inside its house to rest straight away (the roll skipped) and returns the house.
static func _rest_now(w: Dictionary, p: Person) -> Structure:
	var c: Crowd = w.crowd
	var s := c.houses.house_of(p)
	p.mind = Person.Mind.CALM
	p._goal = Vector2.INF  # standing at home, nowhere to go (a routine step may have sent him on)
	p._path = PackedVector2Array()
	p.ground_pos = c.houses.door_point(s)
	c.routine.rest_in(p, s)
	return s


static func _roll(t) -> void:
	var w := _world(Town.Look.DAY)
	var c: Crowd = w.crowd
	var people := _residents(w)
	t.check(people.size() > 20, "DAY Aldermere has eligible residents of dwellings (%d)" % people.size())
	var crowd_state := c._rng.state
	var routine_state := c.routine._rng.state
	var yes := 0
	var all := 0
	var same := true
	for p in people:
		for n in range(1, 11):
			var r := c.routine.rest_roll(p, n)
			same = same and r == c.routine.rest_roll(p, n)
			yes += 1 if r else 0
			all += 1
	var share := float(yes) / float(maxi(all, 1))
	t.check(same, "the rest roll is the same for the same person and stay")
	t.check(share > 0.5 and share < 0.7, "about REST_INSIDE (0.6) of home stays go in (%.2f of %d)" % [share, all])
	t.check(c._rng.state == crowd_state and c.routine._rng.state == routine_state,
		"the roll draws from neither the crowd's nor the routine's random numbers")
	_done(w)


## The arrival and the stay's end, twice from the same seed: the same outcome.
static func _arrive(t) -> void:
	var first := _arrive_once(t, true)
	var second := _arrive_once(t, false)
	t.check(not first.is_empty() and first == second, "the same seed gives the same stays and the same rests (%s / %s)" % [first, second])


static func _arrive_once(t, report: bool) -> Array:
	var w := _world(Town.Look.DAY)
	var c: Crowd = w.crowd
	var reg := c.houses
	var field: EnemyField = w.field
	var people := _residents(w)
	var out: Array = []
	var went: Person = null
	var right := true
	for p in people.slice(0, 6):
		for k in 6:
			var n := _home_stay(w, p)
			if n < 0:
				right = false
				break
			var expect := c.routine.rest_roll(p, n)
			right = right and p.rest_indoors == expect
			out.append([c.citizens.find(p), n, p.rest_indoors])
			if p.rest_indoors and went == null:
				went = p
				break
			if p.rest_indoors:
				c.routine.rest_out(p)
		if went != null:
			break
	if report:
		t.check(right, "a calm eligible resident arriving home goes in exactly when the stay's roll says so")
		t.check(went != null, "someone went in")
	if went == null:
		_done(w)
		return out
	var s := reg.house_of(went)
	if report:
		t.check(went.inside and not went.visible and not went.night_indoors and not field._enemies.has(went),
			"resting: inside, hidden, out of the field, never night_indoors")
		t.check(reg.inside(s) >= 1 and c.routine.resting().has(went), "the house counts them inside, the routine keeps them")
	# The stay runs out: through the door, and on to the next place.
	var i := c.citizens.find(went)
	went.stay_left = 0.5
	c.routine.visit(i, 1.0)
	if report:
		t.check(not went.rest_indoors and not went.inside and went.visible and field._enemies.has(went),
			"the stay ends: out, seen, back in the field")
		t.check(went.ground_pos.distance_to(reg.door_point(s)) < 0.01 and went.has_goal(),
			"they come out at the door point and set off to the next place")
	out.append(went.ground_pos)
	_done(w)
	return out


## Fright within CLEAR_REACH, the evacuation, burning and hp under FLUSH_HP: everyone resting there comes out at once, running.
static func _flushes(t) -> void:
	for why in ["fright", "evacuation", "fire", "hp", "far"]:
		var w := _world(Town.Look.DAY)
		var c: Crowd = w.crowd
		var p: Person = _residents(w)[0]
		var s := _rest_now(w, p)
		var ok := p.rest_indoors and p.inside
		match why:
			"fright":
				c.threats.register(s.center() + Vector2(ShelterManager.CLEAR_REACH - 1.0, 0.0), 0.5, 1.0, 5.0, 4.0, 4.0, &"nova")
			"far":
				c.threats.register(s.center() + Vector2(ShelterManager.CLEAR_REACH + 4.0, 0.0), 0.5, 1.0, 5.0, 4.0, 4.0, &"nova")
			"evacuation":
				c.alarms.stage = AlarmManager.Stage.EVACUATION
			"fire":
				c.fires.ignite(s, 1.0)
			"hp":
				s.hp = s.max_hp * (ShelterManager.FLUSH_HP - 0.1)
		c.routine.watch_rest()
		if why == "far":
			t.check(ok and p.rest_indoors and p.inside, "a fright beyond CLEAR_REACH of the house leaves them resting")
		else:
			var running := p.mind != Person.Mind.CALM
			if why == "evacuation":
				running = p.mind == Person.Mind.FLEE
			t.check(ok and not p.rest_indoors and not p.inside and p.visible and running and (w.field as EnemyField)._enemies.has(p),
				"%s: out at once, seen, running (mind %d)" % [why, p.mind])
		_done(w)


## A collapse: those resting inside die or are trapped under the rubble, as in a shelter.
static func _collapse(t) -> void:
	var w := _world(Town.Look.DAY)
	var c: Crowd = w.crowd
	var people := _residents(w)
	var s := c.houses.house_of(people[0])
	var in_it: Array[Person] = []
	for p in people:
		if c.houses.house_of(p) == s:
			_rest_now(w, p)
			in_it.append(p)
	t.check(HouseLife.REST_COLLAPSE_KILLS, "the collapse rule is on (spec 3a ruling)")
	s.hp = 0.0
	s.destroyed = true
	c.routine.watch_rest()
	var right := true
	var dead := 0
	var trapped := 0
	for p in in_it:
		var gone := is_instance_valid(p) and not p.is_alive()
		var held := is_instance_valid(p) and c.rescue != null and c.rescue.holds(p)
		dead += 1 if gone else 0
		trapped += 1 if held else 0
		right = right and (gone or held) and not p.rest_indoors
	t.check(not in_it.is_empty() and right, "every one resting in a collapsed house is dead or trapped (%d dead, %d trapped of %d)" % [dead, trapped, in_it.size()])
	t.check(c.routine.resting().is_empty(), "nobody is left resting")
	_done(w)


class BusyDirector extends MissionDirector:
	var who: Person

	func busy(p: Person) -> bool:
		return p == who


## A director's reserved or busy person never goes in; one it takes while resting comes out on the next look.
static func _held(t) -> void:
	var w := _world(Town.Look.DAY)
	var c: Crowd = w.crowd
	var people := _residents(w)
	var d := MissionDirector.new()
	var b := BusyDirector.new()
	c.mission_holds.append(d._holds_soldier)
	c.mission_holds.append(b._holds_soldier)
	var r: Person = people[0]
	var u: Person = people[1]
	d.reserved.append(r)
	b.who = u
	var never := true
	for k in 8:
		_home_stay(w, r)
		_home_stay(w, u)
		never = never and not r.rest_indoors and not u.rest_indoors and not r.inside and not u.inside
	t.check(never, "a director's reserved person, and one it calls busy, never go in (8 home stays each)")
	t.check(not c.routine.may_rest(r) and not c.routine.may_rest(u) and c.routine.may_rest(people[2]), "may_rest() refuses them only")
	# Taken while resting: out on the next look.
	var q: Person = people[2]
	_rest_now(w, q)
	var was_in := q.rest_indoors
	d.reserved.append(q)
	c.routine.step(1.0 / RoutineManager.REST_HZ + 0.01)
	t.check(was_in and not q.rest_indoors and not q.inside and q.visible, "a resting person a director takes comes out on the next look")
	var v: Person = people[3]
	_rest_now(w, v)
	v.set_goal(v.profile.home + Vector2(4.0, 0.0))  # a charge sends him somewhere
	c.routine.watch_rest()
	t.check(not v.rest_indoors and not v.inside and v.visible and v.has_goal(), "one given a goal while resting comes out and keeps it")
	c.clear_mission_hooks()
	# Every Door shut: nobody comes out, not at the stay's end, not for the evacuation; open again, the stay ends.
	var h: Person = people[4]
	_rest_now(w, h)
	c.set_doors(&"shut", 30.0)
	h.stay_left = 0.5
	c.routine.visit(c.citizens.find(h), 1.0)
	c.alarms.stage = AlarmManager.Stage.EVACUATION
	c.routine.watch_rest()
	var kept := h.rest_indoors and h.inside
	c.set_doors(&"", 0.0)
	c.alarms.stage = AlarmManager.Stage.NORMAL
	h.stay_left = 0.5
	c.routine.visit(c.citizens.find(h), 1.0)
	t.check(kept and not h.rest_indoors and not h.inside, "every door shut holds them in; open, the stay ends (kept %s, after %s)" % [kept, h.rest_indoors])
	_done(w)


## A minute of the calm town: its digest, and how many rested at most at once.
static func _sim(look: Town.Look, rest: bool) -> Dictionary:
	var was := HouseLife.rest_indoors
	HouseLife.rest_indoors = rest
	var w := _world(look)
	var c: Crowd = w.crowd
	var most := 0
	for i in int(DIGEST_SECONDS / 0.1):
		Person.frame_no = i
		c.step_people(0.1)
		c.advance(0.1)
		var n := 0
		for p in c.citizens:
			if is_instance_valid(p) and p.rest_indoors:
				n += 1
		most = maxi(most, n)
	var rows := PackedStringArray()
	for p in c.citizens:
		if is_instance_valid(p):
			rows.append("%.3f,%.3f,%d,%s,%s,%d" % [p.ground_pos.x, p.ground_pos.y, p.mind, p.inside, p.visible, p.last_place])
	Person.frame_no = -1
	var out := {"digest": "|".join(rows).md5_text(), "most": most}
	_done(w)
	HouseLife.rest_indoors = was
	return out


static func _digests(t) -> void:
	var cur := _sim(Town.Look.CURRENT, true)
	var off := _sim(Town.Look.DAY, false)
	var on := _sim(Town.Look.DAY, true)
	var again := _sim(Town.Look.DAY, true)
	print("test_rest_indoors digests: CURRENT=%s DAY-off=%s DAY-on=%s most=%d" % [cur.digest, off.digest, on.digest, on.most])
	t.check(cur.digest == DIGEST_CURRENT and cur.most == 0, "CURRENT: the routine is exactly as before (%s)" % cur.digest)
	t.check(off.digest == DIGEST_DAY and off.most == 0, "DAY with the switch off: exactly as before (%s)" % off.digest)
	t.check(on.most > 0 and on.digest != off.digest, "DAY with the switch on: people rest indoors (at most %d at once)" % on.most)
	t.check(on.digest == again.digest, "the same seed gives the same minute twice")

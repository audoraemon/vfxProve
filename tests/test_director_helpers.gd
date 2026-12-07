extends RefCounted
## MissionDirector's opt-in helpers (Tier 1 groundwork G5): confused_at() with DREAMT, send_off_watchers() with watcher_gone, and burn_why() (moved from
## WarningDirector, whose why-not still says what it said: test_warning_rework and test_starfall pin that), and the shared collapse rule (Tier 2 review
## Task A): anyone a director holds inside a building dies when it falls.

static var _gone := []


static func run(t) -> void:
	_confused(t)
	_watchers(t)
	_burn(t)
	_collapse(t)
	_landmarks(t)
	_ruins(t)
	_fells(t)
	Person.frame_no = -1


## A director whose every held man's death would lose (the collapse rule's warning tags).
class LosesDirector extends MissionDirector:
	func loses_on_death(_p: Person) -> bool:
		return true


static func _world(made: MissionDirector = null, city := &"aldermere") -> Dictionary:
	City.use(city)
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var node := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, node, 3)
	crowd.spawn()
	var d := made if made != null else MissionDirector.new()
	d.setup(null, crowd, town, null)
	return {"crowd": crowd, "node": node, "d": d, "env": env, "town": town}


static func _calm(crowd: Crowd, skip := 0) -> Person:
	var seen := 0
	for v: Variant in crowd.citizens:
		var p := v as Person
		if MissionDirector._alive(p) and not p.inside and p.mind == Person.Mind.CALM:
			if seen == skip:
				return p
			seen += 1
	return null


static func _confused(t) -> void:
	var s := _world()
	var d: MissionDirector = s.d
	var p := _calm(s.crowd)
	var at := p.ground_pos
	t.check(not d.confused_at(p, at, 2.0), "a calm man is not confused")
	p.mind = Person.Mind.CONFUSED
	t.check(d.confused_at(p, at, 2.0), "confused within r of the place: yes")
	t.check(not d.confused_at(p, at + Vector2(5.0, 0.0), 2.0), "confused but farther than r from the place: no")
	t.check(not d.confused_at(null, at, 2.0), "a freed man is nobody")
	t.check(MissionDirector.DREAMT % "WARDEN" == "THE WARDEN THINKS HE DREAMT IT", "the DREAMT pattern reads as the Warning's own banner")
	t.check(MissionDirector.DREAMT % "WATCHMAN" == WarningDirector.DREAMT_BANNER, "and gives the Warning's text for its watchman")
	(s.node as Node2D).free()


static func _watchers(t) -> void:
	var s := _world()
	var d: MissionDirector = s.d
	var crowd: Crowd = s.crowd
	_gone.clear()
	d.watcher_gone.connect(func(p: Person) -> void: _gone.append(p))
	var in_town := _calm(crowd, 0)
	var out := _calm(crowd, 1)
	var far := Vector2(-400.0, -400.0)
	for q in [Vector2(-400, -400), Vector2(400, 400), Vector2(400, -400), Vector2(-400, 400)]:
		if Walls.outside(q) and Walls.way_off(q) != Vector2.INF:
			far = q
			break
	out.ground_pos = far
	d.send_off_watchers([in_town, out])
	t.check(d.is_leaving(out) and not d.is_leaving(in_town), "a watcher out of the walls is sent off; one inside is left")
	t.check(_gone.size() == 1 and _gone[0] == out, "watcher_gone is emitted once, for him")
	d.send_off_watchers([in_town, out])
	t.check(_gone.size() == 1, "and not again while he walks off")
	d.send_off_watchers([null, out])
	t.check(_gone.size() == 1, "a freed man in the list is skipped")
	d.leaving.clear()
	d.send_off_watchers([out])
	t.check(_gone.size() == 1 and not d.is_leaving(out), "one attempt per watcher: he is not tried again")
	(s.node as Node2D).free()


static func _burn(t) -> void:
	var s := _world()
	var d: MissionDirector = s.d
	var p := _calm(s.crowd)
	var at := p.ground_pos
	t.check(d.burn_why("ember", at, [p]) == MissionDirector.BURN_BANNER, "Ember on a man outdoors: he runs burning")
	t.check(d.burn_why("ember", at + Vector2(30.0, 0.0), [p]) == "", "Ember far from him says nothing")
	t.check(d.burn_why("smite", at, [p]) == "", "a key without the burn verb says nothing")
	t.check(d.burn_why("ember", at, [p], func() -> bool: return true) == "", "a cast that could stop him anyway says nothing")
	t.check(d.burn_why("ember", at, [p], func() -> bool: return false) == MissionDirector.BURN_BANNER, "a stops that says no still says he runs burning")
	t.check(d.burn_why("ember", at, [null]) == "", "a freed man is not reached")
	p.inside = true
	t.check(d.burn_why("ember", at, [p]) == "", "a man indoors is not reached")
	t.check(WarningDirector.BURN_BANNER == MissionDirector.BURN_BANNER, "the Warning reads the same banner (inherited)")
	(s.node as Node2D).free()


static var _deaths := {}


## The standing dwelling nearest `at` none of `exclude` (a fresh building for each case).
static func _house(d: MissionDirector, at: Vector2, exclude: Array) -> Structure:
	return d._house_near(at, exclude)


## The collapse rule (Tier 2 review Task A, spec §1): a director's held man dies (kind collapse) when the building he is held in falls -- every one,
## no trapped share; a rider held in nothing never; `within` holds a man hidden at a point in a building; a hit or a fire never throws him out;
## the reads (held_in, collapsed_in, inside_tags) and the teardown.
static func _collapse(t) -> void:
	var s := _world(LosesDirector.new())
	var d: MissionDirector = s.d
	var crowd: Crowd = s.crowd
	_deaths.clear()
	crowd._field.enemy_killed.connect(func(e: DummyEnemy, kind: StringName) -> void: _deaths[e.get_instance_id()] = kind)
	var used: Array = []
	# One man taken inside a house: it falls, he dies of the collapse, out at its door.
	var p := _calm(crowd, 0)
	var house := _house(d, p.ground_pos, used)
	used.append(house)
	d._take_inside(p, house)
	t.check(d.held_in(p) == house and p.inside, "held_in names the house he was taken into")
	house.destroy(house.center(), &"smite")
	t.check(not p.is_alive() and StringName(_deaths.get(p.get_instance_id(), &"")) == &"collapse",
		"a man taken inside a house dies when it falls (kind collapse: %s)" % _deaths.get(p.get_instance_id(), &"-"))
	t.check(not p.inside and p.visible and d.held_in(p) == null, "his body lies out of doors, held in nothing")
	t.check(d.collapsed_in(p) == house, "collapsed_in names the building that fell on him")
	# Every held man dies: no trapped share, no rescue.
	var many: Array[Person] = []
	for k in range(1, 7):
		many.append(_calm(crowd, k))
	var hall := _house(d, many[0].ground_pos, used)
	used.append(hall)
	for q in many:
		d._take_inside(q, hall)
	hall.destroy(hall.center(), &"smite")
	var dead := 0
	for q in many:
		if not q.is_alive() and StringName(_deaths.get(q.get_instance_id(), &"")) == &"collapse":
			dead += 1
	t.check(dead == many.size(), "every held man dies: no trapped share, no rescue (%d / %d)" % [dead, many.size()])
	# A rider held in nothing is untouched, though he is hidden at the very building that falls.
	var rider := _calm(crowd, 0)
	var shed := _house(d, rider.ground_pos, used)
	used.append(shed)
	d._ride_in(rider)
	rider.ground_pos = shed.center()
	shed.destroy(shed.center(), &"smite")
	t.check(rider.is_alive() and rider.inside and d.held_in(rider) == null and d.collapsed_in(rider) == null, "a rider held in nothing is untouched")
	d._ride_out(rider, rider.ground_pos)
	# within: hidden at a point, held in the barracks.
	var barracks := d._building_at(Places.at(&"barracks"))
	t.check(barracks != null and barracks.role == &"barracks", "_building_at finds the barracks at its landmark (%s)" % (barracks.role if barracks != null else &"none"))
	var cell := _calm(crowd, 0)
	var spot := cell.ground_pos
	d._take_inside(cell, null, barracks)
	t.check(cell.inside and cell.ground_pos == spot and d.held_in(cell) == barracks, "within: hidden at a point, held in the barracks")
	barracks.destroy(barracks.center(), &"smite")
	t.check(not cell.is_alive() and d.collapsed_in(cell) == barracks, "and he dies with the barracks")
	# Brought out before the fall, he lives.
	var out := _calm(crowd, 0)
	var inn := _house(d, out.ground_pos, used)
	used.append(inn)
	d._take_inside(out, inn)
	d._bring_out(out, d._front_of(inn))
	inn.destroy(inn.center(), &"smite")
	t.check(out.is_alive() and d.collapsed_in(out) == null and d.held_in(out) == null, "brought out before the fall, he lives")
	# A hit under half health or a fire does not throw a held man out.
	var kept := _calm(crowd, 0)
	var home := _house(d, kept.ground_pos, used)
	used.append(home)
	d._take_inside(kept, home)
	home.damage(home.max_hp * 0.6, home.center(), &"smite")
	crowd.fires.ignite(home, 1.0)
	for i in 20:
		crowd.advance(0.1)
	t.check(not home.destroyed and kept.inside and kept.is_alive() and d.held_in(kept) == home,
		"a hit under half health or a fire does not throw a held man out (hp %.0f, burning %s)" % [home.hp, crowd.fires.is_burning(home)])
	# The warning tag: a building holding a man whose death loses is tagged; untagged once he leaves.
	var tags := d.inside_tags()
	t.check(tags.size() == 1 and tags[0].label == "SOMEONE INSIDE - DO NOT DESTROY" and tags[0].at == home.center() and tags[0].color == LegendPanel.DANGER,
		"inside_tags: a building holding a loses_on_death man is tagged (%s)" % [tags.map(func(m: MapTag) -> String: return m.label)])
	t.check(d.collapse_why("smite", home.center()) == MissionDirector.COLLAPSE_BANNER and MissionDirector.COLLAPSE_BANNER == "SOMEONE YOU NEED IS INSIDE",
		"a strike that would reach that building says SOMEONE YOU NEED IS INSIDE")
	t.check(d.collapse_why("smite", home.center() + Vector2(40.0, 0.0)) == "" and d.collapse_why("doom", home.center()) == "",
		"a strike far from it, or a cast that fells nothing, says nothing")
	d._bring_out(kept, d._front_of(home))
	t.check(d.inside_tags().is_empty() and d.collapse_why("smite", home.center()) == "", "untagged once he leaves")
	var plain := MissionDirector.new()
	plain.crowd = crowd
	plain._take_inside(_calm(crowd, 0), home)
	t.check(plain.inside_tags().is_empty(), "a held man whose death does not lose: no tag")
	# collapsed_in on a freed body, and structure_cause gives the felling act's kind.
	var log := WitnessLog.new()
	log._events.append({"kind": &"sky", "structures": [house], "victims": [], "subjects": [], "witnesses": []})
	t.check(StringName(log.structure_cause(d.collapsed_in(p)).get("kind", &"")) == &"sky", "structure_cause of collapsed_in gives the felling act's kind")
	var gone: Variant = p
	crowd._field.remove(p)
	crowd.citizens.erase(p)
	p.free()
	t.check(d.collapsed_in(gone) == house, "collapsed_in still names the building for a freed body")
	t.check(d.collapsed_in(null) == null, "and nothing for null")
	# Teardown: no connection left.
	var env: EnvironmentField = s.env
	t.check(env.structure_destroyed.is_connected(d._on_held_fall), "the director listens to the town's falls")
	d._unhook_collapse()
	t.check(not env.structure_destroyed.is_connected(d._on_held_fall), "teardown: no connection left on structure_destroyed")
	(s.node as Node2D).free()


## _building_at() finds the Watch House (the barracks) and the Temple at their landmarks in both towns, so the Trial's Hesta, the Usurper's shut-in
## and the Mask's innocents are held in the right building wherever the mission runs (t2review A).
static func _landmarks(t) -> void:
	for city: StringName in [&"aldermere", &"capital"]:
		var s := _world(null, city)
		var d: MissionDirector = s.d
		var b := d._building_at(Places.at(&"barracks"))
		var tm := d._building_at(Places.at(&"temple"))
		t.check(b != null and b.role == &"barracks" and tm != null and tm.role == &"temple",
			"%s: the barracks and the Temple stand at their landmarks (%s, %s)" % [city, b.role if b != null else &"none", tm.role if tm != null else &"none"])
		(s.node as Node2D).free()
	City.use(&"aldermere")


## Fix round 1 (t2review A review, Important 1): a building already down holds nobody -- one sent into it stays out of doors, seen, in the field
## and reachable -- and _building_at() finds a footprint hit only.
static func _ruins(t) -> void:
	var s := _world()
	var d: MissionDirector = s.d
	var crowd: Crowd = s.crowd
	var p := _calm(crowd, 0)
	var house := _house(d, p.ground_pos, [])
	var at := p.ground_pos
	t.check(d._building_at(house.center()) == house, "_building_at finds the house whose footprint holds the point")
	var off := Vector2(house.footprint.end.x + 0.5, house.footprint.get_center().y)
	var hit := d._building_at(off)
	t.check(hit == null or hit.footprint.has_point(off), "_building_at only finds a footprint hit: half a unit past the wall is not the house")
	house.destroy(house.center(), &"smite")
	t.check(d._building_at(house.center()) == null, "_building_at finds no fallen building")
	d._take_inside(p, house)
	t.check(not p.inside and p.visible and crowd._field._enemies.has(p) and p.ground_pos == at and d.held_in(p) == null,
		"a man sent into a fallen house stays outdoors and visible")
	var q := _calm(crowd, 1)
	d._take_inside(q, null, house)
	t.check(not q.inside and q.visible and crowd._field._enemies.has(q), "and one sent to a point within a fallen building too")
	(s.node as Node2D).free()


## Fix round 1 (Minor 2): every power whose effect script hurts, burns or fells a structure -- calls a structure's damage(), destroy() or
## ignite(), or the field's damage_radius()/damage_lane() -- is one collapse_why() warns for (MissionDirector.fells()), so no fall of a building
## holding someone whose death loses comes unwarned.
static func _fells(t) -> void:
	var re := RegEx.create_from_string("damage_radius|damage_lane|\\.destroy\\(|\\.ignite\\(|\\b[a-z_]*\\.damage\\(")
	var missing := PackedStringArray()
	var found := 0
	for k in PowerBook.keys():
		var path := String(PowerBook.get_power(k).get("path", ""))
		if path == "":
			continue
		if re.search(FileAccess.get_file_as_string(path)) != null:
			found += 1
			if not MissionDirector.fells(k):
				missing.append(k)
	t.check(found >= 30 and missing.is_empty(), "every power that can hurt a building is warned for (%d found; missing %s)" % [found, missing])
	t.check(MissionDirector.fells("smite") and MissionDirector.fells("ember") and MissionDirector.fells("whisper") and not MissionDirector.fells("doom")
		and not MissionDirector.fells("blight"), "a strike, a spark and a burn order fell; Doom and Blight's rot do not")

extends RefCounted
## Homes in use (docs/superpowers/specs/2026-12-29-homes-in-use.md): people come and go by the door that is painted (HouseDoors), work in their yards
## (HouseChores), destruction leaves marks (HouseMarks), and no tree stands before a home that need not (HomeView). All of it drawing only.

const RI := preload("res://tests/test_rest_indoors.gd")
const STEP := 1.0 / 30.0


static func run(t) -> void:
	var look: int = TownLook.active
	var was := [HouseLife.on, HouseLife.rest_indoors, HouseLife.moving, HouseDoors._on, HouseMarks._on, HouseChores._on, HomeView._on, HouseChores._seats]
	HouseChores._seats = 0
	HouseChores._sellers = 0  # (the benches have their own suite: test_lively_town.gd)
	HouseLife.on = true
	HouseLife.rest_indoors = true
	for city: StringName in [&"aldermere", &"capital"]:
		City.use(city)
		TownLook.active = Town.Look.DAY
		_doors(t, city)
		_trees(t, city)
	City.use(&"aldermere")
	_sheet(t)
	_colours(t)
	HouseLife.moving = true
	var w := _world()
	_comes_out(t, w)
	_goes_in(t, w)
	_chores(t, w)
	_marks(t, w)
	RI._done(w)
	(w.ground as Node).free()
	HouseLife.on = was[0]
	HouseLife.rest_indoors = was[1]
	HouseLife.moving = was[2]
	HouseDoors._on = was[3]
	HouseMarks._on = was[4]
	HouseChores._on = was[5]
	HomeView._on = was[6]
	HouseChores._seats = was[7]
	HouseChores._sellers = -1
	TownLook.active = look


## Aldermere by day on a ground of its own, so that it has a floor.
static func _world() -> Dictionary:
	var env := EnvironmentField.new()
	var ground := Node2D.new()
	ground.transform = Iso.BASIS  # as Battlefield's ground plane
	var town := Town.new()
	town.look = Town.Look.DAY
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.spawn()
	return {"env": env, "town": town, "grid": grid, "field": field, "world": world, "crowd": crowd, "ground": ground}


# --- The doors ------------------------------------------------------------------

static func _doors(t, city: StringName) -> void:
	var side := 0
	var through := 0
	for h in City.current().houses():
		var at := HouseDoors.at(h)
		var in_side := HouseDoors.in_side(h)
		side += 1 if in_side else 0
		if not (is_equal_approx(at.x, h.end.x) if in_side else is_equal_approx(at.y, h.end.y)) or at.x > h.end.x + 0.001 or at.y > h.end.y + 0.001:
			through += 1
		for to: Vector2 in [Vector2(h.get_center().x, h.end.y + 0.35), Vector2(h.position.x, h.end.y + 0.5), Vector2(h.end.x + 0.5, h.position.y)]:
			var way := HouseDoors.way(h, to)
			if way[way.size() - 1] != to:
				through += 1
			for i in 21:
				if h.grow(-0.001).has_point(HouseDoors._before_end(way, HouseDoors._long(way) * i / 20.0)):
					through += 1
	t.check(side == City.current().side_doors().size() and side > 20, "%s: %d houses have their door in the side wall" % [city, side])
	t.check(through == 0, "%s: every door is in its wall, and no way from one goes through its house (%d do)" % [city, through])
	t.check(not HouseDoors.in_side(Rect2(9999, 0, 1, 1)), "a place that is no house has its door in the front")


## Somebody who lives behind a side door.
static func _behind_side_door(w: Dictionary, skip: Array = []) -> Person:
	for p in RI._residents(w):
		if HouseDoors.in_side(w.crowd.houses.house_of(p).footprint) and not skip.has(p):
			return p
	return null


static func _comes_out(t, w: Dictionary) -> void:
	var doors: HouseDoors = null
	for n in (w.town as Town).look_nodes():
		if n is HouseDoors:
			doors = n
	t.check(doors != null, "the town has its doors")
	var p := _behind_side_door(w)
	var s := RI._rest_now(w, p)
	_settle(doors)  # (their own figure has gone in)
	w.crowd.routine.rest_out(p)
	var true_at := p.ground_pos
	var door := HouseDoors.at(s.footprint)
	t.check(true_at == w.crowd.houses.door_point(s), "the rules have one who comes out before the front, as ever")
	t.check(p.seen_ground().distance_to(door) < 0.25, "and they are drawn at the painted door (%.2f from it)" % p.seen_ground().distance_to(door))
	t.check(p.aim_ground() == true_at, "a power counts them where the rules have them")
	var inside := false
	var most := 0.0
	var before := p.seen_ground()
	var gone := 0.0
	while p.elbow != Vector2.ZERO and gone < 6.0:
		doors._process(STEP)
		gone += STEP
		inside = inside or s.footprint.grow(-0.02).has_point(p.seen_ground())
		most = maxf(most, p.seen_ground().distance_to(before))
		before = p.seen_ground()
	t.check(gone < 4.0 and not inside and most < 0.08, "they walk round the corner to it in %.1f s, never through the wall, no jump (%.3f)" % [gone, most])
	t.check(p.ground_pos == true_at and not p.homeward and doors.moving_now() == 0, "and are themselves again")
	# One who falls on the way lies where the rules have them.
	RI._rest_now(w, p)
	w.crowd.routine.rest_out(p)
	p.state = DummyEnemy.State.DEAD
	doors._process(STEP)
	t.check(p.elbow == Vector2.ZERO, "one who dies on the way round lies at their true place")
	p.state = DummyEnemy.State.WANDER
	_settle(doors)
	HouseDoors._on = 0
	RI._rest_now(w, p)
	w.crowd.routine.rest_out(p)
	t.check(p.elbow == Vector2.ZERO and doors.moving_now() == 0, "--homes=off: they are before the front at once")
	HouseDoors._on = 1


## Everybody on their way through a door gets there.
static func _settle(doors: HouseDoors) -> void:
	for i in 200:
		doors._process(STEP)


static func _goes_in(t, w: Dictionary) -> void:
	var doors: HouseDoors = null
	for n in (w.town as Town).look_nodes():
		if n is HouseDoors:
			doors = n
	if not PeopleArt.ready():
		return
	_settle(doors)
	var p := _behind_side_door(w)
	var s := RI._rest_now(w, p)
	t.check(p.inside and not p.visible and doors._in.size() == 1, "one who goes in is in for the rules, and a figure of theirs walks to the door")
	var end := Vector2.INF
	for i in 200:
		if not doors._in.is_empty():
			end = Iso.screen_to_ground(doors._in[0].position)
		doors._process(STEP)
	t.check(doors._in.is_empty() and end.distance_to(HouseDoors.at(s.footprint)) < 0.25, "it goes in by the painted door and is gone")
	w.crowd.routine.rest_out(p)
	for i in 200:
		doors._process(STEP)


## A house's shape is the same wherever it stands, also on a fraction of a pixel (GitHub, 2026-12-29: another order of the suites picked such a
## house and one pixel of its edge was off).
static func _edges(t) -> void:
	var s := Structure.new()
	s.sprite = {"name": "cottage_red", "mirror": false}
	var first := {}
	var off := 0
	for k in 60:
		var end := Vector2(-20.0 + k * 0.7, 17.3 - k * 0.3)
		s.footprint = Rect2(end - Vector2(2, 2), Vector2(2, 2))
		var foot := Iso.ground_to_screen(s.footprint.end)
		for turned: bool in [false, true]:
			s.sprite["mirror"] = turned
			for px in range(-50, 51, 2):
				for py in range(-70, 6, 3):
					var now := HomeView.hides(s, foot + Vector2(-px if turned else px, py))
					var at := Vector2i(px, py)
					if not first.has(at):
						first[at] = now
					elif first[at] != now:
						off += 1
	t.check(off == 0 and first.values().has(true) and first.values().has(false), "a house has the same shape wherever it stands, drawn either way (%d points off)" % off)
	s.free()


# --- The yards ------------------------------------------------------------------

static func _chores(t, w: Dictionary) -> void:
	var crowd: Crowd = w.crowd
	var memory := TownMemory.new().setup("warning", [], false, -1)
	memory.watch(crowd, w.env, w.field)
	var talk := TownTalk.new().setup(crowd, memory, 5)
	var mission := MissionTalk.new().setup(talk, crowd, 5)
	var chores := HouseChores.new().setup(talk, crowd, mission, w.town, w.world, 5)
	var y: HouseChores.Yard = null
	var p: Person = null
	for one in chores._yards:
		for q: Person in one.kin:
			if p == null and HouseChores.fits(one.kind, q) and not chores._spots(one, q.profile.home).is_empty():
				y = one
				p = q
	t.check(p != null, "somebody lives beside a yard")
	var plain: Structure = null
	var turned: Structure = null
	for s: Structure in w.env.structures():
		if s.kind == Structure.Kind.HOUSE and s.sprite.get("name", "") == "cottage_red":
			if s.sprite.mirror:
				turned = s
			else:
				plain = s
	if plain != null and turned != null:
		var same := true
		for px in range(-50, 51, 2):
			for py in range(-70, 6, 3):
				same = same and HomeView.hides(plain, plain.base_position() + Vector2(px, py)) == HomeView.hides(turned, turned.base_position() + Vector2(-px, py))
		t.check(same and HomeView.hides(plain, plain.base_position() + Vector2(0, -12)), "a house drawn mirrored hides what the other does, mirrored")
	else:
		t.check(false, "both ways round of the small house stand in the town")
	_edges(t)
	var axe := HouseChores.Bits.new()
	var poses := []
	for at: float in [0.0, 0.3, HouseChores.SPLITS, 1.2, -1.0]:
		axe.hold(at)
		poses.append(axe.pose)
	t.check(poses == [0, 1, 2, 3, -1], "the axe goes back, comes down as the wood splits, and is laid away (%s)" % [poses])
	axe.free()
	var unseen := 0
	var yards := chores._yards.filter(func(one: HouseChores.Yard) -> bool: return one.kind != HouseChores.DOORSTEP)
	var steps := chores._yards.filter(func(one: HouseChores.Yard) -> bool: return one.kind == HouseChores.DOORSTEP)
	var used := func(one: HouseChores.Yard) -> bool: return one.kin.any(func(q: Person) -> bool: return HouseChores.fits(one.kind, q) and not chores._spots(one, q.profile.home).is_empty())
	for one in chores._yards:
		for g in one.open:
			unseen += 1 if not HouseChores.in_sight(g, w.env) else 0
	t.check(unseen == 0 and yards.filter(used).size() >= 5 and steps.filter(used).size() >= 12, "they work only where nothing hides them: in %d of %d yards and before %d of %d doors" % [
		yards.filter(used).size(), yards.size(), steps.filter(used).size(), steps.size()])
	print("  yards %d, in use from home %d; doorsteps %d, %d" % [yards.size(), yards.filter(used).size(), steps.size(), steps.filter(used).size()])
	if p == null:
		return
	for q: Person in crowd.citizens:  # nobody else is at home
		q.last_place = RoutineManager.Place.WORK
	var state := [crowd._rng.state, crowd.routine._rng.state]
	_at_home(p)
	y.wait = 0.0
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 1 and talk.lent_to(p.get_instance_id()) == HouseChores.NAME, "one at home beside a yard goes to work in it")
	var at := p.ground_pos
	var worked := false
	var far := 0.0
	var jump := 0.0
	var was := p.seen_ground()
	var gone := 0.0
	while chores.at_work() > 0 and gone < 60.0:
		chores.step(STEP)
		gone += STEP
		far = maxf(far, p.seen_ground().distance_to(at))
		jump = maxf(jump, p.seen_ground().distance_to(was))
		was = p.seen_ground()
		if p.acting >= 0:
			worked = worked or y.rect.grow(0.05).has_point(p.seen_ground())
	t.check(worked and gone < 40.0, "they work in the yard and come back (%.0f s)" % gone)
	t.check(far <= HouseChores.REACH + 0.05 and jump < 0.05, "never far from where they truly are (%.2f), and nowhere at a bound (%.3f)" % [far, jump])
	t.check(p.ground_pos == at and p.acting < 0 and not p.kept and talk.lent_to(p.get_instance_id()) == &"", "and are given back as they were")
	t.check(state == [crowd._rng.state, crowd.routine._rng.state], "no die of the town was thrown")
	# A fright.
	_at_home(p)
	y.wait = 0.0
	chores.step(HouseChores.LOOK_EVERY)
	for i in 90:
		chores.step(STEP)
	t.check(p.kept and p.aim_ground() == p.ground_pos, "at work, a power counts them at their true place")
	p.mind = Person.Mind.FLEE
	chores.step(STEP)
	t.check(chores.at_work() == 0 and not p.kept and p.acting < 0, "a frightened one drops the work")
	for i in 45:
		chores.step(STEP)
	t.check(p.elbow == Vector2.ZERO and not p.homeward, "and is at their true place within a few steps")
	p.mind = Person.Mind.CALM
	# A spoilt yard, a child, a soldier, one with little time, the evacuation: no work.
	_at_home(p)
	p.stay_left = 3.0
	y.wait = 0.0
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 0, "one about to go does not begin")
	var id := p.get_instance_id()
	var stays := int(crowd.routine._stays.get(id, 0))
	var rolled := int(crowd.routine._rolled.get(id, 0))
	_at_home(p)
	crowd.routine._stays[id] = rolled + 1
	y.wait = 0.0
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 0 and crowd.routine.may_go_in(p) == crowd.routine.rests_on(), "one who may yet go in to rest does not begin")
	crowd.routine._stays[id] = stays
	t.check(not crowd.routine.may_go_in(p) or stays > rolled, "one who has stayed out may")
	var spots := PackedVector2Array([p.ground_pos, p.ground_pos + Vector2(3, 0)])
	var other: Person = null
	for q: Person in crowd.citizens:
		if q != p and q.is_alive():
			other = q
			break
	var stood := other.ground_pos
	other.inside = false
	other.ground_pos = p.ground_pos + Vector2(0.2, 0)
	other.come_from(Vector2.ZERO)
	var room := chores._with_room(spots, p)
	t.check(not room.has(spots[0]), "nobody sweeps where somebody else stands")
	other.inside = true
	other.ground_pos = stood
	_at_home(p)
	w.town.marks._yards[City.current().gardens().find(y.rect)][2] = HouseMarks.How.BURNT
	y.wait = 0.0
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 0, "nobody works in a burnt yard")
	w.town.marks._yards[City.current().gardens().find(y.rect)][2] = HouseMarks.How.WHOLE
	y.wait = 0.0
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 1, "in a whole one they do")
	talk.lend(p, &"mission")
	t.check(chores.at_work() == 0 and not p.kept, "a mission's scene takes them away at once")
	talk.take_back(p.get_instance_id(), &"mission")
	(w.town as Town).look = Town.Look.NIGHT
	var night := HouseChores.new().setup(talk, crowd, mission, w.town, w.world, 5)
	t.check(night._yards.size() > 0 and night._yards.all(func(one: HouseChores.Yard) -> bool: return one.kind in HouseChores.NIGHT_KINDS),
		"by night only the hens and the wood (%d yards)" % night._yards.size())
	(w.town as Town).look = Town.Look.DAY
	for n: Node in [night, chores]:
		n.leave_town()
		n.free()
	mission.leave_town()
	mission.free()
	talk.clear()
	talk.free()


static func _at_home(p: Person) -> void:
	p.inside = false
	p.visible = true
	p.mind = Person.Mind.CALM
	p.state = DummyEnemy.State.WANDER
	p._goal = Vector2.INF
	p._path = PackedVector2Array()
	p.statuses.clear()
	p.sick_left = 0.0
	p.stay_left = 40.0
	p.last_place = RoutineManager.Place.HOME
	p.ground_pos = p.profile.home
	p.come_from(Vector2.ZERO)


# --- The marks ------------------------------------------------------------------

static func _marks(t, w: Dictionary) -> void:
	var marks: HouseMarks = w.town.marks
	var env: EnvironmentField = w.env
	t.check(marks != null and marks.spoilt() == 0 and marks.littered() == 0, "a whole town has no marks")
	var on_screen := (w.ground as Node2D).transform * marks.transform
	t.check(on_screen.is_equal_approx(Transform2D.IDENTITY), "their pictures lie in screen pixels on the slanted ground (%s)" % on_screen)
	var beside: Array = []  # [house, yard's row]
	for s in env.structures():
		if s.kind == Structure.Kind.HOUSE and not s.destroyed:
			for y: Array in marks._yards:
				if HouseMarks._gap(y[0], s.footprint) <= HouseMarks.BESIDE and beside.all(func(b: Array) -> bool: return not is_same(b[1], y) and b[0] != s):
					beside.append([s, y])
					break
	t.check(beside.size() >= 6, "houses stand beside yards (%d)" % beside.size())
	var first: Structure = beside[0][0]
	first.damage(99999.0, first.center(), &"fire")
	t.check(beside[0][1][2] == HouseMarks.How.BURNT and marks.littered() == 1 and marks._soot.has(first.get_instance_id()), "a house that burned down leaves its yard burnt, soot and charred pieces")
	var second: Structure = null
	for b: Array in beside.slice(1):
		if b[1][2] == HouseMarks.How.WHOLE and second == null:
			second = b[0]
			second.damage(99999.0, second.center(), &"stone")
			t.check(b[1][2] == HouseMarks.How.TRAMPLED and not marks._soot.has(second.get_instance_id()), "one that was struck down leaves its yard trampled, and no soot")
	var clear := true
	for list: Array in marks._litter.values():
		for one: Array in list:
			clear = clear and HouseMarks.places().has(one[0]) and not first.footprint.has_point(Iso.screen_to_ground(one[1])) or list != marks._litter[first.get_instance_id()]
	t.check(clear, "its pieces lie before its walls, each with its picture")
	var over: Node = null
	for n in (w.town as Town).look_nodes():
		if n is TownShadows:
			over = n
	t.check(over != null and marks.get_index() == over.get_index() + 1, "the marks lie over the town's shadows, right on them")
	first.restore()
	t.check(beside[0][1][2] == HouseMarks.How.WHOLE and not marks._litter.has(first.get_instance_id()) and not marks._soot.has(first.get_instance_id()), "a house that rises again takes its marks away")
	# Powers on the ground, and a line of washing.
	var wash: Array = []
	for y: Array in marks._yards:
		if HouseYards.kind_at((y[0] as Rect2).position) == HouseYards.WASHING and is_instance_valid(y[5]) and y[2] == HouseMarks.How.WHOLE:
			wash = y
	t.check(not wash.is_empty() and (wash[5] as Decor).visible, "washing is drawn by a node, not by the floor")
	if not wash.is_empty():
		var mid: Vector2 = (wash[0] as Rect2).get_center()
		env.ground_hit.emit(mid, 0.5, 80.0, &"ice")
		env.ground_hit.emit(mid + Vector2(9.0, 0.0), 2.0, 80.0, &"fire")
		env.ground_hit.emit(mid, 0.5, 8.0, &"fire")
		t.check(wash[2] == HouseMarks.How.WHOLE, "frost, a far fire and a mere lick of flame leave it")
		env.lane_hit.emit(mid - Vector2(2.0, 0.0), Vector2.RIGHT, 0.5, 0.0, 4.0, &"wind")
		t.check(wash[2] == HouseMarks.How.TRAMPLED and not (wash[5] as Decor).visible, "a gale down the lane lays it flat, and the line is gone")
		env.ground_hit.emit(mid, 0.5, 30.0, &"cinder")
		t.check(wash[2] == HouseMarks.How.BURNT, "and fire burns what lies there")
	# A house that burns and still stands.
	for b: Array in beside:
		var s: Structure = b[0]
		if is_instance_valid(s) and not s.destroyed and b[1][2] == HouseMarks.How.WHOLE:
			w.crowd.fires.ignite(s, 0.9)
			marks.step(HouseMarks.CHARS_AFTER - 0.5)
			var early: bool = b[1][2] == HouseMarks.How.WHOLE
			marks.step(1.0)
			t.check(early and b[1][2] == HouseMarks.How.BURNT and not marks._litter.has(s.get_instance_id()), "a house that burns fiercely chars the yard beside it, and still stands")
			w.crowd.fires.clear()
			break


## Every yard has its two spoilt pictures, and one laid over a yard in the floor covers all of that.
static func _sheet(t) -> void:
	var at := HouseMarks.places()
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(HouseMarks.SHEET))
	var bare := 0
	var missing := 0
	for g in range(1, 5):
		for k in range(1, 6):
			var n := "garden_%d" % g if k == 1 else "garden_%d_%d" % [g, k]
			var m: Dictionary = DecorSprites.manifest()[n]
			var whole := Image.load_from_file(ProjectSettings.globalize_path("res://assets/pixellab/decor/%s/intact.png" % n))
			for how in ["burnt", "trampled"]:
				var r: Array = at.get("%s/%s" % [n, how], [])
				if r.is_empty():
					missing += 1
					continue
				if k == HouseYards.HENS or k == HouseYards.WASHING:
					continue
				for y in int(m.size[1]):
					for x in int(m.size[0]):
						if whole.get_pixel(x, y).a > 0.0:
							var q := Vector2i(x - int(m.anchor[0]) + int(r[4]), y - int(m.anchor[1]) + int(r[5]))
							if q.x < 0 or q.y < 0 or q.x >= int(r[2]) or q.y >= int(r[3]) or sheet.get_pixel(int(r[0]) + q.x, int(r[1]) + q.y).a < 1.0:
								bare += 1
	t.check(missing == 0, "every yard has its burnt and its trampled picture (%d missing)" % missing)
	t.check(bare == 0, "a spoilt yard covers the whole one in the floor (%d px left)" % bare)
	for n in HouseMarks.PIECES + HouseMarks.BURNT_PIECES + ["soot_0", "soot_1", "soot_2"]:
		t.check(at.has(n), "the sheet has %s" % n)


# --- The trees and the colours ----------------------------------------------------

static func _trees(t, city: StringName) -> void:
	HomeView._on = 0
	var old := TownDecor.spots()
	HomeView._on = 1
	var now := TownDecor.spots()
	var solid := TownDecor._solid_rects(City.current().structures())
	var hid := [0.0, 0.0]
	for k in 2:
		for d: Dictionary in [old, now][k]:
			if d.kind in [Decor.Kind.OAK, Decor.Kind.PINE] and d.size.x > 0.0 and TownDecor._walled(d.at, 0.0):
				hid[k] += HomeView.covers(HomeView._small(d, d.kind), Iso.ground_to_screen(d.at))
	t.check(hid[1] <= hid[0], "%s: the small trees cover no more of the homes than before (%.1f, before %.1f)" % [city, hid[1], hid[0]])
	t.check(old.size() == now.size(), "%s: every piece keeps its place in the list" % city)
	var moved := 0
	var bad := 0
	for i in now.size():
		var at: Vector2 = now[i].at
		if at != old[i].at:
			moved += 1
			if TownDecor._inside_any(at, solid) or not TownDecor.blocked(at, solid):
				bad += 1
	t.check(bad == 0, "%s: none was moved into a building or to where people walk (%d of %d)" % [city, bad, moved])
	# The town's own trees, as they stand in a built town.
	var env := EnvironmentField.new()
	var town := Town.new()
	town.look = Town.Look.DAY
	town.build(env)
	var before := 0.0
	var after := 0.0
	var changed := 0
	var worse := 0
	var unknown := 0
	for s in env.structures():
		if s.kind != Structure.Kind.TREE:
			continue
		HomeView._on = 0
		var was := SpriteArt.name_for(s)
		HomeView._on = 1
		var to := SpriteArt.name_for(s)
		var foot := Iso.ground_to_screen(s.footprint.end)
		unknown += 1 if was.get_slice("_", 0) in HomeView.BIG and HomeView.shape(was).is_empty() else 0
		before += HomeView.covers(was, foot)
		after += HomeView.covers(to, foot)
		changed += 1 if to != was else 0
		worse += 1 if HomeView.covers(to, foot) > HomeView.covers(was, foot) else 0
	print("  %s: the town's own trees cover %.1f homes, before %.1f; %d wear another picture" % [city, after, before, changed])
	t.check(unknown == 0, "%s: every tree of the town has its outline (%d have none)" % [city, unknown])
	t.check(worse == 0 and after <= before and (before < 1.0 or after < before * 0.7), "%s: the town's own trees stand clearer of the homes (%.1f, before %.1f)" % [city, after, before])
	town.teardown()
	env.clear()
	env.free()
	town.free()
	TownLook.active = Town.Look.CURRENT
	t.check(HomeView.tree("tree_1", Rect2(1, 1, 0.7, 0.7)) == "tree_1", "the CURRENT look has its trees as they were")
	TownLook.active = Town.Look.DAY


## No screen blue in the cathedral's glass, no neon in the fountain.
static func _colours(t) -> void:
	for n: String in ["cathedral/intact", "cathedral/ruins", "fountain/intact", "fountain/idle", "fountain/damaged"]:
		var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/pixellab/buildings/%s.png" % n))
		var loud := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.5 and c.h > 0.45 and c.h < 0.72 and c.s > 0.75 and c.v > 0.6:
					loud += 1
		t.check(loud == 0, "%s has no loud blue left (%d px)" % [n, loud])

extends RefCounted
## A livelier town (docs/superpowers/specs/2027-01-01-lively-town.md): people carry what they buy and what they work with (Loads), sit on the benches and at
## the tables (HouseChores), sell behind the stalls (Trades), bring their wares on carts (CartTraffic), throw a shadow in their own shape (PeopleArt.draw_shadow()), and lanterns, washing and dropped things are painted. All of it
## drawing only.

const HU := preload("res://tests/test_homes_in_use.gd")
const RI := preload("res://tests/test_rest_indoors.gd")
const STEP := 1.0 / 30.0
const SITTERS := ["resident_a", "resident_b", "merchant_a", "merchant_b", "craft_a", "craft_b", "laborer", "caregiver_a", "caregiver_b", "farmer", "bellkeeper",
	"engineer", "clergy"]
const FROM_BEHIND := ["resident_a", "resident_b", "merchant_a", "merchant_b", "craft_a", "laborer", "caregiver_b", "farmer"]


static func run(t) -> void:
	var look: int = TownLook.active
	var was := [HouseLife.on, HouseLife.rest_indoors, HouseLife.moving, HouseChores._on, HouseChores._seats, Loads._on, HouseChores._sellers, CartTraffic._on]
	var hd := PeopleArt.hd
	PeopleArt.set_hd(true)
	HouseLife.on = true
	HouseLife.rest_indoors = true
	HouseLife.moving = true
	HouseChores._on = 1
	HouseChores._seats = 1
	HouseChores._sellers = 1
	Loads._on = 1
	CartTraffic._on = 1
	City.use(&"aldermere")
	TownLook.active = Town.Look.DAY
	_sitting(t)
	_lanterns(t)
	var w := HU._world()
	_picks(t, w)
	_ways(t, w)
	_falls(t, w)
	_seats(t, w)
	_market(t)
	_sells(t, w)
	_cart_art(t)
	_carts(t, w)
	RI._done(w)
	(w.ground as Node).free()
	HouseLife.on = was[0]
	HouseLife.rest_indoors = was[1]
	HouseLife.moving = was[2]
	HouseChores._on = was[3]
	HouseChores._seats = was[4]
	Loads._on = was[5]
	HouseChores._sellers = was[6]
	CartTraffic._on = was[7]
	PeopleArt.set_hd(false)
	t.check(PeopleArt.load_rect(0) == Rect2() and not PeopleArt.has_anim("farmer", Person.SIT_ANIM), "the older art carries nothing and does not sit")
	PeopleArt.set_hd(hd)
	TownLook.active = look


# --- The pictures ---------------------------------------------------------------

static func _sitting(t) -> void:
	t.check(PeopleArt.ANIMS.find(&"sit") == Person.SIT_ANIM, "sitting is the move Person shows for it")
	var wrong := PackedStringArray()
	for d in PeopleArt._hd_designs:
		if PeopleArt.has_anim(d, Person.SIT_ANIM) != (d in SITTERS) or PeopleArt.has_anim(d, Person.SIT_ANIM, PeopleArt.Facing.NW) != (d in FROM_BEHIND):
			wrong.append(d)
	t.check(wrong.is_empty(), "all townspeople but the children sit, eight of them drawn from behind too (%s)" % ", ".join(wrong))
	var img: Image = PeopleArt.atlas_for("farmer").get_image()
	if img.is_compressed():
		img.decompress()
	var low := PackedStringArray()
	for d: String in SITTERS:
		var stands := img.get_region(Rect2i(PeopleArt.frame_rect(d, &"idle", 0, 0))).get_used_rect()
		var sits := img.get_region(Rect2i(PeopleArt.frame_rect(d, &"sit", 0, 1))).get_used_rect()
		# (The farmer leans back, his legs before him.)
		if d != "farmer" and (sits.position.y - stands.position.y < 1 or sits.size.y >= stands.size.y):
			low.append("%s %d" % [d, sits.position.y - stands.position.y])
	t.check(low.is_empty(), "who sits is lower than who stands (%s)" % ", ".join(low))
	var empty := PackedStringArray()
	for i in PeopleArt.LOADS.size():
		var r := PeopleArt.load_rect(i)
		if not Rect2(Vector2.ZERO, img.get_size()).encloses(r) or img.get_region(Rect2i(r)).get_used_rect().size.x < 6:
			empty.append(PeopleArt.LOADS[i])
	t.check(empty.is_empty() and PeopleArt.load_rect(PeopleArt.LOADS.size()) == Rect2(), "every load is painted in the people's own sheet (%s)" % ", ".join(empty))
	for d: String in SITTERS:
		var bob: Array = PeopleArt.info(d)[16]
		t.check(bob.size() == 2 and bob[0].size() == PeopleArt.frame_count(d, &"walk", 0) and bob[1].size() == PeopleArt.frame_count(d, &"walk", 2), "%s: a load knows how his head sinks in each step" % d)


static func _lanterns(t) -> void:
	var img := TownLookDecor.atlas().get_image()
	var size := TownLookDecor.ATLAS
	var table := TownLookDecor.hung_table()
	t.check(table.size() == 3, "three lanterns are painted")
	var taken: Array[Rect2i] = []
	for k: String in table:
		var l: Dictionary = table[k]
		for shift: Vector2i in [Vector2i.ZERO, TownLookDecor.DAY_SHIFT]:
			var r := Rect2i(TownLookDecor.HUNG[k] + shift, Vector2i(l.size))
			t.check(Rect2i(0, 0, size.x, TownLookDecor.BAND_Y).encloses(r) and not taken.any(func(o: Rect2i) -> bool: return o.intersects(r)), "%s has its own place in the sheet" % k)
			taken.append(r)
			t.check(img.get_region(r).get_used_rect().has_area(), "%s is there" % k)
		var g: Rect2 = l.glass
		t.check(g.size.x <= TownLookDecor.CELL and g.size.y <= TownLookDecor.CELL and TownLookDecor.BAND_Y + (int(l.row) + 1) * TownLookDecor.CELL <= size.y, "%s: its panes fit their cells" % k)
		var glow := 0.0
		for f in 4:
			var used := img.get_region(Rect2i(f * TownLookDecor.CELL, TownLookDecor.BAND_Y + int(l.row) * TownLookDecor.CELL, int(g.size.x), int(g.size.y))).get_used_rect()
			glow += 1.0 if used.size.x >= 3 and used.size.y >= 3 else 0.0
		t.check(glow == 4.0, "%s burns in four pictures" % k)


# --- What people carry ----------------------------------------------------------

static func _picks(t, w: Dictionary) -> void:
	var P := RoutineManager.Place
	var bought := 0
	var ways := 0
	var odd := 0
	for p: Person in (w.crowd as Crowd).citizens:
		var plain: bool = p.profile.role in [CitizenProfile.Role.RESIDENT, CitizenProfile.Role.MERCHANT, CitizenProfile.Role.FARMER]
		for trip in 6:
			var i := Loads.pick(p, P.ERRAND, P.HOME, trip)
			odd += 1 if i != Loads.pick(p, P.ERRAND, P.HOME, trip) or i >= PeopleArt.LOADS.size() else 0
			if plain:
				ways += 1
				bought += 1 if i >= 0 else 0
			if p.is_child() or p.profile.role == CitizenProfile.Role.CLERGY:
				odd += 1 if i >= 0 else 0
			odd += 1 if Loads.pick(p, P.HOME, P.LEISURE, trip) >= 0 else 0
	t.check(odd == 0, "the same way brings the same load, children and priests carry none, and nobody takes one along for an evening out")
	t.check(ways > 0 and absf(float(bought) / ways - Loads.BOUGHT) < 0.08, "most come from a stall with something in their arms (%d of %d)" % [bought, ways])


static func _ways(t, w: Dictionary) -> void:
	var crowd: Crowd = w.crowd
	var loads: Loads = null
	for n in (w.town as Town)._look_nodes:
		if n is Loads:
			loads = n
	t.check(loads != null and crowd.routine.sent_on.is_connected(loads._on_sent), "the town's loads hear who sets off")
	if loads == null:
		return
	w.loads = loads
	var p: Person = null
	for q: Person in crowd.citizens:
		if q.profile.role == CitizenProfile.Role.MERCHANT and Loads.pick(q, RoutineManager.Place.ERRAND, RoutineManager.Place.HOME, q.trips + 1) >= 0:
			p = q
			break
	w.p = p
	var die := crowd.routine._rng.state
	crowd.routine.sent_on.emit(p, RoutineManager.Place.ERRAND, RoutineManager.Place.HOME)
	t.check(p.burden >= 0 and loads.carriers.has(p) and crowd.routine._rng.state == die, "one who leaves a stall has it in their arms, and no die was thrown")


static func _falls(t, w: Dictionary) -> void:
	var loads: Loads = w.get("loads")
	var p: Person = w.get("p")
	if loads == null or p == null:
		return
	p.mind = Person.Mind.CALM
	p.state = DummyEnemy.State.WANDER
	p.visible = true
	p.inside = false
	for i in 8:
		loads._process(STEP)
	t.check(p.burden >= 0 and loads.lying.is_empty(), "a calm one keeps hold of it")
	var had := p.burden
	p.mind = Person.Mind.PANIC
	for i in 8:
		loads._process(STEP)
	t.check(p.burden < 0 and loads.lying.size() == 1 and loads.lying[0][0] == had and not loads.carriers.has(p), "a frightened one lets it fall, and it lies there")
	t.check((loads.lying[0][1] as Vector2).distance_to(Iso.ground_to_screen(p.ground_pos)) < 12.0, "where they stood")
	p.mind = Person.Mind.CALM
	for i in Loads.MOST + 5:
		p.burden = i % PeopleArt.LOADS.size()
		loads.drop(p)
	t.check(loads.lying.size() == Loads.MOST and p.burden < 0, "no more than %d things lie in the streets" % Loads.MOST)
	var gone := Person.new()
	gone.burden = 0
	loads.carriers.append(gone)
	gone.free()
	for i in 8:
		loads._process(STEP)
	t.check(loads.carriers.is_empty(), "one who is gone is forgotten")
	for k: StringName in Loads.LYING:
		t.check(k in PeopleArt.LOADS, "%s can be carried" % k)


# --- The seats ------------------------------------------------------------------

static func _seats(t, w: Dictionary) -> void:
	var crowd: Crowd = w.crowd
	var memory := TownMemory.new().setup("warning", [], false, -1)
	memory.watch(crowd, w.env, w.field)
	var talk := TownTalk.new().setup(crowd, memory, 5)
	var mission := MissionTalk.new().setup(talk, crowd, 5)
	var chores := HouseChores.new().setup(talk, crowd, mission, w.town, w.world, 5)
	var seats := chores.seats()
	print("  seats %d" % seats.size())
	t.check(seats.size() >= 8, "the town has places to sit in plain sight (%d)" % seats.size())
	for q: Person in crowd.citizens:  # nobody else has time
		q.last_place = RoutineManager.Place.WORK
	var p: Person = null
	for q: Person in crowd.citizens:
		if p == null and HouseChores.can_sit(q, PeopleArt.Facing.NE):
			p = q
	if p == null or seats.is_empty():
		t.check(false, "somebody can sit")
		_leave(chores, mission, talk)
		return
	var y: HouseChores.Yard = seats[0]
	var stood: Vector2 = y.open[0] + y.out * 0.6
	var free := func() -> void:
		_out(p, stood)
		for one in chores._yards:
			one.wait = 999.0
		y.wait = 0.0
	free.call()
	var state := [crowd._rng.state, crowd.routine._rng.state]
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 1 and talk.lent_to(p.get_instance_id()) == HouseChores.NAME, "one out for the evening beside a free seat takes it")
	var gone := 0.0
	while chores.seated() == 0 and gone < 10.0:
		chores.step(STEP)
		gone += STEP
	chores.step(STEP)
	t.check(chores.seated() == 1 and p.acting == Person.SIT_ANIM and p.seen_ground().distance_to(y.open[0]) < 0.03, "and sits on it")
	t.check((p._sprite_pose_code() >> 2 & 31) == Person.SIT_ANIM and p.drawn_facing() == y.face, "drawn sitting, turned the seat's way")
	t.check(p.ground_pos == stood and p.aim_ground() == stood, "the rules have them where they stood")
	t.check(state == [crowd._rng.state, crowd.routine._rng.state], "no die of the town was thrown")
	var frames := {}
	for i in 200:
		frames[p._sit_frame(i * 0.05, 8)] = true
	t.check(p._sit_frame(0.0, 8) == 0 and frames.size() == 8, "down, then still, with a bite now and then")
	p.mind = Person.Mind.FLEE
	chores.step(STEP)
	t.check(chores.at_work() == 0 and p.acting < 0 and not p.kept, "a frightened one is up at once")
	for i in 60:
		chores.step(STEP)
	free.call()
	p.ground_pos = y.open[0] - y.out * 0.5
	var turns := HouseChores._round(y, p.ground_pos)
	var clear := chores._clear_way(p.ground_pos, turns, y.open[0])
	t.check(turns.size() == 2 and (turns[1] - y.open[0]).dot(y.out) > -0.01 and absf((turns[1] - y.open[0]).dot(Vector2(y.out.y, y.out.x))) > 0.3,
		"one behind a bench goes round its end")
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == (1 if clear else 0), "if nothing stands there")
	chores.clear()
	free.call()
	p.stay_left = HouseChores.SEAT_STAY + 0.5
	chores.step(HouseChores.LOOK_EVERY)
	for i in 120:
		chores.step(STEP)
	t.check(chores.seated() == 1 and chores._workers[0].time < p.stay_left, "who has little time left does not sit long")
	chores.clear()
	free.call()
	(y.house as Node2D).visible = false
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 0, "nor sits on one that is gone")
	(y.house as Node2D).visible = true
	_leave(chores, mission, talk)
	memory.unwatch()


# --- The market -----------------------------------------------------------------

static func _market(t) -> void:
	for no in range(1, 13):
		var gap := Trades.window(no)
		t.check(not gap.is_empty() and Trades.WARES.has(no) and Trades.WARES[no].all(func(k: StringName) -> bool: return k in PeopleArt.LOADS), "stall_%d has wares that can be carried" % no)
		if gap.is_empty():
			continue
		# Of the seller, from his feet: the columns of head and chest, and how much of them is seen.
		var feet := Iso.ground_to_screen((Trades.SPOTS[no] as Vector2) - Vector2(0.9, 0.7))
		var seen := 0
		for dx in range(-4, 4):
			var i := roundi(feet.x) + dx - int(gap.x)
			var row: Vector2 = gap.rows[i] if i >= 0 and i < gap.rows.size() else Vector2.ZERO
			seen += 1 if minf(row.y, feet.y - 4.0) - maxf(row.x, feet.y - 17.0) >= 5.0 else 0
		t.check(seen >= 5, "stall_%d shows who sells there (%d columns of 8)" % [no, seen])
	var kinds := {}
	var stalls := City.current().stalls()
	for i in stalls.size():
		kinds[SpriteArt.stall_no_at(i)] = true
		var here := Trades.wares_at(Vector2(stalls[i].get_center().x, stalls[i].end.y + Trades.FRONT))
		t.check(here == Trades.WARES.get(SpriteArt.stall_no_at(i)), "a buyer at stall %d buys what it sells" % i)
	t.check(kinds.size() == 12, "all twelve trades are in the market (%d)" % kinds.size())
	t.check(Trades.wares_at(Vector2(60, 60)).is_empty(), "nothing is sold in the fields")


static func _sells(t, w: Dictionary) -> void:
	var crowd: Crowd = w.crowd
	var memory := TownMemory.new().setup("warning", [], false, -1)
	memory.watch(crowd, w.env, w.field)
	var talk := TownTalk.new().setup(crowd, memory, 5)
	var mission := MissionTalk.new().setup(talk, crowd, 5)
	var chores := HouseChores.new().setup(talk, crowd, mission, w.town, w.world, 5)
	var counters := chores.counters()
	print("  counters %d of %d" % [counters.size(), City.current().stalls().size()])
	t.check(counters.size() >= City.current().stalls().size() / 2, "a seller is seen behind at least every second counter (%d)" % counters.size())
	var p: Person = null
	for q: Person in crowd.citizens:
		q.last_place = RoutineManager.Place.HOME
		if p == null and q.profile.role == CitizenProfile.Role.MERCHANT and not q.is_child():
			p = q
	if p == null or counters.is_empty():
		t.check(false, "there is a merchant")
		_leave(chores, mission, talk)
		return
	for y in chores._yards:
		y.wait = 999.0
	var y: HouseChores.Yard = counters[0]
	var s: Structure = y.house
	y.wait = 0.0
	_out(p, Trades.front(s))
	p.stay_left = 40.0
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 0, "who only passes by does not sell")
	p.last_place = RoutineManager.Place.WORK
	y.wait = 0.0
	chores.step(HouseChores.LOOK_EVERY)
	t.check(chores.at_work() == 1, "one whose work it is goes behind the counter")
	var gone := 0.0
	var crossed := false
	while chores.selling() == 0 and gone < 12.0:
		chores.step(STEP)
		gone += STEP
		crossed = crossed or (p.at_counter == null and s.footprint.has_point(p.seen_ground()))
	chores.step(STEP)
	t.check(chores.selling() == 1 and p.at_counter == s and p.seen_ground().distance_to(Trades.spot(s)) < 0.03 and not crossed, "round the stall's end, not through the wares")
	t.check(p.drawn_facing() == PeopleArt.Facing.SW and p.ground_pos == Trades.front(s) and p.aim_ground() == p.ground_pos, "turned to the buyers, and the rules have them where they stood")
	var hands := {}
	for i in 600:
		chores.step(STEP)
		hands[p.acting] = true
	t.check(hands.has(-1) and hands.size() == 2, "now at the wares, now still")
	p.stay_left = 1.0
	chores._workers[0].time = 0.0
	gone = 0.0
	while chores.at_work() > 0 and gone < 12.0:
		chores.step(STEP)
		gone += STEP
	t.check(chores.at_work() == 0 and p.at_counter == null and not p.kept, "when the day calls they come out again")
	p.stay_left = 40.0
	for i in 60:
		p.come_from(Vector2.ZERO)
	y.wait = 0.0
	chores.step(HouseChores.LOOK_EVERY)
	gone = 0.0
	while chores.selling() == 0 and gone < 12.0:
		chores.step(STEP)
		gone += STEP
	p.mind = Person.Mind.PANIC
	chores.step(STEP)
	t.check(p.at_counter == null and chores.at_work() == 0, "a frightened one is out at once")
	_leave(chores, mission, talk)
	memory.unwatch()


static func _leave(chores: HouseChores, mission: MissionTalk, talk: TownTalk) -> void:
	chores.leave_town()
	chores.free()
	mission.leave_town()
	mission.free()
	talk.clear()
	talk.free()


## `p` is out for the evening at `at`, calm, with time.
static func _out(p: Person, at: Vector2) -> void:
	HU._at_home(p)
	p.last_place = RoutineManager.Place.LEISURE
	p.ground_pos = at
	p.come_from(Vector2.ZERO)


# --- The carts ------------------------------------------------------------------

static func _cart_art(t) -> void:
	var table := CartTraffic.table()
	t.check(not table.is_empty() and PeopleArt.ANIMS.find(&"cart") == Person.CART_ANIM, "the carts are painted, and walking behind one is a move")
	if table.is_empty():
		return
	var img: Image = CartTraffic._sheet.get_image()
	if img.is_compressed():
		img.decompress()
	var cell := Vector2i(int(table.cell[0]), int(table.cell[1]))
	var bare := PackedStringArray()
	for kind in CartTraffic.NAMES:
		for face in 4:
			var turns := {}
			for col in int(table.turns) * 2 + 2:
				var part := img.get_region(Rect2i(Vector2i(col, int(table[kind].row) + face) * cell, cell))
				if part.get_used_rect().size.x < 3:
					bare.append("%s %d %d" % [kind, face, col])
				if col < int(table.turns):
					turns[part.get_data().hex_encode().hash()] = true
			if turns.size() < int(table.turns):
				bare.append("%s %d stands still" % [kind, face])
		for i in 2:
			if img.get_region(Rect2i(Vector2i(int(table.wreck[kind][i]), int(table.wreck.row)) * cell, cell)).get_used_rect().size.x < 12:
				bare.append("%s wreck %d" % [kind, i])
	t.check(bare.is_empty(), "each cart from four sides, its wheel turning, loaded and empty, its shafts, and its wreck (%s)" % ", ".join(bare))
	t.check(FarmStock.frames("donkey", 1) == 8 and FarmStock.frames("donkey", 4) > 0, "the donkey walks and moves its ears")
	for d: String in ["farmer", "laborer"]:
		t.check(PeopleArt.has_anim(d, Person.CART_ANIM) and PeopleArt.has_anim(d, Person.CART_ANIM, PeopleArt.Facing.NW), "%s pushes from before and from behind" % d)
	for a in [0.0, PI * 0.5, PI, -PI * 0.5]:
		for now in 4:
			t.check(absf(wrapf(CartTraffic.WAYS[CartTraffic.facing(a, now)] - a, -PI, PI)) < 0.01, "a cart turned to %.1f looks that way, whatever it showed" % a)
	t.check(CartTraffic.facing(PI * 0.25 + 0.04, 0) == 0 and CartTraffic.facing(PI * 0.25 - 0.04, 1) == 1, "between two ways it keeps the one it shows")


static func _carts(t, w: Dictionary) -> void:
	var P := RoutineManager.Place
	var crowd: Crowd = w.crowd
	var traffic := crowd.carts
	t.check(traffic != null and crowd.routine.sent_on.is_connected(traffic._on_sent), "the town's carts hear who sets off")
	if traffic == null:
		return
	var odd := 0
	var farmers := 0
	var man := {}
	for p: Person in crowd.citizens:
		for trip in 6:
			var k := CartTraffic.wants(p, P.HOME, P.ERRAND, trip)
			odd += 1 if k != CartTraffic.wants(p, P.HOME, P.ERRAND, trip) or CartTraffic.wants(p, P.HOME, P.LEISURE, trip) >= 0 else 0
			odd += 1 if p.is_child() and k >= 0 else 0
			if p.profile.role == CitizenProfile.Role.FARMER:
				farmers += 1
				odd += 1 if k < 0 else 0
				if p.trips == trip and k >= 0 and p.is_alive():
					man[k] = p
	t.check(odd == 0 and farmers > 0, "no farmer goes to the market without a cart, no child has one, and nobody takes one out for the evening")
	t.check(man.size() == 2, "some push it, some lead a donkey")
	if man.size() < 2:
		return
	for c in range(traffic.carts.size() - 1, -1, -1):
		traffic._let_go(traffic.carts[c])
		traffic._forget(c)
	for kind: int in man:
		_goes(t, w, traffic, man[kind], kind)
	var ear := TownSounds.new()
	ear._crowd = crowd
	var stall: Rect2 = City.current().stalls()[0]
	var some: Array = crowd.citizens.slice(0, TownSounds.MARKET_FROM)
	var were := []
	for q: Person in crowd.citizens:
		were.append([q.ground_pos, q.last_place, q.inside, q.mind, q.visible])
		q.last_place = P.HOME
	t.check(ear.market() == Vector2.INF, "an empty market has no voice")
	for q: Person in some:
		_out(q, stall.end)
		q.last_place = P.ERRAND
	t.check(ear.market().distance_to(stall.end) < 0.01, "a busy one has, where its people are")
	some[0].mind = Person.Mind.PANIC
	t.check(ear.market() == Vector2.INF, "and none for those who run")
	var i := 0
	for q: Person in crowd.citizens:
		q.ground_pos = were[i][0]
		q.last_place = were[i][1]
		q.inside = were[i][2]
		q.mind = were[i][3]
		q.visible = were[i][4]
		i += 1
	ear.free()


## `p` goes to the market with a cart, leaves it there, takes it along, takes fright; and what lands on it.
static func _goes(t, w: Dictionary, traffic: CartTraffic, p: Person, kind: int) -> void:
	var P := RoutineManager.Place
	var crowd: Crowd = w.crowd
	var what: String = CartTraffic.NAMES[kind]
	_out(p, Vector2(0.0, 2.0))
	p._back = false
	p._facing = 1
	p._walk_face = -1
	p.elbow_face = -1
	p.elbow_gaze = -1
	p.set_goal(Vector2(6.0, 2.0))
	p.burden = 2
	var state := [crowd._rng.state, crowd.routine._rng.state]
	crowd.routine.sent_on.emit(p, P.HOME, P.ERRAND)
	var c := traffic.cart_of(p)
	t.check(c != null and c.kind == kind and c.load == 1.0 and p.with_cart == kind + 1 and p.burden < 0, "%s: he sets off with a full cart and nothing in his arms" % what)
	t.check(state == [crowd._rng.state, crowd.routine._rng.state] and p.ground_pos == Vector2(0.0, 2.0), "%s: no die was thrown, and the rules have him where he was" % what)
	if c == null:
		return
	var apart := 0.0
	var jump := 0.0
	for i in 240:
		var was := c.at
		p.ground_pos.x += 0.02
		traffic.step(STEP)
		jump = maxf(jump, was.distance_to(c.at))
		if i > 120:
			var off := c.at - p.seen_ground()
			apart = maxf(apart, absf(off.length() - (CartTraffic.BEFORE if kind == CartTraffic.Kind.HAND else CartTraffic.LEAD + CartTraffic.HITCH)))
	t.check(apart < 0.05 and jump < 0.12, "%s: it goes with him, smoothly (%.2f off, %.2f a step)" % [what, apart, jump])
	t.check((c.at.x > p.ground_pos.x) == (kind == CartTraffic.Kind.HAND) and c.face == PeopleArt.Facing.SE and c.rolled > 3.0, "%s: before him or behind him, turned the way he goes" % what)
	if kind == CartTraffic.Kind.DONKEY:
		t.check(c.walks and c.beast.x < p.ground_pos.x and c.beast.x > c.at.x and CartTraffic.beast_frame(c).x == (FarmStock.Row.WALK_SE if c.horse == "" else Critters.row(c.horse, "walk", false).x), "the donkey or the horse between them, walking")
	t.check(traffic.bodies().size() == 2 + kind and traffic.rolling(p.ground_pos)[0] == 1, "%s: the others make room for it" % what)
	var ear := TownSounds.new()
	ear._crowd = crowd
	t.check(ear.sources(&"cart_loop", p.ground_pos).size() == 1, "%s: its wheels are heard" % what)
	var beats := [0]
	ear.sounded.connect(func(cue: StringName, _at: Vector2) -> void: beats[0] += 1 if cue == &"donkey_hoof" else 0)
	for i in 60:
		p.ground_pos.x += 0.02
		traffic.step(STEP)
		ear._clock += STEP
		ear._hooves(Iso.ground_to_screen(p.ground_pos), 400.0, 1.0)
	t.check((beats[0] > 4) == (kind == CartTraffic.Kind.DONKEY), "%s: %d hoofbeats" % [what, beats[0]])
	p._target = p.ground_pos
	p._goal = Vector2.INF
	p._path.clear()
	for i in 200:
		traffic.step(STEP)
	t.check(not p.has_goal() and c.state == CartTraffic.STANDING and c.load == 0.0 and p.with_cart == 0, "%s: at the stall it is left standing, and unloaded" % what)
	t.check(ear.sources(&"cart_loop", p.ground_pos).is_empty(), "%s: a cart that stands is silent" % what)
	ear.free()
	crowd.routine.sent_on.emit(p, P.ERRAND, P.HOME)
	t.check(traffic.carts.size() == 1 and c.state == CartTraffic.ROLLING and c.load == 0.0 and p.with_cart == kind + 1, "%s: he takes the empty one home" % what)
	var here := c.at
	p.mind = Person.Mind.PANIC
	p.ground_pos.x += 0.5
	traffic.step(STEP)
	t.check(c.state == CartTraffic.STANDING and c.at == here and p.with_cart == 0, "%s: in a fright he lets go of it" % what)
	p.mind = Person.Mind.CALM
	traffic._on_danger("smite", [c.at + Vector2(3.0, 0.0)], 2.0)
	t.check(c.state == CartTraffic.STANDING and not c.dead, "%s: what lands far off does nothing to it" % what)
	traffic._on_danger("smite", [c.at], 2.0)
	t.check(c.state == CartTraffic.WRECKED and c.dead == (kind == CartTraffic.Kind.DONKEY), "%s: what lands on it smashes it, and kills the donkey" % what)
	for i in 200:
		traffic.step(STEP)
	t.check(traffic.carts.size() == 1, "%s: the wreck lies there" % what)
	traffic._forget(0)
	var look: int = TownLook.active
	TownLook.active = Town.Look.NIGHT
	var other := traffic.add(p, kind, P.HOME, false)
	TownLook.active = look
	var lit := other.parts.filter(func(n: Node2D) -> bool: return n.material != null)
	t.check(lit.size() == kind and lit.all(func(n: Node2D) -> bool: return n.part == CartTraffic.Part.BEAST), "%s: by night the donkey stands out of the dark like people do, the cart does not" % what)
	p.inside = true
	for i in 200:
		traffic.step(STEP)
	t.check(not other in traffic.carts and p.with_cart == 0, "%s: he goes in, and when nobody looks it is gone" % what)
	p.inside = false

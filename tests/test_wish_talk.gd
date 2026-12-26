extends RefCounted
## The wishes' answer to Mission Talk (Task 3): who is who (Wish.talk_cast() and its kinds), which moments are true and when,
## the places a danger is feared for, that the answer only reads, and that dead or freed people are skipped. The first sixteen wishes
## with words are chosen and bound by their own choose()/bind() in a Trial world, the rest in a world of their own mission.

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")

const MOMENTS: Array[StringName] = [&"open", &"granted", &"failed", &"held", &"act", &"dragged"]
const ROLES: Array[StringName] = [&"wisher", &"child", &"soldier", &"son", &"bailiff", &"neighbour", &"bully", &"collector",
	&"brother", &"sergeant", &"family", &"zealot", &"priest", &"watchman", &"miller", &"friend", &"acolyte", &"investigator",
	&"afraid", &"doubter"]
const IDS: Array[String] = ["moneylender", "watchtower", "tax_collector", "child", "brother", "sign", "bailiff", "neighbours",
	"bully", "pressed", "lamb_shelter", "lamb_merciful", "unheard_omen", "sacred_mercy", "peaceful_streets", "unseen_famine"]
## The wishes held safe from the start.
const KEEPS: Array[String] = ["lamb_shelter", "lamb_merciful", "sacred_mercy", "peaceful_streets"]
## The wishes with a place a danger is feared for.
const PLACED: Array[String] = ["lamb_shelter", "sacred_mercy", "peaceful_streets"]


static func run(t) -> void:
	_words(t)
	var s := ClarityKit.world(MissionBook.trial())
	var wishes := _build(t, s)
	_roles(t, s, wishes)
	_status(t, wishes)
	_engaged(t, wishes)
	_neighbours(t, wishes)
	_brother(t, wishes)
	_read_only(t, s, wishes)
	_danger(t, s, wishes)
	_gone(t, s, wishes)
	for w: Wish in wishes.values():
		w.release()
	ClarityKit.done(s)
	_town(t)
	_warning(t)
	_tribute(t)
	_harvest(t)
	_lamb(t)
	_prayers(t)
	Person.frame_no = -1


## Every wish of IDS, chosen with one shared `taken` and bound on the world's director; the ones the town cannot give are failed checks.
static func _build(t, s: Dictionary) -> Dictionary:
	var out := {}
	var taken: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for id in IDS:
		var w: Wish = WishPool.find(id).instance()
		w.heard_as(7, "trial")
		var ok := w.choose(s.crowd, s.town, rng, taken)
		if ok and w is MissionWish:
			ok = (w as MissionWish).bind(s.d, [])
		t.check(ok, "%s is chosen and bound" % id)
		if ok:
			out[id] = w
		else:
			w.release()
	return out


static func _cast(w: Wish) -> TalkCast:
	var c := TalkCast.new()
	w.talk_cast(c)
	return c


static func _is(w: Wish, moment: StringName) -> bool:
	return _cast(w).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(w: Wish, role: StringName, want: Array) -> bool:
	var got: Array = _cast(w).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


static func _words(t) -> void:
	t.check(Wish.TALK_MOMENTS == MOMENTS, "the wishes' moments")
	t.check(Wish.TALK_ROLES == ROLES, "the wishes' roles")
	var bad := PackedStringArray()
	for moment: StringName in MOMENTS:
		for role: StringName in ROLES:
			bad.append_array(SceneText.problems({"when": moment, "kind": &"stage", "wish": "sign", "say": [[role, "Words."]]},
				Wish.TALK_ROLES, Wish.TALK_MOMENTS))
	for row: Dictionary in WishScenes.ROWS:
		bad.append_array(SceneText.problems(row, Wish.TALK_ROLES, Wish.TALK_MOMENTS))
	t.check(bad.is_empty(), "SceneText accepts a row of every moment and role, and every written row (%s)" % ", ".join(bad))


## Who each wish names.
static func _who(id: String, w: Wish, s: Dictionary) -> Dictionary:
	var want := {&"wisher": [w.wisher]}
	match id:
		"tax_collector":
			want[&"collector"] = [(w as PunishWish).target]
		"child":
			want[&"child"] = [(w as RescueWish).child]
			want[&"soldier"] = [(w as RescueWish).soldier]
		"pressed":
			want[&"son"] = [(w as PressedWish).child]
			want[&"soldier"] = [(w as PressedWish).soldier, (w as PressedWish).mate]
		"brother":
			want[&"brother"] = [(w as MercyWish).target]
		"bailiff":
			want[&"bailiff"] = [(w as BailiffWish).bailiff]
		"neighbours":
			want[&"neighbour"] = (w as NeighboursWish).neighbours.duplicate()
		"bully":
			want[&"bully"] = [(w as FrightWish).target]
		"lamb_merciful":
			var group: Array = []
			for p: Person in (s.crowd as Crowd).soldiers:
				if MissionDirector._alive(p):
					group.append(p)
			want[&"soldier"] = group
	return want


static func _roles(t, s: Dictionary, wishes: Dictionary) -> void:
	for id: String in wishes:
		var w: Wish = wishes[id]
		var cast := _cast(w)
		var want := _who(id, w, s)
		var right := cast.people.size() == want.size()
		for role: StringName in want:
			right = right and _holds(w, role, want[role])
		t.check(right, "%s: its roles hold its living people (%s)" % [id, cast.people.keys()])
		var moments: Array = [&"open", &"held"] if id in KEEPS else [&"open"]
		t.check(cast.now.keys() == moments, "%s at the start: %s (%s)" % [id, moments, cast.now.keys()])
		t.check(cast.places.size() == (1 if id in PLACED else 0), "%s: %d places" % [id, cast.places.size()])
	var shelter := wishes.get("lamb_shelter") as KeepPlaceWish
	var mercy := wishes.get("sacred_mercy") as KeepPlaceWish
	var streets := wishes.get("peaceful_streets") as KeepQuarterWish
	t.check(shelter != null and _cast(shelter).places == ([shelter.target.center()] as Array[Vector2])
		and mercy != null and _cast(mercy).places == ([mercy.target.center()] as Array[Vector2])
		and streets != null and _cast(streets).places == ([streets.centre] as Array[Vector2]),
		"the places are the targets' and the quarter's centres")


static func _status(t, wishes: Dictionary) -> void:
	for id: String in wishes:
		var w: Wish = wishes[id]
		w.status = Objective.Status.DONE
		var done := _cast(w)
		w.status = Objective.Status.FAILED
		var failed := _cast(w)
		w.status = Objective.Status.PENDING
		t.check(done.now.keys() == [&"granted"] and failed.now.keys() == [&"failed"] and done.people.has(&"wisher"),
			"%s: granted, then failed, once status says so (%s, %s)" % [id, done.now.keys(), failed.now.keys()])


## `act` once a walk has begun, `dragged` while somebody is dragged.
static func _engaged(t, wishes: Dictionary) -> void:
	for id: String in ["child", "pressed", "bailiff"]:
		var w: Wish = wishes.get(id)
		if w == null:
			continue
		w.set("engaged", true)
		t.check(_is(w, &"act") and not _is(w, &"dragged"), "%s engaged: act" % id)
		if id != "bailiff":
			w.set("dragging", true)
			t.check(_is(w, &"act") and _is(w, &"dragged"), "%s dragging: dragged too" % id)
		w.status = Objective.Status.DONE
		t.check(_cast(w).now.keys() == [&"granted"], "%s ended: no act" % id)
		w.status = Objective.Status.PENDING
		w.set("engaged", false)
		if id != "bailiff":
			w.set("dragging", false)


## M-R13: while open only those who do not believe and are not being shown; once granted, every living one.
static func _neighbours(t, wishes: Dictionary) -> void:
	var w := wishes.get("neighbours") as NeighboursWish
	if w == null:
		return
	var all: Array = w.neighbours.duplicate()
	w.believing.append(all[0])
	w._seen[all[1]] = [1.0, 100.0]
	t.check(_holds(w, &"neighbour", [all[2]]), "open: not the one who believes, nor the one being shown")
	w.status = Objective.Status.DONE
	t.check(_holds(w, &"neighbour", all), "granted: every one")
	w.status = Objective.Status.PENDING
	w.believing.clear()
	w._seen.clear()


## The brother who got out of the town says nothing more; the role is of the wish `brother` alone.
static func _brother(t, wishes: Dictionary) -> void:
	var w := wishes.get("brother") as MercyWish
	if w == null:
		return
	w._out = true
	t.check(not _cast(w).people.has(&"brother"), "out of the town: no brother")
	w._out = false
	var def := w.def
	w.def = WishPool.find("family_out")
	t.check(not _cast(w).people.has(&"brother"), "another wish of its kind names no brother")
	w.def = def


static func _state(s: Dictionary, wishes: Dictionary) -> Array:
	var out := []
	for id: String in wishes:
		var w: Wish = wishes[id]
		out.append([id, w.status, w.get("seconds_left"), w.get("engaged"), w.get("_harmed"), w.people().map(
			func(p: Person) -> Array: return [p.get_instance_id(), p.mind, p.ground_pos, p.profile.faith if p.profile != null else -1])])
	out.append(ClarityKit.snapshot(s))
	return out


static func _read_only(t, s: Dictionary, wishes: Dictionary) -> void:
	# A harmed house the wish has not yet judged: asking must not judge it.
	var shelter := wishes.get("lamb_shelter") as KeepPlaceWish
	var whole := 0.0
	if shelter != null:
		whole = shelter.target.hp
		shelter.target.hp -= 1.0
	var before := _state(s, wishes)
	for k in 200:
		for w: Wish in wishes.values():
			w.talk_cast(TalkCast.new())
	t.check(_state(s, wishes) == before, "200 asks change no status, people, clock or harm")
	if shelter != null:
		shelter.target.hp = whole


## MissionTalk feels a danger near a wish's place, and none far off.
static func _danger(t, s: Dictionary, wishes: Dictionary) -> void:
	var mercy := wishes.get("sacred_mercy") as KeepPlaceWish
	if mercy == null:
		return
	var night := Descent.new()
	night.wishes = [mercy]
	(s.rules as Rules).descent = night
	var talk := MissionTalk.new().setup(null, s.crowd, 5)
	talk.attach(s.rules)
	t.check(not talk._read(1).now.get(&"danger", false), "no danger yet")
	var at := mercy.target.center()
	var far: Array[Vector2] = [at + Vector2(20.0, 0.0)]
	(s.crowd as Crowd).danger_landed.emit("ember", far, 1.0)
	t.check(not talk._read(1).now.get(&"danger", false), "a danger 20 units from the temple is not feared")
	var close: Array[Vector2] = [at + Vector2(3.0, 0.0)]
	(s.crowd as Crowd).danger_landed.emit("ember", close, 1.0)
	t.check(talk._read(1).now.get(&"danger", false), "one 3 units away is")
	talk.clear()
	talk.attach(null)
	talk.free()
	(s.rules as Rules).descent = null


## Dead, then freed: the wisher and every target of every wish.
static func _gone(t, s: Dictionary, wishes: Dictionary) -> void:
	var all: Array = []
	for w: Wish in wishes.values():
		var named_by: Array = w.people()
		if w is KeepAliveWish:
			named_by.append_array((w as KeepAliveWish).group)
		for p: Person in named_by:
			if not all.has(p):
				all.append(p)
	for p: Person in all:
		(s.crowd as Crowd)._field.kill(p, &"doom")
	var named := 0
	for w: Wish in wishes.values():
		named += _cast(w).people.size()
	t.check(named == 0, "nobody dead is named (%d roles)" % named)
	for p: Variant in all:
		if is_instance_valid(p):
			Kit.free_body(s, p)
	named = 0
	for w: Wish in wishes.values():
		named += _cast(w).people.size()
	t.check(named == 0, "nor anybody freed (%d roles)" % named)


# --- the other wishes, each on its own mission ----------------------------------------------------------------------------------

## A board night of `mission` ("trial": the Trial) with `ids` chosen and bound after setup(): {s, w: id -> wish}.
static func _night(t, mission: String, ids: Array) -> Dictionary:
	var def := MissionBook.trial() if mission == "trial" else TierBook.board(mission)
	var variety := LambBoardDirector.variety
	if variety == null:
		LambBoardDirector.variety = NightVariety.fixed([0, 0, 0])
	var s := ClarityKit.world(def)
	LambBoardDirector.variety = variety
	var taken: Array = []  # untyped: a wish takes buildings too
	taken.append_array((s.d as MissionDirector).appointed())
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wishes := {}
	for id: String in ids:
		var w: Wish = WishPool.find(id).instance()
		w.heard_as(7, mission)
		var ok := w.choose(s.crowd, s.town, rng, taken)
		if ok and w is MissionWish:
			ok = (w as MissionWish).bind(s.d, [])
		t.check(ok, "%s is chosen and bound" % id)
		wishes[id] = w
	return {"s": s, "w": wishes}


## The world, then each wish, for `seconds`.
static func _step(n: Dictionary, seconds: float) -> void:
	var s: Dictionary = n.s
	for i in roundi(seconds / Kit.DT):
		(s.crowd as Crowd).advance(Kit.DT)
		(s.rules as Rules).advance(Kit.DT)
		for w: Wish in n.w.values():
			w.step(s.rules, Kit.DT)


## Who `role` names now is exactly `want`, and one who goes indoors no longer holds it, nor, unless `outside`, one outside the walls.
static func _there(t, w: Wish, role: StringName, want: Array, outside := false) -> void:
	t.check(_holds(w, role, want) and not want.is_empty(), "%s: `%s` holds %d (%s)" % [w.def.id, role, want.size(), _cast(w).people.keys()])
	var p := want[0] as Person
	var at := p.ground_pos
	var rest := want.slice(1)
	p.inside = true
	var indoors := _holds(w, role, rest)
	p.inside = false
	p.ground_pos = ClarityKit.outside_point(at)
	var beyond := _holds(w, role, want if outside else rest)
	p.ground_pos = at
	t.check(indoors and beyond and _holds(w, role, want), "%s: not indoors (%s), outside the walls as meant (%s)" % [w.def.id, indoors, beyond])


static func _moments(t, w: Wish, want: Array, what: String) -> void:
	var got := _cast(w).now.keys()
	got.sort()
	want = want.duplicate()
	want.sort()
	t.check(got == want, "%s %s: %s (%s)" % [w.def.id, what, want, got])


## 200 asks change nothing; then everyone named dies, then is freed, and nobody dead or freed is named. Ends the night.
static func _end(t, n: Dictionary) -> void:
	var s: Dictionary = n.s
	var before := _state(s, n.w)
	for k in 200:
		for w: Wish in n.w.values():
			w.talk_cast(TalkCast.new())
	t.check(_state(s, n.w) == before, "%s: 200 asks change nothing" % [n.w.keys()])
	var all: Array = []
	for w: Wish in n.w.values():
		for there: Array in _cast(w).people.values():
			for p: Variant in there:
				if not all.has(p):
					all.append(p)
	for p: Person in all:
		(s.crowd as Crowd)._field.kill(p, &"doom")
	var named := 0
	for w: Wish in n.w.values():
		named += _cast(w).people.size()
	t.check(named == 0, "%s: nobody dead is named (%d roles)" % [n.w.keys(), named])
	for p: Variant in all:
		if is_instance_valid(p):
			Kit.free_body(s, p)
	named = 0
	for w: Wish in n.w.values():
		named += _cast(w).people.size()
	t.check(named == 0, "%s: nor anybody freed (%d roles)" % [n.w.keys(), named])
	for w: Wish in n.w.values():
		w.release()
	ClarityKit.done(s)


static func _town(t) -> void:
	var n := _night(t, "trial", ["barn", "sergeant", "zealot", "heretic", "family_out", "priest", "rival_miller"])
	for w: Wish in n.w.values():
		_moments(t, w, [&"open"], "at the start")
		t.check(_cast(w).places.is_empty(), "%s: no place" % w.def.id)
	t.check(_cast(n.w.barn).people.keys() == [&"wisher"], "barn names the wisher alone")
	for id: String in ["sergeant", "zealot"]:
		var w: PunishWish = n.w[id]
		_there(t, w, StringName(id), [w.target], id == "sergeant")
		t.check(not _cast(w).people.has(&"collector"), "%s: not as the collector" % id)
	var heretic: PressedWish = n.w.heretic
	t.check(_holds(heretic, &"son", [heretic.child]) and _holds(heretic, &"soldier", [heretic.soldier, heretic.mate]), "the heretic and his guards")

	var family: MercyWish = n.w.family_out
	_there(t, family, &"family", family.family.duplicate())
	family._escaped.append(family._ids[0])
	t.check(_holds(family, &"family", family.family.slice(1)), "one of the family out of the town says nothing more")
	family._escaped.assign(family._ids)
	family.status = Objective.Status.DONE
	t.check(not _cast(family).people.has(&"family"), "all out: nobody of the family")
	family.status = Objective.Status.PENDING
	family._escaped.clear()

	var priest: NeighboursWish = n.w.priest
	var man: Person = priest.neighbours[0]
	_there(t, priest, &"priest", [man])
	t.check(not _cast(priest).people.has(&"neighbour"), "the priest is no neighbour")
	priest._seen[man] = [1.0, 100.0]
	t.check(_holds(priest, &"priest", []), "not while he is being shown")
	priest._seen.clear()
	priest.believing.append(man)
	priest.status = Objective.Status.DONE
	t.check(_holds(priest, &"priest", [man]), "granted: still `priest`")
	priest.status = Objective.Status.PENDING
	priest.believing.clear()

	var rival: RivalWish = n.w.rival_miller
	_there(t, rival, &"miller", [rival.target])
	_end(t, n)


static func _warning(t) -> void:
	var n := _night(t, "warning", ["eyes_of_the_crown", "fathers_return"])
	var d: StarfallDirector = n.s.d
	var eyes: WatchmanWish = n.w.eyes_of_the_crown
	var father: WatchmanWish = n.w.fathers_return
	eyes.index = 0
	father.index = 1
	_step(n, 0.2)
	_moments(t, eyes, [&"open"], "at the start")
	_moments(t, father, [&"open"], "at his post")
	_there(t, eyes, &"watchman", [d.watchman(0)])
	_there(t, father, &"watchman", [d.watchman(1)])
	d.stars[0].holds_post = false
	t.check(not _cast(eyes).people.has(&"watchman"), "off his post: no watchman")
	d.stars[0].holds_post = true
	d.watchman(1).ground_pos = father._home + Vector2(0.0, -6.0)  # his post may be beside his door
	d.stars[1].warning_dead = true
	_step(n, 0.6)
	_moments(t, father, [&"open", &"act"], "let go, walking home")
	var man := d.watchman(1)
	man.confuse(3.0)
	_moments(t, father, [&"open"], "confused on the way")
	man.mind = Person.Mind.CALM
	man._goal = Vector2.INF
	_moments(t, father, [&"open", &"act"], "between two sendings, on his feet")
	man.inside = true
	_moments(t, father, [&"open", &"act"], "a moment indoors on the way")
	man.inside = false
	man.mind = Person.Mind.PANIC
	_moments(t, father, [&"open"], "turned back by a fright")
	man.mind = Person.Mind.CALM
	d.stars[1].warning_dead = false
	d.stars[1].messenger = man
	_moments(t, father, [&"open"], "a warning his again")
	d.stars[1].warning_dead = true
	father.status = Objective.Status.DONE
	_moments(t, father, [&"granted"], "home")
	t.check(_holds(father, &"watchman", [man]), "granted: he still speaks")
	father.status = Objective.Status.PENDING
	_end(t, n)


static func _tribute(t) -> void:
	var n := _night(t, "tax_collector", ["poor_fortune", "merchant_plea", "corrupt_collector", "broken_authority", "bloodless_rebellion"])
	var d: TributeDirector = n.s.d
	for id: String in ["poor_fortune", "merchant_plea"]:
		var w: DebtorWish = n.w[id]
		_moments(t, w, [&"open"], "a collector still due")
		t.check(_cast(w).places == ([w.target.center()] as Array[Vector2]), "%s: its house is the place" % id)
		for q: AssassinateDirector.Quarry in d.collectors():
			var k := q.stops.find(w.target, q.leg)
			if k < 0:
				continue
			var leg := q.leg
			var state := q.state
			q.leg = k
			q.state = AssassinateDirector.State.VISITING
			_moments(t, w, [&"open", &"act"], "a collector knocks")
			q.leg = leg
			q.state = state
			_moments(t, w, [&"open"], "he has gone on")
		var dead: Array = []
		for q: AssassinateDirector.Quarry in d.quarries:
			if not q.dead and q.stops.find(w.target, q.leg) >= 0:
				q.dead = true
				dead.append(q)
		_moments(t, w, [&"open", &"held"], "none left to come")
		var whole := w.target.hp
		w.target.hp -= 1.0
		_moments(t, w, [&"open"], "the house harmed")
		t.check(not w._failed, "%s: the talk notes no harm" % id)
		w.target.hp = whole
		for q: AssassinateDirector.Quarry in dead:
			q.dead = false
	for id: String in ["corrupt_collector", "broken_authority"]:
		var w: CollectorWish = n.w[id]
		_moments(t, w, [&"open"], "at the start")
		_there(t, w, &"collector", [w.quarry.target])
		var state := w.quarry.state
		w.quarry.state = AssassinateDirector.State.SAFE
		t.check(not _cast(w).people.has(&"collector"), "%s: off his round, no collector" % id)
		w.quarry.state = state
	var bloodless: KeepAliveWish = n.w.bloodless_rebellion
	_step(n, 0.1)
	_moments(t, bloodless, [&"open"], "before the win")
	_there(t, bloodless, &"collector", bloodless.group.duplicate())
	t.check(not _cast(bloodless).people.has(&"soldier"), "collectors are no soldiers")
	(n.s.rules as Rules).main_done = true
	_moments(t, bloodless, [&"open", &"held"], "after the win")
	(n.s.rules as Rules).main_done = false
	_end(t, n)


static func _harvest(t) -> void:
	var n := _night(t, "spoiled_harvest", ["crown_shall_starve", "farmers_prayer"])
	var d: HarvestBoardDirector = n.s.d
	var w: ReserveWish = n.w.crown_shall_starve
	_moments(t, w, [&"open", &"held"], "nothing reached them")
	var g := d.granaries()[0]
	var carter := d.carter_of(g)
	d._haul_by[g] = carter
	_moments(t, w, [&"open", &"held", &"act"], "a load on the road")
	d._haul_by.erase(g)
	_moments(t, w, [&"open", &"held"], "the road empty")
	d.ledger.carry(d.sacks_key(0), d.cart_key(0), 1)
	d.ledger.secure(d.cart_key(0))
	_moments(t, w, [&"open"], "a load in")
	t.check(not w._failed, "the talk latches nothing")
	_end(t, n)


static func _lamb(t) -> void:
	var n := _night(t, "lost_lamb", ["lamb_friend", "lamb_fearless"])
	var d: LambBoardDirector = n.s.d
	var friend: MercyWish = n.w.lamb_friend
	var fear: AtWinWish = n.w.lamb_fearless
	_step(n, 0.1)
	var boy := d.acolyte()
	boy._goal = Vector2.INF
	_moments(t, friend, [&"open"], "the acolyte hides")
	_there(t, friend, &"friend", [friend.target])
	_there(t, friend, &"acolyte", [boy])
	boy._goal = boy.ground_pos + Vector2(4.0, 0.0)
	_moments(t, friend, [&"open", &"act"], "he walks")
	d.held = true
	d.seizer = d.investigator
	_moments(t, friend, [&"open"], "he is marched back")
	d.held = false
	d.seizer = null
	friend._acolyte_out = true
	_moments(t, friend, [&"open"], "he is gone on")
	t.check(not _cast(friend).people.has(&"acolyte"), "gone: no acolyte")
	friend._acolyte_out = false
	boy._goal = Vector2.INF
	var man := d.investigator as Person
	_moments(t, fear, [&"open"], "he searches")
	_there(t, fear, &"investigator", [man])
	var at := man.ground_pos
	man.ground_pos = boy.ground_pos + Vector2(2.0, 0.0)
	d._inv_pursuing = true
	_moments(t, fear, [&"open", &"act"], "on his heels")
	man.ground_pos = boy.ground_pos + Vector2(LambBoardDirector.TALK_CHASE + 2.0, 0.0)
	_moments(t, fear, [&"open"], "far behind")
	man.ground_pos = at
	d._inv_pursuing = false
	_end(t, n)


static func _prayers(t) -> void:
	var n := _night(t, "first_prayers", ["answer_my_prayer", "abandoned_soul", "divine_proof"])
	var d: PrayersBoardDirector = n.s.d
	for id: String in ["answer_my_prayer", "abandoned_soul"]:
		var w: CandidateWish = n.w[id]
		var role: StringName = &"afraid" if id == "answer_my_prayer" else &"doubter"
		_moments(t, w, [&"open"], "at the start")
		_there(t, w, role, [w.target])
		d._ready_set[w.target] = true
		_moments(t, w, [&"open", &"act"], "walking to the door")
		d._ready_set.erase(w.target)
		d._waiting[w.target] = true
		_moments(t, w, [&"open", &"act"], "waiting there")
		w.target.inside = true
		_moments(t, w, [&"open", &"act"], "indoors on the way")
		t.check(_holds(w, role, []), "%s: indoors, nobody speaks as `%s`" % [id, role])
		d._waiting.erase(w.target)
		d._reading[w.target] = 5.0
		_moments(t, w, [&"open", &"act"], "praying")
		d._below[w.target] = true
		_moments(t, w, [&"open", &"act"], "waiting below")
		d._reading.erase(w.target)
		d._below.erase(w.target)
		_moments(t, w, [&"open"], "held indoors")
		w.target.inside = false
		_moments(t, w, [&"open"], "held again")
	var proof: CandidateWish = n.w.divine_proof
	_there(t, proof, &"doubter", d.doubters.duplicate())
	var all: Array = d.doubters.duplicate()
	d._ready_set[all[0]] = true
	t.check(_holds(proof, &"doubter", all.slice(1)), "open: one already answered alone is no `doubter`")
	for status: Objective.Status in [Objective.Status.DONE, Objective.Status.FAILED]:
		proof.status = status
		t.check(_holds(proof, &"doubter", all), "ended (%d): every one who is there" % status)
	proof.status = Objective.Status.PENDING
	d._ready_set.erase(all[0])
	_end(t, n)

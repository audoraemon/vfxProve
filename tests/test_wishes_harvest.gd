extends RefCounted
## Wish Rework WR-7 (spec §8.3, §9, §11): The Broken Harvest's five wishes on a stepped Aldermere board world (HarvestBoardDirector): its read-only
## accessors, appointed() (C14), each candidate's grant path and fail cases, R5 (nothing free at the draw), held/close for the keep wishes, the
## tags' words and edge arrows, and that the same seed binds the same target.

const Wishes := preload("res://tests/test_wishes.gd")
const DT := 0.05
const Harvest := preload("res://tests/test_broken_harvest_rework.gd")
const POOR_R := KeepPlaceWish.POOR_R


static func run(t) -> void:
	_accessors(t)
	_appointed(t)
	_defs(t)
	_poor_house_pick(t)
	_poor_house_keep(t)
	_farmer_pick(t)
	_farmer_rot(t)
	_miller_choose(t)
	_miller_gone(t)
	_mill_struck(t)
	_starve_bind(t)
	_starve_secured(t)
	_starve_empty(t)
	_famine_alarm(t)
	_tags(t)
	_night_hearing(t)
	_why_not(t)


static func _rng(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


## `id` made, chosen (never a director's person) and bound on the world's director; null when the town cannot give it.
static func _wish(s: Dictionary, id: String, seed_n := 4) -> Wish:
	var w := WishPool.find(id).instance()  # bread_for_the_poor is an alias of lamb_shelter (SP-3: the real def, house near a granary)
	w.heard_as(7, "spoiled_harvest")
	var taken: Array = (s.d as MissionDirector).appointed().duplicate()
	if not w.choose(s.crowd, s.town, _rng(seed_n), taken):
		return null
	var mw := w as MissionWish
	if mw != null:
		if not mw.bind(s.d):
			return null
		mw.bound = true
	return w


static func _dwellings(s: Dictionary) -> Array[Structure]:
	var out: Array[Structure] = []
	for st: Structure in s.town._built:
		if is_instance_valid(st) and RuinWish.fits(st, "house") and not (s.d as HarvestBoardDirector).targets.has(st):  # (a granary is a house the Harvest took)
			out.append(st)
	return out


static func _accessors(t) -> void:
	var s := Harvest._world()
	var d: HarvestBoardDirector = s.d
	var gs := d.granaries()
	t.check(gs.size() == 3 and gs[0] == d.targets[0] and gs[2] == d.targets[2], "granaries() is the three, in the order of targets")
	gs.clear()
	t.check(d.granaries().size() == 3, "and a copy: clearing it moves nothing")
	t.check(d.secured() == 0 and d.attainable() == 100, "secured() 0 and attainable() 100 at 0:00 (the ledger's words)")
	t.check(not d.ruined(d.targets[0]), "no granary is ruined at 0:00")
	d.ledger.carry(d.sacks_key(0), "x", 20)
	d.ledger.secure("x")
	t.check(d.secured() == 20 and d.attainable() == 100, "a secured load shows in secured()")
	d._spoil(d.targets[1], "out")
	t.check(not d.ruined(d.targets[1]), "a granary only stopped (a carter sent out) is not ruined: it stands whole")
	d.blighted(d.targets[2].center())
	t.check(d.ruined(d.targets[2]), "Blight landing starts the rot: ruined")
	Harvest._done(s)


## C14: appointed() lists every carter and watchman the setup set down, and only people.
static func _appointed(t) -> void:
	var s := Harvest._world()
	var d: HarvestBoardDirector = s.d
	var list := d.appointed()
	var want := 0
	var all := true
	for g in d.targets:
		for c: Variant in d.carters[g]:
			want += 1
			all = all and list.has(c)
		for w in d.watchmen(g):
			want += 1
			all = all and list.has(w)
	t.check(not list.is_empty() and all and list.size() == want, "appointed() is not empty and holds every carter and watchman (%d of %d)" % [list.size(), want])
	Harvest._done(s)


static func _defs(t) -> void:
	var pool := MissionWishes.pool("spoiled_harvest")
	var ids := []
	for d in pool:
		ids.append(d.id)
	t.check(not MissionWishes.pool("spoiled_harvest").is_empty() and ids == ["rival_miller", "farmers_prayer", "crown_shall_starve", "unseen_famine"],
		"the Harvest's four are live, in the GDD's order (Bread for the Poor is the Lamb's shelter now) (%s)" % [ids])
	var want := {"rival_miller": [&"ambition", false, false, 15],
		"farmers_prayer": [&"prosperity", true, false, 10], "crown_shall_starve": [&"malice", true, false, 15],
		"unseen_famine": [&"malice", false, true, 15]}
	var ok := true
	for d in pool:
		var w: Array = want[d.id]
		ok = ok and d.category == w[0] and d.keep == w[1] and d.at_win == w[2] and d.reward == w[3] and d.title != "" and d.how != "" \
			and d.mission_id == "spoiled_harvest" and d.text != ""
	t.check(ok, "each def's type, keep or at-win class, reward, title, how-line and mission id")
	t.check(pool == MissionWishes.pool("spoiled_harvest"), "the defs are built once: the pick and the fallbacks compare them by identity")
	var starve := MissionWishes.find("crown_shall_starve")
	var famine := MissionWishes.find("unseen_famine")
	t.check(not MissionWishes.compatible(starve, famine) and not MissionWishes.compatible(starve, MissionWishes.find("farmers_prayer")),
		"the two Malice wishes are never paired, nor two keep wishes")
	var bad := 0
	var short := 0
	for n in 200:
		var p := Wishes.pick_family("spoiled_harvest", n * 7919 + 13, PackedStringArray())
		if p.size() < 2:
			short += 1
		elif not MissionWishes.compatible(p[0], p[1]):
			bad += 1
	t.check(bad == 0 and short == 0, "over 200 seeds the pick is always two compatible wishes (bad %d, short %d)" % [bad, short])
	for type: String in GodTree.RING:
		var powers := PackedStringArray(GodTree.keys_for(type, 1))
		for n in 30:
			if Wishes.pick_family("spoiled_harvest", n * 31 + 5, powers).size() < 2:
				short += 1
	t.check(short == 0, "and with each starter loadout (%d short)" % short)


## Spec §11.3 on every RICH_CHOICES layout: the poor house is the nearest dwelling to a granary's door within 6.0; a granary with none is skipped.
static func _poor_house_pick(t) -> void:
	for rich: int in HarvestBoardDirector.RICH_CHOICES:
		var s := Harvest._world([rich, 0, 0, 0, 0])
		var d: HarvestBoardDirector = s.d
		var good := true
		var seen := {}
		for n in range(1, 9):
			var w := _wish(s, "bread_for_the_poor", n) as KeepPlaceWish
			if w == null or w.target == null:
				good = false
				continue
			var near_door := false
			for g in d.targets:
				var door := KeepPlaceWish.door_of(g)
				var dist := w.target.center().distance_to(door)
				if dist <= POOR_R:
					near_door = true
					var closest := true
					for h in _dwellings(s):
						closest = closest and h.center().distance_to(door) >= dist - 0.0001
					good = good and closest
			good = good and near_door and RuinWish.fits(w.target, "house") and not d.targets.has(w.target) and w.held()
			seen[w.target] = true
			var again := _wish(s, "bread_for_the_poor", n) as KeepPlaceWish
			good = good and again != null and again.target == w.target  # the same seed binds the same house
			w.release()
			if again != null:
				again.release()
		t.check(good, "rich=%d: the poor house is a dwelling nearest a granary's door within %.1f, never a granary; the same seed gives the same one" % [rich, POOR_R])
		t.check(seen.size() >= 1, "rich=%d: %d poor house(s) over 8 seeds" % [rich, seen.size()])
		# a granary with no dwelling near its door is skipped
		var held_back: Array[Structure] = []
		for k in 2:
			var door := KeepPlaceWish.door_of(d.targets[k])
			for h in _dwellings(s):
				if h.center().distance_to(door) <= POOR_R:
					held_back.append(h)
					d.reserved_places.append(h)
		var skipped := true
		for n in range(1, 9):
			var w := _wish(s, "bread_for_the_poor", n) as KeepPlaceWish
			if w == null:
				skipped = false
				continue
			skipped = skipped and w.target.center().distance_to(KeepPlaceWish.door_of(d.targets[2])) <= POOR_R and not held_back.has(w.target)
			w.release()
		t.check(skipped, "rich=%d: with no free dwelling by two granaries, the third's is the poor house every time" % rich)
		for h in _dwellings(s):
			d.reserved_places.append(h)
		t.check(_wish(s, "bread_for_the_poor") == null, "rich=%d: no free dwelling by any granary: the bind fails (R5), the Descent hears another prayer" % rich)
		Harvest._done(s)


static func _poor_house_keep(t) -> void:
	for how in ["safe", "blow", "fire", "blight", "fall"]:
		var s := Harvest._world()
		var rules: Rules = s.rules
		var w := _wish(s, "bread_for_the_poor", 3) as KeepPlaceWish
		t.check(w != null and w.held() and w.check(rules) == Objective.Status.PENDING, "%s: open and held at 0:00" % how)
		match how:
			"blow":
				w.target.hp -= 1.0
			"fire":
				s.crowd.fires.ignite(w.target, 0.5)
			"blight":
				s.env.structure_blighted.emit(w.target)
			"fall":
				w.target.destroyed = true
		if how == "safe":
			Harvest._run(s, 10.0)
			t.check(w.check(rules) == Objective.Status.PENDING and w.held(), "spoiling the grain leaves the poor house be: still held")
			var d := Descent.new().setup(s.def, 7)
			d.wishes.assign([w])
			rules.ascended = true
			rules.main_done = true
			d.close(rules)
			t.check(w.status == Objective.Status.DONE, "close() on the ascent grants it")
			d.release()
		else:
			t.check(w.check(rules) == Objective.Status.FAILED and not w.held(), "%s fails Bread for the Poor" % how)
		w.release()
		Harvest._done(s)


## The farmer's granary: one of the three, by the seed, the same one every time.
static func _farmer_pick(t) -> void:
	var s := Harvest._world()
	var d: HarvestBoardDirector = s.d
	var seen := {}
	var same := true
	for n in range(1, 25):
		var w := _wish(s, "farmers_prayer", n) as KeepPlaceWish
		var again := _wish(s, "farmers_prayer", n) as KeepPlaceWish
		same = same and w != null and again != null and w.target == again.target and d.targets.has(w.target) and w.held()
		seen[d.targets.find(w.target)] = true
		w.release()
		again.release()
	t.check(same and seen.size() == 3, "the farmer's granary is one of the three, the same for the same seed, all three drawn over 24 seeds (%d)" % seen.size())
	Harvest._done(s)


## Harm to the FARMER'S GRANARY fails it; stopping its carter or its sacks does not; harm to another granary does not.
static func _farmer_rot(t) -> void:
	for how in ["rot", "fire", "fall", "blight_env", "stopped", "other", "spoiled_out"]:
		var s := Harvest._world()
		var d: HarvestBoardDirector = s.d
		var rules: Rules = s.rules
		var w := _wish(s, "farmers_prayer", 5) as KeepPlaceWish
		var g: Structure = w.target
		var other: Structure = d.targets[(d.targets.find(g) + 1) % 3]
		t.check(w.held() and w.check(rules) == Objective.Status.PENDING, "%s: held at the start" % how)
		var fails := true
		match how:
			"rot":
				d.blighted(g.center())  # BlightFx's path: the director rots its grain; the building itself is never blighted
			"fire":
				s.crowd.fires.ignite(g, 0.5)
			"fall":
				g.destroy(g.center(), &"smite")
			"blight_env":
				s.env.structure_blighted.emit(g)
			"stopped":
				fails = false
				Harvest._kill_people(s, d.carters[g])  # its carter is stopped
				d.ledger.lose_source(d.sacks_key(d.targets.find(g)))  # and its sacks gone
			"other":
				fails = false
				d.blighted(other.center())
				d._spoil(other, "blight")
				s.crowd.fires.ignite(other, 0.5)
			"spoiled_out":
				fails = false
				d._spoil(g, "out")  # its grain stopped on the road: the building stands whole
		Harvest._run(s, 0.5)
		var st := w.check(rules)
		t.check((st == Objective.Status.FAILED) == fails, "%s: %s" % [how, "fails The Farmer's Prayer" if fails else "leaves it open"])
		if not fails:
			t.check(w.held(), "%s: still held" % how)
		w.release()
		Harvest._done(s)


## The miller and the mill, drawn at choose(): never a director's person, never a wisher; R5: a town with no standing mill gives none.
static func _miller_choose(t) -> void:
	var s := Harvest._world()
	var d: HarvestBoardDirector = s.d
	var appointed := d.appointed()
	var good := true
	var mills := {}
	for n in range(1, 13):
		var w := _wish(s, "rival_miller", n) as RivalWish
		if w == null:
			good = false
			continue
		good = good and w.target != null and w.target != w.wisher and not appointed.has(w.target) and not appointed.has(w.wisher) \
			and w.mill != null and w.mill.art_tag in RivalWish.MILLS and not Walls.outside(w.target.ground_pos)
		mills[w.mill.art_tag] = true
		var again := _wish(s, "rival_miller", n) as RivalWish
		good = good and again != null and again.target == w.target and again.mill == w.mill and again.wisher == w.wisher  # the same seed draws the same
		if again != null:
			again.release()
		w.release()
	t.check(good, "the miller is a lay townsman, not the wisher, not a carter or watchman; the mill is a windmill or watermill; the same seed draws the same")
	t.check(mills.size() >= 1, "%d kind(s) of mill drawn over 12 seeds" % mills.size())
	# R5: mills already down are not drawn
	for st: Structure in s.town._built:
		if is_instance_valid(st) and st.art_tag in RivalWish.MILLS:
			st.destroyed = true
	t.check(_wish(s, "rival_miller", 3) == null, "R5: with no standing mill the wish is not given (another prayer is heard)")
	Harvest._done(s)


static func _miller_gone(t) -> void:
	for how in ["dead", "whispered", "fled", "confused", "beyond", "wisher"]:
		var s := Harvest._world()
		var rules: Rules = s.rules
		var field: EnemyField = s.crowd._field
		var w := _wish(s, "rival_miller", 6) as RivalWish
		t.check(w.check(rules) == Objective.Status.PENDING, "%s: open" % how)
		match how:
			"dead":
				field.kill(w.target, &"smite")
			"whispered":
				w.target.mind = Person.Mind.WHISPERED
			"fled":
				w.target.mind = Person.Mind.FLEE
			"confused":
				w.target.mind = Person.Mind.CONFUSED
			"beyond":
				w.target.ground_pos = Harvest.OUTSIDE  # set down beyond the walls
			"wisher":
				field.kill(w.wisher, &"smite")
		var st := w.check(rules)
		if how == "wisher":
			t.check(st == Objective.Status.FAILED, "the wisher dying first fails it")
		else:
			t.check(st == Objective.Status.DONE, "the miller %s: granted" % how)
		w.release()
		Harvest._done(s)


static func _mill_struck(t) -> void:
	for how in ["blow", "fire", "blight", "fall", "unharmed"]:
		var s := Harvest._world()
		var rules: Rules = s.rules
		var w := _wish(s, "rival_miller", 6) as RivalWish
		match how:
			"blow":
				w.mill.hp -= 1.0
			"fire":
				s.crowd.fires.ignite(w.mill, 0.5)
			"blight":
				s.env.structure_blighted.emit(w.mill)
			"fall":
				w.mill.destroy(w.mill.center(), &"smite")
		var st := w.check(rules)
		t.check(st == (Objective.Status.PENDING if how == "unharmed" else Objective.Status.DONE), "the mill %s: %s" % [how, "still open" if how == "unharmed" else "granted"])
		if how == "blow":
			w.mill.hp = w.mill.max_hp
			t.check(w.check(rules) == Objective.Status.DONE, "granted stays granted when the mill is mended")
		w.release()
		Harvest._done(s)


static func _starve_bind(t) -> void:
	var s := Harvest._world()
	var d: HarvestBoardDirector = s.d
	var w := _wish(s, "crown_shall_starve")
	t.check(w != null and (w as MissionWish).bound and w.held(), "a reserve with grain in it gives the wish; held at 0:00")
	w.release()
	d.ledger.carry(d.sacks_key(0), "x", 20)
	d.ledger.secure("x")
	t.check(_wish(s, "crown_shall_starve") == null, "R5: a load already secured: the wish is not given")
	Harvest._done(s)
	s = Harvest._world()
	d = s.d
	for k in d.ledger.sources():
		d.ledger.lose_source(k)
	t.check(d.attainable() == 0 and _wish(s, "crown_shall_starve") == null, "R5: a reserve already empty: the wish is not given")
	Harvest._done(s)


## The first load secured fails The Crown Shall Starve; before it, held; granted on the ascent when held.
static func _starve_secured(t) -> void:
	var s := Harvest._world()
	var rules: Rules = s.rules
	var w := _wish(s, "crown_shall_starve") as ReserveWish
	Harvest._run(s, 5.0)
	t.check(w.held() and w.check(rules) == Objective.Status.PENDING, "no load secured: held and open")
	var night := Descent.new().setup(s.def, 7)
	night.wishes.assign([w])
	rules.main_done = true
	rules.ascended = true
	night.close(rules)
	t.check(w.status == Objective.Status.DONE, "held on the ascent: granted")
	night.release()
	w.release()
	Harvest._done(s)
	s = Harvest._world()
	var d: HarvestBoardDirector = s.d
	rules = s.rules
	w = _wish(s, "crown_shall_starve") as ReserveWish
	var g := d.targets[0]
	Harvest._load_now(s, g)
	Harvest._arrive(d.carter_of(g), d.citadel_door)
	Harvest._run(s, 1.0)
	t.check(d.secured() > 0, "the carter's load is secured (%d)" % d.secured())
	t.check(w.check(rules) == Objective.Status.FAILED and not w.held(), "the first secure fails it")
	var night2 := Descent.new().setup(s.def, 7)
	night2.wishes.assign([w])
	rules.ascended = true
	night2.close(rules)
	t.check(w.status == Objective.Status.FAILED, "and the ascent grants nothing")
	night2.release()
	w.release()
	Harvest._done(s)


## Granted early, irreversibly, the moment nothing is left that could be secured (attainable 0), before the ascent.
static func _starve_empty(t) -> void:
	var s := Harvest._world()
	var d: HarvestBoardDirector = s.d
	var rules: Rules = s.rules
	var w := _wish(s, "crown_shall_starve") as ReserveWish
	var keys := d.ledger.sources()
	for k in keys.slice(0, keys.size() - 1):
		d.ledger.lose_source(k)
	t.check(d.attainable() > 0 and w.check(rules) == Objective.Status.PENDING, "grain left (%d): still open" % d.attainable())
	d.ledger.lose_source(keys[keys.size() - 1])
	t.check(d.attainable() == 0 and w.check(rules) == Objective.Status.DONE, "attainable 0: granted early, before any ascent")
	t.check(not rules.ascended and w.check(rules) == Objective.Status.DONE, "and it stays granted")
	w.release()
	Harvest._done(s)
	# a load on the road is still attainable: not yet
	s = Harvest._world()
	d = s.d
	rules = s.rules
	w = _wish(s, "crown_shall_starve") as ReserveWish
	Harvest._load_now(s, d.targets[0])
	for k in d.ledger.sources():
		d.ledger.lose_source(k)
	t.check(d.attainable() > 0 and w.check(rules) == Objective.Status.PENDING, "stores gone but a load on the road: open (%d attainable)" % d.attainable())
	d.ledger.lose_carried(d.cart_key(0))
	t.check(d.attainable() == 0 and w.check(rules) == Objective.Status.DONE, "the load lost too: granted")
	w.release()
	Harvest._done(s)


## An Unseen Famine: failed the moment the alarm reaches Local Emergency, before the win; granted at the win with the mark kept.
static func _famine_alarm(t) -> void:
	var s := Harvest._world()
	var rules: Rules = s.rules
	var w := _wish(s, "unseen_famine") as AtWinWish
	w.step(rules, DT)
	t.check(w.check(rules) == Objective.Status.PENDING, "open before the win")
	s.crowd.alarms.stage = AlarmManager.Stage.LOCAL_EMERGENCY
	w.step(rules, DT)
	t.check(w.check(rules) == Objective.Status.FAILED, "the alarm at Local Emergency before the win fails it")
	w.release()
	Harvest._done(s)
	for after in [false, true]:
		s = Harvest._world()
		var d: HarvestBoardDirector = s.d
		rules = s.rules
		var night := Descent.new().setup(s.def, 7)
		night.attach(rules, d)  # the board night holds the win open (Rules._hold())
		w = _wish(s, "unseen_famine") as AtWinWish
		w.step(rules, DT)
		d._spoil(d.targets[0], "blight")
		d._spoil(d.targets[1], "blight")
		Harvest._run(s, DT * 3.0)
		t.check(rules.main_done and d.ledger.won(), "the reserve is out of reach: the main objective is won")
		if after:
			s.crowd.alarms.stage = AlarmManager.Stage.LOCAL_EMERGENCY  # the alarm rising after the win is a closed question
		t.check(w.check(rules) == Objective.Status.DONE, "won with the mark kept: granted%s" % (" (an alarm after the win does not take it back)" if after else ""))
		w.release()
		night.release()
		Harvest._done(s)


static func _tag_of(w: Wish, label: String) -> MapTag:
	for tg in w.tags():
		if tg.label == label:
			return tg
	return null


## The tags' words and edge arrows: every target the god must find is tagged, pointed at from the screen's edge.
static func _tags(t) -> void:
	var s := Harvest._world()
	var poor := _wish(s, "bread_for_the_poor", 3) as KeepPlaceWish
	var tag := _tag_of(poor, "WIDOW'S HOUSE")
	t.check(tag != null and tag.edge and tag.at.distance_to(poor.target.center()) < 0.5 and _tag_of(poor, "WISH") != null,
		"the house: a WIDOW'S HOUSE tag with an edge arrow, and the WISH tag")
	var farm := _wish(s, "farmers_prayer", 3) as KeepPlaceWish
	tag = _tag_of(farm, "FARMER'S GRANARY")
	t.check(tag != null and tag.edge, "the farmer's granary: a FARMER'S GRANARY tag with an edge arrow")
	var rival := _wish(s, "rival_miller", 3) as RivalWish
	var mt := _tag_of(rival, "MILLER")
	var lt := _tag_of(rival, "RIVAL MILL")
	t.check(mt != null and mt.edge and lt != null and lt.edge and lt.at.distance_to(rival.mill.center()) < 0.5,
		"the miller and the mill: MILLER and RIVAL MILL, both with edge arrows")
	rival.mill.hp -= 1.0
	rival.check(s.rules)
	t.check(rival.status == Objective.Status.DONE and rival.tags().is_empty(), "granted: no tags left")
	var starve := _wish(s, "crown_shall_starve") as ReserveWish
	var famine := _wish(s, "unseen_famine") as AtWinWish
	t.check(_tag_of(starve, "WISH") != null and _tag_of(famine, "WISH") != null and starve.tags().size() == 1 and famine.tags().size() == 1,
		"the reserve and the famine name no place or person: the wisher's tag alone")
	for w: Wish in [poor, farm, rival, starve, famine]:
		w.release()
	Harvest._done(s)


## The Descent's two steps on the Harvest: attach() binds; a bind() that fails is replaced by a wish whose wisher is neither reserved nor
## one of appointed().
static func _night_hearing(t) -> void:
	var s := Harvest._world()
	var d: HarvestBoardDirector = s.d
	var night := Descent.new().setup(s.def, Descent.seed_for(3, "spoiled_harvest"))
	night.forced_mission_wishes = [WishPool.find("bread_for_the_poor"), MissionWishes.find("rival_miller")]
	night.hear(s.crowd, s.town)
	t.check(night.wishes.size() == 2 and night.wishes[0].def.id == "lamb_shelter" and night.wishes[1].def.id == "rival_miller",
		"hear() takes the two forced wishes in order")
	night.attach(s.rules, d)
	t.check((night.wishes[0] as MissionWish).bound and (night.wishes[0] as KeepPlaceWish).target != null, "attach() binds the poor house")
	night.release()
	# every dwelling set aside: the poor house cannot be given; the next candidate takes its place
	for h in _dwellings(s):
		d.reserved_places.append(h)
	var night2 := Descent.new().setup(s.def, Descent.seed_for(4, "spoiled_harvest"))
	night2.forced_mission_wishes = [WishPool.find("bread_for_the_poor"), MissionWishes.find("rival_miller")]
	night2.hear(s.crowd, s.town)
	night2.attach(s.rules, d)
	var ids := []
	for w in night2.wishes:
		ids.append(w.def.id)
	t.check(night2.notes.size() == 1 and not ids.has("bread_for_the_poor") and night2.wishes.size() >= 1,
		"no poor house to give: another prayer is heard, and the plate says so (%s, %s)" % [ids, night2.notes])
	var appointed := d.appointed()
	var clean := true
	for w in night2.wishes:
		if w.def.id != "rival_miller":  # (the forced one was heard before the director's people were known in this test)
			clean = clean and not appointed.has(w.wisher)
	t.check(clean, "a replacement's wisher is no carter or watchman of the director")
	night2.release()
	Harvest._done(s)


## C15: each wish says why in one plain line when it fails or is left unanswered, and nothing when it is granted or held.
static func _why_not(t) -> void:
	var s := Harvest._world()
	var rules: Rules = s.rules
	var d: HarvestBoardDirector = s.d
	var poor := _wish(s, "bread_for_the_poor", 3) as KeepPlaceWish
	t.check(poor.why_not() == "", "poor house held: no reason")
	poor.target.hp -= 1.0
	poor.check(rules)
	t.check(poor.why_not() == "The widow's house was harmed", "poor house harmed: %s" % poor.why_not())
	var farm := _wish(s, "farmers_prayer", 5) as KeepPlaceWish
	t.check(farm.why_not() == "", "farmer's granary held: no reason")
	d.blighted(farm.target.center())
	farm.check(rules)
	t.check(farm.why_not() == "The farmer's granary rotted", "farmer's granary rotted: %s" % farm.why_not())
	var rival := _wish(s, "rival_miller", 6) as RivalWish
	t.check(rival.why_not() == "The rival mill still stands and the miller still works", "miller open at the end: %s" % rival.why_not())
	s.crowd._field.kill(rival.wisher, &"smite")
	rival.check(rules)
	t.check(rival.why_not() == "The one who prayed died first", "miller's wisher died: %s" % rival.why_not())
	var starve := _wish(s, "crown_shall_starve") as ReserveWish
	t.check(starve.why_not() == "", "reserve held: no reason")
	d.ledger.carry(d.sacks_key(0), "x", 20)
	d.ledger.secure("x")
	starve.check(rules)
	t.check(starve.why_not() == "A load reached the Citadel", "load secured: %s" % starve.why_not())
	var famine := _wish(s, "unseen_famine") as AtWinWish
	t.check(famine.why_not() == "The reserve was not spoiled in time", "famine open at the end: %s" % famine.why_not())
	s.crowd.alarms.stage = AlarmManager.Stage.LOCAL_EMERGENCY
	famine.step(rules, DT)
	famine.check(rules)
	t.check(famine.why_not() == "The town rose in alarm first", "alarm first: %s" % famine.why_not())
	for w: Wish in [poor, farm, rival, starve, famine]:
		w.release()
	Harvest._done(s)

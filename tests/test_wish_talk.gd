extends RefCounted
## The wishes' answer to Mission Talk (Task 3): who is who (Wish.talk_cast() and its kinds), which moments are true and when,
## the places a danger is feared for, that the answer only reads, and that dead or freed people are skipped. All sixteen wishes
## with words are chosen and bound by their own choose()/bind() in a Trial world.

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

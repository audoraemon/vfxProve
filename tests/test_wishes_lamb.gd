extends RefCounted
## Wish Rework WR-8 (spec §8.4, §9, §11.5): the Lost Lamb's five Tier 1 wishes -- No One Left Behind (MercyWish `follow`: the friend), A Silent Departure
## (AtWinWish no_toll: the town's bell), Shelter of the Forgotten (KeepPlaceWish shelter), The Merciful God (KeepAliveWish on pursuers()) and Freedom from
## Fear (AtWinWish no_pursuer) -- and the LambBoardDirector's read-only accessors (acolyte, hide_spot, pursuers, appointed, pursuing, seized). Each runs in a
## stepped Aldermere board world with the wishes heard and bound through the Descent, as a night does it.

const Wishes := preload("res://tests/test_wishes.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")

const SIDE := 0
const DT := 0.05

## The frame the people are stepped on (see test_lost_lamb_rework).
static var _frame := 0


static func run(t) -> void:
	_frame = 0
	_defs(t)
	_pairs(t)
	_appointed(t)
	_accessors(t)
	_friend_set(t)
	_friend_not_seized(t)
	_friend_follows(t)
	_friend_hides(t)
	_friend_lifted(t)
	_friend_left(t)
	_friend_fails(t)
	_merciful_out(t)
	_no_pursuer(t)
	_silent(t)
	_shelter(t)
	_nothing_free(t)
	_why_not(t)
	Person.frame_no = -1


# --- worlds -------------------------------------------------------------------------------------------------------------------------------

## The board's Lost Lamb at its first layout, the night's `ids` forced, heard through the Descent as the Mission does it (reserve before the director's
## setup(), attach after): {night, d, rules, crowd, ...}.
static func _night(ids: Array, seed_n := 7) -> Dictionary:
	var defs: Array[WishDef] = []
	for id: String in ids:
		defs.append(WishPool.find(id))  # the real defs (lamb_silent is an alias of unheard_omen)
	var board := TierBook.board("lost_lamb")
	var night := Descent.new().setup(board, seed_n)
	night.forced_mission_wishes = defs
	var own := LambBoardDirector.variety != null
	if not own:
		LambBoardDirector.variety = NightVariety.fixed([0, 0, 0])
	var s := ClarityKit.world(board, null, func(dir: MissionDirector, rules: Rules) -> void: night.reserve(rules, dir))
	if not own:
		LambBoardDirector.variety = null
	night.attach(s.rules, s.d)
	s["night"] = night
	Kit.run_for(s, 0.3)
	return s


static func _done(s: Dictionary) -> void:
	(s.night as Descent).release()
	ClarityKit.done(s)


static func _run(s: Dictionary, seconds: float, walk := true) -> void:
	for i in roundi(seconds / Kit.DT):
		_frame += 1
		Person.frame_no = _frame
		(s.crowd as Crowd).advance(Kit.DT)
		if walk:
			(s.crowd as Crowd).step_people(Kit.DT)
		(s.rules as Rules).advance(Kit.DT)


static func _until(s: Dictionary, limit: float, cond: Callable, walk := true) -> float:
	var t := 0.0
	while t < limit:
		if cond.call():
			return t
		_run(s, 0.25, walk)
		t += 0.25
	return t if cond.call() else -1.0


## Every soldier but the ones named forgets the watch (the Lamb rework tests' own way): both gates are CLEAR and nobody sees him by chance.
static func _blind_but(d: LambBoardDirector, keep: Array = []) -> void:
	for v: Variant in d.pursuers():
		if MissionDirector._alive(v) and not keep.has(v):
			d._forgot[(v as Object).get_instance_id()] = true


static func _wish(s: Dictionary, i := 0) -> Wish:
	return (s.night as Descent).wishes[i]


static func _friend(s: Dictionary) -> Person:
	return (_wish(s) as MercyWish).target


static func _state(w: Wish) -> String:
	return Wish.state_name(w.status, w.held())


## A walkable spot outside the walls, near the Side Gate's way out.
static func _out_point(s: Dictionary) -> Vector2:
	return (s.d as LambBoardDirector).ways[SIDE].out + Vector2(-1.0, 0.0)


# --- the defs ------------------------------------------------------------------------------------------------------------------------------

static func _defs(t) -> void:
	var pool := MissionWishes.pool("lost_lamb")
	t.check(pool.size() == 4 and not MissionWishes.pool("lost_lamb").is_empty(), "the Lost Lamb has its four, live (A Silent Departure is Unheard Omen's now)")
	var want := {"lamb_friend": [&"freedom", 15, false, false],
		"lamb_shelter": [&"prosperity", 10, true, false], "lamb_merciful": [&"salvation", 10, true, false],
		"lamb_fearless": [&"freedom", 15, false, true]}
	var powers := PackedStringArray()
	for type: String in GodTree.RING:
		powers.append_array(GodTree.keys_for(type, 1))
	for d in pool:
		var w: Array = want.get(d.id, [])
		t.check(not w.is_empty() and d.category == w[0] and d.reward == w[1] and d.keep == w[2] and d.at_win == w[3] and d.mission_id == "lost_lamb"
			and d.title != "" and d.how != "", "%s: its type, reward and class" % d.id)
		var said := (d.text + " " + d.how + " " + d.title).to_lower()
		for key in powers:
			t.check(not said.contains(key), "%s names no power (%s)" % [d.id, key])
	t.check(MissionWishes.find("lamb_friend").runner == MercyWish and MissionWishes.find("lamb_friend").params.get("mode") == "follow"
		and MissionWishes.find("lamb_silent").params.get("rule") == "no_toll" and MissionWishes.find("lamb_fearless").params.get("rule") == "no_pursuer"
		and MissionWishes.find("lamb_shelter").params.get("place") == "house" and MissionWishes.find("lamb_merciful").runner == KeepAliveWish
		and MissionWishes.find("lamb_merciful").params.get("group") == "soldiers",
		"the runners the spec names")


## No pair is ever heard twice in a type (L1 and L5 both Freedom) or as two keep wishes (L3, L4); a Ruin or Death night never hears L2 or L4 (no route).
static func _pairs(t) -> void:
	var by := {}
	for type: String in GodTree.RING:
		by[type] = GodTree.keys_for(type, 1)
	var bad := 0
	var always_two := true
	for n in 120:
		var seed_n := Descent.seed_for(n + 1, "lost_lamb")
		for type: String in GodTree.RING:
			var two := Wishes.pick_for("lost_lamb", seed_n, by[type], type)  # the whole pool and the night's type (P7): the family alone has one wish for Decree
			always_two = always_two and two.size() == 2
			if two.size() == 2 and not MissionWishes.compatible(two[0], two[1]):
				bad += 1
			for d in two:
				if not Wishes.heard_by(d, type):
					bad += 1
				if (type == "ruin" and d.id == "lamb_merciful") or (type == "death" and d.id == "lamb_merciful"):  # Death proved Silent (608f08b9)
					bad += 1
	t.check(always_two and bad == 0, "every pick for every god type is two compatible wishes it proved (bad %d)" % bad)
	var ids := []
	for n in 60:
		for d in Wishes.pick_family("lost_lamb", n, PackedStringArray()):
			ids.append(d.id)
	t.check(ids.has("lamb_friend") and not ids.has("lamb_silent") and ids.has("lamb_shelter") and ids.has("lamb_merciful") and ids.has("lamb_fearless"),
		"with the loadout unknown every candidate is heard on some night")


# --- the director's accessors --------------------------------------------------------------------------------------------------------------

## Wish Rework C14: appointed() is not empty and holds every person the director appointed.
static func _appointed(t) -> void:
	var s := _night(["lamb_shelter"])
	var d: LambBoardDirector = s.d
	var all: Array[Person] = d.appointed()
	t.check(not all.is_empty(), "appointed() is not empty")
	var must: Array = [d.charge, d.investigator]
	for w in d.ways:
		must.append_array(w.watchers)
	for squad: Array in d.patrols:
		must.append_array(squad)
	for p: Variant in d.watch:
		must.append(p)
	var missing := 0
	for p: Variant in must:
		if p == null or not all.has(p):
			missing += 1
	t.check(missing == 0, "appointed() holds the acolyte, the investigator, every warden and every patrolman (%d missing)" % missing)
	var pursuers := d.pursuers()
	t.check(not pursuers.has(d.charge) and pursuers.has(d.investigator) and pursuers.size() == all.size() - 1,
		"pursuers() are the hunters: everyone appointed but the acolyte (%d of %d)" % [pursuers.size(), all.size()])
	for p in all:
		t.check(MissionDirector._alive(p), "appointed person is alive")
		break
	_done(s)


static func _accessors(t) -> void:
	var s := _night(["lamb_fearless"])
	var d: LambBoardDirector = s.d
	t.check(d.acolyte() == d.charge and d.hide_spot() == d.charge_start and d.hide_spot() == LambBoardDirector.STARTS[0],
		"acolyte() and hide_spot(): him, and his drawn hiding place")
	t.check(not d.pursuing() and not d.seized(), "at 0:00 nobody pursues and nobody holds him")
	var inv := d.investigator as Person
	d._inv_pursuing = true
	t.check(d.pursuing(), "the investigator in pursuit: pursuing()")
	inv.whisper(inv.ground_pos + Vector2(3.0, 0.0), MindWhisperFx.LINGER)
	t.check(inv.held_by_god() and not d.pursuing(), "held by the god (whispered): not pursuing")
	inv.mind = Person.Mind.POST
	d._forgot[inv.get_instance_id()] = true
	t.check(not d.pursuing(), "one who forgot the watch is not pursuing")
	d._forgot.erase(inv.get_instance_id())
	t.check(d.pursuing(), "and once more he is")
	d._inv_pursuing = false
	t.check(not d.pursuing(), "searching the doorways is not pursuit")
	var by := (d.patrols[1] as Array)[0] as Person
	d._seize(d.charges[0], by)
	t.check(d.seized() and d.held, "seized(): a seizer holds him")
	_done(s)


# --- the friend ----------------------------------------------------------------------------------------------------------------------------

## bind() sets the friend within FRIEND_NEAR of the drawn hiding place; he is the wish's own person (reserved, never appointed, not the wisher); the same
## seed picks the same friend and the same spot.
static func _friend_set(t) -> void:
	var s := _night(["lamb_friend"])
	var d: LambBoardDirector = s.d
	var w := _wish(s) as MercyWish
	t.check(w.bound and w.target != null and w.wisher != null and w.target != w.wisher, "the friend is bound, and is not the wisher")
	t.check(w.target.ground_pos.distance_to(d.hide_spot()) <= MercyWish.FRIEND_NEAR + 0.05, "set down within %.1f of the hiding place (%.2f)" % [MercyWish.FRIEND_NEAR, w.target.ground_pos.distance_to(d.hide_spot())])
	t.check(d.reserved.has(w.target) and d.reserved.has(w.wisher) and not d.appointed().has(w.target) and not d.appointed().has(w.wisher),
		"the friend and the wisher are reserved, and none of the director's")
	var idx: int = (s.crowd as Crowd).citizens.find(w.target)
	var at := w.target.ground_pos
	var wisher_idx: int = (s.crowd as Crowd).citizens.find(w.wisher)
	_done(s)
	var s2 := _night(["lamb_friend"])
	var w2 := _wish(s2) as MercyWish
	t.check((s2.crowd as Crowd).citizens.find(w2.target) == idx and (s2.crowd as Crowd).citizens.find(w2.wisher) == wisher_idx
		and w2.target.ground_pos.distance_to(at) < 0.001, "the same seed: the same friend, the same wisher, the same spot")
	_done(s2)
	var s3 := _night(["lamb_friend"], 8)
	var w3 := _wish(s3) as MercyWish
	t.check((s3.crowd as Crowd).citizens.find(w3.target) != idx or (s3.crowd as Crowd).citizens.find(w3.wisher) != wisher_idx, "another seed, another pair")
	_done(s3)


## The soldiers seize only a charge: the friend stands beside a warden in plain sight, the acolyte indoors, and nobody lays a hand on him.
static func _friend_not_seized(t) -> void:
	var s := _night(["lamb_friend"])
	var d: LambBoardDirector = s.d
	var f := _friend(s)
	var warden := d.ways[SIDE].watchers[0] as Person
	d._take_inside(d.charge, null)
	d.charge.ground_pos = warden.ground_pos + Vector2(5.0, 5.0)
	Kit.arrive(f, warden.ground_pos + Vector2(0.8, 0.0))
	f.anchor = f.ground_pos
	var before := f.mind
	_run(s, 6.0, false)
	t.check(d.seizures == 0 and not d.is_seized(f) and d.charges.size() == 1,
		"a friend beside a warden is not seized (seizures %d)" % d.seizures)
	t.check(d.charges.size() == 1 and not d.held, "and the director still has only the acolyte for a charge")
	_done(s)


## The friend stays within reach while the acolyte walks the whole way out, and leaves with him: the wish is granted at the win.
static func _friend_follows(t) -> void:
	var s := _night(["lamb_friend"])
	var d: LambBoardDirector = s.d
	var w := _wish(s) as MercyWish
	_blind_but(d)
	var worst := 0.0
	var walked := 0.0
	var steps := 0
	while steps < 900 and not d.escaped and MissionDirector._alive(w.target):
		_run(s, 0.25)
		steps += 1
		if MissionDirector._alive(d.charge) and not d.charge.inside:
			var gap := w.target.ground_pos.distance_to(d.charge.ground_pos)
			if d.charge.ground_pos.distance_to(d.charge_start) > 2.0:
				worst = maxf(worst, gap)
				walked += 0.25
	t.check(walked > 8.0 and worst <= MercyWish.FOLLOW_OUT, "while the acolyte walks the friend stays within %.1f (worst %.2f over %.0f s walked)" % [MercyWish.FOLLOW_OUT, worst, walked])
	t.check(d.escaped, "the acolyte got out")
	_run(s, 1.0)
	t.check(w.check(s.rules) == Objective.Status.DONE and _state(w) == "granted", "the friend left with him: granted (%s)" % _state(w))
	t.check((s.rules as Rules).main_done and not (s.rules as Rules).finished, "the night is held open for the wishes after the win")
	_done(s)


## The friend stands by the door while the acolyte hides in a doorway (the acolyte runs to hide when both gates are watched).
static func _friend_hides(t) -> void:
	var s := _night(["lamb_friend"])
	var d: LambBoardDirector = s.d
	var w := _wish(s) as MercyWish
	d._start_bolt(false)
	var took := _until(s, 60.0, func() -> bool: return d.charge.inside)
	t.check(took >= 0.0 and d.state == LambBoardDirector.State.HIDDEN_IN_DOOR, "the acolyte goes indoors to hide")
	_run(s, 6.0)
	t.check(not w.target.inside and w.target.ground_pos.distance_to(d._door) <= 4.0 and w.status == Objective.Status.PENDING,
		"the friend waits at his door (%.1f from it), outside and unhurt" % w.target.ground_pos.distance_to(d._door))
	_done(s)


## One lift takes both out: the acolyte and the friend set down outside the walls together; granted.
static func _friend_lifted(t) -> void:
	var s := _night(["lamb_friend"])
	var d: LambBoardDirector = s.d
	var w := _wish(s) as MercyWish
	_blind_but(d)
	_run(s, 0.3, false)
	var to := _out_point(s)
	Kit.arrive(d.charge, to)
	Kit.arrive(w.target, to + Vector2(0.4, 0.4))
	_run(s, 2.0, false)
	t.check(d.escaped and w.check(s.rules) == Objective.Status.DONE, "one lift takes both out: granted at the win (%s)" % _state(w))
	_done(s)


## The acolyte out, the friend 10 away: he walks on to that way out and escapes; granted then.
static func _friend_left(t) -> void:
	var s := _night(["lamb_friend"])
	var d: LambBoardDirector = s.d
	var w := _wish(s) as MercyWish
	_blind_but(d)
	_run(s, 0.3, false)
	var out: Vector2 = d.ways[SIDE].out
	var far := Vector2.INF
	for pt in (s.crowd as Crowd)._grid.path(out + Vector2(-1.0, 0.0), d.hide_spot()):
		if pt.distance_to(out) >= 10.0:
			far = pt
			break
	t.check(far != Vector2.INF, "a walkable spot 10 or more from the way out")
	Kit.arrive(w.target, far)
	w.target.anchor = far
	Kit.arrive(d.charge, out + Vector2(-1.0, 0.0))
	_run(s, 0.6, false)
	t.check(d.escaped and w.status == Objective.Status.PENDING and w._acolyte_out and not w._with_him, "the acolyte is out; the friend, far off, is not")
	var took := _until(s, 90.0, func() -> bool: return w.check(s.rules) != Objective.Status.PENDING)
	t.check(took >= 0.0 and w.status == Objective.Status.DONE, "he walks on to that way out and escapes: granted (%.0f s, %s)" % [took, _state(w)])
	_done(s)


## The friend dies: failed. The acolyte lost (taken back, or dead) before the friend is out: failed. A friend already out stays granted.
static func _friend_fails(t) -> void:
	var s := _night(["lamb_friend"])
	var w := _wish(s) as MercyWish
	ClarityKit.apply(s, "kill", w.target)
	_run(s, 0.3, false)
	t.check(w.check(s.rules) == Objective.Status.FAILED, "the friend dies: failed")
	_done(s)
	s = _night(["lamb_friend"])
	w = _wish(s) as MercyWish
	var d: LambBoardDirector = s.d
	d.taken = true
	w.step(s.rules, DT)
	t.check(w.check(s.rules) == Objective.Status.FAILED, "the acolyte taken back to the Temple: failed")
	_done(s)
	s = _night(["lamb_friend"])
	w = _wish(s) as MercyWish
	ClarityKit.apply(s, "kill", (s.d as LambBoardDirector).charge)
	w.step(s.rules, DT)
	t.check(w.check(s.rules) == Objective.Status.FAILED, "the acolyte dies: failed")
	_done(s)


# --- the Merciful God, Freedom from Fear, A Silent Departure, Shelter ----------------------------------------------------------------------------

## The hunters are the wardens, the patrolmen and the investigator; one lifted out of the walls counts alive; a patrol killed fails; out the acolyte, held.
static func _merciful_out(t) -> void:
	var s := _night(["lamb_merciful"])
	var d: LambBoardDirector = s.d
	var w := _wish(s) as KeepAliveWish
	t.check(w.bound and w.group.size() == (s.crowd as Crowd).soldiers.size() and w.group.size() >= 6 and w.held(), "bound to every soldier of the crowd (%d), held from 0:00" % w.group.size())
	var warden := d.ways[SIDE].watchers[0] as Person
	var outside := ClarityKit.outside_point(warden.ground_pos)
	Kit.arrive(warden, outside)
	_run(s, 3.0, false)
	t.check(w.check(s.rules) == Objective.Status.PENDING and w.held(), "a warden lifted out of the walls counts alive: still held")
	var inv := d.investigator as Person
	t.check(MissionDirector._alive(inv), "the investigator lives")
	_done(s)
	s = _night(["lamb_merciful"])
	d = s.d
	w = _wish(s) as KeepAliveWish
	ClarityKit.apply(s, "kill", (d.patrols[1] as Array)[0])
	w.step(s.rules, DT)
	t.check(w.check(s.rules) == Objective.Status.FAILED and not w.held(), "a patrolman killed: failed")
	_done(s)
	s = _night(["lamb_merciful"])
	d = s.d
	w = _wish(s) as KeepAliveWish
	_blind_but(d)
	_run(s, 0.3, false)
	Kit.arrive(d.charge, _out_point(s))
	_run(s, 1.0, false)
	(s.night as Descent).close(s.rules)
	t.check(d.escaped and w.status == Objective.Status.PENDING and w.held(), "out with nobody killed: held at the win")
	(s.rules as Rules).ascended = true
	(s.night as Descent).close(s.rules)
	t.check(w.status == Objective.Status.DONE, "granted on the ascent")
	_done(s)


## Judged at the moment he leaves: the investigator held (whispered) or gone: granted; in pursuit: failed.
static func _no_pursuer(t) -> void:
	for how in ["pursues", "held", "dead", "searching"]:
		var s := _night(["lamb_fearless"])
		var d: LambBoardDirector = s.d
		var w := _wish(s)
		var inv := d.investigator as Person
		_blind_but(d, [inv])
		d._inv_pursuing = true
		match how:
			"held":
				inv.whisper(inv.ground_pos + Vector2(3.0, 0.0), MindWhisperFx.LINGER)
			"dead":
				ClarityKit.apply(s, "kill", inv)
			"searching":
				d._inv_pursuing = false
		if how != "searching":
			_run(s, 0.3, false)
		Kit.arrive(d.charge, _out_point(s))
		_run(s, 0.6, false)
		var want := Objective.Status.FAILED if how == "pursues" else Objective.Status.DONE
		t.check(d.escaped and (s.rules as Rules).main_done and w.check(s.rules) == want,
			"no_pursuer, investigator %s at the moment he leaves: %s" % [how, "failed" if want == Objective.Status.FAILED else "granted"])
		_done(s)


## The bell: tolled before the win fails it at once, even if he gets out; never tolled: granted at the win.
static func _silent(t) -> void:
	var s := _night(["lamb_silent"])
	var d: LambBoardDirector = s.d
	var w := _wish(s)
	_blind_but(d)
	_run(s, 0.3, false)
	Kit.arrive(d.charge, _out_point(s))
	_run(s, 0.6, false)
	t.check(d.escaped and w.check(s.rules) == Objective.Status.DONE, "he is out and the bell never tolled: granted")
	_done(s)
	s = _night(["lamb_silent"])
	d = s.d
	w = _wish(s)
	_blind_but(d)
	(s.crowd as Crowd).alarms.bell_rung = true
	_run(s, 0.3, false)
	t.check(w.check(s.rules) == Objective.Status.FAILED, "the bell tolls first: failed at once")
	Kit.arrive(d.charge, _out_point(s))
	_run(s, 0.6, false)
	t.check(d.escaped and w.status == Objective.Status.FAILED, "and getting out afterwards does not restore it")
	_done(s)


## The shelter is the dwelling nearest his drawn hiding place; a blow, a fire or rot on it fails the wish; held to the ascent otherwise.
static func _shelter(t) -> void:
	var s := _night(["lamb_shelter"])
	var d: LambBoardDirector = s.d
	var w := _wish(s) as KeepPlaceWish
	var best: Structure = null
	for st: Structure in (s.town as Town)._built:
		if RuinWish.fits(st, "house") and (best == null or st.center().distance_to(d.hide_spot()) < best.center().distance_to(d.hide_spot())):
			best = st
	t.check(w.bound and w.target == best and w.held(), "the shelter is the house nearest his hiding place, held")
	t.check(not d.reserved_places.has(w.target), "bind() reserved no building")
	for how in ["fire", "blight", "blow"]:
		var s2 := _night(["lamb_shelter"])
		var w2 := _wish(s2) as KeepPlaceWish
		match how:
			"fire":
				(s2.crowd as Crowd).fires.ignite(w2.target, 0.5)
			"blight":
				(s2.env as EnvironmentField).structure_blighted.emit(w2.target)
			"blow":
				w2.target.hp -= 1.0
		t.check(w2.check(s2.rules) == Objective.Status.FAILED and not w2.held(), "%s on the shelter fails it" % how)
		_done(s2)
	(s.rules as Rules).ascended = true
	(s.night as Descent).close(s.rules)
	t.check(w.status == Objective.Status.DONE, "a shelter kept whole is granted on the ascent")
	_done(s)


## R5: nothing is free at the draw. No townsman left for the friend, and the wish is not heard.
static func _nothing_free(t) -> void:
	var s := _night(["lamb_shelter"])
	var def := MissionWishes.find("lamb_friend")
	var taken: Array = []
	for p in (s.crowd as Crowd).citizens:
		taken.append(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var w := def.instance() as MissionWish
	var n := taken.size()
	t.check(not w.choose(s.crowd, s.town, rng, taken) and taken.size() == n, "no friend to be had: not heard, and nobody taken")
	# one townsman of no faith left: a wisher and no friend
	var one: Array = taken.duplicate()
	var free: Person = null
	for p in (s.crowd as Crowd).citizens:
		if Wish.lay(s.crowd, []).has(p):
			free = p
			break
	one.erase(free)
	var w2 := def.instance() as MissionWish
	var m := one.size()
	t.check(not w2.choose(s.crowd, s.town, rng, one) and one.size() == m, "one left: a wisher and no friend: not heard")
	_done(s)


## Wish Rework C15: each wish gives one plain reason line for each way it is not granted, and none while it holds or once granted.
static func _why_not(t) -> void:
	# No One Left Behind: friend dead, acolyte lost, unanswered
	var s := _night(["lamb_friend"])
	var w := _wish(s) as MercyWish
	t.check(w.why_not() == "His friend did not get out", "friend: unanswered while open")
	ClarityKit.apply(s, "kill", w.target)
	w.step(s.rules, DT)
	w.check(s.rules)
	t.check(w.status == Objective.Status.FAILED and w.why_not() == "His friend died", "friend dead: %s" % w.why_not())
	_done(s)
	s = _night(["lamb_friend"])
	w = _wish(s) as MercyWish
	(s.d as LambBoardDirector).taken = true
	w.step(s.rules, DT)
	w.check(s.rules)
	t.check(w.why_not() == "The friend was left behind", "acolyte taken: %s" % w.why_not())
	_done(s)
	s = _night(["lamb_friend"])
	w = _wish(s) as MercyWish
	t.check(w.status == Objective.Status.PENDING, "open")
	t.check(MissionWishes.find("lamb_friend").instance().why_not() == "His friend did not get out", "unanswered: the friend did not get out")
	_done(s)
	# the at-win wishes
	for rule in ["no_toll", "no_pursuer"]:
		var id := "lamb_silent" if rule == "no_toll" else "lamb_fearless"
		var s2 := _night([id])
		var a := _wish(s2) as AtWinWish
		t.check(a.why_not() == "He did not get out", "%s: unanswered before the win" % id)
		a.status = Objective.Status.FAILED
		t.check(a.why_not() == ("The bell tolled before he was out" if rule == "no_toll" else "Someone was hunting him as he left"), "%s: failed: %s" % [id, a.why_not()])
		a.status = Objective.Status.DONE
		t.check(a.why_not() == "", "%s: granted, no reason" % id)
		_done(s2)
	# shelter and merciful
	var s3 := _night(["lamb_shelter"])
	var k := _wish(s3) as KeepPlaceWish
	t.check(k.why_not() == "", "shelter held: no reason")
	k.target.hp -= 1.0
	k.check(s3.rules)
	t.check(k.why_not() == "The widow's house was harmed", "shelter harmed: %s" % k.why_not())
	_done(s3)
	var s4 := _night(["lamb_merciful"])
	var m := _wish(s4) as KeepAliveWish
	t.check(m.why_not() == "", "merciful held: no reason")
	ClarityKit.apply(s4, "kill", ((s4.d as LambBoardDirector).patrols[1] as Array)[0])
	m.step(s4.rules, DT)
	m.check(s4.rules)
	t.check(m.why_not() == "A soldier died", "a hunter died: %s" % m.why_not())
	_done(s4)

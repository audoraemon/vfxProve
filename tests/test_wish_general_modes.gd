extends RefCounted
## Shared Wish Pool SP-2 (spec 6.3, 6.4): the runners' general modes and the director focus. A keep wish on "house" and a quarter drawn from
## wish_focus() give today's targets on the Warning, the Lamb and the Harvest; a house avoids what the other wishes took; a quarter lists
## its ring; the soldiers' group; why_not() keyed by the night's mission; wish_focus() only reads.

const Starfall := preload("res://tests/test_starfall.gd")
const Harvest := preload("res://tests/test_broken_harvest_rework.gd")
const LambTests := preload("res://tests/test_wishes_lamb.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")


static func run(t) -> void:
	_focus_home(t)
	_house_avoids_taken(t)
	_quarter_places(t)
	_quarter_keeps_off_targets(t)
	_soldiers_group(t)
	_why_not_by_night(t)
	_focus_readonly(t)


static func _rng(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


static func _house_def() -> WishDef:
	return WishDef.make("test_house", "Keep a house whole", &"prosperity", 10, KeepPlaceWish, {"place": "house", "label": "HOUSE"})


## `def` chosen and bound on `director`; null when the town cannot give it.
static func _make(def: WishDef, s: Dictionary, director: MissionDirector, n: int, taken: Array = []) -> MissionWish:
	var w := def.instance() as MissionWish
	w.heard_as(7, "test")
	if not w.choose(s.crowd, s.town, _rng(n), director.appointed().duplicate()):
		return null
	if not w.bind(director, taken):
		return null
	w.bound = true
	return w


static func _nearest_house(s: Dictionary, at: Vector2, reach: float, skip: Array) -> Structure:
	var best: Structure = null
	for st: Structure in (s.town as Town)._built:
		if not is_instance_valid(st) or st.destroyed or not RuinWish.fits(st, "house") or skip.has(st):
			continue
		var d := st.center().distance_to(at)
		if d <= reach and (best == null or d < best.center().distance_to(at)):
			best = st
	return best


## Warning: the quarter's centre is today's drawn post; Lamb: the house is today's shelter; Harvest: today's poor house; the old names read as house.
static func _focus_home(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var good := true
	for n in range(1, 6):
		var w := _make(MissionWishes.find("peaceful_streets"), s, d, n) as KeepQuarterWish
		var r := _rng(n)  # the same stream: choose() draws first, then bind() draws today's post index
		var probe := MissionWishes.find("peaceful_streets").instance() as MissionWish
		probe.choose(s.crowd, s.town, r, d.appointed().duplicate())
		var want := d.post_of(r.randi_range(0, d.stars_total() - 1))
		probe.release()
		good = good and w != null and w.centre == want
		if w != null:
			w.release()
	t.check(good, "Warning: the quiet streets' centre is the post today's draw gives, seeds 1-5")
	var f := d.wish_focus()
	t.check(f.size() == 3 and f[0] == d.post_of(0) and f[2] == d.post_of(2), "Starfall's focus is every star's post")
	Starfall._done(s)

	var ls := LambTests._night(["lamb_shelter"])
	var ld: LambBoardDirector = ls.d
	var lw := _make(_house_def(), ls, ld, 4) as KeepPlaceWish
	var shelter := (LambTests._wish(ls) as KeepPlaceWish)
	var best := _nearest_house(ls, ld.hide_spot(), INF, ld.reserved_places)
	t.check(ld.wish_focus() == [ld.hide_spot()] and lw != null and lw.target == best and shelter.target == best,
			"Lamb: the house is the dwelling nearest his hiding place, the shelter's own pick (%s)" % [lw.target if lw != null else null])
	if lw != null:
		lw.release()

	for rich: int in HarvestBoardDirector.RICH_CHOICES:
		var hs := Harvest._world([rich, 0, 0, 0, 0])
		var hd: HarvestBoardDirector = hs.d
		var same := true
		for n in range(1, 6):
			var poor := _make(MissionWishes.find("bread_for_the_poor"), hs, hd, n) as KeepPlaceWish
			var house := _make(_house_def(), hs, hd, n) as KeepPlaceWish
			same = same and poor != null and house != null and poor.target == house.target
			if poor != null:
				var near := false
				for g in hd.targets:
					near = near or poor.target.center().distance_to(KeepPlaceWish.door_of(g)) <= KeepPlaceWish.POOR_R
				same = same and near
				poor.release()
			if house != null:
				house.release()
		t.check(same and hd.wish_focus().size() == 3, "Harvest rich=%d: the poor house is the house wish's, within POOR_R of a door, seeds 1-5" % rich)
		Harvest._done(hs)
	LambTests._done(ls)


## A house never lands on a structure `taken` names; on the Warning's posts the nearest standing dwelling within FOCUS_R of a post.
static func _house_avoids_taken(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var a := _make(_house_def(), s, d, 3) as KeepPlaceWish
	t.check(a != null and a.target != null, "Warning: a house is found near a post")
	if a != null:
		var near := false
		for p in d.wish_focus():
			near = near or a.target.center().distance_to(p) <= KeepPlaceWish.FOCUS_R
		t.check(near, "and it stands within FOCUS_R of a post")
		var b := _make(_house_def(), s, d, 3, [a.target]) as KeepPlaceWish
		t.check(b == null or b.target != a.target, "the same draw with that house taken gives another (or none)")
		if b != null:
			b.release()
		a.release()
	Starfall._done(s)


## After bind() a quarter lists the standing structures of its ring.
static func _quarter_places(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var w := _make(MissionWishes.find("peaceful_streets"), s, d, 2) as KeepQuarterWish
	var want := 0
	for st: Structure in (s.town as Town)._built:
		if is_instance_valid(st) and not st.destroyed and st.center().distance_to(w.centre) <= KeepQuarterWish.QUARTER_R:
			want += 1
	var places := w.places()
	var all_in := true
	for p in places:
		all_in = all_in and p.center().distance_to(w.centre) <= KeepQuarterWish.QUARTER_R
	t.check(want > 0 and places.size() >= want and all_in, "the ring's %d standing structures are the quarter's places (%d)" % [want, places.size()])
	w.release()
	Starfall._done(s)


static func _soldiers_group(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var def := WishDef.make("test_soldiers", "Let no soldier die", &"salvation", 10, KeepAliveWish, {"group": "soldiers", "label": "SOLDIER"})
	var w := _make(def, s, d, 1) as KeepAliveWish
	var crowd: Crowd = s.crowd
	t.check(w != null and w.group.size() > 5, "the group is the crowd's soldiers at bind (%d)" % [w.group.size() if w != null else -1])
	t.check(w._target_tags().is_empty(), "no map tag for the soldiers' group")
	var walker := w.group[0]
	walker.ground_pos = Vector2(-500.0, -500.0)  # out past the walls
	(s.crowd as Crowd).advance(0.05)
	w.step(s.rules, 0.05)
	t.check(not w._dead and w.status == Objective.Status.PENDING, "a soldier who leaves the walls does not fail it")
	var victim := w.group[1]
	(s.field as EnemyField).kill(victim, &"doom", victim.ground_pos)
	w.step(s.rules, 0.05)
	t.check(w._dead and w._act(s.rules) == Objective.Status.FAILED, "a soldier killed fails it")
	w.release()
	# SP-11 finding 5: a soldier the director added after bind (Crowd.add_soldier) fails it too, one killed beside a citizen does not
	var w2 := _make(def, s, d, 1) as KeepAliveWish
	var late := (s.crowd as Crowd).add_soldier(Vector2(0.0, 0.0))
	t.check(late != null and not w2._ids.has(late.get_instance_id()), "a soldier set down after bind is not in the group")
	var citizen: Person = (s.crowd as Crowd).citizens[0]
	(s.field as EnemyField).kill(citizen, &"doom", citizen.ground_pos)
	w2.step(s.rules, 0.05)
	t.check(not w2._dead, "a citizen killed does not fail it")
	(s.field as EnemyField).kill(late, &"doom", late.ground_pos)
	w2.step(s.rules, 0.05)
	t.check(w2._dead and w2._act(s.rules) == Objective.Status.FAILED, "a soldier added after bind and killed fails it")
	w2.release()
	Starfall._done(s)


static func _why_not_by_night(t) -> void:
	var lines := {
		["unheard_omen", "warning"]: ["The bell tolled before the warnings were stopped", "The warnings were not stopped before the night ended"],
		["lamb_silent", "lost_lamb"]: ["The bell tolled before he was out", "He did not get out"],
		["unseen_famine", "spoiled_harvest"]: ["The town rose in alarm first", "The reserve was not spoiled in time"],
		["unheard_omen", "tier3_night"]: ["The bell tolled first", "The night was not won before the bell"],
		["unseen_famine", "tier3_night"]: ["The town rose in alarm first", "The night was not won unseen"],
	}
	for key: Array in lines:
		for failed in [true, false]:
			var w := MissionWishes.find(key[0]).instance() as AtWinWish
			w.heard_as(7, key[1])
			w.status = Objective.Status.FAILED if failed else Objective.Status.PENDING
			var want: String = lines[key][0 if failed else 1]
			t.check(w.why_not() == want, "%s on %s (%s): %s" % [key[0], key[1], "failed" if failed else "open", w.why_not()])
	# the night's mission decides, not the wish's own home
	var home := MissionWishes.find("unheard_omen").instance() as AtWinWish
	home.heard_as(7, "lost_lamb")
	home.status = Objective.Status.FAILED
	t.check(home.why_not() == "The bell tolled before he was out", "a Warning wish heard on the Lamb's night speaks the Lamb's line")


static func _focus_readonly(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var before_r := d.reserved.duplicate()
	var before_p := d.reserved_places.duplicate()
	var before_t := d.tags().size()
	var a := d.wish_focus()
	var b := d.wish_focus()
	t.check(a == b and d.reserved == before_r and d.reserved_places == before_p and d.tags().size() == before_t,
			"wish_focus() twice changes nothing: same lists, same tags, same answer")
	var base := MissionDirector.new()
	t.check(base.wish_focus().is_empty(), "the base director's focus is its tags and places: none by default")
	Starfall._done(s)


## SP-11 finding 1: a quiet quarter never sits on a building the mission must destroy, nor on one another wish set aside. The default focus
## leaves out the director's own targets and the places already set aside; bind() skips a focus point whose ring holds one.
static func _quarter_keeps_off_targets(t) -> void:
	for id: String in ["armoury", "crowns_bread", "spoiled_harvest"]:
		var def := TierBook.board(id)
		var s := Kit.world(def)
		var d: MissionDirector = s.d
		var bad_focus := _focus_on_targets(s, d)
		var sat_on := 0
		var made := 0
		for n in range(1, 13):
			var w := _make(MissionWishes.find("peaceful_streets"), s, d, n) as KeepQuarterWish
			if w == null:
				continue
			made += 1
			for st: Structure in (s.town as Town)._built:
				if is_instance_valid(st) and d.wants_down(st) and st.center().distance_to(w.centre) <= KeepQuarterWish.QUARTER_R:
					sat_on += 1
			w.release()
		t.check(bad_focus == 0 and sat_on == 0, "%s: no focus point (the director's own override too) stands on, and no quarter's ring holds a building the night must destroy (focus %d, rings %d, %d made)" % [id, bad_focus, sat_on, made])
		Kit.done(s)
	_veil_night_quarters(t)
	_focus_overrides_clean(t)
	# SP-11 finding 9 (The Long Night): Act I is the Warning, whose quarter binds once and whose ring joins reserved_places for every act. No act's
	# director after it (Festival, Procession, Judgement) refuses a place by reserved_places, and Judgement's target (the Citadel) is in no post's ring.
	var s9 := Starfall._world()
	var d9: StarfallDirector = s9.d
	var citadel_in := 0
	for at in d9.wish_focus():
		for st: Structure in (s9.town as Town)._built:
			if is_instance_valid(st) and st.role == &"citadel" and st.center().distance_to(at) <= KeepQuarterWish.QUARTER_R:
				citadel_in += 1
	t.check(citadel_in == 0, "no Warning post's quarter holds the Citadel, so Long Night's Act III never has a target in a kept quarter (%d)" % citadel_in)
	Starfall._done(s9)
	# a structure in `taken` (another wish's target, bound before) is never inside the ring
	var s2 := Starfall._world()
	var d2: StarfallDirector = s2.d
	var first := _make(MissionWishes.find("peaceful_streets"), s2, d2, 2) as KeepQuarterWish
	var held: Array = first.places().duplicate()
	var centre0 := first.centre
	first.release()
	var clean := true
	var found := 0
	for n in range(1, 6):
		var again := _make(MissionWishes.find("peaceful_streets"), s2, d2, n, held) as KeepQuarterWish
		if again == null:
			continue
		found += 1
		for st: Structure in held:
			clean = clean and st.center().distance_to(again.centre) > KeepQuarterWish.QUARTER_R
		again.release()
	t.check(held.size() > 0 and clean, "a quarter's ring holds nothing in `taken` (%d taken near %s, %d quarters made)" % [held.size(), centre0, found])
	# ... nor anything the director set aside for the wishes
	var d3_clean := true
	d2.reserved_places.assign(held)
	for n in range(1, 6):
		var again2 := _make(MissionWishes.find("peaceful_streets"), s2, d2, n) as KeepQuarterWish
		if again2 == null:
			continue
		for st: Structure in held:
			d3_clean = d3_clean and st.center().distance_to(again2.centre) > KeepQuarterWish.QUARTER_R
		again2.release()
	t.check(d3_clean, "and nothing in the director's reserved_places")
	Starfall._done(s2)


## How many of `d`'s wish_focus() points stand on a building the night wants down or on another wish's place centre.
static func _focus_on_targets(s: Dictionary, d: MissionDirector) -> int:
	var bad := 0
	for at in d.wish_focus():
		for st: Structure in (s.town as Town)._built:
			if not is_instance_valid(st):
				continue
			if (d.wants_down(st) or d.reserved_places.has(st)) and st.footprint.has_point(at):
				bad += 1
	return bad


## The three overrides (Harvest, Lamb, Warning) answer through MissionDirector.focus_clean(): nothing on a target or on a set-aside place.
static func _focus_overrides_clean(t) -> void:
	var hs := Harvest._world([HarvestBoardDirector.RICH_CHOICES[0], 0, 0, 0, 0])
	var hd: HarvestBoardDirector = hs.d
	var before := hd.wish_focus().size()
	var granary: Structure = hd.targets[0]
	hd.reserved_places.append(granary)  # as if a wish had set the granary aside: its centre is no focus, whatever the point is
	var raw: Array[Vector2] = []
	for g in hd.granaries():
		raw.append(g.footprint.get_center())
	t.check(before == 3 and hd.focus_clean(raw).is_empty() and _focus_on_targets(hs, hd) == 0,
			"Harvest: the focus is clean of targets and set-aside places (%d doors kept, every granary's centre dropped: each stands on a target)" % before)
	var spot := Vector2(granary.footprint.get_center())
	var on_target: Array[Vector2] = [spot, Vector2(999.0, 999.0)]
	var only_far: Array[Vector2] = [Vector2(999.0, 999.0)]
	t.check(hd.focus_clean(on_target) == only_far, "and a point standing on a granary the night wants down is dropped")
	Harvest._done(hs)
	var ls := LambTests._night(["lamb_shelter"])
	var ld: LambBoardDirector = ls.d
	var hide: Array[Vector2] = [ld.hide_spot()]
	t.check(ld.wish_focus() == hide and _focus_on_targets(ls, ld) == 0, "Lamb: the hiding place stays the focus, clean of targets")
	LambTests._done(ls)
	var ss := Starfall._world()
	var sd: StarfallDirector = ss.d
	var post: Vector2 = sd.post_of(0)
	var holder: Structure = null
	for st: Structure in (ss.town as Town)._built:
		if is_instance_valid(st) and not st.destroyed:
			holder = st
			break
	sd.reserved_places.append(holder)
	var pair: Array[Vector2] = [holder.footprint.get_center(), post]
	var just_post: Array[Vector2] = [post]
	t.check(sd.wish_focus().size() == 3 and sd.focus_clean(pair) == just_post and _focus_on_targets(ss, sd) == 0, "Warning: the posts stay the focus, a set-aside place's centre is dropped")
	Starfall._done(ss)


## A typed-god (Veil) night on the Destroy missions: the quarter's ring holds no target and none of a Ruin wish's target, and the focus after bind avoids that target.
static func _veil_night_quarters(t) -> void:
	var made := 0
	var bad := 0
	for id: String in ["armoury", "crowns_bread", "spoiled_harvest"]:
		var def := TierBook.board(id)
		for n in range(1, 9):
			var s := Kit.world(def)
			var d: MissionDirector = s.d
			var night := Descent.new().setup(def, Descent.seed_for(n, id))
			night.god_override = "veil"
			if n % 2 == 0:  # even seeds: a Ruin wish and the quarter forced together, odd: the pool's own draw for a Veil god
				night.forced_mission_wishes = [WishPool.find("moneylender"), WishPool.find("peaceful_streets")]
			night.reserve(s.rules, d)
			night.attach(s.rules, d)
			var ruin_places: Array[Structure] = []
			for w in night.wishes:
				if w is RuinWish:
					ruin_places.append_array(w.places())
			for w in night.wishes:
				var q := w as KeepQuarterWish
				if q == null:
					continue
				made += 1
				for st: Structure in (s.town as Town)._built:
					if is_instance_valid(st) and st.center().distance_to(q.centre) <= KeepQuarterWish.QUARTER_R and (d.wants_down(st) or ruin_places.has(st)):
						bad += 1
			for at in d.wish_focus():
				for st in ruin_places:
					if st.footprint.has_point(at):
						bad += 1
			night.release()
			Kit.done(s)
	t.check(bad == 0, "Veil nights on armoury, crowns_bread, spoiled_harvest: no quarter ring holds a target or a ruin wish's building, no focus point stands on one (%d quarters, %d bad)" % [made, bad])

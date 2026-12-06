extends RefCounted
## Wish Rework WR-5 (spec §8.1, §9): the Warning's five candidate wishes on the real StarfallDirector in a stepped Aldermere board world.
## Unheard Omen (AtWinWish no_toll), Sacred Mercy (KeepPlaceWish temple), A Father's Return and Eyes of the Crown (WatchmanWish home and
## at_post), Peaceful Streets (KeepQuarterWish at a drawn post). The wishes are chosen and bound after the director's setup() and before its
## first step, as the Descent does it; each test steps the world and the wish together.

const Wishes := preload("res://tests/test_wishes.gd")
const DT := 0.05
const WALK_STEP := 0.25
const WALK_DT := 1.0 / 30.0
static var _frame := 0
const Starfall := preload("res://tests/test_starfall.gd")
const ALL := ["unheard_omen", "sacred_mercy", "fathers_return", "eyes_of_the_crown", "peaceful_streets"]


static func run(t) -> void:
	_defs(t)
	_accessors(t)
	_appointed(t)
	_bind_stable(t)
	_nothing_free(t)
	_father_dreams_home(t)
	_father_relay_pause(t)
	_father_lifted(t)
	_father_dies(t)
	_eye_sets_off(t)
	_eye_stopped(t)
	_omen_toll(t)
	_temple_struck(t)
	_quiet_streets(t)
	_tags(t)
	_picks(t)
	_why_not(t)


## One wish of `id` chosen and bound on the world's director (the night's order: setup, then choose, then bind); `index` forces the star.
static func _wish(s: Dictionary, id: String, seed_n := 4, index := -1) -> MissionWish:
	var w := MissionWishes.find(id).instance() as MissionWish
	w.heard_as(7, "warning")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var d: StarfallDirector = s.d
	var taken: Array = d.reserved.duplicate()
	if not w.choose(s.crowd, s.town, rng, taken):
		return null
	d.reserved.append(w.wisher)
	if not w.bind(d):
		return null
	w.bound = true
	if index >= 0 and w is WatchmanWish:
		(w as WatchmanWish).index = index
	return w


## The world and the wish together for `seconds`: the crowd, the rules (the director), then the wish as the Descent steps it. With a
## `walker` the step is WALK_STEP and he is moved in short frames (people do not move on their own in a world with no engine frames).
static func _go(s: Dictionary, w: Wish, seconds: float, walker: Person = null) -> void:
	var step := WALK_STEP if walker != null else DT
	for i in roundi(seconds / step):
		(s.crowd as Crowd).advance(step)
		(s.rules as Rules).advance(step)
		if walker != null:
			for k in roundi(step / WALK_DT):
				_frame += 1
				Person.frame_no = _frame  # no engine frames in a headless run: count them, so no walker is skipped by the calm rate
				if MissionDirector._alive(walker):
					walker.frame(WALK_DT)
		if w.status == Objective.Status.PENDING:
			w.step(s.rules, step)
			w.check(s.rules)


## Steps until `w` has ended or `limit` seconds have passed (moving `walker`); the seconds taken.
static func _until(s: Dictionary, w: Wish, limit: float, walker: Person = null) -> float:
	var n := 0
	var step := WALK_STEP if walker != null else DT
	while w.status == Objective.Status.PENDING and float(n) * step < limit:
		_go(s, w, step, walker)
		n += 1
	return float(n) * step


## Everyone out of doors but `keep` is moved clear of `at`, so a death there has no witness.
static func _clear_round(s: Dictionary, at: Vector2, keep: Array) -> void:
	var crowd: Crowd = s.crowd
	var n := 0
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if is_instance_valid(p) and not keep.has(p) and p.ground_pos.distance_to(at) <= Crowd.DOOM_WITNESS + 4.0:
				n += 1
				p.ground_pos = at + Vector2(Crowd.DOOM_WITNESS + 8.0, 0.0).rotated(float(n))


static func _defs(t) -> void:
	var pool := MissionWishes.pool("warning")
	var ids := []
	for d in pool:
		ids.append(d.id)
	t.check(ids == ALL and not MissionWishes.pool("warning").is_empty(), "the Warning has its five in the GDD's order and they are switched on (%s)" % [ids])
	var cats := {}
	var kinds := {}
	for d in pool:
		cats[d.category] = true
		t.check(d.title != "" and d.how != "" and d.mission_id == "warning" and d.reward in [10, 15], "%s: title, how-line, mission and reward set" % d.id)
		kinds[d.id] = [d.keep, d.at_win]
	t.check(cats.size() == 5, "five different types")
	t.check(kinds["unheard_omen"] == [false, true] and kinds["sacred_mercy"] == [true, false] and kinds["peaceful_streets"] == [true, false]
		and kinds["fathers_return"] == [false, false] and kinds["eyes_of_the_crown"] == [false, false],
		"keep and at-win flags as the spec's classes say (%s)" % [kinds])
	t.check(MissionWishes.compatible(pool[1], pool[4]) == false, "the two keep wishes are never paired")
	for id in ["unheard_omen", "sacred_mercy", "eyes_of_the_crown", "peaceful_streets"]:
		t.check(MissionWishes.find(id).routes.is_empty(), "%s is drawable on every starter pair" % id)
	# A Father's Return: Veil's Blight, Passage's Skylift, Dominion's Discord
	var father := MissionWishes.find("fathers_return")
	var reach := {}
	for type: String in GodTree.RING:
		reach[type] = WishBook.routable(father, PackedStringArray(GodTree.keys_for(type, 1)))
	t.check(reach.veil and reach.passage and reach.dominion and reach.death and reach.decree and not reach.ruin,
		"A Father's Return reaches the starter pairs its routes name (%s)" % [reach])


static func _accessors(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	t.check(not d.star_ready(0) and d.watchman(0) == null and not d.at_post(0) and not d.star_stopped(0) and not d.star_running(0)
		and d.watchman(9) == null and not d.star_stopped(-1),
		"before the first step nothing is set up: no watchman, nobody at a post, none stopped")
	for i in 3:
		t.check(d.post_of(i).distance_to(d.star_falls[i][1]) < 3.0 and d.post_of(i) != Vector2.INF, "post_of(%d) is the star's post on walkable ground" % i)
	t.check(d.post_of(3) == Vector2.INF, "post_of of no star is INF")
	Starfall._run(s, 0.1)
	var all_at := true
	for i in 3:
		var p := d.watchman(i)
		all_at = all_at and d.star_ready(i) and p != null and d.at_post(i) and d.carrying(p) and not d.released(p) and p == d.stars[i].watchman
	t.check(all_at, "after the first step each watchman is appointed, at his post, carrying his warning, not released")
	var other := d.watchman(1)
	d.stars[0].set_off()
	Starfall._run(s, 0.1)
	var runner := d.watchman(0)
	t.check(not d.at_post(0) and d.star_running(0) and d.carrying(runner) and d.at_post(1) and not d.star_running(1),
		"star 0 set off: running, carried by his man; star 1 still holds his post")
	# stopped: a kill with no witness
	Starfall._clear_round(s, runner.ground_pos, [runner])
	(s.field as EnemyField).kill(runner, &"doom", runner.ground_pos)
	Starfall._run(s, DT * 3.0)
	t.check(d.star_stopped(0) and not d.star_running(0) and not d.carrying(runner) and d.released(other) == false and d.stopped() == 1,
		"killed unseen: star 0 stopped, nobody carries it; the other man is still held")
	var bystander: Person = null
	for p in (s.crowd as Crowd).citizens:
		if is_instance_valid(p) and p.is_alive() and not d.stars.any(func(w: WarningDirector) -> bool: return w.watchman == p):
			bystander = p
			break
	t.check(bystander != null and not d.carrying(bystander) and d.released(bystander) and not d.released(null) and not d.carrying(null),
		"a bystander carries nothing and counts released; null is neither")
	Starfall._done(s)


## C14: appointed() holds every person the director appointed, and is not empty after its setup.
static func _appointed(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var before := d.appointed()
	Starfall._run(s, 0.1)
	var now := d.appointed()
	var want := true
	for w in d.stars:
		want = want and now.has(w.watchman) and now.has(w.messenger)
	t.check(not now.is_empty() and want and now.size() >= 3, "appointed(): non-empty after the first step and holds each watchman (%d, before %d)" % [now.size(), before.size()])
	var keeper: Person = (s.crowd as Crowd).bell.keeper
	t.check(d._keeper_held == null or now.has(keeper), "and the bellkeeper the director holds at his start")
	# a relay's witness is a messenger: appointed too
	var witness: Person = null
	for p in (s.crowd as Crowd).citizens:
		if is_instance_valid(p) and not now.has(p) and p.profile != null and p.profile.role == CitizenProfile.Role.RESIDENT:
			witness = p
			break
	d.stars[1].messenger = witness
	t.check(d.appointed().has(witness), "a witness who carries a warning is appointed while he does")
	d.stars[1].messenger = d.stars[1].watchman
	# a wish's replacement wisher never takes one of them: the fallback excludes appointed()
	var taken := Wish.lay(s.crowd, now)
	var clash := false
	for p in taken:
		clash = clash or now.has(p)
	t.check(not clash, "Wish.lay() of the appointed people holds none of them")
	Starfall._done(s)


## bind() picks the same star for the same seed, never a stopped one, and none when all are stopped; the quiet streets' ring is at that star's post.
static func _bind_stable(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var picks := {}
	for n in [1, 2, 3, 4, 5, 6, 7, 8]:
		var a := _wish(s, "eyes_of_the_crown", n) as WatchmanWish
		var b := _wish(s, "eyes_of_the_crown", n) as WatchmanWish
		t.check(a != null and b != null and a.index == b.index and a.index >= 0 and a.index < 3, "seed %d: the same star twice (%d, %d)" % [n, a.index, b.index])
		picks[a.index] = true
		var q1 := _wish(s, "peaceful_streets", n) as KeepQuarterWish
		var q2 := _wish(s, "peaceful_streets", n) as KeepQuarterWish
		var posts: Array[Vector2] = [d.post_of(0), d.post_of(1), d.post_of(2)]
		t.check(q1 != null and q2 != null and q1.centre == q2.centre and posts.has(q1.centre), "seed %d: the same drawn post for the quiet streets (%s)" % [n, q1.centre])
		for w: Wish in [a, b, q1, q2]:
			w.release()
	t.check(picks.size() >= 2, "different seeds draw different stars (%s)" % [picks.keys()])
	# a star already stopped is not drawn
	d.stars[0].warning_dead = true
	d.stars[0].rules = d.stars[0].rules if d.stars[0].rules != null else s.rules
	var never := true
	for n in 30:
		var w := _wish(s, "fathers_return", n) as WatchmanWish
		never = never and w != null and w.index != 0
		w.release()
	t.check(never, "a star already stopped is never the father's")
	d.stars[1].warning_dead = true
	d.stars[1].rules = s.rules
	d.stars[2].warning_dead = true
	d.stars[2].rules = s.rules
	t.check(_wish(s, "eyes_of_the_crown", 3) == null, "with every warning stopped the town cannot give the wish: bind fails (the fallback is heard)")
	d.stars[0].rules = null
	d.stars[1].rules = null
	d.stars[2].rules = null
	Starfall._done(s)


## R5: every candidate is open at the draw and still open after a first step.
static func _nothing_free(t) -> void:
	for id in ALL:
		var s := Starfall._world()
		var w := _wish(s, id)
		t.check(w != null and w.check(s.rules) == Objective.Status.PENDING, "%s: heard and open at the draw" % id)
		_go(s, w, 0.3)
		t.check(w.status == Objective.Status.PENDING, "%s: open after the first step" % id)
		t.check(w.held() == (id in ["sacred_mercy", "peaceful_streets"]), "%s: held only if it is a keep wish whose thing is safe" % id)
		w.release()
		Starfall._done(s)


## A confused watchman at his post decides he dreamt it: his warning is stopped, and the runner walks him home.
static func _father_dreams_home(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var w := _wish(s, "fathers_return", 4, 0) as WatchmanWish
	_go(s, w, 0.2)
	var father := d.watchman(0)
	t.check(w.person == father and father != null and w.status == Objective.Status.PENDING and not d.released(father), "he is the star's watchman, held at his post: the runner does nothing")
	father.confuse(4.0)
	_go(s, w, 0.2)
	t.check(d.star_stopped(0) and d.stars[0].stopped_how == "dreamt" and d.released(father), "a Discord at his post: dreamt, his warning no longer his")
	var took := _until(s, w, 120.0, father)
	t.check(w.status == Objective.Status.DONE, "he walks home and it is granted at his door (%.1f s, %s)" % [took, father.ground_pos])
	t.check(father.ground_pos.distance_to(w._home) <= WatchmanWish.HOME_REACH and MissionDirector._alive(father), "within HOME_REACH of his door, alive")
	w.release()
	Starfall._done(s)


## He becomes a relay carrier: the runner lets go until that warning is dead again.
static func _father_relay_pause(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var w := _wish(s, "fathers_return", 4, 0) as WatchmanWish
	_go(s, w, 0.2)
	var father := d.watchman(0)
	father.confuse(2.0)
	_go(s, w, 0.2)
	var far := (s.crowd as Crowd)._grid.nearest_walkable(Vector2(12.0, 4.0))
	father.ground_pos = far  # well away from his door
	_go(s, w, 3.0, father)  # his confusion is over: the runner sends him
	t.check(d.released(father) and w._walking and father.goal().distance_to(w._home) <= WatchmanWish.AIM_SLACK, "released, he is sent home (goal at his door)")
	# star 1's warning passes to him
	var stray := (s.crowd as Crowd)._grid.nearest_walkable(Vector2(2.0, 6.0))
	d.stars[1].messenger = father
	d.stars[1].phase = WarningDirector.Phase.RUN
	father.go_duty(stray)
	_go(s, w, 1.5, father)
	t.check(d.carrying(father) and not d.released(father) and not w._walking and father.goal().distance_to(w._home) > WatchmanWish.AIM_SLACK,
		"carrying a relay: the runner lets go (his own goal stands, not his door)")
	t.check(w.status == Objective.Status.PENDING, "and nothing is granted while he carries it")
	d.stars[1].warning_dead = true
	d.stars[1].phase = WarningDirector.Phase.OVER
	d.stars[1].messenger = d.stars[1].watchman
	_go(s, w, 1.2, father)
	t.check(d.released(father) and father.goal().distance_to(w._home) <= WatchmanWish.AIM_SLACK, "once that warning is dead he is sent home again")
	w.release()
	Starfall._done(s)


## Set down outside the walls (a lift): the warning is stopped for good (W1) and he walks home through a gate.
static func _father_lifted(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var w := _wish(s, "fathers_return", 4, 0) as WatchmanWish
	_go(s, w, 0.2)
	var father := d.watchman(0)
	t.check(father.fold(Vector2(-5.75, 18.0)) and Walls.outside(father.ground_pos), "the watchman at his post is set down outside the walls")
	_go(s, w, 0.3)
	t.check(d.star_stopped(0) and d.stars[0].stopped_how == "out" and d.released(father), "W1 stops his warning at once; he is released")
	var took := _until(s, w, 150.0, father)
	t.check(w.status == Objective.Status.DONE and d.star_stopped(0) and not d.star_running(0), "he walks home through a gate, granted, his warning still dead (%.1f s)" % took)
	w.release()
	Starfall._done(s)


## He dies first: failed. A freed body counts as dead.
static func _father_dies(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var w := _wish(s, "fathers_return", 4, 1) as WatchmanWish
	_go(s, w, 0.2)
	var father := d.watchman(1)
	_clear_round(s, father.ground_pos, [father])
	(s.field as EnemyField).kill(father, &"doom", father.ground_pos)
	_go(s, w, 0.4)
	t.check(w.status == Objective.Status.FAILED, "he dies at his post: failed")
	w.release()
	var f := _wish(s, "fathers_return", 4, 2) as WatchmanWish
	_go(s, f, 0.2)
	var man := d.watchman(2)
	(s.crowd as Crowd).citizens.erase(man)
	man.free()
	_go(s, f, 0.2)
	t.check(f.status == Objective.Status.FAILED, "his body freed (gone from the town): failed")
	f.release()
	Starfall._done(s)


## Failed the frame he sets off, with his warning (or a witness's, after he fell at his post).
static func _eye_sets_off(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var w := _wish(s, "eyes_of_the_crown", 4, 0) as WatchmanWish
	_go(s, w, 2.0)
	t.check(w.status == Objective.Status.PENDING and d.at_post(0), "open while he holds his post")
	d.stars[0].set_off()
	_go(s, w, DT)
	t.check(w.status == Objective.Status.FAILED, "failed the frame he sets off")
	t.check(d.star_running(0), "and his warning runs")
	w.release()
	# he falls at his post with a witness: the warning passes on, it is not stopped, and the wish fails
	var s2 := Starfall._world()
	var d2: StarfallDirector = s2.d
	var w2 := _wish(s2, "eyes_of_the_crown", 4, 1) as WatchmanWish
	_go(s2, w2, 0.5)
	var man := d2.watchman(1)
	var witness: Person = null
	for p in (s2.crowd as Crowd).citizens:
		if is_instance_valid(p) and p != man and p.profile != null and p.profile.role == CitizenProfile.Role.RESIDENT and p != (s2.crowd as Crowd).bell.keeper:
			witness = p
			break
	witness.ground_pos = man.ground_pos + Vector2(1.0, 0.3)
	(s2.field as EnemyField).kill(man, &"smite", man.ground_pos)
	_go(s2, w2, 0.6)
	t.check(not d2.star_stopped(1) and d2.star_running(1) and w2.status == Objective.Status.FAILED, "killed at his post before a witness: the warning passes on, the wish fails")
	w2.release()
	Starfall._done(s)
	Starfall._done(s2)


static func _eye_stopped(t) -> void:
	# dreamt at his post
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var w := _wish(s, "eyes_of_the_crown", 4, 1) as WatchmanWish
	_go(s, w, 1.0)
	d.watchman(1).confuse(3.0)
	_go(s, w, 0.3)
	t.check(w.status == Objective.Status.DONE and d.star_stopped(1), "dreamt at his post: granted")
	w.release()
	# killed unseen at his post
	var s2 := Starfall._world()
	var d2: StarfallDirector = s2.d
	var w2 := _wish(s2, "eyes_of_the_crown", 4, 2) as WatchmanWish
	_go(s2, w2, 1.0)
	var man := d2.watchman(2)
	_clear_round(s2, man.ground_pos, [man])
	(s2.field as EnemyField).kill(man, &"doom", man.ground_pos)
	_go(s2, w2, 0.5)
	t.check(w2.status == Objective.Status.DONE and d2.star_stopped(2), "killed unseen at his post: granted")
	w2.release()
	# lifted out at his post
	var s3 := Starfall._world()
	var d3: StarfallDirector = s3.d
	var w3 := _wish(s3, "eyes_of_the_crown", 4, 0) as WatchmanWish
	_go(s3, w3, 1.0)
	d3.watchman(0).fold(Vector2(-5.75, 18.0))
	_go(s3, w3, 0.3)
	t.check(w3.status == Objective.Status.DONE and d3.star_stopped(0), "set down outside the walls at his post: granted")
	w3.release()
	# another star stopped does not grant it
	var s4 := Starfall._world()
	var d4: StarfallDirector = s4.d
	var w4 := _wish(s4, "eyes_of_the_crown", 4, 0) as WatchmanWish
	_go(s4, w4, 1.0)
	d4.watchman(1).confuse(3.0)
	_go(s4, w4, 0.3)
	t.check(d4.star_stopped(1) and w4.status == Objective.Status.PENDING, "another watchman stopped: his is not")
	w4.release()
	Starfall._done(s)
	Starfall._done(s2)
	Starfall._done(s3)
	Starfall._done(s4)


static func _omen_toll(t) -> void:
	var s := Starfall._world()
	var rules: Rules = s.rules
	rules.lantern = LanternWatch.new().setup(rules, s.crowd, s.town, null, TierBook.board("warning").lantern)
	var w := _wish(s, "unheard_omen")
	_go(s, w, 0.5)
	t.check(w.status == Objective.Status.PENDING and not w.held(), "open: the omen is not yet judged")
	rules.lantern.tolled = true
	_go(s, w, 0.2)
	t.check(w.status == Objective.Status.FAILED, "the bell tolls: failed")
	w.release()
	var s2 := Starfall._world()
	var r2: Rules = s2.rules
	r2.lantern = LanternWatch.new().setup(r2, s2.crowd, s2.town, null, TierBook.board("warning").lantern)
	var w2 := _wish(s2, "unheard_omen")
	_go(s2, w2, 0.5)
	r2.main_won.emit()
	t.check(w2.check(r2) == Objective.Status.DONE, "the win with no toll: granted")
	w2.release()
	Starfall._done(s)
	Starfall._done(s2)


static func _temple_struck(t) -> void:
	for how in ["blow", "fire", "blight", "safe"]:
		var s := Starfall._world()
		var w := _wish(s, "sacred_mercy") as KeepPlaceWish
		t.check(w.target != null and w.target.role == &"temple" and w.held(), "%s: bound to the Temple, held" % how)
		_go(s, w, 0.3)
		match how:
			"blow":
				w.target.hp -= 1.0
			"fire":
				(s.crowd as Crowd).fires.ignite(w.target, 0.5)
			"blight":
				(s.env as EnvironmentField).structure_blighted.emit(w.target)
		_go(s, w, 0.3)
		t.check((w.status == Objective.Status.FAILED) == (how != "safe") and w.held() == (how == "safe"), "%s: %s" % [how, "failed" if how != "safe" else "held"])
		w.release()
		Starfall._done(s)
	# a blow on a house beside it is no harm to the Temple
	var s2 := Starfall._world()
	var w2 := _wish(s2, "sacred_mercy") as KeepPlaceWish
	for st: Structure in s2.town._built:
		if st != w2.target and RuinWish.fits(st, "house"):
			st.hp -= 1.0
			break
	_go(s2, w2, 0.3)
	t.check(w2.status == Objective.Status.PENDING and w2.held(), "a house damaged, the Temple whole: still held")
	w2.release()
	Starfall._done(s2)


static func _quiet_streets(t) -> void:
	for who in ["lay", "far", "watchman", "keeper", "soldier", "house", "safe"]:
		var s := Starfall._world()
		var d: StarfallDirector = s.d
		var crowd: Crowd = s.crowd
		var w := _wish(s, "peaceful_streets") as KeepQuarterWish
		_go(s, w, 0.3)
		t.check(w.centre != Vector2.INF and w.held(), "%s: the ring is round a drawn post and held" % who)
		var c := w.centre
		var victim: Person = null
		match who:
			"lay", "far":
				for p in Wish.lay(crowd, [w.wisher]):
					if not d.appointed().has(p):
						victim = p
						break
				victim.ground_pos = c + Vector2(1.0 if who == "lay" else KeepQuarterWish.QUARTER_R + 3.0, 0.0)
			"watchman":
				for k in 3:
					if d.post_of(k).distance_to(c) < 0.01:
						victim = d.watchman(k)
			"keeper":
				victim = crowd.bell.keeper
				victim.ground_pos = c
			"soldier":
				victim = crowd.soldiers[0]
				victim.ground_pos = c
			"house":
				for st: Structure in s.town._built:
					if RuinWish.fits(st, "house") and st.center().distance_to(c) <= KeepQuarterWish.QUARTER_R:
						st.hp -= 2.0
						break
		if victim != null:
			(s.field as EnemyField).kill(victim, &"smite", victim.ground_pos)
		_go(s, w, 0.6)
		var harmed: bool = who in ["lay", "house"]
		if who == "house":
			var any := false
			for st: Structure in s.town._built:
				any = any or (st.center().distance_to(c) <= KeepQuarterWish.QUARTER_R and st.hp < st.max_hp)
			harmed = any  # a post with no house in its ring is no harm
		t.check((w.status == Objective.Status.FAILED) == harmed and w.held() == not harmed,
			"%s: %s" % [who, "failed" if harmed else "held (his death is not a lay townsman's; a far one is outside the ring)"])
		w.release()
		Starfall._done(s)


static func _tags(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var seen := {}
	for id in ["fathers_return", "eyes_of_the_crown", "sacred_mercy", "peaceful_streets"]:
		var w := _wish(s, id, 4, 0)
		_go(s, w, 0.3)
		var labels := []
		var edge_ok := true
		for m in w.tags():
			labels.append(m.label)
			edge_ok = edge_ok and (m.label != "FATHER" and m.label != "CROWN'S EYE" or m.edge)
		seen[id] = labels
		t.check(labels.has(String(w.def.params.get("label", "?"))) and labels.has(Wish.WISHER_LABEL) and edge_ok, "%s: tagged %s, the man edge-arrowed" % [id, labels])
		w.release()
	t.check(not seen["fathers_return"].has("HOME"), "no HOME door shown while the warning is in his hands")
	var f := _wish(s, "fathers_return", 4, 0)
	_go(s, f, 0.2)
	d.watchman(0).confuse(3.0)
	_go(s, f, 0.3)
	var labels := []
	for m in f.tags():
		labels.append(m.label)
	t.check(labels.has("HOME") and labels.has("FATHER"), "released, his door is shown: %s" % [labels])
	f.release()
	Starfall._done(s)


## A night hears two of the five that never share a type or are both keep, whatever the starter pair; and each starter pair has at least two to hear.
static func _picks(t) -> void:
	var bad := 0
	var short := 0
	for type: String in GodTree.RING:
		var powers := PackedStringArray(GodTree.keys_for(type, 1))
		for n in 100:
			var p := Wishes.pick_family("warning", n * 6007 + 3, powers)
			if p.size() < 2:
				short += 1
			elif p[0].category == p[1].category or (p[0].keep and p[1].keep):
				bad += 1
	t.check(bad == 0 and short == 0, "every starter pair hears two compatible wishes over 100 seeds each (bad %d, short %d)" % [bad, short])


## C15: each wish says one plain reason when it fails or is left open.
static func _why_not(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var rules: Rules = s.rules
	rules.lantern = LanternWatch.new().setup(rules, s.crowd, s.town, null, TierBook.board("warning").lantern)
	var omen := _wish(s, "unheard_omen")
	rules.lantern.tolled = true
	_go(s, omen, 0.2)
	t.check(omen.status == Objective.Status.FAILED and omen.why_not() == "The bell tolled before the warnings were stopped", "unheard omen: %s" % omen.why_not())
	var temple := _wish(s, "sacred_mercy") as KeepPlaceWish
	t.check(temple.why_not() == "", "temple open and whole: no reason line while it is held (%s)" % temple.why_not())
	temple.target.hp -= 1.0
	_go(s, temple, 0.2)
	t.check(temple.status == Objective.Status.FAILED and temple.why_not() == "The temple was harmed", "temple harmed: %s" % temple.why_not())
	var streets := _wish(s, "peaceful_streets") as KeepQuarterWish
	t.check(streets.why_not().contains("not kept in peace"), "streets open: %s" % streets.why_not())
	streets._harmed = true
	_go(s, streets, 0.2)
	t.check(streets.status == Objective.Status.FAILED and streets.why_not().contains("harmed"), "streets harmed: %s" % streets.why_not())
	var father := _wish(s, "fathers_return", 4, 0) as WatchmanWish
	_go(s, father, 0.2)
	t.check(father.why_not() == "Your father did not get home", "father open: %s" % father.why_not())
	var man := d.watchman(0)
	_clear_round(s, man.ground_pos, [man])
	(s.field as EnemyField).kill(man, &"doom", man.ground_pos)
	_go(s, father, 0.4)
	t.check(father.status == Objective.Status.FAILED and father.why_not() == "Your father died before he got home", "father dead: %s" % father.why_not())
	var eye := _wish(s, "eyes_of_the_crown", 4, 1) as WatchmanWish
	_go(s, eye, 0.2)
	t.check(eye.why_not() == "His warning was not stopped at his post", "eye open: %s" % eye.why_not())
	d.stars[1].set_off()
	_go(s, eye, 0.2)
	t.check(eye.status == Objective.Status.FAILED and eye.why_not() == "The Crown's eye set off with his warning", "eye ran: %s" % eye.why_not())
	for w: Wish in [omen, temple, streets, father, eye]:
		w.release()
	Starfall._done(s)

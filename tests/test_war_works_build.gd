extends RefCounted
## Crusade War 4 (D3): our troops build the captains' works in view in the first 20 s, a half-built work is weaker, and the wall's fire arrows light the oil. Headless, on a real War Field
## (the Crusade director's own test world): the builders leave their posts at 0 s and carry props, the stakes rise in stages, every position's works stand by BUILD_WINDOW at the dev muster
## (the times are printed), a rig freezes a barricade half-built and it breaks in fewer blows, the oil is lit only once 3 of Halcyon stand on it and by an arrow in FIRE_FLIGHT + one look, a
## god's fire still lights it, the arrow's cast serial is a fresh positive one, the Faith is what it was, the bench lays four whole works at 0 s, and the builders end at their posts.

const Dir := preload("res://tests/test_crusade_director.gd")
const HM := preload("res://tests/test_war_hazard_march.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const DT := 0.1


static func run(t) -> void:
	_constants(t)
	_no_fire_on_ours(t)
	_ours_near_ranks(t)
	_builders_leave(t)
	_tag(t)
	_stakes_stages(t)
	_dev_times(t)
	_half_barricade(t)
	_oil_arrows(t)
	_gods_fire_still_lights(t)
	_faith_equal(t)
	_walls(t)
	_volley(t)
	_fates(t)
	_stun(t)
	_late_arrow(t)
	_bench(t)
	_posts(t)
	await t.process_frame  # (the hazards' registry reads the tree's group)
	_pit_under_the_works(t)
	_pit_while_they_build(t)
	_banners_over_a_hole(t)
	await _last_flag_leaves_the_picture(t)


static func _muster(commander := WarCommander.MARSHAL, tools := [], believers := 230) -> CrusadeMuster:
	var m := CrusadeMuster.make("aldermere", believers, 2)
	m.commander = commander
	m.tools = PackedStringArray(tools)
	return m


static func _natural(commander := WarCommander.MARSHAL, tools := [], believers := 230) -> Dictionary:
	return Dir._world(1, [], _muster(commander, tools, believers), Town.Look.NIGHT, "", true)


## A rig: the works of `kinds`, laid at 0 and given to a site of `n` builders (the director's own natural site is called off).
static func _rig(kinds: Array, n: int, believers := 230) -> Dictionary:
	var s := _natural(WarCommander.MARSHAL, [], believers)
	var d: CrusadeDirector = s.d
	d._site_end()
	var counts := {}
	for k: Variant in kinds:
		counts[String(k)] = int(counts.get(String(k), 0)) + 1
	d._deploy = WarDeploy.valid({"works": counts})
	d.stand()
	d._lay_works(0.0)
	d._site = WarWorksSite.new().setup(d, {"works": kinds, "builders": n})
	s["site"] = d._site
	return s


## BL-7: no fire arrow is loosed while one of ours stands within the pot's burn radius plus 0.5.
static func _no_fire_on_ours(t) -> void:
	var s := _rig(["oil"], 0)
	var d: CrusadeDirector = s.d
	d._lay_works()  # (the rig lays them at 0: stood whole, the pot can be shot at)
	var spot: Vector2 = d.works.unlit_spots()[0]
	for k in WarWorksSite.OIL_CROWD:
		_stand_halcyon(d, spot + Vector2(0.3 * float(k), 0.0), k)
	var mine: Person = d.prophet
	var post := mine.ground_pos
	mine.ground_pos = spot + Vector2(0.0, 2.9)
	mine._sync_position()
	mine.stun(60.0)
	var site: WarWorksSite = s.site
	var loosed := site.arrows_loosed
	site._look()
	t.check(d.ours_near(spot, 3.0) and site.arrows_loosed == loosed, "three of Halcyon's on the pot and one of ours 2.9 from it: no arrow flies")
	mine.ground_pos = post
	mine._sync_position()
	site._look()
	t.check(not d.ours_near(spot, 3.0) and site.arrows_loosed == loosed + 1, "he steps away and the arrow flies (%d)" % site.arrows_loosed)
	Dir._done(s)


static func _constants(t) -> void:
	t.check(WarWorksSite.BUILD_WINDOW == 20.0 and WarWorksSite.BUILD_SECONDS == {"stakes": 12.0, "oil": 6.0, "barricade": 16.0} and WarWorksSite.ARRIVE_STOP == 4.0
		and WarWorksSite.OIL_CROWD == 3 and WarWorksSite.FIRE_FLIGHT == 1.6, "the Numbers table's constants")
	t.check(WarWorksSite.builders_for(39) == 2 and WarWorksSite.builders_for(119) == 5 and WarWorksSite.builders_for(250) == 8 and WarWorksSite.builders_for(1000) == 8, "builders: h / 20, 2 to 8")
	t.check(WarWorks.strikes_at(0.33) == 0 and WarWorks.strikes_at(0.34) == 1 and WarWorks.strikes_at(0.5) == 2 and WarWorks.strikes_at(1.0) == 3, "a barricade: none under 0.34, then 1 to 3 strikes")
	t.check(WarWorks.uses_at(0.0) == 0 and WarWorks.uses_at(0.01) == 1 and WarWorks.uses_at(0.5) == 3 and WarWorks.uses_at(1.0) == 6, "stakes: uses by progress, rounded up")


## ours_near counts a rank with no figure of ours near it (a Great Host's rear rows are ranks, not figures).
static func _ours_near_ranks(t) -> void:
	var s := Dir._world(1, [], CrusadeMuster.make("capital", 1000, 10), Town.Look.NIGHT, "", true)
	var d: CrusadeDirector = s.d
	var with: Array = d.ours.filter(func(q: WarSquad) -> bool: return q.ranks != null and q.ranks.count_alive() > 0)
	t.check(not with.is_empty(), "a Great Host of ours has ranks")
	if not with.is_empty():
		var sq: WarSquad = with[0]
		sq.ranks_bounds()
		var at: Vector2 = sq.ranks.pos[sq.ranks.nearest(sq.ranks.pos[0], 0.1)]
		d.ours.assign([sq])
		for p in sq.members():
			p.inside = true  # (no figure counts: only the ranks can)
		t.check(d.ours_near(at, 0.1) and not d.ours_near(at + Vector2(400.0, 0.0), 0.1), "a rank at the spot counts, none far off")
		for p in sq.members():
			p.inside = false
	Dir._done(s)


## The builders leave their posts at 0 s and carry props: within the first seconds each is away from his post and has a prop in his hands; they come from the line.
static func _builders_leave(t) -> void:
	var s := _natural(WarCommander.ZEALOT, [])
	var d: CrusadeDirector = s.d
	var site: WarWorksSite = d.works_site()
	var b := site.builders()
	t.check(site != null and b.size() == WarWorksSite.builders_for(d.muster.host) and not b.is_empty(), "at 0 s %d builders have left their line (host %d)" % [b.size(), d.muster.host])
	var line_ok := true
	for p in b:
		line_ok = line_ok and p.side == WarSquad.SIDE_OURS and d._builders_sq.members().has(p)
	t.check(line_ok, "they are figures of ours, in the builders' squad")
	var posts := {}
	for p in b:
		posts[p] = site.post_of(p)
	var carried := {}
	var left := {}
	Dir._run(s, 14.0, func() -> void:
		for p in b:
			if is_instance_valid(p):
				if site.carrying(p) != "":
					carried[p] = site.carrying(p)
				if p.ground_pos.distance_to(posts[p]) > 1.5:
					left[p] = true)
	t.check(carried.size() == b.size() and left.size() == b.size(), "each carried a prop (%s) and walked off his post" % [carried.values()])
	Dir._done(s)


## The tag WORKS 0:20 shows over the site from 0 s, counts down, and goes once the building is over.
static func _tag(t) -> void:
	var s := _natural(WarCommander.ZEALOT, [])
	var d: CrusadeDirector = s.d
	d._refresh_views()
	var words := []
	for tag in d.tags():
		if String(tag.label).begins_with("WORKS"):
			words.append(String(tag.label))
	t.check(words == ["WORKS 0:20"], "WORKS 0:20 shows at 0 s (%s)" % [words])
	Dir._run(s, 7.0)
	d._refresh_views()
	var later := []
	for tag in d.tags():
		if String(tag.label).begins_with("WORKS"):
			later.append(String(tag.label))
	t.check(later.size() == 1 and later[0] != "WORKS 0:20" and later[0].begins_with("WORKS 0:1"), "it counts down (%s)" % [later])
	Dir._run(s, 20.0)
	d._refresh_views()
	var gone := true
	for tag in d.tags():
		gone = gone and not String(tag.label).begins_with("WORKS")
	t.check(gone and d.works_site().over(), "and is gone once the building is over")
	Dir._done(s)


## The stakes rise in stages: their strength and the share built take at least four different values on the way to whole.
static func _stakes_stages(t) -> void:
	var s := _rig(["stakes"], 3)
	var d: CrusadeDirector = s.d
	var seen := {}
	var last := [-1.0]
	var rising := [true]
	Dir._run(s, 18.0, func() -> void:
		var b := d.works.built("stakes")
		rising[0] = rising[0] and b >= last[0]
		last[0] = b
		seen[int(d.works.standing().stakes)] = true)
	t.check(rising[0] and seen.size() >= 4 and d.works.built("stakes") >= 1.0 and d.works.standing().stakes == 6, "the stakes rose in stages %s to whole (%s)" % [seen.keys(), d.works.standing()])
	Dir._done(s)


## `Dir._run` at a step of `dt`.
static func _run_dt(s: Dictionary, seconds: float, dt: float, each := Callable()) -> void:
	var rules: Rules = s.rules
	var d: CrusadeDirector = s.d
	var crowd: Crowd = s.crowd
	for i in roundi(seconds / dt):
		if rules.finished or d.phase != CrusadeDirector.Phase.BATTLE:
			return
		Person.frame_no += 1
		for p: Person in crowd.soldiers.duplicate():
			if is_instance_valid(p):
				p.frame(dt)
		if is_instance_valid(d.ram):
			d.ram.tick(dt)
		rules.advance(dt)
		if each.is_valid():
			each.call()


## The dev muster's works for a frame step of `dt`: {"progress": [..], "over_at": s, "whole": bool}.
static func _dev_run(dt: float) -> Dictionary:
	var s := _natural()
	var d: CrusadeDirector = s.d
	var site: WarWorksSite = d.works_site()
	var clock := [0.0]
	var done_at := [-1.0]
	_run_dt(s, 26.0, dt, func() -> void:
		clock[0] += dt
		if done_at[0] < 0.0 and site.over():
			done_at[0] = clock[0])
	var whole := true
	for i in site.count():
		whole = whole and site.progress(i) >= 1.0
	var out := {"progress": _progresses(site), "over_at": done_at[0], "whole": whole, "n": site.count(), "builders": WarWorksSite.builders_for(d.muster.host), "pulls": site.pulls, "pulled": snappedf(site.pulled, 0.01)}
	Dir._done(s)
	return out


## The works stand the same whatever the frame step. The dev muster's gate (the farthest from the store) at a step of 0.016, 0.05 and 0.1 s: every work whole by the window, the times the building
## was over within 0.6 s of each other, and (the whole-work case proves nothing about progress: it is 1 by construction) a half-built case, one builder on the gate's barricade for 22 s, with the same
## progress within 0.05. (Person's own walk is slower at a long step; the site holds its builders to a floor, WALK_FLOOR.)
static func _dev_times(t) -> void:
	var runs := {}
	var times := []
	for dt: float in [0.016, 0.05, 0.1]:
		runs[dt] = _dev_run(dt)
		times.append(float(runs[dt].over_at))
	var all_whole := true
	for dt: Variant in runs:
		all_whole = all_whole and bool(runs[dt].whole) and float(runs[dt].over_at) >= 0.0 and float(runs[dt].over_at) <= WarWorksSite.BUILD_WINDOW + 0.2
	var spread: float = times.max() - times.min()
	# What sets the spread (0.50 s against the 0.6 allowed, every run alike: the run is deterministic, so it is no chance; 0.6 because the walks from our line at x 28 end
	# one step over the old 0.5): at 60 fps the floor does not act and a loaded builder makes
	# 2.27 route units a second; at a longer step he is held to the floor, 2.2, so each walk of the gate's ~23 units takes about 0.3 s longer, and each moment that ends a walk or a work comes
	# up to one step late. A longer step therefore builds later, never sooner: the order is checked too.
	t.check(times[0] <= times[1] + 0.001 and times[1] <= times[2] + 0.001, "gate: a longer step builds later, never sooner (%s)" % [times])
	# at 60 fps the floor does not normally act: the dev gate's builders walk about 2 x 23 units to the works and home again, and the floor gives under a tenth of that
	t.check(float(runs[0.016].pulled) <= 4.6, "at 60 fps the floor hardly acts: %d pulls, %.2f route units in the dev gate (a builder walks about 23 units each way)" % [int(runs[0.016].pulls), float(runs[0.016].pulled)])
	t.check(all_whole and times.min() >= 0.0 and spread <= 0.6, "gate: every work whole by the window at steps 0.016/0.05/0.1 and over within 0.6 s of each other (read to the step) (spread %.2f): %s" % [spread, runs])
	var half := []
	for dt: float in [0.016, 0.05, 0.1]:
		var s2 := _rig(["barricade"], 1)
		_run_dt(s2, 22.0, dt)
		half.append(snappedf((s2.site as WarWorksSite).progress(0), 0.001))
		Dir._done(s2)
	var hspread: float = half.max() - half.min()
	t.check(half.min() > 0.2 and half.max() < 0.95 and hspread <= 0.05, "a half-built barricade (one builder, 22 s) has the same progress at the three steps (%s, spread %.3f)" % [half, hspread])
	var out := {"gate": runs, "half": half}
	print("D3 build times: ", out)


static func _progresses(site: WarWorksSite) -> Array[float]:
	var out: Array[float] = []
	for i in site.count():
		out.append(snappedf(site.progress(i), 0.01))
	return out


## A Halcyon figure standing on `at` (a rig's early wave): one of the host's own, set down there.
static func _stand_halcyon(d: CrusadeDirector, at: Vector2, k := 0) -> Person:
	var seen := 0
	for sq in d.halcyon:
		for p in sq.members():
			if is_instance_valid(p) and p.is_alive() and not p.parked:  # (A6: not a man of the front at rest: he is not on the field)
				if seen == k:
					p.ground_pos = at
					p._sync_position()
					p.stun(60.0)
					return p
				seen += 1
	return null


## A site freezes a barricade half-built when Halcyon is at it, and the half-built one breaks in fewer strikes than a whole one (the Zealot's half barricade cannot come from the table at this host size, preflight F10).
static func _half_barricade(t) -> void:
	var s := _rig(["barricade"], 4)
	var d: CrusadeDirector = s.d
	var site: WarWorksSite = s.site
	var spot: Vector2 = (d.works.spots().barricade[0] + d.works.spots().barricade[1]) * 0.5
	var placed := [false]
	Dir._run(s, 16.0, func() -> void:
		if not placed[0] and site.progress(0) >= 0.4:
			placed[0] = true
			_stand_halcyon(d, spot))
	var p := site.progress(0)
	t.check(placed[0] and p >= 0.4 and p < 0.99 and site.frozen(0), "frozen half-built when Halcyon reached it (%.2f)" % p)
	var strikes: int = d.works.standing().barricade
	t.check(strikes == WarWorks.strikes_at(p) and strikes >= 1 and strikes < WarWorks.BARRICADE_STRIKES, "its strength is its progress's: %d of %d strikes" % [strikes, WarWorks.BARRICADE_STRIKES])
	var blows := 0
	while not d.works.strike_barricade() and blows < 10:
		blows += 1
	blows += 1
	t.check(blows == strikes and blows < WarWorks.BARRICADE_STRIKES, "the half-built barricade breaks in %d blows, a whole one in %d" % [blows, WarWorks.BARRICADE_STRIKES])
	var banner := false
	for b: String in s.banners:
		banner = banner or b == "THE WORKS STAND HALF-BUILT"
	t.check(banner, "the half-built works are told by a banner")
	Dir._done(s)
	# under a third of it: only the frame, nothing holds
	var s2 := _rig(["barricade"], 2)
	var d2: CrusadeDirector = s2.d
	d2.works.lay("barricade", 0, 0.2)
	t.check(d2.works.standing().barricade == 0 and not d2.works.holds(5.0, d2.field.road()), "a barricade under a third built stops nothing")
	Dir._done(s2)
	# stakes: half-built have half the uses
	var s3 := _rig(["stakes"], 2)
	var d3: CrusadeDirector = s3.d
	d3.works.lay("stakes", 0, 0.5)
	t.check(d3.works.standing().stakes == 3, "half-built stakes have half the uses (%s)" % [d3.works.standing()])
	Dir._done(s3)


## Z3 item 5: a pit under the works takes them (no pot to light, no stakes over the hole), and when the pit closes what fell stays gone. A crack does the same.
static func _pit_under_the_works(t) -> void:
	for crack: bool in [false, true]:
		var s := _rig(["stakes", "oil", "oil"], 0)
		var d: CrusadeDirector = s.d
		s["bf"] = FxStage.make(41)
		d._lay_works(1.0)
		var sp := d.works.spots()
		Dir._run(s, 0.5)
		t.check(d.works.standing().oil == 2 and d.works.standing().stakes == 6, "(whole works at the ford)")
		var pot: Vector2 = sp.oil[0]
		var hole: Node = HM._crack(s, pot + Vector2(0.0, -2.0), pot + Vector2(0.0, 2.0), 0.6) if crack else HM._pit(s, pot, 1.0)
		Dir._run(s, 0.3)
		t.check(d.over_hole(pot) and not d.works.unlit_spots().has(pot) and d.works.standing().oil == 1, "the pot over the %s is gone (%s)" % ["crack" if crack else "pit", d.works.standing()])
		var mid: Vector2 = (sp.stakes[0] + sp.stakes[1]) * 0.5
		var pit2 := HM._pit(s, mid, (sp.stakes[0] as Vector2).distance_to(sp.stakes[1]) * 0.5 + 0.6)
		Dir._run(s, 0.3)
		t.check(d.works.standing().stakes == 0 and d.works.stakes_drawn() == 0, "stakes over a pit are gone")
		hole.free()
		pit2.free()
		Dir._run(s, 0.5)
		t.check(d.hazards.count() == 0 and not d.over_hole(pot) and not d.works.unlit_spots().has(pot) and d.works.standing().stakes == 0, "the ground closes: what fell stays gone (%s)" % [d.works.standing()])
		HM._drop(s, [])


## Works still going up over a hole are given up: their chalk goes, the builders help the others or go home, nobody is told of half-built works for a work that fell.
static func _pit_while_they_build(t) -> void:
	var s := _rig(["barricade"], 4)
	var d: CrusadeDirector = s.d
	var site: WarWorksSite = s.site
	s["bf"] = FxStage.make(41)
	var sp := d.works.spots()
	var mid: Vector2 = (sp.barricade[0] + sp.barricade[1]) * 0.5
	var got := {"pit": null, "p": 0.0}
	Dir._run(s, 18.0, func() -> void:
		if got.pit == null and site.progress(0) >= 0.4:
			got.p = site.progress(0)
			got.pit = HM._pit(s, mid, 1.2))
	t.check(got.pit != null and site.over() and site.progress(0) < 0.6 and d.works.standing().barricade == 0 and d.works.has_fallen("barricade", 0), "a barricade half up when its ground falls is given up (%.2f, then %.2f)" % [float(got.p), site.progress(0)])
	t.check(not (s.banners as Array).has("THE WORKS STAND HALF-BUILT"), "and nobody says it stands half-built (%s)" % str(s.banners))
	Dir._run(s, 12.0)  # (the walk home from the barricade to the line before the gate)
	t.check(site.done(), "the builders are back")
	HM._drop(s, [got.pit])


## A dropped standard (the scars' decal and the rout's gold banner) goes down with its ground, and none is laid over an open hole.
static func _banners_over_a_hole(t) -> void:
	var s := _natural()
	var d: CrusadeDirector = s.d
	s["bf"] = FxStage.make(41)
	Dir._run(s, 0.5)
	var at := Vector2(-6.0, 0.0)
	var off := at + Vector2(6.0, 0.0)
	var scars := WarScars.new().setup(d.field, d, d.crowd)
	var moments := WarMoments.new().setup(d, null)
	for g: Vector2 in [at, off]:
		scars._drop_banner(g, false)
		moments.flags.drop(g, Color.GOLD)
	scars.lay_body(at, "crusader_footman", 0)
	scars._process(0.6)
	moments.flags.step(0.1)
	t.check(int(scars.counts().banners) == 2 and moments.flags.count() == 2, "(two standards of each kind lie on firm ground)")
	var pit := HM._pit(s, at, 2.0)
	Dir._run(s, 0.3)
	scars._process(0.6)
	moments.flags.step(0.1)
	t.check(int(scars.counts().banners) == 1 and moments.flags.count() == 1 and int(scars.counts().bodies) == 0, "the pit takes those over it, and the body that lay there (%s, %d flags)" % [str(scars.counts()), moments.flags.count()])
	scars._drop_banner(at + Vector2(1.0, 0.0), true)
	moments.flags.drop(at + Vector2(1.0, 0.0), Color.GOLD)
	t.check(int(scars.counts().banners) == 1 and moments.flags.count() == 1, "one dropped over the open hole falls into it")
	pit.free()
	Dir._run(s, 0.3)
	scars._process(0.6)
	moments.flags.step(0.1)
	t.check(int(scars.counts().banners) == 1 and moments.flags.count() == 1, "the pit closes: they do not come back")
	scars.free()
	moments.free()
	HM._drop(s, [])


## The drawing is made anew when the last banner goes: until Z3 its last picture stayed for the rest of the battle.
static func _last_flag_leaves_the_picture(t) -> void:
	var flags := WarFlags.new()
	t.root.add_child(flags)
	flags.set_process(false)
	flags.drop(Vector2.ZERO, Color.GOLD, 1.0)
	await t.process_frame
	await t.process_frame
	var drawn := [0]
	flags.draw.connect(func() -> void: drawn[0] += 1)
	flags.step(0.5)
	await t.process_frame
	await t.process_frame
	t.check(drawn[0] == 1 and flags.count() == 1, "(a lying banner is drawn: %d)" % drawn[0])
	flags.step(0.6)
	await t.process_frame
	await t.process_frame
	t.check(drawn[0] == 2 and flags.count() == 0, "the last banner is gone from the list and from the picture (%d drawn)" % drawn[0])
	flags.free()


## The oil: no arrow before 3 of Halcyon stand on a pot; then the nearest wall archer looses one fire arrow and the oil is lit within FIRE_FLIGHT + one look, with a fresh positive serial.
static func _oil_arrows(t) -> void:
	var s := _rig(["oil", "oil"], 2)
	var d: CrusadeDirector = s.d
	d._site_end()
	d._site = null
	d.works.lay("oil", 0, 1.0)
	d.works.lay("oil", 1, 1.0)
	var site := WarWorksSite.new().setup(d, {"works": ["oil", "oil"], "builders": 0, "complete": true})
	d._site = site
	var pots := d.works.unlit_spots()
	t.check(pots.size() == 2 and not d.wall_archers.is_empty(), "two pots stand, the wall has archers")
	var shots_seen := [0]
	d.cue.connect(func(kind: StringName, _at: Vector2) -> void:
		if kind == WarSound.FIRE_ARROW:
			shots_seen[0] += 1)
	# two of Halcyon on the first pot: nothing
	_stand_halcyon(d, pots[0], 0)
	_stand_halcyon(d, pots[0], 1)
	Dir._run(s, 3.0)
	t.check(site.arrows_loosed == 0 and d.works.lit().is_empty(), "two on the oil: no arrow, nothing lit")
	var third := _stand_halcyon(d, pots[0], 2)
	var at := d.elapsed
	var lit_at := [-1.0]
	var loosed_at := [-1.0]
	Dir._run(s, 5.0, func() -> void:
		if loosed_at[0] < 0.0 and site.arrows_loosed > 0:
			loosed_at[0] = d.elapsed
		if lit_at[0] < 0.0 and not d.works.lit().is_empty():
			lit_at[0] = d.elapsed)
	t.check(third != null and site.arrows_loosed == 1 and shots_seen[0] == 1, "three on the oil: one fire arrow is loosed (%d)" % site.arrows_loosed)
	t.check(lit_at[0] > 0.0 and lit_at[0] - at <= WarWorksSite.FIRE_FLIGHT + WarWorksSite.LOOK + 2.0 * DT + 0.0001 and loosed_at[0] >= at, "the oil is lit within the flight and a look (%.2f s after)" % [lit_at[0] - at])
	var lit := d.works.lit()
	t.check(lit.size() >= 1 and int(lit[0].cast) > 0, "the burn carries a fresh positive cast serial (%s)" % [lit])
	t.check(site.arrows_loosed == 1, "one arrow a pot, however long Halcyon stands there")
	Dir._done(s)


## A god's fire cast still lights the oil as before.
static func _gods_fire_still_lights(t) -> void:
	var s := _rig(["oil"], 2)
	var d: CrusadeDirector = s.d
	d.works.lay("oil", 0, 1.0)
	var pot: Vector2 = d.works.unlit_spots()[0]
	d.cast_begin("fire", pot, {})
	var lit := d.works.lit()
	t.check(lit.size() == 1 and int(lit[0].cast) == d._cast_no, "a god's fire cast lights the pot with that cast's number")
	Dir._done(s)


## The Faith is what it was after a battle with works. The director holds no Faith: the only way a battle reaches it is the report GodNight banks (GodNight.bank), so the same slot banks the
## report of a battle with the works built and of one with none laid (the same seed) and the Faith each gains is read off the slot itself.
static func _faith_gain(works: bool) -> int:
	var s := _natural(WarCommander.SIEGE, [])
	var d: CrusadeDirector = s.d
	if not works:
		Dir.unchoose(d)
		d._site_end()
		d.works = null
	Dir._run(s, 40.0)
	d.phase = CrusadeDirector.Phase.WON  # (the Faith a win pays is the point: the battle's own end may differ with the works; the report still says what it says of a win)
	var rep: Dictionary = (d.report() as Dictionary).get("crusade", {})
	var slot := GodSlot.make(1, "ruin", 7)
	slot.opened = PackedStringArray(["aldermere"])
	slot.believers = {"aldermere": 300}
	slot.night = 6
	slot.last_town = "aldermere"
	slot.crusade_at["aldermere"] = slot.night
	var before := slot.faith
	GodNight.bank(slot, CrusadeBook.ID, PackedStringArray(), {"crusade": rep})
	var gain := slot.faith - before
	if works:
		print("D3 faith: works built %s, gain %d" % [(d.report() as Dictionary).get("works_built", []), gain])
	Dir._done(s)
	return gain


static func _faith_equal(t) -> void:
	var with_works := _faith_gain(true)
	var without := _faith_gain(false)
	t.check(with_works == without and with_works > 0, "the Faith a won crusade banks is the same with the works built and with none (%d / %d)" % [with_works, without])


## `--bench-works`: four whole works at the gate at 0 s, no builders.
static func _bench(t) -> void:
	var s := _natural(WarCommander.ZEALOT, [])
	var d: CrusadeDirector = s.d
	d.bench_works()
	t.check(d.elapsed == 0.0, "the bench is laid before the clock")
	t.check(d.works != null and d.works.standing() == {"stakes": 6, "oil": 2, "lit": 0, "barricade": 3}, "four whole works at 0 s (%s)" % [d.works.standing() if d.works != null else {}])
	t.check(d.works_site() != null and d.works_site().done() and d.works_site().builders().is_empty() and d.works_site().count() == 4, "a finished site, no builders")
	t.check(d._builders_sq == null or d._builders_sq.members().is_empty(), "no figure is left in the builders' squad")
	Dir._done(s)


## The place in the ranks each builder of `b` was lent from: instance id -> {"sq", "i"} (P14: a company lends the men of its ranks first; one who was a fighter is not in it).
static func _lent(d: CrusadeDirector, b: Array) -> Dictionary:
	var out := {}
	for p: Person in b:
		var row: Variant = d._builder_rank.get(p.get_instance_id())
		if row != null:
			out[p.get_instance_id()] = {"sq": row.sq, "i": int(row.i)}
	return out


## Notes where each lent builder of `b` stands as long as he is out of the ranks (each step): the last of it is where he fell in again. He is a rank after that, and his Person may be another man.
static func _watch(lent: Dictionary, b: Array) -> void:
	for p: Variant in b:
		var row: Variant = lent.get(p.get_instance_id()) if is_instance_valid(p) else null
		if row != null and not row.has("in") and (row.sq as WarSquad).ranks.state[row.i] == WarRanks.State.OUT:
			row["at"] = (p as Person).ground_pos
		elif row != null:
			row["in"] = true


## Where builder `id` (his Person `p`) came back to in our host: where he walked to before he fell in again, when his place in the ranks has its man (_watch), or himself among a squad's men. INF: nowhere.
static func _back_at(d: CrusadeDirector, lent: Dictionary, id: int, p: Variant) -> Vector2:
	if lent.has(id):
		var sq: WarSquad = lent[id].sq
		if d.ours.has(sq) and sq.ranks.is_living(int(lent[id].i)):
			return lent[id].get("at", Vector2.INF)
	if is_instance_valid(p):
		for sq in d.ours:
			if sq != d._builders_sq and sq.members().has(p):
				return (p as Person).ground_pos
	return Vector2.INF


## The builders end at their posts: after the building is over each is back in the line within a stride of where he stood, and the builders' squad is empty.
static func _posts(t) -> void:
	var s := _natural(WarCommander.SIEGE, [])
	var d: CrusadeDirector = s.d
	var site: WarWorksSite = d.works_site()
	var b := site.builders()
	var posts := {}
	var ids := PackedInt64Array()
	for p in b:
		posts[p.get_instance_id()] = site.post_of(p)
		ids.append(p.get_instance_id())
	var lent := _lent(d, b)
	var far := {"most": 0.0}
	Dir._run(s, 45.0, func() -> void:
		_watch(lent, b)
		for row: Dictionary in lent.values():
			far.most = maxf(far.most, (row.get("at", row.sq.rank_world(row.i)) as Vector2).distance_to(row.sq.rank_world(row.i))))
	t.check(lent.size() == b.size() and float(far.most) > 3.0, "the builders came out of the ranks (%d of %d) and went to the work (%.1f from their places)" % [lent.size(), b.size(), far.most])
	var near := 0
	var in_line := 0
	for k in b.size():
		var at := _back_at(d, lent, ids[k], b[k])
		in_line += 1 if at != Vector2.INF else 0
		near += 1 if at != Vector2.INF and at.distance_to(posts[ids[k]]) <= 1.6 else 0
	t.check(site.done() and d._builders_sq.members().is_empty(), "the building is over and the builders' squad is empty")
	t.check(near == b.size() and in_line == b.size(), "every builder is back in the line (%d of %d) within a stride of his post (%d)" % [in_line, b.size(), near])
	Dir._done(s)


## A builder killed, held by the god or knocked down mid-carry is let go without stalling the rest; a donor never drops below 3; and with every line squad dead the survivors still end out of the builders' squad.
static func _fates(t) -> void:
	var s := _rig(["stakes", "stakes"], 5)
	var d: CrusadeDirector = s.d
	var site: WarWorksSite = s.site
	var b := site.builders()
	var donors_ok := true
	for row in site._builders:
		donors_ok = donors_ok and (row.from as WarSquad).alive() >= 3
	t.check(b.size() == 5 and donors_ok, "five builders enlisted and every donor squad still has 3 or more (%d)" % b.size())
	var lent := _lent(d, b)
	Dir._run(s, 2.5, _watch.bind(lent, b))
	Dir._kill(s, b[0])
	b[1].compel(b[1].ground_pos + Vector2(1.5, 0.0), 6.0, 1.0, Color.WHITE)
	b[2].knock_down(4.0, true)
	Dir._run(s, 30.0, _watch.bind(lent, b))
	var left := []
	for p in d._builders_sq.members():
		left.append(p)
	t.check(left.is_empty() and site.done(), "after a builder was killed, one held and one knocked down mid-carry, no figure is left in the builders' squad (%d) and the site is done" % left.size())
	var homed := true
	for k in [1, 2, 3, 4]:
		homed = homed and _back_at(d, lent, b[k].get_instance_id(), b[k]) != Vector2.INF
	t.check(homed, "the four who lived are back in squads of ours")
	Dir._done(s)
	# every line squad dead before the builders come home: the survivors go to another squad of ours or leave quietly
	var s2 := _rig(["stakes"], 3)
	var d2: CrusadeDirector = s2.d
	var site2: WarWorksSite = s2.site
	var mine := site2.builders()
	Dir._run(s2, 1.0)
	for sq in d2.ours:
		if String(d2._role.get(sq, "")) == "line":
			for p in sq.members():
				Dir._kill(s2, p)
	Dir._run(s2, 30.0)
	var stuck := 0
	for p in mine:
		if is_instance_valid(p) and p.is_alive() and d2._builders_sq.members().has(p):
			stuck += 1
	t.check(stuck == 0 and d2._builders_sq.members().is_empty(), "with no line squad alive no builder is left in the builders' squad for ever (%d)" % stuck)
	var wrong := 0
	for sq in d2.ours:
		if String(d2._role.get(sq, "")) in ["prophet", "crew", "tower_crew", "cat_crew", "charge", "shoot"]:
			for p in mine:
				if is_instance_valid(p) and sq.members().has(p):
					wrong += 1
	t.check(wrong == 0, "none was handed to the Prophet's, a crew's or the knights' squad (%d)" % wrong)
	Dir._done(s2)


## A stunned builder adds no work seconds.
static func _stun(t) -> void:
	var s2 := _rig(["stakes"], 1)
	var site2: WarWorksSite = s2.site
	var q: Person = site2.builders()[0]
	var began := [false]
	Dir._run(s2, 17.0, func() -> void:
		if not began[0] and site2._builders.size() > 0 and String(site2._builders[0].state) == "work":
			began[0] = true
			q.stun(3.0))
	var p_a := site2.progress(0)
	var s3 := _rig(["stakes"], 1)
	var site3: WarWorksSite = s3.site
	Dir._run(s3, 17.0)
	var p_b := site3.progress(0)
	t.check(began[0] and p_b > 0.3 and p_a < p_b - 0.15, "a builder stunned for 3 s at the hammer builds 3 s less by 17 s (%.2f against %.2f)" % [p_a, p_b])
	Dir._done(s2)
	Dir._done(s3)


## A fire arrow lands on a pot a god's cast already lit: it takes no cast serial.
static func _late_arrow(t) -> void:
	var s := _rig(["oil"], 2)
	var d: CrusadeDirector = s.d
	d.works.lay("oil", 0, 1.0)
	var pot: Vector2 = d.works.unlit_spots()[0]
	d.cast_begin("fire", pot, {})
	var no := d._cast_no
	d.fire_arrow_lands(pot)
	t.check(d._cast_no == no, "a fire arrow on oil already alight takes no serial (%d)" % d._cast_no)
	Dir._done(s)


## The bound of one frame's move of a builder: his own step (3.3 route units a second at the most, hurried) plus a pull of at most WALK_FLOOR x the step.
const STEP_SPEED := 3.3
const ROUTE_TOL := 0.8


## The distance from `at` to the polyline `route`.
static func _off_route(at: Vector2, route: PackedVector2Array) -> float:
	var best := INF
	for i in range(route.size() - 1):
		best = minf(best, (Geometry2D.get_closest_point_to_segment(at, route[i], route[i + 1])).distance_to(at))
	return best if route.size() > 1 else (at.distance_to(route[0]) if route.size() == 1 else 0.0)


## A solid wall between the store and the stand (a gap far at one end): at steps 0.016, 0.05 and 0.1 no builder is ever on a solid cell or has crossed one between two frames, the largest move of
## one frame at 0.016 stays inside the bound, he stays near the route he was given, and at 60 fps the floor hardly acts. RED before the pull went along the route: it set builders on the straight line.
static func _walls(t) -> void:
	for dt: float in [0.016, 0.05, 0.1]:
		var s := _rig(["stakes", "barricade"], 4)
		var d: CrusadeDirector = s.d
		var site: WarWorksSite = s.site
		var grid: WalkGrid = d.crowd._grid
		var from: Vector2 = d._anchors.line  # (where the builders set out from: the wall's place and its direction are both read from here)
		var stand: Vector2 = site._stand(site._works[0], 0)
		var mid := (from + stand) * 0.5
		var way := stand - from
		var rect := Rect2(mid.x - 0.5, mid.y - 5.0, 1.0, 10.0) if absf(way.x) >= absf(way.y) else Rect2(mid.x - 5.0, mid.y - 0.5, 10.0, 1.0)
		grid.stamp(rect, true)
		var last := []
		for p in site.builders():
			last.append(p.ground_pos)
		var routes := {}
		var bent := {}  # (the routes whose straight line the wall cuts)
		var inside := [0]
		var crossed := [0]
		var worst_move := [0.0]
		var worst_off := [0.0]
		var frames := [0]
		_run_dt(s, 24.0, dt, func() -> void:
			var rows: Array[Dictionary] = site._builders
			for k in rows.size():
				var row: Dictionary = rows[k]
				var p: Person = row.p
				if not is_instance_valid(p):
					continue
				var j := int(row.j)
				var here := p.ground_pos
				if j < last.size():
					if not grid.walkable(here):
						inside[0] += 1
					elif not grid.clear_line(last[j], here):
						crossed[0] += 1
					if String(row.state) in ["store", "carry", "home"]:
						frames[0] += 1
						worst_move[0] = maxf(worst_move[0], here.distance_to(last[j]))
						var key := "%s>%s" % [(row.w0 as Vector2).snappedf(0.01), (row.go as Vector2).snappedf(0.01)]
						if not routes.has(key):
							routes[key] = grid.path(row.w0, row.go)
							if not grid.clear_line(row.w0, row.go):
								bent[key] = true
						worst_off[0] = maxf(worst_off[0], _off_route(here, routes[key]))
					last[j] = here)
		var bound := (STEP_SPEED + WarWorksSite.WALK_FLOOR) * dt
		var ok_move: bool = dt > 0.02 or worst_move[0] <= bound
		t.check(inside[0] == 0 and crossed[0] == 0 and ok_move and worst_off[0] <= ROUTE_TOL and site.progress(0) > 0.0,
			"wall between store and stand at step %.3f: on a solid %d, across one %d, biggest move %.3f (bound %.3f), farthest off his route %.2f (tolerance %.1f), floor pulls %d (%.2f units) in %d walking frames" % [dt, inside[0], crossed[0], worst_move[0], bound, worst_off[0], ROUTE_TOL, site.pulls, site.pulled, frames[0]])
		t.check(not bent.is_empty(), "wall at step %.3f: at least one route bends round it (%d of %d)" % [dt, bent.size(), routes.size()])
		Dir._done(s)


## Arrows of one volley share one cast serial: two pots lit together burn with the same serial (a Champion in two overlapping patches is one wound).
static func _volley(t) -> void:
	var s := _rig(["oil", "oil"], 2)
	var d: CrusadeDirector = s.d
	d._site_end()
	d._site = null
	d.works.lay("oil", 0, 1.0)
	d.works.lay("oil", 1, 1.0)
	var site := WarWorksSite.new().setup(d, {"works": ["oil", "oil"], "builders": 0, "complete": true})
	d._site = site
	var pots := d.works.unlit_spots()
	for k in 3:
		_stand_halcyon(d, pots[0], k)
		_stand_halcyon(d, pots[1], 3 + k)
	site._look()  # (one volley, before the wall's bows thin the crowd on the dock's pot)
	Dir._run(s, 5.0)
	var lit := d.works.lit()
	t.check(site.arrows_loosed == 2 and lit.size() == 2 and int(lit[0].cast) > 0 and int(lit[0].cast) == int(lit[1].cast), "two pots lit by one volley burn with one serial (%s)" % [lit])
	Dir._done(s)

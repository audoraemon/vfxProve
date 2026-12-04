extends RefCounted
## The board's Warning (Starfall), night-to-night variety (T1-R14 / W-R17..W-R21): every drawn choice is fair, measured, never guessed.
## Each axis is walked with NightVariety.fixed() (3 schedules x 3 Main Gate posts x 3 Side Gate posts x 3 keeper starts): the drawn values reach the
## director, the posts are walkable and inside the walls, their quiet rings stand clear of each other, the postern's post never moves (its watchman
## holds the key), the keeper is put at his start near the tower and held there, the wishes keep off the drawn rings (drawn before the wishes are heard),
## the tags and the tour read the drawn times, each watchman sets off at his drawn second, the broken bell still buys BROKEN_GAIN from every post. The full
## product of posts x keeper starts is measured on one grid: each run within RUN_BAND of the default night's (printed). The runs on the moved posts never
## leave the walls (W-R14), and doing nothing still loses on two non-default nights. The Capital, whose overrides set its own stars, draws nothing.

const Starfall := preload("res://tests/test_starfall.gd")
const Capital := preload("res://tests/test_capital_starfall.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const CapitalWarning := preload("res://src/game/town/cities/capital_missions/warning.gd")
const DT := 0.05

static var _frame := 0


static func run(t) -> void:
	_runs_measured(t)
	for i in 3:
		_layout(t, [i, 0, 0, 0])
		_layout(t, [0, i, 0, 0])
		_layout(t, [0, 0, i, 0])
		_layout(t, [0, 0, 0, i])
	_set_offs(t, 1)
	_set_offs(t, 2)
	_keepout_drawn(t)
	_stream(t)
	_runs_inside(t, [0, 1, 1, 1])
	_runs_inside(t, [0, 2, 2, 2])
	_nothing(t, [1, 1, 2, 2])
	_nothing(t, [2, 2, 1, 1])
	_capital(t)
	Person.frame_no = -1


## The board's world on the night `picks` draws (Starfall's world: Aldermere, seed 5).
static func _world(picks: Array) -> Dictionary:
	StarfallDirector.variety = NightVariety.fixed(picks)
	var s := Starfall._world()
	StarfallDirector.variety = null
	return s


## The night's seconds with the people walking.
static func _walk(s: Dictionary, seconds: float) -> void:
	for i in roundi(seconds / DT):
		_frame += 1
		Person.frame_no = _frame
		(s.crowd as Crowd).advance(DT)
		(s.crowd as Crowd).step_people(DT)
		(s.rules as Rules).advance(DT)


## The road (the grid's) from each post to each keeper start, every post x every start, against the default night's: within RUN_BAND. Printed.
static func _runs_measured(t) -> void:
	var s := _world([0, 0, 0, 0])
	var d: StarfallDirector = s.d
	Starfall._run(s, 0.1)
	var w := d.stars[0]
	var grid: WalkGrid = (s.crowd as Crowd)._grid
	var foot: Vector2 = (s.crowd as Crowd).bell.foot
	var postern := grid.nearest_walkable(StarfallDirector.STARS[0][1])
	var k0 := d._walkable(StarfallDirector.KEEPER_STARTS[0])
	var base := [w._road(postern, k0), w._road(grid.nearest_walkable(StarfallDirector.MAIN_POSTS[0]), k0),
		w._road(grid.nearest_walkable(StarfallDirector.SIDE_POSTS[0]), k0)]
	print("  warning variety: the default night's runs: postern %.2f, Main Gate %.2f, Side Gate %.2f" % base)
	var worst := 0.0
	var ok := true
	for k in 3:
		var at := d._walkable(StarfallDirector.KEEPER_STARTS[k])
		var near := at.distance_to(foot)
		t.check(grid.walkable(at) and near <= StarfallDirector.KEEPER_NEAR and not Walls.outside(at),
			"keeper start %d (%s) is walkable, inside the walls, %.1f from the tower's foot (<= %.1f)" % [k, StarfallDirector.KEEPER_NAMES[k], near, StarfallDirector.KEEPER_NEAR])
		var line := "  keeper at %s (%.1f from the foot): postern %.2f (%.2f)" % [StarfallDirector.KEEPER_NAMES[k], near, w._road(postern, at), w._road(postern, at) / base[0]]
		worst = maxf(worst, absf(w._road(postern, at) / base[0] - 1.0))
		for m in 3:
			var r := w._road(grid.nearest_walkable(StarfallDirector.MAIN_POSTS[m]), at)
			line += " | main %d %.2f (%.2f)" % [m, r, r / base[1]]
			worst = maxf(worst, absf(r / base[1] - 1.0))
		for sd in 3:
			var r := w._road(grid.nearest_walkable(StarfallDirector.SIDE_POSTS[sd]), at)
			line += " | side %d %.2f (%.2f)" % [sd, r, r / base[2]]
			worst = maxf(worst, absf(r / base[2] - 1.0))
		print(line)
	ok = worst <= StarfallDirector.RUN_BAND
	t.check(ok, "every run, every post x every keeper start, is within %.0f%% of the default night's (worst %.1f%%)" % [StarfallDirector.RUN_BAND * 100.0, worst * 100.0])
	# Every post with every other: walkable, inside the walls, the rings apart; the gate road's offset printed (the default post stands on it).
	var mains: Array = StarfallDirector.MAIN_POSTS
	var sides: Array = StarfallDirector.SIDE_POSTS
	var ring := 2.0 * StarfallDirector.QUIET_R
	var apart := INF
	for m: Vector2 in mains:
		for sd: Vector2 in sides:
			var ps := [postern, grid.nearest_walkable(m), grid.nearest_walkable(sd)]
			for i in 3:
				for j in range(i + 1, 3):
					apart = minf(apart, (ps[i] as Vector2).distance_to(ps[j]))
	for m: Vector2 in mains:
		var g := grid.nearest_walkable(m)
		print("  main post %s: snapped %.2f, %.1f off the gate road's middle, %.1f from the gate's mouth" % [m, g.distance_to(m), absf(g.x - TownLayout.MAIN_GATE.get_center().x), g.distance_to(TownLayout.MAIN_GATE.get_center())])
		t.check(g.distance_to(m) < 0.3 and not Walls.outside(g) and g.distance_to(TownLayout.MAIN_GATE.get_center()) <= WarningDirector.GATE_SIGHT, "main post %s is walkable, inside the walls, within GATE_SIGHT of its gate" % m)
	for sd: Vector2 in sides:
		var g := grid.nearest_walkable(sd)
		print("  side post %s: snapped %.2f, %.1f off the gate road's middle, %.1f from the gate's mouth" % [sd, g.distance_to(sd), absf(g.y - TownLayout.SIDE_GATE.get_center().y), g.distance_to(TownLayout.SIDE_GATE.get_center())])
		t.check(g.distance_to(sd) < 0.3 and not Walls.outside(g) and g.distance_to(TownLayout.SIDE_GATE.get_center()) <= WarningDirector.GATE_SIGHT, "side post %s is walkable, inside the walls, within GATE_SIGHT of its gate" % sd)
	t.check(apart >= ring, "the three quiet rings never overlap on any layout (closest posts %.1f apart, rings %.1f)" % [apart, ring])
	# The broken bell buys BROKEN_GAIN from every post with the keeper at every start (the intact chain runs to wherever he stands).
	var keeper: Person = (s.crowd as Crowd).bell.keeper
	var was := keeper.ground_pos
	var least := INF
	var posts: Array = [StarfallDirector.STARS[0][1]] + mains + sides
	for k in 3:
		keeper.ground_pos = d._walkable(StarfallDirector.KEEPER_STARTS[k])
		var line := "  broken-bell gain, keeper at %s:" % StarfallDirector.KEEPER_NAMES[k]
		for p: Vector2 in posts:
			var g := grid.nearest_walkable(p)
			var gain := w._eta_broken(g) - w._eta_intact(g)
			least = minf(least, gain)
			line += " %s %+.1f" % [p, gain]
		print(line)
	keeper.ground_pos = was
	t.check(least >= WarningDirector.BROKEN_GAIN, "the broken bell buys at least %.0f s from every post with the keeper at every start (least %.1f s)" % [WarningDirector.BROKEN_GAIN, least])
	Starfall._done(s)


## One night's layout: the drawn values, the posts, the postern, the keeper, the tags, the tour, the broken bell's gain.
static func _layout(t, picks: Array) -> void:
	var s := _world(picks)
	var d: StarfallDirector = s.d
	var crowd: Crowd = s.crowd
	var grid: WalkGrid = crowd._grid
	var tag := "layout %s" % [picks]
	var times: Array = StarfallDirector.SCHEDULES[picks[0]]
	var want_posts := [StarfallDirector.STARS[0][1], StarfallDirector.MAIN_POSTS[picks[1]], StarfallDirector.SIDE_POSTS[picks[2]]]
	var drawn: bool = d.layout == picks and d.star_falls.size() == 3 and d.keeper_start == StarfallDirector.KEEPER_STARTS[picks[3]] \
		and d.keeper_start_name == StarfallDirector.KEEPER_NAMES[picks[3]]
	for i in 3:
		drawn = drawn and is_equal_approx(float(d.star_falls[i][0]), float(times[i])) and d.star_falls[i][1] == want_posts[i] \
			and d.star_falls[i][2] == StarfallDirector.STARS[i][2] and d.stars[i].post == want_posts[i]
	t.check(drawn, "%s: drawn %s, the keeper at %s" % [tag, d.star_falls, d.keeper_start_name])
	t.check(float(times[0]) < float(times[1]) and float(times[1]) < float(times[2]), "%s: far to near (the postern, the Main Gate, the Side Gate)" % tag)
	Starfall._run(s, 0.3)
	var posts_ok := true
	for i in 3:
		var w := d.stars[i]
		posts_ok = posts_ok and w.rules != null and grid.walkable(w.gate_spot) and not Walls.outside(w.gate_spot) and w.at_post() \
			and w.watchman.ground_pos.distance_to(w.gate_spot) < 0.01
	t.check(posts_ok, "%s: each watchman stands at his walkable post inside the walls" % tag)
	var postern: Structure = (s.town as Town).postern
	t.check(d.stars[0].gate_spot.distance_to(postern.center()) <= WarningDirector.KEY_REACH and d.stars[0]._key_gate == postern,
		"%s: the postern's post is unchanged and its watchman holds the key (%.2f from the postern)" % [tag, d.stars[0].gate_spot.distance_to(postern.center())])
	var keeper := crowd.bell.keeper
	var start := d._walkable(d.keeper_start)
	t.check(keeper.ground_pos.distance_to(start) < 0.01 and start.distance_to(crowd.bell.foot) <= StarfallDirector.KEEPER_NEAR,
		"%s: the bellkeeper starts at %s (%s), %.1f from the tower's foot" % [tag, d.keeper_start_name, start, start.distance_to(crowd.bell.foot)])
	# The tags count down to the drawn times; the tour says them.
	var tags_ok := true
	for i in 3:
		var label := "WATCHMAN - SETS OFF IN %s" % UiTheme.clock(float(times[i]) - d._clock)
		var found := false
		for m in d.tags():
			found = found or (m.label == label and m.who == d.stars[i].watchman)
		tags_ok = tags_ok and found
	t.check(tags_ok, "%s: each watchman's tag counts down to his drawn set-off" % tag)
	var tour := d.tour()
	var tour_ok := tour.size() >= 3
	for i in mini(3, tour.size()):
		tour_ok = tour_ok and String(tour[i][1]).contains(UiTheme.clock(float(times[i]))) and (tour[i][0] as Vector2).is_equal_approx(d._walkable(want_posts[i]))
	t.check(tour_ok, "%s: the tour stops at the drawn posts and says the drawn times" % tag)
	var keeper_stop: Array = tour[3] if tour.size() > 3 else []
	t.check(not keeper_stop.is_empty() and String(keeper_stop[1]).begins_with("The bellkeeper, at %s." % d.keeper_start_name) and (keeper_stop[0] as Vector2).is_equal_approx(start),
		"%s: the tour names where the bellkeeper starts and rests there (W-R22): %s" % [tag, keeper_stop[1] if not keeper_stop.is_empty() else "no stop"])
	# The broken bell still buys BROKEN_GAIN from every drawn post, the keeper at his drawn start.
	var gain_ok := true
	var gains := ""
	for i in 3:
		var post := d.stars[i].gate_spot
		var intact := d.stars[i]._eta_intact(post)
		var broken := d.stars[i]._eta_broken(post)
		gain_ok = gain_ok and broken >= intact + WarningDirector.BROKEN_GAIN
		gains += " %.1f/%.1f" % [intact, broken]
	t.check(gain_ok, "%s: the broken bell buys at least %.0f s from every post (intact/broken:%s)" % [tag, WarningDirector.BROKEN_GAIN, gains])
	# He is held at his start while the bell sleeps.
	_walk(s, 5.0)
	t.check(keeper.ground_pos.distance_to(start) < 1.0, "%s: the bellkeeper waits at his start (%.2f off after 5 s)" % [tag, keeper.ground_pos.distance_to(start)])
	Starfall._done(s)


## Each watchman sets off at his drawn second (mission seconds), never before.
static func _set_offs(t, sch: int) -> void:
	var s := _world([sch, 1, 2, 1])
	var d: StarfallDirector = s.d
	var times: Array = StarfallDirector.SCHEDULES[sch]
	var ok := true
	var at := 0.0
	for i in 3:
		Starfall._run(s, float(times[i]) - 0.5 - at)
		ok = ok and d.stars[i].at_post()
		Starfall._run(s, 1.0)
		ok = ok and not d.stars[i].at_post() and d.stars[i].phase == WarningDirector.Phase.RUN
		at = float(times[i]) + 0.5
	t.check(ok, "schedule %d: each watchman holds his post until his drawn second (%s), then runs" % [sch, times])
	Starfall._done(s)


## The layout is drawn before the wishes are heard: the wishes keep off the drawn rings, and setup() draws nothing new.
static func _keepout_drawn(t) -> void:
	var s := _world([0, 0, 0, 0])
	var crowd: Crowd = s.crowd
	var fresh := TierBook.board("warning").make_director() as StarfallDirector
	StarfallDirector.variety = NightVariety.fixed([2, 1, 2, 2])
	fresh.before_wishes(crowd)
	StarfallDirector.variety = NightVariety.fixed([0, 0, 0, 0])
	var keep := fresh.wish_keepout()
	var ok := keep.size() == 3 and fresh.layout == [2, 1, 2, 2]
	var want := [StarfallDirector.STARS[0][1], StarfallDirector.MAIN_POSTS[1], StarfallDirector.SIDE_POSTS[2]]
	for i in mini(3, keep.size()):
		ok = ok and Vector2(keep[i].x, keep[i].y) == want[i]
	fresh._begin()  # (setup's draw: once a night, so it keeps the earlier one)
	StarfallDirector.variety = null
	ok = ok and fresh.layout == [2, 1, 2, 2] and fresh.stars.size() == 3 and fresh.stars[1].post == want[1]
	t.check(ok, "the wishes keep off the drawn rings (drawn before the wishes; setup keeps that draw): %s" % [keep])
	Starfall._done(s)


## The stream: a seed always gives the same layout, from the crowd's night seed, without moving the crowd's own rng; seeds 1-3 (the gate's) are printed.
static func _stream(t) -> void:
	var lines := ""
	var seen := {}
	for seed_value in [1, 2, 3, 4, 5, 6, 7, 8]:
		var a := _draw_for(seed_value)
		var b := _draw_for(seed_value)
		t.check(a == b and a.size() == 4, "seed %d draws the same layout twice (%s)" % [seed_value, a])
		seen[str(a)] = true
		if seed_value <= 3:
			lines += " seed %d %s" % [seed_value, a]
	print("  warning variety: the gate's nights:%s" % lines)
	t.check(seen.size() > 1, "different seeds draw different layouts (%d of 8 differ)" % seen.size())
	var s := _world([0, 0, 0, 0])
	var crowd: Crowd = s.crowd
	var before := crowd._rng.state
	var d := TierBook.board("warning").make_director() as StarfallDirector
	d.before_wishes(crowd)
	t.check(crowd._rng.state == before and d.layout.size() == 4, "the draw never moves the crowd's rng")
	Starfall._done(s)


## What the director's own draw gives for `seed_value` (its stream seeded as NightVariety.of() seeds it).
static func _draw_for(seed_value: int) -> Array:
	var d := TierBook.board("warning").make_director() as StarfallDirector
	StarfallDirector.variety = NightVariety.seeded(seed_value, "warning")
	d.before_wishes(null)
	StarfallDirector.variety = null
	return d.layout


## W-R14 on the moved posts: each watchman, set off with the keeper at his drawn start, really runs and never leaves the walls.
static func _runs_inside(t, picks: Array) -> void:
	var s := _world(picks)
	var d: StarfallDirector = s.d
	_walk(s, 1.0)
	var men: Array[Person] = []
	var starts: Array[Vector2] = []
	for w in d.stars:
		men.append(w.messenger)
		starts.append(w.messenger.ground_pos)
		w.set_off()
	var left := [false, false, false]
	var far := [0.0, 0.0, 0.0]
	for step in roundi(25.0 / DT):
		_walk(s, DT)
		for i in 3:
			var w := d.stars[i]
			if (w.phase == WarningDirector.Phase.RUN or w.phase == WarningDirector.Phase.DELIVERED) and is_instance_valid(men[i]):
				left[i] = left[i] or Walls.outside(men[i].ground_pos)
				far[i] = maxf(far[i], men[i].ground_pos.distance_to(starts[i]))
	for i in 3:
		t.check(far[i] > 2.0 and not left[i] and d.stars[i].stopped_how != "out", "layout %s: %s's runner runs (%.1f from his post) and never leaves the walls"
			% [picks, d.star_falls[i][2], far[i]])
	Starfall._done(s)


## Doing nothing still loses on this night: the warning reaches the bellkeeper, the bell tolls, the Herald gets into the Temple.
static func _nothing(t, picks: Array) -> void:
	var s := _world(picks)
	var d: StarfallDirector = s.d
	var rules: Rules = s.rules
	rules.lantern = LanternWatch.new().setup(rules, s.crowd, s.town, null, LanternWatch.KIND_HERALD)  # (the board's Herald night, as the game sets it)
	var spent := 0.0
	while not rules.finished and spent < 240.0:
		_walk(s, 0.5)
		spent += 0.5
	t.check(rules.finished and not rules.won and d.stopped() == 0 and rules.over_reason != "",
		"layout %s: doing nothing loses (%.0f s of night, %s: %s)" % [picks, spent, rules.over_reason, d.report()])
	Starfall._done(s)


## The Capital's Warning keeps its own stars and its keeper where the town left him: nothing is drawn.
static func _capital(t) -> void:
	StarfallDirector.variety = NightVariety.fixed([2, 2, 2, 2])
	var town := Capital._world(&"capital")
	StarfallDirector.variety = null
	var d: StarfallDirector = town.d
	var keeper: Person = (town.crowd as Crowd).bell.keeper
	var was := keeper.ground_pos
	Starfall._run(town, 0.3)
	var times_ok: bool = d.star_falls.size() == 3 and is_equal_approx(float(d.star_falls[0][0]), 20.0) and is_equal_approx(float(d.star_falls[2][0]), 60.0) \
		and d.star_falls[0][2] == "THE HARBOUR GATE" and d.star_falls[0][1] == CapitalWarning.HARBOUR_POST
	t.check(d.layout.is_empty() and d.keeper_start == Vector2.INF and times_ok and keeper.ground_pos == was,
		"the Capital's Warning draws nothing: its own stars %s, the keeper where the town left him" % [d.star_falls])
	Kit.done(town)
	City.use(&"aldermere")

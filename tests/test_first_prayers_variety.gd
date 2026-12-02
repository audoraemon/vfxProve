extends RefCounted
## First Prayers on the Tier 1 board, night-to-night variety (T1-R14 / P-V1..P-V4), split from test_first_prayers_rework.gd so the two run in different parts of the suite:
## every drawn choice is fair. Each posts layout, each quarter and each doubter count (3 x 3 x 2) is walked with NightVariety.fixed(): the posts stand on walkable ground GUARD_GAP apart
## and centred on the door; the doubters stand 3.5-5 from the door outside the rings; the afraid and their brothers are placed, the pairs apart, their rings clear of the door ring;
## the quarter's name reaches the tour. Doing nothing still loses on the south-east and north-west quarters at three doubters (the south-west quarter's loss is in the rework file).
## The worlds and the stepping are the rework file's (Rework._world, _until, _done).

const Rework := preload("res://tests/test_first_prayers_rework.gd")
const Need := PrayersBoardDirector.Need


static func run(t) -> void:
	for p in PrayersBoardDirector.POST_LAYOUTS.size():
		for q in PrayersBoardDirector.QUARTERS.size():
			for n in PrayersBoardDirector.DOUBTER_CHOICES.size():
				_variety_layout(t, [p, q, n])
	_variety_nothing(t, [1, 1, 1])
	_variety_nothing(t, [2, 2, 1])


static func _variety_layout(t, picks: Array) -> void:
	var s := Rework._world(picks)
	var d: PrayersBoardDirector = s.d
	var grid: WalkGrid = (s.crowd as Crowd)._grid
	var layout: Dictionary = PrayersBoardDirector.POST_LAYOUTS[picks[0]]
	var quarter: Dictionary = PrayersBoardDirector.QUARTERS[picks[1]]
	var count: int = PrayersBoardDirector.DOUBTER_CHOICES[picks[2]]
	var tag := "layout %s" % [picks]
	t.check(d.post_layout == layout.name and d.poor_quarter == quarter.name and d.doubter_count == count and d.poor_spot == (quarter.spot as Vector2),
		"%s: drawn %s | %s | %d doubters" % [tag, d.post_layout, d.poor_quarter, d.doubter_count])
	var posts_ok := d.guards.size() == 2 and d.guard_posts.size() == 2
	for k in d.guard_posts.size():
		var want: Vector2 = d.door + (layout.dir as Vector2) * ((float(k) - 0.5) * PrayersBoardDirector.GUARD_GAP)
		posts_ok = posts_ok and grid.walkable(d.guard_posts[k]) and d.guard_posts[k].distance_to(want) < 0.01
	posts_ok = posts_ok and absf(d.guard_posts[0].distance_to(d.guard_posts[1]) - PrayersBoardDirector.GUARD_GAP) < 0.01 \
		and ((d.guard_posts[0] + d.guard_posts[1]) * 0.5).distance_to(d.door) < 0.01
	for g in d.guards:
		posts_ok = posts_ok and g.ground_pos.distance_to(d.post_of(g)) < 0.5 and d.guard_watching(g)
	t.check(posts_ok and d.door_seen(), "%s: the posts are walkable, GUARD_GAP apart, centred on the door; both guards watch" % tag)
	var spots_ok := d.doubters.size() == count
	for i in d.doubters.size():
		var p := d.doubters[i]
		var gap := p.ground_pos.distance_to(d.door)
		spots_ok = spots_ok and gap >= PrayersBoardDirector.DOUBTER_NEAR.x and gap <= PrayersBoardDirector.DOUBTER_NEAR.y and p.profile.faith == CitizenProfile.Faith.GRIEVING
		for post in d.guard_posts:
			spots_ok = spots_ok and p.ground_pos.distance_to(post) >= PrayersBoardDirector.RING_R
		for j in i:
			spots_ok = spots_ok and p.ground_pos.distance_to(d.doubters[j].ground_pos) >= 2.0
	t.check(spots_ok, "%s: %d doubters stand 3.5-5 from the door, outside the rings, apart" % [tag, count])
	var pairs_ok := d.afraid.size() == 2 and d.brothers.size() == 2 and d.afraid[0].ground_pos.distance_to(d.afraid[1].ground_pos) >= 6.9
	for i in mini(d.afraid.size(), d.brothers.size()):
		var a := d.afraid[i].ground_pos
		var b := d.brothers[i].ground_pos
		pairs_ok = pairs_ok and absf(a.distance_to(b) - PrayersBoardDirector.PAIR_GAP) < 0.3 and d.brothers[i].profile.faith == CitizenProfile.Faith.FAITHFUL
		pairs_ok = pairs_ok and ((a + b) * 0.5).distance_to(d.door) >= PrayersBoardDirector.RING_R + PrayersBoardDirector.PAIR_RING_R
		for post in d.guard_posts:
			pairs_ok = pairs_ok and ((a + b) * 0.5).distance_to(post) >= PrayersBoardDirector.RING_R
	pairs_ok = pairs_ok and d.afraid.size() > 0 and d.afraid[0].ground_pos.distance_to(d.poor_spot) < 8.0
	t.check(pairs_ok, "%s: two afraid with their brothers 3.0 off, the pairs 7 apart, the pair rings clear of the door ring" % tag)
	t.check(d.grieving.size() == count + 2 and d.faithful.size() == 4 and d.candidates().size() == count + 2 and d.lost_reason() == "", "%s: the poor and the Faithful add up" % tag)
	var line := ""
	for stop in d.tour():
		line += str(stop[1]) + " "
	t.check(line.contains(String(quarter.name)), "%s: the tour names the drawn quarter (%s)" % [tag, line.strip_edges()])
	Rework._done(s)


## Doing nothing still loses on this night (dawn, or when the brothers have taken two of too few).
static func _variety_nothing(t, picks: Array) -> void:
	var s := Rework._world(picks)
	var d: PrayersBoardDirector = s.d
	var obj := BelieversObjective.new()
	var spent := Rework._until(s, 100.0, func() -> bool: return d.state_of(d.afraid[0]) == Need.LOST and d.state_of(d.afraid[1]) == Need.LOST)  # (the crowd walks 100 s: the brothers set off at 60 and 90 s)
	var idle := true
	for p in d.doubters:
		idle = idle and d.state_of(p) == Need.NEED
	var rules := s.rules as Rules
	var steps := 0
	while not rules.finished and steps < 4000:  # (then the clock alone runs on to dawn: nobody was answered, so nobody moves)
		rules.advance(0.1)
		steps += 1
	t.check(d.state_of(d.afraid[0]) == Need.LOST and idle and rules.finished and not rules.won and obj.check(s.rules) == Objective.Status.FAILED \
		and d.believers.is_empty() and d.reports_started == 0, "layout %s: doing nothing loses (the first afraid taken to the Temple, the doubters never stirred; %.0f s of walking, then dawn, %s)" % [picks, spent, d.lost_reason()])
	Rework._done(s)

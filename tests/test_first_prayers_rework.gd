extends RefCounted
## First Prayers on the Tier 1 board (Tier 1 rework, task 1): PrayersBoardDirector -- two guards at the well's door, two doubters who want a sign, two afraid kept by
## their brothers; a ready poor man waits at the ring's edge while a guard watches, goes down when none does, prays, waits below and comes up unseen; only a lead into a
## watched door is reported. Real casts through ClarityKit (the effects stepped by hand: the kit's world has no tree), the people walking (Crowd.step_people).

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Need := PrayersBoardDirector.Need
const DT := 0.05

## The plain night every check but _variety plays: the guards either side of the door, the poor in the south-west quarter, two doubters (NightVariety.fixed picks).
const PLAIN := [0, 0, 0]

static var _frame := 0
static var _fxs: Array = []


static func run(t) -> void:
	_setup(t)
	_still(t)
	_wonders(t)
	_looks(t)
	_flow(t)
	_afraid_verbs(t)
	_shepherding(t)
	_brother_released(t)
	_dreams(t)
	_return(t)
	_lead(t)
	_win_and_loss(t)
	_variety(t)
	_airless(t)
	_off_board(t)
	_t1_shrine_unchanged(t)
	_t2_knobs(t)
	_t2_no_shrine_at_start(t)
	_t2_spots(t)
	_t2_keeper_raises_within_50s(t)
	_t2_seen_worship_tears_down(t)
	_t2_one_rebuild(t)
	_t2_second_teardown_loses_warned(t)
	_t2_keeper_death_loses_warned(t)
	_t2_nothing_loses(t)
	_t2_text(t)
	_t2_fire_is_a_teardown(t)
	_t2_keeper_area_warned(t)


static func _world(picks: Array = PLAIN) -> Dictionary:
	_fxs = []
	return ClarityKit.world(TierBook.board("first_prayers"), null, func(d: MissionDirector, _r: Rules) -> void: (d as PrayersBoardDirector).variety = NightVariety.fixed(picks))


static func _done(s: Dictionary) -> void:
	_fxs = []
	Person.frame_no = -1
	ClarityKit.done(s)


## The night's seconds with the people walking and every live effect stepped.
static func _run(s: Dictionary, seconds: float) -> void:
	for i in roundi(seconds / DT):
		_frame += 1
		Person.frame_no = _frame
		for fx: Variant in _fxs:
			if is_instance_valid(fx) and not (fx as FxTimeline).finished:
				(fx as FxTimeline)._process(DT)
		(s.crowd as Crowd).advance(DT)
		(s.crowd as Crowd).step_people(DT)
		(s.rules as Rules).advance(DT)


## Runs until `until` is true or `limit` seconds pass; the seconds it took.
static func _until(s: Dictionary, limit: float, until: Callable) -> float:
	var spent := 0.0
	while spent < limit and not bool(until.call()):
		_run(s, 0.5)
		spent += 0.5
	return spent


static func _cast(s: Dictionary, key: String, at: Vector2, extra := {}) -> void:
	var fx := ClarityKit.cast_real(s, key, at, extra)
	if fx != null:
		_fxs.append(fx)


static func _labels(d: MissionDirector) -> Array:
	var out := []
	for m in d.tags():
		if m.label != "":
			out.append(m.label)
	return out


static func _tag(d: MissionDirector, label_start: String) -> MapTag:
	for m in d.tags():
		if m.label.begins_with(label_start):
			return m
	return null


static func _states(d: PrayersBoardDirector) -> Array:
	var out := []
	for p in d.candidates():
		out.append(d.state_of(p))
	return out


## Every living person but `skip` is at least `gap` from `at`.
static func _free(s: Dictionary, at: Vector2, gap: float) -> bool:
	for p in (s.crowd as Crowd).citizens:
		if is_instance_valid(p) and p.ground_pos.distance_to(at) < gap:
			return false
	return true


## A point to cast a sign at: seen by both doubters (within SIGN_R - 0.5) yet outside the cast's reach of them, and out of both guards' LOOK_R, with nobody near.
static func _sign_spot(s: Dictionary) -> Vector2:
	var d: PrayersBoardDirector = s.d
	for ring in range(2, 14):
		for a in 24:
			var at := d.door + Vector2.RIGHT.rotated(TAU * float(a) / 24.0) * float(ring) * 0.5 * 2.0
			var ok := true
			for p in d.doubters:
				ok = ok and p.ground_pos.distance_to(at) <= PrayersBoardDirector.SIGN_R - 0.5 and not d._cast_reaches("smite", at, p.ground_pos)
			for g in d.guards:
				ok = ok and g.ground_pos.distance_to(at) > PrayersBoardDirector.LOOK_R + 0.5
			if ok and _free(s, at, 2.5):
				return at
	return Vector2.INF


## A point to cast a look at: within LOOK_R - 0.5 of both guards and clear of everybody (and of the doubters' sign: farther than SIGN_R from both, or beyond reach).
static func _look_spot(s: Dictionary) -> Vector2:
	var d: PrayersBoardDirector = s.d
	for r in range(1, 12):
		for a in 24:
			var at := d.door + Vector2.RIGHT.rotated(TAU * float(a) / 24.0) * float(r) * 0.5
			var ok := true
			for g in d.guards:
				ok = ok and g.ground_pos.distance_to(at) <= PrayersBoardDirector.LOOK_R - 0.5
			for p in d.doubters:
				ok = ok and p.ground_pos.distance_to(at) > PrayersBoardDirector.SIGN_R + 0.5
			if ok and _free(s, at, 2.5) and (s.crowd as Crowd)._grid.walkable(at):
				return at
	return Vector2.INF


## Both guards forget the watch for the night (a real Discord on each at his post): nobody sees the door.
static func _clear_door(s: Dictionary) -> void:
	var d: PrayersBoardDirector = s.d
	for g in d.guards:
		ClarityKit.apply(s, "confuse", g)
	_run(s, DT * 3.0)


static func _setup(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	t.check(d is PrayersBoardDirector and d.need == 3 and not d.one_at_a_time, "the board's director is PrayersBoardDirector, three must pray together")
	t.check(d.guards.size() == 2 and d.doubters.size() == 2 and d.afraid.size() == 2 and d.brothers.size() == 2, "two guards, two doubters, two afraid, two brothers")
	t.check(is_equal_approx(d.guards[0].ground_pos.distance_to(d.guards[1].ground_pos), PrayersBoardDirector.GUARD_GAP)
		and d.guards[0].ground_pos.distance_to(d.door) <= PrayersBoardDirector.GUARD_GAP, "the guards are posted GUARD_GAP apart by the door (%.2f)" % d.guards[0].ground_pos.distance_to(d.guards[1].ground_pos))
	var guards_ok := true
	for g in d.guards:
		guards_ok = guards_ok and g.mind == Person.Mind.DUTY and g.profile.faith == CitizenProfile.Faith.FAITHFUL and d.guard_watching(g) and g.answers_lure
	t.check(guards_ok and d.door_seen(), "the guards stand on duty from 0:00, Faithful, watching (the door is seen)")
	var doubters_ok := true
	for p in d.doubters:
		var gap := p.ground_pos.distance_to(d.door)
		doubters_ok = doubters_ok and gap >= PrayersBoardDirector.DOUBTER_NEAR.x and gap <= PrayersBoardDirector.DOUBTER_NEAR.y and p.profile.faith == CitizenProfile.Faith.GRIEVING
		for post in d.guard_posts:
			doubters_ok = doubters_ok and p.ground_pos.distance_to(post) >= PrayersBoardDirector.RING_R
	t.check(doubters_ok, "the doubters stand 3.5-5 from the door, outside every 3.0 ring")
	var pairs_ok := true
	for i in 2:
		pairs_ok = pairs_ok and absf(d.afraid[i].ground_pos.distance_to(d.brothers[i].ground_pos) - PrayersBoardDirector.PAIR_GAP) < 0.2 \
			and d.brothers[i].profile.faith == CitizenProfile.Faith.FAITHFUL and d.afraid[i].ground_pos.distance_to(d.poor_spot) < 12.0
	t.check(pairs_ok and d.afraid[0].ground_pos.distance_to(d.afraid[1].ground_pos) >= 6.0, "each afraid has his brother 3.0 away, in the south-west quarter, the pairs apart")
	var faithful := d.faithful.duplicate()
	var want: Array[Person] = []
	want.append_array(d.guards)
	want.append_array(d.brothers)
	var same := faithful.size() == want.size()
	for p in want:
		same = same and faithful.has(p)
	var poor: Array[Person] = []
	poor.append_array(d.doubters)
	poor.append_array(d.afraid)
	var same_poor := d.grieving.size() == poor.size()
	for p in poor:
		same_poor = same_poor and d.grieving.has(p)
	t.check(same and same_poor and d.venn == null, "faithful is the guards and the brothers; grieving is the doubters and the afraid; no Inquisitor")
	var states := _states(d)
	t.check(states == [Need.NEED, Need.NEED, Need.NEED, Need.NEED] and d.believers.is_empty(), "all four begin in need")
	t.check(_labels(d).has("WATCHING") and _labels(d).has("WANTS A SIGN") and _labels(d).has("DOOR - WATCHED"), "tags: the guards WATCHING, the doubters WANTS A SIGN, the door watched (%s)" % [_labels(d)])
	t.check(d.hint_phases() == PackedStringArray(["needs", "guarded", "waiting", "praying", "below", "report"]) and d.hint_phase() == "needs", "hint phases listed; the night begins in needs")
	_done(s)


## No walker schedule: with no cast nobody sets out for the well on his own for 30 s.
static func _still(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var before: Array[Vector2] = []
	for p in d.candidates():
		before.append(p.ground_pos)
	_run(s, 30.0)
	var moved := 0.0
	for i in 4:
		moved = maxf(moved, d.candidates()[i].ground_pos.distance_to(before[i]))
	t.check(_states(d) == [Need.NEED, Need.NEED, Need.NEED, Need.NEED] and moved < 1.5 and d.believers.is_empty() and d.inside().is_empty() and d.walker == null,
		"no walker schedule: 30 s with no cast and nobody stirs (moved at most %.2f)" % moved)
	t.check(d.reports_started == 0 and s.banners == ["THE POOR WAIT FOR A SIGN"], "and nothing is said but the opening line (%s)" % [s.banners])
	_done(s)


## A wonder within SIGN_R of a doubter, not touching him, answers him; a discord or a whisper on someone else does not; one that reaches him does not count for him.
static func _wonders(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var spot := _sign_spot(s)
	t.check(spot != Vector2.INF, "a sign spot exists (both doubters within sight, out of reach, out of the guards' look)")
	_cast(s, "discord", d.doubters[0].ground_pos + Vector2(0.0, -3.0))
	_run(s, 1.0)
	t.check(_states(d) == [Need.NEED, Need.NEED, Need.NEED, Need.NEED], "a Discord near him is no wonder")
	var other: Person = null
	for p in (s.crowd as Crowd).citizens:
		if not d.candidates().has(p) and not d.guards.has(p) and not d.brothers.has(p) and p.ground_pos.distance_to(d.doubters[0].ground_pos) < PrayersBoardDirector.SIGN_R and p.ground_pos.distance_to(d.doubters[0].ground_pos) > 1.5:
			other = p
			break
	t.check(other != null, "a bystander stands within sight of the first doubter")
	if other != null:
		_cast(s, "whisper", other.ground_pos, {"to": other.ground_pos + Vector2(2.0, 0.0), "target": other})
		_run(s, 1.0)
		t.check(d.state_of(d.doubters[0]) == Need.NEED, "a whisper on someone else is no wonder")
	_cast(s, "smite", spot)
	_run(s, 0.2)
	t.check(d.state_of(d.doubters[0]) == Need.NEED, "a bolt has not fallen yet: the wonder lands after its delay")
	_run(s, 0.4)
	t.check(d.state_of(d.doubters[0]) != Need.NEED and d.state_of(d.doubters[1]) != Need.NEED and s.banners.has(PrayersBoardDirector.SIGN_BANNER),
		"a Smite on a house within sight of both doubters answers both (%s)" % [_states(d)])
	t.check(d.look_left(d.guards[0]) <= 0.0 and d.look_left(d.guards[1]) <= 0.0, "a sign beyond the guards' LOOK_R makes them look at nothing")
	_done(s)
	# A wonder that reaches the doubter himself does not count for him (the other one, a few steps off, sees it).
	s = _world()
	d = s.d
	var near := d.doubters[0].ground_pos
	_cast(s, "blight", near)
	_run(s, 1.2)
	t.check(d.state_of(d.doubters[0]) == Need.NEED and d.state_of(d.doubters[1]) == Need.READY,
		"Blight on the doubter himself is no sign for him (the other doubter, 3 away, sees it): %s" % [_states(d)])
	_done(s)
	# A death is a wonder at the body.
	s = _world()
	d = s.d
	var victim: Person = null
	for p in (s.crowd as Crowd).citizens:
		if not d.candidates().has(p) and not d.guards.has(p) and not d.brothers.has(p) and p.ground_pos.distance_to(d.doubters[1].ground_pos) < 5.0 \
				and p.ground_pos.distance_to(d.doubters[1].ground_pos) > 1.0:
			victim = p
			break
	if victim != null:
		ClarityKit.apply(s, "kill", victim)
		_run(s, 0.3)
		t.check(d.state_of(d.doubters[1]) == Need.READY, "a death within sight is a sign for the doubter")
	_done(s)


## A wonder near a guard turns him away for LOOK seconds; a fire by the door keeps him turned while it burns; a gawker is not watching.
static func _looks(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var spot := _look_spot(s)
	t.check(spot != Vector2.INF, "a look spot exists (both guards within LOOK_R)")
	_cast(s, "smite", spot)
	_run(s, 0.5)
	t.check(not d.guard_watching(d.guards[0]) and not d.guard_watching(d.guards[1]) and not d.door_seen(), "a wonder near the guards: neither watches, the door is unseen")
	var left := d.look_left(d.guards[0])
	t.check(left > PrayersBoardDirector.LOOK - 1.0 and left <= PrayersBoardDirector.LOOK, "he looks LOOK seconds (%.1f left)" % left)
	t.check(_tag(d, "LOOKS AWAY 0:") != null and _tag(d, "DOOR - CLEAR") != null, "the tags say LOOKS AWAY 0:0x and the door clear (%s)" % [_labels(d)])
	_run(s, 4.0)
	t.check(d.look_left(d.guards[0]) < left - 3.5, "the look counts down")
	_run(s, 7.0)
	t.check(d.guard_watching(d.guards[0]) and d.guard_watching(d.guards[1]) and d.door_seen() and _labels(d).has("WATCHING"), "after LOOK seconds they watch again")
	_done(s)
	# A fire within FIRE_PULL of the door keeps him distracted while it burns.
	s = _world()
	d = s.d
	var house: Structure = null
	for st: Structure in (s.town as Town)._built:
		if st.kind == Structure.Kind.HOUSE and not st.destroyed and st != d.house and st.center().distance_to(d.door) <= FirstPrayersDirector.FIRE_PULL - 1.0 \
				and st.center().distance_to(d.door) > 3.0 and (house == null or st.center().distance_to(d.door) < house.center().distance_to(d.door)):
			house = st
	t.check(house != null, "a house stands within the fire's pull of the door")
	if house != null:
		ClarityKit.apply(s, "burn", house)
		_run(s, 1.0)
		t.check((s.crowd as Crowd).fires.fires.has(house) and not d.guard_watching(d.guards[0]) and not d.door_seen(), "a fire by the door: the guards are drawn, nobody watches")
		_run(s, PrayersBoardDirector.LOOK + 1.0)  # (the spark is a wonder too: his look has run out by now, the fire alone holds him)
		t.check(d.look_left(d.guards[0]) <= 0.0 and d._burning_near_door() != null and d.guard_distracted(d.guards[0]) and not d.door_seen(),
			"his look over, the burning house by the door still holds him")
	_done(s)
	# A brother never sees the door: with both guards looking away, one standing at the door does not make it seen.
	s = _world()
	d = s.d
	_cast(s, "smite", spot)
	Kit.arrive(d.brothers[0], d.door + Vector2(1.0, 1.0))
	_run(s, 0.6)
	t.check(not d.door_seen() and d.brothers[0].ground_pos.distance_to(d.door) < 3.0, "a brother at the door sees nothing of it: only the guards count")
	_done(s)
	# A guard drawn to a light (OBSERVE) is not watching.
	s = _world()
	d = s.d
	var g := d.guards[0]
	ClarityKit.apply(s, "lure", g)
	_run(s, 1.0)
	t.check(g.mind == Person.Mind.OBSERVE and not d.guard_watching(g) and d.guard_watching(d.guards[1]) and d.door_seen(),
		"a guard in OBSERVE is not watching; the other still sees the door")
	_done(s)


## The ready poor man: waits at the ring's edge while watched, goes down when no guard sees, prays PRAY s, waits below while one watches, comes up a Believer. No report.
static func _flow(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var sign_at := _sign_spot(s)
	var look_at := _look_spot(s)
	var phases := {}
	_cast(s, "smite", sign_at)
	_run(s, 0.6)
	phases[d.hint_phase()] = true
	var tag := _tag(d, "GOES TO THE WELL")
	t.check(d.state_of(d.doubters[0]) == Need.READY and tag != null and tag.edge, "answered, he goes to the well: tagged and pointed at from the edge")
	t.check(d.hint_phase() == "guarded", "ready and walking in under the guards' eyes: the phase is guarded (%s)" % d.hint_phase())
	_until(s, 20.0, func() -> bool: return d.state_of(d.doubters[0]) == Need.WAITING and d.state_of(d.doubters[1]) == Need.WAITING)
	phases[d.hint_phase()] = true
	t.check(d.state_of(d.doubters[0]) == Need.WAITING and d.state_of(d.doubters[1]) == Need.WAITING, "both wait at the ring's edge while a guard watches (%s)" % [_states(d)])
	for p in d.doubters:
		t.check(p.ground_pos.distance_to(d.door) <= PrayersBoardDirector.WAIT_R + 0.4 and p.ground_pos.distance_to(d.door) > MirasHouseDirector.DOOR_REACH + 1.0, "he stands at the ring's edge (%.2f)" % p.ground_pos.distance_to(d.door))
	t.check(_labels(d).has("WAITING") and d.hint_phase() == "waiting", "tagged WAITING; the phase is waiting")
	_run(s, 6.0)
	t.check(d.inside().is_empty() and d.reports_started == 0, "watched for 6 s more and still nobody goes in, nobody is reported")
	_cast(s, "smite", look_at)
	_until(s, 8.0, func() -> bool: return d.state_of(d.doubters[0]) == Need.PRAYING and d.state_of(d.doubters[1]) == Need.PRAYING)
	t.check(d.state_of(d.doubters[0]) == Need.PRAYING and d.state_of(d.doubters[1]) == Need.PRAYING, "the guards look away: both go down together (%s)" % [_states(d)])
	phases[d.hint_phase()] = true
	t.check(_tag(d, "PRAYING ") != null and d.hint_phase() == "praying", "the well says PRAYING n; the phase is praying")
	var secs := d.hint_seconds()
	t.check(secs > PrayersBoardDirector.PRAY - 3.0 and secs <= PrayersBoardDirector.PRAY, "hint_seconds gives the praying seconds (%.1f)" % secs)
	t.check(d.reports_started == 0 and d.believers.is_empty(), "nobody reported for any of it, none a Believer yet")
	_until(s, 30.0, func() -> bool: return d.state_of(d.doubters[0]) == Need.BELOW and d.state_of(d.doubters[1]) == Need.BELOW)
	phases[d.hint_phase()] = true
	t.check(d.state_of(d.doubters[0]) == Need.BELOW and d.state_of(d.doubters[1]) == Need.BELOW and d.believers.is_empty(),
		"PRAY seconds done and the guards watching again: they wait below (%s)" % [_states(d)])
	t.check(_tag(d, "PRAYED - WAITS BELOW") != null and d.hint_phase() == "below", "tagged PRAYED - WAITS BELOW; the phase is below")
	_run(s, 5.0)
	t.check(d.believers.is_empty() and d.inside().size() == 2 and d.reports_started == 0, "watched, they stay below")
	_cast(s, "smite", look_at)
	_run(s, 1.5)
	t.check(d.believers.size() == 2 and d.state_of(d.doubters[0]) == Need.BELIEVER and d.state_of(d.doubters[1]) == Need.BELIEVER and s.banners.has("2 BELIEVE"),
		"the guards look away: they come up Believers (%s)" % [_states(d)])
	t.check(d.reports_started == 0 and d.hint_phase() == "needs", "nobody saw them go in or come up: no report; the phase falls back to needs")
	t.check(phases.has("guarded") and phases.has("waiting") and phases.has("praying") and phases.has("below"), "the phases ran guarded, waiting, praying, below (%s)" % [phases.keys()])
	_done(s)
	# A report outranks everything (hint priority report > below > praying > waiting > guarded > needs).
	s = _world()
	d = s.d
	d._report(d.guards[0], d.temple_door)
	t.check(d.hint_phase() == "report" and _tag(d, "TO THE TEMPLE") != null, "a report running is the report phase, its runner tagged")
	_done(s)


## Each way of stopping the brother's watch answers his afraid; he walks to the well and keeps going.
static func _afraid_verbs(t) -> void:
	for verb: String in ["kill", "confuse", "lead", "banish", "scare"]:
		var s := _world()
		var d: PrayersBoardDirector = s.d
		var b := d.brothers[0]
		var start := d.afraid[0].ground_pos.distance_to(d.door)
		if verb == "lead":
			s["to"] = b.ground_pos + Vector2(-9.0, 0.0)
		ClarityKit.apply(s, verb, b)
		_run(s, 1.5)
		t.check(d.state_of(d.afraid[0]) in [Need.READY, Need.WAITING] and d.state_of(d.afraid[1]) == Need.NEED, "%s the brother: his afraid is answered, the other is not (%s)" % [verb, _states(d)])
		if verb == "kill" or verb == "banish":
			_run(s, 8.0)
			var gap := d.afraid[0].ground_pos.distance_to(d.door)
			t.check(gap < start - 3.0, "%s: he walks to the well and keeps going (%.1f -> %.1f)" % [verb, start, gap])
		_done(s)
	# Skylift (the real cast): the brother is set down outside the walls, his afraid is answered.
	var sk := _world()
	var dk: PrayersBoardDirector = sk.d
	var from := dk.brothers[0].ground_pos
	_cast(sk, "skylift", from, {"to": ClarityKit.outside_point(from)})
	_run(sk, 3.0)
	t.check(dk.state_of(dk.afraid[0]) in [Need.READY, Need.WAITING] and dk.state_of(dk.afraid[1]) == Need.NEED, "Skylift the brother out of the walls: his afraid is answered (%s)" % [_states(dk)])
	_done(sk)
	# Blight: the brother falls ill and is sent home to bed.
	var s := _world()
	var d: PrayersBoardDirector = s.d
	_cast(s, "blight", d.brothers[0].ground_pos)
	_run(s, 1.5)
	t.check(d.brothers[0].home_sick and d.state_of(d.afraid[0]) == Need.READY and d.state_of(d.afraid[1]) == Need.NEED, "Blight the brother: sick and sent home, his afraid is answered")
	_done(s)


## The brothers take their afraid to the Temple at SHEPHERD_AT; a watched afraid is taken in (LOST); breaking the watch mid-walk frees him.
static func _shepherding(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	_run(s, 59.0)
	var tag := _tag(d, "AFRAID - SHEPHERDED IN 0:0")
	t.check(tag != null and d.hint_seconds() > 0.0 and d.hint_seconds() <= 1.1, "the tag counts down to the set-off (%s, %.1f)" % [_labels(d), d.hint_seconds()])
	_run(s, 2.0)
	t.check(d.is_shepherded(0) and not d.is_shepherded(1) and _tag(d, "AFRAID - TAKEN TO THE TEMPLE") != null and s.banners.has("A BROTHER TAKES HIS OWN TO THE TEMPLE"),
		"at SHEPHERD_AT[0] the first brother leads his afraid off (%s)" % [_labels(d)])
	var spent := _until(s, 60.0, func() -> bool: return d.state_of(d.afraid[0]) == Need.LOST)
	t.check(d.state_of(d.afraid[0]) == Need.LOST and s.banners.has(PrayersBoardDirector.TAKEN_BANNER) and d.lost_reason() == "",
		"a still-watched afraid is taken to the Temple (LOST) after %.0f s; three can still pray" % spent)
	_until(s, 60.0, func() -> bool: return d.state_of(d.afraid[1]) == Need.LOST)
	t.check(d.state_of(d.afraid[1]) == Need.LOST and d.lost_reason() == PrayersBoardDirector.FEW_REASON,
		"the second goes at SHEPHERD_AT[1]: fewer than three remain (%s)" % d.lost_reason())
	_done(s)
	s = _world()
	d = s.d
	_run(s, 70.0)
	t.check(d.is_shepherded(0) and d.state_of(d.afraid[0]) == Need.NEED, "ten seconds into the walk he is still led")
	ClarityKit.apply(s, "kill", d.brothers[0])
	_run(s, 1.0)
	t.check(d.state_of(d.afraid[0]) in [Need.READY, Need.WAITING] and not d.is_shepherded(0), "the brother killed on the way: he is answered where he stands")
	_run(s, 40.0)
	t.check(d.state_of(d.afraid[0]) in [Need.WAITING, Need.READY, Need.PRAYING, Need.BELOW], "and he walks to the well, not the Temple (%s)" % [_states(d)])
	_done(s)


static func _brother_released(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	_run(s, 70.0)
	t.check(d.is_shepherded(0) and d.brothers[0].mind == Person.Mind.DUTY, "ten seconds into the walk the brother leads on duty")
	d._ready_set[d.afraid[0]] = true  # (answered by any cause: the state is what the brother reads)
	_run(s, 1.0)
	t.check(not d.is_shepherded(0) and d.brothers[0].mind != Person.Mind.DUTY, "his afraid answered, the brother stops leading and goes back to his day")
	_done(s)


## Confused at his post a guard forgets the watch for the night (T1-R2); out of the walls he is sent off; a Faithful held by a whisper is not on the watch.
static func _dreams(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var g := d.guards[0]
	ClarityKit.apply(s, "confuse", g)
	_run(s, 0.3)
	t.check(not d.guard_watching(g) and d._dreamt.has(g) and s.banners.has(MissionDirector.DREAMT % "GUARD") and d.guard_watching(d.guards[1]), "confused at his post: he thinks he dreamt it (the banner), the other still watches")
	_run(s, 25.0)
	var said := 0
	for b: String in s.banners:
		said += 1 if b == MissionDirector.DREAMT % "GUARD" else 0
	t.check(not d.guard_watching(g) and said == 1, "the confusion over he does not watch again, the banner said once (%d)" % said)
	_done(s)
	s = _world()
	d = s.d
	g = d.guards[1]
	var gone := []
	d.watcher_gone.connect(func(p: Person) -> void: gone.append(p))
	ClarityKit.apply(s, "banish", g)
	_run(s, 0.3)
	t.check(not d.guard_watching(g) and gone == [g] and d.guard_watching(d.guards[0]), "out of the walls a guard is sent off for the night (watcher_gone), the other still watches")
	_done(s)
	s = _world()
	d = s.d
	g = d.guards[1]
	s["to"] = g.ground_pos + Vector2(4.0, 3.0)
	ClarityKit.apply(s, "lead", g)
	_run(s, 0.5)
	t.check(not d.guard_watching(g) and d.guard_watching(d.guards[0]), "a guard led off his post (a whisper) does not watch")
	_done(s)
	s = _world()
	d = s.d
	g = d.guards[0]
	ClarityKit.apply(s, "scare", g)
	t.check(not d.guard_watching(g), "a frightened guard does not watch")
	var spent := _until(s, 60.0, func() -> bool: return d.guard_watching(g))
	t.check(d.guard_watching(g) and g.ground_pos.distance_to(d.post_of(g)) <= PrayersBoardDirector.POST_R, "a frightened guard is not lost for the night: back on his post and watching (%.0f s)" % spent)
	_done(s)


## A guard whose hold ends (a whisper, a lure) goes back to his post and watches again; so does a report's runner once his report is dropped.
static func _return(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var g := d.guards[1]
	s["to"] = g.ground_pos + Vector2(4.0, 3.0)
	ClarityKit.apply(s, "lead", g)
	_run(s, 0.5)
	t.check(not d.guard_watching(g), "a whispered guard is off the watch")
	var spent := _until(s, 60.0, func() -> bool: return d.guard_watching(g))
	t.check(d.guard_watching(g) and g.ground_pos.distance_to(d.post_of(g)) <= PrayersBoardDirector.POST_R, "the whisper over he goes back to his post and watches (%.0f s)" % spent)
	_done(s)
	s = _world()
	d = s.d
	g = d.guards[0]
	ClarityKit.apply(s, "lure", g)
	_run(s, 1.0)
	t.check(not d.guard_watching(g), "a lured guard is off the watch")
	spent = _until(s, 90.0, func() -> bool: return d.guard_watching(g))
	t.check(d.guard_watching(g) and g.ground_pos.distance_to(d.post_of(g)) <= PrayersBoardDirector.POST_R, "the light gone he goes back to his post and watches (%.0f s)" % spent)
	_done(s)
	s = _world()
	d = s.d
	var p := d.doubters[0]
	s["to"] = d.door
	ClarityKit.apply(s, "lead", p)
	_until(s, 25.0, func() -> bool: return d.reports_started > 0)
	var runner: Person = d.reports[0].carrier
	d.reports[0].drop()
	spent = _until(s, 90.0, func() -> bool: return d.guard_watching(runner))
	t.check(d.guard_watching(runner) and runner.ground_pos.distance_to(d.post_of(runner)) <= PrayersBoardDirector.POST_R, "a report dropped, his runner goes back to his post and watches (%.0f s)" % spent)
	_done(s)


## A lead (a whisper) of a poor man into a watched door: a report runs; delivered, the Gaze fills and Unseen is lost. Into an unseen door: he goes down, no report.
static func _lead(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var p := d.doubters[0]
	s["to"] = d.door
	ClarityKit.apply(s, "lead", p)
	var spent := _until(s, 25.0, func() -> bool: return d.reports_started > 0)
	t.check(d.reports_started == 1 and d.state_of(p) != Need.PRAYING and d.inside().is_empty(), "a lead into a watched door: he is turned away and a Faithful runs to the Temple (%.0f s)" % spent)
	t.check(d.hint_phase() == "report" and not d.unseen_lost(), "the report phase; Unseen is not lost until it is delivered")
	_until(s, 60.0, func() -> bool: return d.unseen_lost())
	t.check(d.unseen_lost() and d.gaze.is_full() and GazeObjective.new().check(s.rules) == Objective.Status.FAILED, "delivered: the Gaze is full, the Lantern looks (the night is lost), Unseen is lost")
	_done(s)
	# A man reported is not stuck: turned back, the report stopped and the door cleared, he goes down later.
	s = _world()
	d = s.d
	p = d.doubters[0]
	s["to"] = d.door
	ClarityKit.apply(s, "lead", p)
	_until(s, 25.0, func() -> bool: return d.reports_started > 0)
	var runner: Person = d.reports[0].carrier
	d.reports[0].drop()
	for g in d.guards:
		if g != runner:
			ClarityKit.apply(s, "confuse", g)
	d._dreamt[runner] = true  # (the reporter forgets the watch too: nobody sees the door)
	_until(s, 40.0, func() -> bool: return d.state_of(p) == Need.PRAYING)
	t.check(d.state_of(p) == Need.PRAYING and d.reports_started == 1, "reported once, then with the door unseen he goes down (%s, %d reports)" % [d.state_of(p), d.reports_started])
	_done(s)
	s = _world()
	d = s.d
	_clear_door(s)
	p = d.doubters[1]
	s["to"] = d.door
	ClarityKit.apply(s, "lead", p)
	spent = _until(s, 25.0, func() -> bool: return d.state_of(p) == Need.PRAYING)
	t.check(d.state_of(p) == Need.PRAYING and d.reports_started == 0 and not d.unseen_lost(), "the same lead into an unseen door: he goes down, no report (%.0f s)" % spent)
	_done(s)
	# A poor man who stops by himself to look at something by the door (no lure of the god's) is not brought: never reported.
	s = _world()
	d = s.d
	p = d.doubters[1]
	p.ground_pos = d._walkable(d.door + Vector2(0.0, 0.4))
	p.observe(d.door + Vector2(0.3, 0.0))
	t.check(p.mind == Person.Mind.OBSERVE and not p.lured() and not d._brought(p), "a gawker by the door, not lured: not brought (%s)" % p.mind)
	_run(s, 1.0)
	t.check(d.reports_started == 0 and d.state_of(p) != Need.PRAYING, "a gawker by the door is never reported, nor taken down (%d reports)" % d.reports_started)
	_done(s)


## The third Believer up wins; fewer than three that can pray loses; doing nothing loses.
static func _win_and_loss(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var obj := BelieversObjective.new()
	var sign_at := _sign_spot(s)
	_clear_door(s)
	_cast(s, "smite", sign_at)
	ClarityKit.apply(s, "kill", d.brothers[0])
	var spent := _until(s, 90.0, func() -> bool: return obj.check(s.rules) == Objective.Status.DONE)
	t.check(obj.check(s.rules) == Objective.Status.DONE and d.believers_outside() == 3 and s.banners.has("3 BELIEVE"), "the third Believer up wins the night (%.0f s, %s)" % [spent, _states(d)])
	t.check(d.reports_started == 0 and not d.unseen_lost(), "and nobody was ever reported")
	_done(s)
	s = _world()
	d = s.d
	obj = BelieversObjective.new()
	ClarityKit.apply(s, "kill", d.doubters[0])
	t.check(d.state_of(d.doubters[0]) == Need.LOST and d.lost_reason() == "" and obj.check(s.rules) == Objective.Status.PENDING, "three can still pray")
	ClarityKit.apply(s, "kill", d.doubters[1])
	t.check(d.lost_reason() == PrayersBoardDirector.FEW_REASON and obj.check(s.rules) == Objective.Status.FAILED and obj.reason == PrayersBoardDirector.FEW_REASON,
		"fewer than three can still pray: the night is lost with TOO FEW OF THE POOR REMAIN")
	_done(s)
	s = _world()
	d = s.d
	obj = BelieversObjective.new()
	var spent_nothing := _until(s, 200.0, func() -> bool: return obj.check(s.rules) != Objective.Status.PENDING)
	t.check(obj.check(s.rules) == Objective.Status.FAILED and spent_nothing > 80.0 and spent_nothing < 130.0,
		"doing nothing loses once the brothers have taken two (%.0f s)" % spent_nothing)
	_done(s)


## T1-R14 / P-V1..P-V4, what the variety leaves in this file (the placement of every layout and the doing-nothing sims are in test_first_prayers_variety.gd, a suite of its own):
## no line of text names a fixed place, the draws reach every choice and the gate's seeds give more than one layout, and the stream never moves the crowd.
static func _variety(t) -> void:
	_variety_text(t)
	_variety_draws(t)
	_variety_stream(t)


## No step or hint line names a fixed place (quarter, compass point) for what varies: only verbs, or the tour reads the drawn name.
static func _variety_text(t) -> void:
	var words := ["quarter", "south", "north", "west", "east", "either side", "behind"]
	var bad := []
	for key: String in PrayersText.LINES:
		for w in words:
			if String(PrayersText.LINES[key]).to_lower().contains(w):
				bad.append("%s:%s" % [key, w])
	for key: String in PrayersText.STEPS:
		for row: Dictionary in PrayersText.STEPS[key]:
			for w in words:
				if String(row.t).to_lower().contains(w):
					bad.append("%s:%s" % [row.t, w])
	var m := TierBook.board("first_prayers")
	for text in [m.goal, m.lose, " ".join(m.brief)]:
		for w in ["four", "two doubters"]:
			if String(text).to_lower().contains(w):
				bad.append("%s:%s" % [text, w])
	t.check(bad.is_empty(), "no step, hint, brief or goal line names a fixed place or number for what varies (%s)" % [bad])


## Thirty seeds reach every posts layout, quarter and doubter count; one seed draws one layout; the gate's seeds 1-3 give more than one layout.
static func _variety_draws(t) -> void:
	var seen := {"posts": {}, "quarter": {}, "n": {}}
	var gate := {}
	for seed_value in range(1, 31):
		var a := _draw(seed_value)
		t.check(a == _draw(seed_value), "seed %d draws the same layout twice" % seed_value)
		(seen.posts as Dictionary)[a[0]] = true
		(seen.quarter as Dictionary)[a[1]] = true
		(seen.n as Dictionary)[a[2]] = true
		if seed_value <= 3:
			gate[str(a)] = true
	t.check((seen.posts as Dictionary).size() == PrayersBoardDirector.POST_LAYOUTS.size() and (seen.quarter as Dictionary).size() == PrayersBoardDirector.QUARTERS.size() \
		and (seen.n as Dictionary).size() == PrayersBoardDirector.DOUBTER_CHOICES.size(), "thirty seeds reach every posts layout, quarter and doubter count")
	t.check(gate.size() >= 2, "the gate's seeds 1-3 give %d different layouts" % gate.size())


## What the director's own draw gives for `seed_value` (its _draw_variety on a stream seeded as NightVariety.of() seeds it).
static func _draw(seed_value: int) -> Array:
	var d: PrayersBoardDirector = TierBook.board("first_prayers").make_director()
	d.variety = NightVariety.seeded(seed_value, "first_prayers")
	d._draw_variety()
	return [d.post_layout, d.poor_quarter, d.doubter_count]


## The variety stream never moves the crowd's rng (drawn on its own); a town that set its own poor keeps its quarter and its plain posts; the single-star night
## (FirstPrayersDirector) has none of this and its poor stay in the south-west quarter.
static func _variety_stream(t) -> void:
	var s := _world([0, 1, 0])  # (drew the south-east quarter)
	var d: PrayersBoardDirector = s.d
	var crowd: Crowd = s.crowd
	var after_forced: int = crowd._rng.state
	d.variety = NightVariety.fixed([0, 0, 0])
	d._draw_variety()  # (a second draw on a built night: the town's own poor were noted before the first, so it picks again, not off its own earlier pick)
	t.check(d.poor_quarter == PrayersBoardDirector.QUARTERS[0].name and crowd._rng.state == after_forced, "a second draw reads the town's own poor, not its earlier pick, and leaves the crowd's rng alone")
	_done(s)
	# A full _begin with the stream the crowd's own seed gives leaves the crowd's rng where a forced layout does.
	var natural := ClarityKit.world(TierBook.board("first_prayers"))
	var forced := _world([2, 1, 1])
	t.check((natural.d as PrayersBoardDirector).variety != null and (natural.crowd as Crowd)._rng.state == (forced.crowd as Crowd)._rng.state,
		"after a full _begin the crowd's rng is the same with the seeded stream as with a forced layout")
	_done(natural)
	_done(forced)
	s = _world([1, 2, 1])
	d = s.d
	var mine: PrayersBoardDirector = TierBook.board("first_prayers").make_director()
	mine.poor_spot = Vector2(-19.75, -2.25)
	mine.poor_quarter = "west market's back lanes"
	mine.variety = NightVariety.fixed([1, 2, 1])
	mine.crowd = s.crowd
	mine._draw_variety()
	t.check(mine.poor_spot == Vector2(-19.75, -2.25) and mine.poor_quarter == "west market's back lanes" and mine.post_layout == PrayersBoardDirector.POST_LAYOUTS[0].name and mine.doubter_count == 3,
		"a town's own poor keep their quarter and the plain posts (the doubters still vary)")
	t.check(d.post_layout == PrayersBoardDirector.POST_LAYOUTS[1].name, "(the fixed picks drew the second layout on Aldermere)")
	_done(s)
	var single: FirstPrayersDirector = MissionBook.first_prayers().make_director()
	t.check(single.poor_spot == FirstPrayersDirector.POOR_SPOT and single.poor_quarter == FirstPrayersDirector.POOR_QUARTER and not ("variety" in single),
		"the single-star night keeps its south-west quarter and draws nothing")


## P-T6-D, the air Breathing Is Prohibited takes: nobody walks into it and nobody comes up into it. An answered poor man waits where he stands while the air is over the door (he is alive and
## outside it), a man who has prayed waits below until it lifts; both go on once it has.
static func _airless(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var sign_at := _sign_spot(s)
	_clear_door(s)
	t.check(not d.airless_door() and sign_at != Vector2.INF, "no air over the door at first")
	_cast(s, "smite", sign_at)
	_run(s, 0.8)
	t.check(d.state_of(d.doubters[0]) == Need.READY and d.state_of(d.doubters[1]) == Need.READY, "both doubters are answered and set out (%s)" % [_states(d)])
	_cast(s, "breath", d.door)
	_run(s, 0.3)
	t.check(d.airless_door(), "the breath is cast over the door: the air is over it (from the cast)")
	_run(s, 6.0)
	var held_ok := true
	for p in d.doubters:
		held_ok = held_ok and d.state_of(p) == Need.WAITING and p.is_alive() and p.ground_pos.distance_to(d.door) > BreathFx.RADIUS
	t.check(held_ok and d.inside().is_empty(), "they wait outside the air where they stood, alive (%s, %.1f and %.1f off the door)" % [_states(d), d.doubters[0].ground_pos.distance_to(d.door), d.doubters[1].ground_pos.distance_to(d.door)])
	_until(s, 8.0, func() -> bool: return not d.airless_door())
	t.check(not d.airless_door(), "the air lifts, and so does the hold")
	_until(s, 20.0, func() -> bool: return d.state_of(d.doubters[0]) == Need.PRAYING and d.state_of(d.doubters[1]) == Need.PRAYING)
	t.check(d.state_of(d.doubters[0]) == Need.PRAYING and d.state_of(d.doubters[1]) == Need.PRAYING and d.reports_started == 0, "then they go down and pray (%s)" % [_states(d)])
	_done(s)
	# A far breath (past the door's reach) holds nobody.
	s = _world()
	d = s.d
	_clear_door(s)
	_cast(s, "breath", d.door + Vector2(0.0, 12.0))
	_run(s, 0.3)
	t.check(not d.airless_door(), "an air well away from the door holds nobody")
	_done(s)
	# Those who have prayed wait below while the air is over the door, then come up Believers.
	s = _world()
	d = s.d
	sign_at = _sign_spot(s)
	_clear_door(s)
	_cast(s, "smite", sign_at)
	_until(s, 20.0, func() -> bool: return d.state_of(d.doubters[0]) == Need.PRAYING and d.state_of(d.doubters[1]) == Need.PRAYING)
	t.check(d.state_of(d.doubters[0]) == Need.PRAYING and d.state_of(d.doubters[1]) == Need.PRAYING, "both pray below")
	_run(s, d.praying_left() - 1.5)
	_cast(s, "breath", d.door + Vector2(0.0, 1.0))
	_run(s, 4.0)
	t.check(Need.BELOW in [d.state_of(d.doubters[0]), d.state_of(d.doubters[1])] and d.believers.is_empty() and d.airless_door() and d.reports_started == 0 and not d.door_seen(),
		"prayed, the door unseen but the air over it: the first waits below, nobody comes up (%s)" % [_states(d)])
	_until(s, 12.0, func() -> bool: return d.believers.size() == 2)
	t.check(d.believers.size() == 2 and d.doubters[0].is_alive() and d.doubters[1].is_alive() and not d.airless_door(), "the air lifted, they come up Believers, alive (%s)" % [_states(d)])
	_done(s)


## The off-board night is unchanged; the board builds the new director, one stretch, the texts, the Unseen reward.
static func _off_board(t) -> void:
	t.check(MissionBook.first_prayers().director == FirstPrayersDirector, "MissionBook.first_prayers() still builds FirstPrayersDirector")
	var m := TierBook.board("first_prayers")
	t.check(m.director == PrayersBoardDirector and is_equal_approx(m.stretch, 1.0) and m.make_director() is PrayersBoardDirector, "TierBook.board(first_prayers) builds PrayersBoardDirector at stretch 1.0")
	t.check(m.lantern == LanternWatch.KIND_GAZE and m.goal.begins_with("Answer three of the poor"), "the Gaze Lantern, the goal in verbs (%s)" % m.goal)
	var objs := m.make_objectives.call() as Array
	var kinds := []
	for o in objs:
		kinds.append(o.get_script())
	t.check(kinds == [GazeObjective, BelieversObjective], "the objectives are the Gaze and the Believers")
	var bonuses := m.bonuses()
	t.check(bonuses.size() == 1 and bonuses[0] is UnseenObjective, "the one bonus is the shared Unseen")
	for word in ["smite", "ember", "blight", "doom", "whisper", "discord", "skylift", "windfall", "breath", "noleave", "deathmark", "raise"]:
		t.check(not (m.goal + " " + m.lose + " " + " ".join(m.brief)).to_lower().contains(word), "the texts name no power (%s)" % word)
	var capital := TierBook.board("first_prayers@capital")
	t.check(capital == null or capital.director != null, "board() of the capital id: %s" % ("not served (null)" if capital == null else str(capital.director)))


# --- Tier 2 (Mission Cards §6.5): no shrine yet, a keeper raises one in secret, a patrol tears down a shrine it sees in use ---

## A Tier 2 night (TierBook.board at tier 2: ScaleBook's row tunes the director), the plain picks and spot set `set_i`.
static func _world2(set_i := 0, picks: Array = PLAIN) -> Dictionary:
	_fxs = []
	var all := picks.duplicate()
	all.append(set_i)
	return ClarityKit.world(TierBook.board("first_prayers", null, 2), null, func(d: MissionDirector, _r: Rules) -> void: (d as PrayersBoardDirector).variety = NightVariety.fixed(all))


## Runs a Tier 2 night until the keeper has raised the shrine (or `limit` seconds); the seconds it took.
static func _raised(s: Dictionary, limit := 60.0) -> float:
	var d: PrayersBoardDirector = s.d
	return _until(s, limit, func() -> bool: return d.shrine_up())


## Puts the first doubter below at the raised shrine (the god's work done by hand: answered, at the door, unseen) and runs till he prays.
static func _one_prays(s: Dictionary) -> Person:
	var d: PrayersBoardDirector = s.d
	var p: Person = d.doubters[0]
	if d.state_of(p) == Need.PRAYING:
		return p
	d._ready_set[p] = true
	d._set_down(p, d.door)
	p.go_duty(d.door)
	_until(s, 4.0, func() -> bool: return d.state_of(p) == Need.PRAYING)
	return p


## Sends patrol guard `g` (watching, on his beat) straight to the shrine's door: his beat's next point is it.
static func _send_patrol(d: PrayersBoardDirector, g: Person) -> void:
	d._leg[g] = d.beat.find(d.door) if d.beat.has(d.door) else 1
	d._dwell[g] = 0.0
	g.go_duty(d.beat_target(g))


## Tier 1 keeps its old well (Mission Cards §6.5): the knobs are Tier 1's, the shrine stands at the market from 0:00, two posted guards, no keeper.
static func _t1_shrine_unchanged(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	t.check(d.shrine_raised_at_start and d.shrine_patrol == 0 and d.rebuilds == 0 and d.need == FirstPrayersDirector.NEED and d.shrine_spots.is_empty(),
		"tier 1: the knobs are Tier 1's (raised at start, no patrol, no rebuild, need 3)")
	t.check(not d.tier2() and d.shrine_up() and d.house.center().distance_to(d.shrine_at) < 1.0 and d.keeper == null and d.guard_posts.size() == 2,
		"tier 1: the old well stands at the market from 0:00, two guards posted, no keeper (%s %s %.2f %s %d)" % [d.tier2(), d.shrine_up(),
			d.house.center().distance_to(d.shrine_at) if d.house != null else -1.0, d.keeper, d.guard_posts.size()])
	t.check(not _labels(d).has(PrayersBoardDirector.KEEPER_TAG) and _labels(d).has("OLD WELL SHRINE") and not d.patrol_near(), "tier 1: no keeper tag; the well is the OLD WELL SHRINE")
	t.check(ScaleBook.knobs(ScaleBook.profile("first_prayers", 1)).is_empty(), "tier 1: the profile row has no knobs")
	_done(s)
	# need is tuned-or-default: a tuned value survives _begin.
	var m := TierBook.board("first_prayers")
	m.tune = func(dd: MissionDirector) -> void: (dd as MirasHouseDirector).need = 2
	s = ClarityKit.world(m)
	t.check((s.d as PrayersBoardDirector).need == 2, "a tuned need survives _begin (tuned or default)")
	_done(s)


## Tier 2's knobs are the profile's.
static func _t2_knobs(t) -> void:
	var row := ScaleBook.profile("first_prayers", 2)
	t.check(row.get("shrine_raised_at_start") == false and int(row.get("shrine_patrol", 0)) == 2 and int(row.get("rebuilds", 0)) == 1
		and row.get("card_lines", []) == ["No shrine yet: raise one in secret", "Organized town · dawn 5:30"], "the tier 2 row: no shrine at start, a patrol of two, one rebuild, its card lines")
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	t.check(not d.shrine_raised_at_start and d.shrine_patrol == 2 and d.rebuilds == 1 and d.rebuilds_left == 1 and d.need == 3 and d.shrine_spots.size() == 3,
		"tier 2: the director's knobs are the row's (need stays 3, three spots drawn)")
	t.check(d.guards.size() == 2 and d.guard_posts.is_empty() and d.beat.size() == 4, "tier 2: two patrol guards on a beat of the old well and the three spots, no posts")
	_done(s)


static func _t2_no_shrine_at_start(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	t.check(d.tier2() and d.house == null and not d.shrine_up() and d.raise_due() and d.door == d.spot_doors[0], "tier 2: no shrine at 0:00; the door is the first hidden spot's")
	var tag := _tag(d, PrayersBoardDirector.KEEPER_TAG)
	t.check(d.keeper != null and tag != null and tag.edge and tag.color == LegendPanel.CHARGE, "the keeper is tagged KEEPER - DO NOT KILL, blue, pointed at from the edge")
	t.check(_tag(d, "THE SHRINE GOES HERE") != null and not _labels(d).has("OLD WELL SHRINE") and not _labels(d).has("DOOR - WATCHED"), "the spot is tagged, no well, no door")
	t.check(s.banners.has(PrayersBoardDirector.KEEPER_BANNER), "a banner says the keeper goes to raise it and not to kill him")
	var patrol_ok := true
	for g in d.guards:
		var gt := _tag(d, "PATROL")
		patrol_ok = patrol_ok and g.profile.faith == CitizenProfile.Faith.FAITHFUL and d.guard_watching(g) and gt != null and gt.edge
	t.check(patrol_ok, "the patrol is Faithful, keeps the watch on its beat, tagged PATROL and pointed at")
	# An answered poor man walks to the spot and waits: there is nothing to go down into yet.
	var p: Person = d.doubters[0]
	d._ready_set[p] = true
	_run(s, 6.0)
	t.check(d.inside().is_empty() and d.believers.is_empty() and d.state_of(p) in [Need.READY, Need.WAITING], "no shrine: nobody goes down (%s)" % [_states(d)])
	_done(s)


## Every drawn set of hidden spots is fair (§6.0): walkable, apart, a free ring round each door, burnable houses for a fire's cover, each spot a keeper's walk
## of at most KEEPER_WALK seconds from the old well, and away from every quarter the afraid may be drawn in.
static func _t2_spots(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	var grid: WalkGrid = (s.crowd as Crowd)._grid
	for k in PrayersBoardDirector.HIDDEN_SPOTS.size():
		var at: Vector2 = PrayersBoardDirector.HIDDEN_SPOTS[k]
		var c := d._walkable(at)
		var door := d._walkable(c + Vector2(0.0, 0.7))
		var road := d.road_len(d.market_door, door)
		var burn := 0
		for st in (s.env as EnvironmentField).near(door, PrayersBoardDirector.FIRE_PULL + 1.0):
			if not st.destroyed and st.role != &"decor" and FireManager.burns(st) and st.center().distance_to(door) >= 4.0 and st.center().distance_to(door) <= PrayersBoardDirector.FIRE_PULL:
				burn += 1
		var ring := 0
		for a in 24:
			ring += 1 if grid.walkable(door + Vector2.RIGHT.rotated(TAU * float(a) / 24.0) * PrayersBoardDirector.WAIT_R) else 0
		var quarters_far := true
		for q: Dictionary in PrayersBoardDirector.QUARTERS:
			quarters_far = quarters_far and door.distance_to(q.spot as Vector2) >= 7.0
		t.check(c.distance_to(at) < 0.6 and road / Person.PANIC_SPEED <= PrayersBoardDirector.KEEPER_WALK * 0.8 and burn >= 3 and ring >= 10 and quarters_far
			and door.distance_to(d.market_door) >= 8.0 and door.distance_to(d.temple_door) >= 9.0,
			"hidden spot %d fair: walk %.0f s, %d houses to burn, ring %d/24, quarters far %s, %.1f off the well, %.1f off the Temple" % [k, road / Person.PANIC_SPEED, burn, ring, quarters_far,
				door.distance_to(d.market_door), door.distance_to(d.temple_door)])
	for set_v: Array in PrayersBoardDirector.SPOT_SETS:
		var apart := true
		for i in set_v.size():
			for j in range(i + 1, set_v.size()):
				apart = apart and (PrayersBoardDirector.HIDDEN_SPOTS[set_v[i]] as Vector2).distance_to(PrayersBoardDirector.HIDDEN_SPOTS[set_v[j]]) >= 8.0
		t.check(set_v.size() == 3 and apart, "spot set %s: three spots, each 8 or more apart" % [set_v])
	_done(s)
	var seen := {}
	for seed_value in [1, 2, 3, 4, 5, 6]:
		var v := NightVariety.seeded(seed_value, "first_prayers")
		for k in 3:
			v.pick([0, 1, 2])
		seen[PrayersBoardDirector.SPOT_SETS.find(v.pick(PrayersBoardDirector.SPOT_SETS))] = true
	t.check(seen.size() >= 2, "the seeds draw more than one spot set (%s)" % [seen.keys()])


static func _t2_keeper_raises_within_50s(t) -> void:
	for set_i in PrayersBoardDirector.SPOT_SETS.size():
		var s := _world2(set_i)
		var d: PrayersBoardDirector = s.d
		var arrived := _until(s, 40.0, func() -> bool: return d.keeper.ground_pos.distance_to(d.door) <= PrayersBoardDirector.RAISE_REACH)
		var spent := arrived + _raised(s, 30.0)
		t.check(d.shrine_up() and arrived <= PrayersBoardDirector.KEEPER_WALK and spent <= 50.0 and spent - arrived <= 20.5 and s.banners.has(PrayersBoardDirector.RAISED_BANNER),
			"set %d: the keeper walks %.1f s (<= 30) and the shrine stands at %.1f s (<= 50), raised in %.1f s (<= 20)" % [set_i, arrived, spent, spent - arrived])
		t.check(d.house.center().distance_to(d.spot_centres[0]) < 0.05 and d.door.distance_to(d.spot_doors[0]) < 0.05 and _labels(d).has("SECRET SHRINE"), "set %d: it stands at the first spot, tagged" % set_i)
		_run(s, 25.0)
		t.check(d.keeper.ground_pos.distance_to(d.keeper_home()) < 1.5, "set %d: the keeper goes home to the old well (%.1f off)" % [set_i, d.keeper.ground_pos.distance_to(d.keeper_home())])
		_done(s)


static func _t2_seen_worship_tears_down(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	_raised(s)
	var first := d.door
	var p := _one_prays(s)
	t.check(d.state_of(p) == Need.PRAYING and d.in_use(), "a poor man prays at the raised shrine (%s)" % [_states(d)])
	var g: Person = d.guards[0]
	_send_patrol(d, g)
	var warned := _until(s, 40.0, func() -> bool: return s.banners.has(PrayersBoardDirector.NEAR_BANNER))
	t.check(s.banners.has(PrayersBoardDirector.NEAR_BANNER) and d.shrine_up() and d.patrol_eta(g) > 0.0, "a banner warns as the patrol nears the shrine in use, before he sees it (%.1f s, eta %.1f)" % [warned, d.patrol_eta(g)])
	_until(s, 30.0, func() -> bool: return not d.shrine_up())
	t.check(not d.shrine_up() and d.torn == 1 and s.banners.has(PrayersBoardDirector.SEES_BANNER) and s.banners.has(PrayersBoardDirector.TORN_BANNER), "the patrol sees worship and tears the shrine down (seen first, then torn)")
	t.check(not p.inside and d.state_of(p) == Need.READY and d.believers.is_empty() and d.lost_reason() == "", "the one praying runs out unconverted, still answered; the night goes on")
	t.check(d.rebuilds_left == 0 and d.spot_i == 1 and d.door == d.spot_doors[1] and d.door.distance_to(first) > 4.0 and s.banners.has(PrayersBoardDirector.AGAIN_BANNER),
		"the keeper goes to raise it again at the next spot")
	_done(s)
	# Not in use: the patrol passes the shrine and leaves it be.
	s = _world2()
	d = s.d
	_raised(s)
	_send_patrol(d, d.guards[0])
	_until(s, 30.0, func() -> bool: return d.guards[0].ground_pos.distance_to(d.door) <= 1.0)
	_run(s, 5.0)
	t.check(d.shrine_up() and d.torn == 0, "a patrol passing an empty shrine leaves it standing")
	_done(s)
	# A wonder that turns him away keeps it standing.
	s = _world2()
	d = s.d
	_raised(s)
	_one_prays(s)
	g = d.guards[0]
	_send_patrol(d, g)
	_until(s, 40.0, func() -> bool: return d.patrol_eta(g) <= 2.0)
	d._look_until[g] = d._t + PrayersBoardDirector.LOOK
	_run(s, 6.0)
	t.check(d.shrine_up() and d.torn == 0 and not d.guard_watching(g), "a patrol guard who looks away does not see it (%s)" % _guard_line(d, g))
	_done(s)


static func _guard_line(d: PrayersBoardDirector, g: Person) -> String:
	return "%s at %.1f off the door, mind %d" % [d._guard_label(g), g.ground_pos.distance_to(d.door), g.mind]


static func _t2_one_rebuild(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	_raised(s)
	var first := d.house
	_one_prays(s)
	_send_patrol(d, d.guards[0])
	_until(s, 40.0, func() -> bool: return d.torn == 1)
	t.check(d.torn == 1 and first.destroyed, "torn down once")
	var spent := _raised(s, 60.0)
	t.check(d.shrine_up() and d.house != first and d.house.center().distance_to(d.spot_centres[1]) < 0.05 and spent <= 50.0,
		"the keeper raises it once more at the next spot (%.1f s)" % spent)
	t.check(d.last_shrine() and d.lost_reason() == "", "that is the last: no rebuild is left, and the night goes on")
	_done(s)


static func _t2_second_teardown_loses_warned(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	var obj := BelieversObjective.new()
	_raised(s)
	_one_prays(s)
	_send_patrol(d, d.guards[0])
	_until(s, 40.0, func() -> bool: return d.torn == 1)
	_raised(s, 60.0)
	_run(s, 3.0)
	_one_prays(s)
	var g: Person = d.guards[1]
	_send_patrol(d, g)
	var threat := {}
	var warned := false
	for i in 80:
		_run(s, 0.5)
		if d.shrine_up() and s.banners.has(PrayersBoardDirector.LAST_BANNER) and threat.is_empty():
			warned = true
			threat = d.threat()
		if not d.shrine_up():
			break
	t.check(warned and String(threat.get("title", "")) == "THE PATROL TEARS DOWN THE SHRINE", "the last shrine: a banner and the loss warning before the patrol sees it (%s)" % [threat])
	t.check(d.torn == 2 and d.lost_reason() == PrayersBoardDirector.TORN_REASON and obj.check(s.rules) == Objective.Status.FAILED and obj.reason == PrayersBoardDirector.TORN_REASON,
		"a second tear-down loses the night: %s" % d.lost_reason())
	_done(s)


static func _t2_keeper_death_loses_warned(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	var obj := BelieversObjective.new()
	_run(s, 2.0)
	t.check(d.why_not("doom", d.keeper.ground_pos) == PrayersBoardDirector.WHY_KEEPER, "a kill aimed at the keeper is warned before it is cast (%s)" % d.why_not("doom", d.keeper.ground_pos))
	t.check(_tag(d, PrayersBoardDirector.KEEPER_TAG) != null, "he is tagged DO NOT KILL")
	ClarityKit.apply(s, "kill", d.keeper)
	_run(s, 0.5)
	t.check(d.lost_reason() == PrayersBoardDirector.KEEPER_REASON and obj.check(s.rules) == Objective.Status.FAILED and s.banners.has(PrayersBoardDirector.KEEPER_REASON),
		"the keeper killed before raising loses the night: %s" % d.lost_reason())
	_done(s)
	# After the raise his death alone loses nothing, but the next tear-down then has no keeper: it is the last.
	s = _world2()
	d = s.d
	_raised(s)
	ClarityKit.apply(s, "kill", d.keeper)
	_run(s, 1.0)
	t.check(d.lost_reason() == "" and d.last_shrine(), "the keeper dead after the raise: the night goes on, the shrine is the last")
	_done(s)


static func _t2_nothing_loses(t) -> void:
	for picks: Array in [PLAIN, [0, 0, 1]]:
		var s := _world2(0, picks)
		var d: PrayersBoardDirector = s.d
		var obj := BelieversObjective.new()
		var spent := _until(s, 340.0, func() -> bool: return obj.check(s.rules) != Objective.Status.PENDING)
		t.check(obj.check(s.rules) == Objective.Status.FAILED and d.believers.is_empty(), "tier 2, %d doubters: doing nothing loses (%.0f s, %s)" % [d.doubter_count, spent, obj.reason])
		_done(s)


## Review fix 1: a Tier 2 night reads its own phases, lines and steps -- the keeper, the shrine, the patrol -- and never the well; each line names verbs of three
## playstyles, fits the plate, names only colours the night draws and no power; each phase has a step of at most MAX_LABEL characters. Tier 1 keeps its own.
static func _t2_text(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	var def := TierBook.board("first_prayers", null, 2)
	var list := MissionSteps.night_steps(def)
	t.check(list == PrayersText.STEPS["first_prayers.board_t2"] and MissionSteps.night_steps(TierBook.board("first_prayers")) == PrayersText.STEPS["first_prayers.board"],
		"a Tier 2 night reads the board_t2 steps; Tier 1 its own six")
	t.check(d.hint_phases() == PackedStringArray(PrayersBoardDirector.PHASES_T2) and d.hint_phase() == "t2_needs", "Tier 2's phases; the night opens in t2_needs")
	var bad := PackedStringArray()
	for ph: String in d.hint_phases():
		var i := MissionSteps.index_for(list, ph)
		var line := MissionHints.line("first_prayers", ph, true)
		var step := String(list[i]["t"]) if i >= 0 else ""
		if i < 0 or not list[i].has("ph") or not (list[i]["ph"] as Array).has(ph):
			bad.append("%s: no step" % ph)
		if step.length() > MissionSteps.MAX_LABEL:
			bad.append("%s: step too long" % ph)
		if line == "" or line != String(PrayersText.LINES.get("first_prayers." + ph, "~")):
			bad.append("%s: no line of its own" % ph)
		if MissionPlaystyles.in_text(line).size() < MissionPlaystyles.MIN_STYLES:
			bad.append("%s: %s" % [ph, MissionPlaystyles.in_text(line)])
		if UiTheme.wrap(MissionHints.filled(line, 20.0), Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			bad.append("%s: does not fit" % ph)
		for text in [line, step]:
			if text.to_lower().contains("well") or text.to_lower().contains("guards"):
				bad.append("%s: names the Tier 1 layout (%s)" % [ph, text])
			for p: Dictionary in PowerBook.POWERS:
				if text.to_lower().contains(String(p.get("name", "~")).to_lower()):
					bad.append("%s: names %s" % [ph, p.name])
			ClarityKit.colours_ok(t, d, text, "first_prayers t2/%s" % ph)
	t.check(bad.is_empty(), "every Tier 2 phase has a step and a line of its own, three playstyles, fitting, no well, no power (%s)" % [bad])
	# The phases as the night runs: the keeper while the answered wait for the shrine, then waiting, praying, the patrol.
	var p: Person = d.doubters[0]
	d._ready_set[p] = true
	_run(s, 1.0)
	t.check(d.hint_phase() == "t2_keeper" and not MissionHints.line("first_prayers", d.hint_phase(), true).to_lower().contains("well"), "answered, no shrine yet: t2_keeper (%s)" % d.hint_phase())
	_raised(s)
	_one_prays(s)
	t.check(d.hint_phase() in ["t2_praying", "t2_patrol"], "one prays: t2_praying (%s)" % d.hint_phase())
	_send_patrol(d, d.guards[0])
	_until(s, 40.0, func() -> bool: return d.hint_phase() == "t2_patrol" or not d.shrine_up())
	t.check(d.hint_phase() == "t2_patrol" and d.shrine_up(), "a patrol nears the shrine in use: t2_patrol, before it falls")
	_done(s)


## Review fix 1: a raised Tier 2 shrine destroyed (fire) is a tear-down: the keeper raises it again at the next spot; the second loses, warned and named.
static func _t2_fire_is_a_teardown(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	var obj := BelieversObjective.new()
	_raised(s)
	t.check(d.why_not("ember", d.house.center()) == PrayersBoardDirector.WHY_SHRINE_BURNS, "a burn aimed at the shrine is warned (%s)" % d.why_not("ember", d.house.center()))
	var p := _one_prays(s)
	var first := d.house
	first.destroy(first.center(), &"fire")
	_run(s, 0.5)
	t.check(d.torn == 1 and d.house == null and not d.burning and d.spot_i == 1 and s.banners.has(PrayersBoardDirector.BURNED_BANNER) and s.banners.has(PrayersBoardDirector.AGAIN_BANNER)
		and d.lost_reason() == "" and not p.inside and d.state_of(p) == Need.READY, "burned once: a tear-down, those below out and still answered, the keeper goes to raise it again")
	_raised(s, 60.0)
	t.check(d.shrine_up() and d.house != first, "the keeper raises it at the next spot")
	d.house.destroy(d.house.center(), &"fire")
	_run(s, 0.5)
	t.check(d.lost_reason() == PrayersBoardDirector.TORN_REASON and obj.check(s.rules) == Objective.Status.FAILED, "burned again: the night is lost, named (%s)" % d.lost_reason())
	_done(s)
	# Tier 1's well is unchanged by it: a burned old well closes the shrine as before.
	s = _world()
	d = s.d
	d.house.destroy(d.house.center(), &"fire")
	_run(s, 0.5)
	t.check(d.burning and d.torn == 0 and d.lost_reason() == "", "tier 1: a destroyed well closes the shrine as before (no tear-down)")
	_done(s)


## Review fix 1: the keeper's warning covers an area kill's whole radius, not only a cast on him; and patrol_eta is cached (4 Hz).
static func _t2_keeper_area_warned(t) -> void:
	var s := _world2()
	var d: PrayersBoardDirector = s.d
	_run(s, 1.0)
	var r := float(Targeting.area_at("doom", 1).get("r", 0.0))
	var at := d.keeper.ground_pos + Vector2(r * 0.7, 0.0)
	t.check(r > 0.0 and d.why_not("doom", at) == PrayersBoardDirector.WHY_KEEPER, "a kill landing %.2f off the keeper (inside its %.2f reach) is warned (%s)" % [r * 0.7, r, d.why_not("doom", at)])
	t.check(d.why_not("doom", d.keeper.ground_pos + Vector2(r + 3.0, 0.0)) != PrayersBoardDirector.WHY_KEEPER, "one well outside its reach is not")
	_raised(s)
	_one_prays(s)
	var g: Person = d.guards[0]
	_send_patrol(d, g)
	var e1 := d.patrol_eta(g)
	var e2 := d.patrol_eta(g)
	t.check(is_equal_approx(e1, e2) and d._eta_cache.has(g), "patrol_eta is cached between looks (%.2f, %.2f)" % [e1, e2])
	_done(s)

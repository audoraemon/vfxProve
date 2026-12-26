class_name MarketPanicDirector
extends FestivalDirector
## Market Panic (v0.11 M3, Tier 2, mission spec §2; Break, generalised from the Festival): a night fair at the north-east fountain
## (TownLayout.FOUNTAINS[1]). Four crowds of WAVE lay citizens come to it -- the first, the WAVE nearest the fountain, at the
## start; the others from SOURCES[1..3] at WAVE_AT[1..3], or CHAIN after the crowd before is scattered (WAVE_NEED of it gone:
## broken, dead or out of the town), whichever is sooner -- each bound for a spot within FAIR_R of the fountain. Every crowd's
## people are appointed when the night begins and the ones still to come wait on duty round their source, so the town's regroup and
## evacuation (a loud cast, a seen kill) cannot empty a later crowd. They are goers from the start, as the Festival's are: one
## killed while he waits counts toward the need, and a crowd wholly gone before its time is scattered and its chain moves on; but
## while he waits he is held, and no fright or loud cast's danger breaks him (_may_break()). Each walks in on duty, and once there
## holds to the fair on duty at his spot, so the town's regroup and evacuation pass him by (the final review: one whispered or sent
## running as it evacuates is kept from its flight), until he breaks or the market closes. WARDENS wardens -- watchmen at posts
## evenly round the fountain -- keep it: on guard (alive, out of doors, at his post, calm) a warden is fearless and steadies every
## goer within WARD_R: they are held fearless too and _may_break() says no, so a fright breaks none of them; a death still counts.
## A warden off his post goes back RETURN_AFTER after he left, once calm; a fallen one is replaced RELIEF_AFTER after he fell
## (Spoiled Harvest's rule, copied with its numbers: Decision 16). Breaking FAIR_NEED of the goers by the Festival's rule wins
## (FestivalObjective); the guard closing the market at MARKET_CLOSE loses (EventObjective). No Mayor, no address; one bonfire by
## the fountain.

## One warden's post (v0.11 M3): a plain record, so the director holds no cycle.
class Ward:
	extends RefCounted
	## The warden, held as a Variant and read only through MissionDirector._alive(): he may be a body freed after his death fade.
	var man: Variant = null
	## Where he stands, beside the fountain.
	var post := Vector2.INF
	## Seconds since he was last on guard (alive but frightened, held or away).
	var away := 0.0
	## Seconds since he fell (a relief is sent RELIEF_AFTER after).
	var fallen := 0.0


## The fair's heart, the north-east fountain (v0.11 M3, Decision 13).
const HEART := Vector2(11.4, -10.0)
## Where each crowd comes from, and the tour's words for it (v0.11 M3, Decision 14): the quarter round the fair, the cathedral's
## street by the market's north-east corner, the workshops and the smithy, and the east tavern (Task 3's fix round: a fourth).
const SOURCES := [Vector2(11.4, -10.0), Vector2(4.5, -4.0), Vector2(12.0, 1.0), Vector2(8.75, 2.75)]
const SOURCE_NAMES := ["the north-east quarter", "the cathedral's street", "the workshops", "the east tavern"]
## Mission spec §2's numbers, tuned by Task 3's gate (v0.11 M3; see the spec). A crowd's size and how many of it scatter it (all of
## it: the next crowd comes CHAIN after the last of the one before is gone); how many must break in all; when each crowd sets out
## at the latest; how long after one is scattered the next sets out at the latest; how many wardens, and how far each steadies.
const WAVE := 11
const WAVE_NEED := 11
const FAIR_NEED := 36
const WAVE_AT := [0.0, 75.0, 150.0, 220.0]
const CHAIN := 45.0
const WARDENS := 3
const WARD_R := 5.5
## How far round the fountain the goers spread (v0.11 M3, Decision 13): one Heaven Splitter cannot take a whole crowd.
const FAIR_R := 5.5
## The wardens' posts lie this far from the fountain's centre, evenly round it -- three: 2.6 apart, more than one Silent Doom
## takes (v0.11 M3).
const WARD_SIDE := 1.5
## When the guard closes the market (v0.11 M3, Decision 17), in the timeline's seconds.
const MARKET_CLOSE := 300.0
## How many of the lay citizens nearest a post are tried, nearest first, for a relief with a way to it (v0.11 M3).
const RELIEF_PICKS := 12
## A crowd still to come waits on duty on a sunflower of spots round its source: the `k`th lies WAIT_STEP * sqrt(k + 1) from it
## (v0.11 M3), a disk about 2.5 across for eleven.
const WAIT_STEP := 0.75
## Where the bonfire burns, from the fountain (v0.11 M3, Decision 18).
const BONFIRE_OFF := Vector2(-1.6, 1.2)
## Seconds between looks at the goers; how near his spot a goer counts as arrived (v0.11 M3).
const TICK := 0.5
const ARRIVE := 0.6
## Where the camera rests (v0.11 M3, Decision 30): the fountain at the centre, the cathedral's street at the left below the HUD
## stack, the workshops at the bottom.
const CAMERA_AT := Vector2(10.0, -8.0)
## The map tags' colours (v0.11 M3): a warden red, the next crowd's source orange (the fair and its goers keep the Festival's gold).
const MARK_WARDEN := Color("c8342a")
const MARK_NEXT := Color("ff9a3a")
## Mission Talk: the moments and roles talk_cast() answers with (PanicScenes' words use them).
const TALK_MOMENTS: Array[StringName] = [&"fair", &"warden", &"waiting", &"on_way", &"more_come", &"some_ran", &"warden_gone",
	&"no_warden", &"relief"]
const TALK_ROLES: Array[StringName] = [&"goer", &"warden", &"waiting", &"fairgoer", &"newwarden"]
## How many of the goers broken or dead the talk calls `some_ran`.
const TALK_SOME := 4

## The names a town's overrides may set (Overrides, v0.12): the town vars below, each seeded from its const; setup reads them and never assigns them.
const TOWN_VARS := ["heart", "sources", "source_names", "wave_at"]

## This town's fair (town vars; Aldermere's consts): its heart, where each crowd comes from, the tour's words for each source, and the second each
## crowd sets out at the latest. The four lists are paired by index and must be the same length.
var heart: Vector2 = HEART
var sources: Array = SOURCES
var source_names: Array = SOURCE_NAMES
var wave_at: Array = WAVE_AT

## Each crowd's people, appointed as the night begins and in the order of their crowds' set-out (v0.11 M3; Variants: any may be a
## body freed after its death fade). The ones of a crowd not yet set out wait on duty at their stands (is_waiting()).
var waves: Array = []
## The second each crowd set out, and was scattered; -1 until then (v0.11 M3).
var wave_out: Array[float] = []
var scattered_at: Array[float] = []
## The wardens' posts (v0.11 M3).
var wards: Array[Ward] = []
## A goer's instance id -> his spot at the fair; -> true once he has arrived there (v0.11 M3).
var _spots := {}
var _arrived := {}
## The instance id of each person waiting for his crowd to set out -> his stand round its source (v0.11 M3).
var _stands := {}
## Seconds into the night, and to the next look (v0.11 M3).
var _clock := 0.0
var _tick_in := 0.0
## The fair's talking groups: where each goer stands and when a group strolls on (fair life, 2026-11-20).
var life: FairLife
## Only the talk reads these: each ward's first warden (his instance id, 0 for none), the ids of the goers who have been at the fair, and the
## streets (the fair's and the sources') where those who talk of it afterwards stand.
var _talk_first: Array[int] = []
var _talk_been := {}
var _talk_streets: Array[Vector2] = []


## The night's setup (v0.11 M3): no Mayor, one bonfire, the need; the wardens set down at their posts; then the Festival's own
## setup, which sends the first crowd (_gather()) and adds the crowds' and the close's events (_add_events()).
func _begin() -> void:
	has_mayor = false
	need = FAIR_NEED
	life = FairLife.new(hash(crowd._rng.seed) ^ 0x7A1E, heart, FAIR_R, _reaches, _walkable)
	fire_spots = [_walkable(heart + BONFIRE_OFF)]
	for i in sources.size():
		waves.append([])
		wave_out.append(-1.0)
		scattered_at.append(-1.0)
	for k in WARDENS:
		var w := Ward.new()
		w.post = _ring_spot(heart, WARD_SIDE, k, WARDENS)
		var crew := _lay_near(w.post, 1, _busy())
		if not crew.is_empty():
			_make_warden(w, crew[0])
			_set_down(crew[0], w.post)
		wards.append(w)
		_talk_first.append(0 if w.man == null else (w.man as Person).get_instance_id())
	for i in sources.size():
		_appoint(i)
		_talk_streets.append(_walkable(sources[i]))
	super()
	rules.banner.emit("THE NIGHT FAIR")


## The first crowd walks in at once (v0.11 M3): the Festival's own gathering, replaced.
func _gather() -> void:
	_send_wave(0)


## The crowds still to come and the market's close (v0.11 M3, Decisions 14, 17): the Festival's events, replaced.
func _add_events() -> void:
	for i in range(1, sources.size()):
		timeline.add(float(wave_at[i]), "crowd_%d" % i, "More come to the fair", _send_wave.bind(i),
			func() -> bool: return wave_out[i] < 0.0)
	timeline.add(MARKET_CLOSE, "close", "The guard closes the market", _close)


func _close() -> void:
	_sound(&"msn_shut", heart)
	life.close()  # the market is shut: no more talk, and no late goer joins a group
	for v: Variant in goers:
		if is_instance_valid(v):
			(v as Person).chat_at = Vector2.INF


## Crowd `i` is appointed as the night begins (v0.11 M3, Decision 14 and Task 3's fix rounds): the WAVE lay citizens nearest its
## source who are calm or regrouping, with a way to it, none at work for the fair. They are its goers from now on (counted as the
## Festival counts its crowd). Those of a crowd still to come go to their stands round the source and wait there on duty (the
## town's regroup and evacuation pass the ones on duty by).
func _appoint(i: int) -> void:
	var k := 0
	for p in _lay_near(sources[i], crowd.citizens.size(), _busy()):
		if k >= WAVE:
			break
		if not p.mind in WarningDirector.RESUMABLE or not _reaches(p, _walkable(sources[i])):
			continue
		goers.append(p)
		(waves[i] as Array).append(p)
		if i > 0:
			var stand := _walkable(sources[i] + Vector2.from_angle(float(k) * 2.4) * (WAIT_STEP * sqrt(float(k + 1))))
			_stands[p.get_instance_id()] = stand
			p.go_duty(stand)
		k += 1


## Crowd `i` sets out (v0.11 M3, Decision 14): its people who still stand, out of doors, unbroken, and on duty or calm, each walking
## on duty to his spot within FAIR_R of the fountain (the final review: so the town's regroup and evacuation pass the walkers by, as
## they pass the waiting and the arrived). Once only. Their waiting ends -- a fright can take them now -- for those indoors too; one
## who cannot be sent now (indoors, whispered, confused) is sent once he is out and on his feet (_hold_fair()).
func _send_wave(i: int) -> void:
	if wave_out[i] >= 0.0:
		return
	wave_out[i] = _clock
	if i > 0:
		_sound(&"msn_gather", _walkable(sources[i]))
	var out: Array = []
	for v: Variant in waves[i]:
		if is_instance_valid(v):
			_stands.erase((v as Person).get_instance_id())
		if not _alive(v) or (v as Person).inside:
			continue
		var p := v as Person
		if _broke.has(p) or (p.mind != Person.Mind.DUTY and not p.mind in WarningDirector.RESUMABLE):
			continue
		if p.fearless_left <= HarvestDirector.HOLD_POST:
			p.fearless_left = 0.0
		out.append(p)
	life.form(out)  # talking groups, spots drawn from the fair's own stream
	for p: Person in out:
		_to_fair(p)


## Goer `p` walks on duty to his spot at the fair (v0.11 M3 final review): his place in a talking group (FairLife); one sent late,
## who was in no group when his crowd set out, joins the nearest group with room.
func _to_fair(p: Person) -> void:
	var id := p.get_instance_id()
	if not _spots.has(id):
		if life.spot_of(p) == Vector2.INF:
			_apply(life.join(p), p)
		if life.spot_of(p) == Vector2.INF:
			return  # the market has closed: he is given no spot
		_spots[id] = life.spot_of(p)
	p.go_duty(_spots[id])


## The people whose spot the groups changed (a stroll, a merge, a late joiner; fair life, 2026-11-20) are sent to the new one;
## `except` is sent by the caller. They are no longer arrived, so they stop talking while they walk.
func _apply(changed: Array, except: Person = null) -> void:
	for v: Variant in changed:
		if not _alive(v) or v == except or _broke.has(v) or _left.has(v):
			continue
		var p := v as Person
		var id := p.get_instance_id()
		if not _spots.has(id):
			continue
		_spots[id] = life.spot_of(p)
		_arrived.erase(id)
		p.chat_at = Vector2.INF
		if not p.inside and (p.mind == Person.Mind.DUTY or p.mind in WarningDirector.RESUMABLE):
			p.go_duty(_spots[id])


## Everyone at work for the fair (v0.11 M3): its goers, the waiting ones too, and its wardens, for a new one to leave out.
func _busy() -> Array:
	var out: Array = []
	out.append_array(goers)
	for w in wards:
		if w.man != null:
			out.append(w.man)
	return out


## `p` keeps the fair at `w`'s post (v0.11 M3): a watchman, in the watch cloak and lantern.
func _make_warden(w: Ward, p: Person) -> void:
	w.man = p
	p.profile.role = CitizenProfile.Role.WATCHMAN
	p.profile.work = w.post


## One step (v0.11 M3): the Festival's (the timeline, and who has broken), the crowds' chain, the wardens every frame, and every
## TICK the steadied goers held, those at the fair kept there and those still to come kept at their stands -- at the first look
## after the town began to evacuate, the ones it sent running called back (the final review).
func step(delta: float) -> void:
	_clock += delta
	super(delta)
	_chain()
	_apply(life.step(delta))
	_tick_in -= delta
	var looking := _tick_in <= 0.0
	if looking:
		_tick_in = TICK
	_ward(delta, looking)
	if looking:
		var evacuating := _evacuation_began()
		_steady()
		_let_go()
		_hold_fair(evacuating)
		_hold_waiting(evacuating)


## Each crowd with WAVE_NEED of it gone (broken, dead or out of the town; all of it, if it came short) is scattered, and the strip
## shows the next one's chained time; each crowd still to come whose chain time has come sets out (v0.11 M3). One wholly gone
## before its time (struck down where it waited) never sets out, and scatters at once.
func _chain() -> void:
	for i in sources.size():
		var gone := mini(WAVE_NEED, (waves[i] as Array).size())
		if scattered_at[i] < 0.0 and wave_count(i) + wave_left(i) >= gone:
			scattered_at[i] = _clock
			_sound(&"msn_scatter", heart)
			if wave_out[i] < 0.0:
				wave_out[i] = _clock
				for v: Variant in waves[i]:
					if is_instance_valid(v):
						_stands.erase((v as Person).get_instance_id())
			if i + 1 < sources.size():
				timeline.expect("crowd_%d" % (i + 1), wave_due(i + 1))
	for i in range(1, sources.size()):
		if wave_out[i] < 0.0 and scattered_at[i - 1] >= 0.0 and _clock >= wave_due(i):
			rules.banner.emit("MORE COME TO THE FAIR")
			_send_wave(i)


## The second into the night crowd `i` sets out at the latest (v0.11 M3): its own time, or CHAIN after the crowd before was
## scattered if that is sooner. One not yet scattered never brings it forward.
func wave_due(i: int) -> float:
	var at := float(wave_at[i]) * timeline.stretch_factor()
	if i > 0 and scattered_at[i - 1] >= 0.0:
		at = minf(at, scattered_at[i - 1] + CHAIN)
	return at


## Crowd `i`'s losses by the Festival's rule (v0.11 M3): dead, freed or broken; one who left the town unbroken is none of them.
func wave_count(i: int) -> int:
	var n := 0
	for p: Variant in waves[i]:
		if _left.has(p):
			continue
		if not is_instance_valid(p) or not (p as Person).is_alive() or _broke.has(p):
			n += 1
	return n


## How many of crowd `i` got away out of the town unbroken (v0.11 M3): none of them is left to strike, though none counts.
func wave_left(i: int) -> int:
	var n := 0
	for p: Variant in waves[i]:
		n += 1 if _left.has(p) else 0
	return n


## Whether warden `w` is on guard now (v0.11 M3, Spoiled Harvest's GUARD_MINDS and GUARD_REACH): alive, out of doors, calm and at
## his post.
func _on_guard(w: Ward) -> bool:
	if not _alive(w.man):
		return false
	var p := w.man as Person
	return not p.inside and p.mind in HarvestDirector.GUARD_MINDS and p.ground_pos.distance_to(w.post) <= HarvestDirector.GUARD_REACH


## The wardens on guard now, the one nearest the fountain first (v0.11 M3).
func on_guard() -> Array[Person]:
	var out: Array[Person] = []
	for w in wards:
		if _on_guard(w):
			out.append(w.man as Person)
	out.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_to(heart) < b.ground_pos.distance_to(heart))
	return out


## The wardens' rule (v0.11 M3, copied from Spoiled Harvest's watchmen with their numbers): one on guard is held fearless
## (HOLD_POST past now); one alive but off his post is sent back RETURN_AFTER after he left, once calm; a fallen one is replaced
## RELIEF_AFTER after he fell.
func _ward(delta: float, looking: bool) -> void:
	for w in wards:
		if _on_guard(w):
			w.away = 0.0
			w.fallen = 0.0
			var man := w.man as Person
			man.fearless_left = maxf(man.fearless_left, HarvestDirector.HOLD_POST)
		elif _alive(w.man):
			w.fallen = 0.0
			w.away += delta
			if looking and w.away >= HarvestDirector.RETURN_AFTER:
				_recall(w)
		else:
			w.fallen += delta
			if looking and w.fallen >= HarvestDirector.RELIEF_AFTER:
				_relieve(w)


## The warden off his post, calm again, goes back to it (v0.11 M3).
func _recall(w: Ward) -> void:
	var p := w.man as Person
	if p.inside:
		return
	if p.mind in WarningDirector.RESUMABLE or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(w.post) > 0.3):
		p.go_duty(w.post)


## A relief for a fallen warden (v0.11 M3): the lay citizen nearest his post not already at work for the fair, and with a way to it
## (one shut in a yard would stand there for good), walks to it.
func _relieve(w: Ward) -> void:
	for p in _lay_near(w.post, RELIEF_PICKS, _busy()):
		if _reaches(p, w.post):
			_make_warden(w, p)
			w.fallen = 0.0
			w.away = 0.0
			p.go_duty(w.post)
			rules.banner.emit("A NEW WARDEN TAKES THE POST")
			return


## Whether `p` has a way on foot to `at` (v0.11 M3): a citizen shut in a yard behind the houses has none.
func _reaches(p: Person, at: Vector2) -> bool:
	return crowd._grid == null or not crowd._grid.path(p.ground_pos, at).is_empty()


## Goer `p` stands within WARD_R of a warden on guard (v0.11 M3, Decision 16). Only reads.
func steadied(p: Person) -> bool:
	for w in wards:
		if _on_guard(w) and (w.man as Person).ground_pos.distance_to(p.ground_pos) <= WARD_R:
			return true
	return false


## A steadied goer, or one waiting for his crowd to set out, is not broken by a fright or a loud cast's danger (v0.11 M3); a death
## still counts. A goer on fire is no longer steadied: he runs and breaks (fair life, 2026-11-20).
func _may_break(p: Person) -> bool:
	return p.burning() or (not steadied(p) and not is_waiting(p))


## Goer `p` waits at his stand for his crowd to set out (v0.11 M3).
func is_waiting(p: Person) -> bool:
	return _stands.has(p.get_instance_id())


## Every goer still to break within WARD_R of a warden on guard is held fearless past the next look (v0.11 M3, Spoiled Harvest's
## HOLD_POST): a fright does not take him. One no warden steadies any more is let go of the hold at once, Spoiled Harvest's
## _release() way, so a fright takes him the moment the wardens are gone.
func _steady() -> void:
	for v: Variant in goers:
		if not _alive(v) or (v as Person).inside or _broke.has(v) or is_waiting(v as Person):
			continue
		var p := v as Person
		if steadied(p):
			p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)
		elif p.fearless_left <= HarvestDirector.HOLD_POST:
			p.fearless_left = 0.0


## The goers who have set out hold to the fair (v0.11 M3, Decision 19): one who has reached his spot is kept on duty there -- the
## town's regroup takes only the calm, and its evacuation passes those on duty by -- and, moved off it (a whisper, a fright) but
## unbroken and back on his feet, walks back; a walker moved off his way walks on, and one his crowd could not send as it set out
## is sent now (the final review). None is let flee the town: `evacuating`, at the first look after it began, calls back the ones
## it sent running, and a whisper it found one under ends with him on his feet (MissionDirector._keep_from_flight()).
func _hold_fair(evacuating := false) -> void:
	for v: Variant in goers:
		if not _alive(v) or _broke.has(v) or _left.has(v) or (v as Person).inside or is_waiting(v as Person):
			continue
		var p := v as Person
		_keep_from_flight(p, evacuating)
		var id := p.get_instance_id()
		if not _spots.has(id):
			if p.mind in WarningDirector.RESUMABLE:
				_to_fair(p)
			continue
		var spot: Vector2 = _spots[id]
		if not _arrived.has(id):
			if p.ground_pos.distance_to(spot) <= ARRIVE or (not p.has_goal() and p.ground_pos.distance_to(heart) <= FAIR_R + 1.0):
				_arrived[id] = true
				_talk_been[id] = true
		if p.mind in WarningDirector.RESUMABLE or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(spot) > 0.3):
			p.go_duty(spot)
		# Arrived and standing at his spot he talks, facing his group's middle; walking he does not.
		var centre := life.centre_of(p)
		p.chat_at = centre if _arrived.has(id) and centre != Vector2.INF and p.mind == Person.Mind.DUTY \
			and p.ground_pos.distance_to(spot) <= ARRIVE else Vector2.INF


## A goer broken, dead or out of the town is out of his talking group and talks no more (fair life, 2026-11-20).
func _let_go() -> void:
	for v: Variant in goers:
		if not is_instance_valid(v):
			continue
		var p := v as Person
		if _broke.has(p) or _left.has(p) or not p.is_alive():
			life.drop(p)
			p.chat_at = Vector2.INF


## The people waiting for their crowd to set out stay at their stands (v0.11 M3): they are held fearless (HOLD_POST past the next
## look, as a warden is), so a loud cast or a seen death near a source frightens none of them into the town's flight; one moved off
## his stand by a whisper and back on his feet walks back, and none is let flee the town (`evacuating`: as _hold_fair()). A death
## still takes him.
func _hold_waiting(evacuating := false) -> void:
	for i in range(1, sources.size()):
		if wave_out[i] >= 0.0:
			continue
		for v: Variant in waves[i]:
			if not _alive(v) or (v as Person).inside:
				continue
			var p := v as Person
			var stand: Vector2 = _stands.get(p.get_instance_id(), Vector2.INF)
			if stand == Vector2.INF:
				continue
			_keep_from_flight(p, evacuating)
			p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)
			if p.mind in WarningDirector.RESUMABLE or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(stand) > 0.3):
				p.go_duty(stand)


## The goers still to break that have set out, out of doors (v0.11 M3): the ones waiting at their stands are not among them (see
## waiting_goers()).
func unbroken() -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in goers:
		if _alive(v) and not (v as Person).inside and not _broke.has(v) and not _left.has(v) and not is_waiting(v as Person):
			out.append(v as Person)
	return out


## The goers still to come that stand at their stands, alive and out of doors (v0.11 M3): they count toward the need if they die.
func waiting_goers() -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in goers:
		if _alive(v) and not (v as Person).inside and is_waiting(v as Person):
			out.append(v as Person)
	return out


## The goers still to break on their way to the fair, not yet arrived (v0.11 M3).
func walkers() -> Array[Person]:
	var out: Array[Person] = []
	for p in unbroken():
		if not _arrived.has(p.get_instance_id()):
			out.append(p)
	return out


## The next crowd still to set out, by index; -1 once all have (v0.11 M3).
func next_wave() -> int:
	for i in sources.size():
		if wave_out[i] < 0.0:
			return i
	return -1


## The map tags (v0.11 M3, mission spec §2), most important first: THE FAIR with its count, pointed at from the edge; WARDEN on each
## warden on guard (a small red mark on one away from his post); NEXT CROWD and the seconds to it at the next crowd's source,
## pointed at, until it sets out; a gold diamond on each goer still to break, walkers and the ones waiting at their stands too (the
## fallen of a waiting crowd count). None once the fair is scattered.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if broken():
		return out
	out.append(MapTag.place(heart, MARK_FEAST, "THE FAIR - %d / %d" % [count(), need], 0.0, true))
	for w in wards:
		if not _alive(w.man) or (w.man as Person).inside:
			continue
		var p := w.man as Person
		if _on_guard(w):
			out.append(MapTag.person(p, MARK_WARDEN, "WARDEN"))
		else:
			out.append(MapTag.pip(p, MARK_WARDEN))
	var next := next_wave()
	if next >= 0:
		out.append(MapTag.place(_walkable(sources[next]), MARK_NEXT, next_label(next), 0.0, true))
	for p in unbroken():
		out.append(MapTag.pip(p, MARK_GOER))
	for p in waiting_goers():
		out.append(MapTag.pip(p, MARK_GOER))
	return out


## The next crowd's tag (v0.11 M3): its name and the seconds to its time (the sooner of its own and the chained one).
func next_label(i: int) -> String:
	return "NEXT CROWD %s" % UiTheme.clock(timeline.seconds_to("crowd_%d" % i)) if timeline != null else "NEXT CROWD"


## The hint's phase (v0.11 M3): "coming" while a later crowd walks in; else "open" with no warden on guard, "steadied" while some
## but not all of them stand, else "" (the mission's own line). "" once scattered.
func hint_phase() -> String:
	if broken():
		return ""
	for i in range(1, sources.size()):
		if wave_out[i] < 0.0:
			continue
		for v: Variant in waves[i]:
			if _alive(v) and not _broke.has(v) and not _arrived.has((v as Person).get_instance_id()):
				return "coming"
	var standing := on_guard().size()
	if standing == 0:
		return "open"
	return "steadied" if standing < wards.size() else ""


## Every phase hint_phase() can return (Mission clarity, spec 6.1).
func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "coming", "open", "steadied"])


const STANDS_BANNER := "THE WARDEN STANDS FAST"
const STEADIES_BANNER := "A WARDEN (RED) STEADIES THEM"


## Whether a cast of `key` at `at` takes warden `w` (on guard, reached) off his post (Mission clarity, spec 5.1; pre-flight I6): a kill in
## reach of him, a whisper, Discord, a compel or a set-down outside; a lure only if he can be lured (a man on duty is deaf to it) and the
## light lies beyond GUARD_REACH of his post. A fright does nothing to a fearless man. Only reads.
func _moves_warden(key: String, at: Vector2, w: Ward, verbs: PackedStringArray) -> bool:
	var man := w.man as Person
	if "kill" in verbs and _may_kill(key, at, man.ground_pos):
		return true
	if "lead" in verbs or "confuse" in verbs or "banish" in verbs or "calm" in verbs:
		return true
	if "lure" in verbs:
		return man.mind in Person.LURABLE and at.distance_to(w.post) > HarvestDirector.GUARD_REACH
	return "hold" in verbs


## Mission clarity (spec 5.1): the Festival's Lead, Lure or Confuse on goers; a fright or a lure on a warden on guard (`THE WARDEN STANDS
## FAST`); a fright that lands only on goers a warden steadies (`A WARDEN (RED) STEADIES THEM`). "" whenever the cast could take a warden
## off his post, break a goer or kill one.
func why_not(key: String, at: Vector2) -> String:
	if broken():
		return ""
	var verbs := MissionVerbs.verbs_of(key)
	var warden_hit := false
	for w in wards:
		if _on_guard(w) and _cast_reaches(key, at, (w.man as Person).ground_pos):
			if _moves_warden(key, at, w, verbs):
				return ""
			warden_hit = true
	var scares := "scare" in verbs
	var steadied_hit := false
	for p in _goers_reached(key, at):
		if "kill" in verbs and _may_kill(key, at, p.ground_pos):
			return ""
		if scares and not steadied(p) and not is_waiting(p):
			return ""
		steadied_hit = steadied_hit or (scares and steadied(p))
	if warden_hit and (scares or "lure" in verbs):
		return STANDS_BANNER
	if steadied_hit:
		return STEADIES_BANNER
	return super(key, at)


## The tour (mission spec §2, v0.11 M3): the fair and its wardens, then the three later crowds' sources with their times ("by": the
## chain can bring them sooner), the last with the close.
func tour() -> Array:
	var out := []
	var place := "the north-east fountain" if heart == HEART else String(source_names[0])
	out.append([heart, "The night fair at %s. Its wardens (red) keep the crowd calm." % place])
	for i in range(1, sources.size()):
		var close := " The guard closes the market at %s." % UiTheme.clock(MARKET_CLOSE) if i == sources.size() - 1 else ""
		out.append([_walkable(sources[i]), "More come from %s by %s.%s" % [source_names[i], UiTheme.clock(float(wave_at[i])), close]])
	return out


## Music by situation: no festival here: the market is the town's own.
func music_mood() -> StringName:
	return &""


# --- Mission Talk (read only; MissionTalk adds its own moments) ---

func talk_rows() -> Array:
	return PanicScenes.ROWS


## Who is who and which of TALK_MOMENTS are true now. Goes through the goers and the wardens only, never the town.
func talk_cast(cast: TalkCast) -> void:
	if life == null:
		return
	cast.places.append(heart)
	_talk_goers(cast)
	_talk_wardens(cast)
	if count() >= TALK_SOME and not broken():
		cast.now[&"some_ran"] = true
	if wave_out.size() > 1 and wave_out[1] >= 0.0:
		for v: Variant in waves[1]:
			if _alive(v) and not _broke.has(v) and not _left.has(v) and not is_waiting(v as Person):
				cast.now[&"more_come"] = true
				break
	var street := Vector2.INF
	for spot in _talk_streets:
		if street == Vector2.INF or (cast.eye != Vector2.INF and spot.distance_squared_to(cast.eye) < street.distance_squared_to(cast.eye)):
			street = spot
	if street != Vector2.INF:
		cast.near[&"bystander"] = street


## The goers who wait at their sources, walk to the fair for the first time, or have arrived at it. Two who talk in one group make `fair`.
func _talk_goers(cast: TalkCast) -> void:
	var talking := {}  # a group's middle -> true once one of it talks
	for v: Variant in goers:
		if not _talk_there(v) or _broke.has(v):
			continue
		var p := v as Person
		var id := p.get_instance_id()
		if is_waiting(p):
			cast.put(&"waiting", p)
			cast.now[&"waiting"] = true
		elif _arrived.has(id):
			cast.put(&"goer", p)
			if p.chat_at != Vector2.INF:
				if talking.has(p.chat_at):
					cast.now[&"fair"] = true
				talking[p.chat_at] = true
		elif not _talk_been.has(id) and p.mind == Person.Mind.DUTY:
			cast.put(&"fairgoer", p)
			cast.now[&"on_way"] = true


## The wardens on guard, a relief among them; a first warden who is off guard, and none on guard at all.
func _talk_wardens(cast: TalkCast) -> void:
	var standing := 0
	for k in wards.size():
		var w := wards[k]
		var first := _talk_first[k]
		var guard := _on_guard(w)
		var same := guard and (w.man as Person).get_instance_id() == first
		if first != 0 and not same:
			cast.now[&"warden_gone"] = true
		if not guard:
			continue
		standing += 1
		if not _talk_there(w.man):
			continue
		cast.put(&"warden", w.man)
		cast.now[&"warden"] = true
		if not same:
			cast.put(&"newwarden", w.man)
			cast.now[&"relief"] = true
	if standing == 0:
		cast.now[&"no_warden"] = true

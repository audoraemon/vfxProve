class_name FeudDirector
extends MissionDirector
## The Feud (Tier 2 plan 2, spec 5.2; task 2B): turn the town on itself. Three patrols walk three of the BEATS, each a column of two
## watchmen (blue) and two wardens (red) -- watch, warden, watch, warden, GAP apart -- so a man's partner of his own side is 2.6 behind or
## ahead of him and a man of the other side always stands between (the luck fix: when a man falls his partner sees it, and the other side
## is the nearest). FeudLedger holds the grudge rules, WitnessLog says who saw what and who stood nearest; this director is the world side:
## the patrols and their march, the two Truce Captains and their calming, the Concord, and the reading of the acts.
##
## - An act, read at step time from the people themselves (R7: cause_of() and structure_cause(), never e.subjects in a handler; a harm that
##   no event has explained yet waits PENDING_MAX): BLAMED when a man of side A is killed, burned, sickened or lifted, a partner of side A
##   sees it and the nearest man of side B (the event's `factions`) stands nearer to him than any living man of side A (F2: only the two
##   sides, never a passer-by); ATTACK when a man of one side fights a man of the other (whispered, maddened, set on by the guard: the kind
##   is the event's) or the dead of side B are raised; SHAME when a man of side A flees, sleeps or is held with a man of side B among the
##   event's witnesses. A post struck or burning (the barracks, the Temple) is blamed harm to its side. Priority blamed > attack > shame;
##   an event acts on a district once (the ledger's `spent`). An unblamed harm adds nothing. Fights the brawl itself sets are no acts (R8).
## - The town reacts: at grudge 50 both captains walk to that district and calm it to 0 over CALM_SECONDS once there; a lost captain is
##   replaced once from the Hall; the Suspicion latch halves every grudge once; the Concord is signed at CONCORD_AT if both captains stand at
##   the Hall, else when they are both back (nothing rises after it).
## - Win before lose (S3): the objectives' order [Stars(brawls), Event(concord), Clock(dawn)] decides it.
## Only tags(), strip_rows(), the hint reads and the query helpers below are reads; they change nothing (ClarityKit.assert_read_only).

## Whether the mission always plays by day (MissionBook.day_only(), GodNight.look_for).
const DAY_ONLY := true

## A test sets it in Kit.world()'s `before`; -1 draws from NightVariety. A tool's override (behaviour_check --layout=<i>) too.
static var forced_layout := -1

## The five vetted closed loops (waypoints of a street block or a yard, walked in order and back to the first). Every edge lies on a street or
## yard with 0.4 of clear ground either side, inside the walls (tests/test_feud.gd checks every edge): 0 the market square's ring, 1 the barracks
## yard, 2 the west block (Temple street to the south street), 3 the middle block, 4 both blocks' outer loop. Aldermere's streets are narrow:
## these are all its loops. A man of another patrol is never nearer than 1.5 to a column's men, so the man of the other side beside one is
## always his own patrol's (1.3).
const BEATS: Array = [
	[Vector2(0.5, 10.5), Vector2(5.5, 10.5), Vector2(5.5, 12.5), Vector2(0.5, 12.5)],
	[Vector2(11.0, 7.0), Vector2(13.5, 7.0), Vector2(13.5, 11.0), Vector2(11.0, 11.0)],
	[Vector2(-6.0, -5.0), Vector2(2.5, -5.0), Vector2(2.5, 9.0), Vector2(-6.0, 9.0)],
	[Vector2(3.0, -5.0), Vector2(9.5, -5.0), Vector2(9.5, 9.0), Vector2(3.0, 9.0)],
	[Vector2(-6.0, -5.0), Vector2(9.5, -5.0), Vector2(9.5, 9.0), Vector2(-6.0, 9.0)],
]
## The vetted triples of BEATS a night is drawn from: the ring and the yard walk every night, with a block or the outer loop (the three that
## would share a street with one another never meet) (S15).
const LAYOUTS := [[0, 1, 2], [0, 1, 3], [0, 1, 4]]
## Where each beat's column starts (the head's arc): the whole column of four (3.9 long) on one straight edge.
const STARTS: Array[float] = [4.5, 6.5, 4.5, 4.5, 4.5]
## Where the camera rests.
const CAMERA_AT := Vector2(3.0, 3.0)

## Spec 5.2's numbers (global constraints table).
const DISTRICTS := 3
const GAP := 1.3
const CALM_SECONDS := 8.0
const BRAWL_SECONDS := 20.0
const CONCORD_AT := 270.0
const CALM_AT := FeudLedger.ACT
## The march: how fast the column's head moves along its loop (a walk is 0.6), how long between aims, and how far behind his slot a man may
## lag before the column waits for him.
const PATROL_SPEED := 0.4
const AIM_EVERY := 1.0
const CATCH := 1.0
## How far a patrol man looks (Person.watch_sight, scaled by the day's look): a column on the march jitters (a calm man's update leaps), so the
## partner 2.6 behind him stays well inside it -- by day 3.75, against Crowd.WATCH_SIGHT's 3.0.
const PATROL_SIGHT := 5.0
## How near the patrol's heart the captains must stand to calm, and how near the Hall's door to be "at the Hall".
const CALM_REACH := 3.0
const HALL_REACH := 2.5
## Seconds a replacement captain waits in the Hall before he walks out.
const REPLACE_SECONDS := 6.0
## How long a harm no event has explained yet is waited on; how long the BLAMED plate shows; how far a brawl draws in the other beats' men.
const PENDING_MAX := 2.5
const BLAMED_SHOW := 5.0
const JOIN_REACH := 3.5
## A citizen's blow in a brawl (as Divine Schism's).
const CIVIL_BLOW := 0.25
## The sides (Person.side) and their faction names (WitnessLog.set_factions()).
const WATCH := 1
const WARDENS := 2
const FACTIONS := [&"", &"watch", &"wardens"]

## Banners: the director's own after-the-fact outcomes (S9).
const TRICK_BANNER := "THEY HAVE SEEN THAT TRICK"
const HAND_BANNER := "THEY SEE THE GOD'S HAND"
const BRAWL_BANNER := "A BRAWL BREAKS OUT"
const CAPTAINS_BANNER := "THE CAPTAINS GO TO CALM IT"
const CALMED_BANNER := "THE CAPTAINS CALM THE STREET"
const CAPTAIN_BANNER := "A NEW CAPTAIN LEAVES THE HALL"
const CONCORD_BANNER := "THE CONCORD IS SIGNED"
## The why-not words a cast is told as it is made (spec 5.2).
const NO_ONE_BANNER := "NO ONE TO BLAME"
## The strip's words while the Concord is due and a captain is not at the Hall.
const WAITS_ROW := "The Concord waits for its captains"

## Mission Talk: the moments and roles talk_cast() answers with (FeudScenes' words use them).
const TALK_MOMENTS: Array[StringName] = [&"truce", &"hall", &"signing_soon", &"waiting", &"blame", &"grudge", &"fight", &"shame",
	&"errand", &"calming", &"brawl", &"bruised", &"captain_lost", &"abbot_lost", &"captain_new", &"abbot_new", &"tolled"]
const TALK_ROLES: Array[StringName] = [&"watch", &"warden", &"accuser", &"blamed", &"angrywatch", &"angrywarden", &"brawlwatch",
	&"brawlwarden", &"captain", &"abbot"]
## Mission seconds before the Concord from which the captains say it is nearly time.
const TALK_SOON := 45.0

## The tag colours: the watch blue, the wardens red, the captains gold, the Hall orange.
const MARK_WATCH := LegendPanel.CHARGE
const MARK_WARD := LegendPanel.DANGER
const MARK_CAPTAIN := LegendPanel.TARGET
const MARK_HALL := LegendPanel.PLACE

## The night's layout stream (S15): a test sets it in Kit.world()'s `before`; else NightVariety.of(crowd, FEUD) at setup.
var variety: NightVariety = null
## The LAYOUTS index drawn.
var layout := -1
## Per district: {"watch": Array[Person], "wardens": Array[Person]} (a body may be freed: read through MissionDirector._alive()), plus the
## march's own "beat", "s" (the head's arc along the loop) and "brawl" (seconds the fight has left). Mutated in place only.
var patrols: Array = []
## The Truce Captains (watch, temple); a lost one is dropped to null, a replacement then takes his place once.
var captains: Array[Person] = []
var ledger: FeudLedger
## Who saw which sign (S22: never `log`).
var witness_log: WitnessLog
## A test sets it false to hold every patrol where it stands (the column does not march).
var marching := true
## A test sets it false to keep the captains at the Hall whatever the grudge.
var captains_act := true

## Each beat's route (the loop's points, closed) and the arc length at each point.
var _routes: Array[PackedVector2Array] = []
var _cum: Array[PackedFloat32Array] = []
## The two sides' lists (live: the log reads them by reference) and a person's instance id -> [district, side].
var _watch_all: Array[Person] = []
var _ward_all: Array[Person] = []
var _of := {}
## Members the brawl set fighting (their fights are no acts, R8): instance id -> true until the fight ends.
var _brawlers := {}
## Harms seen on a man and not yet read: "<id>:<token>" -> {m, token, age, pos, target}; the tokens a man shows now, by id.
var _pending := {}
var _shown := {}
## BLAMED plates: instance id -> the clock they show until. Event ids already read for the posts.
var _blamed := {}
## Those of `_blamed` whose plate is for a building struck, by instance id -> the same clock: only the talk reads it.
var _talk_post := {}
## The men whose harm raised a plate: instance id -> the clock it shows until. Only the talk reads it: the man hurt accuses nobody.
var _talk_hurt := {}
var _post_done := {}
var _raised_done := {}
## The Hall (a house by the market) and its front; each captain's errand: -1 at the Hall, else the district he walks to.
var hall: Structure = null
var hall_front := Vector2.ZERO
var _errand := -1
var _calming := 0.0
## Replacements: captain index -> true once spent; a coming one: {"p": person, "out": clock}.
var _replaced: Array[bool] = [false, false]
var _coming := {}
var _known := false
var _concord := false
var _clock := 0.0
var _tick_in := 0.0
var _march_in := 0.0


## The Tier 2 frame with the watch Lantern, objectives and numbers of the spec (the Concord is the deadline).
static func make_def() -> MissionDef:
	var m := MissionBook._tier2(MissionBook.FEUD, "The Feud", PackedStringArray(["Two districts hate each other.",
		"Bring them to blows before the Concord."]))
	m.slots = 4
	m.goal = "Make two districts brawl, before the captains sign the Concord"
	m.goal_label = "Two districts brawl"
	m.lose = "The Concord is signed, or dawn comes"
	m.camera_at = CAMERA_AT
	m.intro_from = m.camera_at + Vector2(0.0, 6.0)
	m.default_loadout = PackedStringArray(["doom", "slumber", "wisp", "smite"])
	m.director = FeudDirector
	m.lantern = LanternWatch.KIND_WATCH
	m.win_title = "THE PUPPET MASTER"
	m.lose_titles = {"concord": "THE CONCORD IS SIGNED"}
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [StarsObjective.new("Two districts brawl", "feud", "Districts brawling"),
			EventObjective.new("concord", "Concord signed", "concord"), ClockObjective.new(false, "Dawn", "dawn")]
		return out
	return m


func _begin() -> void:
	witness_log = WitnessLog.new().setup(rules, crowd)
	witness_log.set_factions({&"watch": _watch_all, &"wardens": _ward_all})
	witness_log.event_logged.connect(_on_event)
	witness_log.building_event_logged.connect(_on_event)
	crowd.suspicion.became_known.connect(_on_known)
	if variety == null:
		variety = NightVariety.of(crowd, MissionBook.FEUD)
		if forced_layout >= 0:
			variety = NightVariety.fixed([forced_layout], crowd._seed if crowd != null else 0, MissionBook.FEUD)
	var picked: Array = variety.pick(LAYOUTS)
	layout = LAYOUTS.find(picked)
	timeline = _new_timeline()
	timeline.add(CONCORD_AT, "concord", "The Concord is signed", _sign_concord)
	for beat: Array in BEATS:
		_build_route(beat)
	ledger = FeudLedger.new().setup(DISTRICTS)
	var taken: Array = []
	for i in picked.size():
		_lay_patrol(i, int(picked[i]), taken)
	hall = _house_near(Places.at(&"market_square"))
	hall_front = _front_of(hall) if hall != null else lantern_door()
	for k in 2:
		var p := _captain_near(k, taken)
		captains.append(p)
		if p != null:
			taken.append(p)
			_place(p, _hall_stand(k))
	rules.banner.emit("THE WATCH AND THE WARDENS PATROL")


## The closed loop of `beat` as route points and cumulative arc lengths.
func _build_route(beat: Array) -> void:
	var pts := PackedVector2Array()
	var cum := PackedFloat32Array()
	var run := 0.0
	for i in beat.size():
		pts.append(beat[i])
		cum.append(run)
		run += (beat[i] as Vector2).distance_to(beat[(i + 1) % beat.size()])
	cum.append(run)
	_routes.append(pts)
	_cum.append(cum)


## A point `s` along beat `b`'s loop (s wraps).
func route_point(b: int, s: float) -> Vector2:
	var cum := _cum[b]
	var total := cum[cum.size() - 1]
	s = fposmod(s, total)
	var pts := _routes[b]
	for i in pts.size():
		if s <= cum[i + 1]:
			var a := pts[i]
			var c := pts[(i + 1) % pts.size()]
			return a.lerp(c, (s - cum[i]) / maxf(cum[i + 1] - cum[i], 0.001))
	return pts[0]


func _lay_patrol(i: int, beat: int, taken: Array) -> void:
	var p: Dictionary = {"watch": [] as Array[Person], "wardens": [] as Array[Person], "beat": beat, "s": STARTS[beat], "brawl": 0.0}
	patrols.append(p)
	for k in 4:
		var at := route_point(beat, float(p.s) - float(k) * GAP)
		var man := _warden_near(at, taken) if k % 2 == 1 else _watch_near(at, taken)
		if man == null:
			continue
		taken.append(man)
		var side := WARDENS if k % 2 == 1 else WATCH
		_enlist(i, man, side)
		_place(man, at)


## `man` walks district `i`'s patrol for `side`: a watchman in the watch's cloak (blue) or a warden of the Temple (red).
func _enlist(i: int, man: Person, side: int) -> void:
	var p: Dictionary = patrols[i]
	man.watch_far = true
	man.watch_sight = PATROL_SIGHT
	man.side = side
	_of[man.get_instance_id()] = [i, side]
	if side == WATCH:
		(p.watch as Array[Person]).append(man)
		_watch_all.append(man)
		man.profile.role = CitizenProfile.Role.WATCHMAN
	else:
		(p.wardens as Array[Person]).append(man)
		_ward_all.append(man)
		if man.profile != null and not CitizenProfile.is_clergy(man.profile.role):
			man.profile.role = CitizenProfile.Role.CLERGY


func _watch_near(at: Vector2, exclude: Array) -> Person:
	var lay := _lay_near(at, 1, exclude)
	return lay[0] if not lay.is_empty() else null


## A cleric (else a monk, else a lay citizen) nearest `at`, none of `exclude`.
func _warden_near(at: Vector2, exclude: Array) -> Person:
	var p := _citizen_near(at, CitizenProfile.Role.CLERGY, exclude)
	if p == null:
		p = _citizen_near(at, CitizenProfile.Role.MONK, exclude)
	if p == null:
		p = _watch_near(at, exclude)
	return p


## Captain `k` (0 watch, 1 temple): a lay citizen nearest the Hall's front.
func _captain_near(k: int, exclude: Array) -> Person:
	var p := _warden_near(hall_front, exclude) if k == 1 else _watch_near(hall_front, exclude)
	if p != null and p.profile != null:
		p.profile.role = CitizenProfile.Role.CLERGY if k == 1 else CitizenProfile.Role.WATCHMAN
	return p


## Where captain `k` waits at the Hall's front.
func _hall_stand(k: int) -> Vector2:
	return _walkable(hall_front + Vector2(-0.5 + float(k), 0.0))


## `p` stands at `at` now, on duty there (go_duty() alone would path him to the nearest cells).
func _place(p: Person, at: Vector2) -> void:
	p.go_duty(at)
	_set_down(p, at)


func _on_event(_e: Dictionary) -> void:
	pass  # the acts are read from the people at step time (R7); the signals are connected so the log's both kinds reach a reader


func _on_known(_why: String) -> void:
	if _known or ledger == null:
		return
	_known = true
	ledger.halve_all()
	rules.banner.emit(HAND_BANNER)


## The Concord: nothing rises after it.
func _sign_concord() -> void:
	_concord = true
	ledger.seal()
	rules.banner.emit(CONCORD_BANNER)


## One step: the log's clock, the harms read, the captains, the march, the brawls, then the timeline (and the Concord). The objectives judge
## after it (S3).
func step(delta: float) -> void:
	_clock += delta
	witness_log.step(delta)
	_read(delta)
	_step_captains(delta)
	_step_brawls(delta)
	_tick_in -= delta
	if _tick_in <= 0.0:
		_tick_in = AIM_EVERY
		_march_step(_evacuation_began())
	_hold_concord(delta)
	timeline.step(delta)
	_step_leaving()


# --- reading the acts ---

## Every man of both sides, alive or not (a body may be freed: read through _alive()).
func _men() -> Array:
	var out: Array = []
	for p: Dictionary in patrols:
		out.append_array(p.watch)
		out.append_array(p.wardens)
	return out


## The tokens a living man shows now: burn, ill, lifted, flee, sleep, held, attack; a dead man's is "dead".
func _tokens(m: Person) -> PackedStringArray:
	var out := PackedStringArray()
	if not m.is_alive():
		out.append("dead")
		return out
	if m.inside:
		return out
	if m.burning():
		out.append("burn")
	if m.home_sick:
		out.append("ill")
	if Walls.outside(m.ground_pos):
		out.append("lifted")
	if m.mind == Person.Mind.PANIC or m.mind == Person.Mind.FLEE:
		out.append("flee")
	elif m.mind == Person.Mind.ASLEEP:
		out.append("sleep")
	elif m.held_by_god() and m.mind != Person.Mind.FIGHT:
		out.append("held")
	if m.mind == Person.Mind.FIGHT and not _brawlers.has(m.get_instance_id()) and _fought(m) != null:
		out.append("attack")
	return out


## The man of the other side `m` is set on, or null.
func _fought(m: Person) -> Person:
	var t := m.fight_target
	if t == null or not is_instance_valid(t) or not _of.has(t.get_instance_id()):
		return null
	if int((_of[t.get_instance_id()] as Array)[1]) == int((_of[m.get_instance_id()] as Array)[1]):
		return null
	return t


## Each step: new harms are noted, the pending ones tried against the log, the raised dead and the posts read.
func _read(delta: float) -> void:
	for v: Variant in _men():
		if not is_instance_valid(v):
			continue
		var m := v as Person
		var id := m.get_instance_id()
		var now := _tokens(m)
		var had: PackedStringArray = _shown.get(id, PackedStringArray())
		for tok in now:
			if not had.has(tok):
				_pending["%d:%s" % [id, tok]] = {"m": m, "token": tok, "age": 0.0, "pos": m.ground_pos}
		_shown[id] = now
		if m.mind != Person.Mind.FIGHT:
			_brawlers.erase(id)
	var acts: Array[Dictionary] = []
	for key: String in _pending.keys():
		var x: Dictionary = _pending[key]
		x.age = float(x.age) + delta
		var act := _try(x)
		if not act.is_empty():
			acts.append(act)
			_pending.erase(key)
		elif float(x.age) >= PENDING_MAX or not is_instance_valid(x.m):
			_pending.erase(key)
	_read_raised(acts)
	_read_posts(acts)
	var order := {&"blamed": 0, &"attack": 1, &"shame": 2}
	acts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(order[a.act]) < int(order[b.act]))
	for a in acts:
		_offer(int(a.district), a.act, a.kind, int(a.id))


## Tries to read pending harm `x` as an act: {district, act, kind, id}, or {} for none yet (or none at all).
func _try(x: Dictionary) -> Dictionary:
	if not is_instance_valid(x.m):
		return {}
	var m := x.m as Person
	var info: Array = _of.get(m.get_instance_id(), [])
	if info.is_empty():
		return {}
	var tok: String = x.token
	var e := witness_log.cause_of(m)
	if e.is_empty():
		return {}
	if tok == "attack":
		var t := _fought(m)
		if t == null:
			return {}
		return {"district": int((_of[t.get_instance_id()] as Array)[0]), "act": &"attack", "kind": e.kind, "id": e.id}
	var side := int(info[1])
	if tok in ["dead", "burn", "ill", "lifted"]:
		var at: Vector2 = x.pos if not m.is_alive() else m.ground_pos
		var other := _blame(e, at, side, m)
		if _saw_by_partner(e, m, side) and other != null:
			_mark_blamed(other)
			_talk_hurt[m.get_instance_id()] = _blamed[other.get_instance_id()]
			return {"district": int(info[0]), "act": &"blamed", "kind": e.kind, "id": e.id}
		return {}
	# shame: flee, sleep or held, with a man of the other side among the event's witnesses
	for w: Variant in e.witnesses:
		if is_instance_valid(w) and _of.has((w as Object).get_instance_id()) \
				and int((_of[(w as Object).get_instance_id()] as Array)[1]) != side:
			return {"district": int(info[0]), "act": &"shame", "kind": e.kind, "id": e.id}
	return {}


## A partner of `m`'s side other than himself is among event `e`'s witnesses.
func _saw_by_partner(e: Dictionary, m: Person, side: int) -> bool:
	for w: Variant in e.witnesses:
		if w != m and is_instance_valid(w) and _of.has((w as Object).get_instance_id()) \
				and int((_of[(w as Object).get_instance_id()] as Array)[1]) == side:
			return true
	return false


## The man of the other side who stands nearer to `pos` than any living man of `side` (F2): event `e`'s own nearest of that side, or null.
func _blame(e: Dictionary, pos: Vector2, side: int, victim: Variant = null) -> Person:
	var other: Variant = (e.get("factions", {}) as Dictionary).get(FACTIONS[3 - side])
	if other == null or not _alive(other):
		return null
	var near := INF
	var mine: Array[Person] = _watch_all if side == WATCH else _ward_all
	for v: Variant in mine:
		if _alive(v) and v != victim and not (v as Person).inside and (v as Person).ground_pos.distance_to(pos) > 0.01:
			near = minf(near, (v as Person).ground_pos.distance_to(pos))
	return other if (other as Person).ground_pos.distance_to(pos) < near else null


func _mark_blamed(p: Person) -> void:
	_blamed[p.get_instance_id()] = _clock + BLAMED_SHOW


## The dead of side B raised (an underworld sign near their bodies): an attack by that side on its own district.
func _read_raised(acts: Array[Dictionary]) -> void:
	for e in witness_log.events():
		if _raised_done.has(e.id) or e.kind != &"underworld" or _event_age(e) > WitnessLog.CAUSE_WINDOW:
			continue
		_raised_done[e.id] = true
		for v: Variant in _men():
			if not is_instance_valid(v) or (v as Person).is_alive():
				continue
			var m := v as Person
			if m.ground_pos.distance_to(e.at) <= RaiseTheDeadFx.RING_R + 0.5:
				var info: Array = _of.get(m.get_instance_id(), [])
				if not info.is_empty():
					acts.append({"district": int(info[0]), "act": &"attack", "kind": e.kind, "id": e.id})


## Seconds since event `e` happened, on the director's clock (its time is the log's own).
func _event_age(e: Dictionary) -> float:
	return _clock - float(e.time)


## The barracks and the Temple struck or burning: blamed harm to their side's district (the patrol among the event's witnesses).
func _read_posts(acts: Array[Dictionary]) -> void:
	for pair: Array in [[Structure.Kind.BARRACKS, WATCH], [Structure.Kind.TEMPLE, WARDENS]]:
		var s := _post(int(pair[0]))
		if s == null:
			continue
		var e := witness_log.structure_cause(s)
		if e.is_empty() or _post_done.has(e.id):
			continue
		_post_done[e.id] = true
		var side := int(pair[1])
		var at := s.center()
		var seen: Person = null
		for w: Variant in e.witnesses:
			if is_instance_valid(w) and _of.has((w as Object).get_instance_id()) \
					and int((_of[(w as Object).get_instance_id()] as Array)[1]) == side:
				seen = w as Person
				break
		if seen == null:
			continue
		var other := _blame(e, at, side)
		if other == null:
			continue
		_mark_blamed(other)
		_talk_post[other.get_instance_id()] = _blamed[other.get_instance_id()]
		acts.append({"district": int((_of[seen.get_instance_id()] as Array)[0]), "act": &"blamed", "kind": e.kind, "id": e.id})


## The standing building of `kind` (the Watch House, the Temple), or null.
func _post(kind: int) -> Structure:
	for s: Structure in town._built:
		if is_instance_valid(s) and not s.destroyed and s.kind == kind:
			return s
	return null


## One act offered to the ledger and its result acted on.
func _offer(district: int, act: StringName, kind: StringName, id: int) -> void:
	match ledger.offer(district, act, kind, id):
		&"same_kind":
			rules.banner.emit(TRICK_BANNER)
		&"brawl":
			_start_brawl(district)
			rules.banner.emit(BRAWL_BANNER)
		_:
			pass


# --- the brawl ---

## The patrol and any man within reach of it fight the other side (the melee Madness Bloom uses) for BRAWL_SECONDS.
func _start_brawl(district: int) -> void:
	var p: Dictionary = patrols[district]
	p.brawl = BRAWL_SECONDS
	var fighters: Array[Person] = []
	for list: Array in [p.watch, p.wardens]:
		for v: Variant in list:
			if _alive(v):
				fighters.append(v as Person)
	for v: Variant in _men():
		if _alive(v) and not fighters.has(v):
			for f in fighters.duplicate():
				if (v as Person).ground_pos.distance_to(f.ground_pos) <= JOIN_REACH:
					fighters.append(v as Person)
					break
	for f in fighters:
		_brawlers[f.get_instance_id()] = true
		f.fight(null, BRAWL_SECONDS, Person.SOLDIER_BLOW if f.soldier else CIVIL_BLOW, Person.FightRule.OTHER_SIDE)
		if f.mind != Person.Mind.FIGHT:
			_brawlers.erase(f.get_instance_id())


func _step_brawls(delta: float) -> void:
	for p: Dictionary in patrols:
		if float(p.brawl) > 0.0:
			p.brawl = maxf(0.0, float(p.brawl) - delta)


# --- the march ---

## The column of district `i` in order, head first: watch, warden, watch, warden (a missing man a null).
func _column(i: int) -> Array:
	var p: Dictionary = patrols[i]
	var out: Array = [null, null, null, null]
	for k in 4:
		var list: Array = p.watch if k % 2 == 0 else p.wardens
		if (k >> 1) < list.size():
			out[k] = list[k >> 1]
	return out


## The slot of man `k` of district `i`'s column (head `lead` further along).
func slot(i: int, k: int, lead := 0.0) -> Vector2:
	var p: Dictionary = patrols[i]
	return route_point(int(p.beat), float(p.s) - float(k) * GAP + lead)


## The patrol's heart: the middle of its column.
func heart(i: int) -> Vector2:
	return slot(i, 1, -GAP * 0.5)


## Every AIM_EVERY: the people kept out of the town's flight; each patrol's men aimed at their slots, and the head moved on when every
## man in hand is near his slot (a patrol in a brawl, or held by a test, stands).
func _march_step(evacuating: bool) -> void:
	_hold_all(_men(), evacuating)
	_hold_all(captains, evacuating)
	for i in patrols.size():
		var p: Dictionary = patrols[i]
		if not marching or float(p.brawl) > 0.0 or _awaits_captains(i):
			continue
		var col := _column(i)
		var together := true
		for k in 4:
			if _hand(col[k]):
				var at := (col[k] as Person).ground_pos
				if at.distance_to(slot(i, k)) > CATCH and at.distance_to(slot(i, k, PATROL_SPEED * AIM_EVERY)) > CATCH:
					together = false
		if together:
			p.s = float(p.s) + PATROL_SPEED * AIM_EVERY
		for k in 4:
			if col[k] != null:
				_aim(col[k], slot(i, k, PATROL_SPEED * AIM_EVERY))


## The patrol of district `i` stands to be calmed: its captains are on their way and within CALM_REACH x 2 of its heart.
func _awaits_captains(i: int) -> bool:
	if _errand != i or not _both_free():
		return false
	for k in 2:
		if captains[k].ground_pos.distance_to(heart(i)) > CALM_REACH * 2.0:
			return false
	return true


## `v` is a man the column waits for: alive, out of doors, on his feet and his own man.
func _hand(v: Variant) -> bool:
	if not _alive(v):
		return false
	var p := v as Person
	return not p.inside and not p.held_by_god() and p.mind != Person.Mind.FIGHT and p.mind != Person.Mind.PANIC \
		and p.mind != Person.Mind.FLEE and p.mind != Person.Mind.ASLEEP


## `v` walks on duty to `at` (a lured, held or fighting man is left to his state).
func _aim(v: Variant, at: Vector2) -> void:
	if not _alive(v):
		return
	var p := v as Person
	if p.inside or p.held_by_god():
		return
	if p.mind in RECALL_MINDS or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(at) > 0.25):
		p.go_duty(at)


# --- the captains and the Concord ---

## The captains: a lost one is replaced once from the Hall; at grudge 50 both walk out and calm it once there; then they go home.
func _step_captains(delta: float) -> void:
	for k in 2:
		var p := captains[k]
		if p != null and not _alive(p):
			captains[k] = null
			if not _replaced[k]:
				_replaced[k] = true
				_call_captain(k)
	for k: int in _coming.keys():
		var c: Dictionary = _coming[k]
		if _clock >= float(c.out) and is_instance_valid(c.p):
			var p := c.p as Person
			_bring_out(p, _hall_stand(k))
			p.go_duty(_hall_stand(k))
			captains[k] = p
			_coming.erase(k)
			rules.banner.emit(CAPTAIN_BANNER)
	if ledger.won() or _concord or not captains_act:
		_errand = -1
	elif _errand >= 0 and (ledger.grudge(_errand) <= 0.0 or ledger.brawled(_errand)):
		_errand = -1  # calmed to nothing (or into a brawl): they go home
	if _errand < 0 and not _concord and captains_act:
		var best := -1
		for i in patrols.size():
			if not ledger.brawled(i) and ledger.grudge(i) >= CALM_AT and (best < 0 or ledger.grudge(i) > ledger.grudge(best)):
				best = i
		if best >= 0 and _both_free():
			_errand = best
			_calming = 0.0
			rules.banner.emit(CAPTAINS_BANNER)
	var there := false
	for k in 2:
		var p := captains[k]
		if p == null or not _alive(p) or p.inside or p.held_by_god():
			continue
		_aim(p, _hall_stand(k) if _errand < 0 else heart(_errand))
	if _errand >= 0 and _both_free():
		there = true
		for k in 2:
			there = there and captains[k].ground_pos.distance_to(heart(_errand)) <= CALM_REACH
	if there:
		ledger.calm(_errand, CALM_AT / CALM_SECONDS * delta)
		if ledger.grudge(_errand) <= 0.0:
			rules.banner.emit(CALMED_BANNER)


## Both captains stand and are their own men.
func _both_free() -> bool:
	for k in 2:
		var p := captains[k]
		if p == null or not _alive(p) or p.inside or p.held_by_god():
			return false
	return true


## Captain `k` is lost: the lay citizen nearest the Hall comes out of it REPLACE_SECONDS later.
func _call_captain(k: int) -> void:
	var taken: Array = _men()
	taken.append_array(captains)
	var p := _captain_near(k, taken)
	if p == null:
		return
	_set_down(p, hall_front)
	_ride_in(p)
	_coming[k] = {"p": p, "out": _clock + REPLACE_SECONDS}


## Both captains stand at the Hall.
func captains_at_hall() -> bool:
	for k in 2:
		var p := captains[k]
		if p == null or not _alive(p) or p.inside or p.held_by_god() or p.ground_pos.distance_to(hall_front) > HALL_REACH:
			return false
	return true


## The Concord's deadline warning is dropped while a captain is away: the strip's WAITS row shows instead (final review M1).
func deadline_held(id: String) -> bool:
	return id == "concord" and not _concord and not captains_at_hall()


## The Concord waits while a captain is away: it is put back a second at a time until both stand at the Hall.
func _hold_concord(delta: float) -> void:
	if _concord or timeline.has_come("concord"):
		return
	if timeline.seconds_to("concord") <= mission_delta(delta) + 0.01 and not captains_at_hall():
		timeline.postpone("concord", timeline.elapsed() + 1.0)


func teardown() -> void:
	if crowd != null and crowd.suspicion.became_known.is_connected(_on_known):
		crowd.suspicion.became_known.disconnect(_on_known)
	if witness_log != null:
		for pair: Array in [[witness_log.event_logged, _on_event], [witness_log.building_event_logged, _on_event]]:
			if (pair[0] as Signal).is_connected(pair[1]):
				(pair[0] as Signal).disconnect(pair[1])
		witness_log.teardown()


# --- Mission Talk (read only; MissionTalk adds its own moments) ---

func talk_rows() -> Array:
	return FeudScenes.ROWS


## Who is who and which of TALK_MOMENTS are true now.
func talk_cast(cast: TalkCast) -> void:
	if ledger == null:
		return
	if rules.lantern != null and rules.lantern.tolled:
		cast.now[&"tolled"] = true
	if hall != null:
		cast.places.append(hall_front)
	_talk_captains(cast)
	_talk_patrols(cast)
	_talk_blame(cast)


## The living men of district `i`'s patrol and `side` who are there.
func _talk_men(i: int, side: int) -> Array:
	var out: Array = []
	var list: Array = patrols[i].watch if side == WATCH else patrols[i].wardens
	for v: Variant in list:
		if _talk_there(v):
			out.append(v)
	return out


## Puts district `i`'s men who are there into `watch_role` and `warden_role`.
func _talk_pair(cast: TalkCast, i: int, watch_role: StringName, warden_role: StringName) -> void:
	_talk_put(cast, watch_role, _talk_men(i, WATCH))
	_talk_put(cast, warden_role, _talk_men(i, WARDENS))


## The patrols' moments: truce, grudge, a fight, a shaming, a brawl and after it.
func _talk_patrols(cast: TalkCast) -> void:
	var truce: Array[int] = []
	var grudged: Array[int] = []
	var brawling: Array[int] = []
	var brawled: Array[int] = []
	var shamed: Array = []
	# Where a passer-by may cry out from: a brawling patrol, else a fight between two patrol men.
	var brawls: Array[Vector2] = []
	var fights: Array[Vector2] = []
	for i in patrols.size():
		var p: Dictionary = patrols[i]
		var watch := _talk_men(i, WATCH)
		var wardens := _talk_men(i, WARDENS)
		var men := watch + wardens
		if not men.is_empty():
			cast.places.append((men[0] as Person).ground_pos)
		if float(p.brawl) > 0.0:
			brawling.append(i)
			if not men.is_empty():
				brawls.append((men[0] as Person).ground_pos)
			continue
		if ledger.brawled(i):
			brawled.append(i)
		elif not watch.is_empty() and not wardens.is_empty():
			(grudged if ledger.grudge(i) > 0.0 else truce).append(i)
		for v: Variant in men:
			var m := v as Person
			if m.mind == Person.Mind.FIGHT and not _brawlers.has(m.get_instance_id()) and is_instance_valid(m.fight_target) \
					and _fought(m) != null:
				cast.now[&"fight"] = true
				fights.append(m.ground_pos)
		if wardens.any(func(v: Variant) -> bool: return (v as Person).mind in [Person.Mind.PANIC, Person.Mind.FLEE]):
			shamed.append_array(watch.filter(func(v: Variant) -> bool: return _talk_sees_running(v as Person, wardens)))
	var cries := brawls if not brawls.is_empty() else fights
	if not cries.is_empty():
		var best := cries[0]
		for at: Vector2 in cries:
			if cast.eye != Vector2.INF and at.distance_squared_to(cast.eye) < best.distance_squared_to(cast.eye):
				best = at
		cast.near[&"bystander"] = best
	if not truce.is_empty():
		cast.now[&"truce"] = true
	if not grudged.is_empty():
		cast.now[&"grudge"] = true
	if not brawling.is_empty():
		cast.now[&"brawl"] = true
	if not brawled.is_empty():
		cast.now[&"bruised"] = true
	# A shaming is told by the watchman who sees it, and no warden is offered beside him: no pair is made up across two patrols.
	if not shamed.is_empty():
		cast.now[&"shame"] = true
		_talk_put(cast, &"watch", shamed)
	else:
		for i in truce:
			_talk_pair(cast, i, &"watch", &"warden")
	# While the captains calm a street, the angry ones are that street's.
	for i in grudged:
		if not cast.now.has(&"calming") or i == _errand:
			_talk_pair(cast, i, &"angrywatch", &"angrywarden")
	for i in (brawling if not brawling.is_empty() else brawled):
		_talk_pair(cast, i, &"brawlwatch", &"brawlwarden")


## A calm man with one of `others` running in fright within earshot.
func _talk_sees_running(m: Person, others: Array) -> bool:
	return m.mind in HarvestDirector.GUARD_MINDS and not m.held_by_god() and others.any(func(v: Variant) -> bool:
		return (v as Person).mind in [Person.Mind.PANIC, Person.Mind.FLEE] \
			and (v as Person).ground_pos.distance_to(m.ground_pos) <= MissionTalk.APART)


## A brawl runs and `p` stands too far from all of it to shout at anybody there.
func _talk_far_from_brawl(p: Person) -> bool:
	var runs := false
	for i in patrols.size():
		if float(patrols[i].brawl) <= 0.0:
			continue
		runs = true
		for v: Variant in _talk_men(i, WATCH) + _talk_men(i, WARDENS):
			if (v as Person).ground_pos.distance_to(p.ground_pos) <= MissionTalk.APART:
				return false
	return runs


## Captain `k` is awake (one asleep stands nowhere and goes nowhere).
func _talk_awake(k: int) -> bool:
	var v: Variant = captains[k]
	return _talk_there(v) and (v as Person).mind != Person.Mind.ASLEEP


## Captain `k` stands at the Hall, his own man.
func _talk_at_hall(k: int) -> bool:
	if not _talk_awake(k):
		return false
	var p := captains[k]
	return not p.held_by_god() and p.ground_pos.distance_to(hall_front) <= HALL_REACH


## The captains' moments, and who of them speaks.
func _talk_captains(cast: TalkCast) -> void:
	if captains.size() < 2:
		return
	var at_hall: Array[bool] = [_talk_at_hall(0), _talk_at_hall(1)]
	if not _concord and _errand < 0 and at_hall[0] and at_hall[1]:
		cast.now[&"hall"] = true
		if concord_left() <= TALK_SOON:
			cast.now[&"signing_soon"] = true
	# (the Temple's captain alone, the Watch's gone for good: "The Watch takes its time" would be a poor thing to say)
	var waiting: bool = not _concord and timeline.pending("concord") and concord_left() <= 1.0 and at_hall[0] != at_hall[1] \
		and (at_hall[0] or _alive(captains[0]) or captain_coming(0)) \
		and not (_alive(captains[0]) and _alive(captains[1]) and captains_at_hall())
	if waiting:
		cast.now[&"waiting"] = true
	if _errand >= 0 and _talk_awake(0) and _talk_awake(1) and _both_free():
		var there := true
		for k in 2:
			there = there and captains[k].ground_pos.distance_to(heart(_errand)) <= CALM_REACH
		cast.now[&"calming" if there else &"errand"] = true
	for k in 2:
		var p: Variant = captains[k]
		if not _alive(p) and (_replaced[k] or typeof(p) == TYPE_OBJECT):
			cast.now[&"captain_lost" if k == 0 else &"abbot_lost"] = true
		elif _talk_there(p):
			if _replaced[k]:
				cast.now[&"captain_new" if k == 0 else &"abbot_new"] = true
			# Waiting, only the one at the Hall speaks: he asks after the other. In a brawl the words are shouted at the
			# fighters, so one far from it says nothing (unless the night is won).
			if (not waiting or at_hall[k]) and (ledger.won() or not _talk_far_from_brawl(p)):
				cast.put(&"captain" if k == 0 else &"abbot", p)


## A man the town blames for a harm to another (not to a building), and the men of the other side beside him: the one nearest the eye.
func _talk_blame(cast: TalkCast) -> void:
	var blamed: Person = null
	for i in patrols.size():
		for side: int in [WATCH, WARDENS]:
			for v: Variant in _talk_men(i, side):
				var m := v as Person
				if blamed_plate(m) == "" or _talk_post.get(m.get_instance_id(), -1.0) == _blamed[m.get_instance_id()]:
					continue
				if blamed == null or cast.eye != Vector2.INF \
						and m.ground_pos.distance_squared_to(cast.eye) < blamed.ground_pos.distance_squared_to(cast.eye):
					blamed = m
	if blamed == null:
		return
	cast.now[&"blame"] = true
	cast.put(&"blamed", blamed)
	# The man hurt does not accuse (he may be ill or asleep, and the words speak of him): another of his side, or nobody.
	_talk_put(cast, &"accuser", _talk_men(district_of(blamed), 3 - side_of(blamed)).filter(
		func(v: Variant) -> bool: return _talk_hurt.get((v as Person).get_instance_id(), -1.0) <= _clock))


# --- reads (they change nothing) ---

## The director's clock, seconds since the night began (the gate's policy times its casts by it).
func clock() -> float:
	return _clock


## Mission seconds until the Concord is signed (0 once it has been; it waits at 0 while a captain is away).
func concord_left() -> float:
	return timeline.seconds_to("concord") if timeline != null else 0.0


## "BLAMED" while the man the town blames for a harm still shows it, else "".
func blamed_plate(p: Person) -> String:
	return "BLAMED" if is_instance_valid(p) and _blamed.get(p.get_instance_id(), -1.0) > _clock else ""


## District `i`'s patrol, or the district a man walks in (-1 for none).
func district_of(p: Person) -> int:
	return int((_of[p.get_instance_id()] as Array)[0]) if is_instance_valid(p) and _of.has(p.get_instance_id()) else -1


## The side of a patrol man (WATCH, WARDENS; 0 for none).
func side_of(p: Person) -> int:
	return int((_of[p.get_instance_id()] as Array)[1]) if is_instance_valid(p) and _of.has(p.get_instance_id()) else 0


## Replacement captain `k` waits in the Hall.
func captain_coming(k: int) -> bool:
	return _coming.has(k)


func stars_stopped() -> int:
	return ledger.brawls() if ledger != null else 0


func stars_total() -> int:
	return FeudLedger.NEED_BRAWLS


## "" with no brawl, "one" with the first.
func hint_phase() -> String:
	return "one" if stars_stopped() >= 1 else ""


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "one"])


## The map's marks: each patrol's watch lead blue with its district's grudge (edge arrow), its wardens' lead red, a pip for each other man;
## BLAMED over the man the town blames; the captains gold, edge-arrowed; the Hall.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if ledger == null:
		return out
	for i in patrols.size():
		var p: Dictionary = patrols[i]
		var firsts := [true, true]
		for side in [WATCH, WARDENS]:
			var list: Array = p.watch if side == WATCH else p.wardens
			for v: Variant in list:
				if not _alive(v) or (v as Person).inside:
					continue
				var m := v as Person
				var lead: bool = firsts[side - 1]
				firsts[side - 1] = false
				var colour := MARK_WATCH if side == WATCH else MARK_WARD
				var plate := blamed_plate(m)
				if plate != "":
					out.append(MapTag.person(m, MARK_WARD, plate, false))
				elif lead:
					out.append(MapTag.person(m, colour, _district_label(i) if side == WATCH else "WARDENS", side == WATCH))
				else:
					out.append(MapTag.pip(m, colour))
	for k in 2:
		var c := captains[k]
		if c != null and _alive(c) and not c.inside:
			out.append(MapTag.person(c, MARK_CAPTAIN, "WATCH CAPTAIN" if k == 0 else "TEMPLE CAPTAIN", true))
	if hall != null and is_instance_valid(hall):
		out.append(MapTag.place(hall.center(), MARK_HALL, "HALL", hall.height, false))
	return out


func _district_label(i: int) -> String:
	if ledger.brawled(i):
		return "BRAWL"
	return "GRUDGE %d" % roundi(ledger.grudge(i))


## The why-not banner (Mission clarity, spec 5.2; pre-flight S9): a cast of `key` at `at`, judged from the state now. For each man of an
## unbrawled district it reaches: a kind the district already holds cannot count ("THEY HAVE SEEN THAT TRICK"); a harm (kill, burn, rot) on
## a man with no other-side man nearer than his partner, or a partner too far to see it, has no one to blame ("NO ONE TO BLAME"); any
## other cast could count. "" if any man could count, or the cast reaches none. Only reads.
func why_not(key: String, at: Vector2) -> String:
	var kind := SignKinds.of(key)
	if kind == &"" or ledger == null or _concord:
		return ""
	var verbs := MissionVerbs.verbs_of(key)
	var harm := "kill" in verbs or "burn" in verbs or "rot" in verbs
	var tricked := false
	var unblamed := false
	for v: Variant in _men():
		if not _alive(v) or (v as Person).inside:
			continue
		var m := v as Person
		var d := district_of(m)
		if d < 0 or ledger.brawled(d) or not _cast_reaches(key, at, m.ground_pos):
			continue
		if ledger.kinds(d).has(kind):
			tricked = true
		elif harm and not _would_blame(m):
			unblamed = true
		else:
			return ""
	if tricked:
		return TRICK_BANNER
	return NO_ONE_BANNER if unblamed else ""


## A harm to `m` would be blamed: a living man of the other side stands nearer than his nearest partner, and the partner is near enough to see.
func _would_blame(m: Person) -> bool:
	var side := side_of(m)
	var mate := INF
	var other := INF
	for v: Variant in _men():
		if v == m or not _alive(v) or (v as Person).inside:
			continue
		var dist := (v as Person).ground_pos.distance_to(m.ground_pos)
		if side_of(v as Person) == side:
			mate = minf(mate, dist)
		else:
			other = minf(other, dist)
	return other < mate and mate <= PATROL_SIGHT * 0.74


## The strip: the Concord's countdown is the timeline's; a captain coming out of the Hall counts down too, and a Concord that is due but
## waits (a captain away, or lost for good) says so instead of sitting at 0:00.
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if timeline != null and not _concord and timeline.pending("concord") and timeline.seconds_to("concord") <= 1.0 and not captains_at_hall():
		out.append({"in": 0.0, "label": WAITS_ROW})
	for k: int in _coming.keys():
		out.append({"in": maxf(0.0, float(_coming[k].out) - _clock) * (rules.clock_rate if is_instance_valid(rules) else 1.0),
			"label": "A new captain leaves the Hall"})
	return out


## The director's actors: every patrol man and the captains.
func busy(p: Person) -> bool:
	return _men().has(p) or captains.has(p)


func report() -> Dictionary:
	var g := PackedFloat32Array()
	for i in patrols.size():
		g.append(ledger.grudge(i) if ledger != null else 0.0)
	return {"brawls": stars_stopped(), "grudge": g, "layout": layout}


## Where an info card's picture looks (Mission Info Panel): "patrol:<i>" (patrol i's men out of doors, watchmen then wardens, in the colour of the first
## one's tag), "captain:<k>" (a Truce Captain out of doors), "hall". Only what the tags mark, under the tags' own conditions.
func info_spot(key: String) -> Dictionary:
	if ledger == null:
		return super(key)
	var part := key.get_slice(":", 0)
	var i := int(key.get_slice(":", 1)) if key.contains(":") else -1
	match part:
		"patrol":
			if i < 0 or i >= patrols.size():
				return {}
			var people: Array = []
			var at := Vector2.INF
			var colour := MARK_WATCH
			for side in [WATCH, WARDENS]:
				var list: Array = patrols[i].watch if side == WATCH else patrols[i].wardens
				for v: Variant in list:
					if not _alive(v) or (v as Person).inside:
						continue
					var m := v as Person
					people.append(m)
					if at == Vector2.INF:
						at = m.ground_pos
						colour = MARK_WARD if (side == WARDENS or blamed_plate(m) != "") else MARK_WATCH
			if people.is_empty():
				return {}
			return {"at": at, "people": people, "color": colour}
		"captain":
			if i < 0 or i >= captains.size():
				return {}
			var c := captains[i]
			if c != null and _alive(c) and not c.inside:
				return {"at": c.ground_pos, "people": [c], "color": MARK_CAPTAIN}
			return {}
	if key == "hall" and hall != null and is_instance_valid(hall):
		return {"at": hall.center(), "people": [], "color": MARK_HALL}
	return super(key)

class_name ProcessionDirector
extends MissionDirector
## Act II-B of The Long Night (v0.09): the Procession. The Prince (a resident made a NOBLE) leaves the Citadel on foot
## for the ship at the dock, walking the route leg by leg, with ATTENDANTS residents about him and ESCORTS soldiers of
## the Citadel's guard closing round him. He never runs. A fright stops the walk (the escort closes in); once he is
## on his feet again he takes the route up where he left it, not home.
##
## The act's windows: he holds at the cathedral steps for the blessing (BLESSING_AT), waits at the dock for the ship
## (SHIP_AT) and then boards it -- which loses the act. The clock (TIDE_AT) ends it. His death is judged as the Warning's
## messenger's is: seen or unseen, once the cast's other victims have fallen.

## The people about him: residents who walk with him, soldiers who guard him.
const ATTENDANTS := 6
const ESCORTS := 4
## How far round the Prince the escort stands (ESCORT_CLOSE while he is frightened) and the attendants walk, in ground units.
## A calm escort stands past Crowd.DOOM_WITNESS (v0.09 Task 19), so an unseen kill turns on his attendants, who can be
## whispered away; a frightened one closes in to within it.
const ESCORT_R := 2.5
const ESCORT_CLOSE := 0.8
const ATTEND_R := 1.2
## Seconds between the director's looks at the party, and how near a leg's point counts as arrived.
const TICK := 0.5
const ARRIVE := 0.6
## An escort is re-sent only when its post has moved this far; an attendant when its place is this far off.
const ESCORT_MOVE := 0.3
const ATTEND_OFF := 0.5
## Minds the Prince is frightened in.
const FRIGHT := [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.SHELTER]

## The act's windows, in seconds from its start. The blessing: the Prince holds at the cathedral steps (leg STEPS_LEG)
## from BLESSING_AT for BLESSING_SECONDS, and up to ONLOOKERS calm citizens within ONLOOK_R of the steps watch it
## (ONLOOK_SECONDS). The ship docks at SHIP_AT: he waits at the dock's waiting ground (leg DOCK_LEG) until then. The last
## tide, TIDE_AT, is the act's clock.
const BLESSING_AT := 60.0
const BLESSING_SECONDS := 20.0
const ONLOOKERS := 10
const ONLOOK_R := 8.0
const ONLOOK_SECONDS := 20.0
const SHIP_AT := 120.0
const TIDE_AT := 150.0
const STEPS_LEG := 1
## The board's Procession (v0.11.1, R6, R8): the Prince waits inside his carriage in the Citadel's court for EMERGE_AT real seconds (the
## board divides it by the mission's stretch to get the act's seconds), and comes out to walk then; nothing of the god's reaches him
## inside. At most 40 s, the user's no-waiting rule. The Long Night's act leaves `emerge_after` 0 and he walks from the start, as ever.
## Without it a Death Mark at the first second killed him in ten.
const EMERGE_AT := 36.0
const DOCK_LEG := 3
## The map tags' colours (board tags, spec §2): the Prince gold, the cathedral steps orange, his escort steel blue, and
## the ship and anyone near enough to see him die red.
const MARK_PRINCE := Color("d8b23a")
const MARK_STEPS := Color("ff9a3a")
const MARK_ESCORT := Color("8fb8e8")
const MARK_WATCHED := Color("c8342a")

## The names a town's overrides may set (Overrides): the route's five points. Empty: the landmarks' (Aldermere); each is
## still snapped to walkable ground by `_ground()`. STEPS_LEG and DOCK_LEG keep their meaning, so a town's list has five points.
const TOWN_VARS := ["route_spots"]
var route_spots: Array = []
var prince: Person
## Seconds (the act's) the Prince keeps to his carriage; 0: he walks from the start.
var emerge_after := 0.0
var attendants: Array[Person] = []
var escorts: Array[Person] = []
## The leg of the route he is walking to (an index into `route`).
var leg := 0
var route := PackedVector2Array()
## Set by the act's events: he has got away (boarded the ship, or any other way out of the town); nobody has seen him since the alarm; the act has been judged.
var boarded := false
var unseen := true
var judged := false
## The power credited with his death (a key; "" for none).
var killed_by := ""
## The citizens called to watch the blessing.
var onlookers: Array[Person] = []
var _tick_in := 0.0
## Where he fell, waiting to be judged once the cast's other victims have fallen too.
var _fell_at := Vector2.INF
## He was killed (not merely gone: boarding, or reaching an exit while fleeing, is his escape).
var _dead := false


func _begin() -> void:
	timeline = _new_timeline()
	timeline.fired.connect(func(_id: String, label: String) -> void: rules.banner.emit(label.to_upper()))
	route = _route()
	# His events are dropped (and left off the strip) once he is dead, boarded, or if the town had nobody to be him.
	var travelling := func() -> bool: return WarningDirector._alive(prince) and not boarded
	timeline.add(BLESSING_AT, "blessing", "The blessing", _bless, travelling)
	timeline.add(SHIP_AT, "ship", "The ship docks", _ship_docks, travelling)
	timeline.add(TIDE_AT, "tide", "The last tide", Callable(), travelling)
	prince = _appoint_prince()
	if prince == null:
		return
	crowd.escaped.connect(_on_escaped)
	crowd._field.enemy_killed.connect(_on_killed)
	_place(prince, route[0])
	_gather_attendants()
	_gather_escorts()
	if emerge_after > 0.0:
		_take_inside(prince, null)
		timeline.add(emerge_after, "emerge", "The Prince comes out", _emerge, travelling)
	else:
		_sound(&"msn_fanfare", route[0])


func _ship_docks() -> void:
	_sound(&"msn_boat", route[route.size() - 1])


## The Prince steps down from his carriage (v0.11.1) at the Citadel's exit, and his walk begins at the next look.
func _emerge() -> void:
	if WarningDirector._alive(prince) and prince.inside:
		_bring_out(prince, route[0])
		prince.anchor = route[0]
		_sound(&"msn_door", route[0])
		_sound(&"msn_fanfare", route[0])


## The way to the ship, each point on walkable ground: out of the Citadel, the cathedral steps, the market's south
## side, the dock's waiting ground and the boarding point -- or the town's own five points (`route_spots`).
func _route() -> PackedVector2Array:
	var points: Array = route_spots if not route_spots.is_empty() else [
		Vector2(Places.rect(&"citadel_court").get_center().x, Places.rect(&"citadel_court").end.y + 0.6),
		Vector2(Places.rect(&"temple").get_center().x, Places.rect(&"temple").end.y + 0.5),
		Vector2(Places.rect(&"market_square").get_center().x, Places.rect(&"market_square").end.y - 0.5),
		Places.at(&"dock_wait"),
		Vector2(Places.rect(&"dock").get_center().x, Places.rect(&"dock").position.y - 0.4),
	]
	var out := PackedVector2Array()
	for at: Vector2 in points:
		out.append(_ground(at))
	return out


func _ground(at: Vector2) -> Vector2:
	var free := crowd._grid.nearest_walkable(at) if crowd._grid != null else at
	return free if free != Vector2.INF else at


## The resident nearest the Citadel is the Prince tonight. Null in a town with no resident to spare.
func _appoint_prince() -> Person:
	var pool := _residents()
	if pool.is_empty():
		return null
	var best := pool[0]
	best.profile.role = CitizenProfile.Role.NOBLE
	return best


## Living residents indoors or out of doors, nearest the Citadel first (the Prince, once made a NOBLE, is not one).
func _residents() -> Array[Person]:
	var pool: Array[Person] = []
	for p in crowd.citizens:
		if WarningDirector._alive(p) and p.profile != null and not p.inside \
				and p.profile.role == CitizenProfile.Role.RESIDENT and not reserved.has(p):
			pool.append(p)
	var citadel := Places.point(&"citadel")
	pool.sort_custom(func(a: Person, b: Person) -> bool:
		return a.ground_pos.distance_squared_to(citadel) < b.ground_pos.distance_squared_to(citadel))
	return pool


## A person set down at `at` before the first frame, with whatever walk the routine gave them dropped (as the Warning's
## watchman is), and kept there.
func _place(p: Person, at: Vector2) -> void:
	p.ground_pos = at
	p.anchor = at
	p._goal = Vector2.INF
	p._path = PackedVector2Array()
	p._target = at
	p.last_place = RoutineManager.Place.LEISURE
	p.stay_left = 1000.0


func _gather_attendants() -> void:
	for p in _residents().slice(0, ATTENDANTS):
		attendants.append(p)
		_place(p, _ring(prince.ground_pos, ATTEND_R, attendants.size() - 1, ATTENDANTS, 0.0))


## Soldiers with no corps from the Citadel's own posts (Crowd lays the soldiers out yard, walls, Citadel, patrols).
func _gather_escorts() -> void:
	var first := Crowd.POST_YARD + Crowd.POST_WALLS
	for i in range(first, mini(first + Crowd.POST_CITADEL, crowd.soldiers.size())):
		var s := crowd.soldiers[i]
		if escorts.size() < ESCORTS and WarningDirector._alive(s) and s.corps == Person.Corps.NONE and not reserved.has(s):
			escorts.append(s)
			_send_escort(s, escorts.size() - 1)


## The `i`th of `n` places on a ring of `radius` round `center`, on walkable ground. `turn` offsets the ring.
func _ring(center: Vector2, radius: float, i: int, n: int, turn: float) -> Vector2:
	return _ground(center + Vector2.from_angle(turn + TAU * float(i) / float(n)) * radius)


func frightened() -> bool:
	return WarningDirector._alive(prince) and prince.mind in FRIGHT


## The `i`th escort's post: on a ring round the Prince, closer while he is frightened.
func _escort_spot(i: int) -> Vector2:
	var r := ESCORT_CLOSE if frightened() else ESCORT_R
	return _ring(prince.ground_pos, r, i, ESCORTS, 0.5)


func _send_escort(s: Person, i: int) -> void:
	s.send_to_post(_escort_spot(i), false, true)


func step(delta: float) -> void:
	timeline.step(delta)
	# Judged once the crowd has judged its own doomed (Crowd._settle_doom()), so a cast's victims never witness each other.
	if _fell_at != Vector2.INF and crowd._doomed.is_empty():
		_judge()
	_tick_in -= delta
	if _tick_in > 0.0:
		return
	_tick_in = TICK
	_tick()


## One look at the party. Nothing happens once the Prince is dead or missing: the act's objectives judge that.
func _tick() -> void:
	if not WarningDirector._alive(prince):
		return
	if prince.inside:
		return  # still in his carriage (v0.11.1)
	_walk()
	for i in escorts.size():
		var s := escorts[i]
		if not WarningDirector._alive(s) or reserved.has(s):  # (v0.11 M1: a wish's soldier is not his to post)
			continue
		if s.held_by_god():
			continue  # whispered, confused or lured off (v0.11.1): the hold ends by itself and the next look sends him to his place
		var spot := _escort_spot(i)
		if s.anchor.distance_to(spot) > ESCORT_MOVE:
			s.send_to_post(spot, false, true)
	for i in attendants.size():
		var a := attendants[i]
		if not WarningDirector._alive(a) or not a.mind in WarningDirector.RESUMABLE:
			continue
		a.mind = Person.Mind.CALM
		a.stay_left = 1000.0
		var spot := _ring(prince.ground_pos, ATTEND_R, i, ATTENDANTS, 0.0)
		if a.anchor.distance_to(spot) > ATTEND_OFF or (not a.has_goal() and a.ground_pos.distance_to(spot) > ATTEND_OFF):
			a.walk_to(spot)


## The Prince's walk: in a calm mind he keeps to the route at a walk, taking the next leg on arriving at one -- but not
## before the blessing is over at the steps, nor before the ship has docked at the waiting ground; at the boarding point
## he boards. A fright drops his goal, so on coming round (RECOVER) he sets out for the leg he was on.
func _walk() -> void:
	if not prince.mind in WarningDirector.RESUMABLE:
		return
	var resumed := prince.mind != Person.Mind.CALM
	prince.mind = Person.Mind.CALM
	prince.stay_left = 1000.0
	var at := route[leg]
	if not resumed and not prince.has_goal() and prince.ground_pos.distance_to(at) <= ARRIVE:
		if leg >= route.size() - 1:
			_board()  # at the boarding point: nowhere further to walk
			return
		if timeline.elapsed() < _hold_until(leg):
			return  # waits here for the blessing, or the ship
		leg += 1
		at = route[leg]
		resumed = true
	if resumed or not prince.has_goal():
		prince.walk_to(at)


## When the Prince may leave leg `at`: the end of the blessing at the steps, the ship's docking at the waiting ground, else
## at once.
func _hold_until(at: int) -> float:
	match at:
		STEPS_LEG:
			return BLESSING_AT + BLESSING_SECONDS
		DOCK_LEG:
			return SHIP_AT
	return 0.0


## The blessing: the calm citizens nearest the steps turn to watch it (the Prince's own party stays with him).
func _bless() -> void:
	var steps := route[STEPS_LEG]
	var pool: Array[Person] = []
	for p in crowd.citizens:
		if WarningDirector._alive(p) and not p.inside and p.mind == Person.Mind.CALM and p != prince and not p.is_child() \
				and not attendants.has(p) and not reserved.has(p) and p.ground_pos.distance_to(steps) <= ONLOOK_R:
			pool.append(p)
	pool.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_squared_to(steps) < b.ground_pos.distance_squared_to(steps))
	for p in pool.slice(0, ONLOOKERS):
		onlookers.append(p)
		p.observe(steps, ONLOOK_SECONDS)
	_sound(&"msn_chant", steps)


## He steps aboard: out of the town by the escape path, which counts for Act II's escapes (Rules.escaped_this_act()).
func _board() -> void:
	if boarded or timeline.elapsed() < SHIP_AT:
		return
	boarded = true
	_sound(&"msn_boat", prince.ground_pos)
	crowd._field.remove(prince)
	crowd.escape(prince)


func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	if e == prince and not _dead:
		_dead = true
		_fell_at = e.ground_pos
		killed_by = rules.credited_key(kind)


## However he left the town (the ship, a river boat, an exit he fled to), he has got away.
func _on_escaped(p: Person) -> void:
	if p == prince:
		boarded = true


## Judged after the death: nobody living near enough to see it (Crowd.nearest_witness) and it was unseen.
func _judge() -> void:
	var at := _fell_at
	_fell_at = Vector2.INF
	unseen = crowd.nearest_witness(at) == null
	judged = true


## He was killed.
func fallen() -> bool:
	return _dead


## Still on his way: alive, and not yet gone.
func under_way() -> bool:
	return WarningDirector._alive(prince) and not boarded


## Loss warning: the Prince on his way to the ship (PrinceObjective: boarded, the night is lost), `ship` at ship_eta(). Only reads.
func threats() -> Array[Dictionary]:
	var out := super()
	var eta := ship_eta()
	if eta < INF:
		out.append(NightThreat.make(&"ship", "THE PRINCE SAILS", "KILL THE PRINCE", eta, prince.ground_pos))
	return out


## Mission seconds until the Prince steps aboard (_walk(), _board()): his walk to the point he is on, then each leg after it at his walk,
## each start no sooner than its hold (the blessing at the steps, the ship at the waiting ground); INF while he is in his carriage, halted
## by a fright or a power (he walks on once it ends), or gone. Only reads.
func ship_eta() -> float:
	if not under_way() or prince.inside or prince.mind != Person.Mind.CALM or timeline == null or route.is_empty():
		return INF
	var speed := maxf(prince.walk_speed, 0.05)
	var last := route.size() - 1
	var t := maxf(walk_left(prince, route[leg]) - ARRIVE / speed, 0.0)
	for k in range(leg, last):
		t = maxf(t, maxf(_hold_until(k) - timeline.elapsed(), 0.0) * timeline.stretch_factor())
		t += maxf(road_len(route[k], route[k + 1]) - ARRIVE, 0.0) / speed
	return t * mission_delta(1.0)


## Everyone who would see the Prince die where they stand: living, out of doors, within Crowd.DOOM_WITNESS (the rule
## Crowd.nearest_witness() judges by). Only reads.
func witnesses() -> Array[Person]:
	var out: Array[Person] = []
	if not WarningDirector._alive(prince):
		return out
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if is_instance_valid(p) and p != prince and p.is_alive() and not p.inside and not LawMark.unseen_by_all(p) \
					and p.ground_pos.distance_to(prince.ground_pos) <= crowd.witness_reach(p, true) * crowd.mist_share(p.ground_pos, prince.ground_pos):
				out.append(p)
	return out


## The map tags (board tags, spec §2), most important first, while he is on his way:
## - the Prince, pointed at from the edge;
## - the ship at the boarding point;
## - the cathedral steps, until he has left them;
## - a red diamond on each person near enough to see him die, and a blue one on each escort further off.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if not under_way() or route.is_empty():
		return out
	var label := "PRINCE"
	if prince.inside:
		label = "PRINCE - IN HIS CARRIAGE %s" % UiTheme.clock(maxf(emerge_after - timeline.elapsed(), 0.0) * timeline.stretch_factor())
	out.append(MapTag.person(prince, MARK_PRINCE, label, true))
	out.append(MapTag.place(route[route.size() - 1], MARK_WATCHED, "THE SHIP", 0.0, false))
	if leg <= STEPS_LEG:
		out.append(MapTag.place(route[STEPS_LEG], MARK_STEPS, "CATHEDRAL STEPS", 0.0, false))
	var seeing := witnesses()
	for p in seeing:
		out.append(MapTag.person(p, MARK_WATCHED))
	for s in escorts:
		if WarningDirector._alive(s) and not s.inside and not seeing.has(s):
			out.append(MapTag.person(s, MARK_ESCORT))
	return out


## The hint's phase (board tags, spec §3): "blessing" while he holds at the steps for it (there, in its window), "dock"
## once he is on the dock's leg, else "".
func hint_phase() -> String:
	if not under_way() or timeline == null:
		return ""
	if leg >= DOCK_LEG:
		return "dock"
	var t := timeline.elapsed()
	var at_steps := leg == STEPS_LEG and prince.ground_pos.distance_to(route[STEPS_LEG]) <= ARRIVE * 2.0
	return "blessing" if at_steps and t >= BLESSING_AT and t < BLESSING_AT + BLESSING_SECONDS else ""


## Every phase hint_phase() can return (Mission clarity, spec 6.1).
func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "dock", "blessing"])


## Read-only (Mission clarity, spec 5.1): the seconds the hint counts -- the blessing left in "blessing", the seconds to the ship's docking in
## "dock" (he boards as soon as his ship is in), else 0.
func hint_seconds() -> float:
	if not under_way() or timeline == null:
		return 0.0
	match hint_phase():
		"blessing":
			return maxf(BLESSING_AT + BLESSING_SECONDS - timeline.elapsed(), 0.0) * timeline.stretch_factor()
		"dock":
			return timeline.seconds_to("ship")
	return 0.0


const HALTS_BANNER := "THAT ONLY HALTS HIM - KILL HIM"


## Mission clarity (spec 5.1): a fright, Discord, a whisper or a lure on the Prince only halts his walk; only his death counts. Nothing
## reaches him in his carriage.
func why_not(key: String, at: Vector2) -> String:
	if not under_way() or prince.inside or not _cast_reaches(key, at, prince.ground_pos):
		return ""
	var verbs := MissionVerbs.verbs_of(key)
	if ("kill" in verbs and _may_kill(key, at, prince.ground_pos)) or "banish" in verbs or "calm" in verbs:
		return ""
	for v: String in ["scare", "lead", "confuse", "lure"]:
		if v in verbs:
			return HALTS_BANNER
	return ""


## The tour (board tags, spec §4): the Prince, the cathedral steps, the dock.
func tour() -> Array:
	var out := []
	if under_way():
		out.append([prince.ground_pos, "The Prince leaves the Citadel for his ship."])
	if route.size() > DOCK_LEG:
		out.append([route[STEPS_LEG], "The cathedral steps. He stops here to be blessed."])
		out.append([route[route.size() - 1], "The dock. Once his ship is in, he boards."])
	return out


## How the Prince's night ended, for the night's carry-over: "unseen" or "seen" for a death, else "escaped" (boarded, or
## alive when the act ended).
func report() -> Dictionary:
	if not fallen():
		return {"prince": "escaped"}
	return {"prince": "unseen" if unseen else "seen"}


func teardown() -> void:
	if is_instance_valid(crowd) and crowd._field != null and crowd._field.enemy_killed.is_connected(_on_killed):
		crowd._field.enemy_killed.disconnect(_on_killed)
	if is_instance_valid(crowd) and crowd.escaped.is_connected(_on_escaped):
		crowd.escaped.disconnect(_on_escaped)
	timeline = null  # its banner and guard lambdas hold this director: let both go


## Veil (spec 5.2): the prince -- Blight makes him ill for a while, not sent home (MissionDirector.quarry()).
func quarry(p: Person) -> bool:
	return p != null and p == prince

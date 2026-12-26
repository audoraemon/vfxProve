class_name OmensDirector
extends MissionDirector
## The Three Omens (Tier 2, spec 5.1; plan Task 5 with pre-flight S1-S8, S12, S15, S16, S19, S22, S25, F5, F7): make yourself seen. Three crowds
## of CROWD_SIZE stand talking at three of the five SPOTS (NightVariety picks one of LAYOUTS), each round a priest of Halcyon at its heart.
## Show each crowd a sign of a different kind (SignKinds) before the sermon ends at SERMON_END; OmensLedger holds the sign rules and
## WitnessLog says who saw what. This director is the world side: the crowds and priests, the 5 s explanation, the replacement priest, the
## bell's second priests, and the regathering.
##
## - A crowd: its people stand on duty in four talking groups of three round the priest (GROUP_OFF, GROUP_RING: every one of them inside a
##   death's sight of the priest and outside a Silent Doom's reach, S25), held there (_hold_all, no stroll); one moved off and back on his
##   feet walks back (S8). A free priest steadies the members within his CIRCLE (fearless, as Market Panic's wardens do), so a sign near him
##   frightens no one he can still talk to; with no priest free they can be scared away. A Will-o'-Wisp reaches them on duty (answers_lure).
## - A priest is free (S5) when he is alive, out of doors, awake and his own man (HarvestDirector.GUARD_MINDS, not in the god's hand, not
##   burning), inside his CIRCLE round the spot, and NEED_WITNESSES of the sign's witnesses from his crowd stand within CIRCLE of him. A sign
##   his free priest sees is pending: he explains it over EXPLAIN_SECONDS and it counts for nothing (OmensLedger.explained()); if he stops
##   being free meanwhile -- killed, put to sleep, lured, carried off, or his crowd pulled away -- it counts (OmensLedger.interrupted()).
## - A priest who dies or vanishes (out of the walls) is replaced once: a cleric of the Temple comes out of its door and walks to the crowd,
##   arriving about REPLACE_SECONDS after the loss. The bell's toll (the user's ruling; LanternWatch.KIND_OMEN calls on_toll()) sends a second
##   priest to every crowd not yet believing and replaces a lost one at once; a crowd never holds more than MAX_PRIESTS (S4). The Lantern
##   never turns.
## - A crowd not yet believing with fewer than NEED_WITNESSES of its living people within CIRCLE of its spot for REGATHER_AFTER seconds
##   regathers (S8): townsfolk come to see, until it has CROWD_SIZE again. No crowd is lost for good.
## - Win before lose (S3): the objectives' order [Stars, Event(sermon), Clock(dawn)] decides it; stars_stopped() is the ledger's believers.
## Only tags(), strip_rows(), the hint reads and the query helpers below are reads; they change nothing (ClarityKit.assert_read_only).

## The five vetted gathering spots in Aldermere (spec 5.1; F7: Aldermere's consts are acceptable for a DEV-only mission; each lies by the place
## it is named for, which tests/test_three_omens.gd checks through Places): the market fountain (south-east of it), the tavern yard (the west
## tavern's), the Temple steps' edge, the gate square (the Main Gate's plaza) and the mill green (by the south-west well, on the mill road;
## the mills themselves stand outside the walls). Every one has its whole crowd on open ground.
const SPOTS: Array[Vector2] = [Vector2(2.4, 7.3), Vector2(-4.9, 3.4), Vector2(1.8, -3.2), Vector2(2.7, 12.55), Vector2(-7.05, 12.55)]
## The vetted triples of SPOTS a night is drawn from (S15: NightVariety.pick(), a test walks every one with NightVariety.fixed()).
const LAYOUTS := [[0, 1, 2], [0, 1, 3], [0, 1, 4], [0, 2, 3], [0, 2, 4], [0, 3, 4], [1, 2, 3], [1, 2, 4], [1, 3, 4], [2, 3, 4]]
## Where the camera rests: among the five spots.
const CAMERA_AT := Vector2(-1.0, 5.0)

## Spec 5.1's numbers (Global Constraints table).
const CROWD_SIZE := 12
const CIRCLE := 6.0
const EXPLAIN_SECONDS := 5.0
const REGATHER_AFTER := 3.0
const SERMON_END := 240.0
## A replacement arrives about this long after the loss (spec: "about 30-40 s"): he waits in the Temple, then walks out on duty.
const REPLACE_SECONDS := 35.0
const MAX_PRIESTS := 2
## Key pieces stand at least 3 Silent Doom radii apart (spec 3.2.3).
const MIN_APART := 2.4
## The talking groups: four of three, their centres GROUP_OFF from the priest on the diagonals, each member GROUP_RING from his group's
## centre (one facing the priest): 0.9 to 1.46 from him -- outside a Doom's 0.8, inside a death's sight of 1.5 (S25).
const GROUPS := 4
const GROUP_OFF := 1.25
const GROUP_RING := 0.35
## Where a second priest stands, from the spot.
const PRIEST2_OFF := Vector2(0.0, 0.45)
## Seconds between looks at the people; how near his stand one counts as standing there (and talks).
const TICK := 0.5
const ARRIVE := 0.6
## How near his post a priest from the Temple has come (no longer NEW PRIEST).
const ARRIVE_POST := 1.0
## How long a crowd that saw the guard turn on an innocent (JUDGEMENT) shows its "?!" (spec risks, F5).
const JUDGED_SHOW := 4.0
## How many of the lay citizens nearest a spot are weighed for the regathering.
const GATHER_PICKS := 40

## Banners: the director's own after-the-fact outcomes (S9), and the why-not words a cast is told as it is made (spec 5.1).
const HELD_BANNER := "THEY HAVE SEEN THAT - SHOW THEM SOMETHING NEW"
const WEATHER_BANNER := "ONCE IS WEATHER - SHOW THEM ANOTHER SIGN"
const FEW_BANNER := "TOO FEW SAW IT"
const BELIEVE_BANNER := "THEY BELIEVE: %s"
const EXPLAINED_BANNER := "THE PRIEST EXPLAINS IT AWAY"
const GATHER_BANNER := "MORE COME TO SEE"
const PRIEST_BANNER := "A NEW PRIEST LEAVES THE TEMPLE"

## The tag colours: a crowd gold, a priest red.
const MARK_CROWD := LegendPanel.TARGET
const MARK_PRIEST := LegendPanel.DANGER

## Mission Talk: the moments and roles talk_cast() answers with (OmensScenes' words use them).
const TALK_MOMENTS: Array[StringName] = [&"sermon", &"late", &"explain", &"first", &"second", &"no_priest", &"priest_lost", &"coming",
	&"two_priests", &"alone", &"judged", &"tolled"]
const TALK_ROLES: Array[StringName] = [&"priest", &"people", &"explainer", &"believer", &"beaten", &"flock", &"newpriest", &"lonely",
	&"shocked", &"witness"]
## Seconds of the sermon left from which it is `late`.
const TALK_LATE := 45.0
## The minds in which a priest is there and yet not his own master.
const TALK_LOST := [Person.Mind.CONFUSED, Person.Mind.WHISPERED]

## The night's layout stream (S15): a test sets it in Kit.world()'s `before`; else NightVariety.of(crowd, THREE_OMENS) at setup.
var variety: NightVariety = null
## A tool's override (behaviour_check --layout=<i>, preflight S16): the LAYOUTS index to play whatever the seed draws; -1 = the draw stands.
static var forced_layout := -1
## The LAYOUTS index drawn, and its three spots (crowd i stands at spots[i]).
var layout := -1
var spots: Array[Vector2] = []
## Each crowd's people (index = crowd). Mutated in place only -- the ledger holds these arrays by reference (S7): the dead are dropped and
## the townsfolk who regather appended. A body may be freed: read each through MissionDirector._alive().
var crowds: Array = []
## True while on_toll runs: the priests it calls come without their own banner.
var _tolling := false
## Each crowd's priests (S4: index = crowd, at most MAX_PRIESTS each, a coming one among them). The lost are dropped.
var priests: Array = []
var ledger: OmensLedger
## Who saw which sign (S22: never `log`, which would shadow @GlobalScope.log()).
var witness_log: WitnessLog

## Each crowd's twelve stands round its spot, and its four group centres.
var _stands: Array = []
var _centres: Array = []
## A person's instance id -> [crowd, stand index] (a member) or his post (a priest).
var _stand_of := {}
var _post_of := {}
## Each crowd's explanation under way: {} or {"left": seconds, "e": the pending event, "plate": shown as explaining}.
var _explain: Array[Dictionary] = []
## Seconds each crowd has had fewer than NEED_WITNESSES near its spot.
var _low: Array[float] = []
## Each crowd's once-only walking replacement is spent.
var _replaced: Array[bool] = []
## The priests who stood at their crowd before it believed, by instance id. Only the talk reads it.
var _preached := {}
## The priests on their way from the Temple, by instance id: {"crowd", "out": the clock he walks out at, "walk": the walk's seconds}.
var _coming := {}
## When each crowd last saw a JUDGEMENT sign (-INF for never).
var _judged: Array[float] = []
## Events heard from the WitnessLog and not yet offered.
var _queue: Array[Dictionary] = []
var _clock := 0.0
var _tick_in := 0.0


func _begin() -> void:
	witness_log = WitnessLog.new().setup(rules, crowd)
	witness_log.event_logged.connect(_on_event)
	if variety == null:
		variety = NightVariety.of(crowd, MissionBook.THREE_OMENS)
		if forced_layout >= 0:
			variety = NightVariety.fixed([forced_layout], crowd._seed if crowd != null else 0, MissionBook.THREE_OMENS)
	var picked: Array = variety.pick(LAYOUTS)
	layout = LAYOUTS.find(picked)
	for k: int in picked:
		spots.append(SPOTS[k])
	timeline = _new_timeline()
	timeline.add(SERMON_END, "sermon", "The sermon ends")
	var taken: Array = []
	for i in spots.size():
		_lay_out(i)
		var members: Array[Person] = []
		crowds.append(members)
		var list: Array[Person] = []
		priests.append(list)
		_explain.append({})
		_low.append(0.0)
		_replaced.append(false)
		_judged.append(-INF)
		var priest := _priest_near(spots[i], taken)
		if priest != null:
			taken.append(priest)
			_appoint_priest(i, priest)
			_place(priest, _post_of[priest.get_instance_id()])
			_preached[priest.get_instance_id()] = true
	for i in spots.size():
		var k := 0
		for p in _lay_near(spots[i], crowd.citizens.size(), taken):
			if k >= CROWD_SIZE:
				break
			taken.append(p)
			_appoint_member(i, p, k)
			_place(p, (_stands[i] as Array)[k])
			k += 1
	ledger = OmensLedger.new().setup(crowds)
	rules.banner.emit("THREE CROWDS GATHER")


## Crowd `i`'s stands and group centres round its spot (S25), each on walkable ground.
func _lay_out(i: int) -> void:
	var h := spots[i]
	var stands: Array[Vector2] = []
	var centres: Array[Vector2] = []
	for g in GROUPS:
		var c := h + Vector2.from_angle(PI / 4.0 + float(g) * TAU / float(GROUPS)) * GROUP_OFF
		centres.append(c)
		var toward := (h - c).normalized()
		for j in 3:
			stands.append(_walkable(c + toward.rotated(float(j) * TAU / 3.0) * GROUP_RING))
	_stands.append(stands)
	_centres.append(centres)


## `p` stands at `at` now, on duty there, with no walk to make (go_duty() alone would path him to the nearest cells and leave him a little off
## his stand: a crowd placed so must stay inside a death's sight of its priest and outside a Doom's reach, S25).
func _place(p: Person, at: Vector2) -> void:
	p.go_duty(at)
	_set_down(p, at)


## `p` is crowd `i`'s member at stand `k`: on duty, and a Will-o'-Wisp's light reaches him from its whole reach.
func _appoint_member(i: int, p: Person, k: int) -> void:
	(crowds[i] as Array).append(p)
	_stand_of[p.get_instance_id()] = [i, k]
	p.answers_lure = true
	p.lure_reach = WillOWisp.LURE_REACH


## `p` is one of crowd `i`'s priests (at most MAX_PRIESTS; the first at the spot, the second beside it), a cleric in Halcyon's robe. False
## when the crowd has its priests already.
func _appoint_priest(i: int, p: Person) -> bool:
	var list: Array = priests[i]
	if list.size() >= MAX_PRIESTS:
		return false
	var post := spots[i]
	for v: Variant in list:
		if _post_of.get((v as Object).get_instance_id() if is_instance_valid(v) else 0, Vector2.INF) == spots[i]:
			post = _walkable(spots[i] + PRIEST2_OFF)
	list.append(p)
	_post_of[p.get_instance_id()] = post
	if p.profile != null and not CitizenProfile.is_clergy(p.profile.role):
		p.profile.role = CitizenProfile.Role.CLERGY
	p.answers_lure = true
	p.lure_reach = WillOWisp.LURE_REACH
	return true


## A cleric out of doors nearest `at`, none of `exclude`, else the lay citizen nearest it; null for none.
func _priest_near(at: Vector2, exclude: Array) -> Person:
	var p := _citizen_near(at, CitizenProfile.Role.CLERGY, exclude)
	if p == null:
		p = _citizen_near(at, CitizenProfile.Role.MONK, exclude)
	if p == null:
		var lay := _lay_near(at, 1, exclude)
		p = lay[0] if not lay.is_empty() else null
	return p


func _on_event(e: Dictionary) -> void:
	_queue.append(e)


## One step (plan Task 5): the log's clock, the new signs offered to the ledger, the explanations, the people held, the regathering, the
## replacements, then the sermon's clock. The objectives judge after it (S3).
func step(delta: float) -> void:
	_clock += delta
	witness_log.step(delta)
	var q := _queue
	_queue = []
	for e in q:
		_offer(e)
	_step_explain(delta)
	_tick_in -= delta
	if _tick_in <= 0.0:
		_tick_in = TICK
		_hold(_evacuation_began())
	_step_regather(delta)
	_step_priests()
	_step_leaving()
	timeline.step(delta)


## A sign: each crowd's priest free or not (S5), the ledger's results acted on.
func _offer(e: Dictionary) -> void:
	var kind: StringName = e.get("kind", &"")
	if kind == &"" or (e.get("witnesses", []) as Array).is_empty():
		return  # nothing a mortal reads as a sign (a death no cast claims, a cloak)
	if kind == &"judgement":
		for i in crowds.size():
			for w: Variant in e.witnesses:
				if (crowds[i] as Array).has(w):
					_judged[i] = _clock
					break
	var free: Array[bool] = []
	for i in crowds.size():
		free.append(_free(i, e))
	for r: Dictionary in ledger.offer(e, free):
		var i := int(r.crowd)
		match r.result:
			&"pending":
				_explain[i] = {"left": EXPLAIN_SECONDS, "e": e, "plate": not _held_elsewhere(i, kind)}
			&"believe", &"opened", &"held_kind":
				_explain[i] = {}  # the ledger dropped any pending sign of this crowd
				_result(r)
			_:
				pass  # too_few and other_crowd change nothing; a pending sign stays pending


## The explanations run on: one whose priest stopped being free counts (interrupted), one that ran its time is explained away.
func _step_explain(delta: float) -> void:
	for i in _explain.size():
		var x: Dictionary = _explain[i]
		if x.is_empty():
			continue
		if not _free(i, x.e):
			_explain[i] = {}
			_result(ledger.interrupted(i))
			continue
		x.left = float(x.left) - delta
		if float(x.left) <= 0.0:
			_explain[i] = {}
			ledger.explained(i)
			if bool(x.plate):
				rules.banner.emit(EXPLAINED_BANNER)


func _result(r: Dictionary) -> void:
	if r.result == &"believe":
		var kind := ledger.kind_of(int(r.crowd))
		rules.banner.emit(BELIEVE_BANNER % kind_words(kind))
		_sound(&"msn_gather", spots[int(r.crowd)])


## The kind as the tags and banners say it: "ONE FATE".
static func kind_words(kind: StringName) -> String:
	return String(kind).replace("_", " ").to_upper()


## Another crowd already holds `kind` (OmensLedger's rule, read through kind_of()).
func _held_elsewhere(i: int, kind: StringName) -> bool:
	for j in crowds.size():
		if j != i and ledger.kind_of(j) == kind:
			return true
	return false


## A copy of crowd `i`'s opener ({kind, time} of the last sign that did not convince, {} if none) -- a read for the policies.
func opener_of(i: int) -> Dictionary:
	return ledger.opener(i)


## Whether priest `v` stands his ground for crowd `i` (public read of the guard test).
func on_guard(v: Variant, i: int) -> bool:
	return _on_guard(v, i)


## The mission clock in seconds (a read for the policies).
func clock() -> float:
	return _clock


## Priest `v` stands his ground for crowd `i` (S5 without the witnesses): alive, out of doors, awake, his own man, inside the circle.
func _on_guard(v: Variant, i: int) -> bool:
	if not _alive(v):
		return false
	var p := v as Person
	return not p.inside and p.mind in HarvestDirector.GUARD_MINDS and not p.held_by_god() and not p.burning() \
		and p.ground_pos.distance_to(spots[i]) <= CIRCLE


## Some priest of crowd `i` is free to explain `e` (S5): on guard, with NEED_WITNESSES of its witnesses from his crowd -- alive and out of
## doors -- within CIRCLE of him. Only reads.
func _free(i: int, e: Dictionary) -> bool:
	for v: Variant in priests[i]:
		if not _on_guard(v, i):
			continue
		var at := (v as Person).ground_pos
		var n := 0
		for w: Variant in e.get("witnesses", []):
			if _alive(w) and not (w as Person).inside and (crowds[i] as Array).has(w) and (w as Person).ground_pos.distance_to(at) <= CIRCLE:
				n += 1
		if n >= OmensLedger.NEED_WITNESSES:
			return true
	return false


## Every TICK: the priests and the crowds kept at their places, out of the town's flight (`evacuating`: the first look after it began); a
## priest held fearless, and every member a priest on guard steadies; one moved off and back on his feet walks back; a member at his stand talks.
func _hold(evacuating: bool) -> void:
	for i in crowds.size():
		_hold_all(priests[i], evacuating)
		_hold_all(crowds[i], evacuating)
		var guards: Array[Person] = []
		for v: Variant in priests[i]:
			if not _alive(v) or (v as Person).inside:
				continue
			var p := v as Person
			if not p.held_by_god():
				p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)
			_back_to(p, _post_of.get(p.get_instance_id(), spots[i]))
			if _on_guard(p, i):
				guards.append(p)
		for v: Variant in crowds[i]:
			if not _alive(v) or (v as Person).inside:
				continue
			var p := v as Person
			var steadied := false
			for g in guards:
				steadied = steadied or g.ground_pos.distance_to(p.ground_pos) <= CIRCLE
			if steadied:
				p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)
			elif p.fearless_left <= HarvestDirector.HOLD_POST:
				p.fearless_left = 0.0
			var stand := stand_of(p)
			_back_to(p, stand)
			var g := _group_centre(p)
			p.chat_at = g if p.mind == Person.Mind.DUTY and p.ground_pos.distance_to(stand) <= ARRIVE else Vector2.INF


## `p` back on his feet -- not in the god's hand, not asleep or burning -- walks back on duty to `at` (a lured man is left to the light).
func _back_to(p: Person, at: Vector2) -> void:
	if p.held_by_god() or not p.can_take_duty() or at == Vector2.INF:
		return
	if p.mind in RECALL_MINDS or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(at) > 0.3):
		p.go_duty(at)


## A crowd not yet believing that has had fewer than NEED_WITNESSES near its spot for REGATHER_AFTER regathers (S8).
func _step_regather(delta: float) -> void:
	for i in crowds.size():
		if ledger.kind_of(i) != &"":
			_low[i] = 0.0
			continue
		_low[i] = _low[i] + delta if near_count(i) < OmensLedger.NEED_WITNESSES else 0.0
		if _low[i] >= REGATHER_AFTER:
			_low[i] = 0.0
			_regather(i)


## Crowd `i` is filled to CROWD_SIZE again: its dead dropped (in place: the ledger holds the array), the lay citizens nearest its spot with
## a way to it take the empty stands and walk there on duty.
func _regather(i: int) -> void:
	var members: Array = crowds[i]
	var held := {}
	for k in range(members.size() - 1, -1, -1):
		if not _alive(members[k]):
			members.remove_at(k)
		else:
			held[int((_stand_of.get((members[k] as Person).get_instance_id(), [i, -1]) as Array)[1])] = true
	var want := CROWD_SIZE - members.size()
	if want <= 0:
		return
	var came := 0
	var free_stands: Array[int] = []
	for k in CROWD_SIZE:
		if not held.has(k):
			free_stands.append(k)
	for p in _lay_near(spots[i], GATHER_PICKS, _busy()):
		if came >= want or free_stands.is_empty():
			break
		var k: int = free_stands.pop_front()
		var stand: Vector2 = (_stands[i] as Array)[k]
		if crowd._grid != null and crowd._grid.path(p.ground_pos, stand).is_empty():
			free_stands.push_front(k)
			continue
		_appoint_member(i, p, k)
		p.go_duty(stand)
		came += 1
	if came > 0:
		rules.banner.emit(GATHER_BANNER)


## The priests: the lost dropped and (once, while the crowd does not believe) replaced from the Temple; the waiting ones walk out in time.
func _step_priests() -> void:
	for i in crowds.size():
		var list: Array = priests[i]
		for k in range(list.size() - 1, -1, -1):
			var v: Variant = list[k]
			if not _lost(v):
				continue
			list.remove_at(k)
			if is_instance_valid(v):
				_coming.erase((v as Object).get_instance_id())
				if (v as Person).is_alive() and Walls.outside((v as Person).ground_pos):
					send_off(v)
			if ledger.kind_of(i) == &"" and not _replaced[i]:
				_replaced[i] = true
				_call_priest(i, REPLACE_SECONDS)
	var door := lantern_door()
	for v: Variant in _all_priests():
		var id := (v as Object).get_instance_id()
		if not _coming.has(id):
			continue
		var p := v as Person
		var c: Dictionary = _coming[id]
		if p.inside and _clock >= float(c.out):
			_bring_out(p, door)
			p.go_duty(_post_of[id])
		if not p.inside and p.ground_pos.distance_to(_post_of[id]) <= ARRIVE_POST:
			_note_preacher(id, int(c.crowd))
			_coming.erase(id)


## `v`, a priest, is gone for his crowd: dead, freed, out of the walls (carried off or banished), or leaving the map.
func _lost(v: Variant) -> bool:
	if not _alive(v):
		return true
	var p := v as Person
	return is_leaving(p) or (not p.inside and Walls.outside(p.ground_pos))


## A priest for crowd `i` from the Temple: a cleric nearest its door, else the lay citizen nearest it. He waits inside until `arrive_in` less
## his walk, then walks out of the door to the crowd; `arrive_in` 0 sends him out at once. Nothing when the crowd has its priests.
func _call_priest(i: int, arrive_in: float) -> void:
	if (priests[i] as Array).size() >= MAX_PRIESTS:
		return
	var door := lantern_door()
	var p := _priest_near(door, _busy())
	if p == null or not _appoint_priest(i, p):
		return
	var id := p.get_instance_id()
	var walk := road_len(door, _post_of[id]) / Person.PANIC_SPEED
	_coming[id] = {"crowd": i, "out": _clock + maxf(0.0, arrive_in - walk), "walk": walk}
	_set_down(p, door)
	_ride_in(p)
	if not _tolling:
		rules.banner.emit(PRIEST_BANNER)


## The bell tolls (the user's ruling; LanternWatch.KIND_OMEN calls it, and the Lantern never turns): for every crowd not yet believing, a
## priest still coming stands at his post at once, a lost one is replaced at once, and a second priest walks out of the Temple. Never more
## than MAX_PRIESTS a crowd (Review Focus 4).
func on_toll() -> void:
	_tolling = true  # the Lantern's OMEN_BANNER says it once: no banner per priest
	_step_priests()
	for i in crowds.size():
		if ledger.kind_of(i) != &"":
			continue
		for v: Variant in priests[i]:
			var id := (v as Object).get_instance_id()
			if _coming.has(id):
				_arrive_now(v as Person)
		if (priests[i] as Array).is_empty():
			_call_priest(i, 0.0)
			for v: Variant in priests[i]:
				_arrive_now(v as Person)
		_call_priest(i, 0.0)
		_step_priests()
	_tolling = false


## A coming priest stands at his post now.
func _arrive_now(p: Person) -> void:
	var id := p.get_instance_id()
	if _coming.has(id):
		_note_preacher(id, int((_coming[id] as Dictionary).crowd))
	_coming.erase(id)
	var post: Vector2 = _post_of[id]
	if p.inside:
		_bring_out(p, post)
	_place(p, post)


## A priest has come to crowd `i`: noted if it does not believe yet.
func _note_preacher(id: int, i: int) -> void:
	if ledger.kind_of(i) == &"":
		_preached[id] = true


## Everyone at work for the night: every crowd's people and every priest (a new one or a townsman come to see is none of them).
func _busy() -> Array:
	var out: Array = []
	for i in crowds.size():
		out.append_array(crowds[i])
		out.append_array(priests[i])
	return out


func _all_priests() -> Array:
	var out: Array = []
	for list: Array in priests:
		for v: Variant in list:
			if is_instance_valid(v):
				out.append(v)
	return out


func teardown() -> void:
	if witness_log != null:
		if witness_log.event_logged.is_connected(_on_event):
			witness_log.event_logged.disconnect(_on_event)
		witness_log.teardown()


# --- Mission Talk (read only; MissionTalk adds its own moments) ---

func talk_rows() -> Array:
	return OmensScenes.ROWS


## Who is who tonight and which of TALK_MOMENTS are true now. A scene's people are of one crowd, and two crowds may stand near enough to
## answer each other, so each group of roles is taken from one crowd, the one nearest the eye.
func talk_cast(cast: TalkCast) -> void:
	if ledger == null:
		return
	var open: Array[int] = []
	var believing: Array[int] = []
	for i in crowds.size():
		if ledger.kind_of(i) == &"":
			open.append(i)
			cast.places.append(spots[i])
		else:
			believing.append(i)
	if believing.size() >= 1:
		cast.now[&"first"] = true
	if believing.size() >= 2:
		cast.now[&"second"] = true
	if rules.lantern != null and rules.lantern.tolled:
		cast.now[&"tolled"] = true
	_talk_sermon(cast, open)
	_talk_believers(cast, believing)
	_talk_flock(cast, open)
	_talk_newpriest(cast)
	_talk_shocked(cast)


## Crowd `i`'s priests who stand at their place and preach: on guard, and not still on the way from the Temple.
func _talk_preachers(i: int) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in priests[i]:
		if _talk_there(v) and _on_guard(v, i) and not is_coming(v as Person):
			out.append(v as Person)
	return out


## Of the crowds `of`, the one whose spot is nearest the eye (the first when nobody knows where that is); -1 for none.
func _talk_nearest(cast: TalkCast, of: Array[int]) -> int:
	var best := -1
	for i in of:
		if best < 0 or cast.eye != Vector2.INF and spots[i].distance_squared_to(cast.eye) < spots[best].distance_squared_to(cast.eye):
			best = i
	return best


## The sermon the talk follows: of the open crowds with a preacher, one that is explaining a sign, else one that still has its listeners.
func _talk_sermon(cast: TalkCast, open: Array[int]) -> void:
	var preached: Array[int] = []
	var explained: Array[int] = []
	var heard: Array[int] = []
	var lonely: Array[int] = []
	for i in open:
		if _talk_preachers(i).is_empty():
			continue
		preached.append(i)
		if explaining(i):
			explained.append(i)
		if near_count(i) < OmensLedger.NEED_WITNESSES:
			lonely.append(i)
		else:
			heard.append(i)
	var alone := _talk_nearest(cast, lonely)
	if alone >= 0:
		cast.now[&"alone"] = true
		cast.put(&"lonely", _talk_preachers(alone)[0])
	var i := _talk_nearest(cast, explained if not explained.is_empty() else heard if not heard.is_empty() else preached)
	if i < 0:
		return
	var preachers := _talk_preachers(i)
	for p in preachers:
		cast.put(&"priest", p)
	for v: Variant in crowds[i]:
		if _talk_there(v) and (v as Person).ground_pos.distance_to(stand_of(v as Person)) <= ARRIVE:
			cast.put(&"people", v)
	if sermon_left() > 0.0:
		cast.now[&"sermon"] = true
		if sermon_left() <= TALK_LATE:
			cast.now[&"late"] = true
	if explaining(i):
		cast.now[&"explain"] = true
		cast.put(&"explainer", preachers[0])
	if preachers.size() >= 2:
		cast.now[&"two_priests"] = true


## The people of one crowd that believes, and the priest who preached to them before they did, while he is his own man.
func _talk_believers(cast: TalkCast, believing: Array[int]) -> void:
	var i := _talk_nearest(cast, believing)
	if i < 0:
		return
	_talk_put(cast, &"believer", crowds[i])
	for v: Variant in priests[i]:
		if _talk_there(v) and _preached.has((v as Person).get_instance_id()) and (v as Person).mind in HarvestDirector.GUARD_MINDS:
			cast.put(&"beaten", v)


## The open crowd left without its priest: none living has come to it, or he stands by it and is not his own master.
func _talk_flock(cast: TalkCast, open: Array[int]) -> void:
	var gone: Array[int] = []
	var lost: Array[int] = []
	var bare: Array[int] = []
	for i in open:
		if not _talk_preachers(i).is_empty():
			continue
		bare.append(i)
		var living := false
		var astray := false
		for v: Variant in priests[i]:
			if not _alive(v) or is_coming(v as Person):
				continue
			living = true
			var p := v as Person
			astray = astray or _talk_there(p) and p.ground_pos.distance_to(spots[i]) <= CIRCLE and p.mind in TALK_LOST and p.state == DummyEnemy.State.WANDER
		if not living:
			gone.append(i)
		elif astray:
			lost.append(i)
	var i := _talk_nearest(cast, gone + lost if not gone.is_empty() or not lost.is_empty() else bare)
	if i < 0:
		return
	_talk_put(cast, &"flock", crowds[i])
	if gone.has(i):
		cast.now[&"no_priest"] = true
	if lost.has(i):
		cast.now[&"priest_lost"] = true


## A new priest on his way, out of doors and his own man.
func _talk_newpriest(cast: TalkCast) -> void:
	for i in priests.size():
		for v: Variant in priests[i]:
			if _talk_there(v) and is_coming(v as Person) and (v as Person).mind in HarvestDirector.GUARD_MINDS:
				cast.now[&"coming"] = true
				cast.put(&"newpriest", v)


## The crowd that has just seen the guard turn on an innocent (the one with its "?!").
func _talk_shocked(cast: TalkCast) -> void:
	var saw: Array[int] = []
	for i in crowds.size():
		if _clock - _judged[i] <= JUDGED_SHOW:
			saw.append(i)
	var i := _talk_nearest(cast, saw)
	if i < 0:
		return
	cast.now[&"judged"] = true
	_talk_put(cast, &"shocked", crowds[i])


# --- reads (they change nothing) ---

## Mission seconds until the sermon ends (0 once it has).
func sermon_left() -> float:
	return timeline.seconds_to("sermon") if timeline != null else 0.0


## Crowd `i`'s priest is explaining a sign now: seconds of it left, 0 for none.
func explain_left(i: int) -> float:
	return float(_explain[i].get("left", 0.0)) if i < _explain.size() else 0.0


## Crowd `i`'s priest shows he is explaining (the speech plate and its ring, F5): a sign that could still make the crowd believe -- not of a
## kind another crowd holds (Task 4's minor: the ledger has such a sign pending too, but no explanation of it is shown).
func explaining(i: int) -> bool:
	return i < _explain.size() and not _explain[i].is_empty() and bool(_explain[i].plate)


## Living people of crowd `i` within CIRCLE of its spot.
func near_count(i: int) -> int:
	var n := 0
	for v: Variant in crowds[i]:
		if _alive(v) and not (v as Person).inside and (v as Person).ground_pos.distance_to(spots[i]) <= CIRCLE:
			n += 1
	return n


## A member's stand, or Vector2.INF for one not of a crowd.
func stand_of(p: Person) -> Vector2:
	var at: Variant = _stand_of.get(p.get_instance_id())
	if at == null:
		return Vector2.INF
	return (_stands[int(at[0])] as Array)[int(at[1])]


## A priest's post, or Vector2.INF.
func post_of(p: Person) -> Vector2:
	return _post_of.get(p.get_instance_id(), Vector2.INF)


## Priest `p` is on his way from the Temple (waiting inside, or walking) and not yet at his crowd.
func is_coming(p: Person) -> bool:
	return is_instance_valid(p) and _coming.has(p.get_instance_id())


func _group_centre(p: Person) -> Vector2:
	var at: Variant = _stand_of.get(p.get_instance_id())
	if at == null:
		return Vector2.INF
	return (_centres[int(at[0])] as Array)[int(at[1]) / 3]


func stars_stopped() -> int:
	return ledger.believers() if ledger != null else 0


func stars_total() -> int:
	return 3


## "" with no crowd believing, "one" and "two" as they come (OmensText has their lines).
func hint_phase() -> String:
	var n := stars_stopped()
	return "one" if n == 1 else "two" if n == 2 else ""


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "one", "two"])


## The verbs that take a priest out of his crowd's hands (a kill is judged by _may_kill() on its own).
const DISABLING := ["hold", "lure", "confuse", "lead", "banish"]


## The why-not banner (Mission clarity, spec 5.1; pre-flight S9): a cast made now, judged from its key, its point and the state of the crowds
## alone -- it runs before the witnesses and the ledger have heard of the sign, so it predicts. For each crowd not yet believing that could see
## it: "TOO FEW SAW IT" with fewer than NEED_WITNESSES within its sight; else, by the ledger's own rule (OmensLedger.peek) with the priest away,
## "THEY HAVE SEEN THAT" for a held kind (a free priest too: no plate shows for it), and for a sign that would believe or only open, "THE PRIEST
## EXPLAINS IT AWAY" when a free priest in reach stays free through the cast (a cast that kills or takes him from his crowd leaves him no say),
## else "ONCE IS WEATHER" for an opener (and "" for a belief). "" if the cast could count for any crowd, or reaches none. A cast whose sign is
## the death itself (a mark, a doom) has no sight to count and is never "too few". Only reads.
func why_not(key: String, at: Vector2) -> String:
	var kind := SignKinds.of(key)
	if kind == &"" or ledger == null:
		return ""
	var sight := _sign_sight(key)
	var look := maxf(sight, Crowd._cast_radius(key) + (Crowd.DOOM_WITNESS if sight < 0.0 else 0.0))  # a death is seen from near its body
	var text := ""
	for i in crowds.size():
		if ledger.kind_of(i) != &"":
			continue
		var saw := _saw(i, at, look, sight)
		if saw == 0:
			continue  # none of its people could see it: the ledger would hear nothing
		var said := ""
		if sight >= 0.0 and saw < OmensLedger.NEED_WITNESSES:
			said = FEW_BANNER
		else:
			said = _verdict(i, key, kind, at, look, sight)
		if said == "":
			return ""
		if text == "":
			text = said
	return text


## How far a sign of `key` is seen from (spec 4.1: the power's reach for a loud one, the quiet sign's sight for a quiet one); -1 for a sign that
## is the death itself.
static func _sign_sight(key: String) -> float:
	if WitnessLog.KILL_QUIET.has(key):
		return -1.0
	if PowerBook.is_quiet(key):
		return Suspicion.QUIET_SIGN_SIGHT
	return float((PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT) as Array)[0])


## Whether living, out-of-doors `p` is within sight of a sign at `at`: for a sign with a sight, the way WitnessLog counts it (the sight scaled by
## the town's sight_scale_at: day, night, dusk); for a death (`sight` < 0) within `look`.
func _in_sight(v: Variant, at: Vector2, look: float, sight: float) -> bool:
	if not _alive(v):
		return false  # a dead member may be freed yet still listed: touch nothing before this
	var p := v as Person
	var reach := look if sight < 0.0 else sight * crowd.sight_scale_at(p.ground_pos, at)
	return not p.inside and p.ground_pos.distance_to(at) <= reach


## Crowd `i`'s living people out of doors within sight of `at`.
func _saw(i: int, at: Vector2, look: float, sight: float) -> int:
	var n := 0
	for v: Variant in crowds[i]:
		if _in_sight(v, at, look, sight):
			n += 1
	return n


## What the ledger would do with the sign for crowd `i` (4 or more saw it, or it cannot be told), as banner words.
func _verdict(i: int, key: String, kind: StringName, at: Vector2, look: float, sight: float) -> String:
	var how := ledger.peek(i, kind, _clock)
	if how == &"held_kind":
		return HELD_BANNER
	if _priest_explains(i, key, at, look, sight):
		return EXPLAINED_BANNER
	return WEATHER_BANNER if how == &"opened" else ""


## A priest of crowd `i` is free to explain a sign of `key` at `at` (S5, from the state now) and the cast leaves him free.
func _priest_explains(i: int, key: String, at: Vector2, look: float, sight: float) -> bool:
	var verbs := MissionVerbs.verbs_of(key)
	var takes := false
	for v: String in DISABLING:
		takes = takes or v in verbs
	for v: Variant in priests[i]:
		if not _on_guard(v, i):
			continue
		var g := (v as Person).ground_pos
		var n := 0
		for w: Variant in crowds[i]:
			if _in_sight(w, at, look, sight) and (w as Person).ground_pos.distance_to(g) <= CIRCLE:
				n += 1
		if n < OmensLedger.NEED_WITNESSES or _may_kill(key, at, g) or (takes and _cast_reaches(key, at, g)):
			continue
		return true
	return false


## The map's marks (spec 5.1, F5): each crowd's spot -- "?" while it is unconvinced ("?!" for a while after it saw the guard turn on an
## innocent), "THEY BELIEVE: <KIND>" once it believes; each priest of a crowd not yet believing, red, PRIEST (EXPLAINING with the ring that
## fills over the 5 s, NEW PRIEST while he comes).
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for i in crowds.size():
		var kind := ledger.kind_of(i) if ledger != null else &""
		if kind != &"":
			out.append(MapTag.place(spots[i], MARK_CROWD, "THEY BELIEVE: %s" % kind_words(kind), 0.0, false))
			continue
		out.append(MapTag.place(spots[i], MARK_CROWD, "?!" if _clock - _judged[i] <= JUDGED_SHOW else "?", 0.0, true))
		var shown := false
		for v: Variant in priests[i]:
			if not _alive(v) or (v as Person).inside:
				continue
			var p := v as Person
			var label := "PRIEST"
			var tag := MapTag.person(p, MARK_PRIEST, label, true)
			if is_coming(p):
				tag.label = "NEW PRIEST"
			elif not shown and explaining(i) and _on_guard(p, i):
				shown = true
				tag.label = "PRIEST - EXPLAINING"
				tag.ring = clampf(1.0 - explain_left(i) / EXPLAIN_SECONDS, 0.0, 1.0)
			out.append(tag)
	return out


## The strip: each priest coming from the Temple, when he reaches his crowd (mission seconds).
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v: Variant in _all_priests():
		var id := (v as Object).get_instance_id()
		if not _coming.has(id) or not _alive(v):
			continue
		var c: Dictionary = _coming[id]
		var p := v as Person
		var left := (maxf(0.0, float(c.out) - _clock) + float(c.walk)) if p.inside else walk_left(p, _post_of[id])
		out.append({"in": left * (rules.clock_rate if is_instance_valid(rules) else 1.0), "label": "A new priest reaches the crowd"})
	return out


## The director's actors: every priest and every crowd's people.
func busy(p: Person) -> bool:
	return _busy().has(p)


func report() -> Dictionary:
	var kinds := PackedStringArray()
	for i in crowds.size():
		kinds.append(String(ledger.kind_of(i)) if ledger != null else "")
	return {"believe": kinds, "layout": layout}


## Where an info card's picture looks (Mission Info Panel): "crowd:<i>" (crowd i's spot, gold), "priest:<i>" (the first priest of crowd i out of doors,
## red, while that crowd does not yet believe). Only what the tags mark, under the tags' own conditions.
func info_spot(key: String) -> Dictionary:
	var i := int(key.get_slice(":", 1)) if key.contains(":") else -1
	if i < 0 or i >= crowds.size() or i >= spots.size():
		return super(key)
	match key.get_slice(":", 0):
		"crowd":
			return {"at": spots[i], "people": [], "color": MARK_CROWD}
		"priest":
			if ledger != null and ledger.kind_of(i) != &"":
				return {}
			for v: Variant in priests[i]:
				if _alive(v) and not (v as Person).inside:
					var p := v as Person
					return {"at": p.ground_pos, "people": [p], "color": MARK_PRIEST}
			return {}
	return super(key)

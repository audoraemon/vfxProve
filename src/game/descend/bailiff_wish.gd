class_name BailiffWish
extends Wish
## "Stop the bailiff" (v0.11 M2, mission spec §5, Rescue): a timed wish. It waits until engaged -- the bailiff's or the home's
## tag clicked, or a power cast within ENGAGE_REACH of either -- then the bailiff, a free soldier at least MIN_WALK from the
## wisher's home and no more than MAX_ROUTE of street from it, walks there to seize what they owe. Stop him (dead), turn him
## (RescueWish.TURNED: the god's own effects), or keep him from the door until SECONDS run out, and it is granted. His reaching
## the door fails it; so does the wisher dying (Wish). A town order taking him off the errand (the rally, a post) sends him back
## on it. Engagement is judged first, as Save my child's: the bailiff felled by the god's own cast before it was engaged engages
## and grants it; felled by any other hand before, it fails.
## Trait Wishes: params "label" and "home_label", the tags' words (BAILIFF and HOME by default); "walkers" (1) and "goal" ("home" or
## "gate"): with goal "gate" the walkers are `walkers` lay citizens (carters), not soldiers, sent to the town gate nearest the bell tower
## that gives that many, and the wish reads the same -- stopped, turned or kept from the gate until SECONDS run out grants it; one at the
## gate fails it.

## The most time he has to reach the door once engaged (v0.11 M2): a cap, not a countdown the player is shown -- from MIN_WALK he
## reaches it in about 16 s (the median of sixteen seeded towns), so a bailiff left alone is at the door long before it runs out.
const SECONDS := 50.0
## How near a cast must land to the bailiff or the home to engage the wish (v0.11 M2).
const ENGAGE_REACH := 2.0
## How near the door counts as there (v0.11 M2).
const HOME_REACH := 1.0
## How far from the home he starts at least (v0.11 M2): 20 units is a walk of some 16 s after engagement, fair for a click.
const MIN_WALK := 20.0
## How long his route to the door may be at most, in units of path (v0.11 M2, Task 8): a courtyard's winding street can make a
## 20-unit distance a long walk, and one the 50 s cap would run out on grants the wish for doing nothing. 40 units is a walk of
## about 26 s after engagement (24 s measured over 24 seeded towns, the longest route 37.6).
const MAX_ROUTE := 40.0
## How often he is re-aimed (v0.11 M2).
const RETARGET := 0.5

## The soldier sent to the door (v0.11 M2); with several walkers, the first of `crew`.
var bailiff: Person
## Everyone sent: the bailiff alone, or the carters (Trait Wishes).
var crew: Array[Person] = []
## The wisher's door, on walkable ground (v0.11 M2).
var home := Vector2.INF
## The player has engaged it: he is set out and the clock runs (v0.11 M2).
var engaged := false
## The clock, from SECONDS once engaged (v0.11 M2).
var seconds_left := SECONDS
## Seconds to the next re-aim (v0.11 M2).
var _retarget_in := 0.0
## check() has let him go (v0.11 M2).
var _ended := false
## Who has been on the errand (his mind was DUTY, by instance id): only then does leaving it turn him (v0.11 M2).
var _started := {}
## The damage kind that felled each before the wish was engaged (by instance id), none yet for those not felled (v0.11 M2).
var _fell := {}
## The crew's instance ids, taken at the draw: a body freed since (a carter who left the town) can no longer be asked its id.
var _ids: Array[int] = []


## A lay wisher with a home, and a free soldier at least MIN_WALK from its door who can walk there; false when the town cannot
## give both. Wishers are tried from a random start: a home whose nearest open ground is shut in by the buildings round it
## (a quarter of the town's, with no route to or from it) is passed over, or the bailiff would never set out and the wish
## would be granted for nothing at SECONDS.
func choose(crowd: Crowd, _town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	_crowd = crowd
	if String(def.params.get("goal", "home")) == "gate":
		return _choose_gate(crowd, rng, taken)
	var homes: Array[Person] = []
	for p in Wish.lay(crowd, taken):
		if p.profile.home != Vector2.INF:
			homes.append(p)
	if homes.is_empty():
		return false
	var start := rng.randi_range(0, homes.size() - 1)
	for k in homes.size():
		var who := homes[(start + k) % homes.size()]
		var door := crowd._grid.nearest_walkable(who.profile.home) if crowd._grid != null else who.profile.home
		door = door if door != Vector2.INF else who.profile.home
		var guard := _bailiff_for(crowd, door, taken)
		if guard == null:
			continue
		wisher = who
		home = door
		bailiff = guard
		crew = [guard]
		_ids = [guard.get_instance_id()]
		taken.append_array([wisher, bailiff])
		crowd._field.enemy_killed.connect(_on_killed)
		return true
	return false


## The carters (Trait Wishes): the gate nearest the bell tower that gives `walkers` lay citizens, not taken, not the trait's own, at least
## MIN_WALK from it with a route of at most MAX_ROUTE, the nearest the bell tower first; then a lay wisher besides. False when no gate
## gives them.
func _choose_gate(crowd: Crowd, rng: RandomNumberGenerator, taken: Array) -> bool:
	var held := taken.duplicate()
	if from_trait != null:
		held.append_array(from_trait.claimed())
	var want := int(def.params.get("walkers", 2))
	var around := City.current().landmark(&"bell_tower").get_center()
	var gates: Array[Vector2] = City.current().gate_exits()
	gates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(around) < b.distance_to(around))
	for gate in gates:
		var door := crowd._grid.nearest_walkable(gate) if crowd._grid != null else gate
		door = door if door != Vector2.INF else gate
		var walkers := _carters_for(crowd, door, held, want, around)
		if walkers.size() < want:
			continue
		var rest := held.duplicate()
		rest.append_array(walkers)
		var who := Wish.pick_lay(crowd, rng, rest)
		if who == null:
			return false
		wisher = who
		home = door
		crew = walkers
		bailiff = walkers[0]
		_ids.clear()
		for w in walkers:
			_ids.append(w.get_instance_id())
		taken.append(wisher)
		taken.append_array(walkers)
		crowd._field.enemy_killed.connect(_on_killed)
		return true
	return false


## `want` lay citizens for the gate `door`, the nearest `around` first: free to be sent, MIN_WALK away, a route of at most MAX_ROUTE.
static func _carters_for(crowd: Crowd, door: Vector2, held: Array, want: int, around: Vector2) -> Array[Person]:
	var out: Array[Person] = []
	var able: Array[Person] = []
	for p in Wish.lay(crowd, held):
		if p.can_take_duty() and p.ground_pos.distance_to(door) >= MIN_WALK:
			able.append(p)
	able.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_to(around) < b.ground_pos.distance_to(around))
	for p in able:
		if out.size() >= want:
			break
		if crowd._grid == null or route_length(crowd._grid, door, p.ground_pos) <= MAX_ROUTE:
			out.append(p)
	return out


## The free soldier nearest `door` at least MIN_WALK from it, with a route to it of at most MAX_ROUTE: alive, out of doors, of
## no corps, not in `taken`; null for none. The route is asked from the door, where a shut-in courtyard fails at once.
static func _bailiff_for(crowd: Crowd, door: Vector2, taken: Array) -> Person:
	var free: Array[Person] = []
	for v: Variant in crowd.soldiers:
		if not MissionDirector._alive(v):
			continue
		var s := v as Person
		if not s.inside and s.corps == Person.Corps.NONE and not taken.has(s) and not Wish.kept_out(crowd, s) and s.ground_pos.distance_to(door) >= MIN_WALK:
			free.append(s)
	free.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_to(door) < b.ground_pos.distance_to(door))
	for s in free:
		if crowd._grid == null or route_length(crowd._grid, door, s.ground_pos) <= MAX_ROUTE:
			return s
	return null


## How far the street runs from `from` to `to` (v0.11 M2, Task 8): the length of the grid's route, with the hops to and from its
## ends; INF when there is no route.
static func route_length(grid: WalkGrid, from: Vector2, to: Vector2) -> float:
	var route := grid.path(from, to)
	if route.is_empty():
		return INF
	var length := from.distance_to(route[0]) + route[route.size() - 1].distance_to(to)
	for i in range(1, route.size()):
		length += route[i - 1].distance_to(route[i])
	return length


## The wisher and the walkers, while their bodies are there (v0.11 M2).
func people() -> Array[Person]:
	var out := super()
	for v: Variant in crew:
		if is_instance_valid(v):
			out.append(v as Person)
	return out


## The walkers alive and in the town.
func _walkers() -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in crew:
		if MissionDirector._alive(v):
			out.append(v as Person)
	return out


## Mission Talk: everyone sent to the door; `act` once they are set out.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	for v: Variant in crew:
		_talk_put(cast, &"bailiff", v)
	if status == Status.PENDING and engaged:
		cast.now[&"act"] = true


## Sends `p` to the door, noting whether his mind took it as an errand.
func _send(p: Person) -> void:
	p.go_duty(home)
	_started[p.get_instance_id()] = p.mind == Person.Mind.DUTY


## A timed wish: it waits for the player to engage it (v0.11 M2).
func timed() -> bool:
	return true


## Open and not yet engaged: its tags answer a click (v0.11 M2).
func waiting() -> bool:
	return not engaged and status == Status.PENDING


## Engaged (spec §5.2): the bailiff sets out for the door and the clock starts. Once only, while he lives.
func engage() -> bool:
	if not waiting() or _walkers().is_empty():
		return false
	engaged = true
	seconds_left = SECONDS
	_retarget_in = 0.0
	for p in _walkers():
		_send(p)
	return true


## A power cast within ENGAGE_REACH of the home or the bailiff engages it (v0.11 M2).
func on_cast(_key: String, at: Vector2) -> void:
	if engaged:
		return
	if at.distance_to(home) <= ENGAGE_REACH or _walkers().any(func(p: Person) -> bool: return p.ground_pos.distance_to(at) <= ENGAGE_REACH):
		engage()


## Notes how he fell before the wish was engaged; judged in _act(), where the rules can say whose it was.
func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	if crew.has(e) and not engaged and not _fell.has(e.get_instance_id()):
		_fell[e.get_instance_id()] = kind


## The clock runs; every RETARGET he is kept on his way to the door. One who could not set out is sent again; one the town
## took off the errand is sent back on it; one the god turned is left be.
func step(_rules: Rules, delta: float) -> void:
	if not engaged or status != Status.PENDING:
		return
	seconds_left = maxf(seconds_left - delta, 0.0)
	_retarget_in -= delta
	var walkers := _walkers()
	if _retarget_in > 0.0 or walkers.is_empty():
		return
	_retarget_in = RETARGET
	for p in walkers:
		if not _started.get(p.get_instance_id(), false):
			_send(p)
		elif p.mind != Person.Mind.DUTY:
			if not RescueWish.turned_man(p):
				p.go_duty(home)
		elif p.anchor.distance_to(home) > 0.3:
			p.go_duty(home)


## Where the errand stands: granted when he is dead, turned or kept off for SECONDS; failed at the door (v0.11 M2).
func _act(rules: Rules) -> Status:
	if not engaged:
		for i in crew.size():
			var v: Variant = crew[i]
			if MissionDirector._alive(v):
				continue
			var kind: StringName = _fell.get(_ids[i] if i < _ids.size() else 0, &"")
			# A carter who fled the town before the wish was engaged (his body freed, no kill noted) was turned and driven out: he counts as
			# a credited kill. The soldier bailiff never leaves the town, so for him a missing body with no kill noted still fails it.
			var left := kind == &"" and not is_instance_valid(v) and String(def.params.get("goal", "home")) == "gate"
			if not left and (kind == &"" or rules.credited_key(kind) == ""):
				return Status.FAILED
			engaged = true
		if engaged:
			for p in _walkers():
				_send(p)  # the others set out too
	var walkers := _walkers()
	if walkers.is_empty():
		return Status.DONE
	if not engaged:
		return Status.PENDING
	var loose := false
	for p in walkers:
		if p.ground_pos.distance_to(home) <= HOME_REACH:
			return Status.FAILED
		loose = loose or not (_started.get(p.get_instance_id(), false) and RescueWish.turned_man(p))
	if not loose:
		return Status.DONE
	return Status.DONE if seconds_left <= 0.0 else Status.PENDING


## Once ended, a bailiff still on his errand is let go (Crowd.off_duty(): back to his post).
func check(rules: Rules) -> Status:
	var s := super(rules)
	if s != Status.PENDING and not _ended:
		_ended = true
		for p in _walkers():
			if p.mind == Person.Mind.DUTY:
				_crowd.off_duty(p)
	return s


## "Stop the bailiff before he reaches the door (+15)": the act, with no countdown (v0.11 M2: SECONDS is only a cap, which he
## never nears).
func hud_text(_rules: Rules) -> String:
	if String(def.params.get("goal", "home")) == "gate":
		return "%s before they reach the gate%s (+%d)" % [def.text, trait_tag(), reward]
	if def.text.contains("door"):
		return "%s%s (+%d)" % [def.text, trait_tag(), reward]  # the wish's own words already name the door (Shared Wish Pool spec §13)
	return "%s before he reaches the door%s (+%d)" % [def.text, trait_tag(), reward]


## BAILIFF on him (edged once engaged), HOME on the door (v0.11 M2).
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for p in _walkers():
		if not p.inside:
			out.append(MapTag.person(p, COLOR, String(def.params.get("label", "BAILIFF")), engaged))
	if home != Vector2.INF:
		out.append(MapTag.place(home, COLOR, String(def.params.get("home_label", "HOME")), 0.0, false))
	return out


## Lets go of the kill signal (v0.11 M2).
func release() -> void:
	if is_instance_valid(_crowd) and _crowd._field != null and _crowd._field.enemy_killed.is_connected(_on_killed):
		_crowd._field.enemy_killed.disconnect(_on_killed)

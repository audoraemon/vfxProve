class_name WitnessLog
extends RefCounted
## Who saw which sign (Tier 2 groundwork, spec 4.1; pre-flight B1-B3, F6, S22): one event per sign a mortal could see, with the people who
## saw it and the people it killed. The Three Omens reads it, and plan 2's Feud, Mask, Usurper and Trial will. Read-only: it listens to
## Rules.cast_made, Crowd.danger_landed and EnemyField.enemy_killed and steps its own clock; it moves no person, draws from no rng and
## changes no simulation state.
##
## An event is {"kind": StringName, "key": String, "at": Vector2, "time": float, "witnesses": Array[Person], "victims": Array[Person],
## "factions": {}}. `kind` is SignKinds.of(key) (&"" for nothing to see, or a death no running cast claims); `time` is this log's clock
## (the seconds step() has run) when the sign happened; `victims` are those it killed (bodies: a consumer checks is_instance_valid() before
## reading one, as they may be freed later), never among its `witnesses`; `factions` is reserved for plan 2 (the nearest seen person of each
## named faction).
##
## When an event is logged, by class (B3):
## - A loud power: at Crowd.danger_landed, its witnesses those who could see PowerBook.REACH (the town's own sight of the build-up,
##   Crowd._look()). It is held SETTLE seconds: the deaths credited to its key meanwhile (or just before) become its victims and leave its
##   witnesses. Then it is logged once, so a Smite kill is one SKY event, not a SKY and a DEATH.
## - A quiet power that does not kill (KILL_QUIET aside): at Rules.cast_made, no one killed, seen to Suspicion.QUIET_SIGN_SIGHT (Crowd.on_cast()'s
##   quiet-sign rule), its own subjects among them (B2: the sleepers a Slumber laid, the lured round a Wisp: Crowd.witnesses_of()'s
##   `subjects`); nobody when cast where the town sees nothing (Crowd.is_veiled()).
## - A death: EnemyField.enemy_killed, its cause Rules.credited_key() of the kill. A death no settling loud event claims is logged at the next
##   step() as a death event of its key's kind, seen by each man's own witness_reach() (Crowd.WITNESS_REACH); deaths of the same step and key
##   are one event with every body among its victims. So Silent Doom, Death Mark and Bound in Law (KILL_QUIET) log only at the death.
##   A Silent Doom's deaths are seen as though its own dusk were not laid (OWN_DUSK; the user's ruling of 2026-12-01, Crowd._doom_witness()):
##   by day from DOOM_WITNESS x 0.75 = 1.5, past the doom's own circle; any other dusk still shortens the line.

signal event_logged(e: Dictionary)

## Seconds a loud event waits after it lands for the deaths it causes (pre-flight B3b).
const SETTLE := 0.5
## Quiet powers whose sign is the death itself: nothing is logged at the cast (pre-flight B3a).
const KILL_QUIET := ["doom", "deathmark", "bound"]
## Kill powers whose deaths are judged without the dusk patch the cast itself laid at its cast point (Crowd.own_dusk()'s ruling).
const OWN_DUSK := ["doom"]

var _rules: Rules
var _crowd: Crowd
var _field: EnemyField
var _time := 0.0
var _events: Array[Dictionary] = []
## Loud events landed and still settling: each an event dictionary plus "due" (the clock it is logged at).
var _settling: Array[Dictionary] = []
## Deaths not yet logged: {"body", "key", "at", "due"}. A death credited to a loud key waits SETTLE for its landing; any other is due now.
var _deaths: Array[Dictionary] = []


func setup(rules: Rules, crowd: Crowd) -> WitnessLog:
	_rules = rules
	_crowd = crowd
	_field = crowd._field
	rules.cast_made.connect(_on_cast_made)
	crowd.danger_landed.connect(_on_danger_landed)
	if _field != null:
		_field.enemy_killed.connect(_on_killed)
	return self


## Lets go of every signal (S22): the director calls it from its own teardown().
func teardown() -> void:
	if is_instance_valid(_rules) and _rules.cast_made.is_connected(_on_cast_made):
		_rules.cast_made.disconnect(_on_cast_made)
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger_landed):
		_crowd.danger_landed.disconnect(_on_danger_landed)
	if is_instance_valid(_field) and _field.enemy_killed.is_connected(_on_killed):
		_field.enemy_killed.disconnect(_on_killed)


## One step of the log's clock: settled loud events and due deaths are logged, in that order.
func step(delta: float) -> void:
	_time += delta
	if not _settling.is_empty():
		var later: Array[Dictionary] = []
		for e in _settling:
			if float(e.due) <= _time:
				e.erase("due")
				_log(e)
			else:
				later.append(e)
		_settling = later
	if not _deaths.is_empty():
		_log_deaths()


## Every event logged so far, oldest first (a copy of the list; the events themselves are shared).
func events() -> Array[Dictionary]:
	return _events.duplicate()


func _on_cast_made(_slot: int, key: String, at: Vector2) -> void:
	if not PowerBook.is_quiet(key) or KILL_QUIET.has(key):
		return  # a loud power is logged where it lands; a quiet kill where its body falls
	var points: Array[Vector2] = [at]
	var seen: Array[Person] = []
	if not _crowd.is_veiled(at):
		seen = _crowd.witnesses_of(points, Suspicion.QUIET_SIGN_SIGHT, [], true)
	_log(_event(key, at, _time, seen, []))


func _on_danger_landed(key: String, points: Array[Vector2], _radius: float) -> void:
	if points.is_empty():
		return
	var sight := float((PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT) as Array)[0])
	var e := _event(key, points[0], _time, _crowd.witnesses_of(points, sight), [])
	# The deaths this landing caused that came a moment before it (a bolt's strike and its landing share a frame, in either order).
	var keep: Array[Dictionary] = []
	for d in _deaths:
		if String(d.key) == key and is_instance_valid(d.body):
			_victim(e, d.body)
		else:
			keep.append(d)
	_deaths = keep
	e["due"] = _time + SETTLE
	_settling.append(e)


func _on_killed(enemy: DummyEnemy, kind: StringName) -> void:
	var body := enemy as Person
	if body == null:
		return
	var key := _rules.credited_key(kind) if is_instance_valid(_rules) else ""
	for i in range(_settling.size() - 1, -1, -1):
		if String(_settling[i].key) == key:
			_victim(_settling[i], body)
			return
	var loud := key != "" and not PowerBook.is_quiet(key)
	var cast_at := Vector2.INF
	if OWN_DUSK.has(key) and is_instance_valid(_rules):
		cast_at = _rules._credit(kind).get("at", Vector2.INF)
	_deaths.append({"body": body, "key": key, "at": body.ground_pos, "time": _time, "due": _time + (SETTLE if loud else 0.0),
		"cast_at": cast_at})


## The deaths due now, one event per key (in the order their first death came).
func _log_deaths() -> void:
	var due: Dictionary = {}  # key -> event
	var order: Array[String] = []
	var keep: Array[Dictionary] = []
	for d in _deaths:
		if float(d.due) > _time:
			keep.append(d)
			continue
		if not is_instance_valid(d.body):
			continue
		var key := String(d.key)
		if not due.has(key):
			due[key] = _event(key, d.at, float(d.time), [], [])
			due[key]["points"] = [] as Array[Vector2]
			due[key]["cast_at"] = d.get("cast_at", Vector2.INF)
			order.append(key)
		(due[key].victims as Array[Person]).append(d.body)
		(due[key].points as Array[Vector2]).append(d.at)
	_deaths = keep
	for key in order:
		var e: Dictionary = due[key]
		var points: Array[Vector2] = e.points
		var cast_at: Vector2 = e.cast_at
		e.erase("points")
		e.erase("cast_at")
		# A Silent Doom's own dusk is passed over while its deaths' witnesses are taken, then put back (Crowd._doom_witness()'s way).
		var dusk := _crowd.dusk
		var was := dusk.passed_over if dusk != null else 0
		if dusk != null and cast_at != Vector2.INF:
			dusk.passed_over = dusk.patch_at(cast_at)
		e.witnesses = _crowd.witnesses_of(points, Crowd.WITNESS_REACH, e.victims as Array[Person])
		if dusk != null:
			dusk.passed_over = was
		_log(e)


static func _event(key: String, at: Vector2, time: float, witnesses: Array[Person], victims: Array[Person]) -> Dictionary:
	return {"kind": SignKinds.of(key), "key": key, "at": at, "time": time, "witnesses": witnesses, "victims": victims, "factions": {}}


## `body` died of the sign `e`: one of its victims, and no witness of it.
static func _victim(e: Dictionary, body: Person) -> void:
	var victims: Array[Person] = e.victims
	if not victims.has(body):
		victims.append(body)
	(e.witnesses as Array[Person]).erase(body)


func _log(e: Dictionary) -> void:
	_events.append(e)
	event_logged.emit(e)

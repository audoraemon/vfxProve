class_name WitnessLog
extends RefCounted
## Who saw which sign (Tier 2 groundwork, spec 4.1; pre-flight B1-B3, F6, S22): one event per sign a mortal could see, with the people who
## saw it and the people it killed. The Three Omens reads it, and plan 2's Feud, Mask, Usurper and Trial will. Read-only: it listens to
## Rules.cast_made, Crowd.danger_landed and EnemyField.enemy_killed and steps its own clock; it moves no person, draws from no rng and
## changes no simulation state.
##
## An event is {"id": int, "kind": StringName, "key": String, "at": Vector2, "time": float, "witnesses": Array[Person], "victims": Array[Person],
## "factions": {}, "subjects": Array[Person], "structures": Array[Structure]}. `id` is the log's running count, unique per event (it is
## set when the event is logged); `kind` is SignKinds.of(key) (&"" for nothing to see, or a death no running cast claims); `time` is this
## log's clock (the seconds step() has run) when the sign happened; `victims` are those it killed (bodies: a consumer checks
## is_instance_valid() before reading one, as they may be freed later), never among its `witnesses`; `factions` (set_factions()) maps each
## faction to the nearest living, out-of-doors member within the event's own sight of its point, or null (victims excluded); `subjects`
## are the people a quiet cast took without killing (asleep, in the god's hand, maddened), read when it is logged; `structures` are the
## buildings or things the sign destroyed, struck, rotted or took away (S8: a post that is hit joins its event too). An event born of a
## building alone is announced on building_event_logged, not event_logged (the Omens' ledger must not see it).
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
## An event born of a building alone (a struck, rotted or lifted building no cast event holds): logged and read through cause_of() and
## structure_cause(), but never announced on event_logged, so The Three Omens' ledger still offers only the signs it always did.
signal building_event_logged(e: Dictionary)

## Seconds a loud event waits after it lands for the deaths it causes (pre-flight B3b).
const SETTLE := 0.5
## Seconds back cause_of() looks for the sign that explains a person.
const CAUSE_WINDOW := 6.0
## Seconds after a quiet cast that those it takes (a Slumber falls T_FALL after the cast) are still added to its subjects.
const SUBJECT_WINDOW := 3.0
## How often the taken are noted (seconds): a person taken sooner than that is covered by the open events' own claims.
const NOTE_EVERY := 0.25
## Quiet powers whose sign is the death itself: nothing is logged at the cast (pre-flight B3a).
const KILL_QUIET := ["doom", "deathmark", "bound"]
## Kill powers whose deaths are judged without the dusk patch the cast itself laid at its cast point (Crowd.own_dusk()'s ruling).
const OWN_DUSK := ["doom"]

var _rules: Rules
var _crowd: Crowd
var _field: EnemyField
var _env: EnvironmentField
var _time := 0.0
var _events: Array[Dictionary] = []
## Loud events landed and still settling: each an event dictionary plus "due" (the clock it is logged at).
var _settling: Array[Dictionary] = []
## Deaths not yet logged: {"body", "key", "at", "due"}. A death credited to a loud key waits SETTLE for its landing; any other is due now.
var _deaths: Array[Dictionary] = []
## Buildings struck, destroyed: {"s", "key", "due"}. A loud key's wait SETTLE for its landing (it then joins that event); any other is due now.
var _structs: Array[Dictionary] = []
## Skylift casts still able to take a building: {"at", "time", "radius", "event"} (event: the VANISHING event logged for it, or null).
var _lifts: Array[Dictionary] = []
var _factions: Dictionary = {}
var _next_id := 0
## Quiet events still gathering subjects.
var _open: Array[Dictionary] = []  # {"e": event, "skip": {instance id: effects shown before the cast}, "own": the effects of the cast's own kind}
## Who was already taken (asleep, held, maddened) at the end of the last step: no later quiet cast's subject (I3).
var _taken: Dictionary = {}
var _note_clock := 0.0


func setup(rules: Rules, crowd: Crowd) -> WitnessLog:
	_rules = rules
	_crowd = crowd
	_field = crowd._field
	rules.cast_made.connect(_on_cast_made)
	crowd.danger_landed.connect(_on_danger_landed)
	if _field != null:
		_field.enemy_killed.connect(_on_killed)
	_env = crowd._env
	if _env != null:
		_env.structure_destroyed.connect(_on_structure_destroyed)
		_env.structure_hit.connect(_on_structure_hit)
		_env.structure_blighted.connect(_on_structure_blighted)
		_env.structure_removed.connect(_on_structure_removed)
	return self


## The factions the events read (StringName -> Array of Person). Held by reference, so a director's own lists stay live.
func set_factions(factions: Dictionary) -> void:
	_factions = factions


## Lets go of every signal (S22): the director calls it from its own teardown().
func teardown() -> void:
	if is_instance_valid(_rules) and _rules.cast_made.is_connected(_on_cast_made):
		_rules.cast_made.disconnect(_on_cast_made)
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger_landed):
		_crowd.danger_landed.disconnect(_on_danger_landed)
	if is_instance_valid(_field) and _field.enemy_killed.is_connected(_on_killed):
		_field.enemy_killed.disconnect(_on_killed)
	if is_instance_valid(_env):
		for pair: Array in [[_env.structure_destroyed, _on_structure_destroyed], [_env.structure_hit, _on_structure_hit],
				[_env.structure_blighted, _on_structure_blighted], [_env.structure_removed, _on_structure_removed]]:
			if (pair[0] as Signal).is_connected(pair[1]):
				(pair[0] as Signal).disconnect(pair[1])


## One step of the log's clock: settled loud events and due deaths are logged, in that order.
func step(delta: float) -> void:
	_time += delta
	if not _open.is_empty():
		var still: Array[Dictionary] = []
		for i in _open.size():  # oldest first
			_take_subjects(_open[i], _open.slice(0, i))
			if _time - float(_open[i].e.time) < SUBJECT_WINDOW:
				still.append(_open[i])
		_open = still
	_note_clock -= delta
	if _note_clock <= 0.0:
		_note_clock = NOTE_EVERY
		_note_taken()
	if not _settling.is_empty():
		var later: Array[Dictionary] = []
		for e in _settling:
			if float(e.due) <= _time:
				e.erase("due")
				_read_factions(e, float(e.get("_sight", -1.0)))
				e.erase("_sight")
				_log(e)
			else:
				later.append(e)
		_settling = later
	if not _deaths.is_empty():
		_log_deaths()
	if not _structs.is_empty():
		_log_structs()


## Every event logged so far, oldest first (a copy of the list; the events themselves are shared).
func events() -> Array[Dictionary]:
	return _events.duplicate()


## The newest event within `window` seconds in which `p` is, in this order, a victim, a subject or a witness (the first role with such an
## event wins); {} if there is none. Only reads.
func cause_of(p: Person, window := CAUSE_WINDOW) -> Dictionary:
	for role in ["victims", "subjects", "witnesses"]:
		for i in range(_events.size() - 1, -1, -1):
			var e := _events[i]
			if _time - float(e.time) <= window and (e[role] as Array).has(p):
				return e
	return {}


## The newest event whose `structures` holds `s`, or {}. Only reads.
func structure_cause(s: Structure) -> Dictionary:
	for i in range(_events.size() - 1, -1, -1):
		if (_events[i].structures as Array).has(s):
			return _events[i]
	return {}


## The effects a quiet cast can leave on a living person it takes without killing (B2: asleep, in the god's hand -- Person.held_by_god() --
## or maddened), each read from the state the power's own code lays: asleep (Person.sleep(): Slumber, Curfew), dreamless (asleep with
## statuses &"dreamless": Dreamless), shadow (statuses &"shadow": Shadow Play's sleep), dread (Person.is_dreaded(): frozen by Dread of the
## Dark), ill (Person.home_sick: Blight sends him home to bed), whispered (Person.whisper(), and whisper_fight()'s ordered fight: Mind
## Whisper's walk, burn and attack), confused (Person.confuse() with Discord's swirl; a maddened wander is confused without it), lured
## (Person.lure(): a Wisp's LURE), mad (MadnessManager.STATUS), and a compulsion (Person.compel()) told apart by the look its power gives it
## (compel_looks()): &"compelled:<key>", or &"compelled" for a look no quiet power gives. A fight a power sets (Hatred, a Verdict's judges, a
## Saint's guards, Voice's JUDGE, a turned soldier) is no taking: the man keeps his own will in it.
static func _effects(p: Person) -> Array[StringName]:
	var out: Array[StringName] = []
	if p.mind == Person.Mind.ASLEEP:
		out.append(&"dreamless" if p.statuses.has(&"dreamless") else &"asleep")
	if p.is_shadow():
		out.append(&"shadow")
	if p.is_dreaded():
		out.append(&"dread")
	if p.home_sick:
		out.append(&"ill")
	if p.mind == Person.Mind.WHISPERED or (p.mind == Person.Mind.FIGHT and p._ordered):
		out.append(&"whispered")
	if p.mind == Person.Mind.CONFUSED and p._confused_swirl:
		out.append(&"confused")
	if p.mind == Person.Mind.COMPELLED:
		out.append(_compel_effect(p))
	if p.lured():
		out.append(&"lured")
	if p.statuses.has(MadnessManager.STATUS):
		out.append(&"mad")
	return out


## Every effect _effects() can give.
static func effects() -> Array[StringName]:
	var out: Array[StringName] = [&"asleep", &"dreamless", &"shadow", &"dread", &"ill", &"whispered", &"confused", &"lured", &"mad", &"compelled"]
	for look: Array in compel_looks():
		var name := StringName("compelled:" + String(look[0]))
		if not out.has(name):
			out.append(name)
	return out


## What each quiet power leaves on those it takes (_effects()), mode by mode, read from its code; [] for a power that takes no one (it
## kills, burns, moves, hides, walls, shuts or sets on a fight, or acts on the ground). Every quiet key that reaches the log (PowerBook.is_quiet,
## KILL_QUIET aside) is listed: an unlisted key claims no one (test_witness_log fails on one). Two powers share an effect only when the state
## they lay is the same (Slumber's and Curfew's sleep): only such casts keep each other's witnesses (_take_subjects()).
const EFFECT_OF := {
	"slumber": [&"asleep"], "curfew": [&"asleep"], "dreamless": [&"dreamless"], "shadowplay": [&"shadow"], "dread": [&"dread"],
	"blight": [&"ill"], "whisper": [&"whispered"], "discord": [&"confused"], "madness": [&"mad"],
	"wisp": [&"lured", &"compelled:wisp"],  # LURE, ENTHRALL
	"congregation": [&"compelled:congregation"], "oath": [&"compelled:oath"], "echo": [&"compelled:echo"],
	"priority": [&"compelled:priority"], "voice": [&"compelled:voice"], "clearmind": [&"compelled:clearmind"],
	"turncoat": [&"compelled:turncoat"], "verdict": [&"compelled:verdict"], "anathema": [&"compelled:anathema"],
	"saint": [&"compelled:saint"], "sanctuary": [&"compelled:sanctuary"], "belllies": [&"compelled:belllies"],
	"fargate": [&"compelled:fargate"],
	"ember": [], "pestilence": [], "walker": [], "evernight": [], "swallow": [], "sealed": [],  # they kill
	"skylift": [], "mirror": [], "allroads": [], "yesterday": [], "foldward": [], "everydoor": [],  # they move people, who keep their minds
	"cloak": [], "guise": [], "unseen": [], "redefine": [], "delusion": [], "hatred": [],  # hide, rename, frighten or set on a fight
	"noleave": [], "thorns": [], "magnify": [], "abolition": [],  # bar, wall, grow what is there, void a law
}


static func _own_effects(key: String) -> Array:
	return EFFECT_OF.get(key, [])


## The look each quiet power gives the men it compels, read from its own code (Person.compel()'s mark, glyph and pose; pose null: any):
## [key, mark, glyph, pose]. No look belongs to two keys (test_witness_log checks it), so two powers' holds are two effects.
static var _looks: Array = []


static func compel_looks() -> Array:
	if _looks.is_empty():
		var add := func(key: String, mark: Color, glyphs: Array, pose: Variant = null) -> void:
			for g: Array in glyphs:
				_looks.append([key, mark, g, pose])
		add.call("wisp", WillOWisp.GLOW[1], [Person.GLYPH_DIAMOND], &"")  # ENTHRALL
		add.call("congregation", CongregationFx.MARK, [Person.GLYPH_DIAMOND], &"pray")
		add.call("oath", DominionParts.GOLD, [DominionParts.RINGS])
		add.call("echo", DominionParts.GOLD, [DominionParts.WAVES])
		add.call("priority", DominionParts.GOLD, RewritePriorityFx.GLYPHS.values())
		add.call("voice", VoiceOfGodFx.GOLD, VoiceOfGodFx.GLYPHS.values())
		add.call("clearmind", ClearMindFx.CALM, [ClearMindFx.TRANCE])
		add.call("turncoat", TurncoatFx.MARK, [DominionParts.SPLIT])
		add.call("verdict", MobVerdictFx.MARK, [DominionParts.BLADE])
		add.call("anathema", AnathemaFx.HALLOW, [DominionParts.HALO], &"kneel")  # HALLOWED
		add.call("anathema", AnathemaFx.CURSE, [AnathemaFx.DAMNED])  # CURSED
		add.call("saint", SaintFx.HALO, [DominionParts.HALO], &"")
		add.call("sanctuary", SacredSanctuaryFx.HALLOW, [SacredSanctuaryFx.SHIELD])
		add.call("belllies", DecreeParts.GILT, [DecreeParts.BELL])  # GUARD
		add.call("fargate", TheFarGateFx.MARK, [TheFarGateFx.STAR_GLYPH])
	return _looks


## Whether a man compelled with `mark`, `glyph` and `pose` wears `look`.
static func wears(look: Array, mark: Color, glyph: Array, pose: StringName) -> bool:
	return look[1] == mark and look[2] == glyph and (look[3] == null or look[3] == pose)


## The compulsion on `p`, by its look: &"compelled:<key>" of the quiet power that gives it, else &"compelled".
static func _compel_effect(p: Person) -> StringName:
	for look: Array in compel_looks():
		if wears(look, p.compel_mark, p.compel_glyph, p.compel_pose):
			return StringName("compelled:" + String(look[0]))
	return &"compelled"


## Who shows which effect now, kept for the next quiet cast: a person already showing its effect is not its subject (I3).
func _note_taken() -> void:
	_taken = {}
	for group: Array[Person] in [_crowd.citizens, _crowd.soldiers]:
		for p in group:
			if is_instance_valid(p):
				var fx := _effects(p)
				if not fx.is_empty():
					_taken[p.get_instance_id()] = fx


## `o` ({"e", "skip", "own"}) claims each witness who now shows an effect of its own kind (EFFECT_OF) that he did not show before the cast.
## A person an earlier open event sharing an effect with it has in sight is that event's (he may not show its effect yet), never this one's;
## casts with no effect in common never block each other.
static func _take_subjects(o: Dictionary, earlier: Array) -> void:
	if (o.own as Array).is_empty():
		return
	var e: Dictionary = o.e
	var subjects: Array[Person] = e.subjects
	var blocked := {}
	for q in earlier:
		for k in q.own:
			if (o.own as Array).has(k):
				for v: Variant in q.e.witnesses:
					if is_instance_valid(v):  # a witness freed since (killed and gone) is no one
						blocked[(v as Person).get_instance_id()] = true
				break
	for v: Variant in e.witnesses:
		if not is_instance_valid(v):
			continue  # freed since the cast (a maddened man killed, a body cleared)
		var p := v as Person
		var id := p.get_instance_id()
		if blocked.has(id) or subjects.has(p):
			continue
		var before: Array = (o.skip as Dictionary).get(id, [])
		for k in _effects(p):
			if (o.own as Array).has(k) and not before.has(k):
				subjects.append(p)
				break


func _on_cast_made(slot: int, key: String, at: Vector2) -> void:
	if key == "skylift":
		var level := _rules.level_of(slot) if is_instance_valid(_rules) else 1
		_lifts.append({"at": at, "time": _time, "radius": Crowd._cast_radius("skylift", level), "event": null})
	if not PowerBook.is_quiet(key) or KILL_QUIET.has(key):
		return  # a loud power is logged where it lands; a quiet kill where its body falls
	var points: Array[Vector2] = [at]
	var seen: Array[Person] = []
	if not _crowd.is_veiled(at):
		seen = _crowd.witnesses_of(points, Suspicion.QUIET_SIGN_SIGHT, [], true)
	var e := _event(key, at, _time, seen, [])
	var o := {"e": e, "skip": _taken.duplicate(), "own": _own_effects(key)}
	_take_subjects(o, _open)
	_open.append(o)
	_read_factions(e, Suspicion.QUIET_SIGN_SIGHT, true)
	_log(e)
	if key == "skylift":
		_lifts.back()["event"] = e


func _on_danger_landed(key: String, points: Array[Vector2], _radius: float) -> void:
	if points.is_empty():
		return
	var sight := float((PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT) as Array)[0])
	var e := _event(key, points[0], _time, _crowd.witnesses_of(points, sight), [])
	e["_sight"] = sight
	# The deaths this landing caused that came a moment before it (a bolt's strike and its landing share a frame, in either order).
	var keep: Array[Dictionary] = []
	for d in _deaths:
		if String(d.key) == key and is_instance_valid(d.body):
			_victim(e, d.body)
		else:
			keep.append(d)
	_deaths = keep
	# The buildings this landing struck a moment before it.
	var rest: Array[Dictionary] = []
	for d in _structs:
		if String(d.key) == key:
			_add_structure(e, d.s)
		else:
			rest.append(d)
	_structs = rest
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
		cast_at = _rules.credit_near(kind, body.ground_pos, Crowd._cast_radius("doom") + 0.1).get("at", Vector2.INF)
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
		# One event per key; a Silent Doom's deaths are one event per doom (its own patch is the one passed over, T5 M1).
		var key := String(d.key)
		var group := "%s@%s" % [key, d.get("cast_at", Vector2.INF)]
		if not due.has(group):
			due[group] = _event(key, d.at, float(d.time), [], [])
			due[group]["points"] = [] as Array[Vector2]
			due[group]["cast_at"] = d.get("cast_at", Vector2.INF)
			order.append(group)
		(due[group].victims as Array[Person]).append(d.body)
		(due[group].points as Array[Vector2]).append(d.at)
	_deaths = keep
	for group in order:
		var e: Dictionary = due[group]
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
		_read_factions(e, Crowd.WITNESS_REACH)
		if dusk != null:
			dusk.passed_over = was
		_log(e)


static func _event(key: String, at: Vector2, time: float, witnesses: Array[Person], victims: Array[Person]) -> Dictionary:
	return {"id": -1, "kind": SignKinds.of(key), "key": key, "at": at, "time": time, "witnesses": witnesses, "victims": victims, "factions": {},
		"subjects": [] as Array[Person], "structures": [] as Array[Structure]}


## `body` died of the sign `e`: one of its victims, and no witness of it.
static func _victim(e: Dictionary, body: Person) -> void:
	var victims: Array[Person] = e.victims
	if not victims.has(body):
		victims.append(body)
	(e.witnesses as Array[Person]).erase(body)


func _log(e: Dictionary, building := false) -> void:
	e["id"] = _next_id
	_next_id += 1
	_events.append(e)
	if building:
		building_event_logged.emit(e)
	else:
		event_logged.emit(e)


## The nearest living, out-of-doors member of each faction within the event's own sight of its point (`sight` as witnesses_of() takes it;
## `subjects`: a quiet cast counts the asleep and the held), victims excluded; null for a faction with none. Only reads.
func _read_factions(e: Dictionary, sight: float, subjects := false) -> void:
	if _factions.is_empty():
		return
	var at: Vector2 = e.at
	var seen := _crowd.witnesses_of([at] as Array[Vector2], sight, e.victims as Array[Person], subjects)
	var out := {}
	for name: Variant in _factions:
		var best: Person = null
		var best_d := INF
		for p in seen:
			if (_factions[name] as Array).has(p) and p.ground_pos.distance_to(at) < best_d:
				best = p
				best_d = p.ground_pos.distance_to(at)
		out[name] = best
	e["factions"] = out


## The sight of a key's sign: a loud power's own reach, a quiet one's QUIET_SIGN_SIGHT.
static func _sight_of(key: String) -> float:
	if PowerBook.is_quiet(key):
		return Suspicion.QUIET_SIGN_SIGHT
	return float((PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT) as Array)[0])


static func _add_structure(e: Dictionary, s: Structure) -> void:
	var held: Array[Structure] = e.structures
	if not held.has(s):
		held.append(s)


func _on_structure_destroyed(s: Structure, kind: StringName) -> void:
	_struck(s, kind)


func _on_structure_hit(s: Structure, _amount: float, kind: StringName) -> void:
	_struck(s, kind)


## A building destroyed or struck by a credited sign (S8): it joins that key's settling loud event, else it is an event of its own.
func _struck(s: Structure, kind: StringName) -> void:
	var key := _rules.credited_key(kind) if is_instance_valid(_rules) else ""
	if key == "" or not is_instance_valid(s):
		return
	for i in range(_settling.size() - 1, -1, -1):
		if String(_settling[i].key) == key:
			_add_structure(_settling[i], s)
			return
	if PowerBook.is_quiet(key):
		# A quiet sign has no settling: its own cast event, if it is still fresh, is the one that took the building.
		for i in range(_events.size() - 1, -1, -1):
			var e := _events[i]
			if String(e.key) == key and _time - float(e.time) <= CAUSE_WINDOW:
				_add_structure(e, s)
				return
	for d in _structs:
		if d.s == s and String(d.key) == key:
			return
	for e in _events:
		if String(e.key) == key and (e.structures as Array).has(s):
			return
	_structs.append({"s": s, "key": key, "due": _time + (SETTLE if not PowerBook.is_quiet(key) else 0.0)})


## The buildings due now, one event per key.
func _log_structs() -> void:
	var due: Dictionary = {}
	var order: Array[String] = []
	var keep: Array[Dictionary] = []
	for d in _structs:
		if float(d.due) > _time:
			keep.append(d)
			continue
		if not is_instance_valid(d.s):
			continue
		var key := String(d.key)
		if not due.has(key):
			due[key] = _event(key, d.s.center(), _time, [], [])
			order.append(key)
		_add_structure(due[key], d.s)
	_structs = keep
	for key in order:
		var e: Dictionary = due[key]
		var points: Array[Vector2] = []
		for s: Structure in e.structures:
			points.append(s.center())
		e.witnesses = _crowd.witnesses_of(points, _sight_of(key))
		_read_factions(e, _sight_of(key))
		_log(e, true)


## Rot on a building (a Blight, a plague): one PLAGUE event, key "blight", joining the Blight cast's own event of the last CAUSE_WINDOW.
func _on_structure_blighted(s: Structure) -> void:
	for i in range(_events.size() - 1, -1, -1):
		var e := _events[i]
		if e.key == "blight" and _time - float(e.time) <= CAUSE_WINDOW:
			_add_structure(e, s)
			return
	var at := s.center()
	var seen: Array[Person] = [] if _crowd.is_veiled(at) else _crowd.witnesses_of([at] as Array[Vector2], Suspicion.QUIET_SIGN_SIGHT)
	var e := _event("blight", at, _time, seen, [])
	_add_structure(e, s)
	_read_factions(e, Suspicion.QUIET_SIGN_SIGHT)
	_log(e, true)


## A building taken away within CAUSE_WINDOW of a Skylift cast whose circle holds it: one VANISHING event, key "skylift", for the lift.
func _on_structure_removed(s: Structure) -> void:
	if not is_instance_valid(s):
		return
	var at := s.center()
	for i in range(_lifts.size() - 1, -1, -1):
		var l := _lifts[i]
		if _time - float(l.time) > CAUSE_WINDOW or s.distance_to(l.at) > float(l.radius):
			continue
		if l.event != null:
			_add_structure(l.event, s)
			return
		var seen: Array[Person] = [] if _crowd.is_veiled(at) else _crowd.witnesses_of([at] as Array[Vector2], Suspicion.QUIET_SIGN_SIGHT)
		var e := _event("skylift", at, _time, seen, [])
		_add_structure(e, s)
		_read_factions(e, Suspicion.QUIET_SIGN_SIGHT)
		l["event"] = e
		_log(e, true)
		return

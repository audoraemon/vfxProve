class_name TownMemory
extends RefCounted
## What a town remembers: this night as it happens (what was cast, who died, what fell, the bell, what the town came to
## know) and the god's last three nights there, which GodSlot saves. TownTalk asks it which facts are true at a place
## (about()), so that no line speaks of something that did not happen. It only listens: nothing in the game reads it back.

## Past nights a town remembers, the newest first.
const NIGHTS := 3
## The most looks and kinds of fallen building one night is remembered by.
const LOOKS_MAX := 3
const FELL_MAX := 2
## Deaths from which a night's dead are "many"; any fewer, above none, are "few".
const MANY := 12
## Seconds something that happened stays news.
const FRESH := 60.0
## How near a group must be to have seen it, in units (shorter at dusk and at night: Crowd.sight_scale_at()).
const SIGHT := 16.0
const DEATH_SIGHT := 10.0
## Two events of one kind this close in time and place are one.
const ONE_SECONDS := 2.0
const ONE_UNITS := 6.0
## How often each past night is the one spoken of: last night, the one before, three nights ago.
const AGO_WEIGHTS := [0.60, 0.28, 0.12]
## A night's dead, in words.
const DEAD := ["none", "few", "many"]
## The building words a row can name, taken from the art tag first, else from the role (word()).
const TAG_WORDS := [&"tavern", &"smithy", &"windmill", &"watermill", &"cathedral", &"bell_tower"]
const ROLE_WORDS := [&"house", &"market", &"temple", &"dock", &"barracks", &"bridge", &"tower", &"farm", &"citadel"]

var _mission := ""
var _past: Array = []
var _night := false
var _crusade_in := -1

var _crowd: Crowd
var _env: EnvironmentField
var _field: EnemyField
var _bell: BellNetwork

## Still news: {"event": &"cast"|&"death"|&"collapse", "at": Vector2, "look": StringName, "fell": StringName, "age": float}.
var _events: Array[Dictionary] = []
## Where a doom's dead lie, until the next step() asks whether anybody saw it.
var _doomed: Array[Vector2] = []
## This night so far.
var _looks: Array[StringName] = []
var _fell: Array[StringName] = []
var _dead := 0
var _rung := false
var _known := false


## One night as the save keeps it, newest facts only: `seen` is what seen() gives, {} for a night nobody watched.
static func entry(mission: String, won: bool, seen: Dictionary) -> Dictionary:
	var looks: Array = _words(seen.get("looks"), _looks_known(), LOOKS_MAX)
	var dead: Variant = seen.get("dead")
	return {"mission": mission, "won": won, "looks": looks,
		"dead": String(dead) if (dead is String or dead is StringName) and DEAD.has(String(dead)) else "none",
		"fell": _words(seen.get("fell"), TAG_WORDS + ROLE_WORDS, FELL_MAX),
		"bell": seen.get("bell") is bool and bool(seen.get("bell")), "known": seen.get("known") is bool and bool(seen.get("known"))}


## `past` with `night` in front, the oldest forgotten beyond NIGHTS.
static func add(past: Array, night: Dictionary) -> Array:
	return ([night] + past).slice(0, NIGHTS)


## A save's list of nights, made safe: what is not a night is dropped, unknown words too, long lists are cut.
static func clean(raw: Variant) -> Array:
	var out: Array = []
	if not raw is Array:
		return out
	for night: Variant in raw:
		if out.size() >= NIGHTS:
			break
		if not night is Dictionary:
			continue
		var mission: Variant = night.get("mission")
		if (mission is String or mission is StringName) and String(mission) != "" and night.get("won") is bool:
			out.append(entry(String(mission), night.won, night))
	return out


## Three made-up nights, the newest first, so a play test or a picture can show talk of the past (--talk-past).
static func demo() -> Array:
	return [entry("tax_collector", true, {"looks": [&"fire"], "dead": &"few"}), entry("warning", false, {"bell": true}),
		entry("feud", true, {"dead": &"many", "fell": [&"tavern"]})]


## The word a fallen building is remembered by, or &"" for one nobody would talk of (a wall, a torch, a prop, a
## field of crops).
static func word(s: Structure) -> StringName:
	if TAG_WORDS.has(s.art_tag):
		return s.art_tag
	if s.kind == Structure.Kind.FARM_FIELD or not ROLE_WORDS.has(s.role):
		return &""
	return &"cathedral" if s.role == &"temple" else s.role


## A new night on `mission`, with the town's `past` nights (empty outside Endless Night), in the dark when `night`, and a
## crusade `crusade_in` nights off (-1: none planned).
func setup(mission: String, past: Array, night: bool, crusade_in: int) -> TownMemory:
	_mission = mission
	_past = past
	_night = night
	_crusade_in = crusade_in
	_events.clear()
	_doomed.clear()
	_looks.clear()
	_fell.clear()
	_dead = 0
	_rung = false
	_known = false
	return self


## Listens to this night's town until unwatch().
func watch(crowd: Crowd, env: EnvironmentField, field: EnemyField) -> void:
	unwatch()
	_crowd = crowd
	_env = env
	_field = field
	_bell = crowd.bell
	crowd.sign_seen.connect(_on_sign_seen)
	crowd.danger_landed.connect(_on_danger_landed)
	crowd.suspicion.became_known.connect(_on_became_known)
	if _bell != null:
		_bell.rung.connect(_on_rung)
	env.structure_destroyed.connect(_on_structure_destroyed)
	field.enemy_killed.connect(_on_enemy_killed)


## Stops listening. What was seen stays.
func unwatch() -> void:
	if is_instance_valid(_crowd):
		_crowd.sign_seen.disconnect(_on_sign_seen)
		_crowd.danger_landed.disconnect(_on_danger_landed)
		_crowd.suspicion.became_known.disconnect(_on_became_known)
	if _bell != null:
		_bell.rung.disconnect(_on_rung)
	if is_instance_valid(_env):
		_env.structure_destroyed.disconnect(_on_structure_destroyed)
	if is_instance_valid(_field):
		_field.enemy_killed.disconnect(_on_enemy_killed)
	_crowd = null
	_env = null
	_field = null
	_bell = null


## News ages, and is forgotten after FRESH seconds. A doom's deaths are judged here, once its cast's other victims have
## fallen too: news only when somebody living stood near enough to see (Crowd.nearest_witness(), which only reads).
func step(delta: float) -> void:
	for i in range(_events.size() - 1, -1, -1):
		_events[i].age += delta
		if _events[i].age > FRESH:
			_events.remove_at(i)
	if is_instance_valid(_crowd):
		for at in _doomed:
			if _crowd.nearest_witness(at) != null:
				_news(&"death", at)
	_doomed.clear()


## The facts of `topic` for a group at `at`, by the names TalkText.NEEDS asks them, or {} when the topic is not true
## there. `roll` (0..1, the caller's own random number) picks among several things that are true.
func about(topic: StringName, at: Vector2, roll: float) -> Dictionary:
	var facts := {"light": &"night" if _night else &"day"}
	refresh(facts)
	match topic:
		&"now":
			return _about_now(at, roll, facts)
		&"strange":
			return facts if facts.state != &"calm" else {}
		&"past":
			return _about_past(roll, facts)
		&"coming":
			# The World Map warns from Conquest.WARN_NIGHTS before; the town has not heard of one farther off.
			if _crusade_in < 0 or _crusade_in > Conquest.WARN_NIGHTS:
				return {}
			facts["nights"] = _crusade_in
		&"tonight":
			facts["mission"] = _mission
		&"faith", &"daily":
			pass
		_:
			return {}
	return facts


## Writes into `facts` those that can change while a talk waits for its words: the town's "state", and "quiet", which holds
## only while nothing has been seen, died, fallen or rung and the calm town knows of nothing.
func refresh(facts: Dictionary) -> void:
	var state: StringName = _crowd.suspicion.state() if is_instance_valid(_crowd) else &"calm"
	facts["state"] = state
	facts["quiet"] = state == &"calm" and _looks.is_empty() and _dead == 0 and _fell.is_empty() and not _rung and not _known


## This night so far, as entry() takes it.
func seen() -> Dictionary:
	var dead := "none"
	if _dead > 0:
		dead = "many" if _dead >= MANY else "few"
	return {"looks": _looks.duplicate(), "dead": dead, "fell": _fell.duplicate(), "bell": _rung, "known": _known}


func _about_now(at: Vector2, roll: float, facts: Dictionary) -> Dictionary:
	var near: Array[Dictionary] = []
	for e in _events:
		var sight := DEATH_SIGHT if e.event == &"death" else SIGHT
		if is_instance_valid(_crowd):
			sight *= _crowd.sight_scale_at(at, e.at)
		if at.distance_to(e.at) <= sight:
			near.append(e)
	if near.is_empty():
		return {}
	var e: Dictionary = near[clampi(int(roll * near.size()), 0, near.size() - 1)]
	facts["event"] = e.event
	if e.look != &"":
		facts["look"] = e.look
	if e.fell != &"":
		facts["fell"] = e.fell
	return facts


## The facts of one past night, never a mix of two.
func _about_past(roll: float, facts: Dictionary) -> Dictionary:
	var count := mini(_past.size(), AGO_WEIGHTS.size())
	if count == 0:
		return {}
	var total := 0.0
	for i in count:
		total += AGO_WEIGHTS[i]
	var left := roll * total
	var pick := 0
	while pick < count - 1 and left >= AGO_WEIGHTS[pick]:
		left -= AGO_WEIGHTS[pick]
		pick += 1
	var night: Dictionary = _past[pick]
	facts.merge({"mission": night.mission, "won": night.won, "look": night.looks, "dead": night.dead, "fell": night.fell,
		"bell": night.bell, "known": night.known, "ago": pick + 1})
	return facts


## Something new to talk of, unless it is one with news of the same kind just before and within `apart` units.
func _news(event: StringName, at: Vector2, look := &"", fell := &"", apart := ONE_UNITS) -> void:
	for e in _events:
		if e.event == event and e.look == look and e.fell == fell and e.age <= ONE_SECONDS and e.at.distance_to(at) <= apart:
			return
	_events.append({"event": event, "at": at, "look": look, "fell": fell, "age": 0.0})


## A witnessed cast, quiet ones too, is news where its witness stands, unless that look is news already nearby (one storm
## seen by forty people is one event). A noise only heard is news, but no look to remember: nobody saw it.
func _on_sign_seen(witness: Person, look: StringName, _before: StringName, _after: StringName) -> void:
	if look != Suspicion.NOISE and not _looks.has(look):
		_looks.append(look)
	_news(&"cast", witness.ground_pos, look, &"", SIGHT)


func _on_danger_landed(key: String, points: Array[Vector2], _radius: float) -> void:
	var look := PowerBook.look(key)
	if look == Suspicion.NONE:
		return
	for at in points:
		_news(&"cast", at, look)


## A person's death; an animal's or a thing's is not spoken of, and nobody talks of a child's (nor counts it). It is news
## only when the town could know of it, by the rules of Crowd._on_killed(): a missing person is not even counted, and a
## body nobody can know of (the Walker's, a veiled place, a hushed town) is counted but never spoken of.
func _on_enemy_killed(enemy: DummyEnemy, kind: StringName) -> void:
	var person := enemy as Person
	if person == null or (person.profile != null and person.profile.role == CitizenProfile.Role.CHILD):
		return
	if kind == &"gone" or Crowd.SILENT_KINDS.has(kind):
		return
	_dead += 1
	var at := person.ground_pos
	if kind == &"grave" or kind == &"borrowed" or not is_instance_valid(_crowd) or _crowd.is_veiled(at) or _crowd.is_hushed():
		return
	if kind == &"doom" or kind == &"dreamless":
		_doomed.append(at)
	else:
		_news(&"death", at)


func _on_structure_destroyed(s: Structure, _kind: StringName) -> void:
	var fell := word(s)
	if fell == &"":
		return
	if not _fell.has(fell):
		_fell.append(fell)  # the town finds it, seen falling or not
	var at := s.footprint.get_center()
	if is_instance_valid(_crowd) and (_crowd.is_veiled(at) or _crowd.is_hushed()):
		return  # a fall nobody notices is no news
	_news(&"collapse", at, &"", fell)


func _on_rung() -> void:
	_rung = true


func _on_became_known(_reason: String) -> void:
	_known = true


## The looks a night can be remembered by: every one that can be seen.
static func _looks_known() -> Array:
	var out: Array = Suspicion.BASE.keys()
	out.erase(Suspicion.NOISE)
	out.append(Suspicion.UNNATURAL)
	return out


## The known words of a saved list, as StringNames (a file may hold them as plain text), once each, at most `most`.
static func _words(raw: Variant, known: Array, most: int) -> Array:
	var out: Array = []
	if not (raw is Array or raw is PackedStringArray):
		return out
	for item: Variant in raw:
		if out.size() >= most:
			break
		if item is String or item is StringName:
			var name := StringName(item)
			if known.has(name) and not out.has(name):
				out.append(name)
	return out

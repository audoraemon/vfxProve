class_name MissionTalk
extends Node
## Mission Talk's brain: watches the mission's and the wishes' people (their talk_cast()), picks the written scene that is
## true now, and keeps its time and order. One scene is said out loud at a time (`loud`); between scenes each main person
## may have a quiet one (`quiet`). It draws nothing (the talk layer reads it). Decoration only: it moves nobody, changes
## nothing in the mission, only reads people, and draws every random number from its own generator.

## Seconds from one look at the casts to the next; one cast a frame.
const LOOK_EVERY := 0.25
## Seconds a reaction waits for its turn before it is old.
const REACT_WAIT := 12.0
## Seconds of silence after a scene, before a `stage` scene.
const GAP := 4.0
## Seconds a person stays quiet after a scene (from, to).
const REST := Vector2(12, 20)
## The farthest two speakers of a scene stand, in units.
const APART := 8.0
const BYSTANDER_REACH := 5.0
## A danger this far beyond its radius from a cast's place is feared for it, this long.
const DANGER_REACH := 6.0
const DANGER_SECONDS := 12.0
## Seconds after the night begins before anybody speaks out loud.
const FIRST_WORDS := 5.0
## A `run` scene's last line ends this long before its time does.
const END_MARGIN := 0.5
## The crowd's people with a quiet scene at once.
const CROWD_QUIET := 4
const SEED_OFFSET := 91


## One written scene: as it waits for its turn, and as it is said. `lines`, `by` and `line` grow as it goes: a `run`
## scene leaves lines out. A speaker with no body is null in `people`.
class Scene extends TownTalk.Talk:
	var row: Dictionary
	## 0 the mission's director, 1 and up the night's wishes.
	var source := 0
	## The present line's speaker's ground place when it has no body; INF for a body.
	var voice := Vector2.INF
	## For each of `people`: its role, and its voice's place (INF: a body).
	var roles: Array = []
	var places: Array = []
	## The row's names of them, digits and all.
	var keys: Array = []
	## The places in row.say of the lines said, as `lines` has them.
	var says: Array = []
	## What is spent once it has begun; `set_key` "" when nothing besides.
	var key := ""
	var set_key := ""
	var urgency := 0

	func voice_before() -> Vector2:
		return places[by[line - 1]] if _answers() else Vector2.INF

	## The line before, only when another one said it.
	func before() -> String:
		return lines[line - 1] if _answers() else ""

	func speaker_before() -> Variant:
		return _sayer(line - 1) if _answers() else null

	func mood_at(i: int) -> StringName:
		return SceneText.mood(row, says[i])

	func _answers() -> bool:
		return line > 0 and line < by.size() and by[line - 1] != by[line]


## Null: nobody speaks out loud.
var loud: Scene
## The quiet scenes: a mark each, their words only once opened.
var quiet: Array = []
## The world the player sees, in world pixels; no area: everything is seen. The layer sets these three.
var screen := Rect2()
## False when the camera is too far out to read.
var readable := true
## True while a power is aimed.
var folded := false
## The rows scenes are taken from; a test sets its own.
var rows: Array = []:
	set(value):
		rows = value
		_own_rows = true
## Scenes said out loud since setup().
var played := 0
## Every line said as [clock, when, role, words], only while `keep_log`.
var log: Array = []
var keep_log := false

var _town: TownTalk
var _crowd: Crowd
var _rules: Variant = null
var _rng := RandomNumberGenerator.new()
var _own_rows := false
var _clock := 0.0
var _quiet_until := 0.0
var _since := LOOK_EVERY
var _turn := 1 << 30
var _total := 0.0
var _finished := false
## Keys of what was said this night.
var _said := {}
## By source: its cast, when it was read, its scenes ready to be said, its reactions waiting, the
## moments true at the last reading and ever, and until when a danger is feared. A reaction waits as its set
## (_set_of() -> since when).
var _casts := {}
var _read_at := {}
var _ready_scenes := {}
var _pending := {}
var _prev := {}
var _was := {}
var _danger := {}
## The row taken from each set, while it holds.
var _choice := {}
## Instance ids, or voices' names, resting -> until when.
var _rest := {}


## A new night: nothing said yet. `town` lends it the people it speaks with.
func setup(town: TownTalk, crowd: Crowd, seed_value: int) -> MissionTalk:
	clear()
	_leave_crowd()
	_town = town
	_crowd = crowd
	_rng.seed = seed_value + SEED_OFFSET
	_said.clear()
	_choice.clear()
	_rest.clear()
	log.clear()
	played = 0
	_clock = 0.0
	_quiet_until = 0.0
	crowd.danger_landed.connect(_on_danger_landed)
	return self


## The act's rules, whose director and wishes are watched from here; null lets go.
func attach(rules: Rules) -> void:
	clear()
	_prev.clear()
	_was.clear()
	_finished = false
	_rules = rules
	if rules == null:
		return
	_total = rules.time_left
	if not _own_rows:
		var own: Array = []
		if rules.mission != null and String(MissionBook.split_city(rules.mission.id)[0]) == "trial":
			own.append_array(TrialScenes.ROWS)
		own.append_array(WishScenes.ROWS)
		rows = own
		_own_rows = false


## Ends every scene and lets the town's people go. What was said stays said.
func clear() -> void:
	_end_loud()
	while not quiet.is_empty():
		_drop_quiet(quiet.back(), false)
	_casts.clear()
	_read_at.clear()
	_ready_scenes.clear()
	_pending.clear()
	_danger.clear()
	_since = LOOK_EVERY
	_turn = 1 << 30


## The night ends for `reason`: everything stops, and one `last` line is said by one the player sees, if there is one:
## the mission's before the wishes', a wish's only on a night that was won.
func finish(reason: String, ascended: bool) -> void:
	clear()
	_finished = true
	if not Settings.live_talk or not is_instance_valid(_crowd) or not is_instance_valid(_rules):
		return
	var extra := {StringName("end_" + reason): true}
	if ascended:
		extra[&"ascended"] = true
	var won := ascended or _won()
	for source in _source_count():
		var cast := _read(source, extra)
		if cast == null or (source > 0 and not won):
			continue
		var wish := _wish_of(source)
		for row: Dictionary in rows:
			if row.kind != &"last" or not _belongs(row, source, wish) or not _allowed(row, source, won) \
					or not SceneText.fits(row, cast.now):
				continue
			var s := _cast(source, row, wish)
			if s != null and _seen(s):
				_start(s)
				s.hold = INF
				return


func _process(delta: float) -> void:
	step(delta)


func _exit_tree() -> void:
	clear()


## `delta` seconds of everything.
func step(delta: float) -> void:
	_clock += delta
	if not is_instance_valid(_crowd):
		return
	if not Settings.live_talk:
		if loud != null or not quiet.is_empty():
			clear()
		return
	if _finished:
		if loud != null and not _holds(loud):
			_end_loud()
		return
	if not is_instance_valid(_rules):
		if loud != null or not quiet.is_empty():
			clear()
		return
	_look(delta)
	_expire()
	_step_loud(delta)
	_step_quiet(delta)
	if loud == null:
		var next := _best()
		if next != null:
			_start(next)


## The scenes ready to be said whose first speaker is off the screen.
func calling() -> Array:
	var out: Array = []
	var seen := {}
	for source: int in _ready_scenes:
		for s: Scene in _ready_scenes[source]:
			if _spent(s) or _dropped(s) or not _holds(s) or _seen(s):
				continue
			var first: Variant = s.people[0]
			var at: Vector2 = s.places[0]
			var whom: Variant = _whom(s, 0)
			if seen.has(whom):
				continue
			seen[whom] = true
			out.append({"who": first, "voice": at, "mark": SceneText.mark(s.row, 0), "mood": SceneText.mood(s.row, 0)})
	return out


## Gives a quiet scene its words. A row said meanwhile is not said again: the scene ends, and a later look may give its
## person another.
func open(s: Scene) -> void:
	if not quiet.has(s) or not s.lines.is_empty():
		return
	if _said.has(s.key):
		_drop_quiet(s, false)
		return
	_said[s.key] = true
	_say(s, 0)


## -- the casts --


func _source_count() -> int:
	return 1 + (_rules.descent.wishes.size() if _rules.descent != null else 0)


## The id of the wish a source is, "" for the mission.
func _wish_of(source: int) -> String:
	if source == 0:
		return ""
	var wish: Wish = _rules.descent.wishes[source - 1]
	return wish.def.id


func _look(delta: float) -> void:
	_since += delta
	var count := _source_count()
	if _turn >= count:
		if _since < LOOK_EVERY:
			return
		_since = 0.0
		_turn = 0
	_refresh(_turn)
	_turn += 1


## Reads a source's cast again and finds what it has to say.
func _refresh(source: int) -> void:
	var cast := _read(source)
	if cast == null:
		return
	_edges(source, cast)
	_gather(source, cast)
	_keep_quiet(source, cast)


## A source's cast as it is now, with the talk's own moments; null when the source is gone.
func _read(source: int, extra := {}) -> TalkCast:
	if source >= _source_count():
		return null
	var cast: TalkCast = _casts.get(source)
	if cast == null:
		cast = TalkCast.new()
		_casts[source] = cast
	cast.clear()
	if source == 0:
		if _rules.director != null:
			_rules.director.talk_cast(cast)
	else:
		(_rules.descent.wishes[source - 1] as Wish).talk_cast(cast)
	_read_at[source] = _clock
	cast.now.merge(extra, true)
	cast.now[_light()] = true
	if _crowd.suspicion.known:
		cast.now[&"known"] = true
	if _won():
		cast.now[&"won"] = true
	if _total > 0.0 and _rules.time_left <= _total * 0.5:
		cast.now[&"half"] = true
	if float(_danger.get(source, 0.0)) > _clock:
		cast.now[&"danger"] = true
	if not _was.has(source):
		_was[source] = {}
	var was: Dictionary = _was[source]
	for moment: StringName in cast.now:
		was[moment] = true
	for moment: StringName in was:
		if not cast.now.get(moment, false):
			cast.now[StringName("after_%s" % moment)] = true
	for moment: StringName in was:
		cast.now[StringName("was_%s" % moment)] = true
	return cast


func _light() -> StringName:
	var memory: TownMemory = _town._memory if is_instance_valid(_town) else null
	return memory.about(&"daily", Vector2.ZERO, 0.0).get("light", &"day") if memory != null else &"day"


func _won() -> bool:
	return _rules.main_done or _rules.won


## A moment that has just become true queues its reactions.
func _edges(source: int, cast: TalkCast) -> void:
	var before: Dictionary = _prev.get(source, {})
	_prev[source] = cast.now.duplicate()
	var wish := _wish_of(source)
	for row: Dictionary in rows:
		if row.kind != &"react" or not cast.now.get(row.when, false) or before.get(row.when, false) \
				or not _belongs(row, source, wish):
			continue
		var group := _set_of(wish, row)
		if _said.has(group):
			continue
		if not _pending.has(source):
			_pending[source] = {}
		if not _pending[source].has(group):
			_pending[source][group] = _clock


func _expire() -> void:
	for source: int in _pending:
		var waiting: Dictionary = _pending[source]
		for key: String in waiting.keys():
			if _clock - float(waiting[key]) > REACT_WAIT:
				_said[key] = true
				waiting.erase(key)


## Whether `row` is this source's: the mission's rows name no wish; a wish's are its own and, when it has one, those for
## any wish.
func _belongs(row: Dictionary, source: int, wish: String) -> bool:
	var of := String(row.get("wish", ""))
	if source == 0:
		return of == ""
	if of != "any":
		return of == wish
	for other: Dictionary in rows:
		if String(other.get("wish", "")) == wish:
			return true
	return false


## After the win a row of the mission is said only if it asks for it.
func _allowed(row: Dictionary, source: int, won: bool) -> bool:
	return source > 0 or not won or row.get("won", false) or row.when == &"won" or &"won" in row.get("needs", [])


static func _row_key(wish: String, row: Dictionary) -> String:
	return "%s|%d" % [wish, row.hash()]


## The rows of one kind with the same moment, wish and set: of the `stage` and `react` ones, one is said a night.
static func _set_of(wish: String, row: Dictionary) -> String:
	return "%s|%s|%s|%s" % [wish, row.kind, row.when, row.get("set", "")]


## The scenes a source has ready: its `run`, and one from each set of its reactions and stage rows.
func _gather(source: int, cast: TalkCast) -> void:
	var found: Array = []
	_ready_scenes[source] = found
	var wish := _wish_of(source)
	var sets := {}
	for row: Dictionary in rows:
		var kind: StringName = row.kind
		if not (kind == &"stage" or kind == &"run" or kind == &"react") or not _belongs(row, source, wish) \
				or not _allowed(row, source, cast.now.has(&"won")) or not SceneText.fits(row, cast.now):
			continue
		var key := _row_key(wish, row)
		var group := _set_of(wish, row)
		var in_set: bool = row.get("set", &"") != &""
		if kind == &"react" and not _pending.get(source, {}).has(group):
			continue
		if (kind == &"run" and _said.has(key)) or (_said.has(group) and (kind != &"run" or in_set)):
			continue
		var s := _cast(source, row, wish)
		if s == null:
			continue
		if kind == &"run":
			s.key = key
			s.set_key = group if in_set else ""
			found.append(s)
			continue
		s.key = group
		if not sets.has(group):
			sets[group] = []
		sets[group].append(s)
	for group: String in sets:
		var fit: Array = sets[group]
		var chosen: Scene = null
		for s: Scene in fit:
			if s.row.hash() == _choice.get(group, 0):
				chosen = s
		if chosen == null:
			chosen = fit[_rng.randi_range(0, fit.size() - 1)]
			_choice[group] = chosen.row.hash()
		found.append(chosen)


## -- casting --


## `row` with its speakers found, or null when one cannot be. `first` (a person) or `from` (a role with a voice) sets who
## says the first line; `taken` holds ids that are busy elsewhere.
func _cast(source: int, row: Dictionary, wish: String, first: Variant = null, taken := {}) -> Scene:
	var cast: TalkCast = _casts[source]
	var keys: Array = []
	var sought: Array = []
	for line: Array in row.say:
		var role: StringName = line[0]
		if keys.has(role) or sought.has(role):
			continue
		var base := SceneText.base(role)
		if not cast.people.has(base) and not cast.voices.has(base) and (base == &"bystander" or cast.near.has(base)):
			sought.append(role)
		else:
			keys.append(role)
	keys.append_array(sought)
	var people: Array = []
	var places: Array = []
	var roles: Array = []
	var at: Array = []  # each one's ground place
	var used := taken.duplicate()
	for role: StringName in keys:
		var base := SceneText.base(role)
		var who: Variant = null
		var voice := Vector2.INF
		if first != null and role == row.say[0][0]:
			who = first
		elif sought.has(role):
			var spot: Variant = cast.near.get(base, at[0] if not at.is_empty() else null)
			if spot == null:
				return null
			who = _bystander(spot, used)
		else:
			who = _pick(cast.people.get(base, []), used, at)
			if who == null and cast.voices.has(base):
				voice = cast.voices[base]
		if who == null and voice == Vector2.INF:
			return null
		var place: Vector2 = voice if who == null else (who as Person).ground_pos
		for other: Vector2 in at:
			if other.distance_to(place) > APART:
				return null
		if who != null:
			used[who.get_instance_id()] = true
		people.append(who)
		places.append(voice)
		roles.append(base)
		at.append(place)
	# The first line's speaker comes first.
	var lead := keys.find(row.say[0][0])
	for list: Array in [keys, people, places, roles]:
		var moved: Variant = list[lead]
		list.remove_at(lead)
		list.push_front(moved)
	var s := Scene.new()
	s.row = row
	s.source = source
	s.people = people
	s.places = places
	s.roles = roles
	s.by = []
	for who: Variant in people:
		s.ids.append(0 if who == null else who.get_instance_id())
	s.keys = keys
	s.topic = row.when
	s.urgency = SceneText.urgency(row)
	s.mark = SceneText.mark(row, 0)
	s.mood = SceneText.mood(row, 0)
	s.voice = places[0]
	return s


## Of `there`, one who can speak: the first speaker one the player sees, the others the nearest to it.
func _pick(there: Array, used: Dictionary, at: Array) -> Variant:
	var best: Variant = null
	var best_d := INF
	for one: Variant in there:
		if not is_instance_valid(one) or used.has(one.get_instance_id()) or not _able(one):
			continue
		var p: Person = one
		var d := p.ground_pos.distance_to(at[0]) if not at.is_empty() else (0.0 if _on_screen(p.position) else 1.0)
		if d < best_d:
			best = p
			best_d = d
	return best


## The nearest free grown citizen within BYSTANDER_REACH of `spot` who is nobody in any cast.
func _bystander(spot: Vector2, used: Dictionary) -> Variant:
	var cast_ids := {}
	for cast: TalkCast in _casts.values():
		for there: Array in cast.people.values():
			for one: Variant in there:
				if is_instance_valid(one):
					cast_ids[one.get_instance_id()] = true
	var best: Variant = null
	var best_d := BYSTANDER_REACH
	for one: Variant in _crowd.citizens:
		if not is_instance_valid(one):
			continue
		var p: Person = one
		var d := p.ground_pos.distance_to(spot)
		if d > best_d or not _able(p) or p.soldier or p.is_child() or p.mind != Person.Mind.CALM or p.has_goal() \
				or not p.statuses.is_empty() or used.has(p.get_instance_id()) or cast_ids.has(p.get_instance_id()) \
				or _crowd.held_by_mission(p) or (is_instance_valid(_town) and _town.has_tag(p)):
			continue
		best = p
		best_d = d
	return best


## Whether a valid `p` can speak. Read only.
func _able(p: Person) -> bool:
	return p.is_alive() and p.state == DummyEnemy.State.WANDER and not p.inside and not p.parked and not p.is_down() \
		and not p.is_frozen() and p.mind != Person.Mind.ASLEEP and p.mind != Person.Mind.PANIC \
		and p.mind != Person.Mind.FLEE and not p.held_by_god() and not p.burning()


## Whether everyone of `s` can still speak.
func _holds(s: Scene) -> bool:
	for i in s.people.size():
		if s.places[i] != Vector2.INF:
			if not _casts.has(s.source) or not (_casts[s.source] as TalkCast).voices.has(s.roles[i]):
				return false
			continue
		var p: Variant = s.people[i]
		if not is_instance_valid(p) or not _able(p):
			return false
	return true


func _on_screen(at: Vector2) -> bool:
	return not screen.has_area() or screen.has_point(at)


## Whether the player sees the first speaker of a valid scene.
func _seen(s: Scene) -> bool:
	if s.places[0] != Vector2.INF:
		return _on_screen(Iso.ground_to_screen(s.places[0]))
	return _on_screen((s.people[0] as Person).position)


## -- the scene out loud --


func _spent(s: Scene) -> bool:
	return _said.has(s.key) or (s.set_key != "" and _said.has(s.set_key))


## A reaction that has waited too long, or has been said.
func _dropped(s: Scene) -> bool:
	return s.row.kind == &"react" and not _pending.get(s.source, {}).has(s.key)


## The most urgent scene that may begin now, or null. A wish waits while the mission has one.
func _best() -> Scene:
	if folded or not readable or _clock < FIRST_WORDS:
		return null
	var best: Scene = null
	var mission := loud != null and loud.source == 0
	for source: int in _ready_scenes:
		for s: Scene in _ready_scenes[source]:
			if _spent(s) or _dropped(s) or not _holds(s) or not _seen(s):
				continue
			mission = mission or source == 0
			if s.row.kind == &"stage" and _clock < _quiet_until:
				continue
			if best == null or s.urgency > best.urgency or (s.urgency == best.urgency and source < best.source):
				best = s
	return null if best != null and best.source > 0 and mission else best


func _start(s: Scene) -> void:
	var whom := {}
	for i in s.people.size():
		whom[_whom(s, i)] = true
	for q: Scene in quiet.duplicate():
		for i in q.people.size():
			if whom.has(_whom(q, i)):
				_drop_quiet(q, false)
				break
	_said[s.key] = true
	if s.set_key != "":
		_said[s.set_key] = true
	if _pending.has(s.source):
		_pending[s.source].erase(s.key)
	for one: Variant in s.people:
		if one != null and is_instance_valid(_town):
			_town.lend(one)
	loud = s
	played += 1
	if s.row.kind == &"run":
		_say_run(s)
	else:
		_say(s, 0)


static func _whom(s: Scene, i: int) -> Variant:
	return s.ids[i] if s.places[i] == Vector2.INF else "%d %s" % [s.source, s.roles[i]]


## Says line `i` of the row.
func _say(s: Scene, i: int) -> void:
	var line: Array = s.row.say[i]
	var at: int = s.keys.find(line[0])
	var words: String = line[1]
	s.says.append(i)
	s.lines.append(words)
	s.by.append(at)
	s.line = s.lines.size() - 1
	s.waited = 0.0
	s.hold = TownTalk.seconds(words)
	s.mood = SceneText.mood(s.row, i)
	s.mark = SceneText.mark(s.row, i)
	s.voice = s.places[at]
	var p: Variant = s.people[at]
	if is_instance_valid(p):
		_pose(p, SceneText.pose(s.row, i))
	if keep_log:
		log.append([_clock, s.row.when, line[0], words])


## Seconds the `run` scene's source says are left, at this moment.
func _left(s: Scene) -> float:
	var cast: TalkCast = _casts[s.source]
	return cast.left - (_clock - float(_read_at[s.source]))


## A `run` scene's next line, fitted to the time left: lines are given up from the end of `keep` (those not in it first),
## and the time to spare is shared between those still to come. False when none is left to say.
func _say_run(s: Scene) -> bool:
	var keep: Array = s.row.keep
	var order: Array = range(s.row.say.size())
	order.erase(keep[0])
	order.append(keep[0])
	var rest := order.slice(order.find(s.says.back()) + 1 if not s.says.is_empty() else 0)
	if rest.is_empty():
		return false
	var left := _left(s)
	var need := 0.0
	for i: int in rest:
		need += TownTalk.seconds(s.row.say[i][1])
	while rest.size() > 1 and need > left - END_MARGIN:
		var worst := -1
		var worst_rank := 0
		for i: int in rest:
			var rank := keep.find(i) if keep.has(i) else keep.size() + i
			if rank > worst_rank:
				worst = i
				worst_rank = rank
		rest.erase(worst)
		need -= TownTalk.seconds(s.row.say[worst][1])
	_say(s, rest[0])
	if left != INF:
		s.hold += maxf(0.0, left - END_MARGIN - need) / rest.size()
	return true


func _step_loud(delta: float) -> void:
	if loud == null:
		return
	if not _holds(loud):
		_end_loud()
		return
	var next := _best()
	if next != null and next.urgency == 5 and loud.urgency < 5:
		_end_loud()
		_start(next)
		return
	var run: bool = loud.row.kind == &"run"
	if not folded and readable:
		loud.age += delta
		loud.waited += delta
		# The clock has run ahead: the line is cut short so that the last one still fits.
		if run and loud.says.back() != loud.row.keep[0] and loud.waited >= 1.0 \
				and loud.hold - loud.waited + TownTalk.seconds(loud.row.say[loud.row.keep[0]][1]) + END_MARGIN > _left(loud) + 0.25:
			loud.hold = loud.waited
	var over := loud.waited >= loud.hold
	if not over:
		return
	if next != null and next.urgency > loud.urgency:
		_end_loud()
		_start(next)
		return
	var cast := _read(loud.source)
	if cast == null or not SceneText.fits(loud.row, cast.now) or not _allowed(loud.row, loud.source, cast.now.has(&"won")) \
			or not _holds(loud):
		_end_loud()
		return
	if folded or not readable:
		return
	if run:
		if not _say_run(loud):
			_end_loud()
	elif loud.says.size() < loud.row.say.size():
		_say(loud, loud.says.size())
	else:
		_end_loud()


func _end_loud() -> void:
	if loud == null:
		return
	var s := loud
	loud = null
	_quiet_until = _clock + GAP
	_let_go(s, true)


## Lets the people of a scene go; `rest`: they stay quiet for a while.
func _let_go(s: Scene, rest: bool) -> void:
	var until := _clock + _rng.randf_range(REST.x, REST.y)
	for i in s.people.size():
		if rest:
			_rest[_whom(s, i)] = until
		var p: Variant = s.people[i]
		if is_instance_valid(p):
			_pose(p, -1)
		if s.places[i] == Vector2.INF and is_instance_valid(_town):
			_town.take_back(s.ids[i])


## The move drawn while `p` speaks (a place in PeopleArt.ANIMS; below 0 ends it). The drawing comes with the layer.
func _pose(_p: Person, _anim: int) -> void:
	pass


## -- quiet scenes --


## Each main person of a source that is not speaking gets a quiet scene, if a row has words for its role.
func _keep_quiet(source: int, cast: TalkCast) -> void:
	for q: Scene in quiet.duplicate():
		if q.source == source and (not _holds(q) or not SceneText.fits(q.row, cast.now) \
				or not _allowed(q.row, source, cast.now.has(&"won"))):
			_drop_quiet(q, false)
	var wish := _wish_of(source)
	var said_by := {}  # role -> its quiet rows that fit and are unsaid
	for row: Dictionary in rows:
		if row.kind == &"quiet" and _belongs(row, source, wish) and _allowed(row, source, cast.now.has(&"won")) \
				and SceneText.fits(row, cast.now) and not _said.has(_row_key(wish, row)):
			var role := SceneText.base(row.say[0][0])
			if not said_by.has(role):
				said_by[role] = []
			said_by[role].append(row)
	if said_by.is_empty():
		return
	var busy := {}
	var crowd_marks := 0
	for s: Scene in quiet + ([loud] if loud != null else []):
		for i in s.people.size():
			busy[_whom(s, i)] = true
		if s != loud and s.roles[0] == &"crowd":
			crowd_marks += 1
	for role: StringName in said_by:
		var there: Array = cast.people.get(role, []).duplicate()
		if there.is_empty() and cast.voices.has(role):
			there = [null]
		for one: Variant in there:
			if role == &"crowd" and crowd_marks >= CROWD_QUIET:
				break
			if one != null and (not is_instance_valid(one) or not _able(one)):
				continue
			var whom: Variant = "%d %s" % [source, role] if one == null else one.get_instance_id()
			if busy.has(whom) or float(_rest.get(whom, 0.0)) > _clock:
				continue
			var fit: Array = said_by[role].filter(func(row: Dictionary) -> bool: return not quiet.any(
					func(q: Scene) -> bool: return q.row.hash() == row.hash()))
			if fit.is_empty():
				fit = said_by[role]
			var row: Dictionary = fit[_rng.randi_range(0, fit.size() - 1)]
			var s := _cast(source, row, wish, one, busy)
			if s == null or _whom(s, 0) != whom:
				continue
			s.key = _row_key(wish, row)
			s.hold = INF
			for i in s.people.size():
				busy[_whom(s, i)] = true
				if s.places[i] == Vector2.INF and is_instance_valid(_town):
					_town.lend(s.people[i])
			quiet.append(s)
			if role == &"crowd":
				crowd_marks += 1


func _step_quiet(delta: float) -> void:
	for i in range(quiet.size() - 1, -1, -1):
		var s: Scene = quiet[i]
		if not _holds(s):
			_drop_quiet(s, false)
			continue
		if s.lines.is_empty():
			continue
		s.age += delta
		s.waited += delta
		if s.waited < s.hold:
			continue
		var cast := _read(s.source)
		if cast == null or s.says.size() >= s.row.say.size() or not SceneText.fits(s.row, cast.now):
			_drop_quiet(s, true)
		else:
			_say(s, s.says.size())


func _drop_quiet(s: Scene, rest: bool) -> void:
	quiet.erase(s)
	_let_go(s, rest)


## -- dangers --


func _on_danger_landed(_key: String, points: Array[Vector2], radius: float) -> void:
	for source: int in _casts:
		for place: Vector2 in (_casts[source] as TalkCast).places:
			for point: Vector2 in points:
				if point.distance_to(place) <= radius + DANGER_REACH:
					_danger[source] = _clock + DANGER_SECONDS


func _leave_crowd() -> void:
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger_landed):
		_crowd.danger_landed.disconnect(_on_danger_landed)

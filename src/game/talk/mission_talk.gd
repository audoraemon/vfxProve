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
## Seconds with no scene said out loud after which a set of `stage` rows that has spoken may say another of its rows.
const SET_AGAIN := 30.0
## Seconds a person stays quiet after a scene (from, to).
const REST := Vector2(12, 20)
## The farthest two speakers of a scene stand when it begins, in units (about a third of the screen's width); one who has walked since still
## answers within STRAY. Speakers of a row marked "wide" call to each other across something they share, within WIDE.
const APART := 4.5
const STRAY := 6.0
const WIDE := 8.0
const BYSTANDER_REACH := 5.0
## For a `last` row, how far from a place one is sought to speak there.
const WITNESS_REACH := 8.0
## A danger this far beyond its radius from a cast's place is feared for it, this long.
const DANGER_REACH := 6.0
const DANGER_SECONDS := 12.0
## Seconds after the night begins before anybody speaks out loud.
const FIRST_WORDS := 5.0
## A `run` scene's last line ends this long before its time does.
const END_MARGIN := 0.5
## The most marks the quiet scenes of one role of a source (the crowd) show at once: one a scene, over its first speaker.
const CROWD_QUIET := 4
const SEED_OFFSET := 91
## The people of the quiet scenes are asked whether they can still speak in turn, all of them within this long.
const QUIET_CHECK := 0.1


## A row as one source says it, its keys made once: `key` for the row itself, `group` for its set.
class Entry:
	var row: Dictionary
	## Its row's, at hand: most of a look is passing rows whose moment is not true.
	var kind: StringName
	var when: StringName
	var key: String
	var group: String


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
	## Of `keys`, those of a `last` row sought near a place: they speak while awake, calm or not.
	var loose: Array = []
	## A `run` scene: the slot of the speaker of its keep[0], without whom it neither begins nor goes on.
	var prayer := 0
	## The places in row.say of the lines said, as `lines` has them.
	var says: Array = []
	## Slot -> how many lines had been said when another took it: the lines before that are not its present speaker's.
	var taken_over := {}
	## What is spent once it has begun; `set_key` "" when nothing besides.
	var key := ""
	var set_key := ""
	var urgency := 0
	## The Entry it was cast from, so the next look can take the scene again instead of casting it anew.
	var row_key := ""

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
		return line > 0 and line < by.size() and by[line - 1] != by[line] and line - 1 >= int(taken_over.get(by[line - 1], 0))


## Null: nobody speaks out loud.
var loud: Scene
## The quiet scenes: a mark each, their words only once opened.
var quiet: Array = []
## The world the player sees, in world pixels; no area: everything is seen. The layer sets these three.
var screen := Rect2():
	set(value):
		if value != screen:
			screen = value
			_stale = true
## False when the camera is too far out to read.
var readable := true:
	set(value):
		if value != readable:
			readable = value
			_stale = true
## True while a power is aimed.
var folded := false:
	set(value):
		if value != folded:
			folded = value
			_stale = true
## True while the night's intro runs: nobody is heard then, and the clock of the first words stands.
var intro := Callable()
## The rows scenes are taken from; a test sets its own.
var rows: Array = []:
	set(value):
		rows = value
		_own_rows = true
		_index()
		_stale = true
## Times the ready scenes have been searched.
var bests := 0
## Scenes said out loud since setup().
var played := 0
## Lines said and scenes out loud ended: the layer looks again in the frame this changes.
var spoken := 0
## Every line said as [clock, when, role, words], only while `keep_log`.
var log: Array = []
var keep_log := false

var _town: TownTalk
var _crowd: Crowd
var _rules: Variant = null
var _rng := RandomNumberGenerator.new()
var _own_rows := false
## `rows` by source: "" the mission's, a wish's id its own and those for any wish; each an Array of Entry.
var _entries := {}
## Of `_entries`, those each reading of a source walks: what may be said out loud, the reactions, and the quiet ones.
var _ready_rows := {}
var _react_rows := {}
var _quiet_rows := {}
## The scene _best() found, whether anything it was found by has changed since, and the clock at which a wait is over
## and the answer changes by itself.
var _next: Scene
var _stale := true
var _due := INF
## Steps taken, which gives each quiet scene its turn.
var _steps := 0
## Frames since the last step, and their time (TownTalk.STEP_FRAMES).
var _frames := 0
var _owed := 0.0
var _night := false
## Gathered once a look, when a bystander is first sought: the ids of everyone in any cast (null: not yet), and the
## citizens out of doors with their places.
var _cast_ids: Variant = null
## The ids of those alone in a role in the casts last read, gathered when first asked (null: not yet).
var _named: Variant = null
var _outside: Array = []
var _outside_at := PackedVector2Array()
var _clock := 0.0
var _quiet_until := 0.0
## The clock when the last scene out loud ended; 0: none has been said this night.
var _silent_since := 0.0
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
## By source: the moments whose `run` scene has begun, until they end; and the clock each moment last began at.
var _ran := {}
var _began := {}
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
	_silent_since = 0.0
	_frames = 1  # a frame ahead of the town's talk, so the two never step in one frame
	_owed = 0.0
	crowd.danger_landed.connect(_on_danger_landed)
	return self


## The act's rules, whose director and wishes are watched from here; null lets go.
func attach(rules: Rules) -> void:
	clear()
	_prev.clear()
	_was.clear()
	_ran.clear()
	_began.clear()
	_finished = false
	_rules = rules
	if rules == null:
		return
	_total = rules.time_left
	var memory: TownMemory = _town._memory if is_instance_valid(_town) else null
	_night = memory != null and memory.about(&"daily", Vector2.ZERO, 0.0).get("light", &"day") == &"night"
	if not _own_rows:
		var own: Array = []
		if rules.director != null:
			own.append_array(rules.director.talk_rows())
		own.append_array(WishScenes.ROWS)
		rows = own
		_own_rows = false


## The night is left or begun again: every scene ends and nothing listens to the crowd.
func leave_town() -> void:
	attach(null)
	_leave_crowd()
	_crowd = null


## Ends every scene and lets the town's people go. What was said stays said.
func clear() -> void:
	_end_loud()
	while not quiet.is_empty():
		_drop_quiet(quiet.back(), false)
	_casts.clear()
	_named = null
	_read_at.clear()
	_ready_scenes.clear()
	_pending.clear()
	_danger.clear()
	_since = LOOK_EVERY
	_turn = 1 << 30
	_next = null
	_stale = true


## The night ends for `reason`: everything stops, and one `last` line is said by one the player sees, if there is one:
## the mission's before the wishes', a wish's only on a night that was won. When neither has a row at its place and on the
## screen, those marked "anywhere" are sought where the player looks.
func finish(reason: String, ascended: bool) -> void:
	clear()
	_finished = true
	if not Settings.live_talk or not is_instance_valid(_crowd) or not is_instance_valid(_rules):
		return
	var extra := {StringName("end_" + reason): true}
	if ascended:
		extra[&"ascended"] = true
	var won := ascended or _won()
	var casts := {}
	for source in _source_count():
		var cast := _read(source, extra)
		if cast != null and (source == 0 or won):
			casts[source] = cast
	for anywhere: bool in [false, true]:
		for source: int in casts:
			var cast: TalkCast = casts[source]
			if anywhere:
				if cast.eye == Vector2.INF:
					continue
				cast.near[&"witness"] = cast.eye
			var wish := _wish_of(source)
			for entry: Entry in _entries.get(wish, []):
				var row := entry.row
				if row.kind != &"last" or (anywhere and not row.get("anywhere", false)) or not _allowed(row, source, won) \
						or not SceneText.fits(row, cast.now):
					continue
				var s := _cast(source, row, wish)
				if s != null and _seen(s):
					_start(s)
					s.hold = INF
					return


## The ending's last line: `said` is whether its words are on the screen. No words, no move.
func voice_last(said: bool) -> void:
	if not _finished or loud == null:
		return
	var p: Variant = loud.speaker()
	if is_instance_valid(p):
		_pose(p, SceneText.pose(loud.row, loud.says[loud.line]) if said else -1)


## The game steps the written talk as it does the town's: every few frames, with the time of all of them.
func _process(delta: float) -> void:
	_owed += delta
	_frames += 1
	if _frames < TownTalk.STEP_FRAMES:
		return
	var due := _owed
	_frames = 0
	_owed = 0.0
	step(due)


func _exit_tree() -> void:
	clear()


## `delta` seconds of everything.
func step(delta: float) -> void:
	if not (intro.is_valid() and intro.call()):
		_clock += delta
	if not is_instance_valid(_crowd):
		return
	if not Settings.live_talk:
		_hush()
		return
	if _finished:
		# The last line goes with a speaker who can speak no more, or whom the player no longer sees.
		if loud != null and not (_holds(loud) and _seen(loud)):
			_end_loud()
		return
	if not is_instance_valid(_rules):
		_hush()
		return
	_look(delta)
	_expire()
	_step_loud(delta)
	_step_quiet(delta)
	if loud == null:
		var next := _best()
		if next != null:
			_start(next)


## Clears when there is anything to clear: an edge mark must not stand on once talk is off.
func _hush() -> void:
	if loud != null or not quiet.is_empty() or not _ready_scenes.is_empty():
		clear()


## The scenes ready to be said whose first speaker is off the screen.
func calling() -> Array:
	var out: Array = []
	var seen := {}
	for source: int in _ready_scenes:
		for s: Scene in _ready_scenes[source]:
			if _spent(s) or _dropped(s) or _hushed(s.row, source):
				continue
			var line := _lead(s)
			var slot := s.keys.find(s.row.say[line][0])
			# The one seen is not calling, whatever else: the dearer question is asked only of those out of sight.
			if not _can(s, slot) or _seen(s) or not _holds(s):
				continue
			var first: Variant = s.people[slot]
			var at: Vector2 = s.places[slot]
			var whom: Variant = _whom(s, slot)
			if seen.has(whom):
				continue
			seen[whom] = true
			out.append({"who": first, "voice": at, "mark": SceneText.mark(s.row, line), "mood": SceneText.mood(s.row, line)})
	return out


## Gives a quiet scene its words. A row said meanwhile is not said again: the scene ends, and a later look may give its
## person another.
func open(s: Scene) -> void:
	if not quiet.has(s) or not s.lines.is_empty():
		return
	# Its speaker may be able to say nothing since the last time he was asked, or its answerer have walked off: asked now.
	if _said.has(s.key) or not _holds(s) or not range(s.people.size()).all(func(i: int) -> bool: return _near(s, i)):
		_drop_quiet(s, false)
		return
	_said[s.key] = true
	_stale = true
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
	# M-R37: a hidden scene ends at the look that finds its moment over. One the player can read ends with its line.
	if loud != null and loud.source == source and (folded or not readable) \
			and not (SceneText.fits(loud.row, cast.now) and _allowed(loud.row, source, cast.now.has(&"won"))):
		_end_loud()
	_gather(source, cast)
	_keep_quiet(source, cast)


## A source's cast as it is now, with the talk's own moments; null when the source is gone.
func _read(source: int, extra := {}) -> TalkCast:
	if source >= _source_count():
		return null
	_stale = true
	var cast: TalkCast = _casts.get(source)
	if cast == null:
		cast = TalkCast.new()
		_casts[source] = cast
	cast.clear()
	cast.eye = Iso.screen_to_ground(screen.get_center()) if screen.has_area() else Vector2.INF
	_cast_ids = null
	_named = null
	if source == 0:
		if _rules.director != null:
			_rules.director.talk_cast(cast)
	else:
		(_rules.descent.wishes[source - 1] as Wish).talk_cast(cast)
	_read_at[source] = _clock
	cast.now.merge(extra, true)
	cast.now[&"night" if _night else &"day"] = true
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
	# By moment that has been true: whether it has ever ended since.
	for moment: StringName in cast.now:
		if cast.now[moment] and not was.has(moment):
			was[moment] = false
	for moment: StringName in was:
		if not cast.now.get(moment, false):
			cast.now[StringName("after_%s" % moment)] = true
			was[moment] = true
	for moment: StringName in was:
		cast.now[StringName("was_%s" % moment)] = true
		if was[moment]:
			cast.now[StringName("was_after_%s" % moment)] = true
			if cast.now.get(moment, false):
				cast.now[StringName("again_%s" % moment)] = true
	return cast


func _won() -> bool:
	return _rules.main_done or _rules.won


## A moment that has just become true is dated and queues its reactions; one that has ended may have a `run` again.
func _edges(source: int, cast: TalkCast) -> void:
	var before: Dictionary = _prev.get(source, {})
	_prev[source] = cast.now.duplicate()
	if not _began.has(source):
		_began[source] = {}
	for moment: StringName in cast.now:
		if cast.now[moment] and not before.get(moment, false):
			_began[source][moment] = _clock
	var ran: Dictionary = _ran.get(source, {})
	for moment: StringName in ran.keys():
		if not cast.now.get(moment, false):
			ran.erase(moment)
	for entry: Entry in _react_rows.get(_wish_of(source), []):
		if not cast.now.get(entry.when, false) or before.get(entry.when, false):
			continue
		var group := entry.group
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
				_stale = true


## Sorts `rows` by source, each row's keys made here. The mission's rows name no wish; a wish's are its own and, when it
## has one, those for any wish.
func _index() -> void:
	_entries.clear()
	_ready_rows.clear()
	_react_rows.clear()
	_quiet_rows.clear()
	var wishes := {"": true}
	for row: Dictionary in rows:
		var of := String(row.get("wish", ""))
		if of != "any":
			wishes[of] = true
	for wish: String in wishes:
		var mine: Array = []
		for row: Dictionary in rows:
			var of := String(row.get("wish", ""))
			if of != wish and (of != "any" or wish == ""):
				continue
			var entry := Entry.new()
			entry.row = row
			entry.kind = row.kind
			entry.when = row.when
			entry.key = "%s|%d" % [wish, row.hash()]
			# The rows of one kind with the same moment, wish and set: of the `react` ones one is said a night, of the `stage` ones see _spent().
			entry.group = "%s|%s|%s|%s" % [wish, row.kind, row.when, row.get("set", "")]
			mine.append(entry)
		_entries[wish] = mine
		_ready_rows[wish] = mine.filter(func(e: Entry) -> bool: return e.kind != &"quiet" and e.kind != &"last")
		_react_rows[wish] = mine.filter(func(e: Entry) -> bool: return e.kind == &"react")
		_quiet_rows[wish] = mine.filter(func(e: Entry) -> bool: return e.kind == &"quiet")


## After the win a row of the mission is said only if it asks for it.
func _allowed(row: Dictionary, source: int, won: bool) -> bool:
	return source > 0 or not won or row.get("won", false) or row.when == &"won" or &"won" in row.get("needs", [])


## The scenes a source has ready: its `run`, and one from each set of its reactions and stage rows (of `stage` rows, also
## of a set that has spoken, while it has a row unsaid: _spent() says when that may be said). Of a set only the
## chosen row is cast, and another only when that one cannot be.
func _gather(source: int, cast: TalkCast) -> void:
	var before := {}
	for s: Scene in _ready_scenes.get(source, []):
		before[s.row_key] = s
	var found: Array = []
	_ready_scenes[source] = found
	var wish := _wish_of(source)
	var won: bool = cast.now.has(&"won")
	var sets := {}
	for entry: Entry in _ready_rows.get(wish, []):
		var kind := entry.kind
		if not cast.now.get(entry.when, false):
			continue
		var row := entry.row
		if not SceneText.fits(row, cast.now) \
				or not _allowed(row, source, won) or _hushed(row, source):
			continue
		var in_set: bool = row.get("set", &"") != &""
		if kind == &"react" and not _pending.get(source, {}).has(entry.group):
			continue
		if (kind == &"run" and (_said.has(entry.key) or _has_run(source, entry.when) or (in_set and _said.has(entry.group)))) \
				or (kind == &"react" and _said.has(entry.group)) or (kind == &"stage" and _said.has(entry.key)):
			continue
		if kind == &"run":
			var run := _cast(source, row, wish)
			if run != null:
				run.key = entry.key
				run.set_key = entry.group if in_set else ""
				found.append(run)
			continue
		if not sets.has(entry.group):
			sets[entry.group] = []
		sets[entry.group].append(entry)
	for group: String in sets:
		var fit: Array = sets[group]
		var s: Scene = null
		for i in fit.size():
			if (fit[i] as Entry).key == _choice.get(group, ""):
				s = _cast_again(source, fit[i], wish, before)
				fit.remove_at(i)
				break
		while s == null and not fit.is_empty():
			var entry: Entry = fit.pop_at(_rng.randi_range(0, fit.size() - 1))
			s = _cast_again(source, entry, wish, before)
			if s != null:
				_choice[group] = entry.key
		if s != null:
			s.key = group
			found.append(s)


## -- casting --


## `entry`'s scene: the one the last look found, while it can still be said by the same people, else cast anew.
func _cast_again(source: int, entry: Entry, wish: String, before: Dictionary) -> Scene:
	var s: Scene = before.get(entry.key)
	if s != null and _stands(s):
		return s
	s = _cast(source, entry.row, wish)
	if s != null:
		s.row_key = entry.key
	return s


## Whether a scene found before is as good as a new one: everyone still has the role and can speak, they stand together,
## and no other holder of the first role is seen while its first speaker is not.
func _stands(s: Scene) -> bool:
	if not _holds(s):
		return false
	var cast: TalkCast = _casts[s.source]
	var at: Array = []
	var by: Variant = null  # where the first of those cast stands: the others sought are sought by him
	for i in s.people.size():
		if s.places[i] != Vector2.INF or cast.people.has(s.roles[i]):
			by = s.places[i] if s.places[i] != Vector2.INF else (s.people[i] as Person).ground_pos
			break
	for i in s.people.size():
		var role: StringName = s.roles[i]
		var p: Variant = s.people[i]
		var place: Vector2 = s.places[i]
		if place != Vector2.INF:
			if cast.voices.get(role) != place:
				return false
		else:
			if cast.people.has(role):
				if not (cast.people[role] as Array).has(p):
					return false
			else:
				var spot: Variant = _sought_at(cast, role, by)
				if p.mind != Person.Mind.CALM or p.has_goal() or not p.statuses.is_empty() \
						or (spot != null and p.ground_pos.distance_to(spot) > BYSTANDER_REACH):
					return false
				if by == null:
					by = p.ground_pos  # of bystanders alone, the first: the next one stands by him
			place = p.ground_pos
		for other: Vector2 in at:
			if other.distance_to(place) > _reach(s.row, APART):
				return false
		at.append(place)
	if _seen(s):
		return true
	for one: Variant in cast.people.get(s.roles[0], []):
		if is_instance_valid(one) and one != s.people[0] and _on_screen(one.position) and _able(one):
			return false  # one the player sees could say it
	return true


## `row` with its speakers found, or null when one cannot be; a `run` row needs only the speaker of its keep[0], and a
## line whose speaker is not found waits to be given up. `first` (a person) or `from` (a role with a voice) sets who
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
	var run: bool = row.kind == &"run"
	var prayer: StringName = row.say[row.keep[0]][0] if run else &""
	if run and keys.has(prayer):
		keys.erase(prayer)
		keys.push_front(prayer)  # the others are found round that one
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
			var spot: Variant = _sought_at(cast, base, null if at.is_empty() else at[0])
			if spot != null:
				who = _witness(spot, used) if row.kind == &"last" else _bystander(spot, used)
		else:
			who = _pick(cast.people.get(base, []), used, at)
			if who == null and cast.voices.has(base):
				voice = cast.voices[base]
		var found := who != null or voice != Vector2.INF
		var place := Vector2.ZERO
		if found:
			place = voice if who == null else (who as Person).ground_pos
			for other: Vector2 in at:
				found = found and other.distance_to(place) <= _reach(row, APART)
		if found:
			at.append(place)
			if who != null:
				used[who.get_instance_id()] = true
		elif run and role != prayer:
			who = null
			voice = Vector2.INF
		else:
			return null
		people.append(who)
		places.append(voice)
		roles.append(base)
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
	s.loose = sought if row.kind == &"last" else []
	s.prayer = keys.find(prayer) if run else 0
	s.topic = row.when
	s.urgency = SceneText.urgency(row)
	s.mark = SceneText.mark(row, 0)
	s.mood = SceneText.mood(row, 0)
	s.voice = places[0]
	return s


## Where one sought for `base` is looked for: the cast's place for the role, else `by`, where the scene's first one stands (null while
## it has nobody). A bystander who answers is sought by him whatever the cast's place, which is for a scene of bystanders alone.
## Null for nowhere.
static func _sought_at(cast: TalkCast, base: StringName, by: Variant) -> Variant:
	if base == &"bystander" and by != null:
		return by
	return cast.near.get(base, by)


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


## Whether the one of instance id `id` stands alone in a role in one of the casts last read: the mission's or a wish's own
## person, not one of its crowd.
func is_named(id: int) -> bool:
	if _named == null:
		_named = {}
		for cast: TalkCast in _casts.values():
			for there: Array in cast.people.values():
				if there.size() == 1 and is_instance_valid(there[0]):
					_named[there[0].get_instance_id()] = true
	return _named.has(id) and is_instance_id_valid(id)  # one freed since the reading is nobody


## The nearest free grown citizen within BYSTANDER_REACH of `spot` who is nobody in any cast and is not mourning. The casts'
## ids and who is out of doors are gathered once a look; only one nearer than the best so far is looked at closely.
func _bystander(spot: Vector2, used: Dictionary) -> Variant:
	if _cast_ids == null:
		_gather_town()
	var best: Variant = null
	var best_d := BYSTANDER_REACH * BYSTANDER_REACH
	for k in _outside.size():
		var d := _outside_at[k].distance_squared_to(spot)
		if d > best_d:
			continue
		var one: Variant = _outside[k]
		if not is_instance_valid(one):
			continue
		var p: Person = one
		if not _able(p) or p.soldier or p.is_child() or p.mind != Person.Mind.CALM or p.has_goal() or not p.statuses.is_empty() \
				or used.has(p.get_instance_id()) or _cast_ids.has(p.get_instance_id()) or _crowd.held_by_mission(p) \
				or (is_instance_valid(_town) and (_town.has_tag(p) or _town.lent_to(p.get_instance_id()) == &"grief")):
			continue
		best = p
		best_d = d
	return best


## M-R29: for a `last` row, a living adult within WITNESS_REACH of `spot` who can open his mouth -- a soldier, a
## frightened or a running one too, as after a fall nobody near is calm. One the player sees first, then the nearest.
func _witness(spot: Vector2, used: Dictionary) -> Variant:
	var best: Variant = null
	var best_d := INF
	var best_seen := false
	for list: Array in [_crowd.citizens, _crowd.soldiers]:
		for one: Variant in list:
			if not is_instance_valid(one) or used.has(one.get_instance_id()):
				continue
			var p: Person = one
			var d := p.ground_pos.distance_to(spot)
			if d > WITNESS_REACH or p.is_child() or not _awake(p):
				continue
			var seen := _on_screen(p.position)
			if best == null or (seen and not best_seen) or (seen == best_seen and d < best_d):
				best = p
				best_d = d
				best_seen = seen
	return best


func _gather_town() -> void:
	_cast_ids = {}
	for cast: TalkCast in _casts.values():
		for there: Array in cast.people.values():
			for one: Variant in there:
				if is_instance_valid(one):
					_cast_ids[one.get_instance_id()] = true
	_outside.clear()
	_outside_at.clear()
	for one: Variant in _crowd.citizens:
		if is_instance_valid(one) and not one.inside:
			_outside.append(one)
			_outside_at.append(one.ground_pos)


## Whether a valid `p` can speak. Read only.
func _able(p: Person) -> bool:
	return _awake(p) and p.mind != Person.Mind.PANIC and p.mind != Person.Mind.FLEE and not p.burning()


## Alive, out of doors, on his feet, awake and in nobody's grip. Read only.
func _awake(p: Person) -> bool:
	return p.is_alive() and p.state == DummyEnemy.State.WANDER and not p.inside and not p.parked and not p.is_down() \
		and not p.is_frozen() and p.mind != Person.Mind.ASLEEP and not p.held_by_god()


## Whether `s` can still be said: everyone of it can speak, or, of a `run` scene, the speaker of its keep[0].
func _holds(s: Scene) -> bool:
	if s.row.kind == &"run":
		return _can(s, s.prayer)
	for i in s.people.size():
		if not _can(s, i):
			return false
	return true


## Whether the one in slot `i` of `s` can speak: a voice still heard, or a person able to.
func _can(s: Scene, i: int) -> bool:
	if s.places[i] != Vector2.INF:
		return _casts.has(s.source) and (_casts[s.source] as TalkCast).voices.has(s.roles[i])
	var p: Variant = s.people[i]
	return is_instance_valid(p) and (_awake(p) if s.loose.has(s.keys[i]) else _able(p))


## Near enough to answer (M-R38): the one in slot `i` of `s` stands within STRAY of the others who have a body, or only
## of the one in slot `of`. A voice with no body keeps its own rules, and so does a `last` witness, who nobody answers.
func _near(s: Scene, i: int, of := -1) -> bool:
	var p: Variant = s.people[i]
	if not is_instance_valid(p):
		return true
	for k in s.people.size():
		var other: Variant = s.people[k]
		if (of < 0 or k == of) and is_instance_valid(other) and (other as Person).ground_pos.distance_to((p as Person).ground_pos) > _reach(s.row, STRAY):
			return false
	return true


## How far apart the speakers of `row` may stand: `far`, or WIDE for a row marked "wide".
static func _reach(row: Dictionary, far: float) -> float:
	return WIDE if row.get("wide", false) else far


## Whether slot `i` of the `run` scene being said has a speaker: its own, or another of the role found now.
func _speaker_for(s: Scene, i: int) -> bool:
	if _can(s, i) and _near(s, i, s.prayer):
		return true
	if i == s.prayer or not _casts.has(s.source):
		return false
	var cast: TalkCast = _casts[s.source]
	var base: StringName = s.roles[i]
	var spot: Vector2 = s.places[s.prayer]
	if spot == Vector2.INF:
		spot = (s.people[s.prayer] as Person).ground_pos
	var used := {}
	for k in s.ids.size():
		if k != i:
			used[s.ids[k]] = true
	var who: Variant = _pick(cast.people.get(base, []), used, [spot])
	if who == null and not cast.people.has(base) and (base == &"bystander" or cast.near.has(base)):
		who = _bystander(_sought_at(cast, base, spot), used)
	var voice := Vector2.INF
	if who == null:
		voice = cast.voices.get(base, Vector2.INF)
	if (who == null and voice == Vector2.INF) or spot.distance_to(voice if who == null else (who as Person).ground_pos) > _reach(s.row, APART):
		return false
	if is_instance_valid(_town):
		_town.take_back(s.ids[i], &"mission")
	var old: Variant = s.people[i]
	if is_instance_valid(old):
		_pose(old, -1)
	s.taken_over[i] = s.lines.size()
	s.people[i] = who
	s.places[i] = voice
	s.ids[i] = 0 if who == null else who.get_instance_id()
	if who != null:
		_quiet_no_more({_whom(s, i): true})
		if is_instance_valid(_town):
			_town.lend(who, &"mission")
	return true


func _on_screen(at: Vector2) -> bool:
	return not screen.has_area() or screen.has_point(at)


## The line a scene would begin with: of a `run` scene, the first one that has a speaker.
func _lead(s: Scene) -> int:
	if s.row.kind == &"run":
		for i in s.row.say.size():
			if i != s.row.keep[0] and _can(s, s.keys.find(s.row.say[i][0])):
				return i
		return s.row.keep[0]
	return 0


## Whether the player sees the first speaker of a scene that holds.
func _seen(s: Scene) -> bool:
	var slot := s.keys.find(s.row.say[_lead(s)][0])
	if s.places[slot] != Vector2.INF:
		return _on_screen(Iso.ground_to_screen(s.places[slot]))
	return _on_screen((s.people[slot] as Person).position)


## -- the scene out loud --


## Whether `s` may not be said: it has been, or its set has. A `stage` row is said once; its set speaks again after a long silence.
func _spent(s: Scene) -> bool:
	if s.row.kind == &"stage":
		return _said.has(s.row_key) or (_said.has(s.key) and (loud != null or _clock < _silent_since + SET_AGAIN))
	return _said.has(s.key) or (s.set_key != "" and _said.has(s.set_key)) \
		or (s.row.kind == &"run" and _has_run(s.source, s.row.when))


## One `run` row for one run: whether the moment `when` has had its own and has not ended since.
func _has_run(source: int, when: StringName) -> bool:
	return (_ran.get(source, {}) as Dictionary).has(when)


func _began_at(s: Scene) -> float:
	return float((_began.get(s.source, {}) as Dictionary).get(s.row.when, 0.0))


## A reaction that has waited too long, or has been said.
func _dropped(s: Scene) -> bool:
	return s.row.kind == &"react" and not _pending.get(s.source, {}).has(s.key)


## The most urgent scene that may begin now, or null. The answer is kept: the ready scenes are searched again only after
## a look, a line's end or a change of what the player sees, when a wait is over, or when the one found can no more be
## said.
func _best() -> Scene:
	if _stale or _clock >= _due or (_next != null and not (_holds(_next) and _seen(_next))):
		_stale = false
		_next = _search()
	return _next


## The most urgent of the ready scenes that may begin now, a set not yet heard before one that speaks again; of one
## source's equals, the one whose moment began last, and of those one drawn by lot (the talk's own generator).
func _search() -> Scene:
	bests += 1
	_due = FIRST_WORDS if _clock < FIRST_WORDS else (_quiet_until if _clock < _quiet_until else INF)
	if _clock < _silent_since + SET_AGAIN:
		_due = minf(_due, _silent_since + SET_AGAIN)
	if folded or not readable or _clock < FIRST_WORDS:
		return null
	var best: Array[Scene] = []
	var best_rank := []
	for source: int in _ready_scenes:
		for s: Scene in _ready_scenes[source]:
			if _spent(s) or _dropped(s) or _hushed(s.row, source) or not _holds(s) or not _seen(s):
				continue
			if s.row.kind == &"stage" and _clock < _quiet_until:
				continue
			# The greater goes first: unsaid before said, then the urgency, the mission before a wish, the newer moment.
			var rank := [0 if s.row.kind == &"stage" and _said.has(s.key) else 1, s.urgency, -source, _began_at(s)]
			if best.is_empty() or rank > best_rank:
				best = [s]
				best_rank = rank
			elif rank == best_rank:
				best.append(s)
	if best.is_empty():
		return null
	return best[0] if best.size() == 1 else best[_rng.randi_range(0, best.size() - 1)]


func _start(s: Scene) -> void:
	var whom := {}
	for i in s.people.size():
		whom[_whom(s, i)] = true
	_quiet_no_more(whom)
	_said[s.key] = true
	if s.row.kind == &"stage":
		_said[s.row_key] = true
	if s.set_key != "":
		_said[s.set_key] = true
	if _pending.has(s.source):
		_pending[s.source].erase(s.key)
	for one: Variant in s.people:
		if is_instance_valid(one) and is_instance_valid(_town):
			_town.lend(one, &"mission")
	loud = s
	_stale = true
	played += 1
	if s.row.kind == &"run":
		if not _ran.has(s.source):
			_ran[s.source] = {}
		_ran[s.source][s.row.when] = true
		_say_run(s)
	else:
		_say(s, 0)


## Ends the quiet scenes of any of `whom`.
func _quiet_no_more(whom: Dictionary) -> void:
	for q: Scene in quiet.duplicate():
		for i in q.people.size():
			if whom.has(_whom(q, i)):
				_drop_quiet(q, false)
				break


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
	spoken += 1
	var p: Variant = s.people[at]
	if is_instance_valid(p):
		_pose(p, SceneText.pose(s.row, i))
	_face(s)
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
	var rest: Array = []
	for i: int in order.slice(order.find(s.says.back()) + 1 if not s.says.is_empty() else 0):
		if _speaker_for(s, s.keys.find(s.row.say[i][0])):
			rest.append(i)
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
	if next != null and next.row.kind == &"run" and loud.row.kind != &"run":
		_end_loud()
		_start(next)
		return
	var run: bool = loud.row.kind == &"run"
	if not folded and readable:
		loud.age += delta
		loud.waited += delta
		if run and not _can(loud, loud.by[loud.line]):
			loud.hold = loud.waited  # the one speaking can no more: on to the next line
		# The clock has run ahead: the line is cut short so that the last one still fits.
		if run and loud.says.back() != loud.row.keep[0] and loud.waited >= 1.0 \
				and loud.hold - loud.waited + TownTalk.seconds(loud.row.say[loud.row.keep[0]][1]) + END_MARGIN > _left(loud) + 0.25:
			loud.hold = loud.waited
	var over := loud.waited >= loud.hold
	if not over:
		return
	# A `run` scene's last line stands until its moment ends (as the last look read it).
	if run and loud.says.back() == loud.row.keep[0] and (_casts[loud.source] as TalkCast).now.get(loud.row.when, false):
		return
	if next != null and next.urgency > loud.urgency:
		_end_loud()
		_start(next)
		return
	var cast := _read(loud.source)
	if cast == null or not SceneText.fits(loud.row, cast.now) or not _allowed(loud.row, loud.source, cast.now.has(&"won")) \
			or _hushed(loud.row, loud.source) or not _holds(loud):
		_end_loud()
		return
	if folded or not readable:
		return
	if run:
		if not _say_run(loud):
			_end_loud()
	elif loud.says.size() < loud.row.say.size() and _near(loud, loud.keys.find(loud.row.say[loud.says.size()][0])):
		_say(loud, loud.says.size())
	else:
		_end_loud()


func _end_loud() -> void:
	if loud == null:
		return
	var s := loud
	loud = null
	_quiet_until = _clock + GAP
	_silent_since = _clock
	_stale = true
	spoken += 1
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
			_town.take_back(s.ids[i], &"mission")


## The move drawn while `p` speaks (a place in PeopleArt.ANIMS; below 0 ends it).
func _pose(p: Person, anim: int) -> void:
	if anim < 0:
		p.act_off()
	else:
		p.act_on(anim)


## The speakers of a scene turn to each other: each to the middle of the others, voices among them.
func _face(s: Scene) -> void:
	var places: Array = []  # each one as drawn, in world pixels
	for i in s.people.size():
		var p: Variant = s.people[i]
		if is_instance_valid(p):
			places.append(p.position + p.draw_shift)
		elif s.places[i] != Vector2.INF:
			places.append(Iso.ground_to_screen(s.places[i]))
		else:
			places.append(null)
	for i in s.people.size():
		var p: Variant = s.people[i]
		if not is_instance_valid(p):
			continue
		var sum := Vector2.ZERO
		var count := 0
		for k in places.size():
			if k != i and places[k] != null:
				sum += places[k]
				count += 1
		if count > 0:
			p.talk_face(sum / count)


## -- quiet scenes --


## Each main person of a source that is not speaking gets a quiet scene, if a row has words for its role.
func _keep_quiet(source: int, cast: TalkCast) -> void:
	for q: Scene in quiet.duplicate():
		if q.source == source and (not _holds(q) or _hushed(q.row, source) or not SceneText.fits(q.row, cast.now) \
				or not _allowed(q.row, source, cast.now.has(&"won")) or (q.lines.is_empty() and not _voices_stand(q, cast))):
			_drop_quiet(q, false)
	var wish := _wish_of(source)
	var said_by := {}  # role -> its quiet rows that fit and are unsaid
	for entry: Entry in _quiet_rows.get(wish, []):
		if not cast.now.get(entry.when, false):
			continue
		var row := entry.row
		if SceneText.fits(row, cast.now) and _allowed(row, source, cast.now.has(&"won")) \
				and not _said.has(entry.key) and not _hushed(row, source):
			var role := SceneText.base(row.say[0][0])
			if not said_by.has(role):
				said_by[role] = []
			said_by[role].append(entry)
	if said_by.is_empty():
		return
	var busy := {}
	var marks := {}  # role -> the quiet scenes of this source's it leads
	for s: Scene in quiet + ([loud] if loud != null else []):
		for i in s.people.size():
			busy[_whom(s, i)] = true
		if s != loud and s.source == source:
			marks[s.roles[0]] = int(marks.get(s.roles[0], 0)) + 1
	for role: StringName in said_by:
		var there: Array = cast.people.get(role, []).duplicate()
		if there.is_empty() and cast.voices.has(role):
			there = [null]
		for one: Variant in there:
			if int(marks.get(role, 0)) >= CROWD_QUIET:
				break
			if one != null and (not is_instance_valid(one) or not _able(one)):
				continue
			var whom: Variant = "%d %s" % [source, role] if one == null else one.get_instance_id()
			if busy.has(whom) or float(_rest.get(whom, 0.0)) > _clock:
				continue
			var open_rows: Array = said_by[role].filter(func(entry: Entry) -> bool: return _others_free(entry.row, role, cast, busy))
			if open_rows.is_empty():
				continue
			var fit: Array = open_rows.filter(func(entry: Entry) -> bool: return not quiet.any(
					func(q: Scene) -> bool: return q.key == entry.key))
			if fit.is_empty():
				fit = open_rows
			var entry: Entry = fit[_rng.randi_range(0, fit.size() - 1)]
			var s := _cast(source, entry.row, wish, one, busy)
			if s == null or _whom(s, 0) != whom:
				continue
			s.key = entry.key
			s.hold = INF
			for i in s.people.size():
				busy[_whom(s, i)] = true
				if s.places[i] == Vector2.INF and is_instance_valid(_town):
					_town.lend(s.people[i], &"mission")
			quiet.append(s)
			marks[role] = int(marks.get(role, 0)) + 1


## Whether every other role `row` needs still has someone without a scene: a cheap look before casting it.
func _others_free(row: Dictionary, role: StringName, cast: TalkCast, busy: Dictionary) -> bool:
	for line: Array in row.say:
		var other := SceneText.base(line[0])
		if other == role or not cast.people.has(other):
			continue
		var free := false
		for one: Variant in cast.people[other]:
			free = free or (is_instance_valid(one) and not busy.has(one.get_instance_id()))
		if not free:
			return false
	return true


## Whether every voice of `s` still speaks from the place it was cast at: the eye may move it, and a director may drop the place.
func _voices_stand(s: Scene, cast: TalkCast) -> bool:
	return range(s.places.size()).all(func(i: int) -> bool: return s.places[i] == Vector2.INF or cast.voices.get(s.roles[i]) == s.places[i])


## The opened ones' words run; who can still speak is asked of an opened one every step, of a mark within QUIET_CHECK.
func _step_quiet(delta: float) -> void:
	_steps += 1
	var every := maxi(int(QUIET_CHECK / maxf(delta, 0.001)), 1)
	for i in range(quiet.size() - 1, -1, -1):
		var s: Scene = quiet[i]
		if s.lines.is_empty() and (i + _steps) % every != 0:
			continue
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
		if cast == null or s.says.size() >= s.row.say.size() or not SceneText.fits(s.row, cast.now) or not _voices_stand(s, cast) \
				or not _near(s, s.keys.find(s.row.say[s.says.size()][0])):
			_drop_quiet(s, true)
		else:
			_say(s, s.says.size())


func _drop_quiet(s: Scene, rest: bool) -> void:
	quiet.erase(s)
	_let_go(s, rest)


## -- dangers --


## M-R31: `row` waits, as `source` is in danger now.
func _hushed(row: Dictionary, source: int) -> bool:
	return float(_danger.get(source, 0.0)) > _clock and SceneText.waits_in_danger(row)


func _on_danger_landed(_key: String, points: Array[Vector2], radius: float) -> void:
	_stale = true
	for source: int in _casts:
		for place: Vector2 in (_casts[source] as TalkCast).places:
			for point: Vector2 in points:
				if point.distance_to(place) <= radius + DANGER_REACH:
					_danger[source] = _clock + DANGER_SECONDS


func _leave_crowd() -> void:
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger_landed):
		_crowd.danger_landed.disconnect(_on_danger_landed)

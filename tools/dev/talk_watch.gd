extends RefCounted
## Watches the written talk of a scripted night for the dev tools (behaviour_check --talk-log, mission_talk_shots): the camera on whoever
## speaks, and the night as lines of text -- the moments that began or ended, what was said, the long silences and, at the end, the rows
## never said and the moments never true. It reads the talk and moves only the camera.

## A stretch with no words out loud, in the night's seconds, that the log tells of.
const SILENCE := 40.0

## The source whose scenes the camera may follow; below 0: any.
var only := -1

var _m: Mission
## Entries of the talk's log already told.
var _logged := 0
## When the words last heard out loud ended.
var _heard := 0.0
var _clock := 0.0
## By source: when its cast was last looked at, and the moments true then.
var _read := {}
var _true := {}
## The moments the director's own rows ask for -> whether each has been true.
var _moments := {}
## Row key -> MissionTalk.Entry whose `when` was true at some look; the keys of the rows said; the sets one row of which was said.
var _could := {}
var _said := {}
var _said_sets := {}


func _init(mission: Mission) -> void:
	_m = mission
	if is_instance_valid(_m._mission_talk):
		_m._mission_talk.keep_log = true


static func stamp(clock: float) -> String:
	return "%d:%02d" % [int(clock) / 60, int(clock) % 60]


## The camera on whoever speaks, else on the first speaker of the most urgent ready scene; else it is left where it is.
func look() -> void:
	var talk := _m._mission_talk
	if not is_instance_valid(talk):
		return
	var s: MissionTalk.Scene = talk.loud
	var i := 0
	if s != null and (only < 0 or s.source == only):
		i = s.by.back() if not s.by.is_empty() else 0
	else:
		s = null
		for source: int in talk._ready_scenes:
			if only >= 0 and source != only:
				continue
			for ready: MissionTalk.Scene in talk._ready_scenes[source]:
				if not talk._spent(ready) and not talk._dropped(ready) and talk._holds(ready) and (s == null or ready.urgency > s.urgency):
					s = ready
	if s == null:
		return
	if s.places[i] != Vector2.INF:
		_m._bf.camera.position = Iso.ground_to_screen(s.places[i])
	elif is_instance_valid(s.people[i]):
		_m._bf.camera.position = (s.people[i] as Person).position
	else:
		return
	_m._bf.camera.reset_smoothing()


## One entry of the talk's log, as said at `clock`.
func scene_line(clock: float, entry: Array) -> String:
	return "SCENE %s %s %s: %s" % [stamp(clock), entry[1], entry[2], entry[3]]


## The mission's true moments and the night's wishes, this moment.
func truth() -> String:
	var talk := _m._mission_talk
	var true_now := PackedStringArray()
	var cast := talk._casts.get(0) as TalkCast
	if cast != null:
		true_now = PackedStringArray(_moments_of(cast))
	var wishes := PackedStringArray()
	if _m.descent() != null:
		for w: Wish in _m.descent().wishes:
			wishes.append("%s=%s" % [w.def.id, Objective.Status.keys()[w.status]])
	return "[%s] %s" % [" ".join(true_now), " ".join(wishes)]


## Once a frame, `clock` the night's: the lines new since the last call.
func step(clock: float) -> PackedStringArray:
	var out := PackedStringArray()
	var talk := _m._mission_talk
	if not is_instance_valid(talk):
		return out
	talk.keep_log = true
	_clock = clock
	for source: int in talk._casts:
		if talk._read_at.has(source) and talk._read_at[source] != _read.get(source):
			_read[source] = talk._read_at[source]
			_observe(source, clock, out)
	var running: bool = not _m._ending and not talk._finished
	if talk.log.size() < _logged:
		_logged = 0  # a new night
	if running and (talk.loud != null or talk.log.size() > _logged):
		_silence(clock, out)
		_heard = clock
	while _logged < talk.log.size():
		out.append(scene_line(clock, talk.log[_logged]) + _apart(talk.loud))
		_logged += 1
	if not running and _heard < INF:
		_silence(clock, out)
		_heard = INF  # the night is over
	if talk.loud != null:
		_note_said(talk.loud)
	for s: MissionTalk.Scene in talk.quiet:
		if not s.lines.is_empty():
			_note_said(s)
	return out


## How far the one who answers stands from the one answered, in units: " apart=1.4"; "" for a first line or one's own next.
static func _apart(s: MissionTalk.Scene) -> String:
	if s == null or not s._answers():
		return ""
	var spots: Array[Vector2] = []
	for slot: int in [s.by[s.line - 1], s.by[s.line]]:
		if s.places[slot] != Vector2.INF:
			spots.append(s.places[slot])
		elif is_instance_valid(s.people[slot]):
			spots.append((s.people[slot] as Person).ground_pos)
	return " apart=%.1f" % spots[0].distance_to(spots[1]) if spots.size() == 2 else ""


## The end's summary.
func report() -> PackedStringArray:
	var out := PackedStringArray()
	var talk := _m._mission_talk
	if is_instance_valid(talk):
		for source: int in talk._casts:
			_observe(source, _clock, out)  # the last reading may have come in the same moment as the one before
	if _heard < INF:
		_silence(_clock, out)
		_heard = INF
	var quiet := 0
	for key: String in _could:
		var entry: MissionTalk.Entry = _could[key]
		if entry.kind == &"quiet":
			quiet += 1  # nobody opens a mark in a scripted night
			continue
		var set_said: bool = _said_sets.has(entry.group) and entry.kind in [&"stage", &"react", &"run"]  # of these, one of a set is said
		if not _said.has(key) and not set_said:
			var wish := key.get_slice("|", 0)
			out.append("UNSAID %s%s %s: %s" % ["" if wish == "" else "wish %s " % wish, entry.kind, entry.when,
				" / ".join((entry.row.say as Array).map(func(l: Array) -> String: return l[1]))])
	if quiet > 0:
		out.append("QUIET %d rows had their moment" % quiet)
	var never := PackedStringArray()
	for moment: StringName in _moments:
		if not _moments[moment]:
			never.append(moment)
	if not never.is_empty():
		out.append("NEVER %s" % ", ".join(never))
	return out


func _silence(clock: float, out: PackedStringArray) -> void:
	if clock - _heard >= SILENCE:
		out.append("SILENCE %s to %s" % [stamp(_heard), stamp(clock)])


## The moments true in `cast`, was_, after_ and again_ left out.
static func _moments_of(cast: TalkCast) -> Array:
	return cast.now.keys().filter(func(m: StringName) -> bool: return cast.now[m] and SceneText.moment_of(m) == m)


## A source's cast as just read: the moments that began or ended, and the rows whose moment is true.
func _observe(source: int, clock: float, out: PackedStringArray) -> void:
	var talk := _m._mission_talk
	var cast: TalkCast = talk._casts[source]
	var wish := talk._wish_of(source)
	var now := _moments_of(cast)
	var before: Array = _true.get(source, [])
	_true[source] = now
	var changed := PackedStringArray()
	for moment: StringName in now:
		if not moment in before:
			changed.append("+%s" % moment)
	for moment: StringName in before:
		if not moment in now:
			changed.append("-%s" % moment)
	if not changed.is_empty():
		out.append("MOMENT %s %s%s" % [stamp(clock), "" if source == 0 else "wish %s " % wish, " ".join(changed)])
	if source == 0:
		_note_moments(now)
	for entry: MissionTalk.Entry in talk._entries.get(wish, []):
		if cast.now.get(entry.when, false):
			_could[entry.key] = entry


func _note_moments(now: Array) -> void:
	if is_instance_valid(_m._director):
		for row: Dictionary in _m._director.talk_rows():
			for asked: StringName in [row.when] + row.get("needs", []):
				var moment := SceneText.moment_of(asked)
				if not _moments.has(moment) and not moment in SceneText.OWN_MOMENTS and not String(moment).begins_with("end_"):
					_moments[moment] = false
	for moment: StringName in now:
		if _moments.has(moment):
			_moments[moment] = true


func _note_said(s: MissionTalk.Scene) -> void:
	var wish := _m._mission_talk._wish_of(s.source)
	_said["%s|%d" % [wish, s.row.hash()]] = true
	_said_sets["%s|%s|%s|%s" % [wish, s.row.kind, s.row.when, s.row.get("set", "")]] = true

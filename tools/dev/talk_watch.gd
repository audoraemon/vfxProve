extends RefCounted
## Watches the written talk of a scripted night for the dev tools (behaviour_check --talk-log, mission_talk_shots): the camera on whoever
## speaks, and the night as lines of text -- the moments that began or ended, what was said, the long silences and, at the end, the rows
## never said and the moments never true. It reads the talk and moves only the camera.
## Grief is heard too: `CRY`, `WEEP`, `COMFORT`, `LATER` (Town Talk about the dead) and `LAID` lines, and at the end `GRIEF` and one
## `UNWEPT` line for each death a grown-up mourned and nobody wept for. It only reads grief; like the talk layer it tells grief what is seen.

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
## Grief as last heard (another one begins another night), and what of it has been told: cries, the lines in each mourner's scene,
## the grief talks, what lies at each place.
var _grief: Grief
var _cries := 0
var _weeping := {}
var _later := {}
var _lying := {}
## Each death of the night -> {"at": the clock, "mourners": instance id -> what was seen of them while it could still be wept for}.
var _deaths := {}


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
	_aim(talk)
	var grief := _m._grief
	if is_instance_valid(grief) and is_instance_valid(_m._talk_layer) and is_instance_valid(_m._hud):
		grief.screen = _m._talk_layer._seen_world(_m._hud.world_xf(), _m._hud.view_size())  # a cry is chosen by it


func _aim(talk: MissionTalk) -> void:
	var s: MissionTalk.Scene = talk.loud
	var i := 0
	if s != null and (only < 0 or s.source == only):
		i = s.by.back() if not s.by.is_empty() else 0
	else:
		s = null
		var grief := _m._grief  # after the mission's, grief's words are what a player would look at
		if only < 0 and is_instance_valid(grief) and grief.loud != null and is_instance_valid(grief.loud.speaker()):
			_m._bf.camera.position = (grief.loud.speaker() as Person).position
			_m._bf.camera.reset_smoothing()
			return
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
	_hear_grief(clock, out)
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
	_report_grief(out)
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


## What is new of grief since the last call.
func _hear_grief(clock: float, out: PackedStringArray) -> void:
	var grief := _m._grief
	if not is_instance_valid(grief):
		return
	if grief != _grief:
		_grief = grief
		_cries = 0
		_weeping.clear()
		_later.clear()
		_lying.clear()
		_deaths.clear()
	var at := stamp(clock)
	if grief.cries > _cries:
		_cries = grief.cries
		var cry: Grief.Mourner = grief._cry
		if cry != null and not cry.scene.lines.is_empty():
			out.append("CRY %s %s%s \"%s\"" % [at, cry.tie, _unseen(cry.person), cry.scene.lines[0]])
	for m: Grief.Mourner in grief._mourners.values():
		var s := m.scene
		if not m.down or m == grief._cry or s.lines.is_empty():
			_weeping.erase(m.id)
			continue
		var told: int = _weeping.get(m.id, 0)
		for i in range(told, s.lines.size()):
			if s.roles[s.by[i]] == &"comforter":
				out.append("COMFORT %s%s \"%s\"" % [at, _unseen(s.people[s.by[i]]), s.lines[i]])
			else:
				out.append("WEEP %s %s%s %d s after \"%s\"" % [at, m.tie, _unseen(m.person), roundi(m.knelt.age), s.lines[i]])
		_weeping[m.id] = s.lines.size()
	for t: TownTalk.Talk in _m._talk.talks:
		if t.topic == &"grief" and not t.lines.is_empty() and not _later.has(t.get_instance_id()):
			_later[t.get_instance_id()] = true
			out.append("LATER %s topic grief \"%s\"" % [at, "\" \"".join(t.lines)])
	var places := _m._grief_places
	if is_instance_valid(places):
		for place: Dictionary in places.places:
			var things: Array = place.laid
			if things.size() > int(_lying.get(place.at, 0)):
				out.append("LAID %s %s, %d lie there" % [at, "candle" if things.back().art == GriefPlaces.CANDLE else "flower", things.size()])
			_lying[place.at] = things.size()
	if not _m._ending:
		_watch_mourners(grief, clock)


## " (hidden)" when the speaker stands behind a building.
func _unseen(who: Variant) -> String:
	return " (hidden)" if is_instance_valid(who) and Grief.hidden((who as Person).ground_pos, _m._crowd._env) else ""


## For every death still to be wept for: who mourns it, and what each was doing, for the UNWEPT lines.
func _watch_mourners(grief: Grief, clock: float) -> void:
	for loss: Grief.Loss in grief.losses:
		if not _deaths.has(loss):
			_deaths[loss] = {"at": clock, "mourners": {}}
	var fleeing: bool = _m._crowd.alarms.stage >= AlarmManager.Stage.EVACUATION
	for m: Grief.Mourner in grief._mourners.values():
		for loss: Grief.Loss in m.all:
			if m.child or loss.wept or loss.closed or not _deaths.has(loss):
				continue
			var seen: Dictionary = (_deaths[loss].mourners as Dictionary).get_or_add(m.id,
				{"tie": m.tie, "out": false, "free": false, "stay": 0.0, "notes": {}})
			var notes: Dictionary = seen.notes
			if fleeing:
				notes["the town was fleeing"] = true
			if not is_instance_valid(m.person) or not m.person.is_alive():
				notes["dead"] = true
				continue
			var p: Person = m.person
			if p.inside or p.parked:
				notes["indoors"] = true
				continue
			seen.out = true
			if m.done:
				notes["knelt for another death"] = true
			if _m._crowd.held_by_mission(p) or grief._town.has_tag(p) or grief._town.lent_to(m.id) == &"mission" \
					or (is_instance_valid(_m._mission_talk) and _m._mission_talk.is_named(m.id)) or p.mind == Person.Mind.DUTY:
				notes["mission"] = true
			elif grief._able(p) and Grief._at_rest(p):
				seen.free = true
				seen.stay = maxf(seen.stay, p.stay_left)


func _report_grief(out: PackedStringArray) -> void:
	if not is_instance_valid(_grief):
		return
	var places := _m._grief_places
	out.append("GRIEF deaths=%d cries=%d mourned=%d wept=%d unwept=%d laid=%d" % [_grief.losses.size(), _grief.cries, _grief.mourned,
		_grief.wept, _grief.unwept, places.laid if is_instance_valid(places) else 0])
	for loss: Grief.Loss in _grief.losses:
		if not loss.mourned or loss.wept or not _deaths.has(loss):
			continue
		var who := PackedStringArray()
		for seen: Dictionary in (_deaths[loss].mourners as Dictionary).values():
			var why := PackedStringArray(seen.notes.keys())
			if seen.stay < Grief.STAY_LEFT:
				why.append("never a stay of %d s" % int(Grief.STAY_LEFT))
			else:
				why.append("had the stay, held back (a cry due, %d weeping or another first)" % Grief.WEEP_MAX)
			who.append("%s: longest stay %s, %s" % [seen.tie, "%.1f s" % seen.stay if seen.free else "none free", ", ".join(why)])
		# One still open when the night ended is not in unwept= above.
		out.append("UNWEPT died %s %s, %s | %s" % [stamp(_deaths[loss].at), loss.name,
			"time ran out" if loss.closed else "the night ended %d s after" % roundi(loss.age), " | ".join(who)])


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

class_name TownTalk
extends Node
## Town Talk's brain: finds citizens standing together, gives each group a topic and a mark, plays its lines once it is
## opened, and lets people shout at a danger. It draws nothing (TalkLayer reads `talks` and `shouts`) beyond how a talking
## person is drawn (Person.talk_on()). Decoration only: it moves nobody, changes no mind, and draws every random number
## from its own generator.

## How near people stand to talk, and how far apart they may drift before the talk ends, in units.
const REACH := 1.3
const BREAK := 2.0
const GROUP_MAX := 3
## Talkers are drawn this many pixels to each side of where they stand, so two on one spot are both seen.
const SIDE := 3.5
## Seconds a talker takes to step aside, and to step back.
const EASE := 0.25
## The most of the talks on screen that may be of one topic, once there are SHARE_FROM; faith and daily life have no limit.
const SHARE := {&"now": 0.5, &"strange": 0.5, &"past": 1.0 / 3.0, &"coming": 0.25, &"tonight": 0.25}
const SHARE_FROM := 4
## Citizens looked at in one frame, and seconds from one search of the town to the next.
const SCAN_SLICE := 64
const SCAN_EVERY := 1.0
## Seconds from one collecting of the tagged people to the next: every director builds its tags anew when asked, 1 to 2 ms in
## the middle of a mission.
const TAGS_EVERY := 1.5
## Talks looked over in full in one frame, in turn (who is near whom, tags, a mission's hold, facing): a town full of
## talk would otherwise be the whole crowd every frame. New talks start one a frame.
const CHECK_SLICE := 8
## People found by a search who are looked round for company in one frame.
const GROUP_SLICE := 16
## Seconds a group rests after its talk (from, to).
const REST := Vector2(6, 14)
## The shortest and longest a line stays, in seconds.
const LINE := Vector2(2.5, 4)
## Seconds a talk that nobody opened lasts (from, to).
const UNOPENED := Vector2(8, 14)
const SHOUTS_MAX := 4
const SHOUT_SECONDS := 1.2
## A danger ends talks, and finds its shouters, this far beyond its radius.
const DANGER_REACH := 6.0
## The chance a topic that is true is passed over for the next one.
const STEP_DOWN := 0.35
## With fewer talks than this in view, one person alone may mutter.
const QUIET := 3
const SEED_OFFSET := 73
## How far outside the camera's rect a person still counts as in view, in pixels.
const VIEW_MARGIN := 64.0
## Seconds it is remembered who talked with whom: a mourner may be one who was just speaking with the dead.
const CHATS_KEPT := 30.0
## The game steps the talk every this many frames, with the time of all of them: nothing in a talk needs every frame.
const STEP_FRAMES := 3
## The mark a danger's or a deed's look is drawn with.
const LOOK_MARKS := {&"lightning": &"lightning", &"fire": &"fire", &"storm": &"wind", &"flood": &"water", &"quake": &"crack",
	&"miasma": &"sick", Suspicion.UNNATURAL: &"eye", Suspicion.NOISE: &"eye"}


## Another voice has borrowed the one of instance id `id` from `from`: it lets go of him at once.
signal taken_over(id: int, from: StringName)


## One conversation, or one shout.
class Talk:
	## Who is in it, the first speaker first. Untyped: any of them may be freed.
	var people: Array = []
	var ids: Array[int] = []
	var topic: StringName
	var mark: StringName
	## &"daily", &"worry", &"fear" or &"faith".
	var mood: StringName
	## Empty until opened.
	var lines := PackedStringArray()
	## Who says each line, as places in `people`.
	var by: Array = [0]
	var line := 0
	## Seconds since it began.
	var age := 0.0
	var shout := false
	## What was true when it began: its rows are picked by these.
	var facts := {}
	## Seconds the present line (or the whole unopened talk) has lasted, and is to last.
	var waited := 0.0
	var hold := 0.0

	## Who says the present line; null if that one has been freed.
	func speaker() -> Variant:
		return _sayer(line)

	## Who said the line before; null when there is none.
	func speaker_before() -> Variant:
		return _sayer(line - 1) if line > 0 else null

	func text() -> String:
		return lines[line] if line < lines.size() else ""

	## The line before the present one, or "".
	func before() -> String:
		return lines[line - 1] if line > 0 and line - 1 < lines.size() else ""

	func _sayer(at: int) -> Variant:
		if people.is_empty():
			return null
		var place: int = by[at % by.size()]
		var p: Variant = people[mini(place, people.size() - 1)]
		return p if is_instance_valid(p) else null


## Whether there is talk at all.
static var enabled := true
## Talk even headless or in a scripted run; only tests and dev tools set it.
static var forced := false
## Every talk is opened as it begins (dev tools and tests): nobody is there to zoom in.
static var open_all := false

var talks: Array = []
var shouts: Array = []
## The world the player sees, in world pixels, as TalkLayer last gave it; no area without a layer (_on_screen()).
var screen := Rect2()
## Talks begun since setup() (the dev tools print it: a run with nobody talking proves nothing).
var started := 0
## The town's mourning, or null: who lost somebody speaks of that or nothing, and nobody talks near one weeping.
var grief: Grief
## The rows talk is drawn from, and the chance of stepping down a topic; a test sets its own.
var rows: Array = []:
	set(value):
		rows = value
		_index = TalkText.by_topic(value)
var step_down := STEP_DOWN

var _crowd: Crowd
var _memory: TownMemory
var _env: EnvironmentField
## `rows` by topic.
var _index := {}
var _rules: Variant = null
var _rng := RandomNumberGenerator.new()
var _now := 0.0
## Talkers on their way aside or back: instance id -> [person, from, to, seconds gone], the shifts in pixels.
var _moves := {}
## Rows said this night, as indexes in `rows`.
var _used := {}
## Instance ids: in a talk or shouting (-> its Talk), resting (-> until when), carrying a tag.
var _busy := {}
var _rest := {}
var _tagged := {}
## Instance ids of those lent to another voice -> who has him (&"mission", &"grief").
var _lent := {}
## Instance ids -> {instance id of one they talked with: when their talk ended}.
var _chats := {}
## When the old entries of `_chats` were last dropped.
var _swept := 0.0
## The search under way: who may talk, by grid cell, read a slice a frame and then grouped a slice a frame.
var _found: Array = []
var _grid := {}
var _alone: Array = []
var _cursor := 0
var _scanning := false
var _grouping := false
var _since := SCAN_EVERY
## Seconds since the tagged people were last collected.
var _tags_age := TAGS_EVERY
## Where the looking over of talks has got to.
var _check := 0
## Frames since the last step, and their time.
var _frames := 0
var _owed := 0.0


func _init() -> void:
	rows = TalkText.ROWS + GriefText.LATER


## Whether a run with `args` has talk: a person plays it (played()), or --talk asks for it.
static func allowed(args: PackedStringArray, script_run := Engine.get_main_loop().get_script() != null,
		headless := DisplayServer.get_name() == "headless") -> bool:
	return enabled and (forced or "--talk" in args or played(args, script_run, headless))


## Whether a person plays a run with `args`: not a script's run (-s: a tool's pictures, probes and benches), a test run, a bench, a capture
## or a photograph run, nor a headless one. `script_run` and `headless` are this process's own; a test says otherwise.
static func played(args: PackedStringArray, script_run := Engine.get_main_loop().get_script() != null,
		headless := DisplayServer.get_name() == "headless") -> bool:
	if script_run or headless:
		return false
	for arg in args:
		if arg in ["--flow-test", "--mission-test", "--bench"] or arg.begins_with("--capture") or arg.begins_with("--show") \
				or arg.begins_with("--shots"):
			return false
	return true


## A new night in `crowd`'s town: nothing said yet. `memory` is stepped from here.
func setup(crowd: Crowd, memory: TownMemory, seed_value: int) -> TownTalk:
	leave_town()
	_crowd = crowd
	_memory = memory
	_rng.seed = seed_value + SEED_OFFSET
	_used.clear()
	_lent.clear()
	_chats.clear()
	started = 0
	_frames = 0
	_owed = 0.0
	crowd.danger_landed.connect(_on_danger_landed)
	return self


## Ends every talk and lets the town's people go: nothing more is heard from them.
func leave_town() -> void:
	clear()
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger_landed):
		_crowd.danger_landed.disconnect(_on_danger_landed)
	_crowd = null


## The act's rules, for the tags their directors hang on people, and its buildings, to shout when one falls. Null for
## either leaves it out; the act before is let go.
func attach(rules: Rules, env: EnvironmentField) -> void:
	_rules = rules
	if is_instance_valid(_env) and _env.structure_destroyed.is_connected(_on_structure_destroyed):
		_env.structure_destroyed.disconnect(_on_structure_destroyed)
	_env = env
	if env != null:
		env.structure_destroyed.connect(_on_structure_destroyed)


## Ends every talk and shout and starts the search over. What was said stays said.
func clear() -> void:
	while not talks.is_empty():
		_end(talks.back(), false)
	for move: Array in _moves.values():
		var p: Variant = move[0]
		if is_instance_valid(p):
			p.talk_off()
	_moves.clear()
	shouts.clear()
	_busy.clear()
	_rest.clear()
	_tagged.clear()
	_found.clear()
	_grid.clear()
	_alone.clear()
	_scanning = false
	_grouping = false
	_since = SCAN_EVERY
	_tags_age = TAGS_EVERY


func _process(delta: float) -> void:
	_ease(delta)  # every frame, or the few on the move would jerk
	_owed += delta
	_frames += 1
	if _frames < STEP_FRAMES:
		return
	var due := _owed
	_frames = 0
	_owed = 0.0
	_step(due)


func _exit_tree() -> void:
	clear()


## `delta` seconds of everything: what _process() does, all at once.
func step(delta: float) -> void:
	_ease(delta)
	_step(delta)


## Walks those on the move a little further, in whole pixels.
func _ease(delta: float) -> void:
	if _moves.is_empty():
		return
	for id: int in _moves.keys():
		var move: Array = _moves[id]
		var p: Variant = move[0]
		if not is_instance_valid(p):
			_moves.erase(id)
			continue
		move[3] += delta
		var gone := minf(move[3] / EASE, 1.0)
		var x := roundf(lerpf(move[1], move[2], smoothstep(0.0, 1.0, gone)))
		if x != p.draw_shift.x:
			if p.talking:
				p.talk_on(x)
			else:
				p.talk_off(x)
		if gone >= 1.0:
			_moves.erase(id)


## Sends `p` from where he is drawn to `to` pixels aside.
func _move(id: int, p: Person, to: float) -> void:
	if p.draw_shift.x == to:
		_moves.erase(id)
	else:
		_moves[id] = [p, p.draw_shift.x, to, 0.0]


func _step(delta: float) -> void:
	if not is_instance_valid(_crowd):
		return
	_now += delta
	_memory.step(delta)
	if not Settings.live_talk:  # switched off in Options: the town goes quiet, its memory goes on
		if not talks.is_empty() or not shouts.is_empty():
			clear()
		return
	if _now - _swept >= CHATS_KEPT:
		_forget_chats()
	_tags_age += delta
	if _tags_age >= TAGS_EVERY:
		_collect_tagged()
	_step_shouts(delta)
	_step_talks(delta)
	_search(delta)


## Gives `p` to the voice `by`: its talk or shout ends, and no search finds it until take_back(). One who is asked for takes
## him from whoever had him.
func lend(p: Person, by: StringName) -> void:
	var id := p.get_instance_id()
	var t: Variant = _busy.get(id)
	if t != null:
		if t.shout:
			shouts.erase(t)
			_busy.erase(id)
		else:
			_end(t, false)
	var from := lent_to(id)
	_lent[id] = by
	if from != &"" and from != by:
		taken_over.emit(id, from)


## `by` is done with the one of instance id `id` (he may have been freed): he may be found again. Nothing when another has him.
func take_back(id: int, by: StringName) -> void:
	if lent_to(id) == by:
		_lent.erase(id)


## Who has borrowed the one of instance id `id`; &"" for nobody.
func lent_to(id: int) -> StringName:
	return _lent.get(id, &"")


## Ends the talk (no shout) the one of instance id `id` is in.
func hush(id: int) -> void:
	var t: Variant = _busy.get(id)
	if t != null and not t.shout:
		_end(t, false)


## Whether the ones of instance ids `a` and `b` are talking together, or were in the last CHATS_KEPT seconds.
func talked_with(a: int, b: int) -> bool:
	var t: Variant = _busy.get(a)
	if t != null and not t.shout and t.ids.has(b):
		return true
	return _now - float(_chats.get(a, {}).get(b, -INF)) <= CHATS_KEPT


## Drops what is older than CHATS_KEPT.
func _forget_chats() -> void:
	_swept = _now
	for a: int in _chats.keys():
		var with: Dictionary = _chats[a]
		for b: int in with.keys():
			if _now - float(with[b]) > CHATS_KEPT:
				with.erase(b)
		if with.is_empty():
			_chats.erase(a)


## Whether `p` carried a tag when the tags were last collected.
func has_tag(p: Person) -> bool:
	return _tagged.has(p.get_instance_id())


## Gives a talk its words: an unused row that fits, or a used one when none is left. Nothing for a shout, or one open.
func open(t: Talk) -> void:
	if t.shout or not t.lines.is_empty():
		return
	for p: Variant in t.people:
		if not is_instance_valid(p):
			return
	# Time has passed since it began: an event may be old by now, but nothing said of the town may be false.
	if _memory != null:  # a talk of a test's own has none
		_memory.refresh(t.facts)
	if t.topic == &"tonight":
		_drop_done_mission(t.facts)
	var fit := _fitting(t.topic, t.facts)
	var fresh := _unused(fit)
	if not fresh.is_empty():
		fit = fresh
	if fit.is_empty():
		t.hold = 0.0  # what it was about is no longer true: the next step ends it
		return
	var at: int = fit[_rng.randi_range(0, fit.size() - 1)]
	var row: Dictionary = rows[at]
	_used[at] = true
	if row.has("role"):
		_put_first(t, row.role)
	elif t.facts.get("child", false):
		_put_first(t, CitizenProfile.Role.CHILD)
	t.by = row.get("by", [0] if row.get("solo", false) else TalkText.BY)
	t.lines = PackedStringArray(row.lines)
	if t.topic == &"grief":
		for i in t.lines.size():
			t.lines[i] = GriefText.named(t.lines[i], t.facts.name)
	t.line = 0
	t.waited = 0.0
	t.hold = seconds(t.lines[0])
	_face(t)


## The night's mission is spoken of only while the act's main goal is open: once won, only the night itself is.
func _drop_done_mission(facts: Dictionary) -> void:
	if is_instance_valid(_rules) and _rules.main_done:
		facts.erase("mission")


## Seconds a line stays.
static func seconds(line: String) -> float:
	return clampf(1.2 + 0.065 * line.length(), LINE.x, LINE.y)


func _step_shouts(delta: float) -> void:
	for i in range(shouts.size() - 1, -1, -1):
		var s: Talk = shouts[i]
		s.age += delta
		var p: Variant = s.people[0]
		if s.age >= SHOUT_SECONDS or not is_instance_valid(p) or not p.is_alive() or p.inside or p.parked:
			_busy.erase(s.ids[0])
			shouts.remove_at(i)


## Every talk is asked each frame whether its people can still talk, and keeps its lines' time; the dearer questions come
## in its turn (_holds()). The first question is field reads only, written out here: it is asked of most of a town.
func _step_talks(delta: float) -> void:
	for i in range(talks.size() - 1, -1, -1):
		var t: Talk = talks[i]
		var able := true
		for one: Variant in t.people:
			if not is_instance_valid(one):
				able = false
				break
			var p: Person = one
			if p.state != DummyEnemy.State.WANDER or p.mind != Person.Mind.CALM or p.inside or p.parked or p._goal != Vector2.INF:
				able = false
				break
		if not able:
			_end(t, true)
			continue
		t.age += delta
		t.waited += delta
		if t.waited < t.hold:
			continue
		if t.line + 1 >= t.lines.size():
			_end(t, true)
			continue
		t.line += 1
		t.waited = 0.0
		t.hold = seconds(t.lines[t.line])
		_face(t)
	for n in mini(CHECK_SLICE, talks.size()):
		_check = (_check if _check < talks.size() else 0)
		var t: Talk = talks[_check]
		if _holds(t):
			_face(t)  # a step he took may have turned him
			_check += 1
		else:
			_end(t, true)


## Whether, besides, none has been tagged, held or struck by something, and none has drifted off. All are valid: asked above.
func _holds(t: Talk) -> bool:
	for i in t.people.size():
		var p: Person = t.people[i]
		if not p.statuses.is_empty() or _tagged.has(t.ids[i]) or _crowd.held_by_mission(p) or _mourned_near(p):
			return false
		for j in i:
			if p.ground_pos.distance_to(t.people[j].ground_pos) > BREAK:
				return false
	return true


func _end(t: Talk, rest: bool) -> void:
	talks.erase(t)
	if is_instance_valid(grief):  # only a mourner asks
		for a in t.ids:
			for b in t.ids:
				if a != b:
					_chats.get_or_add(a, {})[b] = _now
	var until := _now + _rng.randf_range(REST.x, REST.y)
	for i in t.people.size():
		_busy.erase(t.ids[i])
		if rest:
			_rest[t.ids[i]] = until
		var p: Variant = t.people[i]
		if is_instance_valid(p):
			p.talk_off(p.draw_shift.x)
			_move(t.ids[i], p, 0.0)


## Each turns to the middle of the others; nobody while one of them has been freed (its turn to be looked over ends it).
func _face(t: Talk) -> void:
	var count := t.people.size()
	if count < 2:
		return
	var sum := Vector2.ZERO
	for one: Variant in t.people:
		if not is_instance_valid(one):
			return
		sum += _place(one)
	for one: Variant in t.people:
		var p: Person = one
		# talk_face() looks from where he is drawn now; the others are taken where they are going.
		p.talk_face(p.position + p.draw_shift + (sum - _place(p)) / float(count - 1) - _place(p))


## Where `p` is drawn once he has stepped aside.
func _place(p: Person) -> Vector2:
	var move: Variant = _moves.get(p.get_instance_id())
	return p.position + (p.draw_shift if move == null else Vector2(move[2], 0.0))


## Whether grief keeps `p` out of talk: they mourn a child, or somebody weeps near them.
func _mourned_near(p: Person) -> bool:
	return is_instance_valid(grief) and (grief.silent(p.get_instance_id()) or grief.hushed_at(p.ground_pos))


## `p` is a valid person who has nothing better to do and nothing hanging over him.
func _free_to_talk(p: Person) -> bool:
	return p.is_alive() and p.state == DummyEnemy.State.WANDER and not p.soldier and not p.inside and not p.parked \
		and p.mind == Person.Mind.CALM and not p.has_goal() and p.statuses.is_empty() \
		and not _tagged.has(p.get_instance_id()) and not _crowd.held_by_mission(p)


func _in_view(p: Person) -> bool:
	return not Person.view.has_area() or Person.view.grow(VIEW_MARGIN).has_point(p.position)


## Whether the player sees `p`; without a layer (tests, headless), whether he is in view.
func _on_screen(p: Person) -> bool:
	return screen.has_point(p.position) if screen.has_area() else _in_view(p)


static func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / REACH).floor())


## Every SCAN_EVERY the town is searched again: a slice of the citizens a frame into a grid, then a slice of those found
## into groups.
func _search(delta: float) -> void:
	_since += delta
	if _grouping:
		_group_slice()
		return
	if not _scanning:
		if _since < SCAN_EVERY:
			return
		_since = 0.0
		_found.clear()
		_grid.clear()
		_alone.clear()
		_cursor = 0
		_scanning = true
	var all: Array = _crowd.citizens
	for i in range(_cursor, mini(_cursor + SCAN_SLICE, all.size())):
		var p: Variant = all[i]
		if not is_instance_valid(p) or not _in_view(p) or not _available(p):
			continue
		var cell := _cell(p.ground_pos)
		if not _grid.has(cell):
			_grid[cell] = []
		_grid[cell].append(p)
		_found.append(p)
	_cursor += SCAN_SLICE
	if _cursor >= all.size():
		_scanning = false
		_grouping = true
		_cursor = 0


## Free to talk and neither talking already nor resting.
func _available(p: Person) -> bool:
	var id := p.get_instance_id()
	return not _busy.has(id) and not _lent.has(id) and float(_rest.get(id, 0.0)) <= _now and _free_to_talk(p) \
		and not _mourned_near(p)


## One new talk a frame at most; the lone line, at a search's end, waits for a frame of its own.
func _group_slice() -> void:
	var looked := 0
	var started := false
	while _cursor < _found.size() and looked < GROUP_SLICE and not started:
		var p: Variant = _found[_cursor]
		_cursor += 1
		looked += 1
		if not is_instance_valid(p) or not _available(p):
			continue
		var group := _group_of(p)
		if group.size() > 1:
			_start(group, false)
			started = true
		elif not (p as Person).is_child():  # a child does not mutter
			_alone.append(p)
	if _cursor < _found.size() or started:
		return
	_grouping = false
	_mutter()


## `seed_person` and the nearest of the grown-ups around who are within REACH of him and of each other; a child takes one.
## No sorting of the whole spot: a market square holds scores of people, and only the nearest one or two are wanted.
func _group_of(seed_person: Person) -> Array:
	var group: Array = [seed_person]
	var home := _cell(seed_person.ground_pos)
	var most := 2 if seed_person.is_child() else GROUP_MAX
	while group.size() < most:
		var best: Person = null
		var best_d := REACH
		for x in range(-1, 2):
			for y in range(-1, 2):
				for one: Variant in _grid.get(home + Vector2i(x, y), []):
					if not is_instance_valid(one):
						continue
					var p: Person = one
					var d := seed_person.ground_pos.distance_to(p.ground_pos)
					if d > best_d or (best != null and d == best_d) or p.is_child() or group.has(p) or not _available(p) \
							or not _by_all(group, p):
						continue
					best = p
					best_d = d
		if best == null:
			break
		group.append(best)
	return group


## Whether `p` is within REACH of everyone in `group`.
static func _by_all(group: Array, p: Person) -> bool:
	for other: Person in group:
		if other.ground_pos.distance_to(p.ground_pos) > REACH:
			return false
	return true


## With little talk on the screen, one of those left standing alone on it says a lone line.
func _mutter() -> void:
	var seen := 0
	for t: Talk in talks:
		var p: Variant = t.people[0]
		if is_instance_valid(p) and _on_screen(p):
			seen += 1
	if seen >= QUIET:
		return
	var there := _alone.filter(func(p: Variant) -> bool: return is_instance_valid(p) and _on_screen(p))
	if there.is_empty():
		return
	var one: Variant = there[_rng.randi_range(0, there.size() - 1)]
	if is_instance_valid(one) and _available(one):
		_start([one], true)


func _start(group: Array, solo: bool) -> void:
	var roles: Array = []
	var believer := false
	var child := false
	var at := Vector2.ZERO
	for p: Person in group:
		at += p.ground_pos / float(group.size())
		child = child or p.is_child()
		if p.profile != null:
			roles.append(int(p.profile.role))
			believer = believer or p.profile.faith == CitizenProfile.Faith.BELIEVER
	var t := Talk.new()
	if _mourns(group):
		if not _grieve(t, group, at, child, solo):
			return
	elif not _pick_topic(t, at, roles, believer, child, group.size(), solo):
		return
	t.people = group
	for p: Person in group:
		t.ids.append(p.get_instance_id())
		_busy[p.get_instance_id()] = t
	t.hold = _rng.randf_range(UNOPENED.x, UNOPENED.y)
	for p: Person in group:
		p.talk_on(p.draw_shift.x)
	_stand_apart(group)
	talks.append(t)
	started += 1
	if open_all:
		open(t)
	_face(t)


## Those of `group` who would be drawn over each other step apart, side by side in the order they already stand across the
## screen, by whole pixels and only by what is missing; who stands clear of the others stays.
func _stand_apart(group: Array) -> void:
	var order := group.duplicate()
	order.sort_custom(func(a: Person, b: Person) -> bool:
		return a.position.x < b.position.x or (a.position.x == b.position.x and a.get_instance_id() < b.get_instance_id()))
	var push: Array[int] = []  # how far right each goes to stand clear of those before him
	var near: Array[int] = []  # which crowded knot each is in, by its first one
	for i in order.size():
		var p: Person = order[i]
		push.append(0)
		near.append(i)
		for j in i:
			var other: Person = order[j]
			if p.position.distance_to(other.position) < SIDE * 2.0:
				push[i] = maxi(push[i], ceili(other.position.x + push[j] + SIDE * 2.0 - p.position.x))
				var from := near[j]
				var to := near[i]
				for k in near.size():
					if near[k] == from:
						near[k] = to
	for i in order.size():
		var sum := 0
		var count := 0
		for k in order.size():
			if near[k] == near[i]:
				sum += push[k]
				count += 1
		# The knot stays where it was, on the whole.
		var p: Person = order[i]
		_move(p.get_instance_id(), p, float(push[i] - ceili(float(sum) / count)) if count > 1 else 0.0)


## Whether one of `group` has lost somebody tonight.
func _mourns(group: Array) -> bool:
	return is_instance_valid(grief) and group.any(func(p: Person) -> bool: return not grief.lost(p.get_instance_id()).is_empty())


## A group with a mourner speaks of the dead or not at all. Puts the mourners first in `group`, two of one loss ahead;
## false when there are no words for them (a child among them: children have none).
func _grieve(t: Talk, group: Array, at: Vector2, child: bool, solo: bool) -> bool:
	var mine: Array = []
	var rest: Array = []
	for p: Person in group:
		(rest if grief.lost(p.get_instance_id()).is_empty() else mine).append(p)
	var kin := &"one"
	for i in mine.size():
		for j in i:
			if kin == &"one" and grief.lost(mine[i].get_instance_id()).loss == grief.lost(mine[j].get_instance_id()).loss:
				kin = &"both"
				var first: Variant = mine[j]
				var second: Variant = mine[i]
				mine.erase(first)
				mine.erase(second)
				mine.push_front(second)
				mine.push_front(first)
	var of := grief.lost(mine[0].get_instance_id())
	var facts := _memory.about(&"daily", at, 0.0)
	facts.merge({"kin": kin, "tie": of.tie, "name": of.name, "people": group.size(), "solo": solo, "child": child})
	if _fitting(&"grief", facts).is_empty():
		return false
	group.clear()
	group.append_array(mine)
	group.append_array(rest)
	t.topic = &"grief"
	t.facts = facts
	t.mark = &"tear"
	t.mood = &"sorrow"
	return true


## Gives `t` the first topic that is true here, stepping down now and then; false when there is nothing to start (a lone
## person with no lone line to say).
func _pick_topic(t: Talk, at: Vector2, roles: Array, believer: bool, child: bool, people: int, solo: bool) -> bool:
	var counts := {}
	var seen := 0
	for other: Talk in talks:
		var p: Variant = other.people[0]
		if is_instance_valid(p) and _on_screen(p):
			counts[other.topic] = int(counts.get(other.topic, 0)) + 1
			seen += 1
	for topic: StringName in TalkText.TOPICS:
		var facts := _memory.about(topic, at, _rng.randf())
		if facts.is_empty() or (topic == &"faith" and not believer):
			continue
		facts["role"] = roles
		facts["people"] = people
		facts["solo"] = solo
		facts["child"] = child
		if topic == &"tonight":
			_drop_done_mission(facts)
		# Matching rows is the dear part, so it comes last: not for a topic passed over anyway.
		if topic != &"daily":
			if seen >= SHARE_FROM and SHARE.has(topic) and int(counts.get(topic, 0)) + 1 > SHARE[topic] * (seen + 1) + 0.001:
				continue
			if _rng.randf() < step_down or not _has_fresh(topic, facts):
				continue
		elif solo and _fitting(topic, facts).is_empty():
			return false
		t.topic = topic
		t.facts = facts
		t.mark = _mark(topic, facts)
		t.mood = _mood(topic, facts)
		return true
	return false


func _fitting(topic: StringName, facts: Dictionary) -> PackedInt32Array:
	return TalkText.fitting(topic, facts, rows, _index)


## Whether a row of `topic` not yet said fits; stops at the first.
func _has_fresh(topic: StringName, facts: Dictionary) -> bool:
	for i: int in _index.get(topic, PackedInt32Array()):
		if not _used.has(i) and TalkText.fits(rows[i], facts):
			return true
	return false


func _unused(fit: PackedInt32Array) -> PackedInt32Array:
	var fresh := PackedInt32Array()
	for i in fit:
		if not _used.has(i):
			fresh.append(i)
	return fresh


## The one of `role` (or of any of a list of roles) changes places with the first speaker.
static func _put_first(t: Talk, role: Variant) -> void:
	for i in t.people.size():
		var p: Person = t.people[i]
		if p.profile != null and (int(p.profile.role) in (role as Array) if role is Array else int(p.profile.role) == int(role)):
			var first: Variant = t.people[0]
			var first_id := t.ids[0]
			t.people[0] = p
			t.ids[0] = t.ids[i]
			t.people[i] = first
			t.ids[i] = first_id
			return


static func _mark(topic: StringName, facts: Dictionary) -> StringName:
	match topic:
		&"now":
			match facts.event:
				&"death":
					return &"skull"
				&"collapse":
					return &"crack"
			return LOOK_MARKS.get(facts.get("look", &""), &"eye")
		&"strange":
			return &"eye"
		&"past":
			return _past_mark(facts)
		&"coming":
			return &"sword"
		&"tonight":
			return &"sun"
		&"faith":
			return &"candle"
	return &"dots"


## The old deed a past night is known by.
static func _past_mark(facts: Dictionary) -> StringName:
	if facts.mission == "crusade":
		return &"sword"
	if facts.dead == "many":
		return &"skull"
	if not (facts.look as Array).is_empty():
		return LOOK_MARKS.get(facts.look[0], &"eye")
	if not (facts.fell as Array).is_empty():
		return &"crack"
	if facts.bell:
		return &"bell"
	return &"skull" if facts.dead != "none" else &"eye"


static func _mood(topic: StringName, facts: Dictionary) -> StringName:
	match topic:
		&"daily", &"faith":
			return topic
		&"tonight":
			return &"daily" if facts.state == &"calm" else &"worry"
		&"now", &"strange":
			var unnatural: bool = topic == &"now" and facts.get("look", &"") == Suspicion.UNNATURAL
			return &"fear" if unnatural or facts.state == &"known" else &"worry"
	return &"worry"


## Whom the directors, the Lantern, the wishes, the guards' jobs and a witness's thought have tagged, as instance ids.
func _collect_tagged() -> void:
	_tags_age = 0.0
	_tagged.clear()
	var tags: Array = _crowd.thought_tags()
	if _crowd.guard_jobs != null:
		tags.append_array(_crowd.guard_jobs.tags())
	if is_instance_valid(_rules):
		if _rules.director != null:
			tags.append_array(_rules.director.tags())
			tags.append_array(_rules.director.inside_tags())
		if _rules.lantern != null:
			tags.append_array(_rules.lantern.tags())
		if _rules.descent != null:
			tags.append_array(_rules.descent.tags())
	for tag: MapTag in tags:
		if is_instance_valid(tag.who):
			_tagged[tag.who.get_instance_id()] = true


## A danger ends the talk round it, and a few of those there shout.
func _on_danger_landed(key: String, points: Array[Vector2], radius: float) -> void:
	var areas: Array[Rect2] = []
	for point in points:
		areas.append(Rect2(point, Vector2.ZERO))
	var look := PowerBook.look(key)
	_alarm(areas, radius + DANGER_REACH, LOOK_MARKS.get(look, &"eye"), look)


## A building the town would speak of (TownMemory.word()) comes down: the same, round its footprint. Not one nobody notices,
## in a veiled place or a hushed town.
func _on_structure_destroyed(s: Structure, _kind: StringName) -> void:
	var fell := TownMemory.word(s)
	if fell == &"" or not is_instance_valid(_crowd) or _crowd.is_veiled(s.footprint.get_center()) or _crowd.is_hushed():
		return
	_alarm([s.footprint], DANGER_REACH, &"crack", _fall(fell))


## The words for a fallen building of `word`: "The roof!" only where there was one.
static func _fall(word: StringName) -> StringName:
	return &"fall" if word in [&"bridge", &"dock", &"market", &"tower", &"bell_tower"] else &"collapse"


## Talks with anyone within `reach` of one of `areas` end, and up to SHOUTS_MAX of the grown living there shout the words of
## `look`. Nobody shouts in a hush.
func _alarm(areas: Array[Rect2], reach: float, mark: StringName, look: StringName) -> void:
	if not is_instance_valid(_crowd) or not Settings.live_talk:
		return
	for i in range(talks.size() - 1, -1, -1):
		var t: Talk = talks[i]
		for p: Variant in t.people:
			if is_instance_valid(p) and _near(p.ground_pos, areas, reach):
				_end(t, false)
				break
	if shouts.size() >= SHOUTS_MAX or _crowd.is_hushed():
		return
	_collect_tagged()
	var there: Array = []
	var all: Array = _crowd.citizens
	for i in all.size():
		var p: Variant = all[i]
		if not is_instance_valid(p) or not p.is_alive() or p.soldier or p.inside or p.parked or p.is_asleep() or p.is_child() \
				or _crowd.is_hushed_at(p.ground_pos):
			continue
		var id: int = p.get_instance_id()
		if _near(p.ground_pos, areas, reach) and not _busy.has(id) and not _lent.has(id) and not _tagged.has(id) and not _crowd.held_by_mission(p) \
				and not (is_instance_valid(grief) and grief.silent(id)):
			there.append(p)
	while shouts.size() < SHOUTS_MAX and not there.is_empty():
		var p: Person = there.pop_at(_rng.randi_range(0, there.size() - 1))
		var s := Talk.new()
		s.shout = true
		s.people = [p]
		s.ids = [p.get_instance_id()]
		s.topic = &"now"
		s.mark = mark
		s.mood = &"fear"
		s.lines = PackedStringArray([TalkText.shout(look, _rng.randi_range(0, 1000))])
		s.hold = SHOUT_SECONDS
		_busy[s.ids[0]] = s
		shouts.append(s)


static func _near(at: Vector2, areas: Array[Rect2], reach: float) -> bool:
	for area in areas:
		if at.distance_to(at.clamp(area.position, area.end)) <= reach:
			return true
	return false

extends RefCounted
## Town Talk Task 5: the talk in the game -- which nights have it and how it is put together on a real Mission, the Options
## switch, a night of several acts, the pause, what the night leaves in the result and in the god's town, and what Game hands
## the mission from the god's save.


static func run(t) -> void:
	var live := Settings.live_talk
	TownTalk.enabled = true
	TownTalk.forced = true  # stands in for --talk: the runner is headless
	await _made(t)
	await _off_by_option(t)
	await _acts(t)
	await _pause(t)
	await _result(t)
	await _from_the_god(t)
	await _leaving(t)
	_demo(t)
	TownTalk.enabled = false
	TownTalk.forced = false
	Settings.live_talk = live
	City.use(&"aldermere")


## A Mission of `id` started in the tree on seed 7; the caller ends it with _end().
static func _start(t, id: String, loadout := PackedStringArray(), memory_of := "") -> Mission:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = id
	m.remembrance = memory_of
	t.root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(loadout, 7)
	return m


static func _end(t, m: Mission) -> void:
	m.queue_free()
	await t.process_frame
	City.use(&"aldermere")


static func _layers(m: Mission) -> Array:
	return m._bf.hud_layer.get_children().filter(func(n: Node) -> bool: return n is TalkLayer and not n.is_queued_for_deletion())


static func _talks_of(m: Mission) -> Array:
	return m.get_children().filter(func(n: Node) -> bool: return n is TownTalk and not n.is_queued_for_deletion())


## How many connections of `sig` go to `whom`.
static func _wired(sig: Signal, whom: Object) -> int:
	var n := 0
	for c: Dictionary in sig.get_connections():
		if (c.callable as Callable).get_object() == whom:
			n += 1
	return n


## Counts every error line, the engine's own too (the runner's ScriptErrorLog counts only script errors).
class Errors extends Logger:
	var seen: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			seen.append(rationale if rationale != "" else code)


## How many connections of `sig` go to any town's memory or talk, an old one's too.
static func _heard(sig: Signal) -> int:
	var n := 0
	for c: Dictionary in sig.get_connections():
		var whom: Object = (c.callable as Callable).get_object()
		if whom is TownMemory or whom is TownTalk:
			n += 1
	return n


## The signals talk listens to on `crowd`, `env` and `field`, with how many of its ears each should have.
static func _ears(crowd: Crowd, env: EnvironmentField, field: EnemyField) -> Array:
	return [["sign_seen", crowd.sign_seen, 1], ["danger_landed", crowd.danger_landed, 2], ["became_known", crowd.suspicion.became_known, 1],
		["rung", crowd.bell.rung, 1], ["structure_destroyed", env.structure_destroyed, 2], ["enemy_killed", field.enemy_killed, 1]]


## A restart leaves one ear of each on the new town; leaving lets every one go, and the talk and the layer with it.
static func _leaving(t) -> void:
	var errors := Errors.new()
	OS.add_logger(errors)
	var m: Mission = await _start(t, MissionBook.WARNING)
	_chatter(m, 2)
	var old_crowd := m._crowd
	m.start(PackedStringArray(), 8)
	t.check(m._crowd != old_crowd and _heard(old_crowd.sign_seen) == 0 and _heard(old_crowd.danger_landed) == 0,
		"a restart leaves nothing listening to the old crowd")
	for ear: Array in _ears(m._crowd, m._bf.ctx.env, m._bf.ctx.field):
		t.check(_heard(ear[1]) == ear[2], "after a restart %s has %d (%d)" % [ear[0], ear[2], _heard(ear[1])])
	await t.process_frame
	_chatter(m, 2)
	var talk := m._talk
	var layer := m._talk_layer
	var ears := _ears(m._crowd, m._bf.ctx.env, m._bf.ctx.field)
	t.root.remove_child(m)  # leaves the tree with its town still there to be asked
	for ear: Array in ears:
		t.check(_heard(ear[1]) == 0, "leaving lets %s go (%d)" % [ear[0], _heard(ear[1])])
	m.queue_free()
	await t.process_frame
	await t.process_frame
	t.check(not is_instance_valid(talk) and not is_instance_valid(layer), "the talk and the layer are gone")
	m = await _start(t, MissionBook.WARNING)
	_chatter(m, 2)
	talk = m._talk
	layer = m._talk_layer
	await _end(t, m)  # and as Game leaves one: queue_free() while it is in the tree
	await t.process_frame
	t.check(not is_instance_valid(talk) and not is_instance_valid(layer), "gone with a queue_free too")
	OS.remove_logger(errors)
	t.check(errors.seen.is_empty(), "no error line on the way (%d: %s)" % [errors.seen.size(), errors.seen.slice(0, 3)])


## Steps the talk by hand until `n` talks run.
static func _chatter(m: Mission, n: int) -> void:
	for i in 600:
		if m._talk.talks.size() >= n:
			return
		m._talk.step(0.05)


static func _made(t) -> void:
	var m: Mission = await _start(t, MissionBook.WARNING)
	t.check(m._talk_memory != null and m._talk != null and m._talk_layer != null, "The Warning has a memory, a talk and a layer")
	if m._talk != null:
		t.check(_layers(m).size() == 1 and m._talk_layer.get_index() < m._hud.get_index(), "the layer is in the HUD's canvas, under the HUD")
		t.check(m._talk_layer.process_priority > m._bf.camera.process_priority, "and runs after the camera has moved")
		t.check(m._talk_layer.folded.is_valid() and not m._talk_layer.folded.call(), "no power picked: bubbles may open")
		m._aim.pick(0)
		t.check(m._talk_layer.folded.call(), "a power picked: they fold")
		m._aim.unfocus()
		t.check(not m._talk_layer.shown.call(), "nothing shows in the intro")
		m._intro_left = 0.0
		t.check(m._talk_layer.shown.call(), "and it does once the night is under way")
		Settings.live_talk = false
		t.check(not m._talk_layer.shown.call(), "not with the option off")
		Settings.live_talk = true
		m._ending = true
		t.check(not m._talk_layer.shown.call(), "nor at the end of the night")
		m._ending = false
		m.start(PackedStringArray(), 8)
		t.check(_talks_of(m).size() == 1 and _layers(m).size() == 1, "a restart leaves one talk and one layer")
	await _end(t, m)

	for night: Array in [["cube_t1", MissionBook.cube_t1().default_loadout, "", "the Cube"],
			[CrusadeBook.ID, MissionBook.crusade().default_loadout, "", "a crusade"],
			[MissionBook.REMEMBRANCE, PackedStringArray(["wisp"]), "wisp", "a remembrance"]]:
		m = await _start(t, night[0], night[1], night[2])
		t.check(m.started() and m._talk == null and m._talk_memory == null and _layers(m).is_empty() and m.town_night() == {},
			"%s has no talk" % night[3])
		await _end(t, m)

	TownTalk.enabled = false
	m = await _start(t, MissionBook.WARNING)
	t.check(m._talk == null and _talks_of(m).is_empty() and _layers(m).is_empty() and m.town_night() == {}, "talk not allowed: nothing is made")
	await _end(t, m)
	TownTalk.enabled = true


static func _off_by_option(t) -> void:
	var m: Mission = await _start(t, MissionBook.WARNING)
	_chatter(m, 3)
	t.check(m._talk.talks.size() >= 3, "three talks are running (%d)" % m._talk.talks.size())
	Settings.live_talk = false
	m._talk.step(0.05)
	t.check(m._talk.talks.is_empty() and m._talk.shouts.is_empty(), "the option off: no talk after one step")
	var shifted := m._crowd.citizens.filter(func(p: Person) -> bool: return p.draw_shift != Vector2.ZERO or p.talking)
	t.check(shifted.is_empty(), "and nobody is drawn aside (%d)" % shifted.size())
	for i in 100:
		m._talk.step(0.05)
	var at: Vector2 = m._crowd.citizens[0].ground_pos
	m._crowd.danger_landed.emit("heaven", [at] as Array[Vector2], 2.0)
	t.check(m._talk.talks.is_empty() and m._talk.shouts.is_empty(), "none starts, and nobody shouts")
	var house: Structure = null
	for s: Structure in m._bf.ctx.env._structures:
		if house == null and TownMemory.word(s) == &"house":
			house = s
	m._bf.ctx.env.structure_destroyed.emit(house, &"fire")
	t.check(m.town_night().fell == [&"house"], "the memory still records a fallen house (%s)" % str(m.town_night()))
	Settings.live_talk = true
	_chatter(m, 1)
	t.check(not m._talk.talks.is_empty(), "the option on again: talk returns")
	await _end(t, m)


static func _acts(t) -> void:
	var m: Mission = await _start(t, MissionBook.LONG_NIGHT)
	var memory := m._talk_memory
	var talk := m._talk
	var layer := m._talk_layer
	t.check(talk != null, "The Long Night has talk")
	if talk == null:
		await _end(t, m)
		return
	_chatter(m, 2)
	var old: Array = talk.talks.duplicate()
	m.set_pause_hidden(true)  # the next act's HUD and layer are built under a pause menu
	m.next_act(PackedStringArray())
	t.check(m._talk_memory == memory and m._talk == talk and m._talk_layer == layer, "a later act keeps the one memory, talk and layer")
	t.check(_talks_of(m).size() == 1 and _layers(m).size() == 1, "one of each")
	t.check(not old.is_empty() and talk.talks.filter(func(one: Variant) -> bool: return old.has(one)).is_empty(), "no old talk goes on")
	t.check(layer._hud == m._hud and layer.get_index() < m._hud.get_index(), "the layer has the new HUD and is under it")
	t.check(not layer.visible, "and stays hidden under the pause menu")
	var c := m._crowd
	var env: EnvironmentField = m._bf.ctx.env
	var field: EnemyField = m._bf.ctx.field
	for pair: Array in [["sign_seen", c.sign_seen, memory], ["danger_landed", c.danger_landed, memory], ["danger_landed", c.danger_landed, talk],
			["became_known", c.suspicion.became_known, memory], ["rung", c.bell.rung, memory], ["enemy_killed", field.enemy_killed, memory],
			["structure_destroyed", env.structure_destroyed, memory], ["structure_destroyed", env.structure_destroyed, talk]]:
		var n := _wired(pair[1], pair[2])
		t.check(n == 1, "%s is connected once (%d)" % [pair[0], n])
	t.check(talk._rules == m._rules, "the talk reads the new act's tags")
	m.set_pause_hidden(false)
	t.check(layer.visible, "the pause menu gone, the layer is back")
	await _end(t, m)


static func _pause(t) -> void:
	var m: Mission = await _start(t, MissionBook.WARNING)
	_chatter(m, 2)
	var talk := m._talk
	var layer := m._talk_layer
	var before: float = talk.talks[0].age
	var first: TownTalk.Talk = talk.talks[0]
	for i in 3 * TownTalk.STEP_FRAMES:  # the talk is stepped every third frame
		await t.process_frame
	t.check(first.age > before, "unfrozen, the talk ages by itself")
	for order: Array in [[true, false], [false, true]]:
		if order[0]:
			m.set_frozen(true)
			m.set_pause_hidden(true)
		else:
			m.set_pause_hidden(true)
			m.set_frozen(true)
		var ages: Array = talk.talks.map(func(one: TownTalk.Talk) -> float: return one.age)
		t.check(not ages.is_empty(), "there are talks to hold")
		await t.create_timer(2.0).timeout
		t.check(talk.talks.map(func(one: TownTalk.Talk) -> float: return one.age) == ages, "frozen, 2 s leave every talk's age")
		t.check(not layer.visible, "and the layer is hidden")
		m.set_frozen(false)
		m.set_pause_hidden(false)
		t.check(layer.visible, "resumed, it shows again")
	await _end(t, m)


static func _result(t) -> void:
	var m: Mission = await _start(t, MissionBook.WARNING)
	var one: Person = m._crowd.citizens.filter(func(p: Person) -> bool:
		return p.is_alive() and (p.profile == null or p.profile.role != CitizenProfile.Role.CHILD))[0]
	m._bf.ctx.field.kill(one, &"fire")
	var res := m._final_result()
	t.check(res.has("town_night") and res.town_night.dead == "few", "the result carries the night as the town saw it (%s)" % str(res.get("town_night")))

	# Game: a night given up takes what was seen to the town.
	var game := Game.new()
	game.god = GodSlot.make(1, "ruin", 7)
	game.god_slot = 0
	game.god.last_town = "aldermere"
	game.god.in_night = MissionBook.WARNING
	game._mission = m
	game._abandon_night()
	var past := game.god.nights_in("aldermere")
	t.check(past.size() == 1 and past[0].dead == "few", "a night given up is remembered with its dead (%s)" % str(past))
	game.free()
	await _end(t, m)

	TownTalk.enabled = false
	m = await _start(t, MissionBook.WARNING)
	t.check(not m._final_result().has("town_night"), "talk not allowed: the result has no such key")
	await _end(t, m)
	TownTalk.enabled = true


static func _from_the_god(t) -> void:
	var slot := GodSlot.make(1, "ruin", 7)
	slot.remember_night("aldermere", TownMemory.entry("trial", true, {"dead": "many"}))
	var town := "aldermere"
	var m := Mission.new()
	Game.town_talk_past(m, slot, town)
	t.check(m.past_nights == slot.nights_in(town) and m.crusade_in == -1, "the town's nights are handed over, no crusade planned")
	slot.crusade_at[town] = slot.night + Conquest.WARN_NIGHTS + 1
	Game.town_talk_past(m, slot, town)
	t.check(m.crusade_in == -1, "a crusade still held is not talked of")
	slot.crusade_at[town] = slot.night + 1
	Game.town_talk_past(m, slot, town)
	t.check(m.crusade_in == Conquest.nights_to_crusade(slot, town) and m.crusade_in >= 0, "a warned one is (%d)" % m.crusade_in)
	m.free()

	m = await _start(t, MissionBook.WARNING)
	m.past_nights = [TownMemory.entry("trial", true, {})]
	m.crusade_in = 1
	m.start(PackedStringArray(), 7)
	var past := m._talk_memory.about(&"past", Vector2.ZERO, 0.0)
	t.check(past.get("mission") == "trial" and m._talk_memory.about(&"coming", Vector2.ZERO, 0.0).get("nights") == 1,
		"the mission gives them to its memory")
	t.check(m._talk_memory.about(&"tonight", Vector2.ZERO, 0.0).mission == MissionBook.WARNING, "under the plain mission id")
	await _end(t, m)


static func _demo(t) -> void:
	var past := TownMemory.demo()
	t.check(past.size() == 3 and past == TownMemory.clean(past), "three nights, as a save would keep them")
	t.check(past[0].mission == "tax_collector" and past[0].won and past[0].dead == "few" and past[0].looks == [&"fire"], "a fire night")
	t.check(past[1].mission == "warning" and not past[1].won and past[1].bell, "a lost night with the bell")
	t.check(past[2].mission == "feud" and past[2].won and past[2].dead == "many" and past[2].fell == [&"tavern"], "a tavern night")
	var own := [TownMemory.entry("trial", true, {})]
	t.check(Mission.talk_past(PackedStringArray(), own, -1) == [own, -1], "without --talk-past: what Game gave")
	t.check(Mission.talk_past(PackedStringArray(["--talk-past"]), [], -1) == [past, 2], "with it: the made-up nights and a crusade in 2")

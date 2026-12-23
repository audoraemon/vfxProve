extends RefCounted
## Tips, the tutorial's runner (Task 2): what shows when, what was seen (per god, once ever), the blocked-moment rules, tips off, and the saved keys.

const SETTINGS := "user://test_tips_settings.cfg"
const GOD := "user://test_tips_god.cfg"


## A host that answers the contract from fields a test sets.
class Host extends Node:
	var rects := {}
	var blocked := false
	var clock := INF
	var seq: Array[StringName] = []
	var done := {}
	var god_type := "ruin"
	var freezes := []
	var shown := []
	var offs := 0

	func tip_rect(target: StringName) -> Rect2:
		return rects.get(target, Rect2())

	func tips_blocked() -> bool:
		return blocked

	func tip_clock() -> float:
		return clock

	func tip_sequence() -> Array[StringName]:
		return seq

	func tip_god_type() -> String:
		return god_type

	func tip_done(cond: StringName) -> bool:
		return bool(done.get(cond, false))

	func tip_freeze(on: bool, paused: bool) -> void:
		freezes.append([on, paused])

	func tip_shown(id: StringName) -> void:
		shown.append(id)

	func tips_off() -> void:
		offs += 1


## An overlay that records what would show.
class Overlay extends TipOverlay:
	var cards := []
	var targets := []
	var hides := 0
	var up := false

	func show_card(card: Dictionary, target: Rect2, last: bool) -> void:
		cards.append([card.id, target, last])
		up = true

	func update_target(target: Rect2) -> void:
		targets.append(target)

	func hide_card() -> void:
		hides += 1
		up = false

	func is_up() -> bool:
		return up


static func run(t) -> void:
	Tips.reset()
	t.check(not Tips.allowed(PackedStringArray(), true) and not Tips.allowed(PackedStringArray(["--flow-test"]), false) and not Tips.allowed(PackedStringArray(["--play=warning"]), false)
		and not Tips.allowed(PackedStringArray(["--capture-descend-real=x"]), false) and not Tips.allowed(PackedStringArray(["--capture"]), false) and Tips.allowed(PackedStringArray(["--dev"]), false)
		and Tips.allowed(PackedStringArray(["--tips-test"]), false), "scripted runs never get tips; --tips-test does (F22, F23)")
	t.check(not Tips.allowed(PackedStringArray(["--bench"]), false) and not Tips.allowed(PackedStringArray(["--mission=warning"]), false)
		and not Tips.allowed(PackedStringArray(["--show=hub"]), false) and not Tips.allowed(PackedStringArray(["--tips-test", "--play=warning"]), false), "bench, mission, show and play stay off")
	t.check(Game.file_branch(PackedStringArray(["--tips-test"])) == "tips" and Game.file_branch(PackedStringArray(["--tips-test", "--flow-test"])) == "flow"
		and String(Game.TIPS_SAVE).begins_with("user://test_") and String(Game.TIPS_SETTINGS).begins_with("user://test_") and String(Game.TIPS_GOD).begins_with("user://test_"), "--tips-test has its own branch on test files")

	# No instance: everything returns quietly.
	Tips.event(&"first_tag")
	Tips.screen_ready(null, &"chamber")
	Tips.screen_gone(null)
	Tips.set_god(null, Callable())
	Tips.next()
	Tips.turn_off()
	Tips.replay(&"mission")
	Tips.show_again(null)
	t.check(not Tips.seen(&"ch_room") and Tips.history().is_empty() and Tips.current() == &"" and not Tips.on() and Tips.live() == null, "no instance: quiet")

	await _chamber(t)
	await _after_and_global(t)
	await _two_gods(t)
	await _twice(t)
	await _twice_night(t)
	await _blocked_and_stale(t)
	await _targets(t)
	await _sequence(t)
	await _clock_and_cap(t)
	await _chain(t)
	await _kinds(t)
	await _gone_and_off(t)
	await _real_overlay(t)
	await _hidden_under_block(t)
	await _replay_and_again(t)
	_saves(t)
	Tips.reset()
	for f in [SETTINGS, GOD]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


static func _make(t, god: GodSlot = null, overlay: TipOverlay = null) -> Array:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	var s := Settings.new()
	var tips := Tips.new().setup(s, SETTINGS, overlay)
	t.root.add_child(tips)
	if overlay != null:
		t.root.add_child(overlay)
	await t.process_frame
	if god != null:
		Tips.set_god(god, func() -> void: god.write(GOD))
	return [tips, s]


static func _done(_t, tips, host, overlay = null) -> void:
	if is_instance_valid(host):
		host.free()
	if overlay != null:
		overlay.free()
	tips.free()
	Tips.reset()


static func _step(tips: Tips, seconds: float, dt := 0.5) -> void:
	var left := seconds
	while left > 0.0:
		tips.advance(dt)
		left -= dt


static func _chamber(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var o := Overlay.new()
	var made := await _make(t, god, o)
	var tips: Tips = made[0]
	var host := Host.new()
	host.rects = {&"bar": Rect2(0, 0, 50, 10), &"station:descend": Rect2(10, 10, 20, 20)}
	Tips.screen_ready(host, &"chamber")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_room" and Tips.live() == tips and Tips.on(), "the chamber's first card shows")
	t.check(o.cards.size() == 1 and o.cards[0][1] == Rect2() and o.cards[0][2] == false and host.shown == [&"ch_room"], "centred card, not the last, tip_shown called")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_room" and o.cards.size() == 1, "one card at a time")
	Tips.next()
	t.check(Tips.current() == &"" and god.tips_seen.has("ch_room") and Tips.seen(&"ch_room") and o.hides == 1, "Next marks it seen and closes")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_bar" and o.cards[1][1] == Rect2(0, 0, 50, 10), "the next card in order, on its target")
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_table" and o.cards[2][2] == true, "the third, and the last of the run")
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"" and Tips.history() == [&"ch_room", &"ch_bar", &"ch_table"], "three cards, in order, then quiet")
	t.check(GodSlot.read(GOD).tips_seen == PackedStringArray(["ch_room", "ch_bar", "ch_table"]), "written at once")
	Tips.screen_ready(host, &"chamber")
	tips.advance(0.1)
	t.check(Tips.current() == &"", "a second visit shows none")
	_done(t, tips, host, o)


static func _after_and_global(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var s: Settings = made[1]
	var host := Host.new()
	host.rects = {&"ring": Rect2(0, 0, 40, 40), &"detail": Rect2(50, 0, 40, 40)}
	Tips.screen_ready(host, &"god_select")
	tips.advance(0.1)
	t.check(Tips.current() == &"god_ring", "god_ring first: god_type is after it")
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"god_type", "then god_type")
	Tips.next()
	var cfg := Settings.new().load_from(SETTINGS)
	t.check(cfg.tips_seen == PackedStringArray(["god_ring", "god_type"]) and s.tips_seen.size() == 2 and not god.tips_seen.has("god_ring"), "global ids land in settings.tips_seen on disk, not in the god")
	# after across visits: god_type waits while god_ring is unseen.
	s.tips_seen = PackedStringArray()
	Tips.screen_ready(host, &"god_select")
	host.rects = {&"detail": Rect2(50, 0, 40, 40)}
	tips.advance(0.1)
	t.check(Tips.current() == &"", "god_type does not show before god_ring is seen (its own first waits for its target, in order)")
	_done(t, tips, host)


static func _two_gods(t) -> void:
	var a := GodSlot.make(1, "ruin", 5)
	var b := GodSlot.make(2, "death", 6)
	var made := await _make(t, a)
	var tips: Tips = made[0]
	var host := Host.new()
	host.rects = {&"new_slot": Rect2(0, 0, 10, 10), &"bar": Rect2(0, 0, 10, 10), &"station:descend": Rect2(0, 0, 10, 10)}
	Tips.screen_ready(host, &"chamber")
	tips.advance(0.1)
	Tips.next()
	t.check(a.tips_seen.has("ch_room") and Tips.seen(&"ch_room"), "A has seen ch_room")
	Tips.set_god(b, func() -> void: b.write(GOD))
	t.check(not Tips.seen(&"ch_room"), "B has not")
	host.free()  # a new god comes with a new screen (a repeated screen_ready of the same host changes nothing)
	host = Host.new()
	host.rects = {&"new_slot": Rect2(0, 0, 10, 10), &"bar": Rect2(0, 0, 10, 10), &"station:descend": Rect2(0, 0, 10, 10)}
	Tips.screen_ready(host, &"chamber")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_room", "B sees ch_room")
	Tips.next()
	Tips.screen_ready(host, &"slots")
	tips.advance(0.1)
	t.check(Tips.current() == &"slots_new", "slots_new shows once")
	Tips.next()
	Tips.set_god(a, func() -> void: a.write(GOD))
	Tips.screen_ready(host, &"slots")
	tips.advance(0.1)
	t.check(Tips.current() == &"", "and not again for the other god")
	_done(t, tips, host)


static func _twice(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	host.rects = {&"bar": Rect2(0, 0, 9, 9), &"station:descend": Rect2(0, 0, 9, 9)}
	Tips.screen_ready(host, &"chamber")
	tips.advance(0.1)
	Tips.screen_ready(host, &"chamber")
	Tips.screen_ready(host, &"chamber")
	t.check(Tips.current() == &"ch_room", "the card stays up through a second screen_ready")
	Tips.next()
	tips.advance(0.1)
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_bar" and Tips.history() == [&"ch_room", &"ch_bar"], "a closed card does not show again after a repeated screen_ready")
	_done(t, tips, host)


## A repeated screen_ready of the open host and key must not reset the night's cap or gap.
static func _twice_night(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	host.rects = {&"wishes": Rect2(0, 0, 9, 9), &"traits": Rect2(0, 0, 9, 9), &"banner": Rect2(0, 0, 9, 9), &"gaze": Rect2(0, 0, 9, 9), &"keeper": Rect2(0, 0, 9, 9)}
	Tips.screen_ready(host, &"mission")
	var shown := []
	for name: StringName in [&"first_wish", &"first_traits", &"first_why_not"]:
		Tips.event(name)
		tips.advance(0.01)
		if Tips.current() != &"":
			shown.append(Tips.current())
			Tips.next()
		_step(tips, 30.0)
	t.check(shown.size() == Tips.EVENT_CAP, "the night's three event cards showed: %s" % [shown])
	Tips.screen_ready(host, &"mission")  # again, with the same host and key
	_step(tips, 30.0)
	Tips.event(&"first_gaze")
	tips.advance(0.01)
	t.check(Tips.current() == &"", "a repeated screen_ready does not reset the night's cap: the fourth event stays out")
	_done(t, tips, host)

	# The gap too: an event 5 s after a card, with a repeated screen_ready between, is still held back.
	god = GodSlot.make(1, "ruin", 5)
	made = await _make(t, god)
	tips = made[0]
	host = Host.new()
	host.rects = {&"wishes": Rect2(0, 0, 9, 9), &"traits": Rect2(0, 0, 9, 9)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_wish")
	tips.advance(0.01)
	Tips.next()
	_step(tips, 5.0)
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_traits")
	tips.advance(0.01)
	t.check(Tips.current() == &"", "a repeated screen_ready does not reset the gap")
	_done(t, tips, host)


static func _blocked_and_stale(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	host.blocked = true
	Tips.screen_ready(host, &"chamber")
	_step(tips, 10.0)
	t.check(Tips.current() == &"", "blocked for 10 s: the card waits")
	host.blocked = false
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_room", "then shows (an enter card never drops)")
	Tips.next()
	# A global block (pause, fader) holds the next one.
	var blocking := [true]
	Tips.global_block = func() -> bool: return blocking[0]
	tips.advance(0.1)
	t.check(Tips.current() == &"", "global_block holds a card")
	blocking[0] = false
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_bar" or Tips.current() == &"", "and lets it go (ch_bar waits for its target)")
	_done(t, tips, host)

	# An event blocked 21 s is dropped, unmarked; the next visit shows it.
	god = GodSlot.make(1, "ruin", 5)
	made = await _make(t, god)
	tips = made[0]
	host = Host.new()
	host.blocked = true
	host.rects = {&"wishes": Rect2(0, 0, 30, 30)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_wish")
	_step(tips, 21.0)
	host.blocked = false
	tips.advance(0.1)
	t.check(Tips.current() == &"" and not Tips.seen(&"m_wishes") and god.tips_seen.is_empty(), "an event blocked 21 s is dropped and not marked")
	host.free()  # the next visit is a new screen
	host = Host.new()
	host.rects = {&"wishes": Rect2(0, 0, 30, 30)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_wish")
	tips.advance(0.1)
	t.check(Tips.current() == &"m_wishes", "next visit it shows")
	_done(t, tips, host)


static func _targets(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_wish")
	_step(tips, 5.0)
	t.check(Tips.current() == &"", "a targeted card with Rect2() is not shown")
	host.rects[&"wishes"] = Rect2(5, 5, 30, 30)
	tips.advance(0.1)
	t.check(Tips.current() == &"m_wishes", "the target appears within STALE: shown")
	_done(t, tips, host)

	# A target that goes away mid-card: the card stays, centred.
	god = GodSlot.make(1, "ruin", 5)
	var o := Overlay.new()
	made = await _make(t, god, o)
	tips = made[0]
	host = Host.new()
	host.rects = {&"wishes": Rect2(5, 5, 30, 30)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_wish")
	tips.advance(0.1)
	tips.advance(0.1)
	host.rects.clear()
	tips.advance(0.1)
	t.check(Tips.current() == &"m_wishes" and o.targets.back() == Rect2(), "the target leaves mid-card: the card re-centres, no error")
	_done(t, tips, host, o)


static func _sequence(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	host.seq = [&"m_goal", &"m_task", &"m_cast"]
	Tips.screen_ready(host, &"mission")
	_step(tips, 30.0)
	t.check(Tips.current() == &"m_goal" and host.shown == [&"m_goal"], "a sequence card with no target area shows centred, is never dropped, and is announced (F7)")
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"m_task" and host.shown == [&"m_goal", &"m_task"], "the sequence runs in the host's order")
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"m_cast" and host.shown.back() == &"m_cast", "m_cast shows with its target off screen")
	host.done[&"main_done"] = true
	tips.advance(0.1)
	t.check(Tips.current() == &"" and Tips.seen(&"m_cast"), "an action card closes when its condition is met")
	_done(t, tips, host)


static func _clock_and_cap(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	host.clock = 14.9
	host.rects = {&"wishes": Rect2(0, 0, 9, 9), &"traits": Rect2(0, 0, 9, 9), &"banner": Rect2(0, 0, 9, 9), &"gaze": Rect2(0, 0, 9, 9), &"keeper": Rect2(0, 0, 9, 9)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_wish")
	tips.advance(0.1)
	t.check(Tips.current() == &"", "clock 14.9: nothing")
	host.clock = 15.1
	tips.advance(0.1)
	t.check(Tips.current() == &"m_wishes", "clock 15.1: shows")
	_done(t, tips, host)

	# The cap and the gap: five events at 0, 5, 10, 30, 60.
	for waived in [false, true]:
		god = GodSlot.make(1, "ruin", 5)
		made = await _make(t, god)
		tips = made[0]
		host = Host.new()
		host.rects = {&"wishes": Rect2(0, 0, 9, 9), &"traits": Rect2(0, 0, 9, 9), &"banner": Rect2(0, 0, 9, 9), &"gaze": Rect2(0, 0, 9, 9), &"keeper": Rect2(0, 0, 9, 9)}
		if waived:
			host.seq = [&"m_goal"]
			god.tips_seen.append("m_goal")  # the sequence itself is spent: only its waiver is left
		Tips.screen_ready(host, &"mission")
		var names := [&"first_wish", &"first_traits", &"first_why_not", &"first_gaze", &"keeper_sent"]
		var times := [0.0, 5.0, 10.0, 30.0, 60.0]
		var clock := 0.0
		var shown := []
		for i in 5:
			_step(tips, times[i] - clock, 0.5)
			clock = times[i]
			Tips.event(names[i])
			tips.advance(0.01)
			if Tips.current() != &"":
				shown.append(i)
				Tips.next()
		t.check(shown == ([0, 1, 2, 3, 4] if waived else [0, 3, 4]), "five mission events: %s (waived %s)" % [shown, waived])
		_done(t, tips, host)


static func _chain(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	host.rects = {&"objectives": Rect2(0, 0, 9, 9), &"task": Rect2(0, 0, 9, 9), &"clock": Rect2(0, 0, 9, 9), &"wishes": Rect2(0, 0, 9, 9), &"traits": Rect2(0, 0, 9, 9), &"gaze": Rect2(0, 0, 9, 9), &"keeper": Rect2(0, 0, 9, 9)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"intro_done")
	tips.advance(0.1)
	t.check(Tips.current() == &"m_goal", "a normal night: intro_done shows the chain's head")
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"m_task", "the follow-up shows as soon as the head closes, gap ignored")
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"m_clock", "and the next one")
	_step(tips, 25.0, 1.0)  # a long read: STALE never drops a chain's card while it runs
	t.check(Tips.current() == &"m_clock", "still up")
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"" and Tips.history() == [&"m_goal", &"m_task", &"m_clock"], "back to back, in order")
	_step(tips, 5.0)
	Tips.event(&"first_wish")
	tips.advance(0.1)
	t.check(Tips.current() == &"", "an event 5 s after the chain closed is held back: the gap starts when its last card closes (it is not queued, as in the cap test)")
	_step(tips, 16.0)
	Tips.event(&"first_wish")
	tips.advance(0.1)
	t.check(Tips.current() == &"m_wishes", "21 s after the chain closed the next event shows: the chain took one cap slot, not three")
	Tips.next()
	_step(tips, 25.0)
	Tips.event(&"first_traits")
	Tips.event(&"first_gaze")
	tips.advance(0.1)
	Tips.next()
	_step(tips, 25.0)
	Tips.event(&"keeper_sent")
	tips.advance(0.1)
	t.check(Tips.current() == &"" and Tips.history().size() == 5, "the cap holds: chain + two more events fill EVENT_CAP (history %s)" % [Tips.history()])
	_done(t, tips, host)


static func _kinds(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	host.rects = {&"wishes": Rect2(0, 0, 9, 9), &"nearest_tag": Rect2(0, 0, 9, 9)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_wish")
	tips.advance(0.1)
	t.check(host.freezes == [[true, false]], "an explain card freezes the night")
	Tips.game_paused = func() -> bool: return true
	Tips.next()
	t.check(host.freezes == [[true, false], [false, true]], "and gives it back with the pause's state")
	_done(t, tips, host)

	god = GodSlot.make(1, "ruin", 5)
	made = await _make(t, god)
	tips = made[0]
	host = Host.new()
	host.rects = {&"nearest_tag": Rect2(0, 0, 9, 9)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_tag")
	tips.advance(0.1)
	t.check(Tips.current() == &"m_tags" and host.freezes.is_empty(), "an action card leaves the night running")
	tips.advance(0.1)
	t.check(Tips.current() == &"m_tags", "and waits")
	Tips.next()
	t.check(Tips.current() == &"m_tags", "Next does not close an action card")
	host.done[&"camera_moved"] = true
	tips.advance(0.1)
	t.check(Tips.current() == &"" and Tips.seen(&"m_tags"), "it closes itself when tip_done(until) turns true")
	_done(t, tips, host)


## The real TipOverlay on a real Tips: its signals drive Next and turn-off, and the closing click or key never reaches the town.
static func _real_overlay(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var o := TipOverlay.new()
	var made := await _make(t, god, o)
	var tips: Tips = made[0]
	var host := Host.new()
	host.rects = {&"bar": Rect2(0, 0, 50, 10), &"station:descend": Rect2(10, 10, 20, 20)}
	Tips.screen_ready(host, &"chamber")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_room" and o.is_up(), "real overlay: the card is up")
	o.next_pressed.emit()
	t.check(Tips.current() == &"" and Tips.seen(&"ch_room") and not o.is_up(), "next_pressed closes the card and marks it seen")
	t.check(o.handle(_press(KEY_SPACE)) and o.handle(_click_press()), "the closing frame swallows a press (key and click)")
	t.check(o.handle(_release(KEY_SPACE)) and not o.handle(_release(KEY_W)), "the swallowed press's release is swallowed; another key's release passes")
	await t.process_frame
	t.check(Tips.current() == &"ch_bar" and o.is_up(), "a frame later the next card is up (Tips runs on its own)")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_bar" and o.is_up(), "the next card shows")
	o.advance(1.0)  # a press during the opening only finishes it
	# A key that closes the card: Enter on the overlay itself.
	var enter := _press(KEY_ENTER)
	t.check(o.handle(enter) and Tips.current() == &"" and Tips.seen(&"ch_bar"), "Enter closes the card through Tips")
	t.check(o.handle(_press(KEY_ENTER, true)) and o.handle(_release(KEY_ENTER)) and not o.handle(_release(KEY_ENTER)), "its echo and release are swallowed, once")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_table", "the third card shows")
	o.skip_confirmed.emit()
	t.check(Tips.current() == &"" and host.offs == 1 and not Tips.on() and not o.is_up() and not Settings.new().load_from(SETTINGS).tips, "skip_confirmed turns tips off: saved, card closed, host told")
	_done(t, tips, host, o)


static func _press(code: Key, echo := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	e.echo = echo
	return e


static func _release(code: Key) -> InputEventKey:
	var e := _press(code)
	e.pressed = false
	return e


static func _click_press() -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.position = Vector2(5, 5)
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	return e


static func _gone_and_off(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var host := Host.new()
	Tips.screen_ready(host, &"chamber")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_room", "a card is up")
	host.free()
	tips.advance(0.1)
	t.check(Tips.current() == &"" and not Tips.seen(&"ch_room"), "host freed mid-card: next frame no card, nothing marked")
	_done(t, tips, host)

	var o := Overlay.new()
	made = await _make(t, god, o)
	tips = made[0]
	var s: Settings = made[1]
	host = Host.new()
	s.tips = false
	Tips.screen_ready(host, &"chamber")
	_step(tips, 5.0)
	t.check(Tips.current() == &"" and god.tips_seen.is_empty() and not Tips.on(), "tips off: nothing shows, nothing marked")
	s.tips = true
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_room" and Tips.on(), "on again: it shows")
	host.freezes.clear()
	Tips.turn_off()
	t.check(Tips.current() == &"" and host.offs == 1 and o.hides == 1 and not Settings.new().load_from(SETTINGS).tips and not Tips.on() and not Tips.seen(&"ch_room"), "turn_off saves [view] tips=false, closes the card unmarked and tells the host")
	_done(t, tips, host, o)


## C1: a card already up hides while a block holds, then comes back; nothing is closed or marked; an explain card lets the night go meanwhile.
static func _hidden_under_block(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var o := TipOverlay.new()
	var made := await _make(t, god, o)
	var tips: Tips = made[0]
	var host := Host.new()
	host.rects = {&"nearest_tag": Rect2(20, 20, 30, 30)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"first_tag")
	tips.advance(0.1)
	t.check(Tips.current() == &"m_tags" and o.visible and not o.is_suspended(), "C1: an action card is up")
	var click := _click_press()
	click.position = Vector2(5, 5)
	host.blocked = true  # the loss warning, Mission Info, the legend, a banner...
	tips.advance(0.1)
	t.check(Tips.current() == &"m_tags" and not Tips.seen(&"m_tags") and not o.visible and o.is_suspended(), "C1: a block hides the card, it is neither closed nor marked")
	t.check(not o.has_point(Vector2(5, 5)) and not o.handle(click) and not o.handle(_press(KEY_ESCAPE)) and host.freezes.is_empty(), "C1: hidden, input passes and nothing is frozen")
	host.blocked = false
	tips.advance(0.1)
	t.check(Tips.current() == &"m_tags" and o.visible and not o.is_suspended(), "C1: the block lifts, the card is back")
	host.clock = 10.0  # the last 15 s of the clock
	tips.advance(0.1)
	t.check(o.is_suspended() and Tips.current() == &"m_tags", "C1: the last 15 s hide it too")
	host.clock = INF
	var paused := [true]
	Tips.global_block = func() -> bool: return paused[0]
	tips.advance(0.1)
	t.check(o.is_suspended(), "C1: pause hides it")
	host.done[&"camera_moved"] = true  # its condition is met while it is hidden: it closes, marked
	tips.advance(0.1)
	t.check(Tips.current() != &"m_tags" and Tips.seen(&"m_tags") and not o.is_suspended(), "C1: a condition met while hidden still closes the card")
	_done(t, tips, host, o)

	# An explain card under pause: the night is let go while it hides, frozen again when it is back (the pause's resume unfreezes it).
	god = GodSlot.make(1, "ruin", 5)
	o = TipOverlay.new()
	made = await _make(t, god, o)
	tips = made[0]
	host = Host.new()
	Tips.screen_ready(host, &"chamber")
	tips.advance(0.1)
	t.check(Tips.current() == &"ch_room" and host.freezes == [[true, false]], "C1: an explain card freezes the night")
	var pause := [true]
	Tips.global_block = func() -> bool: return pause[0]
	Tips.game_paused = func() -> bool: return pause[0]
	tips.advance(0.1)
	t.check(o.is_suspended() and Tips.current() == &"ch_room" and not Tips.seen(&"ch_room") and host.freezes.back() == [false, true], "C1: hidden under pause: the card lets go of the freeze (paused stays true)")
	pause[0] = false
	tips.advance(0.1)
	t.check(o.visible and not o.is_suspended() and host.freezes.back() == [true, false], "C1: back from pause: the night is frozen by the card again")
	Tips.next()
	t.check(Tips.seen(&"ch_room") and host.freezes.back() == [false, false], "C1: Next closes it and lets the night go")
	_done(t, tips, host, o)


## I2: Replay tips brings back only the cards that showed on this visit.
static func _replay_and_again(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var made := await _make(t, god)
	var tips: Tips = made[0]
	var s: Settings = made[1]
	var host := Host.new()
	host.rects = {&"objectives": Rect2(0, 0, 9, 9), &"task": Rect2(0, 0, 9, 9), &"clock": Rect2(0, 0, 9, 9)}
	Tips.screen_ready(host, &"mission")
	Tips.event(&"intro_done")
	for id in [&"m_goal", &"m_task", &"m_clock"]:
		tips.advance(0.1)
		Tips.next()
	t.check(Tips.history() == [&"m_goal", &"m_task", &"m_clock"] and Tips.seen(&"m_clock"), "replay: the night showed three cards")
	Tips.replay(&"mission")
	tips.advance(0.1)
	t.check(Tips.current() == &"m_goal", "replay: the cards shown tonight queue again for this visit")
	for i in 40:
		Tips.next()
		tips.advance(0.5)
	t.check(Tips.history() == [&"m_goal", &"m_task", &"m_clock", &"m_goal", &"m_task", &"m_clock"], "replay: only tonight's cards come back, not every mission card (%s)" % [Tips.history()])
	Tips.replay(&"chamber")
	_done(t, tips, host)

	god = GodSlot.make(1, "ruin", 5)
	god.tips_seen = PackedStringArray(["ch_room"])
	made = await _make(t, god)
	tips = made[0]
	s = made[1]
	s.tips_seen = PackedStringArray(["god_ring"])
	s.save_to(SETTINGS)
	god.write(GOD)
	Tips.show_again(god)
	t.check(s.tips_seen.is_empty() and god.tips_seen.is_empty() and Settings.new().load_from(SETTINGS).tips_seen.is_empty() and GodSlot.read(GOD).tips_seen.is_empty(), "show_again clears both lists and rewrites both files")
	tips.free()
	Tips.reset()


static func _saves(t) -> void:
	var made := GodSlot.make(1, "ruin", 5)
	t.check(made.tutorial_night == TutorialNight.PENDING and made.tips_seen.is_empty() and TutorialNight.is_id("tutorial_warning") and not TutorialNight.is_id("warning"), "a new god is pending")
	made.tips_seen = PackedStringArray(["ch_room"])
	made.tutorial_night = TutorialNight.GUIDED
	made.write(GOD)
	var back := GodSlot.read(GOD)
	t.check(back.tips_seen == PackedStringArray(["ch_room"]) and back.tutorial_night == TutorialNight.GUIDED, "a written god keeps both")
	var cfg := ConfigFile.new()
	cfg.load(GOD)
	cfg.erase_section_key("god", "tips_seen")
	cfg.erase_section_key("god", "tutorial_night")
	cfg.save(GOD)
	back = GodSlot.read(GOD)
	t.check(back.tips_seen.is_empty() and back.tutorial_night == TutorialNight.DONE, "an old god reads unseen and done")
	cfg.set_value("god", "tutorial_night", "bogus")
	cfg.set_value("god", "tips_seen", ["a", 3, "b"])
	cfg.save(GOD)
	back = GodSlot.read(GOD)
	t.check(back.tutorial_night == TutorialNight.DONE and back.tips_seen == PackedStringArray(["a", "b"]), "a bogus state reads done; non-strings are dropped")
	for state in TutorialNight.STATES:
		cfg.set_value("god", "tutorial_night", state)
		cfg.save(GOD)
		t.check(GodSlot.read(GOD).tutorial_night == state, "state %s reads back" % state)

	var sc := ConfigFile.new()
	sc.save(SETTINGS)
	t.check(Settings.new().load_from(SETTINGS).tips, "Settings without [view] tips reads true")
	sc.set_value("view", "tips", "yes")
	sc.set_value("tips", "seen", ["god_ring", 7])
	sc.save(SETTINGS)
	var s := Settings.new().load_from(SETTINGS)
	t.check(s.tips and s.tips_seen == PackedStringArray(["god_ring"]), "a string tips reads true; non-strings dropped from [tips] seen")
	sc.set_value("view", "tips", false)
	sc.save(SETTINGS)
	s = Settings.new().load_from(SETTINGS)
	t.check(not s.tips, "false reads false")
	s.set_level("music", 0.5)
	s.save_to(SETTINGS)
	var s2 := Settings.new().load_from(SETTINGS)
	t.check(s2.tips_seen == PackedStringArray(["god_ring"]) and not s2.tips and absf(s2.music - 0.5) < 0.01, "a volume change (save_to) keeps [tips] seen and tips")

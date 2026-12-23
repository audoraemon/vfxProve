extends RefCounted
## The guided first night in the game (tutorial Task 9; spec 7, TUT-5, TUT-6, TUT-7, TUT-9, F7, F8, F26, Review Focus 3 and 4): the offer's states, the
## single card, the counting (a Tier 1 night that leaves the rotation alone), every door out of the night, the fixed seeds, the card sequence on a real
## guided Mission, leaving the tips mid-night, the card's art, the Mission Info entry and the watchman_out target.

const Host := preload("res://tests/test_mission_tip_host.gd")
const FILE := "user://test_guided_night_god.cfg"
const SETTINGS := "user://test_guided_night_settings.cfg"


## A Game that records the actions instead of changing screens.
class Recorder extends Game:
	var actions: Array[String] = []

	func on_action(action: String) -> void:
		actions.append(action)


## A Chamber stand-in for Tips: one target with an area.
class Chamber extends Node:
	func tip_rect(_target: StringName) -> Rect2:
		return Rect2(10.0, 10.0, 40.0, 20.0)


static func run(t) -> void:
	Tips.reset()
	await t.process_frame
	_states(t)
	_cards(t)
	_banking(t)
	_forfeiting(t)
	_save(t)
	_seeds(t)
	_doors(t)
	_offer(t)
	await _offer_signal(t)
	_card_art(t)
	_info(t)
	_targets(t)
	await _sequence(t)
	await _leaving_tips(t)
	await _held_forever(t)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	UiScale.clear_test_area()
	Tips.reset()


static func _slot(type := "ruin", seed_value := 3) -> GodSlot:
	return GodSlot.make(1, type, seed_value)


static func _guided(type := "ruin", seed_value := 3) -> GodSlot:
	var s := _slot(type, seed_value)
	TutorialNight.accept(s)
	return s


## A report's "descend" as Descent.report() gives it (tests/test_god_night.gd's).
static func _outcome(main: bool, kept := 0, earned := 4) -> Dictionary:
	return {"won": main, "descend": {"tier": 1, "main": main, "kept": kept, "earned": earned, "main_time": 120.0 if main else 0.0}}


static func _states(t) -> void:
	var s := _slot()
	t.check(s.tutorial_night == TutorialNight.PENDING and TutorialNight.offer_due(s), "states: a new god is pending and the offer is due")
	TutorialNight.accept(s)
	t.check(s.tutorial_night == TutorialNight.GUIDED and not TutorialNight.offer_due(s), "states: Yes takes GUIDED and the offer is not due again")
	var k := _slot()
	TutorialNight.skip(k)
	t.check(k.tutorial_night == TutorialNight.SKIPPED and not TutorialNight.offer_due(k), "states: Skip takes SKIPPED")
	t.check(not TutorialNight.offer_due(null), "states: no god, no offer")
	var a := _slot()
	a.night = 1
	t.check(not TutorialNight.offer_due(a), "states: a god that has played a night is not offered it")
	var b := _slot()
	b.in_night = "warning"
	t.check(not TutorialNight.offer_due(b), "states: a god with a night open is not offered it")
	var old := GodSlot.new()
	t.check(old.tutorial_night == TutorialNight.DONE and not TutorialNight.offer_due(old), "states: an old god reads done and is never offered it")
	# A banked normal night ends PENDING; SKIPPED and DONE stay.
	var p := _slot()
	GodNight.bank(p, "warning", PackedStringArray(), _outcome(true))
	t.check(p.tutorial_night == TutorialNight.DONE, "states: a banked normal night on PENDING is DONE")
	var q := _slot()
	TutorialNight.skip(q)
	GodNight.bank(q, "warning", PackedStringArray(), _outcome(true))
	t.check(q.tutorial_night == TutorialNight.SKIPPED, "states: SKIPPED stays SKIPPED after a banked night")
	var r := _slot()
	TutorialNight.accept(r)
	TutorialNight.accept(r)
	TutorialNight.skip(r)
	t.check(r.tutorial_night == TutorialNight.GUIDED, "states: accept and skip only answer a PENDING offer")
	var c := TutorialNight.card()
	t.check(c.id == TutorialNight.ID and c.own_tier == 1 and c.tier == 1 and not c.raised and not c.hunt and not c.crusade, "states: the card is MissionCard.make(ID, 1, 1)")


static func _cards(t) -> void:
	var g := _guided()
	var cards := MissionCards.cards(g)
	t.check(cards.size() == 1 and cards[0].id == TutorialNight.ID and cards[0].tier == 1, "cards: GUIDED deals the guided night alone")
	var cap := MissionCards.cards(g, "capital")
	var done := _slot()
	done.tutorial_night = TutorialNight.DONE
	var g2 := _guided()
	g2.tier = 2
	t.check(MissionCards.cards(g2).size() == 1, "cards: the guided card is alone whatever the tier")
	var same := true
	for seed_value in range(1, 6):
		var pending := _slot("ruin", seed_value)
		var twin := _slot("ruin", seed_value)
		twin.tutorial_night = TutorialNight.DONE
		var a := MissionCards.cards(pending)
		var b := MissionCards.cards(twin)
		var ids := PackedStringArray()
		for x in a:
			ids.append("%s/%d" % [x.id, x.tier])
		var ids2 := PackedStringArray()
		for x in b:
			ids2.append("%s/%d" % [x.id, x.tier])
		if ids != ids2 or a.is_empty():
			same = false
	t.check(same, "cards: PENDING deals what DONE deals (seeds 1-5)")
	var far := MissionCards.cards(g, "capital")
	var far_done := MissionCards.cards(done, "capital")
	var far_ids := PackedStringArray()
	for x in far:
		far_ids.append(x.id)
	var far_done_ids := PackedStringArray()
	for x in far_done:
		far_done_ids.append(x.id)
	t.check(far_ids == far_done_ids and not far_ids.has(TutorialNight.ID) and cap.size() == far.size(),
		"cards: GUIDED in another town deals today's cards (%s vs %s)" % [far_ids, far_done_ids])


## What the rotation, the bests and the counters hold: the fingerprint of everything a night may touch.
static func _rotation(s: GodSlot) -> Array:
	return [s.last_mission, s.before_hunt, s.bag_left(1), s.bag_left(2), s.bests.duplicate(true)]


static func _banking(t) -> void:
	var g := _guided()
	var rot := _rotation(g)
	g.in_night = TutorialNight.ID
	var res := GodNight.bank(g, TutorialNight.ID, PackedStringArray(), _outcome(true, 1))
	t.check(g.night == 1 and g.last_mission == "" and g.before_hunt == "" and g.in_night == "", "bank: it counts as night 1, last_mission stays empty, the night is closed")
	t.check(_rotation(g) == rot and g.bests.is_empty() and (res.bests as PackedStringArray).is_empty(), "bank: bag, last_mission and bests untouched (%s)" % [g.bests])
	t.check(g.tutorial_night == TutorialNight.DONE, "bank: GUIDED ends DONE")
	var twin := _slot()
	var res2 := GodNight.bank(twin, "warning", PackedStringArray(), _outcome(true, 1))
	t.check(g.divine_power == twin.divine_power and g.level == twin.level and res.divine_power == res2.divine_power and res.divine_power > 0,
		"bank: Divine Power as any Tier 1 night (%d)" % int(res.divine_power))
	t.check(g.faith == twin.faith and res.believers == res2.believers and res.notice == res2.notice and res.night == res2.night,
		"bank: believers, Faith and Notice as any Tier 1 night")
	t.check(twin.last_mission == "warning" and not twin.bests.is_empty(), "bank control: a normal Warning sets last_mission and a best")
	# A lost guided night banks DONE too.
	var lost := _guided()
	lost.in_night = TutorialNight.ID
	var res3 := GodNight.bank(lost, TutorialNight.ID, PackedStringArray(), _outcome(false, 0, 0))
	t.check(lost.tutorial_night == TutorialNight.DONE and lost.night == 1 and lost.last_mission == "" and lost.bests.is_empty() and res3.divine_power == 0,
		"bank: a lost night banks DONE too, with nothing kept")
	# The next night draws as a god that never played the guided one (the bag is as fresh).
	t.check(MissionCards.cards(g).size() >= 1 and not _ids(MissionCards.cards(g)).has(TutorialNight.ID), "bank: the next cards are the town's own")


static func _ids(cards: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for c in cards:
		out.append(c.id)
	return out


static func _forfeiting(t) -> void:
	var g := _guided()
	var rot := _rotation(g)
	g.in_night = TutorialNight.ID
	g.in_night_tier = 1
	var before := g.notice
	var res := GodNight.forfeit(g)
	t.check(g.last_mission == "" and _rotation(g) == rot and g.in_night == "" and g.night == 1, "forfeit: last_mission empty, the bag as it was, the night counted")
	t.check(g.tutorial_night == TutorialNight.DONE, "forfeit: GUIDED ends DONE")
	t.check(g.notice - before == GodNight.NOTICE_LOST and res.notice_change == GodNight.NOTICE_LOST, "forfeit: Notice +NOTICE_LOST as any lost night (%d)" % [g.notice - before])
	var control := _slot()
	control.in_night = "warning"
	GodNight.forfeit(control)
	t.check(control.last_mission == "warning" and control.bag_left(1).size() == TierBook.missions(1).size() - 1, "forfeit control: a normal lost night is the last mission and leaves the bag")
	var idle := _slot()
	idle.in_night = ""
	TutorialNight.accept(idle)
	GodNight.forfeit(idle)
	t.check(idle.tutorial_night == TutorialNight.DONE, "forfeit: any forfeit resolves the offer")


static func _save(t) -> void:
	var g := _guided()
	g.in_night = TutorialNight.ID
	g.in_night_tier = 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	t.check(g.write(FILE) == OK, "save: the guided night's god is written")
	var back := GodSlot.read(FILE)
	t.check(back != null and back.in_night == TutorialNight.ID and back.tutorial_night == TutorialNight.GUIDED and back.in_night_tier == 1,
		"save: read keeps in_night == ID and the state GUIDED")
	# A reopened game forfeits it (Game.load_god).
	var loaded := Game.load_god(FILE)
	var slot: GodSlot = loaded[0]
	t.check(slot != null and slot.in_night == "" and slot.night == 1 and slot.last_mission == "" and slot.tutorial_night == TutorialNight.DONE and String(loaded[1]) != "",
		"save: a reopened game forfeits the night (line %s)" % [loaded[1]])
	var again := GodSlot.read(FILE)
	t.check(again != null and again.in_night == "" and again.tutorial_night == TutorialNight.DONE and again.night == 1, "save: and the file says so")
	# An unknown id in in_night is still dropped.
	var bad := _slot()
	bad.in_night = "not_a_mission"
	bad.write(FILE)
	t.check(GodSlot.read(FILE).in_night == "", "save: an unknown in_night is still dropped")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


static func _seeds(t) -> void:
	var same_look := true
	for seed_value in range(1, 21):
		if GodNight.look_for(_slot("ruin", seed_value), TutorialNight.ID) != Town.Look.NIGHT:
			same_look = false
	t.check(same_look, "seeds: the guided night's look is NIGHT for 20 seeds")
	var a := _slot("ruin", 3)
	var b := _slot("death", 91)
	b.night = 4
	t.check(GodNight.wish_seed(a, TutorialNight.ID) == GodNight.wish_seed(b, TutorialNight.ID), "seeds: the wish seed is the same for two gods")
	t.check(GodNight.wish_seed(a, TutorialNight.ID) == GodNight.wish_seed(GodSlot.make(1, "veil", TutorialNight.SEED), TutorialNight.ID),
		"seeds: it is behaviour_check's (a slot of seed SEED)")
	t.check(GodNight.believer_seed(a, TutorialNight.ID) == GodNight.believer_seed(b, TutorialNight.ID), "seeds: the believer seed is the same for two gods")
	t.check(GodNight.wish_seed(a, "warning") != GodNight.wish_seed(b, "warning") and GodNight.look_for(a, "warning") in [Town.Look.DAY, Town.Look.NIGHT],
		"seeds control: a normal Warning's seeds are still the god's own")


## Review Focus 4: every door out of the guided night.
static func _doors(t) -> void:
	# Back from Prepare or the map before the clock starts: nothing was written, the state stays GUIDED, the offer is not asked again.
	var g := _guided()
	g.write(FILE)
	var reopened := GodSlot.read(FILE)
	t.check(reopened.tutorial_night == TutorialNight.GUIDED and not TutorialNight.offer_due(reopened) and reopened.in_night == "" and reopened.night == 0,
		"doors: Back before the clock keeps GUIDED, no night counted, no offer")
	t.check(_ids(MissionCards.cards(reopened)) == PackedStringArray([TutorialNight.ID]), "doors: the map deals the guided card again")
	# Abandon before the clock starts costs nothing and keeps GUIDED (Game._abandon_night).
	var game := Game.new()
	game.god = _guided()
	game.god_slot = 0
	game._abandon_night()
	t.check(game.god.tutorial_night == TutorialNight.GUIDED and game.god.night == 0, "doors: Abandon before the clock is free and keeps GUIDED")
	# Abandon after the clock started: a forfeit, DONE, nothing of the rotation.
	game.god.in_night = TutorialNight.ID
	game._abandon_night()
	t.check(game.god.tutorial_night == TutorialNight.DONE and game.god.night == 1 and game.god.last_mission == "" and game.god.in_night == ""
		and game.god.bests.is_empty() and String(game._hub_line) != "", "doors: Abandon mid-night is a forfeit: DONE, night 1, no last_mission, no best")
	game.free()
	# The window closed mid-night: the next open forfeits it (_save() proved the file path); a win and a loss bank DONE (_banking()).
	var w := _guided()
	w.in_night = TutorialNight.ID
	w.write(FILE)
	var loaded := Game.load_god(FILE)
	t.check((loaded[0] as GodSlot).tutorial_night == TutorialNight.DONE and (loaded[0] as GodSlot).last_mission == "", "doors: the window closed mid-night forfeits to DONE")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


## The Chamber's offer: Tips on and the offer due asks "A guided first night?"; Yes takes GUIDED, Skip takes SKIPPED; with tips off there is no question.
static func _offer(t) -> void:
	var overlay := TipOverlay.new()
	var tips := Host._tips(t, overlay)
	var game := Game.new()
	game._tip_overlay = overlay
	game.god = _slot()
	game.god_slot = 0
	t.check(game._ask_guided_night() and overlay.is_up() and game._offer_up, "offer: Descend with tips on asks the question")
	t.check(game._ask_guided_night() and game._offer_up, "offer: a second Descend while it is up waits for the answer")
	game.screen = Game.Screen.HUB
	game._offer_up = false
	game._answer_guided(true)
	t.check(game.god.tutorial_night == TutorialNight.GUIDED, "offer: Yes takes GUIDED")
	t.check(not game._ask_guided_night(), "offer: once answered it is not asked again")
	game.god = _slot()
	game._answer_guided(false)
	t.check(game.god.tutorial_night == TutorialNight.SKIPPED and not game._ask_guided_night(), "offer: Skip takes SKIPPED and is not asked again")
	var off := Game.new()
	off.god = _slot()
	off.god_slot = 0
	t.check(not off._ask_guided_night(), "offer: no overlay (a scripted run), no question")
	off.free()
	Tips.turn_off()
	game.god = _slot()
	game._offer_up = false
	t.check(not game._ask_guided_night(), "offer: tips off, no question and the state stays PENDING (%s)" % [game.god.tutorial_night])
	game.free()
	Host._gone(tips, overlay)


## The offer through the real signal path (the overlay's `answered`), and against a Chamber card raised over the question.
static func _offer_signal(t) -> void:
	for yes in [true, false]:
		var overlay := TipOverlay.new()
		var tips := Host._tips(t, overlay)
		await t.process_frame
		var g := Recorder.new()
		g._tip_overlay = overlay
		g.god = _slot()
		g.god_slot = 0
		g.screen = Game.Screen.HUB
		g._on_hub_action("descend")
		t.check(g._offer_up and overlay.choice_up() and g.actions.is_empty(), "signal: Descend asks and opens no screen yet")
		overlay.answered.emit(yes)
		var want := TutorialNight.GUIDED if yes else TutorialNight.SKIPPED
		t.check(not g._offer_up and g.god.tutorial_night == want and g.actions == ["hub:descend"],
			"signal: answered(%s) clears the offer, the state is %s and exactly one hub:descend ran (%s)" % [yes, want, g.actions])
		overlay.answered.emit(yes)
		t.check(g.actions.size() == 1, "signal: a stray second answer does nothing")
		g._on_hub_action("descend")
		t.check(g.actions.size() == 2 and not g._offer_up, "signal: the next Descend goes straight on")
		g.free()
		Host._gone(tips, overlay)
	# A Chamber event while the question is up raises no card; the Descend works afterwards.
	var overlay2 := TipOverlay.new()
	var tips2 := Host._tips(t, overlay2)
	await t.process_frame
	var g2 := Recorder.new()
	g2._tip_overlay = overlay2
	g2.god = _slot()
	g2.god_slot = 0
	g2.screen = Game.Screen.HUB
	Tips.global_block = Callable(g2, "_tips_blocked")
	var chamber := Chamber.new()
	t.root.add_child(chamber)
	Tips.screen_ready(chamber, &"chamber")
	g2._on_hub_action("descend")
	Tips.event(&"first_point")
	for i in 5:
		tips2.advance(0.2)
	t.check(Tips.current() == &"" and overlay2.choice_up() and g2._offer_up, "signal: a Chamber card is not raised over the question (%s)" % [Tips.current()])
	overlay2.answered.emit(true)
	t.check(g2.actions == ["hub:descend"] and not g2._offer_up and g2.god.tutorial_night == TutorialNight.GUIDED, "signal: and the answer still opens the map once")
	# Recovery: the question taken down with no answer (as Tips._hide would) asks again at the next Descend.
	var g3 := Recorder.new()
	g3._tip_overlay = overlay2
	g3.god = _slot()
	g3.god_slot = 0
	g3.screen = Game.Screen.HUB
	g3._on_hub_action("descend")
	overlay2.hide_card()
	t.check(g3._offer_up and not overlay2.choice_up(), "recover: the question is gone with no answer")
	t.check(not g3._tips_blocked(), "recover: with the question gone the hub tips are not held")
	g3._on_hub_action("descend")
	t.check(g3._offer_up and overlay2.choice_up() and g3.actions.is_empty() and g3._tips_blocked(), "recover: the next Descend asks again (and holds the hub tips)")
	overlay2.answered.emit(false)
	t.check(g3.actions == ["hub:descend"] and g3.god.tutorial_night == TutorialNight.SKIPPED and overlay2.answered.get_connections().size() == 0,
		"recover: one answer, one hub:descend, no stale connection (%s)" % [g3.actions])
	g3.free()
	g2.free()
	chamber.free()
	Host._gone(tips2, overlay2)


## F26: the card's art, lines and type resolve to The Warning's; its own type word; no placeholder.
static func _card_art(t) -> void:
	var guided := MissionCardArt.texture(TutorialNight.ID)
	t.check(guided != null and guided == MissionCardArt.texture("warning"), "card: the guided card wears The Warning's picture")
	t.check(TierBook.type_of(TutorialNight.ID) == TierBook.type_of("warning") and TierBook.type_of("warning") != "", "card: type_of maps to The Warning's")
	var lines := ScaleBook.card_lines(TutorialNight.ID, 1)
	t.check(lines == ScaleBook.card_lines("warning", 1) and lines.size() == 2, "card: card_lines resolve to The Warning's rows (%s)" % [lines])
	t.check(ScaleBook.profile(TutorialNight.ID, 1) == ScaleBook.profile("warning", 1), "card: the profile is The Warning's")
	var map := WorldMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.setup(_guided())
	var tx := map.card_text(TutorialNight.card())
	t.check(tx.type == "Guided night" and tx.name == "The Warning" and tx.badge == "TIER I" and tx.pay == "Believers ×1 · Divine Power ×1",
		"card: the map's card reads Guided night, The Warning, Tier I (%s)" % [tx])
	t.check((tx.lines as Array)[0] != "" and (tx.lines as Array)[1] != "" and tx.goal != "", "card: its lines and goal are written")
	map.free()


static func _info(t) -> void:
	t.check(MissionInfo.IDS.has(TutorialNight.ID) and MissionInfo.ids().has(TutorialNight.ID), "info: the guided night is in MissionInfo.IDS and the book")
	var bad: Variant = (load("res://tests/test_mission_info.gd") as GDScript).call("_violations", PackedStringArray([TutorialNight.ID]))
	t.check((bad as PackedStringArray).is_empty(), "info: the entry keeps the book's limits and verbs-only rule (%s)" % [bad])
	var e := MissionInfo.entry(TutorialNight.ID)
	t.check((e.cards as Array).size() >= 3 and (e.cards as Array).size() <= 4, "info: three or four cards")
	var s := Host.world(t, Vector2(640.0, 360.0), GodNight.def_for(_slot(), TutorialNight.ID))
	var p := MissionInfo.panel_for(s.rules)
	t.check(p.purpose == e.purpose and p.cards.size() == e.cards.size() and not p.fallback and p.name == "The Warning",
		"info: the panel of a guided night reads its own entry (%s)" % [p.purpose])
	Host.done(t, s)
	var plain := Host.world(t, Vector2(640.0, 360.0))
	var pp := MissionInfo.panel_for(plain.rules)
	t.check(pp.purpose == MissionInfo.entry("warning").purpose, "info control: a normal Warning reads the Warning's entry")
	Host.done(t, plain)


## The m_cast targets: Passage's encloses the watchman's mark (and the ground outside his gate); Ruin's is the mark.
static func _targets(t) -> void:
	var s := Host.world(t, Vector2(1920.0, 1080.0), GodNight.def_for(_slot(), TutorialNight.ID), Host.god_loadout())
	var m: Mission = s.m
	var d: TutorialNightDirector = s.d
	Host.step(s, 0.5)
	var man: Person = d.watchman(0)
	Host.look(t, s, man.ground_pos)
	var mark: Rect2 = s.hud.mark_rect(man)
	var ruin := m.tip_rect(&"watchman")
	var passage := m.tip_rect(&"watchman_out")
	t.check(mark.has_area() and ruin == mark, "targets: ruin's m_cast target is the watchman's mark (%s)" % [ruin])
	t.check(passage.has_area() and passage.encloses(mark), "targets: passage's m_cast target encloses the watchman's mark (%s in %s)" % [mark, passage])
	var spot := d.out_spot()
	t.check(spot != Vector2.INF, "targets: his gate has ground outside")
	var out: Rect2 = s.hud.world_rect(Rect2(spot - Mission.OUT_HALF, Mission.OUT_HALF * 2.0))
	t.check(not out.has_area() or passage.encloses(out), "targets: and the ground outside the walls when it is on screen (%s)" % [out])
	Host.look(t, s, man.ground_pos + Vector2(300.0, 300.0))
	t.check(m.tip_rect(&"watchman") == Rect2(), "targets: with him off screen the mark is no rect")
	Host.done(t, s)


## A real started guided night as Game builds a god's: the guided id, NIGHT, the fixed seeds; its tips are the live ones.
static func _start(t, god: GodSlot) -> Mission:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = TutorialNight.ID
	m.board = true
	m.god_night = true
	m.night_def = func() -> MissionDef: return GodNight.def_for(god, TutorialNight.ID)
	m.levels = god.learned.duplicate()
	m.wish_seed = GodNight.wish_seed(god, TutorialNight.ID)
	m.look_override = GodNight.look_for(god, TutorialNight.ID)
	m.believer_seed = GodNight.believer_seed(god, TutorialNight.ID)
	m.traits_mode = "none"
	m.restart_locked = true
	t.root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(GodNight.night_loadout(god), TutorialNight.SEED)
	return m


static func _god(type := "ruin") -> GodSlot:
	var g := GodSlot.make(1, type, TutorialNight.SEED)
	TutorialNight.accept(g)
	return g


static func _frozen(m: Mission) -> bool:
	return m.process_mode == Node.PROCESS_MODE_DISABLED


## What an action card's condition needs, done to the real night (Next closes an explain card).
static func _do(m: Mission, id: StringName) -> void:
	var cam: CameraShake = m._bf.camera
	match id:
		&"m_tags":
			cam.position += Iso.ground_to_screen(Vector2(Mission.CAM_PAN + 1.0, 0.0))
		&"m_camera":  # zoom, with the watchman in the middle of the view
			var d := m._director as TutorialNightDirector
			if d.watchman(0) != null:
				cam.position = Iso.ground_to_screen(d.watchman(0).ground_pos)
			cam.zoom_to(cam.logical_zoom() * 1.3)
		&"m_bar":
			if m._hud.bar != null and not m._hud.bar.open:
				m._hud.bar.toggle()
		&"m_arm":
			var until := String(TipBook.resolved(&"m_arm", m.tip_god_type()).until)
			m.focus_slot(m._slot_of(until.substr(6)))
		&"m_cast":
			m._rules.main_done = true


## The sequence on a real guided night: exactly TipBook.GUIDED in order (m_wishes only with a wishes plate), action cards closed by their own
## conditions, the night held until m_cast shows and released exactly then.
static func _sequence(t) -> void:
	var overlay := TipOverlay.new()
	var tips := Host._tips(t, overlay)
	await t.process_frame
	var god := _god("ruin")
	var m: Mission = await _start(t, god)
	var d := m._director as TutorialNightDirector
	t.check(d != null and d.guided and not d.night_released and d.holds_time(), "sequence: with tips on the night is guided and held")
	m.skip_intro()
	m._hud.drop_banners()
	tips.advance(0.1)
	var want: Array[StringName] = []
	for id: StringName in TipBook.GUIDED:
		if id == &"m_wishes" and not m._hud.wishes_rect().has_area():
			continue
		want.append(id)
	t.check(m.tip_sequence() == want and (m.tip_sequence() as Array).size() >= 10, "sequence: tip_sequence() is TipBook.GUIDED (m_wishes only with a wishes plate): %s" % [want])
	var shown: Array[StringName] = []
	var released_at := &""
	for i in 400:
		await t.process_frame  # the night steps (his post is set), and Tips runs on its own too
		m._hud.drop_banners()
		tips.advance(0.1)
		var cur := Tips.current()
		if cur != &"" and (shown.is_empty() or shown[-1] != cur):
			shown.append(cur)
			if d.night_released and released_at == &"":
				released_at = cur
			if cur == &"m_cast":
				t.check(d.night_released and not d.holds_time() and d.casts_open(), "sequence: m_cast showing releases the night (release() ran)")
			elif released_at == &"":
				t.check(not d.night_released and d.holds_time() and not d.casts_open(), "sequence: %s: the night is still held" % [cur])
		if cur != &"":
			if TipBook.card(cur).kind == &"explain":
				t.check(_frozen(m), "sequence: %s (explain) freezes the night" % [cur])
				Tips.next()
			else:
				_do(m, cur)
		elif shown.size() >= want.size() and shown[-1] == want[-1]:
			break
	t.check(shown == want, "sequence: the cards show in order, once each (%s)" % [shown])
	t.check(released_at == &"m_cast", "sequence: the hold ended at m_cast and not before (%s)" % [released_at])
	var left := d.sets_off_in(0)
	t.check(left > 0.0 and left <= TutorialNightDirector.SET_OFF_AFTER + 0.001, "sequence: his countdown runs from the release (%s s)" % [left])
	t.check(not _frozen(m), "sequence: no card is holding the night at the end")
	m.queue_free()
	await t.process_frame
	Host._gone(tips, overlay)


## Review Focus 3 and F8: tips turned off mid-guided-night (Esc then Yes, Options, a card skipped) release the night at once, as a normal Warning.
static func _leaving_tips(t) -> void:
	# At an explain card (m_goal): the card froze the night; Tips.turn_off() lets it go and releases.
	var overlay := TipOverlay.new()
	var tips := Host._tips(t, overlay)
	await t.process_frame
	var m: Mission = await _start(t, _god("death"))
	var d := m._director as TutorialNightDirector
	m.skip_intro()
	m._hud.drop_banners()
	tips.advance(0.1)
	t.check(Tips.current() == &"m_goal" and _frozen(m) and not d.night_released, "leave: the goal card is up, the night frozen and held")
	Tips.turn_off()
	t.check(d.night_released and not d.holds_time() and d.casts_open() and not _frozen(m), "leave: Tips.turn_off() at an explain card releases the night and unfreezes it")
	t.check(Tips.current() == &"" and not Tips.on(), "leave: the card is closed and tips are off")
	var set_off := d.sets_off_in(0)
	t.check(absf(set_off - TutorialNightDirector.SET_OFF_AFTER) < 1.0, "leave: his set-off is ~%d s on (%s)" % [int(TutorialNightDirector.SET_OFF_AFTER), set_off])
	t.check(m.tip_sequence().is_empty(), "leave: no sequence is left to show")
	for i in 20:
		tips.advance(0.1)
	t.check(Tips.current() == &"", "leave: no card comes back")
	m.queue_free()
	await t.process_frame
	Host._gone(tips, overlay)
	# At an action card (m_bar), through the overlay's skip (Esc then Yes -> skip_confirmed): F8's path is the same Tips.turn_off().
	overlay = TipOverlay.new()
	tips = Host._tips(t, overlay)
	await t.process_frame
	m = await _start(t, _god("ruin"))
	d = m._director as TutorialNightDirector
	m.skip_intro()
	m._hud.drop_banners()
	for i in 200:
		await t.process_frame
		m._hud.drop_banners()
		tips.advance(0.1)
		var cur := Tips.current()
		if cur == &"m_bar":
			break
		if cur != &"":
			if TipBook.card(cur).kind == &"explain":
				Tips.next()
			else:
				_do(m, cur)
	t.check(Tips.current() == &"m_bar" and d.holds_time() and not _frozen(m), "leave: m_bar is up and the night is held (%s)" % [Tips.current()])
	overlay.skip_confirmed.emit()
	t.check(d.night_released and d.casts_open() and not Tips.on() and Tips.current() == &"" and not _frozen(m),
		"leave: Esc then Yes at m_bar releases the night and plays on")
	t.check(absf(d.sets_off_in(0) - TutorialNightDirector.SET_OFF_AFTER) < 1.0, "leave: set-off ~40 s (%s)" % [d.sets_off_in(0)])
	m.queue_free()
	await t.process_frame
	Host._gone(tips, overlay)
	# Held by the pause: the explain card's freeze is undone only to the pause's own hold (the night stays frozen while paused).
	overlay = TipOverlay.new()
	tips = Host._tips(t, overlay)
	await t.process_frame
	m = await _start(t, _god("veil"))
	d = m._director as TutorialNightDirector
	m.skip_intro()
	m._hud.drop_banners()
	tips.advance(0.1)
	Tips.game_paused = func() -> bool: return true
	Tips.turn_off()
	t.check(d.night_released and _frozen(m), "leave: turned off over the pause menu the night is released but stays frozen under the pause")
	m.tip_freeze(false, false)
	t.check(not _frozen(m), "leave: and the pause's resume lets it go")
	m.queue_free()
	await t.process_frame
	Host._gone(tips, overlay)
	# F8: Options -> Tips Off from pause is Tips.turn_off() on a card-less moment: the host is told all the same.
	overlay = TipOverlay.new()
	tips = Host._tips(t, overlay)
	await t.process_frame
	m = await _start(t, _god("passage"))
	d = m._director as TutorialNightDirector
	t.check(d.guided and not d.night_released, "F8: guided before the intro ends")
	Tips.turn_off()  # in the intro the host is not registered yet: it is told as the intro ends (_tips_ready)
	m.skip_intro()
	for i in 6:
		await t.process_frame
	t.check(d.night_released and not d.holds_time() and m.tip_sequence().is_empty() and Tips.current() == &"", "F8: Tips Off before any card releases the night as the intro ends")
	m.queue_free()
	await t.process_frame
	Host._gone(tips, overlay)
	overlay = TipOverlay.new()
	tips = Host._tips(t, overlay)
	await t.process_frame
	m = await _start(t, _god("dominion"))
	d = m._director as TutorialNightDirector
	m.skip_intro()
	m._hud.drop_banners()
	Tips.global_block = func() -> bool: return true  # nothing shows: Tips Off from the pause menu finds no card up
	for i in 6:
		await t.process_frame
	t.check(Tips.current() == &"" and d.guided and d.holds_time(), "F8: with nothing showing the night is still held")
	Tips.game_paused = func() -> bool: return true
	Tips.turn_off()
	t.check(d.night_released and d.casts_open() and not d.guided, "F8: Options -> Tips Off from the pause menu calls the host: tips_off(), release()")
	m.queue_free()
	await t.process_frame
	Host._gone(tips, overlay)
	# The stop's card was seen already (a replay, a hand-edited file): nothing is left to end the hold, so the night is released at once.
	overlay = TipOverlay.new()
	tips = Host._tips(t, overlay)
	await t.process_frame
	m = await _start(t, _god("decree"))
	d = m._director as TutorialNightDirector
	tips._mark(TipBook.RELEASE_ON)
	m.skip_intro()
	for i in 4:
		await t.process_frame
	t.check(d.night_released, "F7: m_cast already seen: the night is released and never held for good")
	m.queue_free()
	await t.process_frame
	Host._gone(tips, overlay)


## F7: with the watchman off screen for 30 s m_cast still shows (centred) and release() runs: the night is never held for good.
static func _held_forever(t) -> void:
	var overlay := TipOverlay.new()
	var tips := Host._tips(t, overlay)
	await t.process_frame
	var m: Mission = await _start(t, _god("passage"))
	var d := m._director as TutorialNightDirector
	m.skip_intro()
	m._hud.drop_banners()
	for id: StringName in TipBook.GUIDED:
		if id != &"m_cast" and id != &"m_ascend":
			tips._mark(id)
	m._bf.camera.position = Iso.ground_to_screen(Vector2(-60.0, -60.0))  # nowhere near him
	var away := true
	for i in 300:  # 30 s
		m._hud.drop_banners()
		tips.advance(0.1)
		if Tips.current() == &"m_cast":
			break
		away = false
	t.check(away and Tips.current() == &"m_cast" and d.night_released, "F7: m_cast shows with the watchman off screen and the night is released (%s)" % [Tips.current()])
	m.queue_free()
	await t.process_frame
	Host._gone(tips, overlay)

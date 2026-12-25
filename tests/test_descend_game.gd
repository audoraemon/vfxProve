extends RefCounted
## Descend transition Task 2: Game's way into a night through the DescendTransition (forced headless with DescendTransition.test_force and a
## hosted world, WorldView.test_host): MANIFEST builds the mission under the clouds and holds it frozen with its UI hidden while the clouds
## wait for it -- its intro clock does not move -- through the dive, and the landing shows the UI and runs the mission with the camera at the
## intro's start; a Restart asked for during the dive runs once, after it; MANIFEST is the full transition, Restart and Again always the
## short one (no vortex, no dive), and the Short transitions option makes MANIFEST short too; the cloud
## screen's title, line and Chamber cut; MissionPrewarm's threaded requests. Unforced, headless keeps the old Fader path, untouched.
## Every forced flag is put back.

const SAVE := "user://test_descend_game_save.cfg"
const SETTINGS := "user://test_descend_game_settings.cfg"
const BASE := "user://test_descend_game_god_"
const WAIT := 30.0


static func run(t) -> void:
	_reset_flags()
	_clear()
	await _headless_unchanged(t)
	DescendTransition.test_force = true
	WorldView.test_host = true
	await _manifest(t)
	await _queued_restart(t)
	await _short(t)
	await _lost_mission(t, "freed")
	await _lost_mission(t, "refused")
	_reset_flags()
	await _info(t)
	_prewarm(t)
	_reset_flags()
	_clear()


static func _reset_flags() -> void:
	DescendTransition.test_force = false
	WorldView.test_host = false
	MissionPrewarm.force = false


static func _clear() -> void:
	for f in [SAVE, SETTINGS, BASE + "1.cfg"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## A Game on the board's Warning with its default loadout, on its own files.
static func _game(t) -> Game:
	var game: Game = load("res://scenes/game.tscn").instantiate()
	game.save_path = SAVE
	game.settings_path = SETTINGS
	game.god_base = BASE
	t.root.add_child(game)
	await t.process_frame
	game.mission_id = MissionBook.WARNING
	game.loadout = MissionBook.warning().default_loadout
	return game


static func _done(t, game: Game) -> void:
	game.queue_free()
	await t.process_frame
	await t.process_frame


## Counts the transition's phases entered, and keeps whether the last dive was the short one (the transition's own state as it began,
## not a wall-clock length: one long frame under a loaded suite would not change it) under "dive_short".
static func _phases(game: Game) -> Dictionary:
	var seen := {}
	var tr := game._transition
	tr.phase_changed.connect(func(p: int) -> void:
		seen[p] = int(seen.get(p, 0)) + 1
		if p == DescendTransition.Phase.DIVE:
			seen["dive_short"] = tr._dive_short)
	return seen


static func _full(seen: Dictionary) -> bool:
	return seen.has("dive_short") and not bool(seen["dive_short"])


static func _short_dive(seen: Dictionary) -> bool:
	return seen.has("dive_short") and bool(seen["dive_short"])


static func _frozen(m: Mission) -> bool:
	return is_instance_valid(m) and m.process_mode == Node.PROCESS_MODE_DISABLED


static func _headless_unchanged(t) -> void:
	var game: Game = await _game(t)
	var seen := _phases(game)
	game.on_action("prepare:manifest")
	t.check(game._fading and game._transition.phase() == DescendTransition.Phase.IDLE and not game._transition.visible,
		"unforced headless: MANIFEST fades as before, the transition stays idle and hidden")
	var up := await game._until(func() -> bool: return not game._fading and is_instance_valid(game._mission) and game._mission.started(), WAIT)
	t.check(up and game.screen == Game.Screen.MISSION and not _frozen(game._mission) and seen.is_empty(),
		"and the mission comes up running through the Fader, the transition never entered (%s)" % [seen])
	t.check(game._descend_hud.is_empty() and WorldView.of(game._mission) == null, "nothing hidden, nothing hosted")
	await _done(t, game)


static func _manifest(t) -> void:
	var game: Game = await _game(t)
	var seen := _phases(game)
	game.on_action("prepare:manifest")
	t.check(game._fading and game._transition.phase() == DescendTransition.Phase.PULL and game._transition.visible,
		"forced: MANIFEST starts the pull-up")
	await game._until(func() -> bool: return game.screen == Game.Screen.MISSION, WAIT)
	var m := game._mission
	t.check(is_instance_valid(m) and _frozen(m) and not game._transition.is_ready_set()
		and game._transition.phase() == DescendTransition.Phase.SKY,
		"under the clouds the mission is built and frozen at once, before it is ready (phase %d)" % game._transition.phase())
	await game._until(func() -> bool: return is_instance_valid(m) and m.started(), WAIT)
	await t.process_frame
	var intro := m._intro_left
	t.check(m.started() and _frozen(m) and intro > 0.0 and Game.mission_ui_shown(m).is_empty() and not game._descend_hud.is_empty(),
		"prewarmed and started, it is still frozen, its intro waiting (%.2f s), its UI hidden (%d nodes)" % [intro, game._descend_hud.size()])
	var hud := m._bf.hud_layer
	t.check(is_instance_valid(hud) and not hud.visible, "the HUD's layer is among them")
	var diving := await game._until(func() -> bool: return game._transition.phase() == DescendTransition.Phase.DIVE, WAIT)
	t.check(diving and game._transition.is_ready_set() and _frozen(m) and not m.can_process() and m._intro_left == intro
		and Game.mission_ui_shown(m).is_empty(),
		"the dive: still frozen, the intro clock unmoved, no UI over the clouds")
	var landed := await game._until(func() -> bool: return not game._fading, WAIT)
	t.check(landed and game._transition.phase() == DescendTransition.Phase.IDLE and not game._transition.visible and not _frozen(m)
		and hud.visible and game._descend_hud.is_empty(),
		"after the dive the mission runs and its UI is shown again")
	t.check(absf(m._bf.camera.logical_zoom() - Mission.INTRO_FROM_ZOOM) < 0.02,
		"the camera ends at the intro's zoom (%.3f)" % m._bf.camera.logical_zoom())
	t.check(m.can_process() and m._bf.ui_parent().can_process() and m._intro_left <= intro,
		"and it processes again, the intro taking over from where it waited (its banners first)")
	t.check(int(seen.get(DescendTransition.Phase.PULL, 0)) == 1 and int(seen.get(DescendTransition.Phase.DIVE, 0)) == 1 and _full(seen),
		"MANIFEST with Short transitions off is the full transition: one pull, one whole dive (%s)" % [seen])
	await _done(t, game)


static func _queued_restart(t) -> void:
	var game: Game = await _game(t)
	var seen := _phases(game)
	game.on_action("prepare:manifest")
	await game._until(func() -> bool: return game._transition.phase() == DescendTransition.Phase.DIVE, WAIT)
	var first := game._mission
	var first_id := first.get_instance_id()  # not the mission in the lambda: the Restart frees it
	game.on_action("pause:restart")
	game.on_action("pause:restart")
	t.check(game._mission_queued and game._mission == first and game._transition.phase() == DescendTransition.Phase.DIVE,
		"a Restart during the dive is kept for its end, the dive goes on")
	var second := await game._until(func() -> bool: return is_instance_valid(game._mission) and game._mission.get_instance_id() != first_id, WAIT)
	t.check(second and int(seen.get(DescendTransition.Phase.SKY, 0)) == 2 and int(seen.get(DescendTransition.Phase.PULL, 0)) == 1,
		"it runs after the landing, as a Restart: the clouds again, no second pull")
	var again := game._mission
	await game._until(func() -> bool: return not game._fading, WAIT)
	for i in 30:
		await t.process_frame
	t.check(game._mission == again and not game._mission_queued and not game._fading and not _frozen(again)
		and int(seen.get(DescendTransition.Phase.PULL, 0)) == 1 and int(seen.get(DescendTransition.Phase.DIVE, 0)) == 2 and _short_dive(seen),
		"once: one pull, two dives all told, the Restart's short, the fresh mission running (%s)" % [seen])
	await _done(t, game)


## One entry by `action` with Short transitions `option`: true when it was short (no pull, the clouds at once, a short dive), and the
## mission ends up running at the intro's start.
static func _entry(t, action: String, option: bool) -> Dictionary:
	var game: Game = await _game(t)
	game.settings.short_transitions = option
	var seen := _phases(game)
	game.on_action(action)
	var sky_at_once := game._transition.phase() == DescendTransition.Phase.SKY
	var landed := await game._until(func() -> bool: return not game._fading, WAIT)
	var out := {"sky_at_once": sky_at_once, "seen": seen, "landed": landed and is_instance_valid(game._mission) and not _frozen(game._mission)
		and absf(game._mission._bf.camera.logical_zoom() - Mission.INTRO_FROM_ZOOM) < 0.02}
	out["short"] = sky_at_once and not seen.has(DescendTransition.Phase.PULL) and _short_dive(seen)
	await _done(t, game)
	return out


static func _short(t) -> void:
	t.check(Game.descend_short("pause:restart", null) and Game.descend_short("results:replay", null)
		and not Game.descend_short("prepare:manifest", null) and not Game.descend_short("tree:remember", null),
		"Restart and Again are always short; MANIFEST/DESCEND and Remember are full")
	var on := Settings.new()
	on.short_transitions = true
	t.check(Game.descend_short("prepare:manifest", on) and Game.descend_short("tree:remember", on), "the option makes every entry short")
	var restart := await _entry(t, "pause:restart", false)
	t.check(restart.short and restart.landed, "Restart with the option off: short, the clouds at once and a 0.2 s fade (%s)" % [restart.seen])
	var again := await _entry(t, "results:replay", false)
	t.check(again.short and again.landed, "Again with the option off: short (%s)" % [again.seen])
	var manifest := await _entry(t, "prepare:manifest", true)
	t.check(manifest.short and manifest.landed, "MANIFEST with the option on: short (%s)" % [manifest.seen])


## The review-focus failure cases (review M3): a mission freed, or one refusing its start, while the clouds are up. The clouds still lift
## -- the refused one at once, not after the 20 s fallback -- the fade state clears, nothing stays hidden, and no camera is left far above.
## The freed one goes once it has started (still under the clouds): freed in the middle of its own shader prewarm, FxParts.prewarm's
## coroutine would touch it afterwards -- a Mission matter, not the transition's, and nothing in the game frees one there (the clouds
## take every click).
static func _lost_mission(t, how: String) -> void:
	var game: Game = await _game(t)
	game.on_action("prepare:manifest")
	await game._until(func() -> bool: return game.screen == Game.Screen.MISSION and is_instance_valid(game._mission), WAIT)
	var m := game._mission
	var sky := game._transition.phase() == DescendTransition.Phase.SKY and is_instance_valid(m) and not m.started()
	var cam := m._bf.camera if is_instance_valid(m) and m._bf != null else null
	if how == "freed":
		await game._until(func() -> bool: return m.started(), WAIT)
		sky = sky and game._transition.phase() == DescendTransition.Phase.SKY
		m.queue_free()
	else:
		m.city = &"no_such_town"  # its start (at the end of the shader prewarm) is refused: an unknown town
	var t0 := Time.get_ticks_msec()
	var lifted := await game._until(func() -> bool: return not game._fading, DescendTransition.MIN_SKY + DescendTransition.DIVE_SECONDS + 10.0)
	var secs := float(Time.get_ticks_msec() - t0) / 1000.0
	var refused := how == "freed" or (is_instance_valid(m) and m.refused != "" and not m.started())
	t.check(sky and refused and lifted and game._transition.phase() == DescendTransition.Phase.IDLE and not game._transition.visible
		and game._descend_hud.is_empty() and secs < DescendTransition.READY_FALLBACK,
		"a mission %s under the clouds: they lift without the 20 s fallback (%.1f s), the fade state clears, nothing left hidden" % [how, secs])
	t.check(how == "freed" or (is_instance_valid(cam) and absf(cam.logical_zoom() - DescendTransition.DIVE_FROM_ZOOM) > 0.05),
		"and no camera is left far above (%s)" % ("freed" if how == "freed" else "%.2f" % cam.logical_zoom()))
	await _done(t, game)


static func _info(t) -> void:
	var game: Game = await _game(t)
	var board := game.descend_info()
	t.check(String(board.title) == MissionBook.warning().name and not bool(board.chamber)
		and String(board.line) == DescendTransition.info_line(Town.Look.CURRENT, MissionBook.warning().tier),
		"a board night: its name, its tier, no Chamber cut (%s)" % [board])
	var god := GodSlot.make(1, "ruin", 777)
	god.name = "Ashka"
	game.god = god
	game._in_endless = true
	var night := game.descend_info()
	var look := GodNight.look_for(god, MissionBook.WARNING)
	t.check(bool(night.chamber) and int(night.look) == look and String(night.line).ends_with("Ashka")
		and String(night.title) == GodNight.def_for(god, MissionBook.WARNING, game.night_town).name,
		"a God Night: the Chamber cut, the night's rolled look and the god's name (%s)" % [night])
	t.check(night.has("card") and String(night.card.id) == game.mission_id and int(night.card.tier) == game.night_tier,
		"a God Night carries its chosen card (%s)" % [night.get("card")])
	t.check(String(night.card.get("type", "")) == TierBook.type_of(game.mission_id) and String(night.card.type) != "",
		"the chosen card carries its type line (%s)" % [night.card.get("type")])
	t.check(game._card_type(CrusadeBook.ID) == "Crusade", "the crusade's card type is Crusade")
	game._in_endless = false
	game.god = null
	t.check(not game.descend_info().has("card"), "a board night carries none")
	game._remembering = "smite"
	game._memory_night = true
	var memory := game.descend_info()
	t.check(String(memory.title).begins_with("Remembrance") and int(memory.look) == Town.Look.NIGHT, "a memory names itself (%s)" % [memory])
	game._remembering = ""
	await _done(t, game)


static func _prewarm(t) -> void:
	MissionPrewarm.reset()
	t.check(MissionPrewarm.start() == 0 and MissionPrewarm.pending() == 0, "MissionPrewarm does nothing headless")
	MissionPrewarm.force = true
	var paths := MissionPrewarm.paths()
	t.check(paths.has(PeopleArt.atlas_for("resident_a").resource_path) and paths.has(Animal.sheet(Animal.DOGS[0]).tex.resource_path),
		"the atlas the town wears and the animals' own sheets are loaded ahead")
	t.check(paths.has(Game.MISSION_SCENE) and paths.has(PeopleArt.DIR + "atlas.png")
		and paths.has(SpriteArt.DIR + String(SpriteArt.manifest().keys()[0]) + "/intact.png"),
		"its paths: the mission scene, the people's atlas, the buildings' stills (%d paths)" % paths.size())
	# The scene only: the headless dummy renderer cannot take textures loaded on other threads.
	var only := PackedStringArray([Game.MISSION_SCENE])
	var asked := MissionPrewarm.start(only)
	t.check(asked == 1 and MissionPrewarm.is_pending(Game.MISSION_SCENE), "forced, it asks for them on other threads")
	t.check(MissionPrewarm.start(only) == 0, "asking twice asks for nothing new")
	var t0 := Time.get_ticks_msec()
	while not MissionPrewarm.collect() and Time.get_ticks_msec() - t0 < 10000:  # one small scene: never near this, but never a hung runner
		OS.delay_msec(5)
	t.check(MissionPrewarm.pending() == 0 and MissionPrewarm.held(Game.MISSION_SCENE), "and holds them once loaded")
	MissionPrewarm.release()
	t.check(not MissionPrewarm.held(Game.MISSION_SCENE) and MissionPrewarm.start(only) == 1, "until release(); then it may be asked for again")
	MissionPrewarm.reset()
	MissionPrewarm.force = false

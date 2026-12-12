extends RefCounted
## Cube Awaken Task 10 (spec §5.2, §7.2, §9): Awaken at level 10 plays the Cube (cube_t1, The Sapling). The town rite The First Taste and its
## Chain of the Forgotten (key C, the chain plate, Person.chained) are gone; the rite's rows, def, bank and forfeit, Prepare, results title and
## win plate are the Cube's. The win plate's checks are the old rite HUD test's, ported onto a Cube world.

const Rite := preload("res://tests/test_god_rite.gd")
const CD := preload("res://tests/test_cube_director.gd")


static func run(t) -> void:
	GodTree.dev_fill = true
	_awaken(t)
	_bank(t)
	_retired(t)
	_prepare(t)
	_results(t)
	_unscored(t)
	_win_plate(t)
	_win_ending(t)
	_play(t)
	_steps(t)
	await _play_night(t)
	GodTree.dev_fill = false
	City.use(&"aldermere")
	Hud.reset_session()


static func _awaken(t) -> void:
	var s := Rite._slot()
	t.check(GodNight.awaken_state(s) == "rite" and Game.awaken_target(s) == "cube_t1", "Awaken at level 10 opens the Cube (§9)")
	var def := GodNight.def_for(s, "cube_t1")
	t.check(def != null and def.city == &"cube_t1" and def.director == CubeDirector and is_equal_approx(def.clock, 360.0 + s.extra_clock()),
		"the chamber at the god's numbers (%s)" % [def.clock if def != null else -1.0])
	t.check(def != null and def.intro_banner == "THE SAPLING - DAWN IN %s" % UiTheme.clock(def.clock), "its banner names dawn (%s)" % [def.intro_banner if def != null else ""])
	t.check(GodNight.look_for(s, "cube_t1") == Town.Look.NIGHT, "always night (§4)")
	t.check(Array(GodNight.rite_for(s).keys()).has("stage") and not GodNight.rite_for(s).has("shards"), "the row has a stage and no shards")


static func _bank(t) -> void:
	var s := Rite._slot()
	var won := GodNight.bank(s, "cube_t1", PackedStringArray(), {"won": true, "rite": {"growth": 100}})
	t.check(s.tier == 2 and won.points == GodSlot.AWAKEN_POINTS and s.gifts == PackedStringArray([RiteBook.WATCHFUL_BELL]) and won.notice_change == 0,
		"win pays as today")
	t.check(won.rite.growth == 100 and won.rite.stage == "Sapling" and won.believers == 0 and won.faith == 0, "and pays no believers or Faith (%s)" % [won.rite])
	var s2 := Rite._slot()
	var lost := GodNight.bank(s2, "cube_t1", PackedStringArray(), {"won": false, "rite": {"growth": 63}})
	t.check(s2.tier == 1 and s2.capped() and lost.notice_change == GodNight.NOTICE_LOST_RITE and lost.rite.growth == 63, "loss pays as today")
	var s3 := Rite._slot()
	s3.in_night = "cube_t1"
	var f := GodNight.forfeit(s3)
	t.check(f.rite.id == "cube_t1" and not f.rite.won and f.rite.growth == 0 and s3.notice == 25, "abandoned in Plan or Fight is a lost rite")


static func _retired(t) -> void:
	t.check(not RiteBook.has("first_taste") and MissionBook.rite_missions().map(func(m: MissionDef) -> String: return m.id) == ["cube_t1"], "the town rite is gone")
	var classes := ProjectSettings.get_global_class_list()
	t.check(not classes.any(func(c: Dictionary) -> bool: return String(c["class"]) in ["RiteDirector", "FirstTasteDirector", "RiteFlameObjective"]),
		"its classes are gone")
	var p := Person.new()
	t.check(not ("chained" in p), "Chain of the Forgotten: no Person.chained")
	p.free()
	t.check(not Mission.new().has_method("chains") and not Mission.new().has_method("chain_pressed") and not Hud.new().has_method("chain_rect"),
		"no chain key, aim or plate")
	t.check(MissionHints.line("cube_t1", "") == "Raise gate stones (1-4), then press Enter. Stop the inquisitor (red) before he lights the Lantern stone.",
		"the Cube's hint")
	var steps := PackedStringArray()
	for st: Dictionary in MissionSteps.STEPS["cube_t1"]:
		steps.append(String(st.t))
	t.check(steps == PackedStringArray(["Shape the maze", "Stop the inquisitor", "Keep the believers chanting"]), "the Cube's steps are verbs (%s)" % [steps])


static func _prepare(t) -> void:
	var god := Rite._slot()
	var prep := PrepareScreen.new()
	prep.god = god
	prep.setup(GodNight.def_for(god, RiteBook.SAPLING), PackedStringArray())
	var labels := []
	for row: Array in prep.brief_rows():
		labels.append(row[0])
	t.check(labels == ["RITE", "WIN", "LOSE", "IF WON", "IF LOST"], "Prepare's rite rows, no CHAIN (%s)" % [labels])
	var rows := prep.brief_rows()
	t.check(String(rows[0][1]) == "The Sapling" and String(rows[1][1]) == "Grow the Sapling before dawn" and String(rows[2][1]) == "Dawn comes before the Sapling ripens.",
		"RITE, WIN and LOSE are the Cube's (%s)" % [rows])
	prep.free()


static func _results(t) -> void:
	t.check(ResultsScreen.title_for(true, "ripened") == "THE TREE IS CONSUMED", "the win's title")
	var s := Rite._slot()
	var lost := GodNight.bank(s, "cube_t1", PackedStringArray(), {"won": false, "reason": "dawn", "rite": {"growth": 63}})
	var lines := ResultsScreen.god_lines({"god": lost, "won": false})
	t.check(lines.has("The Sapling grew to 63%") and lines.has("The god is still capped. Awaken again when ready.")
		and lines.find("The Sapling grew to 63%") < lines.find("The god is still capped. Awaken again when ready."), "the lost line (%s)" % [lines])


## Carried item (a): the Cube's results carry no citizens-killed line and nothing in the god's bank counts its dead.
static func _unscored(t) -> void:
	var s := CD._world()
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	crowd.killed_citizens += 7  # believers killed by the god's powers, or a stuck walker's &"gone" removal
	var res := rules.result()
	t.check(not rules.mission.scored and not res.has("lines") and not res.has("score") and res.rite.id == "cube_t1",
		"the Cube is unscored: no Citizens killed line, no score (%s)" % [res.keys()])
	var god := Rite._slot()
	god.faith = 5
	var banked := GodNight.bank(god, "cube_t1", PackedStringArray(), {"won": true, "rite": res.rite, "killed": 7})
	t.check(god.faith == 5 and banked.believers == 0 and banked.faith == 0, "nothing in the save counts the Cube's dead (faith %d)" % god.faith)
	CD._done(s)


static func _hud_world() -> Dictionary:
	var s := CD._world()
	var aim := Targeting.new().setup(s.rules, s.crowd)
	var hud := Hud.new().setup(s.rules, s.crowd, s.town, aim)
	s["aim"] = aim
	s["hud"] = hud
	return s


static func _hud_done(s: Dictionary) -> void:
	(s.hud as Hud).free()
	(s.aim as Targeting).free()
	CD._done(s)


static func _win_plate(t) -> void:
	var s := _hud_world()
	var hud: Hud = s.hud
	t.check(is_equal_approx(hud.rise_scale(), 1.0), "the ascent's column is drawn at scale 1")
	hud.rise(Vector2(1.0, 2.0), Mission.RITE_RISE)
	t.check(is_equal_approx(hud.rise_scale(), 2.0) and hud.rising(), "a rite's column is twice as wide (%s)" % hud.rise_scale())
	hud.rise(Vector2(1.0, 2.0))
	t.check(is_equal_approx(hud.rise_scale(), 1.0), "the next ascent is the plain one again")
	t.check(hud.stack_rect().has_area() and not hud.rite_plate_up() and not hud.rite_plate_rect().has_area(), "before the win: the stack is up and no win plate")
	var before := hud._signature()
	var lines := RiteBook.plate_lines(RiteBook.SAPLING)
	t.check(lines.size() == 3 and lines[0] == "AWAKENED - OMEN" and lines[1] == "+2 ability points", "the win plate's lines (%s)" % [lines])
	hud.show_rite_plate(lines)
	var r := hud.rite_plate_rect()
	t.check(hud.rite_plate_up() and r.position.y == Hud.RITE_PLATE_TOP and r.size.y == Hud.RITE_PLATE_H and absf(r.get_center().x - 320.0) <= 1.0
		and Rect2(0.0, 0.0, 640.0, 360.0).encloses(r), "the plate is centred, 80 tall, inside the screen (%s)" % r)
	var bar := Rect2(0.0, Hud.BANNER_TOP, 640.0, Hud.BANNER_H)
	var cael := Rect2(0.0, Hud.SUBTITLE_TOP, 640.0, Hud.SUBTITLE_H)
	t.check(not r.intersects(bar) and not r.intersects(cael), "the plate covers neither the banner's bar nor Cael's line")
	t.check(not hud.stack_rect().has_area() and not hud.events_rect(640.0).has_area(), "and it replaces the stack and the strip")
	t.check(hud._signature() != before, "showing it redraws the HUD")
	_hud_done(s)


static func _win_ending(t) -> void:
	var s := _hud_world()
	var m := Mission.new()
	m._bf = Battlefield.new()
	m._bf.hud_layer = CanvasLayer.new()
	m._rules = s.rules
	m._aim = s.aim
	m._hud = s.hud
	var hud: Hud = s.hud
	var rules: Rules = s.rules
	t.check(not m._rite_won(), "a rite not yet won is not")
	m._show_rite_win()
	t.check(hud.rite_plate_up() and hud.rising() and is_equal_approx(hud.rise_scale(), Mission.RITE_RISE), "the win shows the plate and a column twice as wide")
	t.check(hud._rite_lines == RiteBook.plate_lines(RiteBook.SAPLING), "with RiteBook's lines (%s)" % [hud._rite_lines])
	rules.won = true
	t.check(m._rite_won(), "won, and a rite: the ending is the rite's (the director's rite_id)")
	var d: MissionDirector = rules.director
	rules.director = null
	t.check(not m._rite_won(), "won off a rite: the ordinary ending")
	rules.director = d
	m._bf.hud_layer.free()
	m._bf.free()
	m.free()
	_hud_done(s)


## Task 11 (spec §9): --play=cube_t1 opens the chamber at Tier 1 on test files; the DEV tab's card is checked in test_board_test_mode.
static func _play(t) -> void:
	t.check(Game.play_id("cube_t1", "") == "cube_t1" and Game.play_tier("cube_t1") == 1, "--play opens the chamber at Tier 1")
	var args := PackedStringArray(["--play=cube_t1"])
	t.check(Game.file_branch(args) == "play" and String(Game.play_files(args).save).begins_with("user://test_"), "on test files, never kak_save.cfg")
	t.check(Game.play_id("nonsense", "") == "" and Game.play_id("warning", "") == "warning", "other ids are as they were")
	t.check(Game.CUBE_SHOWS == ["cube-plan", "cube-fight"], "the two photographs")


## Task 11 fix I1: the HUD's task line follows the night: Plan shapes the maze, a party in the maze or a lit stone says stop the inquisitor, and
## between parties the believers chant. Real directors (CD._world), the phase MissionSteps reads.
static func _steps(t) -> void:
	var list := MissionSteps.steps("cube_t1")
	t.check(list.size() == 3 and MissionSteps.index_for(list, "plan") == 0 and MissionSteps.index_for(list, "stop") == 1
		and MissionSteps.index_for(list, "") == 2, "the three steps sit on plan, stop and the default")
	var s := CD._world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	t.check(MissionSteps.line(rules) == "Shape the maze" and d.hint_phase() == "plan", "Plan: Shape the maze (%s)" % MissionSteps.line(rules))
	d.begin()
	t.check(d.party() != null and MissionSteps.line(rules) == "Stop the inquisitor", "a party in the maze: Stop the inquisitor (%s)" % MissionSteps.line(rules))
	d._force_lit(true)
	t.check(MissionSteps.line(rules) == "Stop the inquisitor", "the stone lit: Stop the inquisitor")
	CD._done(s)
	var q := CD._world()
	var dq: CubeDirector = q.d
	dq.quiet = true
	dq.begin()
	t.check(dq.party() == null and dq.hint_phase() == "" and MissionSteps.line(q.rules) == "Keep the believers chanting",
		"between parties: Keep the believers chanting (%s)" % MissionSteps.line(q.rules))
	dq._force_lit(true)
	t.check(MissionSteps.line(q.rules) == "Stop the inquisitor", "a lit stone alone: Stop the inquisitor")
	CD._done(q)
	t.check(dq.hint_phases().has("plan") and dq.hint_phases().has("stop"), "both phases are declared")


## A Game node on the play files, with everything _ready()'s play branch sets (game.gd): save_path, settings_path = PLAY_SETTINGS (a copy of the
## settings seeded there), god_base, no god files. All of it is set before add_child(), so _ready() itself never reads a player file into a path
## it later writes; the test process has no --play argument, so the branch cannot set them.
static func _play_game(t, args: PackedStringArray) -> Game:
	var files := Game.play_files(args)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(String(files.save)))  # test_play.cfg fresh
	var g := Game.new()
	g.save_path = String(files.save)
	g.god_base = String(files.god)
	Game.seed_play_settings()
	g.settings_path = String(files.settings)
	# _remove_gods() deletes the god save files under god_base: only ever the test files (a hard guard, never the player's own).
	assert(String(files.god).begins_with("user://test_"))
	if String(files.god).begins_with("user://test_"):
		g._remove_gods()
	t.root.add_child(g)
	await t.process_frame  # its _ready() (the title) runs once the tree is live
	return g


## Task 11 fix I2: --play=cube_t1 through Game's own entry, _play_begin -> _play_start -> go_to(MISSION) -> _build_mission, on the play files:
## the resets, the test save, then a CubeDirector in its Plan at the chamber's 360 s; and with no --god the god select opens (no night yet).
## The player's kak_save.cfg and kak_settings.cfg (bytes and modified times) are what they were once both Games are freed.
static func _play_night(t) -> void:
	City.use(&"aldermere")
	var real := {}
	for path: String in [SaveFile.PATH, Settings.PATH]:
		real[path] = [FileAccess.get_file_as_bytes(path), FileAccess.get_modified_time(path)]
	var args := PackedStringArray(["--play=cube_t1", "--god=ruin"])
	var files := Game.play_files(args)
	t.check(Game.file_branch(args) == "play" and String(files.save).begins_with("user://test_") and String(files.god).begins_with("user://test_")
		and String(files.settings).begins_with("user://test_"), "the play run is on test files")
	var g: Game = await _play_game(t, args)
	t.check(g.save_path.begins_with("user://test_") and g.settings_path.begins_with("user://test_") and g.god_base.begins_with("user://test_"),
		"the Game's save, settings and god files are test files (%s, %s, %s)" % [g.save_path, g.settings_path, g.god_base])
	g._in_campaign = true  # a stale state the start must clear
	g._in_endless = true
	g.levels = {"x": 1}
	g._play_begin(args)
	t.check(g._play_id == "cube_t1" and g._play_type == "ruin" and g.mission_id == "cube_t1", "_play_begin: the rite's id and the god's type (%s, %s)" % [g._play_id, g._play_type])
	t.check(g.god == null and g.levels.is_empty() and not g._in_campaign and not g._in_endless, "_play_start: no god, no levels, no campaign, no Endless")
	t.check(g.screen == Game.Screen.MISSION and g.save_path.begins_with("user://test_"), "straight into the night, the save path a test file (%s)" % g.save_path)
	t.check(Array(g.loadout) == Array(GodTree.keys_for("ruin", 1)), "the god's Tier 1 keys are the loadout")
	var m: Mission = g._mission
	t.check(m != null, "the night is built from the rite's def")
	if m != null:
		for _i in 600:
			if m._rules != null:
				break
			await t.process_frame
		var r: Rules = m._rules
		t.check(r != null and r.director is CubeDirector and (r.director as CubeDirector).phase == CubeDirector.Phase.PLAN and is_equal_approx(r.time_left, 360.0),
			"--play=cube_t1: a CubeDirector in its Plan at 360 s (%s)" % [str(r.director) if r != null else "no rules"])
	g.queue_free()
	await t.process_frame
	var h: Game = await _play_game(t, PackedStringArray(["--play=cube_t1"]))
	h._play_begin(PackedStringArray(["--play=cube_t1"]))
	t.check(h._play_id == "cube_t1" and h.screen == Game.Screen.GOD_SELECT and h._mission == null, "without --god the god select opens first (screen %d)" % h.screen)
	h.queue_free()
	await t.process_frame
	for path: String in real:
		t.check(FileAccess.get_file_as_bytes(path) == real[path][0] and FileAccess.get_modified_time(path) == real[path][1],
			"%s is untouched (bytes and modified time)" % path)
	City.use(&"aldermere")

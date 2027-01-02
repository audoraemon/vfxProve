extends SceneTree
## Runs one part of tests/run_all.gd's SUITES (`-- --part=N --of=M`: suites N, N+M, N+2M, ...), so tools/dev/run_suite_parallel.sh can run the whole
## suite as M Godot processes at once. Prints "part=N/M suites=S checks=C failures=F"; exits 1 on any failure.

const ALL := preload("res://tests/run_all.gd")
const ScriptErrorLog := preload("res://tests/script_error_log.gd")

var failures := 0
var checks := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)


func near(a: float, b: float, eps: float, msg: String) -> void:
	check(absf(a - b) <= eps, "%s (got %f expected %f)" % [msg, a, b])


## Aldermere's world before each suite (v0.12, C3): the active city and the crowd's two process-wide statics a capital suite sets.
func _reset_world() -> void:
	City.use(&"aldermere")
	City._extra.clear()  # a fixture town a failed suite never unregistered
	Person.frame_no = -1
	Person.frame_base = Engine.get_process_frames()  # a suite that awaited frames moved the engine's count: each suite steps its people as it does alone
	Person.offscreen_every = Person.OFFSCREEN_EVERY
	Person.view = Rect2()  # a suite that ran a real Battlefield and awaited frames left the camera rect set (Battlefield._process): every later suite then had its people off screen and LOD-skipped
	Structure.view = Rect2()
	GodTree.dev_fill = false  # god P1: the dev fill is on only inside a test that turns it on
	GodTree.use_table({})  # Tier 1 fill: a test of an empty tree sets its own
	SpriteView.window_boost = 0.0
	SpriteView.look_params = {}
	Structure.cast_shadows = true  # a town look's statics (v0.12 lighting): a suite that leaked a DAY or NIGHT town must not reach the next
	Structure.lamp_glow = true
	Structure.steady_light = false
	AnimalPack.enabled = false  # the suite and its checksums run without the town's animals; test_animals turns them on
	Children.enabled = false  # nor its children; test_children turns them on
	TownTalk.enabled = false  # nor its talk; test_town_talk steps its own
	TownTalk.forced = false
	ElbowRoom.forced = false
	TownTalk.open_all = false
	Settings.live_talk = true
	Settings.live_moments = false  # a suite that ran a real Game applied the options (Great moments on): test_war_scenes then failed by its place in the list
	Settings.live_zoom_out = Settings.ZOOM_OUT_NEAR
	TownLook.active = Town.Look.CURRENT
	TownRelief.enabled = true
	Town._look_owner = 0
	Tips.reset()  # the tutorial's statics (live node, seen cache, hooks): a suite that made a Tips must not leak it


func _initialize() -> void:
	var part := 1
	var of := 1
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
		if a.begins_with("--part="):
			part = int(a.substr(7))
		elif a.begins_with("--of="):
			of = int(a.substr(5))
	var suites: Array = ALL.SUITES
	var mine: Array = []
	for i in range(part - 1, suites.size(), of):  # every M-th suite from the N-th: the long suites stand side by side in SUITES (the Crusade's), so a slice gave one part most of them
		mine.append(suites[i])
	if only != "":
		mine = suites.filter(func(path: String) -> bool: return path.contains(only))  # `--only=name`: just those suites
	var errors := ScriptErrorLog.new()
	OS.add_logger(errors)  # a GDScript runtime error only aborts its own function: the suite goes on, so count them
	for path in mine:
		var suite: GDScript = load(path)
		if suite == null or not suite.can_instantiate():
			check(false, "suite failed to load: %s" % path)
			continue
		Hud.reset_session()  # v0.11.1: no suite depends on the display state an earlier one left in this process
		_reset_world()
		var before := checks
		errors.take()  # an error between suites is not this suite's
		# A suite may be a coroutine (await t.process_frame): the tree is only live after the first frame.
		await suite.run(self)
		if checks == before:
			check(false, "suite ran no checks (runtime error?): %s" % path)
		var seen: Array = errors.take()
		if seen[0] > 0:  # (no check when clean: the suite's check count stays its own)
			check(false, "suite hit %d runtime error(s), the rest of each erroring function was skipped: %s -- first: %s" % [seen[0], path, seen[1]])
		# v0.12 (ruling C3): a suite that switched the city puts Aldermere back; one that did not is a failure, named.
		check(City.current().id() == &"aldermere", "suite left a city active: %s (%s)" % [path, City.current().id()])
	OS.remove_logger(errors)
	print("part=%d/%d suites=%d checks=%d failures=%d" % [part, of, mine.size(), checks, failures])
	quit(1 if failures > 0 else 0)

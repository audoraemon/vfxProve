extends SceneTree
## Dev stories for Mission Talk: plays The Trial with the talk on, does fixed things by the clock, keeps the camera on whoever speaks, and prints
## every line said out loud with what was true at that moment. With --out it also saves a picture of each line.
## Usage: godot --headless --fixed-fps 30 --path . -s tools/dev/mission_talk_shots.gd -- --talk --story=nothing[,platform,...]
##   godot --path . -s tools/dev/mission_talk_shots.gd -- --talk --window=1280x720 --story=nothing --out=captures/mt [--zoom=0.85]
## Stories: the keys of STORIES; "all" is every one of them; "wish:<id>:granted" and "wish:<id>:failed" play a night with that wish forced and
## its deed done at 0:26; "wishes" is all of those. --look=day|night chooses the light. --whole never jumps the first minutes.
## --cost prints the microseconds a frame of the missions' talk, the town's talk and their picture takes over each story.
## --ab=12 (with --disable-vsync before the "--"): from 2:05 of the night, frame time and draw calls with all talk and with none, in that many
## pairs of one second each, in one run, so that other work on the computer weighs on both alike. --calls (with --ab): first the draw
## calls the layer alone adds, only its `visible` changed. --pan: the camera sways PAN_REACH px left and right, PAN_TURN seconds a sweep.
## --calls without --ab: the same measure after every CALLS_EVERY lines said, so over a whole night (the words' glyph cache fills).
## Uses no save file.

## Story -> [[clock, what is done], ...]; "end" ends the story before the night does. The night of a story whose first act is late is jumped forward
## to JUMP_TO at 0:07, before anything of it has begun.
const JUMP_TO := 68.0
const STORIES := {
	"nothing": [],
	"accuser_early": [[40.0, "kill_accuser"], [125.0, "end"]],
	"accuser_late": [[104.0, "kill_accuser"], [185.0, "end"]],
	"accuser_gone": [[95.0, "lift_accuser"], [150.0, "end"]],
	"platform": [[80.0, "platform"], [170.0, "platform"]],
	"thrown": [[182.0, "platform"]],
	"scatter": [[150.0, "scatter"], [205.0, "end"]],
	"freed": [[187.0, "kill_guards"], [212.0, "end"]],
	"stopped": [[218.0, "kill_magistrate"], [265.0, "end"]],
	"stuck": [[200.0, "platform"]],
	"won_cell": [[40.0, "kill_accuser"], [96.0, "kill_accuser"], [130.0, "scatter"], [165.0, "scatter"]],
	"won_square": [[40.0, "kill_accuser"], [105.0, "kill_accuser"], [201.0, "platform"]],
	"hesta_dead": [[195.0, "kill_hesta"]],
	"cell_falls": [[88.0, "look_cell"], [90.0, "cell_falls"], [110.0, "end"]],
	"known": [[125.0, "known"], [150.0, "end"]],
	"known_square": [[192.0, "known"]],
	"judge_dead": [[176.0, "kill_magistrate"], [212.0, "end"]],
}
const WISHES := ["moneylender", "watchtower", "tax_collector", "child", "brother", "sign", "bailiff", "neighbours", "bully", "pressed", "lamb_shelter",
	"lamb_merciful", "unheard_omen", "sacred_mercy", "peaceful_streets", "unseen_famine"]
const NO_FAILED := ["moneylender", "watchtower", "sign"]
## The wishes that somebody walks for once the player has touched them.
const ENGAGED := ["child", "bailiff", "pressed"]
const TrialTest := preload("res://tests/test_trial.gd")
const CALLS_EVERY := 5
const PAN_REACH := 200.0
const PAN_TURN := 2.0
const DEED_AT := 26.0
const WISH_ENDS := 42.0

var _m: Mission
var _out := ""
var _zoom := 0.85
var _said := 0
var _shots := 0
var _late: Array = []  # [clock, kind, who]: signs the log hears a moment after the deaths they explain
var _eye := Vector2.INF  # the ground point the camera is held on, or INF: it follows the talk
var _wish_night := false
var _us := {}  # with --cost: the part of the talk -> its microseconds, a number a frame


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.get_slice("=", 1)
	return fallback


func _init() -> void:
	UiScale.install(self)
	var size := UiScale.window_arg(OS.get_cmdline_user_args())
	if size != Vector2i.ZERO:
		DisplayServer.window_set_size(size)
		get_root().size = size
	_out = _arg("--out", "")
	_zoom = float(_arg("--zoom", "0.85"))
	TownTalk.enabled = true
	TownTalk.forced = true
	for f in 10:
		await process_frame
	City.use(&"aldermere")
	_m = load("res://scenes/mission.tscn").instantiate()
	_m.autostart = false
	_m.mission_id = MissionBook.TRIAL
	_m.city = &"aldermere"
	_m.board = true
	if _arg("--look", "") != "":
		_m.look_override = Town.Look.NIGHT if _arg("--look", "") == "night" else Town.Look.DAY
	WorldView.add_hosted(get_root(), _m)
	if not _m.is_prewarmed:
		await _m.prewarmed
	var asked: Array = []
	for story in _arg("--story", "nothing").split(",", false):
		if story == "all":
			asked.append_array(STORIES.keys())
		elif story == "wishes":
			for id: String in WISHES:
				asked.append("wish:%s:granted" % id)
				if not id in NO_FAILED:
					asked.append("wish:%s:failed" % id)
		else:
			asked.append(story)
	var number := int(_arg("--seed", "7"))
	for story: String in asked:
		await _play(story, number)
		number += 1
	quit()


func _play(story: String, seed_value: int) -> void:
	var wish_id := story.get_slice(":", 1) if story.begins_with("wish:") else ""
	var acts: Array = [] if wish_id != "" else (STORIES[story] as Array).duplicate()
	_m.forced_mission_wishes.clear()
	if wish_id != "":
		_m.forced_mission_wishes.append(WishPool.find(wish_id))
		if story.get_slice(":", 2) == "granted" and wish_id in ENGAGED:
			acts.append([14.0, "engage"])
		acts.append([DEED_AT, story.get_slice(":", 2)])
	_m.start(PackedStringArray(["ember", "smite", "tsunami", "nova"]), seed_value)
	while not _m.started() or _m.in_intro():
		_m.skip_intro()
		await process_frame
	var talk := _m._mission_talk
	talk.keep_log = true
	_said = 0
	_us.clear()
	_late.clear()
	_wish_night = wish_id != ""
	_eye = Vector2.INF
	var cost := "--cost" in OS.get_cmdline_user_args()
	var pairs := int(_arg("--ab", "0"))
	if cost:
		for n: Node in [talk, _m._talk, _m._talk_layer]:
			n.set_process(false)
	var last := Time.get_ticks_usec()
	var longest := 0.0
	var stop := false
	print("STORY %s light=%s wishes=%s" % [story, "night" if talk._night else "day",
		_m.descent().wishes.map(func(w: Wish) -> String: return w.def.id) if _m.descent() != null else []])
	_m._bf.camera.zoom_to(_zoom)
	var quiet_at := 0.0
	var jump := wish_id == "" and (acts.is_empty() or float(acts[0][0]) > JUMP_TO + 20.0) and not "--whole" in OS.get_cmdline_user_args()
	var ending := 0.0
	while true:
		await process_frame
		if _m._mission_talk == null:
			break
		_look()
		if cost:
			_step_by_hand((Time.get_ticks_usec() - last) / 1000000.0 if DisplayServer.get_name() != "headless" else 1.0 / 30.0)
			last = Time.get_ticks_usec()
		var c := _clock()
		if pairs > 0 and c >= 125.0:
			await _compare(pairs)
			break
		if jump and c >= 7.0:
			jump = false
			_jump()
			c = _clock()
			quiet_at = c
		while not _late.is_empty() and c >= float(_late[0][0]):
			var sign: Array = _late.pop_front()
			if is_instance_valid(sign[2]):
				TrialTest._cause(_m._director as TrialDirector, sign[1], [sign[2]])
		while not acts.is_empty() and c >= float(acts[0][0]) and not _m._ending:
			var what: String = acts.pop_front()[1]
			print("  ACT %s %s" % [_time(c), what])
			if what == "end":
				stop = true
			else:
				_do(what)
		if stop:
			break
		if talk.loud != null:
			longest = maxf(longest, c - quiet_at)
			quiet_at = c
		while _said < talk.log.size():
			await _line(talk.log[_said], c)
			_said += 1
			if pairs == 0 and _said % CALLS_EVERY == 0 and "--calls" in OS.get_cmdline_user_args():
				for i in 14:
					await process_frame
					_look()
				await _layer_calls()
		if _m._ending:
			ending += 1.0
			if ending > 130.0:
				break
		elif wish_id != "" and c >= WISH_ENDS:
			if (_m.descent().wishes[0] as Wish).held() and not _m._rules.finished:
				_win()  # a keep wish is granted by the ascent alone
				continue
			break
		elif c > 335.0:
			break
	print("  END %s said=%d longest silence=%.0f s %s" % [_time(_clock()), _said, longest, _m._director.report() if _m._director is TrialDirector else ""])
	for part: String in _us:
		print("  COST %s %s" % [part, _spread(_us[part])])
	if "--marks" in OS.get_cmdline_user_args():
		print("  QUIET %s" % [talk.quiet.map(func(s: MissionTalk.Scene) -> String: return "%s: %s" % [s.roles[0], s.row.say[0][1]]) if is_instance_valid(talk) else []])


## One frame of the talk, each part timed.
func _step_by_hand(delta: float) -> void:
	var parts := {"mission": _m._mission_talk, "town": _m._talk, "picture": _m._talk_layer}
	for part: String in parts:
		if not is_instance_valid(parts[part]):
			continue
		var from := Time.get_ticks_usec()
		parts[part]._process(delta)
		if not _us.has(part):
			_us[part] = []
		_us[part].append(Time.get_ticks_usec() - from)


static func _spread(us: Array) -> String:
	var sum := 0
	for one: int in us:
		sum += one
	us.sort()
	return "frames=%d mean=%.0f p99=%d worst=%d us" % [us.size(), float(sum) / us.size(), us[int(us.size() * 0.99)], us[-1]]


## Frame time and draw calls with all talk (side 1) and with none (side 0), taken in turns.
func _compare(pairs: int) -> void:
	_m._bf.sim_zoom = 0.0  # the views count what the camera shows, as in the bench
	var ms := [0.0, 0.0]
	var calls := [0.0, 0.0]
	var gaps: Array[float] = []
	var shown := 0.0
	if "--calls" in OS.get_cmdline_user_args():
		await _layer_calls()
	for i in pairs:
		var pair := [0.0, 0.0]
		for side: int in ([1, 0] if i % 2 == 0 else [0, 1]):
			for n: Node in [_m._mission_talk, _m._talk, _m._talk_layer]:
				n.set_process(side == 1)
			_m._talk_layer.visible = side == 1
			for f in 10:
				await process_frame
			var from := Time.get_ticks_usec()
			var frames := 0
			var drawn := 0
			while Time.get_ticks_usec() - from < 1000000:
				if "--pan" in OS.get_cmdline_user_args():
					_look()
				await process_frame
				frames += 1
				drawn += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			pair[side] = float(Time.get_ticks_usec() - from) / 1000.0 / frames
			ms[side] += pair[side] / pairs
			calls[side] += float(drawn) / frames / pairs
			if side == 1:
				shown += float(_m._talk_layer.drawn().size()) / pairs
		gaps.append(pair[1] - pair[0])
	var mean: float = ms[1] - ms[0]
	var spread := 0.0
	for g in gaps:
		spread += (g - mean) * (g - mean)
	print("  AB zoom=%.2f off=%.3f ms on=%.3f ms gap=%.3f ms +-%.3f fps %.1f -> %.1f draw calls %.1f -> %.1f marks and bubbles=%.1f" % [_zoom, ms[0], ms[1], mean,
		sqrt(spread / maxf(pairs - 1, 1) / pairs), 1000.0 / ms[0], 1000.0 / ms[1], calls[0], calls[1], shown])


## The draw calls the talk layer adds: ten frames with it and ten without, twenty times, only its `visible` changed, the
## night stopped so that nothing else moves the number.
func _layer_calls() -> void:
	var held := Engine.time_scale
	paused = true
	Engine.time_scale = 0.0
	var calls := [0.0, 0.0]
	var shown := 0.0
	var words := 0.0
	for i in 20:
		for side: int in [1, 0]:
			_m._talk_layer.visible = side == 1
			for f in 3:
				await process_frame
			for f in 10:
				await process_frame
				calls[side] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) / 200.0
		var drawn: Array = _m._talk_layer.drawn()
		shown += drawn.size() / 20.0
		words += drawn.filter(func(d: TalkLayer.Item) -> bool: return d.kind != TalkLayer.MARK).size() / 20.0
	_m._talk_layer.visible = true
	paused = false
	Engine.time_scale = held
	print("  CALLS %s layer hidden %.1f shown %.1f: it adds %.1f (marks and bubbles=%.1f, bubbles=%.1f)" % [_time(_clock()), calls[0], calls[1], calls[1] - calls[0],
		shown, words])


func _jump() -> void:
	var d := _m._director as TrialDirector
	_m._rules.time_left -= JUMP_TO - d.timeline._elapsed
	d.timeline._elapsed = JUMP_TO
	d._work = maxf(d._work, minf(JUMP_TO, d._work_need))


func _clock() -> float:
	return (_m._director as TrialDirector).clock()


static func _time(c: float) -> String:
	return "%d:%02d" % [int(c) / 60, int(c) % 60]


## The camera on the one who speaks, else on one who has something to say, else on the platform. A wish's night stays with that wish's people.
func _look() -> void:
	var talk := _m._mission_talk
	var d := _m._director as TrialDirector
	var at := Iso.ground_to_screen(d.platform_at)
	if _wish_night and MissionDirector._alive(_m.descent().wishes[0].wisher):
		at = (_m.descent().wishes[0].wisher as Person).position
	if talk.loud != null and (not _wish_night or talk.loud.source == 1):
		var s: MissionTalk.Scene = talk.loud
		var i: int = s.by.back() if not s.by.is_empty() else 0
		if s.places[i] != Vector2.INF:
			at = Iso.ground_to_screen(s.places[i])
		elif is_instance_valid(s.people[i]):
			at = (s.people[i] as Person).position
	else:
		var best: MissionTalk.Scene = null
		for source: int in talk._ready_scenes:
			if _wish_night and source != 1:
				continue
			for s: MissionTalk.Scene in talk._ready_scenes[source]:
				if not talk._spent(s) and not talk._dropped(s) and talk._holds(s) and (best == null or s.urgency > best.urgency):
					best = s
		if best != null:
			at = Iso.ground_to_screen(best.places[0]) if best.places[0] != Vector2.INF else (best.people[0] as Person).position
	if _eye != Vector2.INF:
		at = Iso.ground_to_screen(_eye)
	if "--pan" in OS.get_cmdline_user_args():
		at.x += PAN_REACH * (pingpong(Time.get_ticks_msec() / 1000.0 / PAN_TURN, 1.0) * 2.0 - 1.0)
	_m._bf.camera.position = at
	_m._bf.camera.reset_smoothing()


func _line(entry: Array, c: float) -> void:
	var talk := _m._mission_talk
	var true_now := PackedStringArray()
	var cast := talk._casts.get(0) as TalkCast
	if cast != null:
		for moment: Variant in cast.now:
			if cast.now[moment] and not String(moment).begins_with("was_") and not String(moment).begins_with("after_"):
				true_now.append(moment)
	var wishes := PackedStringArray()
	if _m.descent() != null:
		for w: Wish in _m.descent().wishes:
			wishes.append("%s=%s" % [w.def.id, Objective.Status.keys()[w.status]])
	print("  SCENE %s %s %s: %s   [%s] %s" % [_time(c), entry[1], entry[2], entry[3], " ".join(true_now), " ".join(wishes)])
	if _out == "":
		return
	for i in 14:  # the bubble has come up
		await process_frame
		_look()
	await RenderingServer.frame_post_draw
	_shots += 1
	get_root().get_texture().get_image().save_png("%s_%03d_%s.png" % [_out, _shots, entry[1]])


## Kills him; the town's log notes a death nobody can explain, and then (_late) the sign that explains it, as after a power's own cast.
func _kill(p: Variant, key := &"fire") -> void:
	if is_instance_valid(p) and (p as Person).is_alive():
		_m._crowd._field.kill(p, key)
		_late.append([_clock() + 0.3, key, p])


func _fell(s: Structure) -> void:
	s.destroy(s.center() + Vector2(-3.0, -3.0), &"blast")
	_strike(s.center())
	TrialTest._cause(_m._director as TrialDirector, &"sky", [], [s])


## A loud blow is heard there, as a power's own cast makes it heard.
func _strike(at: Vector2) -> void:
	var points: Array[Vector2] = [at]
	_m._crowd.danger_landed.emit("smite", points, 1.0)


func _do(what: String) -> void:
	var d := _m._director as TrialDirector
	match what:
		"kill_accuser":
			_kill(d._slot(&"accuser").holder)
		"kill_magistrate":
			_kill(d._slot(&"magistrate").holder)
		"lift_accuser":
			(d._slot(&"accuser").holder as Person).ground_pos = preload("res://tests/clarity_kit.gd").outside_point(d.accuser_stand)  # set down outside the walls, as Skylift does
		"platform":
			_fell(d.platform)
		"scatter":
			for g in d.gathering.slice(0, 9):
				_kill(g, &"sky")
			_strike(d.platform_at)
		"kill_guards":
			for w in d.escorts:
				_kill(w)
		"kill_hesta":
			_kill(d.hesta)
		"look_cell":
			_eye = d.cell_door
		"cell_falls":
			for s in _m._bf.ctx.env.structures():
				if is_instance_valid(s) and s.role == "barracks":
					_fell(s)
		"known":
			_m._crowd.suspicion.known = true
		"engage":
			(_m.descent().wishes[0] as Wish).engage()
		"granted", "failed":
			_deed(_m.descent().wishes[0], what == "granted")


## Does what grants, or what fails, the wish; a kind with no quick deed has its status set, and says so.
func _deed(w: Wish, good: bool) -> void:
	if w is PressedWish:
		if good:
			_kill(w.soldier)
			_kill(w.mate)
		else:
			_kill(w.child)
	elif w is RescueWish:
		_kill(w.soldier if good else w.child)
	elif w is BailiffWish and good:
		_kill(w.bailiff)
	elif w is RuinWish:
		_fell(w.target)
	elif w is PunishWish and good:
		_kill(w.target)
	elif w is MercyWish:
		if good:
			_m._crowd.escape(w.target)
		else:
			_kill(w.target)
	elif w is FrightWish and not good:
		_kill(w.target)
	elif w is KeepPlaceWish and not good:
		_fell(w.target)
	elif w is KeepAliveWish and not good:
		_kill(w.group[0])
	elif w is MissionWish and w.def.keep and good:
		pass  # held until the ascent
	else:
		print("  (status set by hand)")
		w.status = Objective.Status.DONE if good else Objective.Status.FAILED


func _win() -> void:
	_m._rules._hold(_m._rules.objectives[0])  # the main objective done, the night held
	_m.ascend()
	if not _m._ending:
		print("  no ascent")
		_m._ending = true

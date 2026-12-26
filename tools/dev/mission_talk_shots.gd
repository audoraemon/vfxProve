extends SceneTree
## Dev stories for Mission Talk: plays The Trial with the talk on, does fixed things by the clock, keeps the camera on whoever speaks, and prints
## every line said out loud with what was true at that moment. With --out it also saves a picture of each line.
## Usage: godot --headless --fixed-fps 30 --path . -s tools/dev/mission_talk_shots.gd -- --talk --story=nothing[,platform,...]
##   godot --path . -s tools/dev/mission_talk_shots.gd -- --talk --window=1280x720 --story=nothing --out=captures/mt [--zoom=0.85]
## Stories: the keys of STORIES; "all" is every one of them; "wish:<id>:granted" and "wish:<id>:failed" play a night with that wish forced and
## its deed done at WISH_DEED; "wishes" is all of the first sixteen's. --wish=<id> --end=good|bad is one such night for any wish, played
## on the wish's own mission (the town wishes on The Trial): the opening, the middle (what makes its `act`, then half the night gone)
## and the end. Only the wishes speak on it: the mission's own scenes would leave theirs no turn. --look=day|night chooses the light. --whole never jumps the first minutes.
## --mission=<id> [--city=capital] [--until=120] plays the first seconds of another mission with nothing done, for --cost and the pictures.
## --cost prints the microseconds a frame of the missions' talk, the town's talk and their picture takes over each story.
## --ab=12 (with --disable-vsync before the "--"): from 2:05 of the night, frame time and draw calls with all talk and with none, in that many
## pairs of one second each, in one run, so that other work on the computer weighs on both alike. --calls (with --ab): first the draw
## calls the layer alone adds, only its `visible` changed. --pan: the camera sways PAN_REACH px left and right, PAN_TURN seconds a sweep.
## --calls without --ab: the same measure after every CALLS_EVERY lines said, so over a whole night (the words' glyph cache fills).
## --room prints how long the words of each line were on the screen (they fold into a mark where no place is free of the tags).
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
## The wishes only the death of the one who prays fails.
const PRAYER_ONLY := ["barn", "rival_miller"]
## The wishes that somebody walks for once the player has touched them.
const ENGAGED := ["child", "bailiff", "pressed", "heretic"]
const TrialTest := preload("res://tests/test_trial.gd")
const TalkWatch := preload("res://tools/dev/talk_watch.gd")
const CALLS_EVERY := 5
const PAN_REACH := 200.0
const PAN_TURN := 2.0
## A wish's night: what makes its `act`, half the night gone, its deed, the end.
const WISH_ACT := 16.0
const WISH_HALF := 24.0
const WISH_DEED := 36.0
const MARCH_DEED := 28.0  # the press gang's: before the march is over
const WISH_ENDS := 54.0

var _m: Mission
var _watch: TalkWatch
var _out := ""
var _zoom := 0.85
var _said := 0
var _shots := 0
var _late: Array = []  # [clock, kind, who]: signs the log hears a moment after the deaths they explain
var _eye := Vector2.INF  # the ground point the camera is held on, or INF: it follows the talk
var _wish_night := false
var _asked := false  # a wish's night: the camera is on its people alone
var _until := WISH_ENDS  # the last second of a wish's night, or of a night with --mission
var _wishes_alone := false  # --wish: the mission's rows are left out
var _total := 0.0  # the night's seconds at its start
var _seconds := 0.0  # of a wish's night, since it began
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
	var city := StringName(_arg("--city", "aldermere"))
	City.use(city)
	var wish := _arg("--wish", "")
	var other := _arg("--mission", "")
	_wishes_alone = wish != ""
	var home := WishPool.find(wish).mission_id if wish != "" else ""
	_m = load("res://scenes/mission.tscn").instantiate()
	_m.autostart = false
	_m.mission_id = other if other != "" else MissionBook.TRIAL if home == "" else home
	_m.city = city
	_m.board = true
	if _arg("--look", "") != "":
		_m.look_override = Town.Look.NIGHT if _arg("--look", "") == "night" else Town.Look.DAY
	WorldView.add_hosted(get_root(), _m)
	if not _m.is_prewarmed:
		await _m.prewarmed
	var asked: Array = []
	if wish != "":
		asked.append("wish:%s:%s" % [wish, "granted" if _arg("--end", "good") == "good" else "failed"])
	for story in _arg("--story", "" if wish != "" else "nothing").split(",", false):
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
		if wish_id in ENGAGED:
			acts.append([14.0, "engage"])
		acts.append_array([[WISH_ACT, "middle"], [WISH_HALF, "half"], [MARCH_DEED if WishPool.find(wish_id).id in ["pressed", "heretic"] else WISH_DEED, story.get_slice(":", 2)]])
	_m.start(PackedStringArray(["ember", "smite", "tsunami", "nova"]), seed_value)
	while not _m.started() or _m.in_intro():
		_m.skip_intro()
		await process_frame
	var talk := _m._mission_talk
	if _wishes_alone:
		talk.rows = WishScenes.ROWS
	_total = _m._rules.time_left
	_watch = TalkWatch.new(_m)
	_said = 0
	_us.clear()
	_late.clear()
	_wish_night = wish_id != "" or not _m._director is TrialDirector
	_asked = wish_id != ""
	if _wish_night and not _asked:
		_until = float(_arg("--until", "120"))
	_eye = Vector2.INF
	_seconds = 0.0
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
	var jump := not _wish_night and (acts.is_empty() or float(acts[0][0]) > JUMP_TO + 20.0) and not "--whole" in OS.get_cmdline_user_args()
	var ending := 0.0
	while true:
		await process_frame
		if _m._mission_talk == null:
			break
		if _wish_night and not _m._ending:
			_seconds += root.get_process_delta_time()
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
		elif _wish_night and (c >= _until or _m._rules.finished):
			if wish_id != "" and (_m.descent().wishes[0] as Wish).held() and not _m._rules.finished:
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


## The Trial's own clock; on a wish's night the frames' (its half is jumped, and other missions have no one clock).
func _clock() -> float:
	if _wish_night:
		return _seconds
	return (_m._director as TrialDirector).clock()


static func _time(c: float) -> String:
	return TalkWatch.stamp(c)


## The camera on the one who speaks, else on one who has something to say, else on the platform. A wish's night stays with that wish's people.
func _look() -> void:
	var at := _m._bf.camera.position
	if _m._director is TrialDirector:
		at = Iso.ground_to_screen((_m._director as TrialDirector).platform_at)
	if _asked and MissionDirector._alive(_m.descent().wishes[0].wisher):
		at = (_m.descent().wishes[0].wisher as Person).position
	_m._bf.camera.position = at
	_watch.only = 1 if _asked else -1
	_watch.look()
	if _eye != Vector2.INF:
		_m._bf.camera.position = Iso.ground_to_screen(_eye)
	if "--pan" in OS.get_cmdline_user_args():
		_m._bf.camera.position.x += PAN_REACH * (pingpong(Time.get_ticks_msec() / 1000.0 / PAN_TURN, 1.0) * 2.0 - 1.0)
	_m._bf.camera.reset_smoothing()


func _line(entry: Array, c: float) -> void:
	var mine := ""
	if _wish_night and _m._mission_talk._casts.has(1):
		var cast: TalkCast = _m._mission_talk._casts[1]
		mine = " %s %s" % [cast.now.keys().filter(func(m: StringName) -> bool: return m in Wish.TALK_MOMENTS), cast.people.keys()]
	print("  %s%s   %s%s" % [_watch.scene_line(c, entry), TalkWatch._apart(_m._mission_talk.loud), _watch.truth(), mine])
	if "--room" in OS.get_cmdline_user_args():
		await _room(entry)
	if _out == "":
		return
	var up := Time.get_ticks_msec() + 500  # the bubble has come up
	while Time.get_ticks_msec() < up:
		await process_frame
		_look()
	await RenderingServer.frame_post_draw
	_shots += 1
	get_root().get_texture().get_image().save_png("%s_%03d_%s.png" % [_out, _shots, entry[1]])


## Prints how many of a line's frames had its words on the screen: a line whose words find no free place shows only its mark.
func _room(entry: Array) -> void:
	var s := _m._mission_talk.loud
	var line := s.line if s != null else -1
	var frames := 0
	var seen := 0
	while is_instance_valid(_m._mission_talk) and _m._mission_talk.loud == s and s != null and s.line == line and frames < 45:
		await process_frame
		_look()
		frames += 1
		if _m._talk_layer.drawn().any(func(d: TalkLayer.Item) -> bool: return d.kind == TalkLayer.BUBBLE and d.talk == s.get_instance_id()):
			seen += 1
	print("  ROOM %d of %d %s: %s" % [seen, frames, entry[2], entry[3]])


## Kills him; the town's log notes a death nobody can explain, and then (_late) the sign that explains it, as after a power's own cast.
func _kill(p: Variant, key := &"fire") -> void:
	if not _can(p, "kill"):
		return
	_m._crowd._field.kill(p, key)
	if _m._director is TrialDirector:
		_late.append([_clock() + 0.3, key, p])


func _fell(s: Structure) -> void:
	s.destroy(s.center() + Vector2(-3.0, -3.0), &"blast")
	_strike(s.center())
	if _m._director is TrialDirector:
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
		"middle":
			_middle(_m.descent().wishes[0])
		"half":
			_m._rules.time_left = minf(_m._rules.time_left, _total * 0.5)
		"granted", "failed":
			_deed(_m.descent().wishes[0], what == "granted")


## Whether `v` is still there for a deed; else one line says what cannot be done, and the night goes on.
func _can(v: Variant, what: String) -> bool:
	if MissionDirector._alive(v):
		return true
	print("  (cannot %s: gone)" % what)
	return false


## Does what makes the wish's `act`, where something does.
func _middle(w: Wish) -> void:
	var d: MissionDirector = _m._director
	if w is WatchmanWish and w.mode() == "home":
		var man: Variant = w.person
		if _can(man, "confuse the watchman"):
			man.confuse(3.0)  # he thinks he dreamt it: let go, he walks home
	elif w is DebtorWish:
		var tribute := d as TributeDirector
		for q in tribute.collectors():
			var k := q.stops.find(w.target, q.leg)
			if k >= 0:
				q.leg = k
				_set_down(q.target, q.stop_doors[k])
				break
	elif w is ReserveWish:
		var harvest := d as HarvestBoardDirector
		harvest._loading[harvest.targets[0]] = HarvestBoardDirector.LOAD_TIME - 0.01
	elif w.def.id in ["lamb_friend", "lamb_fearless"]:
		var lamb := d as LambBoardDirector
		for v: Variant in lamb.pursuers():  # the watch forgets him, so he sets out
			if MissionDirector._alive(v) and (w.def.id == "lamb_friend" or v != lamb.investigator):
				lamb._forgot[(v as Object).get_instance_id()] = true
		if w.def.id == "lamb_fearless" and lamb.acolyte() != null:
			_set_down(lamb.investigator, lamb.acolyte().ground_pos + Vector2(3.0, 0.0))
			lamb._inv_pursuing = true
	elif w is CandidateWish and w.mode() == "one":
		var one: Variant = w.target
		if _can(one, "send him to the door"):
			(d as PrayersBoardDirector)._ready_set[one] = true


func _set_down(v: Variant, at: Vector2) -> void:
	if not _can(v, "set him down"):
		return
	var p: Person = v
	p.ground_pos = at
	p._goal = Vector2.INF
	p._path = PackedVector2Array()


## Leaves the town alive, as the wishes' own way out does.
func _leave(v: Variant) -> void:
	if not _can(v, "see him out"):
		return
	_m._crowd._field.remove(v)
	_m._crowd.escape(v)


## Does what grants, or what fails, the wish; a kind with no quick deed has its status set, and says so.
func _deed(w: Wish, good: bool) -> void:
	if not good and w.def.id in PRAYER_ONLY:
		_kill(w.wisher)
	elif w.def.id == "sergeant" and not good:
		_leave(w.target)
	elif w.def.id == "zealot":
		if not _can(w.target, "be rid of the zealot"):
			pass
		elif good:  # everyone else is moved away first, so that nobody sees
			var spot: Vector2 = w.target.ground_pos
			for list: Array in [_m._crowd.citizens, _m._crowd.soldiers]:
				for p: Variant in list:
					if is_instance_valid(p) and p != w.target and p != w.wisher and p.ground_pos.distance_to(spot) <= Crowd.DOOM_WITNESS + 4.0:
						_set_down(p, spot + Vector2(Crowd.DOOM_WITNESS + 8.0, 0.0))
			_kill(w.target)
		else:
			_leave(w.target)
	elif w.def.id == "family_out":
		if good:
			for k in w.family.size():
				if not w._escaped.has(w._ids[k]):  # (one who left by himself is out already)
					_leave(w.family[k])
		else:
			_kill(w.family[0])
	elif w.def.id == "priest":
		var priest: Variant = w.neighbours[0]
		if not good:
			_kill(priest)
		elif _can(priest, "show the priest a wonder"):
			if priest.inside:
				print("  (cannot show the priest a wonder: indoors)")
			w.on_cast("", priest.ground_pos)
	elif w is WatchmanWish:
		var stars := _m._director as StarfallDirector
		if w.mode() == "at_post":
			if good:
				var man: Variant = stars.watchman(w.index)
				if _can(man, "confuse the watchman"):
					man.confuse(3.0)
			else:
				stars.stars[w.index].set_off()
		elif good:
			_set_down(w.person, w._home)
		else:
			_kill(w.person)
	elif w is DebtorWish:
		if good:
			for q: Variant in (_m._director as TributeDirector).collectors():
				if q.stops.find(w.target, q.leg) >= 0:
					_kill(q.target)
		else:
			_fell(w.target)
	elif w is CollectorWish:
		var abandon := String(w.def.params.get("mode", "")) == "abandon"
		if good and abandon:
			var collector: Variant = w.quarry.target
			if _can(collector, "send the collector home"):
				collector.send_home_sick()
		elif good or abandon:
			_kill(w.quarry.target)
		else:
			print("  (status set by hand)")
			w.status = Objective.Status.FAILED
	elif w is ReserveWish:
		var harvest := _m._director as HarvestBoardDirector
		if good:
			for k in harvest.ledger.sources():
				harvest.ledger.lose_source(k)
		else:
			harvest.ledger.carry(harvest.sacks_key(1), harvest.cart_key(1), 1)
			harvest.ledger.secure(harvest.cart_key(1))
	elif w is RivalWish:
		_fell(w.mill)
	elif w.def.id == "lamb_friend":
		if good:
			_leave(w.target)
		else:
			_kill(w.target)
	elif w.def.id == "lamb_fearless":
		var lamb := _m._director as LambBoardDirector
		for v: Variant in lamb.pursuers():
			if MissionDirector._alive(v) and v != lamb.investigator:
				lamb._forgot[(v as Object).get_instance_id()] = true
		lamb._inv_pursuing = not good
		_set_down(lamb.charge, lamb.ways[0].out)
	elif w is CandidateWish:
		var prayers := _m._director as PrayersBoardDirector
		if w.mode() == "group":
			if good:
				var seen: Array = []
				for k in prayers.doubters.size():
					var one: Variant = prayers.doubters[k]
					if MissionDirector._alive(one):
						seen.append(one)
				if seen.size() < 2:
					print("  (cannot show two doubters a wonder: gone)")
				else:
					prayers.signed.emit([seen[0], seen[1]], (seen[0] as Person).ground_pos)
			else:
				for k in range(1, prayers.doubters.size()):
					_kill(prayers.doubters[k])
		elif good:
			var one: Variant = w.target
			if _can(one, "answer his prayer"):
				prayers.believers.append(one)
		else:
			_kill(w.target)
	elif w is KeepAliveWish and good and bool(w.def.params.get("after_win", false)):
		_m._rules._hold(_m._rules.objectives[0])  # the tribute denied: held from here to the ascent
	elif w is PressedWish:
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
			if _can(w.target, "see him out"):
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

extends SceneTree
## Dev capture for Town Talk: a calm night of one mission, photographed at zoom 0.5, 0.85, 1.6 and 2.4, then at 0.85 just after a fire has
## landed beside a talking group, and a log of every conversation that opened, with what was true when it did.
## Usage: godot --path . -s tools/dev/talk_shots.gd -- --talk --talk-past --window=1280x720 --id=tax_collector --city=aldermere
##   --look=night --out=captures/talk_night [--calm=25] [--listen=60] [--visit=8]
##   `--ab=20` (with the engine's own --disable-vsync before the "--"): what talk costs, measured inside one run so that other work on the
##   machine falls on both sides alike: 20 pairs of a second with talk and a second with all of it stopped, at three zooms.
##   `--cost=10`: the microseconds a frame the talk's own code takes in the real game, at three zooms, that many seconds each.
##   `--hops=20`: whether anybody hops when a talk begins or ends: the largest step aside in one frame, over that many seconds.
## Uses no save file. `--listen` keeps every talk open for that many seconds and only logs.


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.get_slice("=", 1)
	return fallback


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(path)


func _wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _init() -> void:
	UiScale.install(self)
	var size := UiScale.window_arg(OS.get_cmdline_user_args())
	if size != Vector2i.ZERO:
		DisplayServer.window_set_size(size)
		get_root().size = size
	var out := _arg("--out", "res://captures/talk")
	for f in 10:
		await process_frame
	City.use(StringName(_arg("--city", "aldermere")))
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = _arg("--id", "tax_collector")
	m.city = StringName(_arg("--city", "aldermere"))
	m.board = true
	WorldView.add_hosted(get_root(), m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(["ember", "smite", "tsunami", "nova"]), int(_arg("--seed", "7")))
	while not m.started() or m.in_intro():
		m.skip_intro()
		await process_frame
	await _wait(float(_arg("--calm", "25")))
	var talk: TownTalk = m._talk
	print("TALKSHOT talks=%d shouts=%d" % [talk.talks.size(), talk.shouts.size()])
	var listen := float(_arg("--listen", "0"))
	if listen > 0.0:
		await _listen(talk, listen)
		quit()
		return
	if _arg("--hops", "") != "":
		await _hops(m, float(_arg("--hops", "20")))
		quit()
		return
	if _arg("--cost", "") != "":
		for z: float in [0.5, 0.85, 1.6, 2.4]:
			await _cost(m, z, float(_arg("--cost", "10")))
		quit()
		return
	if _arg("--ab", "") != "":
		for z: float in [0.5, 0.85, 1.6, 2.4]:
			await _compare(m, z, int(_arg("--ab", "20")))
		quit()
		return
	if _arg("--visit", "") != "":
		await _visit(m, talk, out)
		quit()
		return
	var at := _busiest(talk)
	for z: float in [0.5, 0.85, 1.6, 2.4]:
		m._bf.camera.zoom_to(z)
		m._bf.camera.position = at
		m._bf.camera.reset_smoothing()
		await _wait(1.6)
		await _shot("%s_z%d.png" % [out, int(z * 100.0)])
	m._bf.camera.zoom_to(0.85)
	await _wait(0.5)
	var spot: Vector2 = _ground(talk)
	var points: Array[Vector2] = [spot]
	m._crowd.danger_landed.emit("ember", points, 1.0)
	await _wait(0.4)
	await _shot(out + "_shout.png")
	m._bf.camera.zoom_to(1.6)
	await _wait(9.0)
	await _shot(out + "_after.png")
	quit()


## The middle of the talk with the most others round it, in world pixels.
func _busiest(talk: TownTalk) -> Vector2:
	var best := Vector2.ZERO
	var most := -1
	for t in talk.talks:
		var n := 0
		for o in talk.talks:
			n += int(t.people[0].position.distance_to(o.people[0].position) < 180.0)
		if n > most:
			most = n
			best = t.people[0].position
	return best


func _ground(talk: TownTalk) -> Vector2:
	return talk.talks[0].people[0].ground_pos + Vector2(3.0, 0.0) if not talk.talks.is_empty() else Vector2.ZERO


## Close up on one group after another (`--visit=N`): what is a mark and what is open there after 2 s, with a picture of each.
func _visit(m: Mission, talk: TownTalk, out: String) -> void:
	m._bf.camera.zoom_to(1.6)
	for i in int(_arg("--visit", "8")):
		if talk.talks.is_empty():
			await _wait(1.0)
			continue
		var t: TownTalk.Talk = talk.talks[(i * 5) % talk.talks.size()]
		m._bf.camera.position = t.people[0].position
		m._bf.camera.reset_smoothing()
		await _wait(2.0)
		var counts := [0, 0, 0]
		for item: TalkLayer.Item in m._talk_layer.drawn():
			counts[item.kind] += 1
		print("VISIT %d marks=%d open=%d before=%d" % [i, counts[0], counts[1], counts[2]])
		await _shot("%s_visit%d.png" % [out, i])


func _listen(talk: TownTalk, seconds: float) -> void:
	TownTalk.open_all = true
	var seen := {}
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		for t in talk.talks + talk.shouts:
			if not t.lines.is_empty() and not seen.has(t.get_instance_id()):
				seen[t.get_instance_id()] = true
				print("SAID %s/%s/%s | %s" % [t.topic, t.mark, t.mood, " / ".join(t.lines)])


## `pairs` of one second with talk running and one with it stopped and hidden; prints both frame times and the mean difference with
## its standard error, in milliseconds.
func _compare(m: Mission, z: float, pairs: int) -> void:
	m._bf.camera.zoom_to(z)
	m._bf.camera.position = _busiest(m._talk)
	m._bf.camera.reset_smoothing()
	m._bf.sim_zoom = 0.0  # the views count what the camera shows, as in the bench
	await _wait(4.0)
	var sums := [0.0, 0.0]
	var gaps: Array[float] = []
	var shown := 0
	for i in pairs:
		var pair := [0.0, 0.0]
		for side: int in ([1, 0] if i % 2 == 0 else [0, 1]):
			m._talk.set_process(side == 1)
			m._talk_layer.set_process(side == 1)
			m._talk_layer.visible = side == 1
			await _wait(0.1)
			var from := Time.get_ticks_usec()
			var frames := 0
			while Time.get_ticks_usec() - from < 1000000:
				await process_frame
				frames += 1
			pair[side] = float(Time.get_ticks_usec() - from) / 1000.0 / frames
			sums[side] += pair[side] / pairs
			if side == 1:
				shown += m._talk_layer.drawn().size()
		gaps.append(pair[1] - pair[0])
	var mean: float = sums[1] - sums[0]
	var spread := 0.0
	for g in gaps:
		spread += (g - mean) * (g - mean)
	print("AB zoom=%.2f off_ms=%.3f on_ms=%.3f gap_ms=%.3f error=%.3f off_fps=%.1f on_fps=%.1f talks=%d shown=%.1f" % [z, sums[0], sums[1], mean,
		sqrt(spread / maxf(pairs - 1, 1) / pairs), 1000.0 / sums[0], 1000.0 / sums[1], m._talk.talks.size(), float(shown) / pairs])


## Runs the talk's and the layer's frames by hand for `seconds` and prints what each took, in microseconds a frame.
func _cost(m: Mission, z: float, seconds: float) -> void:
	m._bf.camera.zoom_to(z)
	m._bf.camera.position = _busiest(m._talk)
	m._bf.camera.reset_smoothing()
	await _wait(3.0)
	m._talk.set_process(false)
	m._talk_layer.set_process(false)
	var talk_us: Array[int] = []
	var parts := {}  # what the talk's step was at -> its microseconds
	var layer_us: Array[int] = []
	var shown := 0
	var last := Time.get_ticks_usec()
	var until := last + int(seconds * 1000000.0)
	while Time.get_ticks_usec() < until:
		await process_frame
		var a := Time.get_ticks_usec()
		var delta := (a - last) / 1000000.0
		last = a
		var at := "group" if m._talk._grouping else ("scan" if m._talk._scanning else "rest")
		var begun: int = m._talk.started
		m._talk._process(delta)
		var b := Time.get_ticks_usec()
		at = "start" if m._talk.started > begun else at
		if not parts.has(at):
			parts[at] = [] as Array[int]
		if b - a > 15:  # two frames of three only ease and wait
			parts[at].append(b - a)
		m._talk_layer._process(delta)
		var c := Time.get_ticks_usec()
		talk_us.append(b - a)
		layer_us.append(c - b)
		shown += m._talk_layer.drawn().size()
	m._talk.set_process(true)
	m._talk_layer.set_process(true)
	print("COST zoom=%.2f frames=%d talk %s layer %s talks=%d shown=%.1f" % [z, talk_us.size(), _spread(talk_us), _spread(layer_us),
		m._talk.talks.size(), float(shown) / talk_us.size()])
	var tag_us: Array[int] = []
	for i in 40:
		await process_frame
		var a := Time.get_ticks_usec()
		m._talk._collect_tagged()
		tag_us.append(Time.get_ticks_usec() - a)
	print("COST   reading the tags: %s of %d people" % [_spread(tag_us), m._talk._tagged.size()])
	for at: String in parts:
		if not parts[at].is_empty():
			print("COST   %s: %d steps %s" % [at, parts[at].size(), _spread(parts[at])])


static func _spread(us: Array[int]) -> String:
	var sum := 0
	for one in us:
		sum += one
	us.sort()
	return "mean=%.0f p99=%d worst=%d" % [float(sum) / us.size(), us[int(us.size() * 0.99)], us[-1]]


## Watches every citizen's step aside for `seconds`, and prints how many people were moved and the most anybody moved in one frame.
func _hops(m: Mission, seconds: float) -> void:
	var before := {}
	var movers := {}
	var most := 0.0
	var begun: int = m._talk.started
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		for p: Variant in m._crowd.citizens:
			if not is_instance_valid(p):
				continue
			var id: int = p.get_instance_id()
			var step: float = absf(p.draw_shift.x - float(before.get(id, 0.0)))
			before[id] = p.draw_shift.x
			if step > 0.0:
				movers[id] = true
				most = maxf(most, step)
	print("HOPS talks begun=%d people moved=%d most in one frame=%.0f px" % [m._talk.started - begun, movers.size(), most])

extends SceneTree
## Dev capture for Town Talk: a calm night of one mission, photographed at zoom 0.5, 0.85 and 1.6, then at 0.85 just after a fire has
## landed beside a talking group, and a log of every conversation that opened, with what was true when it did.
## Usage: godot --path . -s tools/dev/talk_shots.gd -- --talk --talk-past --window=1280x720 --id=tax_collector --city=aldermere
##   --look=night --out=captures/talk_night [--calm=25] [--listen=60] [--visit=8]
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
	if _arg("--visit", "") != "":
		await _visit(m, talk, out)
		quit()
		return
	var at := _busiest(talk)
	for z: float in [0.5, 0.85, 1.6]:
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

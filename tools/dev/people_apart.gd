extends SceneTree
## Dev: how many people stand on top of each other. Plays a night of one mission and, twice a second, looks at every living person on the
## screen (the camera over the market at zoom 0.5): how near is the next one, as drawn. Prints, for the calm town and after a fright, the share of people drawn on another's very spot
## (under 2 px) and the share too close to tell apart (inside ElbowRoom's body, or 10 x 5 px without it), and what the closest pairs were doing.
## Usage: godot --headless --path . --fixed-fps 60 -s tools/dev/people_apart.gd -- --id=tax_collector --city=aldermere --calm=40 --fright=15

const BODY := Vector2(10.0, 5.0)

var _pairs := {}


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
		root.size = size
	for f in 10:
		await process_frame
	City.use(StringName(_arg("--city", "aldermere")))
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = _arg("--id", "tax_collector")
	m.city = StringName(_arg("--city", "aldermere"))
	m.board = true
	WorldView.add_hosted(root, m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(["ember", "smite", "tsunami", "nova"]), int(_arg("--seed", "7")))
	while not m.started() or m.in_intro():
		m.skip_intro()
		await process_frame
	m._bf.camera.zoom_to(0.5)
	m._bf.camera.position = Iso.ground_to_screen(City.current().landmark(&"market_square").get_center()).round()
	m._bf.camera.reset_smoothing()
	await _look(m, "calm", float(_arg("--calm", "40")))
	if float(_arg("--fright", "15")) > 0.0:
		m._crowd.on_cast(City.current().landmark(&"market_square").get_center())
		await _look(m, "fright", float(_arg("--fright", "15")))
	quit()


func _look(m: Mission, what: String, seconds: float) -> void:
	_pairs.clear()
	var seen := 0
	var same := 0
	var close := 0
	var worst := 0
	for i in int(seconds * 2.0):
		for f in 30:
			await process_frame
		var people: Array = []
		var at := PackedVector2Array()
		for e: Variant in m._bf.ctx.field.alive():
			if is_instance_valid(e) and e is Person and e.is_alive() and e.visible and not e.inside and e._seen:
				people.append(e)
				at.append(e.position - Vector2(0.0, roundf(e.sort_bias)) + e.draw_shift)
		var cells := {}
		for k in at.size():
			var c := Vector2i((at[k] / 12.0).floor())
			if not cells.has(c):
				cells[c] = []
			cells[c].append(k)
		for k in at.size():
			var best := INF
			var who := -1
			var stack := 0
			var c := Vector2i((at[k] / 12.0).floor())
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					for j: int in cells.get(c + Vector2i(dx, dy), []):
						if j == k:
							continue
						var d := ((at[j] - at[k]) / BODY).length()
						stack += int(at[j].distance_to(at[k]) < 2.0)
						if d < best:
							best = d
							who = j
			seen += 1
			worst = maxi(worst, stack + 1)
			if stack > 0:
				same += 1
			if best < 1.0:
				close += 1
				var names := [_doing(people[k]), _doing(people[who])]
				names.sort()
				var key := "%s + %s" % names
				_pairs[key] = int(_pairs.get(key, 0)) + 1
	print("APART %s %s people=%.0f same_spot=%.1f%% too_close=%.1f%% deepest_stack=%d" % [m.mission_id, what, seen / (seconds * 2.0), 100.0 * same / maxi(seen, 1),
		100.0 * close / maxi(seen, 1), worst])
	var keys := _pairs.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _pairs[a] > _pairs[b])
	for key: String in keys.slice(0, 14):
		print("  %5.1f%%  %s" % [100.0 * _pairs[key] / maxi(seen, 1), key])


func _doing(p: Person) -> String:
	var what: String = ("soldier " if p.soldier else "citizen ") + Person.Mind.keys()[p.mind]
	if p.mind == Person.Mind.CALM and p.last_place >= 0:
		what += "/" + RoutineManager.Place.keys()[p.last_place]
	return what + (" walks" if p._stride else " stands")

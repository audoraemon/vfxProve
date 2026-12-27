extends SceneTree
## Dev capture for Grief, in a window: one town at one time of day. It finds somebody with grown-up family near by Grief's own ties,
## strikes them with a Smite, and photographs the cry, the kneeling, the comfort (zoom 0.7, 1.2 and 2.4), the getting up (10 pictures
## 0.1 s apart) and a filled place; each moment is waited for by asking Grief, and a line says when one did not come.
## Usage: godot --path . -s tools/dev/grief_shots.gd -- --talk --window=1280x720 --city=aldermere --look=night --out=captures/grief_night
##   [--id=tax_collector] [--seed=7] [--calm=8]
##   `--by-frames`: the waits are counted in frames of 1/60 s, not by the wall clock, and only a picture is drawn: for a machine
##   without a graphics card. Elbow room is on, as in the game.
##   `--cost=10`: instead of pictures, with 4 weeping and 12 places set up: microseconds a frame of Grief, GriefPlaces and the talk
##   layer, and the draw calls, with grief and without; medians of short turns, that many seconds in all.
## Uses no save file. The places' three things are laid by hand: passers-by would take a minute.
## With --headless (and --fixed-fps 60) it walks through the same moments and prints them, without a picture and with no draw calls.

const ZOOMS: Array[float] = [0.7, 1.2, 2.4]
## Wall clock a run may take before what is left is passed over.
const DEADLINE_MS := 105000
## The same, counted by frames.
const DEADLINE_FRAMES_MS := 240000
const LOADOUT: PackedStringArray = ["ember", "smite", "tsunami", "nova"]
const SMITE := 1
const TURNS := 10

var _m: Mission
var _out := ""
var _from := 0
var _by_frames := false


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.get_slice("=", 1)
	return fallback


func _init() -> void:
	_by_frames = OS.get_cmdline_user_args().has("--by-frames")
	_from = _ms()
	ElbowRoom.forced = true
	UiScale.install(self)
	var size := UiScale.window_arg(OS.get_cmdline_user_args())
	if size != Vector2i.ZERO:
		DisplayServer.window_set_size(size)
		get_root().size = size
	_out = _arg("--out", "res://captures/grief")
	DirAccess.make_dir_recursive_absolute(_out)
	TownTalk.enabled = true
	TownTalk.forced = true
	if DisplayServer.get_name() == "headless":
		Engine.max_fps = 60  # the waits are by the wall clock: a second of it stays a second of the night
	for f in 10:
		await process_frame
	Settings.live_talk = true  # set, not saved
	var city := StringName(_arg("--city", "aldermere"))
	City.use(city)
	_m = load("res://scenes/mission.tscn").instantiate()
	_m.autostart = false
	_m.mission_id = _arg("--id", "tax_collector")
	_m.city = city
	_m.board = true
	_m.look_override = Town.Look.NIGHT if _arg("--look", "night") == "night" else Town.Look.DAY
	WorldView.add_hosted(get_root(), _m)
	if not _m.is_prewarmed:
		await _m.prewarmed
	_m.start(LOADOUT, int(_arg("--seed", "7")))
	while not _m.started() or _m.in_intro():
		_m.skip_intro()
		await process_frame
	RenderingServer.render_loop_enabled = not _by_frames or _arg("--cost", "") != ""  # the cost counts draw calls
	await _wait(float(_arg("--calm", "8")))
	if _m._grief == null:
		print("GRIEFSHOT no grief in this night")
	elif _arg("--cost", "") != "":
		await _cost(float(_arg("--cost", "10")))
	else:
		await _story()
	print("GRIEFSHOT done in %d s" % ((_ms() - _from) / 1000))
	quit()


## The clock the waits go by, in ms.
func _ms() -> int:
	return int(Engine.get_process_frames() * 1000.0 / 60.0) if _by_frames else Time.get_ticks_msec()


func _deadline() -> int:
	return _from + (DEADLINE_FRAMES_MS if _by_frames else DEADLINE_MS)


func _wait(seconds: float) -> void:
	var until := _ms() + int(seconds * 1000.0)
	while _ms() < until:
		await process_frame


## Waits until `true_now` says so, at most `seconds` of the wall clock and never past the deadline.
func _until(true_now: Callable, seconds: float) -> bool:
	var until := mini(_ms() + int(seconds * 1000.0), _deadline())
	while not true_now.call():
		if _ms() >= until:
			return false
		await process_frame
	return true


func _late(moment: String) -> bool:
	if _ms() < _deadline():
		return false
	print("GRIEFSHOT missed %s: out of time" % moment)
	return true


func _look(at: Vector2, z: float) -> void:
	_m._bf.camera.zoom_to(z)
	_m._bf.camera.position = at
	_m._bf.camera.reset_smoothing()


## Grown, out of doors, and not one a mission has a part for.
func _plain(p: Person) -> bool:
	return p.is_alive() and p.profile != null and not p.soldier and not p.is_child() and not p.inside and not p.parked \
		and not _m._mission_talk.is_named(p.get_instance_id())


## [victim, the grown-up of their family who will most likely kneel], by Grief's own ties; [] for none. One who stays somewhere now
## is taken first. The mourner stands clear of the Smite.
func _pair(tried: Array) -> Array:
	var grief := _m._grief
	var crowd := _m._crowd
	var clear := Crowd._cast_radius("smite") + 1.0
	var best: Array = []
	var best_score := -INF
	for one: Variant in crowd.citizens:
		if not is_instance_valid(one) or not _plain(one) or one.get_instance_id() in tried or one.profile.family < 0:
			continue
		var victim: Person = one
		for two: Variant in crowd.citizens:
			if not is_instance_valid(two) or two == victim or not _plain(two) or two.profile.family != victim.profile.family:
				continue
			var p: Person = two
			var d := p.ground_pos.distance_to(victim.ground_pos)
			if d < clear or d > Grief.FAMILY_REACH or d > Grief.FAMILY_REACH * crowd.sight_scale_at(p.ground_pos, victim.ground_pos) \
					or not grief._able(p):
				continue
			var score := (100.0 + minf(p.stay_left, 60.0) if Grief._at_rest(p) else 0.0) - d
			if score > best_score:
				best = [victim, p]
				best_score = score
	return best


## A Smite on one with family near; [mourner] when they died, [] after three tries.
func _strike() -> Array:
	var tried: Array = []
	for i in 3:
		var pair := _pair(tried)
		if pair.is_empty():
			print("GRIEFSHOT nobody has a free grown-up of their family within %d units" % int(Grief.FAMILY_REACH))
			return []
		var victim: Variant = pair[0]
		var mourner: Person = pair[1]
		tried.append(victim.get_instance_id())
		_look(mourner.position, 1.2)
		await _wait(0.6)  # the layer tells Grief what is seen, and the cry is chosen by it
		if not is_instance_valid(victim):
			continue
		var at: Vector2 = victim.ground_pos
		print("GRIEFSHOT smite at %.1f,%.1f, mourner %.1f units off" % [at.x, at.y, at.distance_to(mourner.ground_pos)])
		var deaths: int = _m._grief.losses.size()
		if _m._rules.cast(SMITE, at) == null:
			print("GRIEFSHOT the Smite was refused: %s" % _m._rules.refusal(SMITE))
		if await _until(func() -> bool: return _m._grief.losses.size() > deaths, 4.0):
			return [mourner]
		print("GRIEFSHOT that Smite killed nobody the town knows of")
	return []


func _story() -> void:
	var grief := _m._grief
	grief.comfort_chance = 1.0  # for the picture; somebody free must still stand near
	var struck := await _strike()
	if struck.is_empty():
		return
	var mourner: Variant = struck[0]
	var died: Vector2 = grief.losses.back().at

	if await _until(func() -> bool: return grief.loud != null and grief._cry != null, 6.0):
		await _zooms("cry", grief._cry.person)
	else:
		print("GRIEFSHOT missed the cry: cries=%d" % grief.cries)

	Engine.time_scale = 3.0  # a mourner may take a minute and a half of the night to stay somewhere
	var knelt := await _until(func() -> bool: return not grief._down.is_empty(), 32.0)
	Engine.time_scale = 1.0
	if not knelt:
		var what := "gone"
		if is_instance_valid(mourner):
			what = "mind=%d stay_left=%.0f inside=%s able=%s" % [mourner.mind, mourner.stay_left, mourner.inside, grief._able(mourner)]
		print("GRIEFSHOT missed the kneeling: mourned=%d wept=%d, the chosen one %s" % [grief.mourned, grief.wept, what])
		await _place(died)
		return
	var m: Grief.Mourner = grief._down[0]
	for one: Grief.Mourner in grief._down:
		if is_instance_valid(mourner) and one.person == mourner:
			m = one
	await _zooms("kneeling", m.person)

	if await _until(func() -> bool: return m.comforter_id != 0 or not m.down, 12.0) and m.comforter_id != 0:
		await _zooms("comfort", m.person)
	else:
		print("GRIEFSHOT missed the comfort: nobody came to this one")

	if m.down and is_instance_valid(m.person):
		_look(m.person.position, 2.4)
		await _until(func() -> bool: return not m.down or m.time >= Grief.WEEP_SECONDS - 0.35, 22.0)
		await _burst(m)
	else:
		print("GRIEFSHOT missed getting up: they were up already")
	await _place(died)


## One picture at each zoom, the camera on `p`.
func _zooms(moment: String, p: Variant) -> void:
	for z in ZOOMS:
		if _late("%s at zoom %.1f" % [moment, z]):
			return
		if not is_instance_valid(p):
			print("GRIEFSHOT missed %s at zoom %.1f: the person is gone" % [moment, z])
			return
		_look(p.position, z)
		await _wait(0.45)
		var image := await _grab()
		_save(image, "%s_z%d" % [moment, int(z * 100.0)], _what(p))


## Ten pictures 0.1 s apart of `m` getting up, saved afterwards so that saving does not stretch the gaps.
func _burst(m: Grief.Mourner) -> void:
	var pictures: Array = []  # [image, what]
	var next := _ms()
	for i in 10:
		await _until(func() -> bool: return _ms() >= next, 1.0)
		next += 100
		var image := await _grab()
		pictures.append([image, "%s, %s" % [_what(m.person), "kneeling" if m.down else "up"]])
	for i in pictures.size():
		_save(pictures[i][0], "up_%02d" % i, pictures[i][1])


## The place of the death, filled by GriefPlaces' own laying.
func _place(at: Vector2) -> void:
	var places := _m._grief_places
	var found: Dictionary = {}
	for place: Dictionary in places.places:
		if place.at.distance_to(at) <= GriefPlaces.SHARE:
			found = place
	if found.is_empty():
		print("GRIEFSHOT missed the place: none was made where they died (water, a door)")
		return
	var natural: int = (found.laid as Array).size()
	while (found.laid as Array).size() < GriefPlaces.PER_PLACE:
		places._lay(found)
	print("GRIEFSHOT the place: %d of its %d laid by passers-by, the rest by hand" % [natural, GriefPlaces.PER_PLACE])
	for z in ZOOMS:
		if _late("the place at zoom %.1f" % z):
			return
		_look(Iso.ground_to_screen(found.at), z)
		await _wait(0.45)
		var image := await _grab()
		_save(image, "place_z%d" % int(z * 100.0), "%d things lie there" % found.laid.size())


## What a picture of `p` should show.
func _what(p: Variant) -> String:
	if not is_instance_valid(p):
		return "the person is gone"
	var grief := _m._grief
	var mine: Dictionary = grief.lost(p.get_instance_id())
	var words := PackedStringArray()
	var marks := 0
	for item: TalkLayer.Item in _m._talk_layer.drawn():
		if item.kind == TalkLayer.MARK:
			marks += 1
		else:
			words.append("\"%s\"" % " ".join(item.rows))
	return "%s of %s in the middle, %d kneeling, %d marks, words: %s" % [mine.get("tie", "?"), mine.get("name", "?"),
		grief._down.size(), marks, " ".join(words) if not words.is_empty() else "none"]


## The frame as drawn; null where nothing draws.
func _grab() -> Image:
	if DisplayServer.get_name() == "headless":
		await process_frame
		return null
	if _by_frames:
		RenderingServer.render_loop_enabled = true
		await process_frame
	await RenderingServer.frame_post_draw
	var image := get_root().get_texture().get_image()
	if _by_frames:
		RenderingServer.render_loop_enabled = false
	return image


func _save(image: Image, name: String, what: String) -> void:
	var path := "%s/%s.png" % [_out, name]
	if image == null:
		print("PHOTO %s (headless, no picture) | %s" % [path, what])
		return
	var error := image.save_png(path)
	print("PHOTO %s | %s%s" % [path, what, "" if error == OK else " | NOT SAVED, error %d" % error])


## The `n` citizens at rest nearest `centre`.
func _resting(centre: Vector2, n: int) -> Array:
	var all: Array = []  # [distance, person]
	for one: Variant in _m._crowd.citizens:
		if is_instance_valid(one) and _plain(one) and _m._grief._able(one) and Grief._at_rest(one):
			all.append([one.ground_pos.distance_to(centre), one])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return all.slice(0, n).map(func(a: Array) -> Variant: return a[1])


## Four on their knees round `centre`, each for a death of their own that needs no cry.
func _four_weep(centre: Vector2) -> void:
	var grief := _m._grief
	grief.clear()
	grief.losses.clear()
	for p: Variant in _resting(centre, Grief.WEEP_MAX):
		var loss := Grief.Loss.new()
		loss.name = grief.name_of(p)
		loss.at = p.ground_pos + Vector2(0.6, 0.0)
		loss.cried = true
		grief.losses.append(loss)
		grief._mourns(p, loss, &"family")
		grief._kneel(grief._mourners[p.get_instance_id()])


## Twelve full places round `centre`.
func _twelve_places(centre: Vector2) -> void:
	var places := _m._grief_places
	places.clear()
	for ring in range(1, 12):
		for step in ring * 6:
			if places.places.size() >= GriefPlaces.MAX:
				break
			places.add(centre + Vector2.RIGHT.rotated(TAU * step / (ring * 6)) * ring * 1.1 * GriefPlaces.SHARE)
	for place: Dictionary in places.places:
		while (place.laid as Array).size() < GriefPlaces.PER_PLACE:
			places._lay(place)


static func _median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return 0.0 if sorted.is_empty() else (float(sorted[(sorted.size() - 1) / 2]) + float(sorted[sorted.size() / 2])) * 0.5


## Turns of grief and of none in one run, in alternating order, so that the town's own changes fall on both alike.
func _cost(seconds: float) -> void:
	var grief := _m._grief
	var places := _m._grief_places
	var layer := _m._talk_layer
	var first: Array = _resting(Iso.screen_to_ground(_m._bf.camera.position), 1)
	if first.is_empty():
		print("GRIEFSHOT nobody is at rest to measure with")
		return
	var centre: Vector2 = first[0].ground_pos
	_look(Iso.ground_to_screen(centre), 1.2)
	await _wait(1.0)
	for node: Node in [grief, places, layer]:
		node.set_process(false)
	var us := {}  # [part, with grief] -> one mean of each turn
	var calls := {}  # what was drawn -> one median of each turn
	var weeping: Array = []
	var lying: Array = []
	var turn_us := int(seconds * 1000000.0 / (TURNS * 2))
	for i in TURNS:
		for on: bool in ([true, false] if i % 2 == 0 else [false, true]):
			if on:
				_four_weep(centre)
				_twelve_places(centre)
			else:
				grief.clear()
				grief.losses.clear()
				places.clear()
			await _wait(0.1)
			var sums := [0, 0, 0]
			var drawn: Array = []
			var frames := 0
			var from := Time.get_ticks_usec()
			var last := from
			while Time.get_ticks_usec() - from < turn_us:
				await process_frame
				var a := Time.get_ticks_usec()
				var delta := (a - last) / 1000000.0
				last = a
				if on:
					grief._process(delta)
				var b := Time.get_ticks_usec()
				if on:
					places._process(delta)
				var c := Time.get_ticks_usec()
				layer._process(delta)
				var d := Time.get_ticks_usec()
				sums[0] += b - a
				sums[1] += c - b
				sums[2] += d - c
				drawn.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				frames += 1
			for part in 3:
				(us.get_or_add([part, on], []) as Array).append(float(sums[part]) / maxi(frames, 1))
			(calls.get_or_add("with" if on else "without", []) as Array).append(_median(drawn))
			if on:
				weeping.append(grief._down.size())
				lying.append(places.places.size())
				places.visible = false  # the candles and flowers alone
				await process_frame
				await process_frame
				(calls.get_or_add("places hidden", []) as Array).append(RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				places.visible = true
	for node: Node in [grief, places, layer]:
		node.set_process(true)
	print("COST weeping=%.1f places=%.1f turns=%d of %.1f s" % [_median(weeping), _median(lying), TURNS, turn_us / 1000000.0])
	for part: int in 3:
		var name: String = ["Grief", "GriefPlaces", "TalkLayer"][part]
		print("COST %s us a frame: with=%.0f%s" % [name, _median(us[[part, true]]), " without=%.0f" % _median(us[[part, false]]) if part == 2 else ""])
	print("COST draw calls: with=%.0f without=%.0f, with grief but the places hidden=%.0f" % [_median(calls["with"]),
		_median(calls["without"]), _median(calls["places hidden"])])

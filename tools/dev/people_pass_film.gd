extends "res://tools/dev/people_apart.gd"
## Dev: a film of people passing each other: where the most walkers met in the first `--calm` seconds, close up, as numbered pictures 1/30 s
## apart. Two runs with the same seed film the same people at the same moment, with and without a change to how they are drawn.
## Usage: godot --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/people_pass_film.gd -- --elbow-room --window=960x540 --out=<dir>
##        [--every=2 (frames to a picture)] [--cut=800x600]
##        [--id=tax_collector] [--calm=12] [--film=10] [--zoom=2] [--nth=0 (the next busiest spot)] [--fright=0]
##        [--follow=child|grown|soldier|animal|run]: instead, the camera goes along with one walker after another (--film seconds each, --many of
##        them, each in another design), cut to --cut; pictures <walker>_<picture>.jpg.

const CELL := 2.0


func _look(m: Mission, what: String, _seconds: float) -> void:
	if what != "calm":
		return
	var out := _arg("--out", "res://captures/pass")
	DirAccess.make_dir_recursive_absolute(out)
	var met := {}
	for f in int(float(_arg("--calm", "12")) * 60.0):
		await process_frame
		if f % 15 == 0:
			_meetings(m, met)
	if _arg("--follow", "") != "":
		await _follow(m, _arg("--follow", ""), out)
		return
	var spots := met.keys()
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return met[a] > met[b] or (met[a] == met[b] and a < b))
	var kept: Array = []
	for s: Vector2i in spots:  # spots of their own, not five squares of one street corner
		if kept.all(func(k: Vector2i) -> bool: return Vector2(k - s).length() > 3.0):
			kept.append(s)
	var spot: Vector2i = kept[mini(int(_arg("--nth", "0")), kept.size() - 1)]
	print("FILM at %s, %d meetings; next %s" % [(Vector2(spot) + Vector2(0.5, 0.5)) * CELL, met[spot], kept.slice(0, 5)])
	m._hud.visible = false
	m._bf.camera.zoom_to(float(_arg("--zoom", "2")))
	m._bf.camera.position = Iso.ground_to_screen((Vector2(spot) + Vector2(0.5, 0.5)) * CELL).round()
	m._bf.camera.reset_smoothing()
	for f in 60:
		await process_frame
	var every := int(_arg("--every", "2"))
	var cut := _arg("--cut", "").split("x")  # only the middle of the window, so many pixels wide and high
	for i in int(float(_arg("--film", "10")) * 60.0 / every):
		for f in every:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := get_root().get_texture().get_image()
		if cut.size() == 2:
			var size := Vector2i(int(cut[0]), int(cut[1]))
			img = img.get_region(Rect2i((img.get_size() - size) / 2, size))
		img.save_jpg("%s/%04d.jpg" % [out, i], 0.92)


## Where two who walk truly are within a body of each other: asked of ground_pos alone, so that it does not hang on how they are drawn.
func _meetings(m: Mission, met: Dictionary) -> void:
	var at := PackedVector2Array()
	var on: Array = []
	for p: Variant in m._crowd.citizens + m._crowd.soldiers:
		if is_instance_valid(p) and p.is_alive() and not p.inside and p._stride:
			at.append(Iso.ground_to_screen(p.ground_pos))
			on.append(p.ground_pos)
	for i in at.size():
		for j in i:
			if ((at[i] - at[j]) / BODY).length() < 1.4:
				var c := Vector2i((on[i] / CELL).floor())
				met[c] = int(met.get(c, 0)) + 1


## The camera goes along with one walker after another.
func _follow(m: Mission, kind: String, out: String) -> void:
	m._hud.visible = false
	m._bf.camera.zoom_to(float(_arg("--zoom", "2")))
	var size := Vector2i(int(_arg("--cut", "240x240").split("x")[0]), int(_arg("--cut", "240x240").split("x")[1]))
	var had := {}
	for n in int(_arg("--many", "8")):
		var who: Node2D = null
		if kind == "run":
			m._crowd.on_cast(City.current().landmark(&"market_square").get_center())
		for tries in 600:
			who = _walker(m, kind, had)
			if who != null:
				break
			await process_frame
		if who == null:
			break
		var look: String = who._design() if who is Person else str(who.breed)
		had[look] = true
		had[who.get_instance_id()] = true
		print("WALKER %d %s at %s" % [n, look, who.ground_pos])
		for f in int(float(_arg("--film", "2")) * 60.0) + 40:  # (the first 40 to let the picture settle)
			if not is_instance_valid(who):
				break
			m._bf.camera.position = who.position + Vector2(0.0, -8.0)
			m._bf.camera.reset_smoothing()
			await process_frame
			if f < 40:
				continue
			await RenderingServer.frame_post_draw
			var img := get_root().get_texture().get_image()
			img = img.get_region(Rect2i((img.get_size() - size) / 2, size))
			img.save_jpg("%s/%02d_%03d.jpg" % [out, n, f - 40], 0.92)


func _walker(m: Mission, kind: String, had: Dictionary) -> Node2D:
	var from: Array = m._crowd.animals.animals if kind == "animal" else m._crowd.soldiers if kind == "soldier" else m._crowd.citizens
	for p: Variant in from:
		if not is_instance_valid(p) or had.has(p.get_instance_id()) or not p.visible:
			continue
		if p is Person:
			if not p.is_alive() or p.inside or not p._stride or had.has(p._design()) or (kind == "child") != p.is_child() and kind != "run":
				continue
			if kind == "run" and not p.is_running():
				continue
		elif had.has(str(p.breed)) or not p.is_alive() or p._since_move > 0.1:
			continue
		if _hidden(m, p.ground_pos):
			continue
		return p
	return null


## Whether a building stands before `at`, between him and the camera.
static func _hidden(m: Mission, at: Vector2) -> bool:
	for s: Structure in m._crowd._env.structures():
		if is_instance_valid(s):
			for k in 4:
				if s.footprint.has_point(at + Vector2.ONE * (0.4 + 0.8 * float(k))):
					return true
	return false

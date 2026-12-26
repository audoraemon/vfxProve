extends "res://tools/dev/people_apart.gd"
## Dev: pictures of the crowd with and without elbow room, of the very same moment: the busiest corner of the market, at three zooms, then
## `--film=N` pictures 1/15 s apart at the closest; last, what a look at everyone costs.
## Usage: godot --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/people_apart_shots.gd -- --elbow-room --window=1280x720 --id=tax_collector --out=<dir> [--calm=20] [--film=60]


func _look(m: Mission, what: String, seconds: float) -> void:
	if what != "calm":
		return
	var out := _arg("--out", "res://captures/apart")
	DirAccess.make_dir_recursive_absolute(out)
	var room: ElbowRoom = m._elbow_room
	for f in int(seconds * 60.0):
		await process_frame
	if room == null:
		return
	m._hud.visible = false
	var people: Array = m._crowd.citizens.filter(func(p: Person) -> bool: return is_instance_valid(p) and not p.inside and p._seen)
	var most := 0
	var at := Vector2.ZERO
	for p: Person in people:
		var n := 0
		for q: Person in people:
			n += int(p.ground_pos.distance_to(q.ground_pos) < 0.25) * 3 + int(p.ground_pos.distance_to(q.ground_pos) < 2.0)
		if n > most:
			most = n
			at = p.foot_px()
	for z: float in [0.85, 1.6, 2.4]:
		m._bf.camera.zoom_to(z)
		m._bf.camera.position = at.round()
		m._bf.camera.reset_smoothing()
		for f in 40:
			await process_frame
		await _shot("%s/after_z%d.png" % [out, int(z * 100.0)])
		# The same moment as it was: everybody put back on his spot, then asked aside again.
		var kept := {}
		for p: Variant in m._crowd.citizens + m._crowd.soldiers:
			if is_instance_valid(p):
				kept[p] = p.elbow
				p.elbow = Vector2.ZERO
				p._sync_position()
		m.process_mode = Node.PROCESS_MODE_DISABLED
		await _shot("%s/before_z%d.png" % [out, int(z * 100.0)])
		for p: Person in kept:
			p.elbow = kept[p]
			p._sync_position()
		m.process_mode = Node.PROCESS_MODE_INHERIT
	for i in int(_arg("--film", "0")):
		for f in 4:
			await process_frame
		await _shot("%s/film_%03d.png" % [out, i])
	for z: float in [0.5, 0.85, 1.6]:
		m._bf.camera.zoom_to(z)
		for f in 40:
			await process_frame
		room.set_process(false)
		var spent := Vector3i.ZERO  # looking for everyone, comparing them, moving them
		var seen := 0
		var glide := 0
		for i in 60:
			for f in 4:
				await process_frame
				var g0 := Time.get_ticks_usec()
				room._glide(1.0 - exp(-ElbowRoom.GLIDE * ElbowRoom.HZ / 60.0))
				glide += Time.get_ticks_usec() - g0
			var t0 := Time.get_ticks_usec()
			room._gather()
			var t1 := Time.get_ticks_usec()
			room._compare()
			var t2 := Time.get_ticks_usec()
			room._move(1.0 / 15.0)
			spent += Vector3i(t1 - t0, t2 - t1, Time.get_ticks_usec() - t2)
			seen += room._who.size()
		room.set_process(true)
		var all := (spent.x + spent.y + spent.z) / 60.0
		print("COST zoom=%.2f people=%d look=%.0f us %s, %.0f us a frame at 120 fps, and %.0f us a frame to glide" % [z, seen / 60, all, spent / 60, all * ElbowRoom.HZ / 120.0, glide / 240.0])


func _shot(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # only what it costs
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(path)

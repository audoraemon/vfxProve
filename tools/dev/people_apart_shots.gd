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
		var gather := 0
		var look := 0
		var walk := 0
		var seen := 0
		for i in 60:  # as many looks as in 60 / HZ seconds, as in play
			for f in int(60.0 / ElbowRoom.HZ):
				await process_frame
				var g0 := Time.get_ticks_usec()
				for p: Variant in room._who:
					if is_instance_valid(p) and p.elbow_moving:
						ElbowRoom.glide(p, 1.0 / 60.0)
				walk += Time.get_ticks_usec() - g0
			var t0 := Time.get_ticks_usec()
			room._gather()
			var t1 := Time.get_ticks_usec()
			while room._next < room._who.size():
				room._look(room._next)
				room._next += 1
			gather += t1 - t0
			look += Time.get_ticks_usec() - t1
			seen += room._who.size()
		room.set_process(true)
		print("COST zoom=%.2f people=%d gather=%.0f us, look=%.0f us, %.0f us a frame at 120 fps, and %.0f us a frame to walk" % [z, seen / 60, gather / 60.0,
			look / 60.0, (gather + look) / 60.0 * ElbowRoom.HZ / 120.0, walk / (60.0 * 60.0 / ElbowRoom.HZ)])


func _shot(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # only what it costs
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(path)

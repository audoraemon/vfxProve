extends SceneTree
# shots.gd: the light and water test's pictures in one start. -- --look=day|night [--real-light] --out=DIR [--tag=new] [--only=a,b]
const SHOTS := {"gate": [Vector2(2.7, 16.0), 1.0], "river": [Vector2(2.0, 22.0), 0.8], "ship": [Vector2(-5.0, 20.5), 1.2],
	"wide": [Vector2(1.0, 19.0), 0.5], "market": [Vector2(0.8, 2.0), 1.0], "close": [Vector2(4.4, 13.0), 2.0], "streets": [Vector2(9.5, 9.0), 1.3], "fall": [Vector2(-27.0, 3.0), 1.0]}


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.get_slice("=", 1)
	return d


func _initialize() -> void:
	create_timer(150.0 if _arg("film") != "" else 75.0).timeout.connect(quit)
	change_scene_to_file("res://scenes/town_debug.tscn")
	await create_timer(1.0).timeout
	var dbg: Node = null
	while dbg == null:
		await process_frame
		for n in root.find_children("*", "Node", true, false):
			if n.get("_crowd") != null and n.get("_hud") != null and n.get("_bf") != null:
				dbg = n
	seed(7)
	dbg._rebuild(7)
	await create_timer(3.0).timeout
	dbg._hud.visible = false
	var only := _arg("only").split(",", false)
	if _arg("fps") != "":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		for k: String in only:
			dbg._bf.camera.zoom_to(float(SHOTS[k][1]))
			dbg._bf.camera.position = (Iso.ground_to_screen(SHOTS[k][0]) + Vector2(0, -30)).round()
			await create_timer(1.0).timeout
			var ms := PackedFloat32Array()
			var t0 := Time.get_ticks_usec()
			var last := t0
			while last - t0 < 6_000_000:
				await process_frame
				var now := Time.get_ticks_usec()
				ms.append((now - last) / 1000.0)
				last = now
			ms.sort()
			print("FPS %s %s %s avg=%.1f median_ms=%.2f slow1_ms=%.2f calls=%d" % [_arg("look", "day"), _arg("tag", "new"), k, ms.size() * 1e6 / (last - t0),
				ms[ms.size() / 2], ms[int(ms.size() * 0.99)], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		quit()
		return
	# --film=SECONDS: a clip of the first --only view, 30 pictures a second (start with --fixed-fps 30).
	if _arg("film") != "":
		dbg._bf.camera.zoom_to(float(SHOTS[only[0]][1]))
		dbg._bf.camera.position = (Iso.ground_to_screen(SHOTS[only[0]][0]) + Vector2(0, -30)).round()
		for i in 20:
			await process_frame
		for i in int(float(_arg("film")) * 30.0):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [_arg("out"), i], 0.93)
		print("SHOTS filmed")
		quit()
		return
	for k: String in SHOTS:
		if not only.is_empty() and not k in only:
			continue
		dbg._bf.camera.zoom_to(float(SHOTS[k][1]))
		dbg._bf.camera.position = (Iso.ground_to_screen(SHOTS[k][0]) + Vector2(0, -30)).round()
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%s_%s_%s.png" % [_arg("out"), k, _arg("look", "day"), _arg("tag", "new")])
	print("SHOTS done, view ", dbg.get_viewport().get_visible_rect().size)
	quit()

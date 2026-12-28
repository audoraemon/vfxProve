extends SceneTree
# shots.gd: the light and water test's pictures in one start. -- --look=day|night [--real-light=off] [--city=capital] --out=DIR [--tag=new] [--only=a,b]
# [--raze=x,y,radius] brings the buildings there down first; [--cast=<power key>:x,y] casts it (<key>:house at the house nearest the view) and takes the
# [--drawn=1|2] [--again=1] [--fps=1 [--ablaze=1]]; first --only view every [--step=0.12] s for [--burst=14] pictures.
const SHOTS := {"woods": [Vector2(-20.5, -6.5), 1.0], "glade": [Vector2(10.4, 18.6), 1.5], "gate": [Vector2(2.7, 16.0), 1.0], "river": [Vector2(2.0, 22.0), 0.8], "ship": [Vector2(-5.0, 20.5), 1.2],
	"wide": [Vector2(1.0, 19.0), 0.5], "far": [Vector2(2.0, 8.0), 0.3], "market": [Vector2(0.8, 2.0), 1.0], "close": [Vector2(4.4, 13.0), 2.0], "church": [Vector2(0.8, -8.0), 1.0], "streets": [Vector2(9.5, 9.0), 1.3], "fall": [Vector2(-27.0, 3.0), 1.0], "farm": [Vector2(10.0, 27.0), 1.0], "mill": [Vector2(-15.0, 27.5), 1.0], "north": [Vector2(5.0, -26.0), 0.9],
	# The Capital's.
	"bridges": [Vector2(9.0, 8.0), 0.6], "harbour": [Vector2(30.0, 3.0), 0.6], "quay": [Vector2(31.5, -2.5), 1.0], "wash": [Vector2(-1.0, 5.5), 1.0],
	"sluice": [Vector2(-27.6, 5.5), 1.0], "old_town": [Vector2(-3.0, -13.0), 0.5], "keep": [Vector2(3.0, -23.5), 1.0], "edge": [Vector2(-46.0, 9.0), 0.6]}


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.get_slice("=", 1)
	return d


func _initialize() -> void:
	create_timer(150.0 if _arg("film") != "" else 110.0).timeout.connect(quit)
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
	if _arg("hearths") != "":  # everyone at home: every chimney smokes
		for t in root.find_children("*", "", true, false):
			if t is Town and t.smoke != null:
				t.smoke._shown.fill(ChimneySmoke.PLUME_OF[3])
				t.smoke.set_process(false)
				t.smoke.queue_redraw()
	if _arg("fps") != "":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		for k: String in only:
			dbg._bf.camera.zoom_to(float(SHOTS[k][1]))
			dbg._bf.camera.position = (Iso.ground_to_screen(SHOTS[k][0]) + Vector2(0, -30)).round()
			if _arg("ablaze") != "":  # every house in the view burns
				for b: Structure in dbg._bf.ctx.env.near(SHOTS[k][0], 5.0):
					if FireManager.burns(b):
						dbg._crowd.fires.ignite(b, 0.6)
			await create_timer(1.0).timeout
			var ms := PackedFloat32Array()
			var t0 := Time.get_ticks_usec()
			var last := t0
			while last - t0 < 5_000_000:
				await process_frame
				var now := Time.get_ticks_usec()
				ms.append((now - last) / 1000.0)
				last = now
			ms.sort()
			print("FPS %s %s %s avg=%.1f median_ms=%.2f slow1_ms=%.2f calls=%d" % [_arg("look", "day"), _arg("tag", "new"), k, ms.size() * 1e6 / (last - t0),
				ms[ms.size() / 2], ms[int(ms.size() * 0.99)], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		quit()
		return
	# --drawn=1: the drawn buildings (F7); 2: there and back. --again=1: the town torn down and built once more.
	if _arg("again") != "":
		dbg._rebuild(7)
		await create_timer(3.0).timeout
	for i in int(_arg("drawn", "0")):
		dbg._bf.ui_parent().get_node("ArtToggle").toggle()
		await create_timer(0.6).timeout
	var raze := _arg("raze").split_floats(",", false)
	if raze.size() == 3:
		var at := Vector2(raze[0], raze[1])
		var fell := 0
		for s: Structure in dbg._bf.ctx.env.structures().duplicate():
			if is_instance_valid(s) and not s.destroyed and s.center().distance_to(at) < raze[2]:
				s.damage(1.0e6, at, &"impact")
				fell += 1
		print("SHOTS razed %d" % fell)
		await create_timer(5.0).timeout
	if _arg("cast") != "":
		var c := _arg("cast").split(":")
		var at: Vector2 = SHOTS[only[0]][0]
		if c[1] == "house":
			var best := INF
			for s: Structure in dbg._bf.ctx.env.structures():
				if s.kind == Structure.Kind.HOUSE and s.center().distance_to(SHOTS[only[0]][0]) < best:
					best = s.center().distance_to(SHOTS[only[0]][0])
					at = s.center()
		else:
			at = Vector2(c[1].split_floats(",")[0], c[1].split_floats(",")[1])
		dbg._bf.camera.zoom_to(float(SHOTS[only[0]][1]))
		dbg._bf.camera.position = (Iso.ground_to_screen(SHOTS[only[0]][0]) + Vector2(0, -30)).round()
		await create_timer(0.4).timeout
		if _arg("film") != "":
			await _film(1.0)
		# "flare": a plain orange light there, no power.
		if c[0] == "flare":
			dbg._bf.ctx.lights.pulse(at, 2.0, Color(1.0, 0.55, 0.2), 1.6, 4.0)
		elif c[0] == "burn":  # the house there burns
			for b in dbg._bf.ctx.env.near(at, 1.0):
				if FireManager.burns(b):
					dbg._crowd.fires.ignite(b, 0.8)
		else:
			dbg._cast(PowerBook.get_power(c[0]), at)
		if _arg("film") != "":
			await _film(float(_arg("film")))
			print("SHOTS filmed")
			quit()
			return
		for i in int(_arg("burst", "14")):
			await create_timer(float(_arg("step", "0.12"))).timeout
			await RenderingServer.frame_post_draw
			for n in dbg.find_children("PowerLight", "", true, false):
				var moving: Array = dbg._bf.ctx.lights._lights.filter(func(l): return not l.get("static", false))
				print("SHOTS %02d lights %s buildings lit %s" % [i, moving.map(func(l): return "%s r%.1f i%.2f" % [(l.pos as Vector2).snapped(Vector2(0.1, 0.1)), l.radius, l.intensity]),
					n.lit.values().map(func(e): return "%s %.2f views %d" % [e[0].sprite.get("name", ""), e[1][0][0], e[0].sprite_views().size()])])
			root.get_texture().get_image().save_jpg("%s/cast_%s_%s_%s_%02d.jpg" % [_arg("out"), c[0], _arg("look", "day"), _arg("tag", "new"), i], 0.9)
		print("SHOTS cast ", c[0])
		quit()
		return
	# --jump=1: the camera jumps between two views; the light must be right in the very first picture (how much it differs from the third's).
	if _arg("jump") != "":
		for i in 6:
			dbg._bf.camera.zoom_to(1.0)
			dbg._bf.camera.position = (Iso.ground_to_screen(SHOTS["gate" if i % 2 == 0 else "market"][0])).round()
			var pics: Array[Image] = []
			for f in 3:
				await RenderingServer.frame_post_draw
				pics.append(root.get_texture().get_image())
			var off := [0.0, 0.0]
			for k in 2:
				for y in range(0, 1000, 10):
					for x in range(0, 1900, 10):
						off[k] += absf(pics[k].get_pixel(x, y).get_luminance() - pics[2].get_pixel(x, y).get_luminance())
			print("SHOTS jump %d first %.4f second %.4f" % [i, off[0] / 19000.0, off[1] / 19000.0])
		quit()
		return
	var views := SHOTS.duplicate()
	for v in _arg("at").split(";", false):  # --at=name:x,y,zoom;...: places of its own
		var spot := v.get_slice(":", 1).split_floats(",")
		views[v.get_slice(":", 0)] = [Vector2(spot[0], spot[1]), spot[2]]
	if dbg._crowd.get("mist") != null:  # a dawn's thick mist: the views "mist1" and "mist2"
		for i in dbg._crowd.mist.rects.size():
			views["mist%d" % (i + 1)] = [dbg._crowd.mist.rects[i].get_center(), 1.0]
		print("SHOTS mist over ", dbg._crowd.mist.rects)
	# --film=SECONDS: a clip of the first --only view (or of the --cast), 30 pictures a second (start with --fixed-fps 30).
	if _arg("film") != "":
		dbg._bf.camera.zoom_to(float(views[only[0]][1]))
		dbg._bf.camera.position = (Iso.ground_to_screen(views[only[0]][0]) + Vector2(0, -30)).round()
		await create_timer(0.7).timeout
		await _film(float(_arg("film")))
		print("SHOTS filmed")
		quit()
		return
	for k: String in views:
		if not only.is_empty() and not k in only:
			continue
		dbg._bf.camera.zoom_to(float(views[k][1]))
		dbg._bf.camera.position = (Iso.ground_to_screen(views[k][0]) + Vector2(0, -30)).round()
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%s_%s_%s.png" % [_arg("out"), k, _arg("look", "day"), _arg("tag", "new")])
	print("SHOTS done, view ", dbg.get_viewport().get_visible_rect().size)
	quit()


var _filmed := 0


func _film(seconds: float) -> void:
	for i in int(seconds * 30.0):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [_arg("out"), _filmed], 0.93)
		_filmed += 1

extends SceneTree
## Every painted mission card on one sheet, drawn by TarotCard as the World Map draws it (art review).
## usage: godot --path . --script res://tools/dev/card_art/gallery.gd -- --out=<file.png> --look=night|day   (every card that can be dealt by it)
## --only=<id>,<id> draws just those. --fan=<n> draws the cards at the size of an n-card fan (default 1); --no-ink leaves the lettering out and prints where it goes.
## The marks are samples, so each state is on show: seal, broken seal, laurel with and without a time, lost.

const SCALE := 2.0
const COLS := 6
const GAP := 10.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var look := "night"
	var fan := 1
	var inked := true
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--look="):
			look = a.trim_prefix("--look=")
		if a.begins_with("--fan="):
			fan = int(a.trim_prefix("--fan="))
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		if a == "--no-ink":
			inked = false
	var size := WorldMap.card_rect(0, fan).size
	var faces: Array[Dictionary] = []
	var god := GodSlot.make(1, "ruin", 77)
	var ids: Array = Array(MissionCardArt.PAINTED).filter(func(id: String) -> bool: return look == "day" or not MissionBook.day_only(id))
	if not only.is_empty():
		ids = Array(only)
	elif look == "night":
		ids.append(MissionCardArt.UNKNOWN)
	for k in ids.size():
		var id: String = ids[k]
		var tier := 1 if TierBook.missions(1).has(id) or id == MissionCardArt.UNKNOWN else 2
		var hunt := HuntBook.has(id)
		var crusade := CrusadeBook.is_crusade(id)
		var type := "Lantern Hunt" if hunt else ("Crusade" if crusade else TierBook.type_of(id))
		var name := "The Unknown Night" if id == MissionCardArt.UNKNOWN else MissionBook.get_mission(id).name
		var state := k % 5
		var f := TarotCard.face(MissionCard.make(id, tier, tier, hunt, crusade), name, {"type": type}, god.type, state < 2, state == 1)
		f.merge({"look": look, "cleared": state == 2 or state == 3, "best": "4:32" if state == 2 else ("12:08" if state == 3 else "")}, true)
		f["wrap_w"] = size.x
		faces.append(f)
	var rows := ceili(float(faces.size()) / float(COLS))
	var vp := SubViewport.new()
	vp.size = Vector2i((Vector2(COLS, rows) * (size + Vector2(GAP, GAP)) + Vector2(GAP, GAP)) * SCALE)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.oversampling_override = SCALE  # the lettering as crisp as the game's own scaled page
	root.add_child(vp)
	var ground := ColorRect.new()
	ground.color = Color(0.13, 0.11, 0.10)
	ground.size = Vector2(vp.size)
	vp.add_child(ground)
	for k in faces.size():
		var at := Vector2(k % COLS, k / COLS) * (size + Vector2(GAP, GAP)) + Vector2(GAP, GAP)
		if not inked:
			var L := TarotCard.front_layout(Rect2(at, size), String(faces[k].name), false, TarotCard.NAME_SIZE, size.x)
			print("place|%s|%s|%s|%s|%s" % [faces[k].name, String(faces[k].fate).replace("\n", "/"), faces[k].metal, L.banner, L.plate])
		for ink in ([false, true] if inked else [false]):
			var c := Control.new()
			c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if ink else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			c.position = at * SCALE
			c.scale = Vector2(SCALE, SCALE)
			var f := faces[k]
			c.draw.connect(func() -> void:
				if ink:
					TarotCard.draw_front_ink(c, Rect2(Vector2.ZERO, size), f, {})
				else:
					TarotCard.draw_front_art(c, Rect2(Vector2.ZERO, size), f, {"t": 0.0}))
			vp.add_child(c)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	print("gallery: %d cards, save %d" % [faces.size(), vp.get_texture().get_image().save_png(out)])
	quit()

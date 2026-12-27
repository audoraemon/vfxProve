extends "res://tools/dev/people_apart.gd"
## Dev: can a shopper be seen? Puts one townsman before (S) and beside (E) every market stall, and on every spot the city's shoppers use now, with the
## town standing still, and prints how much of him shows: his pixels as drawn against his pixels drawn on top of everything.
## Usage: godot --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/stall_spots.gd -- --window=1280x720 --id=tax_collector --city=aldermere --calm=2 --fright=0 --out=<dir>


func _look(m: Mission, what: String, seconds: float) -> void:
	if what != "calm":
		return
	for f in int(seconds * 60.0):
		await process_frame
	m._hud.visible = false
	var grid: WalkGrid = m._crowd.walk_grid()
	var who: Person = null
	for p: Variant in m._crowd.citizens:
		if is_instance_valid(p) and p.is_alive() and not p.inside and who == null and not p.is_child():
			who = p
	for p: Variant in m._crowd.citizens + m._crowd.soldiers + m._crowd.animals.animals:
		if is_instance_valid(p) and p != who:
			p.visible = false
	m._bf.camera.zoom_to(2.0)
	for f in 60:
		await process_frame
	m.process_mode = Node.PROCESS_MODE_DISABLED
	var spots: Array[Array] = []
	var at := 0
	for st: Rect2 in City.current().stalls():
		for along: float in [0.1, 0.5, 0.9]:
			for off: float in [0.15, 0.3, 0.45, 0.6]:
				spots.append(["S%d" % int(along * 10.0), at, Vector2(st.position.x + st.size.x * along, st.end.y + off)])
				spots.append(["E%d" % int(along * 10.0), at, Vector2(st.end.x + off, st.position.y + st.size.y * along)])
		at += 1
	for g: Vector2 in m._crowd.routine._stalls:
		spots.append(["now", at, g])
		at += 1
	for s in spots:
		if grid != null and not grid.walkable(s[2]):
			continue
		who.ground_pos = s[2]
		who.position = Iso.ground_to_screen(s[2]).round()
		m._bf.camera.position = who.position
		m._bf.camera.reset_smoothing()
		m._bf.camera.force_update_scroll()
		who.visible = false
		var none := await _pic()
		who.visible = true
		var seen := await _pic()
		who.z_index = 3000
		var full := await _pic()
		who.z_index = 0
		var step := Vector2.INF
		if s[0] != "now":
			step = Iso.ground_to_screen(s[2] - m._crowd.routine._stalls[s[1]]).round()  # as CityDef.stall_steps() has it
		print("SPOT %s %d (%.2f, %.2f) seen=%.0f%% step=%s" % [s[0], s[1], s[2].x, s[2].y, 100.0 * _share(none, seen, full), step])
	quit()


func _pic() -> Image:
	for f in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	var c := img.get_size() / 2
	return img.get_region(Rect2i(c - Vector2i(26, 56), Vector2i(52, 62)))


## Of the pixels he has when drawn on top of everything, how many are his as drawn.
func _share(none: Image, seen: Image, full: Image) -> float:
	var all := 0
	var his := 0
	for y in none.get_height():
		for x in none.get_width():
			var f := full.get_pixel(x, y)
			if _far(none.get_pixel(x, y), f) > 0.15:
				all += 1
				his += int(_far(seen.get_pixel(x, y), f) < 0.06)
	return float(his) / maxi(all, 1)


func _far(p: Color, q: Color) -> float:
	return absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)

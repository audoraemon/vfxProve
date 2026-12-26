extends "res://tools/dev/people_apart.gd"
## Dev: the small things that look strange in a calm town, counted twice a second and as they would be without ElbowRoom's hand in it:
## dogs and cats right behind somebody, and people in a group who turn their backs to it. With --out, pictures of the worst moments, each
## as it was and as it is.
## Usage: godot --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/town_tidy.gd -- --elbow-room --id=tax_collector [--calm=60] [--zoom=0.5]
##        [--out=<dir> --window=1920x1080 --shots=3]

var _m: Mission


func _look(m: Mission, what: String, seconds: float) -> void:
	if what != "calm":
		return
	_m = m
	m._bf.camera.zoom_to(float(_arg("--zoom", "0.5")))
	var out := _arg("--out", "")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		m._hud.visible = false
	var n := {"pets": 0, "pets_before": 0, "pets_now": 0, "stand": 0, "away_before": 0, "away_now": 0, "aside": 0.0}
	var shots := {"pet": 0, "group": 0}
	var since := {}  # pet -> how many counts in a row somebody has hidden it, before and now
	var last := {}  # pet -> where it was at the last count
	var split := {"sits": 0, "sits_before": 0, "sits_now": 0, "walks": 0, "walks_before": 0, "walks_now": 0, "long_before": 0, "long_now": 0}
	var most := int(_arg("--shots", "3"))
	for i in int(seconds * 2.0):
		if out != "" and i % 12 == 0:  # the camera goes from pet to pet
			var pets: Array = m._crowd.animals.animals.filter(func(a: Variant) -> bool: return is_instance_valid(a) and _in_view(a.foot_px()))
			if not pets.is_empty():
				m._bf.camera.position = pets[(i / 12) % pets.size()].foot_px()
				m._bf.camera.reset_smoothing()
		for f in 30:
			await process_frame
		var people: Array = []
		for e: Variant in m._bf.ctx.field.alive():
			if is_instance_valid(e) and e is Person and e.visible and not e.inside and e._seen:
				people.append(e)
		var worst := 0.0
		var spot := Vector2.INF
		for a: Variant in (m._crowd.animals.animals if m._crowd.animals != null else []):
			if not is_instance_valid(a) or not a.is_alive() or not m._bf.camera.get_viewport_rect().has_point(a.get_global_transform_with_canvas().origin):
				continue
			n.pets += 1
			n.aside += a.elbow.length()
			var was := _behind(a.foot_px() - a.elbow, people)
			var now := _behind(a.foot_px(), people)
			n.pets_before += int(was > 0.25)
			n.pets_now += int(now > 0.25)
			var id: int = a.get_instance_id()
			var kind := "walks" if last.has(id) and last[id].distance_to(a.ground_pos) > 0.1 else "sits"
			last[id] = a.ground_pos
			split[kind] += 1
			split[kind + "_before"] += int(was > 0.25)
			split[kind + "_now"] += int(now > 0.25)
			var run: Vector2i = since.get(id, Vector2i.ZERO)
			run = Vector2i(run.x + 1 if was > 0.25 else 0, run.y + 1 if now > 0.25 else 0)
			since[id] = run
			split.long_before += int(run.x >= 3)
			split.long_now += int(run.y >= 3)
			if was - now > worst and _in_view(a.foot_px()) and _in_view(a.foot_px() - a.elbow):
				worst = was - now
				spot = a.foot_px()
		if out != "" and worst > 0.4 and shots.pet < most and i > 8 and i % 12 > 5:
			shots.pet += 1
			await _pair(spot, "%s/pet%d" % [out, shots.pet])
		var turned := {}
		for p: Person in people:
			if p.soldier or p.mind != Person.Mind.CALM or p._stride or p._still_t < 1.0 or p.talking or p.has_goal():
				continue
			var to := Vector2.ZERO
			for q: Person in people:
				var off: Vector2 = (q.foot_px() - p.foot_px()) * Vector2(1.0, 2.0)
				if q != p and q._still_t >= 1.0 and off.length() < ElbowRoom.COMPANY and off.length() > 1.0:
					to += off / off.length_squared()
			if to == Vector2.ZERO:
				continue
			n.stand += 1
			var was := _away(to, (2 if p._back else 0) + (0 if p._facing > 0 else 1))
			n.away_before += int(was)
			n.away_now += int(_away(to, p.drawn_facing()))
			if was:
				var c := Vector2i((p.foot_px() / 48.0).floor())
				turned[c] = turned.get(c, 0) + 1
		if out != "" and i in [20, 60, 100]:
			var stalls: Rect2 = TownLayout.STALLS[0]
			for r: Rect2 in TownLayout.STALLS:
				stalls = stalls.merge(r)
			await _pair(Iso.ground_to_screen(stalls.get_center()), "%s/market%d" % [out, i])
		for c: Vector2i in turned:
			if out != "" and turned[c] >= 2 and shots.group < most and i > 8:
				shots.group += 1
				await _pair((Vector2(c) + Vector2(0.5, 0.5)) * 48.0, "%s/group%d" % [out, shots.group])
				break
	print("TIDY pets seen %d: behind somebody %.1f%% before, %.1f%% now; %.1f px aside. In company %d: turned away %.1f%% before, %.1f%% now" % [
		n.pets, 100.0 * n.pets_before / maxi(n.pets, 1), 100.0 * n.pets_now / maxi(n.pets, 1), n.aside / maxi(n.pets, 1),
		n.stand, 100.0 * n.away_before / maxi(n.stand, 1), 100.0 * n.away_now / maxi(n.stand, 1)])
	print("TIDY pets that sit %d: %.1f%% before, %.1f%% now; that walk %d: %.1f%% before, %.1f%% now; hidden for a second and longer: %.1f%% before, %.1f%% now" % [
		split.sits, 100.0 * split.sits_before / maxi(split.sits, 1), 100.0 * split.sits_now / maxi(split.sits, 1),
		split.walks, 100.0 * split.walks_before / maxi(split.walks, 1), 100.0 * split.walks_now / maxi(split.walks, 1),
		100.0 * split.long_before / maxi(n.pets, 1), 100.0 * split.long_now / maxi(n.pets, 1)])


static func _behind(at: Vector2, people: Array) -> float:
	var most := 0.0
	for p: Person in people:
		most = maxf(most, ElbowRoom._hides(at - p.foot_px()))
	return most


## Whether nothing built stands before this point of the screen: no box of the town's plan down the slope from it, as high as the picture of
## it may be.
static func _in_view(at: Vector2) -> bool:
	var g := Iso.screen_to_ground(at)
	for s: Dictionary in TownLayout.structures():
		if s.height < 8.0:
			continue
		var b: Rect2 = s.rect.grow(0.15)
		var t := 0.0
		while t * 32.0 < s.height + 24.0:
			if b.has_point(g + Vector2(t, t)):
				return false
			t += 0.1
	return true


static func _away(to: Vector2, face: int) -> bool:
	return Vector2(1.0 if face % 2 == 0 else -1.0, -1.0 if face >= PeopleArt.Facing.NE else 1.0).normalized().dot(to.normalized()) < -0.2


## The same moment twice, close up: without the pets' steps aside and the turned heads, and with them.
func _pair(at: Vector2, path: String) -> void:
	var zoom: float = _m._bf.camera.zoom.x
	var from: Vector2 = _m._bf.camera.position
	_m.process_mode = Node.PROCESS_MODE_DISABLED
	_m._bf.camera.process_mode = Node.PROCESS_MODE_ALWAYS
	_m._bf.camera.zoom_to(2.4)
	_m._bf.camera.position = at.round()
	_m._bf.camera.reset_smoothing()
	for f in 40:
		await process_frame
	await _shot(path + "_after.png")
	var kept := {}
	for a: Variant in _m._crowd.animals.animals:
		if is_instance_valid(a):
			kept[a] = a.elbow
			a.elbow = Vector2.ZERO
			a.sync_position()
	var gaze := {}
	for p: Variant in _m._crowd.citizens:
		if is_instance_valid(p):
			gaze[p] = p.elbow_gaze
			p.elbow_gaze = -1
			p.queue_redraw()
	for f in 3:
		await process_frame
	await _shot(path + "_before.png")
	for a: Animal in kept:
		a.elbow = kept[a]
		a.sync_position()
	for p: Person in gaze:
		p.elbow_gaze = gaze[p]
		p.queue_redraw()
	_m._bf.camera.zoom_to(zoom)
	_m._bf.camera.position = from
	_m._bf.camera.reset_smoothing()
	_m.process_mode = Node.PROCESS_MODE_INHERIT
	for f in 10:
		await process_frame


func _shot(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(path)

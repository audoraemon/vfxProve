extends RefCounted
## Dev only (the town debug scene's --capture-houses): review captures of House Life (docs/superpowers/specs/2026-12-01-kak-house-life-
## design.md). Builds nothing of its own: it takes the town the debug scene built (--look=day|night), forces each state through the
## people's flags and the registry's signals, steps frames with HouseLife.moving on, and saves one PNG per state (prefix day_ or night_)
## plus two animated strips (a horizontal sheet of frames: a shadow crossing a full house's window, a door opening). Gameplay code is
## untouched; every force is re-applied each frame while a shot is staged. Files go to res://captures.

var d: Node
var prefix := ""
var _headless := DisplayServer.get_name() == "headless"
var reg: HouseRegistry
var life: HouseLife
var crowd: Crowd
var bf: Battlefield
## Houses whose people are forced: Structure -> {"n": inside, "show_out": bool, "door": bool}.
var _forced := {}
## Extra per-frame hold callables.
var _holds: Array[Callable] = []
## People already used (so two states never share someone).
var _used := {}


func run(dbg: Node) -> void:
	d = dbg
	bf = d._bf
	crowd = d._crowd
	var town: Town = d._town
	reg = town.houses
	life = town.house_life
	prefix = "night" if town.look == Town.Look.NIGHT else "day"
	if reg == null or life == null:
		push_error("capture-houses: no House Life in this look")
		await bf.quit(1)
		return
	HouseLife.moving = true
	await d.get_tree().create_timer(TownFloor.BAND_DELAY + 2.0).timeout
	var dw := _dwellings()
	print("capture-houses: %d dwellings, look %s" % [dw.size(), prefix])
	var big := dw.filter(func(s: Structure) -> bool: return reg.capacity(s) >= 4)
	print("capture-houses: %d with a family of 4 or more" % big.size())
	var g1 := _cluster(big if big.size() >= 4 else dw, 4, Callable())
	var g2 := _cluster((big if big.size() >= 8 else dw).filter(func(s: Structure) -> bool: return not g1.has(s)), 4, Callable())
	for s: Structure in g1 + g2:
		print("  house %s cap %d at %s" % [s.name, reg.capacity(s), s.footprint.position])
	# 1. empty / few / half / full, side by side
	_state_row(g1, [0.0, 1.0, 0.5, 1.0])
	await _shot(g1, "counts", 90)
	# 2. dead family (door ajar) and fled family (door wide open), a full house and a few beside them; framed on the two, then at
	# zoom 0.5
	_kill(g1[0])
	_flee(g1[1])
	_forced[g1[2]] = {"n": reg.capacity(g1[2]), "show_out": false}
	_forced[g1[3]] = {"n": 1, "show_out": false}
	await _shot([g1[0], g1[1]], "dead_fled", 100, 3.2, 24.0)
	# the same two at zoom 0.5 (the far end of play): the doors must still read there
	_frame_cam([g1[0], g1[1]], 24.0)
	bf.camera.zoom_to(0.5)
	await _frames(10)
	if not _headless:
		await bf.save_capture("%s_dead_fled_z05.png" % prefix)
	_release()
	# 3. day life: the four houses with the most washing, boxes, cats and dogs (needs the DAY look)
	var life_cands := dw.filter(func(s: Structure) -> bool: return not g1.has(s))
	var g3 := _cluster(life_cands, 4, _day_bonus)
	_forced.clear()
	await _shot(g3, "daylife", 200)
	# 4. fear at night: lived-in houses, then a danger lands beside them
	_state_row(g2, [1.0, 0.5, 1.0, 0.34])
	await _frames(100)
	var pts: Array[Vector2] = [_mean_ground(g2)]
	crowd.danger_landed.emit("capture", pts, 2.0)
	await _frames(25)
	await _shot(g2, "fear_dark", 1)
	var seen_candle := false
	for i in 400:
		await _frames(1)
		for s: Structure in g2:
			var r: HouseLife.Rec = life._by.get(s)
			if r != null and r.fear_t > r.fear_dark + 0.3 and r.fear_t < r.fear_dark + 1.4 and s.house_lit == 1:
				seen_candle = true
		if seen_candle:
			break
	print("capture-houses: candle phase reached: ", seen_candle)
	await _shot(g2, "fear_candle", 1)
	await _frames(240)
	# 5. hover: a dwelling, rings on its residents (some inside, the rest out in front of the door)
	var hs: Structure = g2[1]
	_forced[hs] = {"n": 1, "show_out": true, "door": true}
	var hov := _find(HouseHover) as HouseHover
	await _frames(40)
	if hov != null:
		hov.pin(hs)
	await _shot([hs], "hover", 30, 2.4)
	if hov != null:
		hov.clear()
	_release()
	# 6. two strips: a full house at night (a shadow crosses a window) and a door opening
	var fh: Structure = g2[2]
	_forced[fh] = {"n": reg.capacity(fh), "show_out": false}
	await _frames(100)
	await _strip(fh, "anim_shadow", "shadow")
	await _strip(fh, "anim_door", "door")
	_release()
	# 7. shelters: a frightened tavern (fast flicker), the full cathedral (75 percent or more)
	var shelters := reg.houses().filter(func(s: Structure) -> bool: return reg.is_shelter(s) and not reg.is_dwelling(s))
	var tavern: Structure = null
	var temple: Structure = null
	for s: Structure in shelters:
		if (s.role == &"temple" or s.kind == Structure.Kind.TEMPLE) and temple == null:
			temple = s
		elif s.art_tag in [&"tavern", &"workshop"] and tavern == null:
			tavern = s
	if tavern == null:
		for s: Structure in shelters:
			if s != temple:
				tavern = s
				break
	print("capture-houses: tavern ", tavern, " temple ", temple)
	if tavern != null:
		_shelter(tavern, int(ceil(ShelterManager.capacity(tavern) * 0.6)), true)
		await _shot([tavern], "shelter_frightened", 60, 2.4)
		_unshelter(tavern)
	if temple != null:
		_shelter(temple, int(ceil(ShelterManager.capacity(temple) * 0.85)), false)
		await _shot([temple], "cathedral", 60, 1.6)
		_unshelter(temple)
	# 8. trapped dust over a ruin: a dwelling falls with two people under it and no squad to dig
	var ruin: Structure = g3[0] if g3.size() > 0 else dw[0]
	ruin = (dw.filter(func(s: Structure) -> bool: return not g1.has(s) and not g2.has(s) and not g3.has(s)) + [ruin])[0]
	var folk := reg.residents(ruin)
	if crowd.rescue != null:
		crowd.rescue.squads.clear()
	ruin.destroy(ruin.center(), &"stone")
	await _frames(240)
	var trapped_p: Array = []
	for p in folk:
		if p.is_alive() and trapped_p.size() < 2:
			trapped_p.append(p)
	if crowd.rescue != null:
		crowd.rescue.trap(trapped_p, ruin)
		_holds.append(func() -> void:
			for t: Dictionary in crowd.rescue.trapped:
				t.left = 100.0)
	var got := false
	for i in 400:
		await _frames(1)
		if life.dust_count() > 0:
			got = true
			break
	print("capture-houses: trapped %d, dust seen %s" % [trapped_p.size(), got])
	await _frames(22)
	await _shot([ruin], "trapped_dust", 1, 0.7)
	await bf.quit()


func _dwellings() -> Array:
	var out: Array = []
	for s in reg.houses():
		if reg.is_dwelling(s) and not s.destroyed and not reg.residents(s).is_empty():
			out.append(s)
	return out


func _find(cls: Variant) -> Node:
	for n in d._town._look_nodes:
		if is_instance_of(n, cls):
			return n
	return null


## The `k` houses nearest each other (the best seed's nearest neighbours), the more a house's `bonus` the better; left to right.
func _cluster(cands: Array, k: int, bonus: Callable) -> Array:
	var best: Array = []
	var best_score := INF
	for seed_s: Structure in cands:
		var others := cands.duplicate()
		others.erase(seed_s)
		others.sort_custom(func(a: Structure, b: Structure) -> bool:
			return a.center().distance_to(seed_s.center()) < b.center().distance_to(seed_s.center()))
		var pick: Array = [seed_s] + others.slice(0, k - 1)
		var score := 0.0
		for s: Structure in pick:
			score += s.center().distance_to(seed_s.center())
			if bonus.is_valid():
				score -= 3.0 * float(bonus.call(s))
		if score < best_score:
			best_score = score
			best = pick
	best.sort_custom(func(a: Structure, b: Structure) -> bool: return Iso.ground_to_screen(a.center()).x < Iso.ground_to_screen(b.center()).x)
	return best


func _day_bonus(s: Structure) -> float:
	var dl := _find(HouseDayLife) as HouseDayLife
	var dg := _find(HouseDogs) as HouseDogs
	var n := 0.0
	if dl != null:
		n += (1.0 if dl.has_line(s) else 0.0) + (1.0 if dl.has_boxes(s) else 0.0) + (1.0 if dl.cat_here(s) else 0.0)
	if dg != null and dg.dog_of(s) != null:
		n += 1.0
	return n


func _mean_ground(hs: Array) -> Vector2:
	var m := Vector2.ZERO
	for s: Structure in hs:
		m += s.center()
	return m / maxf(hs.size(), 1)


## Forces house k to hold `shares[k]` of its family inside (1.0 = all, 0.0 = none, other values at least one).
func _state_row(hs: Array, shares: Array) -> void:
	_forced.clear()
	for i in hs.size():
		var cap := reg.capacity(hs[i])
		var n := 0
		if float(shares[i]) >= 1.0:
			n = cap
		elif float(shares[i]) > 0.0:
			n = maxi(1, int(round(cap * float(shares[i]))))
			if float(shares[i]) < 0.4:
				n = 1
		_forced[hs[i]] = {"n": n, "show_out": false}


func _kill(s: Structure) -> void:
	_forced.erase(s)
	for p in reg.residents(s):
		p.night_indoors = false
		p.inside = false
		p.die(&"fire")
		p.visible = false


func _flee(s: Structure) -> void:
	_forced.erase(s)
	for p in reg.residents(s):
		p.night_indoors = false
		p.inside = false
		p.visible = false
		crowd.escaped.emit(p)
	_holds.append(func() -> void:
		for p in reg.residents(s):
			p.visible = false)


func _release() -> void:
	for s: Structure in _forced.keys():
		if not is_instance_valid(s):
			continue
		for p in reg.residents(s):
			p.night_indoors = false
			p.inside = false
			p.visible = true
	_forced.clear()
	_holds.clear()


## Fills a shelter with `n` citizens (frightened or calm) and holds them there.
func _shelter(s: Structure, n: int, frightened: bool) -> void:
	var e: Dictionary = crowd.shelters.shelters[s]
	var who: Array = []
	for p in crowd.citizens:
		if who.size() >= n:
			break
		if is_instance_valid(p) and p.is_alive() and not _used.has(p.get_instance_id()) and reg.house_of(p) != null and not reg.house_of(p).destroyed:
			who.append(p)
			_used[p.get_instance_id()] = true
	e.inside = who
	for p in who:
		p.inside = true
		p.visible = false
		p.ground_pos = s.center()
		crowd.shelters._calm.erase(p.get_instance_id())
		if not frightened:
			crowd.shelters._calm[p.get_instance_id()] = true
	_holds.append(func() -> void:
		e.clear = 0.0
		for p in who:
			if is_instance_valid(p):
				p.inside = true
				p.visible = false
				p.mind = Person.Mind.SHELTER if frightened else Person.Mind.CALM)


func _unshelter(s: Structure) -> void:
	var e: Dictionary = crowd.shelters.shelters[s]
	for p in e.inside:
		if is_instance_valid(p):
			p.inside = false
			p.visible = false
	e.inside = []
	_holds.clear()


## Re-applies every forced state and hold, then lets a frame pass; `n` times.
func _frames(n: int) -> void:
	for i in n:
		for s: Structure in _forced.keys():
			if is_instance_valid(s):
				_apply(s, _forced[s])
		for c in _holds:
			c.call()
		await d.get_tree().process_frame


func _apply(s: Structure, f: Dictionary) -> void:
	var i := 0
	var door := reg.door_point(s)
	for p in reg.residents(s):
		if not p.is_alive():
			continue
		if i < int(f.n):
			p.night_indoors = true
			p.inside = true
			p.visible = false
		else:
			p.night_indoors = false
			p.rest_indoors = false
			p.inside = false
			if bool(f.get("show_out", false)):
				p.visible = true
				p.ground_pos = door + Vector2(0.55 * (float(i) - 1.0), 0.9 + 0.25 * float(i % 2))
				p._sync_position()
			else:
				p.visible = false
		i += 1


## Frames the houses' outlines; returns the image pixels per world pixel.
func _frame_cam(hs: Array, pad := 60.0, max_zoom := 3.2) -> float:
	var box := Rect2()
	var first := true
	for s: Structure in hs:
		for q in TownDecor._silhouette(s.footprint, s.height):
			if first:
				box = Rect2(q, Vector2.ZERO)
				first = false
			else:
				box = box.expand(q)
	var vp: Vector2 = d.get_viewport().get_visible_rect().size
	var z := minf(minf(vp.x / (box.size.x + pad), vp.y / (box.size.y + pad)), max_zoom)
	bf.camera.zoom_to(z / bf.camera.view_fit)
	bf.camera.position = box.get_center().round()
	return z


func _shot(hs: Array, name: String, settle: int, max_zoom := 3.2, pad := 60.0) -> void:
	_frame_cam(hs, pad, max_zoom)
	await _frames(settle)
	if _headless:
		return  # a dry run: states are staged and logged, nothing is rendered
	await bf.save_capture("%s_%s.png" % [prefix, name])


## A horizontal sheet of 10 frames cropped round `s`: a shadow crossing a window, or a door opening and shutting.
func _strip(s: Structure, name: String, what: String) -> void:
	var z := _frame_cam([s], 24.0, 4.5)
	await _frames(20)
	var r: HouseLife.Rec = life._by.get(s)
	if what == "shadow":
		if r != null:
			r.shadow_wait = 0.02
	else:
		var who := reg.residents(s)
		if not who.is_empty():
			reg.came_out.emit(s, who[0])
	var frames: Array[Image] = []
	var step_frames := 7 if what == "shadow" else 5
	for i in 10:
		if not _headless:
			await RenderingServer.frame_post_draw
			frames.append(d.get_tree().root.get_texture().get_image())
		await _frames(step_frames)
	if _headless:
		return
	var w := frames[0].get_width()
	var h := frames[0].get_height()
	var vp: Vector2 = d.get_viewport().get_visible_rect().size
	var ppw := float(w) / vp.x * z
	var box := TownDecor._silhouette(s.footprint, s.height)
	var bb := Rect2(box[0], Vector2.ZERO)
	for q in box:
		bb = bb.expand(q)
	var cw := mini(int((bb.size.x + 24.0) * ppw), w)
	var ch := mini(int((bb.size.y + 24.0) * ppw), h)
	var crop := Rect2i((w - cw) / 2, (h - ch) / 2, cw, ch)
	var sheet := Image.create(cw * frames.size(), ch, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		frames[i].convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(frames[i], crop, Vector2i(i * cw, 0))
	var dir := ProjectSettings.globalize_path("res://captures")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("%s_%s.png" % [prefix, name])
	sheet.save_png(path)
	print("captured ", path)

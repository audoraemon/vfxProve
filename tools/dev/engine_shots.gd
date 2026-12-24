extends SceneTree
## Dev capture for the siege engines drawn from their parts (Crusade War 4 C2): each engine alone on flat ground, put into the poses the motion curves reach (the ram's wind-up, top
## and blow; the catapult's reload, load, slam and hop; the tower rolling, docking and docked), by DAY and NIGHT, at zoom 1 and close. Windowed (a GPU), not headless.
## Usage: godot --path . --resolution 640x360 -s tools/dev/engine_shots.gd -- --out=C:/some/dir [--zoom=1,4] [--facing=se|sw]
## `--crews` also shoots each engine with its crew at work (CW4 C3: crusader footmen pushing, hauling and loading, the loader with the stone in his hands).
## One PNG per engine x pose x light x zoom, named <engine>_<pose>_<day|night>_z<zoom>.png. Uses no save file.

var _out := "res://captures/engine_shots"
var _zooms: Array[float] = [1.0, 4.0]
var _west := false
var _crews := false


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--zoom="):
			_zooms.clear()
			for z in a.substr(7).split(","):
				_zooms.append(float(z))
		elif a == "--facing=sw":
			_west = true
		elif a == "--crews":
			_crews = true
	DirAccess.make_dir_recursive_absolute(_out)
	SpriteArt.set_enabled(true)
	_run.call_deferred()


func _run() -> void:
	var root := get_root()
	var world := Node2D.new()
	root.add_child(world)
	var ground := ColorRect.new()
	ground.color = Color("5d7f48")
	ground.position = Vector2(-600, -400)
	ground.size = Vector2(1200, 800)
	world.add_child(ground)
	var shade := CanvasModulate.new()
	world.add_child(shade)
	var cam := Camera2D.new()
	world.add_child(cam)
	cam.make_current()
	var road := PackedVector2Array([Vector2(-4.0, 0.0), Vector2(6.0, 0.0)])
	if _west:
		road = PackedVector2Array([Vector2(6.0, 0.0), Vector2(-4.0, 0.0)])
	var ram := WarRam.new().setup(null, world, road, null)
	ram.visible = false
	var tower := WarTower.new().setup_tower(null, world, road, road[road.size() - 1], null)
	tower.visible = false
	var cat := WarCatapult.new().setup(null, world, road, road[road.size() - 1], null)
	cat.visible = false
	for night in [false, true]:
		shade.color = Color(0.48, 0.55, 0.9) if night else Color.WHITE
		ground.color = Color("2c4234") if night else Color("5d7f48")
		for zoom in _zooms:
			cam.zoom = Vector2(zoom, zoom)
			for pose in _ram_poses():
				await _shoot(ram, cam, "ram_%s" % pose[0], night, zoom, func() -> void: _ram_pose(ram, pose))
			for pose in _cat_poses():
				await _shoot(cat, cam, "catapult_%s" % pose[0], night, zoom, func() -> void: _cat_pose(cat, pose))
			for pose in _tower_poses():
				await _shoot(tower, cam, "tower_%s" % pose[0], night, zoom, func() -> void: _tower_pose(tower, pose))
	if _crews:
		await _crew_shots(world, cam, shade, ground, ram, cat, tower)
	quit()


## The crews at work beside each engine: footmen put where WarRig.crew_offset stands them, showing the move the director would give them.
func _crew_shots(world: Node2D, cam: Camera2D, shade: CanvasModulate, ground: ColorRect, ram: WarRam, cat: WarCatapult, tower: WarTower) -> void:
	var push := PeopleArt.ANIMS.find(&"push")
	var haul := PeopleArt.ANIMS.find(&"haul")
	var load_i := PeopleArt.ANIMS.find(&"load")
	var cases := [
		["ram_push", ram, &"ram", 4, push, 0.0, func() -> void: _ram_pose(ram, ["roll", INF, INF])],
		["ram_haul_a", ram, &"ram", 4, haul, 0.25, func() -> void: _ram_pose(ram, ["windup", 0.6, INF])],
		["ram_haul_b", ram, &"ram", 4, haul, 0.75, func() -> void: _ram_pose(ram, ["windup", 0.2, INF])],
		["tower_push", tower, &"tower", 3, push, 0.0, func() -> void: _tower_pose(tower, ["roll_b", 0.55, INF])],
		["catapult_winch", cat, &"catapult", 4, haul, 0.3, func() -> void: _cat_pose(cat, ["winch_b", 8.0, INF])],
		["catapult_load_a", cat, &"catapult", 4, load_i, 0.1, func() -> void: _cat_pose(cat, ["load_a", 10.0, INF])],
		["catapult_load_b", cat, &"catapult", 4, load_i, 0.4, func() -> void: _cat_pose(cat, ["load_b", 10.5, INF])],
		["catapult_load_c", cat, &"catapult", 4, load_i, 0.7, func() -> void: _cat_pose(cat, ["load_c", 11.0, INF])],
		["catapult_load_d", cat, &"catapult", 4, load_i, 0.95, func() -> void: _cat_pose(cat, ["load_c", 11.4, INF])],
		["catapult_loaded", cat, &"catapult", 4, -1, 0.0, func() -> void: _cat_pose(cat, ["loaded", 12.2, INF])]]
	for night in [false, true]:
		shade.color = Color(0.48, 0.55, 0.9) if night else Color.WHITE
		ground.color = Color("2c4234") if night else Color("5d7f48")
		for zoom in _zooms:
			cam.zoom = Vector2(zoom, zoom)
			for c in cases:
				var eng: Node2D = c[1]
				var folk: Array[Person] = []
				for k in int(c[3]):
					var p := Person.new()
					p.design_wanted = "crusader_footman"
					p.setup_person(true, Vector2.ZERO, null)
					p.set_process(false)
					world.add_child(p)
					folk.append(p)
				var set_pose := func() -> void:
					(c[6] as Callable).call()
					var n := folk.size()
					var face := -1 if _west else 1
					var hands := PackedVector2Array()
					for k in n:
						var p: Person = folk[k]
						p.ground_pos = eng.ground_pos + eng.crew_stand(k, n)
						p.position = Iso.ground_to_screen(p.ground_pos)
						p._facing = face
						p._back = false
						var anim: int = c[4]
						var loader: bool = c[2] == &"catapult" and k == n - 1
						if c[2] == &"ram" and anim == haul and k < n - 2:
							anim = push  # the ram's pushers keep pushing: two ropemen haul
						if anim == load_i and not loader:
							anim = haul
						if anim == haul and loader:
							anim = -1
						if anim >= 0:
							p.show_crew(anim, 99.0, float(c[5]) if (anim != push) else -1.0, face)
						if anim == haul:
							hands.append(p.position - eng.position + WarRig.hand_px(&"haul", _west))
					if eng is WarRam or eng is WarCatapult:
						if hands.is_empty():
							eng.rope.clear()
						else:
							eng.rope.set_hands(hands, 2.0 if float(c[5]) < 0.3 else 0.0)
				await _shoot(eng, cam, "crew_%s" % c[0], night, zoom, set_pose)
				for p in folk:
					p.queue_free()


func _shoot(e: Node2D, cam: Camera2D, tag: String, night: bool, zoom: float, set_pose: Callable) -> void:
	e.visible = true
	set_pose.call()
	cam.position = e.position + Vector2(0, -16)
	e.queue_redraw()
	for f in 3:
		await process_frame
		set_pose.call()
		e.queue_redraw()
	await process_frame
	var img := get_root().get_texture().get_image()
	img.save_png("%s/%s_%s_z%d.png" % [_out, tag, "night" if night else "day", int(zoom)])
	e.visible = false


## [name, seconds to the blow (INF none), seconds since the blow (INF none)].
func _ram_poses() -> Array:
	return [["roll", INF, INF], ["windup", 0.45, INF], ["top", WarRig.STRIKE, INF], ["blow", 0.0, 0.02], ["recoil", INF, 0.12]]


func _ram_pose(ram: WarRam, pose: Array) -> void:
	ram._s = ram._road_len
	ram._broken = false
	ram.ground_pos = ram._point(ram._s)
	ram._clock = 20.0
	ram._rolled = 22.0
	var to: float = pose[1]
	var since: float = pose[2]
	ram._strike_in = to if to < INF else WarRam.RAM_STRIKE
	ram._last_strike = ram._clock - since if since < INF else -100.0
	if pose[0] == "roll":
		ram._s = ram._road_len * 0.5
		ram.ground_pos = ram._point(ram._s)
	ram._sync_position()


## [name, t since the last landing (INF: use release), seconds since the release (INF none), seconds to the release].
func _cat_poses() -> Array:
	return [["roll", -1.0, INF], ["set", 0.2, INF], ["winch_a", 3.0, INF], ["winch_b", 8.0, INF], ["load_a", 10.0, INF], ["load_b", 10.5, INF], ["load_c", 11.0, INF], ["loaded", 12.2, INF], ["slam", -1.0, 0.1], ["hop", -1.0, 0.05], ["rel0", -1.0, 0.0], ["rel1", -1.0, 1.0 / 60.0], ["rel2", -1.0, 2.0 / 60.0], ["rel3", -1.0, 3.0 / 60.0], ["rel4", -1.0, 4.0 / 60.0], ["spent", -1.0, 0.7]]


func _cat_pose(cat: WarCatapult, pose: Array) -> void:
	cat._has_thrown = pose[0] != "roll" and pose[0] != "set"  # the first stone came loaded
	cat._clock = 30.0
	cat._emplaced = pose[0] != "roll"
	cat._set_at = cat._clock - 3.0 if pose[0] != "set" else cat._clock - 0.2
	cat._s = cat._road_end_s * (0.5 if pose[0] == "roll" else 1.0)
	cat.ground_pos = WarCatapult._point_on(cat._road, cat._s)
	cat._rolled = 26.0
	var since: float = pose[2]
	if since < INF:
		cat._arm_loosed = since < 0.9
		cat._released_at = cat._clock - since
		cat._next_in = 0.0 if since < 0.9 else WarCatapult.CATAPULT_EVERY
	else:
		cat._arm_loosed = false
		cat._released_at = -100.0
		var t: float = pose[1]
		cat._next_in = WarCatapult.CATAPULT_EVERY - t if t >= 0.0 else -1.0
	cat._sync_position()


## [name, rolled s (distance along the road), seconds since the dock (INF: not docked)].
func _tower_poses() -> Array:
	return [["roll_a", 0.2, INF], ["roll_b", 0.55, INF], ["dock_0", 1.0, 0.0], ["dock_a", 1.0, 0.15], ["dock_b", 1.0, 0.3], ["dock_c", 1.0, 0.45], ["dock_down", 1.0, 0.6], ["docked", 1.0, 3.0]]


func _tower_pose(tw: WarTower, pose: Array) -> void:
	var k: float = pose[1]
	tw._s = tw._road_len * k
	tw.ground_pos = tw._point(tw._s)
	tw._rolled = 30.0 + 40.0 * k
	var since: float = pose[2]
	tw._dock_clock = since if since < INF else 0.0
	tw._sync_position()

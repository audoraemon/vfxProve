extends "res://tools/dev/cw4_shots.gd"
## Dev: photographs the War Field's ground: the whole map, and its places close, at --sec=<battle second> (default 2: nobody in the way). --out=<dir>.
func _crusade(which: String) -> void:
	if which != "field":
		await super(which)
		return
	var args := OS.get_cmdline_user_args()
	_out = String(Battlefield.arg_value(args, "--out"))
	_prefix = String(Battlefield.arg_value(args, "--prefix"))
	DirAccess.make_dir_recursive_absolute(_out)
	_dir = (mission._rules as Rules).director as CrusadeDirector
	(mission._rules as Rules).free_play = true
	mission._bench_zoomed = true
	if not _crusade_captains():
		return
	if "--wade" in args:
		await _wade()
		return
	var sec := String(Battlefield.arg_value(args, "--sec"))
	var views := String(Battlefield.arg_value(args, "--views"))  # (only these places, by name)
	await _await_battle(func() -> bool: return _dir.elapsed >= (float(sec) if sec != "" else 2.0), INF)
	while WarGround.painting > 0:
		await process_frame
	if "--floor" in args:  # the ground's own picture, whole
		town_art()._ground.texture().get_image().save_png(_out.path_join(_prefix + "floor.png"))
		print("FLOOR origin %s" % str(town_art()._ground.texture_origin()))
	if town_art().tread != null:  # what the feet have left so far, white where it is mud
		town_art().tread.texture().get_image().save_png(_out.path_join(_prefix + "tread.png"))
		print("FIELD marks: %d in the air, arrows %s" % [_dir.dust.live() if _dir.dust != null else -1, town_art().arrows.counts()])
	if "--homes" in args:  # the village, the town behind the wall, and the wall with the men on it
		for s: Array in [["village", Vector2(-24.0, 21.0), 1.5], ["river_mill", Vector2(-12.0, 24.0), 1.5], ["town", Vector2(43.0, 2.0), 0.7], ["town_all", Vector2(40.0, 0.0), 0.5], ["church", Vector2(45.0, -8.0), 1.0], ["village_all", Vector2(-24.0, 20.0), 0.8], ["street", Vector2(43.0, 0.0), 1.4],
				["square", Vector2(40.0, 9.0), 1.5], ["corner", Vector2(38.0, -18.0), 1.2], ["wall", Vector2(35.5, 7.0), 2.0], ["gatehouse", Vector2(35.5, 0.0), 2.4], ["town_s", Vector2(42.0, 20.0), 1.0]]:
			await _shoot(s[0], s[1], s[2])
		town_art().set_gate(3)
		await _shoot("gate_hurt", Vector2(35.5, 0.0), 2.4)
		town_art().set_gate(0)
		await _shoot("gate_down", Vector2(35.5, 0.0), 2.4)
		print("FIELD done")
		return
	if "--high" in args:
		for s: Array in [["falls", Vector2(-9.0, -28.0), 1.5], ["terraces", Vector2(-21.0, -28.0), 1.5], ["mill", Vector2(9.0, -28.0), 1.4], ["wood", Vector2(2.0, 17.0), 1.3],
				["grove", Vector2(13.0, 17.5), 1.6], ["west", Vector2(-43.0, -4.0), 1.0], ["south", Vector2(-18.0, 28.0), 1.0], ["north", Vector2(-4.0, -27.0), 0.6]]:
			await _shoot(s[0], s[1], s[2])
		print("FIELD done")
		return
	for s: Array in ([["n_edge", Vector2(-10, -30), 0.5], ["s_edge", Vector2(-10, 20), 0.5], ["e_edge", Vector2(34, -16), 0.5], ["w_edge", Vector2(-34, 0), 0.5], ["all", Vector2.ZERO, 0.35],
			["far_n", Vector2(6, -30), 0.35]] if "--edges" in args else [["whole", Vector2.ZERO, 0.4], ["ford", _dir.field.ford().get_center(), 2.0], ["bridge", _dir.field.ford().get_center() + Vector2(0.0, 2.0), 1.1], ["hill", WarField.HILL.get_center(), 1.6], ["wood", WarField.WOOD.get_center(), 1.6],
			["gate", Vector2(30, 0), 1.6], ["camp", Vector2(-34, 0), 1.6], ["mid", Vector2(8, 0), 1.6], ["play", Vector2(18, 0), 1.0]]):
		if views != "" and not s[0] in views.split(","):
			continue
		await _shoot(s[0], s[1], s[2])
	print("FIELD done")


## Where the player's own camera would come to rest (Mission.clamp_view()): no photograph of what the game never shows.
func _shoot(what: String, at: Vector2, zoom: float, hud := false, up := 16.0) -> void:
	var pos := Mission.clamp_view(Iso.ground_to_screen(at) - Vector2(0.0, up), zoom, mission.get_viewport().get_visible_rect().size)
	await super(what, Iso.screen_to_ground(pos + Vector2(0.0, up)), zoom, hud, up)


## --wade: waits until three men or more stand together in the river clear of the bridge, and photographs them.
func _wade() -> void:
	for k in 1:
		var at := [Vector2.ZERO]
		var many := func() -> bool:
			var sum := Vector2.ZERO
			var n := 0
			for list: Array in [_dir.halcyon, _dir.ours]:
				for sq: WarSquad in list:
					var all := PackedVector2Array()
					for p: Variant in sq.roster():
						if is_instance_valid(p) and p.is_alive():
							all.append(p.ground_pos)
					if sq.ranks != null:
						all.append_array(sq.ranks.pos)
					for g in all:
						if WarLand.wet(g) and absf(g.y - WarLand.here.ford_y()) > WarLand.DECK_HALF + 1.0 and (n == 0 or g.distance_to(sum / float(n)) < 4.0):
							sum += g
							n += 1
			at[0] = sum / maxf(n, 1.0)
			return n >= 3
		if not await _await_battle(many, 260.0):
			print("FIELD nobody waded any more")
			return
		await _shoot("wade_%d" % k, at[0], 2.6)
		await _seconds(1.0)  # (off the screen the ranks' places are not kept up: their rings are right once the camera has been here a while)
		await _shoot("wade_%d" % k, at[0], 2.6)
		await _seconds(4.0)
	print("FIELD done")


func town_art() -> WarFieldArt:
	return mission._town.pocket_art as WarFieldArt

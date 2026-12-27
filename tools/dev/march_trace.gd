extends "res://tools/dev/cw4_shots.gd"
## Dev: where every man of the crusade walks, for looking at how blocks march and turn. behaviour_check's own start-up and arguments, --case=march: every --every seconds (0.5) one JSON line a squad goes to
## <out>/trace.jsonl: t, the body it moves with, its unit, shape, order, lead, facing, the ranks' points (null for a dead one; x, y, state, the facing he is drawn with, on his own feet or not, of a turn or not) and its figures' points (x, y, id, mind, facing), whether its men walk to a new front (turn; turns: the squad, the body), and what keeps it from doing so (_why). --from, --until: battle seconds. Reading changes nothing.
## usage: <Godot> --headless --path . --fixed-fps 60 -s tools/dev/march_trace.gd -- --scenario=crusade --case=march --seed=1 --look=day --muster=capital --crusade-level=7 --out=<dir>


func _crusade(which: String) -> void:
	if which != "march":
		await super(which)
		return
	var args := OS.get_cmdline_user_args()
	var out := String(Battlefield.arg_value(args, "--out"))
	DirAccess.make_dir_recursive_absolute(out)
	_dir = (mission._rules as Rules).director as CrusadeDirector
	(mission._rules as Rules).free_play = true
	if not _crusade_captains():
		return
	var every := _num(args, "--every", 0.5)
	var from := _num(args, "--from", 0.0)
	var until := _num(args, "--until", 200.0)
	var f := FileAccess.open(out.path_join("trace.jsonl"), FileAccess.WRITE)
	var next := from
	while _live() and _dir.elapsed < until:
		if _dir.elapsed >= next:
			next += every
			_dump(f)
		await _tick()
	f.close()
	print("MARCH done at %.1f" % _dir.elapsed)


func _num(args: PackedStringArray, key: String, other: float) -> float:
	var s := String(Battlefield.arg_value(args, key))
	return float(s) if s != "" else other


func _dump(f: FileAccess) -> void:
	for side in 2:
		var list: Array = _dir.halcyon if side == 0 else _dir.ours
		for i in list.size():
			var sq: WarSquad = list[i]
			if sq.offstage or sq.alive_count() == 0:
				continue
			var mover: Variant = _dir._mover(sq)
			var row := {"t": snappedf(_dir.elapsed, 0.01), "side": side, "sq": sq.get_instance_id(), "body": mover.get_instance_id(), "unit": sq.unit(), "role": String(_dir._role.get(sq, "")), "shape": sq.shape(),
				"order": sq.current_order, "block": -1 if not (mover is WarBattalion) else mover._arr, "lead": _pt(sq.lead()), "blead": _pt(mover.lead()), "facing": snappedf(sq.facing.angle(), 0.001),
				"bfacing": snappedf(mover.facing.angle(), 0.001), "turn": sq.turning() or bool(mover.turning()), "turns": [sq.turning(), bool(mover.turning())]}
			row.merge(_why(sq, mover))
			var pts := []
			var all := sq.rank_points_now()
			for k in all.size():
				pts.append(_pt(all[k]) + [sq.ranks.state[k], sq.rank_layer.face_of(k) if sq.rank_layer != null else 0, sq.ranks.loose[k], sq.ranks._turns[k]] if sq.ranks.is_living(k) else null)
			row.ranks = pts
			var men := []
			for p in sq.members():
				men.append(_pt(p.ground_pos) + [p.get_instance_id(), p.mind, p._sprite_pose_code() & 3])
			row.men = men
			f.store_line(JSON.stringify(row))


## What keeps the body from walking its turn: "left" the angle still to turn (degrees; null: it is told no way to face), "why" what turn_stops() says of the block or the squad ("" for one that may), "fights", "blows" and "many" (of the squad's living
## figures those who fight, those at blows, all of them, and its living ranks), "clash" (the body is in contact), "solo", "home" (false: a member still coming up to his place in the block), "road" (it is on a road of its own), "about" (it has turned about to go to its place), "foe" (the foe
## it turns to), "to" (face_to or front_to, the angle).
func _why(sq: WarSquad, mover: Variant) -> Dictionary:
	var block: WarBattalion = mover if mover is WarBattalion and sq.in_battalion() else null
	var want := block.want_front if block != null else sq.want_front
	var at: Vector2 = sq.face_to if sq.face_to != Vector2.ZERO else sq.front_to
	var w: Variant = block._walk.get(sq) if block != null else null
	var face := block.facing if block != null else sq.facing
	return {"left": snappedf(rad_to_deg(face.angle_to(want)), 0.1) if want != Vector2.ZERO else null, "why": [String(block._turn_stops() if block != null else sq.turn_stops())], "fights": sq.fighting(), "blows": sq.at_blows(), "clash": block.clash.on if block != null else sq.clash.on,
		"many": [sq.living(), sq.ranks.count_alive() if sq.ranks != null else 0], "solo": sq.solo_block, "in": sq.in_battalion(), "home": w == null or bool(w.home), "road": sq._road != null, "about": sq._about != Vector2.ZERO,
		"foe": _pt(sq._foe_at) if sq._foe_dir != Vector2.ZERO else null, "to": snappedf(rad_to_deg(at.angle()), 0.1) if at != Vector2.ZERO else null}


func _pt(v: Vector2) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]

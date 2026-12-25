extends "res://tools/dev/behaviour_check.gd"
## Crusade War 4 (Z2a): the acceptance pictures of the spec's section 11, windowed. behaviour_check's own start-up, scenario and arguments (`--scenario=crusade`, --seed, --god, --look,
## --muster, --crusade-level, --commander), with these cases of its own; every camera reads what it frames from the running battle, never a fixed spot:
##   --case=host      both hosts in the frame at --at=<battle seconds,...>, then each host alone; the counts of the host, of the figures on the field and of those in the frame
##   --case=pit       a real Solaris on the ford: the halt at the lip, the timber carried, the bridge under its countdown, the column on it, and the god breaking it (needs --god=ruin:3)
##   --case=crack     a real Earthshatter: --on=ford across the ford (halt, bridge, the god breaking it), --on=meadow across the road in the open (gone round) (needs --god=ruin:5)
##                    --strike=ember (one real Ember on the planks burns it, the pit's default) or smite (real Smites on its near end till it breaks, the crack's), with a column on it;
##                    --with=ram waits till the ram stands on the planks
##   --case=fire      a real Dragonfire Parade over the ford (waited out), or --on=meadow before the block in the open (gone round) (needs --god=ruin:3)
##   --case=engines   the ram, the catapult and the tower at work, two frames each, the engine held in the middle of the picture; the tower and the catapult on the road together and as one
##                    passes the other; the stone going into the cup and the throw, three frames each (--crusade-level=5)
##   --case=built     the captains' banner and their works going up
##   --case=line      the Battle Line, one battle watched once, each moment taken the first time the battle's own state shows it (no fixed second): home (our line, the gate behind it), out (the
##                    step out), fight, turn_in (a company turned on a flank), reserve (a half in the place of a gone or worn company; else at an end), lane (the ram going through our line),
##                    back (the walk home). The pictures of spec §1: run it by day and by night, at Aldermere (--crusade-level=1) and the Capital (--muster=capital --crusade-level=7).
##                    --until=<battle second> (default 290) stops it. A moment that never came is named at the end. Headless, it takes no picture and only prints each second and camera point.
##                    With no god casting, Halcyon is never gone long enough for the walk home: --stage-back takes `back` alone, in a run of its own, by felling Halcyon's men before our line once it
##                    stands fully out (STAGED, and said so in the log).
##   --case=stepup    a front man of a deep block falls and the man behind takes his place: the frame before, the wake's own frame, and the walk up
## usage: <Godot> --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/cw4_shots.gd -- --scenario=crusade --case=<case> --seed=1 --look=day|night --out=<dir> [--prefix=<p>] ...
## Each shot is <out>/<prefix><name>.png and one Z2SHOT line (also in <out>/<prefix>counts.txt). Both spirits are held so the battle runs on. Capture only: in no checksum.

const SPIRIT_OURS := 60.0
## The step-up pictures: the hole and the ranks behind it, about 5 units across.
const STEP_ZOOM := 4.0

var _out := ""
var _prefix := ""
var _dir: CrusadeDirector
var _log := PackedStringArray()


func _crusade(which: String) -> void:
	if not which in ["host", "pit", "crack", "fire", "engines", "built", "stepup", "line"]:
		await super(which)
		return
	var args := OS.get_cmdline_user_args()
	_out = String(Battlefield.arg_value(args, "--out"))
	_prefix = String(Battlefield.arg_value(args, "--prefix"))
	DirAccess.make_dir_recursive_absolute(_out)
	_dir = (mission._rules as Rules).director as CrusadeDirector
	(mission._rules as Rules).free_play = true
	mission._bench_zoomed = true  # (else the night steps a camera out past the player's own limit back in: both hosts fit in no player's view)
	if not _crusade_captains():
		return
	match which:
		"host":
			await _host_case()
		"pit":
			await _pit_case()
		"crack":
			await _crack_case()
		"fire":
			await _fire_case()
		"engines":
			await _engines_case()
		"built":
			await _built_case()
		"stepup":
			await _stepup_case()
		"line":
			await _line_case()
	print("Z2SHOT done case=%s t=%.1f phase=%d" % [which, _dir.elapsed, _dir.phase])
	var f := FileAccess.open("%s/%scounts.txt" % [_out, _prefix], FileAccess.WRITE)
	f.store_string("\n".join(_log) + "\n")
	f.close()


# --- the clock and the camera -----------------------------------------------------------------------------------------------

func _live() -> bool:
	return _dir.phase == CrusadeDirector.Phase.BATTLE and not (mission._rules as Rules).finished


## One frame of battle, both spirits held.
func _tick() -> void:
	await _frames(1)
	_dir.morale.ours = maxf(_dir.morale.ours, SPIRIT_OURS)
	_dir.morale.theirs = 100.0


## Battle frames until `when` says yes (true) or the battle second `limit` passes (false).
func _await_battle(when: Callable, limit: float) -> bool:
	while _live() and _dir.elapsed < limit:
		if when.call():
			return true
		await _tick()
	return false


func _seconds(s: float) -> void:
	for i in roundi(s * 60.0):
		await _tick()


## The picture of the ground point `at` at `zoom`; `hud`: the window with the HUD, its tags and its banners, else the world alone.
func _shoot(what: String, at: Vector2, zoom: float, hud := false, up := 16.0) -> void:
	var bf: Battlefield = mission._bf
	if DisplayServer.get_name() == "headless":  # (nothing is drawn: the moment and the camera point are all there is to tell)
		_say("shot %s t=%.1f at=(%.1f,%.1f) zoom=%.2f" % [what, _dir.elapsed, at.x, at.y, zoom])
		return
	mission._hud.visible = hud
	bf.camera.zoom_to(zoom)
	bf.camera.position = (Iso.ground_to_screen(at) + Vector2(0, -up)).round()
	bf.camera.reset_smoothing()
	bf.camera.force_update_scroll()
	await RenderingServer.frame_post_draw
	if hud:
		await _tick()  # (the HUD lays its tags out a frame after the camera moves)
		await RenderingServer.frame_post_draw
	var vp: Viewport = root if hud else bf.get_viewport()
	vp.get_texture().get_image().save_png("%s/%s%s.png" % [_out, _prefix, what])
	_say("%s t=%.1f zoom=%.2f at=(%.1f,%.1f) %s" % [what, _dir.elapsed, zoom, at.x, at.y, _counts(at, zoom, up)])


func _say(text: String) -> void:
	_log.append(text)
	print("Z2SHOT " + text)


## Where every living figure of a side stands (fighters and ranks), the ones still beyond the map's edge left out.
func _spots(side: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var list: Array = _dir.halcyon if side == WarSquad.SIDE_HALCYON else _dir.ours
	for sq: WarSquad in list:
		if sq.offstage:
			continue
		for p in sq.members():
			if is_instance_valid(p) and p.is_alive() and p.ground_pos.x > WarField.EDGE_X:
				out.append(p.ground_pos)
		if sq.ranks != null:
			for i in sq.ranks.size():
				if sq.ranks.is_living(i) and sq.rank_world(i).x > WarField.EDGE_X:
					out.append(sq.rank_world(i))
	for p in _singles(side):
		if p.ground_pos.x > WarField.EDGE_X:
			out.append(p.ground_pos)
	return out


## The living of a side who stand in no squad of its list: the priests, the bearers and the Champion; our Prophet.
func _singles(side: int) -> Array[Person]:
	var out: Array[Person] = []
	var held := {}
	for sq: WarSquad in (_dir.halcyon if side == WarSquad.SIDE_HALCYON else _dir.ours):
		for p in sq.members():
			held[p.get_instance_id()] = true
	var who: Array = _dir.priests + _dir.bearers + [_dir.champion] if side == WarSquad.SIDE_HALCYON else [_dir.prophet]
	for v: Variant in who:
		if is_instance_valid(v) and (v as Person).is_alive() and not held.has((v as Person).get_instance_id()):
			out.append(v)
	return out


## The counts beside a picture: each host's living, how many of them are on the field, and how many stand inside the frame.
func _counts(at: Vector2, zoom: float, up: float) -> String:
	var size := mission._bf.get_viewport().get_visible_rect().size / mission._bf.camera.zoom.x
	var frame := Rect2(Iso.ground_to_screen(at) + Vector2(0, -up) - size * 0.5, size)
	var parts := PackedStringArray()
	for side: int in [WarSquad.SIDE_HALCYON, WarSquad.SIDE_OURS]:
		var spots := _spots(side)
		var seen := 0
		for s in spots:
			seen += 1 if frame.has_point(Iso.ground_to_screen(s)) else 0
		parts.append("%s=%d on_field=%d in_frame=%d" % ["theirs" if side == WarSquad.SIDE_HALCYON else "ours",
			_dir.living(_dir.halcyon if side == WarSquad.SIDE_HALCYON else _dir.ours) + _singles(side).size(), spots.size(), seen])
	parts.append("off_map=%d" % _off_map().size())
	return " ".join(parts)


## Halcyon's living past the map's north or south edge (past the west edge they are still on their way in): nobody should stand there.
func _off_map() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s in _spots(WarSquad.SIDE_HALCYON):
		if s.y < WarField.MAP.position.y - 0.5 or s.y > WarField.MAP.end.y + 0.5:
			out.append(s)
	return out


## The picture that holds every point of `spots`: its middle and its zoom (at most `most`).
func _fit(spots: Array[Vector2], most: float) -> Dictionary:
	if spots.is_empty():
		return {}
	var box := Rect2(Iso.ground_to_screen(spots[0]), Vector2.ZERO)
	for s in spots:
		box = box.expand(Iso.ground_to_screen(s))
	box = box.grow(40.0)
	var size := mission._bf.get_viewport().get_visible_rect().size
	return {"at": Iso.screen_to_ground(box.get_center() + Vector2(0, 16)), "zoom": minf(minf(size.x / box.size.x, size.y / box.size.y), most)}


# --- the cases --------------------------------------------------------------------------------------------------------------

func _host_case() -> void:
	var at_arg := String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--at"))
	for s: String in (at_arg if at_arg != "" else "6,60,120").split(",", false):
		if not await _await_battle(func() -> bool: return _dir.elapsed >= float(s), INF):
			break
		var name := "host_%03d" % int(s)
		var theirs := _spots(WarSquad.SIDE_HALCYON)
		var ours := _spots(WarSquad.SIDE_OURS)
		var both: Array[Vector2] = theirs.duplicate()
		both.append_array(ours)
		for row: Array in [["both", both, 1.0], ["theirs", theirs, 1.0], ["ours", ours, 1.5]]:
			var f := _fit(row[1], row[2])
			if not f.is_empty():
				await _shoot("%s_%s" % [name, row[0]], f.at, f.zoom)
		if theirs.any(func(g: Vector2) -> bool: return g.x > 0.0):  # (from their foremost men to the field's south edge: whose tail reaches where)
			var south: Array[Vector2] = [Vector2(-4.0, WarField.MAP.end.y), Vector2(16.0, WarField.MAP.end.y)]
			south.append_array(theirs.filter(func(g: Vector2) -> bool: return g.x > 0.0))
			var sf := _fit(south, 1.2)
			await _shoot("%s_south" % name, sf.at, sf.zoom)
		var off := _off_map()
		if off.size() >= 5:
			for sq in _dir.halcyon:
				var n := 0
				for i in (sq.ranks.size() if sq.ranks != null else 0):
					n += 1 if sq.ranks.is_living(i) and off.has(sq.rank_world(i)) else 0
				if n > 0:
					_say("%s: %d ranks of a %s squad past the map's edge (its lead at (%.1f,%.1f), facing (%.2f,%.2f), %d ranks)" % [name, n, sq.unit(),
						sq.lead().x, sq.lead().y, sq.facing.x, sq.facing.y, sq.ranks.count_alive()])
			var f := _fit(off, 1.0)
			await _shoot("%s_offmap" % name, f.at, f.zoom, true)


## The first block of Halcyon's halted within `reach` of `at`.
func _halted_near(at: Vector2, reach: float) -> WarBattalion:
	for b: WarBattalion in _dir.battalions:
		if b.halted and b.lead().distance_to(at) <= reach:
			return b
	return null


## The hazards' own cast: the power `key` through the rules, as a player casts it.
func _god(key: String, at: Vector2, extra := {}) -> FxTimeline:
	var rules: Rules = mission._rules
	var why := _dir.cast_refusal(key, at, extra)
	var fx: FxTimeline = rules.cast(int(_slots(rules)[key]), at, extra) if why == "" else null
	_say("cast %s at (%.1f,%.1f) t=%.1f %s" % [key, at.x, at.y, _dir.elapsed, "ok" if fx != null else "refused %s" % why])
	return fx


## The halt at a hole on the ford, the crew's work on it and the column over the bridge; the bridge, or null.
func _bridge_shots(mid: Vector2, limit: float) -> WarBridge:
	if not await _await_battle(func() -> bool: return _halted_near(mid, 7.0) != null, limit):
		_say("no block halted at the hole by t=%.1f" % _dir.elapsed)
		return null
	await _seconds(0.7)
	var b := _halted_near(mid, 7.0)
	await _shoot("halt_hud", (mid + b.lead()) * 0.5 if b != null else mid, 1.5, true)
	await _shoot("halt", (mid + b.lead()) * 0.5 if b != null else mid, 3.0)
	if not await _await_battle(func() -> bool: return _dir.live_bridge() != null, limit):
		_say("no bridge was asked for by t=%.1f" % _dir.elapsed)
		return null
	var br := _dir.live_bridge()
	if await _await_battle(func() -> bool: return br.stage() == WarBridge.Stage.CARRYING and br._carrying and br.crew() != null and br.crew().lead().distance_to(WarBridge.timber_for(br.side)) > 3.0, limit):
		await _shoot("carry", br.crew().lead(), 3.0)
	for part: Array in [["build_a", 0.25], ["build_b", 0.7]]:
		if await _await_battle(func() -> bool: return br.stage() == WarBridge.Stage.BUILDING and float(br.planks_laid()) >= float(part[1]) * float(br.plank_total()), limit):
			await _shoot("%s_hud" % part[0], br.ground_pos, 2.0, true)
			await _shoot(part[0], br.ground_pos, 3.0)
	if not await _await_battle(func() -> bool: return br.stage() == WarBridge.Stage.STANDING and _on_deck(br).size() >= 5, limit):
		_say("nobody on the bridge by t=%.1f (stage %d)" % [_dir.elapsed, br.stage()])
		return br
	await _shoot("column_hud", br.ground_pos, 1.5, true)
	await _shoot("column", br.ground_pos, 3.0)
	return br


## Who of Halcyon's stands on the bridge's deck.
func _on_deck(br: WarBridge) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s in _spots(WarSquad.SIDE_HALCYON):
		if br.carries(s) and s.distance_to(br.ground_pos) < 3.0:
			out.append(s)
	return out


## A point of the finished deck with men by it where no priest's ring refuses `key` (the god waits for one, 60 s at most); INF for none.
func _bare_deck(br: WarBridge, key: String) -> Vector2:
	var t0 := _dir.elapsed
	while _live() and br.stage() == WarBridge.Stage.STANDING and _dir.elapsed < t0 + 60.0:
		for k: float in [0.7, -0.7, 0.9, -0.9, 0.4, -0.4, 0.0]:  # (its ends first: a blow anywhere on the planks counts)
			var at := br.ground_pos + (br.ground_pos - br.lip) * k
			if _dir.cast_refusal(key, at) == "" and _on_deck(br).size() >= 3:
				return at
		await _tick()
	return Vector2.INF


func _pit_case() -> void:
	var mid := CRUSADE_ROUTES.ford_mid(_dir)
	if not await _await_battle(func() -> bool: return CRUSADE_ROUTES.lip_gap(_dir) <= CRUSADE_ROUTES.HAZ_LIP_NEAR, 200.0):
		return
	if _god("solaris", mid) == null:
		return
	var br := await _bridge_shots(mid, 260.0)
	if br == null or br.stage() != WarBridge.Stage.STANDING:
		return
	await _strike_shots(br, "ember")


## The god breaks the standing bridge `br` with a column on it (--strike, else `fallback`): before the cast, the break, and after it; then the host at the hole again.
func _strike_shots(br: WarBridge, fallback: String) -> void:
	var key := String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--strike"))
	if key == "":
		key = fallback
	if String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--with")) == "ram":
		if not await _await_battle(func() -> bool: return is_instance_valid(_dir.ram) and _dir.ram.ground_pos.distance_to(br.ground_pos) < 1.0, _dir.elapsed + 150.0):
			_say("the ram did not come onto the bridge by t=%.1f" % _dir.elapsed)
			return
		_say("the ram stands on the bridge at (%.1f,%.1f), %d blows left" % [_dir.ram.ground_pos.x, _dir.ram.ground_pos.y, _dir.ram.blows_left()])
	var fell0 := _dir.living(_dir.halcyon)
	while _live() and br.stage() == WarBridge.Stage.STANDING:
		var at := await _bare_deck(br, key)
		if at == Vector2.INF:
			_say("no bare spot of the deck in 60 s (stage %d)" % br.stage())
			return
		if key == "ember" or br.hp_left() == 1:
			fell0 = _dir.living(_dir.halcyon)
			_say("%d men on the deck, the blow %.1f from its middle" % [_on_deck(br).size(), at.distance_to(br.ground_pos)])
			await _shoot("break_before", br.ground_pos, 3.0)
		_god(key, at)
		await _await_battle(func() -> bool: return br.stage() == WarBridge.Stage.WRECKED, _dir.elapsed + 1.5)
		_say("after the %s: stage=%d hp=%d of %d" % [key, br.stage(), br.hp_left(), WarBridge.BRIDGE_HP])
	if br.stage() == WarBridge.Stage.WRECKED:
		await _seconds(0.2)
		await _shoot("break_a", br.ground_pos, 3.0)
		await _seconds(0.6)
		await _shoot("break_b_hud", br.ground_pos, 1.5, true)
		await _seconds(3.0)
		await _shoot("break_after", br.ground_pos, 3.0)
	_say("bridge stage=%d, Halcyon %d before the cast, %d after, the ram %s" % [br.stage(), fell0, _dir.living(_dir.halcyon), "stands" if is_instance_valid(_dir.ram) and not _dir.ram.wrecked() else "is wrecked"])
	await _seconds(12.0)
	await _shoot("halt_again", br.lip, 1.5, true)


## Which mover of Halcyon's goes round a hazard now (its lead), INF for none.
func _rounding() -> Vector2:
	for m: Variant in _dir._hz_detours.keys():
		if is_instance_valid(m) and (m is WarBattalion or (m is WarSquad and (m as WarSquad).side == WarSquad.SIDE_HALCYON)):
			return m.lead()
	return Vector2.INF


## A point of the open meadow on Halcyon's road before the ford, `ahead` past its foremost block.
func _before_the_host(ahead: float) -> Vector2:
	var best := Vector2(-INF, 0.0)
	for b: WarBattalion in _dir.battalions:
		if b.alive() > 0 and not b.halted and b.lead().x > best.x and b.lead().x < WarField.STREAM_X - 2.0:
			best = b.lead()
	if best.x == -INF:
		return Vector2.INF
	var goal := _dir.field.road()[1]
	return best + (goal - best).normalized() * minf(ahead, best.distance_to(goal))


func _round_shots(what: String, mid: Vector2, limit: float) -> void:
	if not await _await_battle(func() -> bool: return _rounding() != Vector2.INF, limit):
		_say("nobody goes round by t=%.1f" % _dir.elapsed)
		await _shoot("%s_nobody_round" % what, mid, 1.0, true)
		return
	for k in 3:
		await _seconds(1.0 if k == 0 else 3.0)
		var at := _rounding()
		if at == Vector2.INF or at.distance_to(mid) > 16.0:  # (its road round is made: the nearest block to the hazard)
			for b: WarBattalion in _dir.battalions:
				if b.alive() > 0 and b.members()[0].side == WarSquad.SIDE_HALCYON and (at == Vector2.INF or b.lead().distance_to(mid) < at.distance_to(mid)):
					at = b.lead()
		await _shoot("%s_round_%d_hud" % [what, k], (mid + at) * 0.5 if at != Vector2.INF else mid, 0.95, true)
		await _shoot("%s_round_%d" % [what, k], (mid + at) * 0.5 if at != Vector2.INF else mid, 1.6)


func _crack_case() -> void:
	var on := String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--on"))
	if on != "meadow":
		var mid := CRUSADE_ROUTES.ford_mid(_dir)
		if not await _await_battle(func() -> bool: return CRUSADE_ROUTES.lip_gap(_dir) <= 9.0, 200.0):
			return
		var half := WarField.FORD_W * 0.5 + 1.0
		if _god("shatter", mid + Vector2(0.0, -half), {"to": mid + Vector2(0.0, half), "dir": Vector2(0, 1)}) == null:
			return
		var br := await _bridge_shots(mid, 260.0)
		if br != null and br.stage() == WarBridge.Stage.STANDING:
			await _strike_shots(br, "smite")
		return
	if not await _await_battle(func() -> bool: return _before_the_host(9.0) != Vector2.INF and _dir.elapsed > 3.0, 200.0):
		return
	var at := _before_the_host(9.0)
	if _god("shatter", at + Vector2(0.0, -4.0), {"to": at + Vector2(0.0, 4.0), "dir": Vector2(0, 1)}) == null:
		return
	await _round_shots("crack", at, _dir.elapsed + 60.0)


func _fire_case() -> void:
	var on := String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--on"))
	var mid := CRUSADE_ROUTES.ford_mid(_dir)
	if on != "meadow":
		# The dragon breathes east, 2 to 9.5 before it: it rises west of the ford so its fires lie on the crossing. It takes 6.5 s: cast with the first block that far off.
		if not await _await_battle(func() -> bool: return CRUSADE_ROUTES.lip_gap(_dir) <= 12.0, 200.0):
			return
		if _god("dragon", mid - Vector2(6.0, 0.0), {"to": mid, "dir": Vector2(1, 0)}) == null:
			return
	else:
		if not await _await_battle(func() -> bool: return _before_the_host(12.0) != Vector2.INF and _dir.elapsed > 3.0, 200.0):
			return
		mid = _before_the_host(16.0)
		if _god("dragon", mid - Vector2(5.0, 0.0), {"to": mid, "dir": Vector2(1, 0)}) == null:
			return
	var told := func(words: String) -> bool:
		for k: Variant in _dir._hz_told:
			if String(k).begins_with("%d:" % WarSquad.SIDE_HALCYON) and String(k).ends_with(words):
				return true
		return false
	if on == "meadow":
		await _round_shots("fire", mid, _dir.elapsed + 60.0)
		return
	if not await _await_battle(func() -> bool: return told.call(CrusadeDirector.BANNER_HOST_WAITS), _dir.elapsed + 60.0):
		_say("nobody waits for the fire by t=%.1f (told: %s)" % [_dir.elapsed, str(_dir._hz_told.keys())])
		await _shoot("fire_nobody_waits", mid, 1.0, true)
		return
	var t0 := _dir.elapsed
	await _seconds(0.5)
	await _shoot("fire_told_hud", mid, 1.3, true)
	# The words come while the block still walks up: the picture is of the block that stands before the fire, and once more 6 s on.
	await _await_battle(func() -> bool: return _halted_near(mid, 9.0) != null, _dir.elapsed + 25.0)
	for part: String in ["a", "b"]:
		var b := _halted_near(mid, 12.0)
		_say("fire_wait_%s: %s" % [part, "a block halted, its lead at (%.1f,%.1f)" % [b.lead().x, b.lead().y] if b != null else "no block halted"])
		await _shoot("fire_wait_%s_hud" % part, mid - Vector2(3.0, 0.0), 1.2, true)
		await _seconds(6.0)
	if await _await_battle(func() -> bool: return _dir.hazards.count() == 0, t0 + 60.0):
		_say("the fire is out after %.1f s" % (_dir.elapsed - t0))
		await _seconds(5.0)
		await _shoot("fire_out_they_march", mid, 1.3, true)


## Two pictures of a rolling engine with its wheel at two steps of the turn (an engine rolls too slowly for a fixed gap to show one).
func _pair_roll(what: String, eng: Node2D) -> void:
	await _shoot(what + "_a", eng.ground_pos, 4.0, false, 24.0)
	var w: int = eng.wheel_frame_now()  # (read after the picture: the engine rolls on while it is taken)
	var x: float = eng.rolled_px()
	await _await_battle(func() -> bool: return not is_instance_valid(eng) or (eng.wheel_frame_now() != w and eng.rolled_px() - x >= 5.0), _dir.elapsed + 8.0)
	if is_instance_valid(eng):
		_say("%s: wheel frame %d then %d, %.1f px rolled between" % [what, w, eng.wheel_frame_now(), eng.rolled_px() - x])
		await _shoot(what + "_b", eng.ground_pos, 4.0, false, 24.0)


## Two pictures of an engine, `gap` seconds apart, the engine in the middle of both.
func _pair(what: String, eng: Node2D, zoom: float, gap: float, up := 24.0) -> void:
	await _shoot(what + "_a", eng.ground_pos, zoom, false, up)
	await _seconds(gap)
	if is_instance_valid(eng):
		await _shoot(what + "_b", eng.ground_pos, zoom, false, up)


func _engines_case() -> void:
	var done := {}
	var streak := {}
	var last := {}
	while _live() and _dir.elapsed < 330.0 and done.size() < 15:
		await _tick()
		for s: int in [86, 100, 118, 136]:
			if _dir.elapsed >= float(s) and not done.has("road_%d" % s) and is_instance_valid(_dir.tower) and is_instance_valid(_dir.catapult):
				done["road_%d" % s] = true
				await _shoot("road_%03d" % s, _dir.tower.ground_pos.lerp(_dir.catapult.ground_pos, 0.5), 2.0, false, 24.0)
		if is_instance_valid(_dir.tower) and is_instance_valid(_dir.catapult) and _dir.catapult.is_emplaced() and not done.has("pass") and _dir.tower.ground_pos.x >= _dir.catapult.ground_pos.x - 0.3:
			done["pass"] = true
			await _shoot("pass", _dir.catapult.ground_pos, 3.0, false, 24.0)
		_dir._gate = maxi(_dir._gate, 4)  # (capture only: the gate holds while the slower engines come up)
		if is_instance_valid(_dir.ram):
			_dir.ram._gate = maxi(_dir.ram._gate, 4)
		for eng: Variant in [_dir.ram, _dir.catapult, _dir.tower]:
			if not is_instance_valid(eng) or eng.wrecked():
				continue
			var id := "ram" if eng == _dir.ram else ("cat" if eng == _dir.catapult else "tower")
			var rolled: float = eng.rolled_px()
			streak[id] = int(streak.get(id, 0)) + 1 if rolled > float(last.get(id, rolled)) + 0.001 else 0
			last[id] = rolled
			if int(streak[id]) >= 240 and not done.has(id + "_roll"):  # (it has rolled 4 s without a stop: the crew are on their points)
				done[id + "_roll"] = true
				await _pair_roll(id + "_roll", eng)
				streak[id] = 0
				last.erase(id)
		var r := _dir.ram
		if is_instance_valid(r) and not r.wrecked() and not done.has("ram_log") and r.at_gate() and r.blow_in() < 0.35 and r.blow_in() > 0.2:
			done["ram_log"] = true
			var n := r.since_blow()
			await _shoot("ram_log_a", r.ground_pos, 4.0, false, 24.0)
			await _await_battle(func() -> bool: return r.since_blow() < n and r.since_blow() >= 0.0, _dir.elapsed + 3.0)
			await _shoot("ram_log_b", r.ground_pos, 4.0, false, 24.0)
		var c := _dir.catapult
		if is_instance_valid(c) and not c.wrecked() and c.is_emplaced():
			if c._has_thrown and not done.has("cat_winch") and c.winch_t() > 2.0 and c.winch_t() < 4.0:
				done["cat_winch"] = true
				await _pair("cat_winch", c, 4.0, 1.2)
			elif c.load_phase() > 0.4 and c.load_phase() < 0.6 and not done.has("cat_load"):
				done["cat_load"] = true
				for part: Array in [["a", 0.5], ["b", 0.72], ["c", 0.9]]:
					await _await_battle(func() -> bool: return c.load_phase() >= float(part[1]) or c.arm_loaded(), _dir.elapsed + 3.0)
					await _shoot("cat_load_%s" % part[0], c.ground_pos, 4.0, false, 24.0)
			elif c.release_in() < 0.06 and not done.has("cat_throw"):
				done["cat_throw"] = true
				var from := c.ground_pos
				var aim := c._aim
				var high := Iso.screen_to_ground((Iso.ground_to_screen(from) + Iso.ground_to_screen(aim)) * 0.5 - Vector2(0.0, WarShots.STONE_ARC_PX + 40.0))
				var way: Array[Vector2] = [from, aim, high]
				var whole := _fit(way, 2.0)
				for part: Array in [["a", 0.07], ["b", 0.4], ["c", 0.8]]:
					await _await_battle(func() -> bool: return c.since_release() < 1.0 and c.since_release() >= float(part[1]), _dir.elapsed + 3.0)
					await _shoot("cat_throw_%s" % part[0], whole.at, whole.zoom)
		var tw := _dir.tower
		if is_instance_valid(tw) and not tw.wrecked() and tw.is_docked() and not done.has("tower_ramp"):
			if tw.ramp_frame() >= 2 and tw.ramp_frame() <= 3:
				done["tower_ramp"] = true
				await _shoot("tower_ramp_a", tw.ground_pos, 4.0, false, 40.0)
				await _await_battle(func() -> bool: return tw.ramp_frame() == 5, _dir.elapsed + 5.0)
				await _shoot("tower_ramp_b", tw.ground_pos, 4.0, false, 40.0)
				await _await_battle(func() -> bool: return tw.has_landed(), _dir.elapsed + 20.0)
				await _shoot("tower_load", tw.ground_pos, 3.0, false, 40.0)
	_say("engines done: %s" % ", ".join(PackedStringArray(done.keys())))


func _built_case() -> void:
	var want := String(_dir.captains().banner)
	# The opening banners come one at a time: the captains' one is photographed while it is the one on show.
	var t0 := 0
	while t0 < 60 * 40:
		var up: PackedStringArray = mission._hud.banners()
		if not up.is_empty() and up[0] == want:
			break
		t0 += 1
		await _tick()
	await _seconds(0.6)
	_say("banner on show: %s" % ", ".join(mission._hud.banners()))
	await _shoot("banner_hud", _dir._anchors.line, 1.0, true)
	var site := _dir.works_site()
	if site == null:
		_say("no works site")
		return
	var middle := func() -> Vector2:
		var spots: Array[Vector2] = []
		for w in site._works:
			spots.append(w.spot)
		return _fit(spots, 2.0).at
	for s: float in [5.0, 10.0, 15.0]:
		if not await _await_battle(func() -> bool: return _dir.elapsed >= s, INF):
			return
		var spots: Array[Vector2] = []
		for w in site._works:
			spots.append(w.spot)
		for p in site.builders():
			if is_instance_valid(p):
				spots.append(p.ground_pos)
		var f := _fit(spots, 3.0)
		_say("works %s built=%s builders=%d" % [str(_dir.captains().works), str(_progress_list(site)), site.builders().size()])
		await _shoot("works_%02d_hud" % int(s), f.at, minf(f.zoom, 1.5), true)
		await _shoot("works_%02d" % int(s), f.at, f.zoom)
	await _await_battle(func() -> bool: return site.over(), 40.0)
	await _seconds(1.0)
	await _shoot("works_done", middle.call(), 2.0)


## How far `at` is from the nearest banner that would hang over it (a bearer's cloth hides the men behind him).
func _bare(at: Vector2) -> float:
	var d := INF
	for b in _dir.bearers:
		if is_instance_valid(b) and b.is_alive():
			d = minf(d, b.ground_pos.distance_to(at))
	return d


## Where a man stands in the last picture taken at `at` with `zoom` (pixels of the picture), for the report's marks.
func _px(p: Person, at: Vector2, zoom: float) -> String:
	var size := mission._bf.get_viewport().get_visible_rect().size
	var px := (Iso.ground_to_screen(p.ground_pos) - (Iso.ground_to_screen(at) + Vector2(0, -16.0))) * zoom + size * 0.5
	return "man at picture %.0f,%.0f of %.0f,%.0f" % [px.x, px.y, size.x, size.y]


func _stepup_case() -> void:
	var from_arg := String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--from"))
	if not await _await_battle(func() -> bool: return _dir.elapsed >= (float(from_arg) if from_arg != "" else 75.0), INF):
		return
	for n in 4:
		# The front man with a rank right behind him, in a squad that stands (not marching), with no banner hanging over him: the clearest place to see a man step up.
		var sq: WarSquad = null
		var front: Person = null
		var behind := INF
		for s in _dir.halcyon:
			if s.offstage or s.coming() or s.ranks == null or s.ranks.count_alive() < 6 or s.alive() < 4 or s.lead_speed_now() > 0.15:
				continue
			for p in s.members():
				if not p.is_alive() or p.parked or _bare(p.ground_pos) < 2.0:
					continue
				for i in s.ranks.size():
					var gap := s.rank_world(i).distance_to(p.ground_pos) if s.ranks.is_living(i) else INF
					if gap > 0.35 and gap < behind - 0.001:  # (nearer, the two stand in one another: a column just falling in)
						behind = gap
						sq = s
						front = p
		if sq == null:
			_say("step%d: no standing squad with ranks clear of the banners" % n)
			await _seconds(4.0)
			continue
		_say("step%d: a %s squad with %d ranks, the nearest rank %.2f behind the man who falls" % [n, sq.unit(), sq.ranks.count_alive(), behind])
		var before := {}
		for p in sq.members():
			before[p.get_instance_id()] = true
		var hole := front.ground_pos
		var ranks0 := {}
		for i in sq.ranks.size():
			if sq.ranks.is_living(i):
				ranks0[i] = sq.rank_world(i)
		await _shoot("step%d_0_before" % n, hole, STEP_ZOOM)
		_dir.crowd._field.kill(front, &"blade", Vector2.INF)
		var up: Person = null
		var limit := _dir.elapsed + 6.0
		while up == null and _live() and _dir.elapsed < limit:
			for i in sq.ranks.size():
				if sq.ranks.is_living(i):
					ranks0[i] = sq.rank_world(i)
			await _tick()
			for p in sq.members():
				if not before.has(p.get_instance_id()):
					up = p
		if up == null:
			_say("step%d: nobody stepped up in 6 s" % n)
			continue
		var from_rank := INF
		for i: int in ranks0:
			from_rank = minf(from_rank, (ranks0[i] as Vector2).distance_to(up.ground_pos))
		_say("step%d: the man who steps up stands %.3f units from a rank's place of the frame before, %.2f from the hole" % [n, from_rank, up.ground_pos.distance_to(hole)])
		await _shoot("step%d_1_wakes" % n, hole, STEP_ZOOM)
		_say("step%d_1_wakes %s" % [n, _px(up, hole, STEP_ZOOM)])
		await _seconds(0.5)
		await _shoot("step%d_2_walks" % n, hole, STEP_ZOOM)
		if is_instance_valid(up):
			_say("step%d_2_walks %s" % [n, _px(up, hole, STEP_ZOOM)])
		await _seconds(1.5)
		await _shoot("step%d_3_there" % n, hole, STEP_ZOOM)
		if is_instance_valid(up):
			_say("step%d_3_there %s" % [n, _px(up, hole, STEP_ZOOM)])
		if is_instance_valid(up):
			_say("step%d: 2 s on he stands %.2f from the hole" % [n, up.ground_pos.distance_to(hole)])
		await _seconds(2.0)


# --- the Battle Line's moments ----------------------------------------------------------------------------------------------

## The moments of the line, in the order they are told, and how long each must have held before its picture (a passing look is no moment).
const LINE_MOMENTS := {"home": 0.0, "out": 0.5, "fight": 3.0, "turn_in": 0.5, "reserve": 0.5, "lane": 0.0, "back": 1.0}
## The farthest a picture of the line is zoomed in.
const LINE_ZOOM := 2.5


func _line_case() -> void:
	var until_arg := String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--until"))
	var until := float(until_arg) if until_arg != "" else 290.0
	var held := {}  # moment -> the battle second it has held since
	var stage := "--stage-back" in OS.get_cmdline_user_args()
	var left: Array = ["back"] if stage else LINE_MOMENTS.keys()
	var told: Array = left.duplicate()
	var felled := 0
	var end_reserve := []  # (a half at an end, taken once beside the hole, in case none is ever seen in a hole)
	while _live() and _dir.elapsed < until and not left.is_empty():
		for what: String in left.duplicate():
			var spots := _moment(what)
			if spots.is_empty():
				held.erase(what)
				continue
			if not held.has(what):
				held[what] = _dir.elapsed
			if _dir.elapsed - float(held[what]) < float(LINE_MOMENTS[what]):
				continue
			left.erase(what)
			await _moment_shot(what, spots)
		if left.has("reserve") and end_reserve.is_empty():
			var at_end := _reserve_spots(["end:"])
			if not at_end.is_empty():
				end_reserve = at_end
				await _moment_shot("reserve_end", at_end)  # (the battle does not come back: it is taken now, under its own name)
		if stage and _dir.battle_line() != null and (felled > 0 or _dir.battle_line().out() >= WarBattleLine.STEP_MAX - 0.05):
			var n := _clear_front()  # (again at every frame: whoever comes up behind would hold the line out)
			if felled == 0:
				_say("STAGED: %d of Halcyon's felled before our line at t=%.1f, and whoever comes after, to see the walk home" % [n, _dir.elapsed])
			felled += n
		await _tick()
	var battle := _dir.battle_line()
	_say("line: taken %s; never seen: %s; stopped at t=%.1f, the line %.2f out, %d companies" % [", ".join(PackedStringArray(told.filter(func(k: String) -> bool: return not left.has(k)))),
		", ".join(PackedStringArray(left)) if not left.is_empty() else "none", _dir.elapsed, battle.out() if battle != null else 0.0, _dir._battle_companies.size()])


func _moment_shot(what: String, spots: Array[Vector2]) -> void:
	var f := _fit(spots, LINE_ZOOM)
	var states := PackedStringArray()
	for c: WarBattleLine.Company in _dir._battle_companies:
		states.append("%s=%s" % [c.name, WarBattleLine.State.keys()[c.state]])
	var errands := PackedStringArray()
	for h: Dictionary in _dir._reserve:
		errands.append(String(h.busy) if String(h.busy) != "" else "post")
	_say("moment %s t=%.1f at=(%.1f,%.1f) zoom=%.2f out=%.2f %s reserve=%s" % [what, _dir.elapsed, f.at.x, f.at.y, f.zoom, _dir.battle_line().out(), " ".join(states), ",".join(errands)])
	await _shoot(what, f.at, f.zoom)
	await _shoot(what + "_hud", f.at, minf(f.zoom, 1.5), true)


## STAGED (--stage-back): every squad of Halcyon's on the field with a man within 14 of our front falls, figures and ranks, as by a blade, so that our line is left alone and walks home. Answers how many.
func _clear_front() -> int:
	var front := _dir.line_front()
	var n := 0
	for sq: WarSquad in _dir.halcyon.duplicate():
		if sq.offstage or sq.coming() or not _squad_spots(sq).any(func(g: Vector2) -> bool: return g.distance_to(front) <= 14.0):
			continue
		for i in (sq.ranks.size() if sq.ranks != null else 0):
			if sq.ranks.is_living(i):
				sq.ranks.kill(i)
				n += 1
		for p in sq.members():
			if is_instance_valid(p) and p.is_alive():
				_dir.crowd._field.kill(p, &"blade", Vector2.INF)
				n += 1
	return n


## The ground points the picture of `what` must hold, none while the battle does not show it.
func _moment(what: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var battle := _dir.battle_line()
	if battle == null or _dir._battle_companies.is_empty():
		return out
	var cs: Array = _dir._battle_companies
	match what:
		"home":  # every company at home, with Halcyon's foremost in sight of it
			if battle.out() > 0.0 or cs.any(func(c: WarBattleLine.Company) -> bool: return c.state != WarBattleLine.State.STAND or c.lead.distance_to(c.home) > 1.0):
				return out
			if _dir.elapsed < 5.0 or _foes_near(_dir.line_front(), 16.0).is_empty():
				return out
			out = _line_spots()
			out.append(_dir.field.gate_at())
		"out":
			if battle.out() < 1.2 or not cs.any(func(c: WarBattleLine.Company) -> bool: return c.state == WarBattleLine.State.MEET):
				return out
			out = _line_spots()
			out.append(_dir.field.gate_at())
			out.append_array(_foes_near(_dir.line_front(), 9.0))
		"fight":
			for i in cs.size():
				if cs[i].state == WarBattleLine.State.FIGHT:
					out.append_array(_company_spots(i))
					out.append_array(_foes_near(cs[i].at, 4.0))
		"turn_in":
			for i in cs.size():
				if cs[i].state == WarBattleLine.State.TURN_IN and cs[i].lead.distance_to(cs[i].at) < 1.0:
					out = _company_spots(i)
					out.append_array(_foes_near(cs[i].at, 5.0))
					if cs.size() > 1:
						out.append(cs[1].at)
					break
		"reserve":
			return _reserve_spots(["broke:", "worn:"])
		"lane":
			var ram := _dir.ram
			if ram == null or not is_instance_valid(ram) or ram.wrecked():
				return out
			var ahead: float = (ram.ground_pos - _dir.line_front()).dot(_dir._anchors.facing)
			if ahead > 0.0 or ahead < -2.5 or not _dir.ours.any(func(q: WarSquad) -> bool: return q.alive_count() > 0 and q.lane != Vector2.ZERO):
				return out
			out = _line_spots()
			out.append(ram.ground_pos)
		"back":  # the whole line on its way home
			if battle.out() < 0.3 or battle.out() > WarBattleLine.STEP_MAX - 0.3 or not cs.any(func(c: WarBattleLine.Company) -> bool: return c.state == WarBattleLine.State.BACK):
				return out
			out = _line_spots()
			out.append(_dir.field.gate_at())
	return out


## A half of the reserve that has arrived on an errand of one of `kinds`, with the company it was called to.
func _reserve_spots(kinds: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for h: Dictionary in _dir._reserve:
		var busy := String(h.busy)
		if not kinds.any(func(k: String) -> bool: return busy.begins_with(k)):
			continue
		var squads := _dir._half_squads(h.i)
		if squads.is_empty() or squads[0].lead().distance_to(h.at) > 1.0:
			continue
		for q in squads:
			out.append_array(_squad_spots(q))
		for i in _dir._battle_companies.size():
			if busy.ends_with(":" + _dir._battle_companies[i].name):
				out.append_array(_company_spots(i))
		out.append_array(_foes_near(h.at, 4.0))
		break
	return out


## Where a squad's living stand, fighters and ranks.
func _squad_spots(sq: WarSquad) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p in sq.members():
		if is_instance_valid(p) and p.is_alive():
			out.append(p.ground_pos)
	for i in (sq.ranks.size() if sq.ranks != null else 0):
		if sq.ranks.is_living(i):
			out.append(sq.rank_world(i))
	return out


func _company_spots(i: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for q: WarSquad in _dir._companies[i].squads:
		out.append_array(_squad_spots(q))
	return out


func _line_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in _dir._companies.size():
		out.append_array(_company_spots(i))
	return out


## Halcyon's living within `reach` of `at`.
func _foes_near(at: Vector2, reach: float) -> Array[Vector2]:
	return _spots(WarSquad.SIDE_HALCYON).filter(func(g: Vector2) -> bool: return g.distance_to(at) <= reach)

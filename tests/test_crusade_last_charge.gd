extends RefCounted
## Halcyon's last wave rides in and strikes (Crusade War, the climax): the knights gallop from the camp to our line in their wedge, the Champion rides to our centre, and the strike opens the lock on Halcyon's
## spirit. The rules of the call and the lock alone are test_war_last_charge.gd and test_war_morale.gd. The world is the director's own test's (a pocket world stepped here).

const Dir := preload("res://tests/test_crusade_director.gd")
const GH := preload("res://tests/test_crusade_great_host.gd")
## The knights' flank and the ford on one side, and on two.
const SAME := [0, 0, 0, 0, 0]
const APART := [0, 1, 0, 0, 0]
## The other flank.
const SOUTH := [0, 1, 1, 0, 0]
## What the fixed hour of 168 s planned (measured before the climax): when each kind of the later waves sets out from the map's edge (-1: it stands on the field), its hour, and the place it stands at till then.
## They are the same in all 72 layouts. The columns of ranks and the first wave have no hour of their own (-1).
const PLANNED := {
	"dev": {"hold": [[61.4021, 84.0, Vector2(-31.0, 0.0)]], "shoot": [[94.5271, 112.0, Vector2(-31.0, 8.0)]], "vanguard": [[83.2771, 112.0, Vector2(-35.0, -10.0)]],
		"column": [[20.0, -1.0, Vector2.ZERO], [30.0, -1.0, Vector2.ZERO], [40.0, -1.0, Vector2.ZERO]], "line": [[-1.0, -1.0, Vector2.ZERO], [28.1, -1.0, Vector2.ZERO], [56.1, -1.0, Vector2.ZERO]]},
	"cap7": {"hold": [[47.8958, 84.0, Vector2(-31.0, -8.0)]], "shoot": [[99.1458, 112.0, Vector2(-31.0, 0.0)]], "vanguard": [[82.2708, 112.0, Vector2(-31.0, 6.0)]],
		"column": [[20.0, -1.0, Vector2.ZERO], [30.0, -1.0, Vector2.ZERO]], "line": [[-1.0, -1.0, Vector2.ZERO], [28.1, -1.0, Vector2.ZERO]]},
}


static func run(t) -> void:
	_they_strike(t, "cap7", SAME, 50.0)
	_they_strike(t, "cap7", APART, 60.0)
	_nobody_else_moves(t)
	_in_the_camp(t)
	_called_as_they_come(t)
	_the_road_is_shared(t)
	_turned_men_by_the_road(t)
	_room_for_horses(t, "dev", SAME)
	_room_for_horses(t, "dev", APART)
	_room_for_horses(t, "cap7", SAME)
	_room_for_horses(t, "cap7", APART)
	_where_they_go(t)
	_never_still(t)
	_the_champion_rides(t)
	_the_champion_dismounts(t)
	_his_ride_ends_early(t)
	_struck_from_his_horse(t)
	_killed_in_the_camp(t)
	_all_killed_in_the_camp(t)
	_owed_at_the_lock(t)
	_the_prophet_steps_away(t, "dev", APART)
	_afraid_at_our_line(t)
	_left_behind(t)
	_off_the_towers_road(t)
	_broken_on_the_ride(t)


## A fright on the road breaks the knights: their ride is over, and their ranks run from where the road has them, not from places behind the front.
static func _broken_on_the_ride(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("cap7"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	Dir._run(s, 12.0, func() -> void: _hold(d))
	var kn := _knights(d)
	var rode := kn.riding() and kn.ranks != null and kn.ranks.size() > 0
	var w := {"was": kn.rank_points_now(), "jump": 0.0}
	for p in kn.members():
		p.panic(p.ground_pos + Vector2(3.0, 0.0))
	Dir._run(s, 1.0, func() -> void:
		_hold(d)
		var now := kn.rank_points_now()
		for i in mini(now.size(), (w.was as PackedVector2Array).size()):
			w.jump = maxf(float(w.jump), now[i].distance_to(w.was[i]))
		w.was = now)
	t.check(rode and kn.broken() and kn.ride == 0.0, "a fright on the road breaks them and ends their ride (%s, %s, %.2f)" % [rode, kn.broken(), kn.ride])
	t.check(float(w.jump) < 1.0, "and no rank jumps to another place (%.2f in a frame)" % w.jump)
	Dir._done(s)


## Ice holds the Champion while his squad rides on: he stays on his horse and rides after them, and gets off at our front, not where the ice held him; and nobody strikes out of the ice.
static func _left_behind(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	Dir._run(s, 14.0, func() -> void: _hold(d))
	var c := d.champion
	c.freeze(8.0)
	var man: Person = null
	for sq in d.ours:
		if man == null and not d.wall_archers.has(sq) and sq.any_alive():
			man = sq.members()[0]
	var health := man.health
	c.strike_by(man, 1.0)
	t.check(c.is_frozen() and man.health == health, "in the ice he strikes nobody (%.1f of %.1f)" % [man.health, health])
	var w := {"far": -1.0}
	Dir._run(s, 60.0, func() -> void:
		_hold(d)
		if is_instance_valid(c) and c.is_alive():
			c.health = maxf(c.health, 1.0)
			if float(w.far) < 0.0 and c.design_wanted == "champion":
				w.far = _to_line(d, c.ground_pos))
	t.check(float(w.far) >= 0.0 and float(w.far) <= CrusadeDirector.CHARGE_FROM, "held in ice on his way he gets off at our front all the same (%.1f before it)" % w.far)
	Dir._done(s)


## CX-5-2: going from the knights the Prophet keeps off the tower's road too when that road does not come by his post. The tower is put on its road, so far aside that it comes just where he would stand.
static func _off_the_towers_road(t) -> void:
	var s := Dir._world(1, APART, GH.muster_of("cap7"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	var f: Vector2 = d._anchors.facing
	var across := Vector2(-f.y, f.x)
	var post: Vector2 = d._anchors.prophet
	while d._prophet_from_knights(post, across) == INF and d.elapsed < 170.0 and d.phase == CrusadeDirector.Phase.BATTLE:
		Dir._run(s, 0.5, func() -> void: _hold(d))
	var front: Vector2 = post + f * d._battle.out()
	var nobody: Array[Dictionary] = []
	var tower: WarTower = d.tower
	tower._s = 0.0
	tower.ground_pos = CrusadeDirector._road_at(d._engine_road(tower), 0.0)
	var from := d._prophet_from_knights(post, across)
	for sq in d.halcyon:  # (every one of them on the side the knights strike: he goes as far to the other as he can)
		for p in sq.members():
			p.ground_pos = post + f * 2.0 - across * signf(from) * 8.0
	d._prophet_off = INF
	var would := (d._prophet_place(nobody) - post).dot(across)
	var road := func() -> float:
		var way: Dictionary = d._eng_crosses(tower, front, f)
		return INF if way.is_empty() else float(way.x) - float(way.lean) * (WarDeploy.PROPHET_BACK - CrusadeDirector.PROPHET_CLEAR)
	while tower._s < tower.road_length() and (tower.ground_pos - front).dot(f) > 5.0:
		tower._s += 0.25
		tower.ground_pos = CrusadeDirector._road_at(d._engine_road(tower), tower._s)
	tower.steered = true  # (as on a bridge: its lane may lie that far beside its road)
	tower.lane = tower.aside
	for i in 3:
		tower.aside += (would - float(road.call())) * across.y
		tower.lane = tower.aside
	d._made_way = true
	d._prophet_off = INF
	var goes := (d._prophet_place(nobody) - post).dot(across)
	print("  last charge: (%.1f s, driven to %.1f) he would go %.1f from his post; with the tower's road at %.1f he goes %.1f" % [d.elapsed, from, would, road.call(), goes])
	t.check(absf(would) > CrusadeDirector.PROPHET_ASIDE and absf(float(road.call()) - would) < 0.5, "the tower's road comes where he would stand, not by his post (%.1f, %.1f)" % [road.call(), would])
	t.check(absf(goes - float(road.call())) >= CrusadeDirector.PROPHET_ASIDE - 0.01, "so he keeps off it (%.1f from it)" % absf(goes - float(road.call())))
	Dir._done(s)


## CX-5-2: as the knights come our Prophet goes from them, behind our line and before the gate, and they do not ride him down; when none of them is left he stands at his post again.
static func _the_prophet_steps_away(t, key: String, picks: Array) -> void:
	var s := Dir._world(1, picks, GH.muster_of(key), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	var kn := _knights(d)
	var post := d.prophet.ground_pos
	var w := {"near": INF, "wall": -INF, "front": INF}
	var look := func() -> void:
		_hold(d)
		d.prophet.health = maxf(d.prophet.health, 1.0)
		if d.last_charge.open_at >= 0.0:
			for p in kn.members():
				w.near = minf(float(w.near), p.ground_pos.distance_to(d.prophet.ground_pos))
		w.wall = maxf(float(w.wall), d.prophet.ground_pos.x)
	while d.last_charge.open_at < 0.0 and d.elapsed < 170.0 and d.phase == CrusadeDirector.Phase.BATTLE:
		Dir._run(s, 0.5, look)
	var gone := d.prophet.ground_pos - post
	var centre := 0
	for i in d._battle_companies.size():
		if d._battle_companies[i].name == "centre":
			centre = i
	var c := d._battle_companies[centre]
	var was := c.at
	c.at = c.home + d._anchors.facing * 3.0
	t.check(d._prophet_at(centre) == d._prophet_by, "%s %s: his place does not go out with the centre while they come (%s, %s)" % [key, picks, d._prophet_at(centre), d._prophet_by])
	c.at = was
	var side := -1.0 if d.field.flank_north() else 1.0
	Dir._run(s, 6.0, look)
	print("  last charge %s %s: the Prophet %s from his post at the strike, the nearest knight %.1f in the 6 s after it" % [key, picks, gone, w.near])
	t.check(d.last_charge.how == "strike" and gone.y * side < -1.5, "%s %s: at the strike the Prophet has gone from their side (%s)" % [key, picks, gone])
	t.check(float(w.near) > 2.0, "%s %s: no knight is at him in the 6 s after it (%.1f)" % [key, picks, w.near])
	t.check(float(w.wall) < d.field.gate_front().x + 2.0, "%s %s: he stays before the gate (%.1f)" % [key, picks, w.wall])
	for sq in d.halcyon:
		if String(d._role[sq]) == "flank":
			for p in sq.members():
				p.die(&"frenzy")
			if sq.ranks != null:
				for i in sq.ranks.size():
					sq.ranks.kill(i)
	Dir._run(s, 1.0, look)
	t.check(d._prophet_from_knights(post, Vector2(0.0, 1.0)) == INF, "%s %s: with no knight left nothing drives him" % [key, picks])
	c.at = c.home + d._anchors.facing * 3.0
	t.check(d._prophet_at(centre).distance_to(d._prophet_by + d._anchors.facing * 3.0) < 0.01, "%s %s: and he goes out with the centre again" % [key, picks])
	Dir._done(s)


## CX-5-3: a knight at our line has struck, afraid or held too: the powers that stop him there do not keep the lock shut.
static func _afraid_at_our_line(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	var man: Person = null
	for sq in d.ours:
		if man == null and not d.wall_archers.has(sq) and sq.any_alive():
			man = sq.members()[0]
	var kn := _knights(d).members()
	for i in WarLastCharge.STRIKE_MEN:
		kn[i].ground_pos = man.ground_pos + Vector2(-1.0, float(i) * 0.5)
		kn[i].panic(man.ground_pos, 5.0, &"terror")
	d._know_our_line()
	t.check(WarSquad.flees(kn[0]) and int(d._count_knights().touching) >= WarLastCharge.STRIKE_MEN, "three knights who are afraid at our line are at our line (%s)" % [d._count_knights()])
	Dir._done(s)


## Both spirits are held where the battle goes on whatever happens in it.
static func _hold(d: CrusadeDirector) -> void:
	d.morale.theirs = 100.0
	d.morale.ours = 100.0


## The battle goes on, both spirits held, till the third wave has set out: called by the spirit at `at` seconds, or as soon after it as it can be.
static func _till_out(s: Dictionary, at: float) -> void:
	var d: CrusadeDirector = s.d
	Dir._run(s, at - d.elapsed, func() -> void: _hold(d))
	while not d.third_wave_out() and d.phase == CrusadeDirector.Phase.BATTLE and d.elapsed < CrusadeDirector.KNIGHTS_AT + 1.0:
		d.morale.theirs = 50.0
		Dir._run(s, Dir.DT, func() -> void: d.morale.ours = 100.0)


static func _knights(d: CrusadeDirector) -> WarSquad:
	for sq in d.halcyon:
		if String(d._role[sq]) == "flank":
			return sq
	return null


## How far `at` is from the nearest of our fighters.
static func _to_ours(d: CrusadeDirector, at: Vector2) -> float:
	var best := INF
	for sq in d.ours:
		for q in sq.members():
			best = minf(best, q.ground_pos.distance_to(at))
	return best


static func _in_stream(d: CrusadeDirector, at: Vector2) -> int:
	for r in d.field.stream():
		if r.has_point(at):
			return 1
	return 0


## The root cause: they ride the whole of their road and touch our line, not only its first leg. On the road they keep their wedge, and they strike with the whole body.
static func _they_strike(t, key: String, picks: Array, by: float) -> void:
	var s := Dir._world(1, picks, GH.muster_of(key), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	var kn := _knights(d)
	_till_out(s, 100.0)
	var out := d.elapsed
	var bank := WarField.STREAM_X + WarField.STREAM_W
	var w := {"bank": -1.0, "touch": -1.0, "charge": -1.0, "far": {}, "worst": 0.0, "wet": 0, "near": 0, "ranks": 0, "said": d.strike_in()}
	Dir._run(s, by + 1.0, func() -> void:
		_hold(d)
		if float(w.touch) >= 0.0:
			return
		if float(w.bank) < 0.0 and kn.lead().x >= bank:
			w.bank = d.elapsed - out
		if kn.riding():
			for p in kn.members():
				var id := p.get_instance_id()
				w.far[id] = float(w.far.get(id, 0.0)) + Dir.DT if p.ground_pos.distance_to(kn.slot_of(p)) > 3.0 else 0.0
				w.worst = maxf(float(w.worst), float(w.far[id]))
				w.wet = int(w.wet) + _in_stream(d, p.ground_pos)
			for i in kn.ranks.size():
				w.wet = int(w.wet) + (_in_stream(d, kn.rank_world(i)) if kn.ranks.is_living(i) else 0)
		elif float(w.charge) < 0.0:
			w.charge = _to_ours(d, kn.lead())
		var n := 0
		for p in kn.members():
			n += 1 if _to_ours(d, p.ground_pos) <= WarLastCharge.STRIKE_NEAR else 0
		if n >= WarLastCharge.STRIKE_MEN:
			w.touch = d.elapsed - out
			for i in kn.ranks.size():
				if kn.ranks.is_living(i):
					w.ranks = int(w.ranks) + 1
					w.near = int(w.near) + (1 if _to_ours(d, kn.rank_world(i)) <= 12.0 else 0))
	print("  last charge %s %s: out at %.1f, over the ford after %.1f s, charge from %.1f, strike after %.1f s (foretold %.1f), %d of %d ranks near" % [key, picks, out, w.bank, w.charge, w.touch, w.said, w.near, w.ranks])
	t.check(out <= 100.0 + WarLastCharge.SET_OUT_IN + 0.3, "%s %s: called at 100 s they set out 3 s later (%.1f s)" % [key, picks, out])
	t.check(float(w.bank) >= 0.0 and float(w.bank) <= 25.0, "%s %s: the knights are over the ford 25 s after they set out (%.1f s, lead %s)" % [key, picks, w.bank, kn.lead()])
	t.check(float(w.touch) >= 0.0 and float(w.touch) <= by, "%s %s: three knights touch our line within %.0f s (%.1f s)" % [key, picks, by, w.touch])
	t.check(float(w.worst) <= 2.0, "%s %s: on the road nobody is more than 3 from his place for longer than 2 s (%.1f s)" % [key, picks, w.worst])
	t.check(int(w.wet) == 0, "%s %s: they ride over the ford, not through the stream (%d steps in the water)" % [key, picks, w.wet])
	t.check(float(w.charge) > 8.0 and float(w.charge) <= CrusadeDirector.CHARGE_FROM + 0.1, "%s %s: they charge from 10 before our line (%.1f)" % [key, picks, w.charge])
	t.check(int(w.near) * 2 >= int(w.ranks) and int(w.ranks) > 0, "%s %s: at least half of the ranks are within 12 of our men at the strike (%d of %d)" % [key, picks, w.near, w.ranks])
	t.check(absf(float(w.said) - float(w.touch)) <= 5.0, "%s %s: the strip foretells the strike (%.1f s, it was %.1f s)" % [key, picks, w.said, w.touch])
	t.check(d.last_charge.how == "strike" and absf(d.last_charge.open_at - out - float(w.touch)) <= 1.0, "%s %s: the strike opens the lock (%s after %.1f s)" % [key, picks, d.last_charge.how, d.last_charge.open_at - out])
	Dir._done(s)


## No other body's hour, place or time of setting out has moved, in any layout.
static func _nobody_else_moves(t) -> void:
	for key: String in PLANNED:
		var moved: Array[String] = []
		var rows := 0
		for picks in WarField.combinations():
			var s := Dir._world(1, picks, GH.muster_of(key), Town.Look.DAY)
			var d: CrusadeDirector = s.d
			Dir._run(s, 0.2)
			for mover: Variant in d._routes:
				var sq: WarSquad = mover.members()[0] if mover is WarBattalion else mover
				var role := String(d._role[sq])
				if role == "flank":
					continue
				rows += 1
				var r: Dictionary = d._routes[mover]
				var got := [float(d._go_at.get(mover, -1.0)), float(r.get("hour", -1.0)), r.get("start", Vector2.ZERO)]
				if not (PLANNED[key].get(role, []) as Array).any(func(w: Array) -> bool: return absf(w[0] - got[0]) < 0.01 and w[1] == got[1] and (w[2] as Vector2).is_equal_approx(got[2])):
					moved.append("%s %s %s" % [picks, role, got])
			Dir._done(s)
		t.check(moved.is_empty() and rows >= 72 * 5, "%s: nobody else's hour, place or time of setting out moved in 72 layouts (%d bodies, %d moved: %s)" % [key, rows, moved.size(), moved.slice(0, 3)])


## By the first moment they can be called the knights stand in the camp at their own place on the ford's side (the back rows of their ranks beyond the map's edge, as every deep body there), and they stay there till they are called.
static func _in_the_camp(t) -> void:
	for key: String in ["dev", "cap7"]:
		var s := Dir._world(1, APART, GH.muster_of(key), Town.Look.DAY)
		var d: CrusadeDirector = s.d
		var kn := _knights(d)
		Dir._run(s, d.last_charge.earliest() - d.elapsed, func() -> void: _hold(d))
		var far := 0.0
		for p in kn.members():
			far = maxf(far, p.ground_pos.distance_to(kn.slot_of(p)))
		t.check(not kn.figures_coming() and d.block_of(kn) == null and kn.lead().distance_to(d._knight_place()) < 0.6 and far < 1.0,
			"%s: at %.0f s the knights stand at their place in the camp (%s, the farthest %.1f from his place)" % [key, d.elapsed, kn.lead(), far])
		t.check(signf(kn.lead().y) == signf(d.field.ford_y()) and d.field.camp().has_point(kn.lead()), "%s: on the ford's side" % key)
		Dir._run(s, 6.0, func() -> void: _hold(d))
		t.check(kn.lead().distance_to(d._knight_place()) < 0.6 and not d.third_wave_out() and d.strike_in() < 0.0 and d.champion == null, "%s: they stay while the spirit is high, and nothing foretells them" % key)
		Dir._done(s)


## Called while they still walk into the camp, or before they have come on at all, they ride from where they are.
static func _called_as_they_come(t) -> void:
	for at: float in [62.0, 80.0]:
		var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
		var d: CrusadeDirector = s.d
		var kn := _knights(d)
		Dir._run(s, 1.0)
		var men := kn.alive_count()
		d.last_charge.setup(at - WarLastCharge.CALL_AFTER_SECOND)  # (sooner than their plan)
		_till_out(s, at)
		var from := kn.lead()
		var w := {"back": 0}
		Dir._run(s, 48.0, func() -> void:
			_hold(d)
			w.back = int(w.back) + (1 if kn.riding() and kn.facing.x < -0.5 else 0))
		t.check(from.x < CrusadeDirector.KNIGHT_X - 0.5 and d.last_charge.how == "strike" and int(w.back) == 0, "called at %.0f s, on their way in at %s, they ride from there and strike (%s after %.1f s)" % [at, from, d.last_charge.how, d.last_charge.open_at - d.last_charge.out_at])
		t.check(not kn.offstage and d.block_of(kn) == null and kn.alive_count() > 0 and kn.alive_count() <= men, "with everybody on the field (%d of %d)" % [kn.alive_count(), men])
		Dir._done(s)


## Review focus 3: called while the second wave, or a column of two hundred ranks, is on the road. No hour moves, the knights ride and strike, and on the ford's and the flank's one side they ride past the foot,
## not through it: the column gives them the ford.
static func _the_road_is_shared(t) -> void:
	for at: float in [100.0, 114.0]:
		var s := Dir._world(1, SAME, GH.muster_of("cap7"), Town.Look.DAY)
		var d: CrusadeDirector = s.d
		var kn := _knights(d)
		_till_out(s, at)
		var hours := {}
		for mover: Variant in d._go_at:
			hours[mover] = d._go_at[mover]
		var w := {"worst": 0, "roles": {}, "t": 0.0}
		Dir._run(s, 40.0, func() -> void:
			_hold(d)
			for mover: Variant in hours.keys():
				if not is_instance_valid(mover) or not d._go_at.has(mover):
					hours.erase(mover)
				elif absf(float(d._go_at[mover]) - float(hours[mover])) > 0.01:
					w.moved = String(d._role[mover.members()[0] if mover is WarBattalion else mover])
			if not kn.riding() or d.elapsed < float(w.t):
				return
			w.t = d.elapsed + 0.5
			var mine := _bodies(kn)
			for sq in d.halcyon:
				var role := String(d._role[sq])
				if not role in ["hold", "shoot", "vanguard", "column"] or sq.offstage:
					continue
				var n := 0
				for m in mine:
					for o in _bodies(sq):
						if m.distance_squared_to(o) < 0.0625:
							n += 1
							break
				w.worst = maxi(int(w.worst), n)
				w.roles[role] = maxi(int(w.roles.get(role, 0)), n))
		t.check(d.last_charge.how == "strike" and d.last_charge.open_at - d.last_charge.out_at <= 50.0, "called at %.0f s with the foot on the road the knights ride and strike (%s after %.1f s)" % [at, d.last_charge.how, d.last_charge.open_at - d.last_charge.out_at])
		t.check(not w.has("moved"), "and no body's hour moves (%s)" % w.get("moved", ""))
		t.check(int(w.worst) <= 5, "they ride past the foot: no more than 5 of 70 brush a man of it (%s)" % [w.roles])
		Dir._run(s, 30.0, func() -> void: _hold(d))
		t.check(d.columns_left() == 0, "and the columns of ranks reach their blocks after them (%d still on the road at %.0f s)" % [d.columns_left(), d.elapsed])
		Dir._done(s)


## Men who came over to us stand on their road: the knights ride on through them, strike whoever stands in their way as they pass, and only our own line is struck by the charge and
## opens the lock.
static func _turned_men_by_the_road(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	var kn := _knights(d)
	Dir._run(s, 98.0, func() -> void: _hold(d))
	var road := d._knight_road()
	var posts: Array[Vector2] = [road[2] + Vector2(3.0, 0.0), road[2].lerp(road[3], 0.35)]
	var over: Array[WarSquad] = []
	for sq in d.halcyon.duplicate():
		if over.size() < 2 and String(d._role[sq]) in ["line", "hold"] and not sq.broken() and not sq.offstage and sq.living() >= 6:
			d._turn(sq)
			over.append(sq)
	t.check(over.size() == 2, "two squads have come over to us")
	var w := {"left": -1.0, "to_line": INF, "hurt": {}, "opened": -1.0, "slow": 0.0, "was": kn.lead()}
	_till_out(s, d.elapsed)
	for k in over.size():
		for i in over[k].members().size():
			var p: Person = over[k].members()[i]
			p.ground_pos = posts[k] + Vector2(float(i % 4) * 0.7 - 1.0, float(i / 4) * 0.7 - 0.7)
	Dir._run(s, 60.0, func() -> void:
		_hold(d)
		for k in over.size():
			if over[k].any_alive():
				over[k].order(WarSquad.Order.HOLD, posts[k])
		if d.last_charge.open_at >= 0.0 and float(w.opened) < 0.0:
			w.opened = d.elapsed - d.last_charge.out_at
			for p in kn.members():
				w.to_line = minf(float(w.to_line), _to_line(d, p.ground_pos))
		for sq in over:
			for p in sq.members():
				var by: Object = p.struck_by.get_ref() if p.struck_by != null else null
				if by != null and kn.riding() and kn.members().has(by):
					w.hurt[p.get_instance_id()] = true
		if float(w.left) < 0.0:
			if kn.riding():
				w.slow = maxf(float(w.slow), Dir.DT * WarPace.ride_speed(1.6) - kn.lead().distance_to(w.was))
				w.was = kn.lead()
			else:
				w.left = _to_line(d, kn.lead()))
	print("  turned men by the road: left it %.1f before our line, opened after %.1f s with a knight %.1f from our line, %d turned men struck in passing" % [w.left, w.opened, w.to_line, w.hurt.size()])
	t.check(float(w.left) > 8.0 and float(w.left) <= CrusadeDirector.CHARGE_FROM + 0.1, "past turned men the knights keep to their road till 10 before our own line (%.1f)" % w.left)
	t.check(float(w.slow) < 0.02, "and never slow down for them (%.3f short in a step)" % w.slow)
	t.check(d.last_charge.how == "strike" and float(w.opened) >= 30.0 and float(w.to_line) <= WarLastCharge.STRIKE_NEAR, "the lock opens as they strike our own line, not a turned man (%s after %.1f s, %.1f from it)" % [d.last_charge.how, w.opened, w.to_line])
	t.check(w.hurt.size() >= 3, "who stands in their way is struck as they pass (%d men)" % w.hurt.size())
	Dir._done(s)
	# Who counts as our line: no man of a squad that turned, nobody more than 12 before our front, no archer on the wall.
	s = Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	d = s.d
	Dir._run(s, 1.0)
	var man: Person = null
	for sq in d.ours:
		if String(d._role.get(sq, "")) == "line" and not d.wall_archers.has(sq):
			man = sq.members()[0]
	var far: Vector2 = d.line_front() + d._anchors.facing * 12.5
	man.ground_pos = far
	d._know_our_line()
	t.check(d._nearest_of_ours(far, 5.0) == INF, "a man of ours 12.5 before our front does not count")
	man.ground_pos = d.line_front() + d._anchors.facing * 11.5
	d._know_our_line()
	t.check(d._nearest_of_ours(man.ground_pos, 5.0) < 0.01, "one 11.5 before it does")
	for sq in d.ours:
		if sq.members().has(man):
			d._turned[sq] = true
	d._know_our_line()
	t.check(d._nearest_of_ours(man.ground_pos, 1.0) == INF, "but not once his squad is one that came over")
	Dir._done(s)


## No horse stands in another: from 2 s after the strike to 12 s after it at most a tenth of the living fighters of the knights is nearer than 0.8 to another knight, fighter or rank, and never more than a quarter of them. They are spread along our front, each on a man
## of his own, and those who have no room wait behind.
static func _room_for_horses(t, key: String, picks: Array) -> void:
	var s := Dir._world(1, picks, GH.muster_of(key), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	var kn := _knights(d)
	_till_out(s, 100.0)
	var w := {"n": 0, "close": 0, "worst": 0.0, "worst_at": 0.0, "next": 0.0, "wide": 0.0, "foes": 0, "fight": 0, "looks": 0, "ranks": 0, "rank_n": 0}
	while d.last_charge.open_at < 0.0 and d.phase == CrusadeDirector.Phase.BATTLE and d.elapsed < 170.0:
		Dir._run(s, 0.1, func() -> void: _hold(d))
	Dir._run(s, 12.0, func() -> void:
		_hold(d)
		var after := d.elapsed - d.last_charge.open_at
		if after < 2.0 or after < float(w.next):
			return
		w.next = after + 0.25
		var men := PackedVector2Array()
		var on := {}
		for p in kn.members():
			if p.is_alive():
				men.append(p.ground_pos)
				if p.mind == Person.Mind.FIGHT and is_instance_valid(p.fight_target) and p.ground_pos.distance_to(p.fight_target.ground_pos) <= p.fight_reach + 0.05:
					on[p.fight_target.get_instance_id()] = true
					w.fight += 1
		var all := men.duplicate()
		for i in kn.ranks.size():
			if kn.ranks.is_living(i):
				all.append(kn.rank_world(i))
		var close := 0
		var lo := INF
		var hi := -INF
		for i in all.size():
			var near := false
			for j in all.size():
				near = near or (j != i and all[i].distance_squared_to(all[j]) < 0.64)
			if i < men.size():
				close += int(near)
				lo = minf(lo, men[i].y)
				hi = maxf(hi, men[i].y)
			elif after >= 5.0:  # (they come up from the road's narrow body meanwhile)
				w.ranks += int(near)
				w.rank_n += 1
		w.n += men.size()
		w.close += close
		w.wide += hi - lo
		w.foes += on.size()
		w.looks += 1
		if men.size() > 0 and float(close) / float(men.size()) > float(w.worst):
			w.worst = float(close) / float(men.size())
			w.worst_at = after)
	var looks := maxf(float(w.looks), 1.0)
	print("  room for horses %s %s: %.0f %% of %d too close, at worst %.0f %% (%.1f s after the strike); %.1f fighters spread %.1f wide, %.1f at a man, on %.1f men; %.0f %% of the ranks too close" % [key, picks, 100.0 * float(w.close) / maxf(float(w.n), 1.0), w.n, 100.0 * float(w.worst), w.worst_at,
		float(w.n) / looks, float(w.wide) / looks, float(w.fight) / looks, float(w.foes) / looks, 100.0 * float(w.ranks) / maxf(float(w.rank_n), 1.0)])
	t.check(d.last_charge.how == "strike" and int(w.n) >= 100, "%s %s: the knights struck and fight on (%s, %d)" % [key, picks, d.last_charge.how, w.n])
	t.check(float(w.close) <= 0.1 * float(w.n), "%s %s: at most a tenth of them is nearer than 0.8 to another (%d of %d)" % [key, picks, w.close, w.n])
	t.check(float(w.worst) <= 0.25, "%s %s: and never more than a quarter (%.0f %%, %.1f s after the strike)" % [key, picks, 100.0 * float(w.worst), w.worst_at])
	t.check(float(w.ranks) <= 0.1 * float(w.rank_n), "%s %s: nor are their ranks (%d of %d)" % [key, picks, w.ranks, w.rank_n])
	t.check(float(w.foes) >= 0.8 * float(w.fight), "%s %s: each fights a man of his own (%.1f on %.1f)" % [key, picks, float(w.fight) / looks, float(w.foes) / looks])
	Dir._done(s)


## How far `at` is from the nearest fighter of our own line (nobody who came over to us).
static func _to_line(d: CrusadeDirector, at: Vector2) -> float:
	var best := INF
	for sq in d.ours:
		if d._turned.has(sq) or d.wall_archers.has(sq):
			continue
		for q in sq.members():
			if q.is_alive():
				best = minf(best, q.ground_pos.distance_to(at))
	return best


static func _bodies(sq: WarSquad) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in sq.members():
		if not p.parked:
			out.append(p.ground_pos)
	if sq.ranks != null:
		for i in sq.ranks.size():
			if sq.ranks.is_living(i):
				out.append(sq.rank_world(i))
	return out


## Review focus 4: the unbroken company nearest their flank, else one that lives, else the gate.
static func _where_they_go(t) -> void:
	for picks: Array in [SAME, SOUTH]:
		var s := Dir._world(1, picks, GH.muster_of("dev"), Town.Look.DAY)
		var d: CrusadeDirector = s.d
		Dir._run(s, 1.0)
		var out := -1.0 if d.field.flank_north() else 1.0
		var all := d._battle_companies.duplicate()
		all.sort_custom(func(a: WarBattleLine.Company, b: WarBattleLine.Company) -> bool: return a.at.y * out > b.at.y * out)
		var near := func(c: WarBattleLine.Company) -> bool: return d._knights_goal().distance_to(c.at) <= c.half + CrusadeDirector.CONTACT_GAP + 0.01
		t.check(all.size() >= 3 and near.call(all[0]) and d._knights_goal().y * out > all[0].at.y * out, "%s: they go for the outer end of the company on their flank (%s)" % [picks, d._knights_goal()])
		all[0].broken = true
		t.check(near.call(all[1]), "%s: it is broken: the next one (%s)" % [picks, d._knights_goal()])
		all[1].alive = 0
		t.check(near.call(all[2]), "%s: that one is dead: the one after it (%s)" % [picks, d._knights_goal()])
		for i in range(2, all.size()):
			all[i].broken = true
		t.check(near.call(all[0]), "%s: none unbroken: one that lives (%s)" % [picks, d._knights_goal()])
		for c: WarBattleLine.Company in all:
			c.alive = 0
		t.check(d._knights_goal() == d.field.gate_front(), "%s: none alive: the gate's front (%s)" % [picks, d._knights_goal()])
		Dir._done(s)


## And they never stand still on the way when the whole of our line falls before them.
static func _never_still(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	var kn := _knights(d)
	_till_out(s, 101.0)
	Dir._run(s, 14.0, func() -> void: _hold(d))
	var all_fall := func() -> void:
		for sq in d.ours:
			if d.wall_archers.has(sq):
				continue
			if sq.ranks != null:
				for i in sq.ranks.size():
					if sq.ranks.is_living(i):
						sq.ranks.kill(i)
			for p in sq.members().duplicate():
				p.deathless = Callable()  # (a god's power spares our men)
				p.deathless_all = false
				Dir._kill(s, p)
	var w := {"was": kn.lead(), "t": d.elapsed + 2.0, "still": 0}
	var gate := d.field.gate_front()
	Dir._run(s, 30.0, func() -> void:
		_hold(d)
		all_fall.call()  # (whoever steps up from the ranks too)
		if d.elapsed < float(w.t):
			return
		w.t = float(w.t) + 2.0
		w.still = int(w.still) + (1 if kn.lead().distance_to(w.was) < 1.5 and kn.lead().distance_to(gate) > 4.0 else 0)
		w.was = kn.lead())
	t.check(int(w.still) == 0 and kn.lead().distance_to(gate) < 10.0, "our line falls while they ride: they come on to the gate and never stand (%s, still %d times)" % [kn.lead(), w.still])
	Dir._done(s)


## The Champion rides as fast as the knights to the front of our centre, the ram or no ram; his guard and his priest walk after him at the foot's pace and then ring him; the ram keeps its crew.
static func _the_champion_rides(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	var after: Array[WarSquad] = []
	for sq: WarSquad in d._after_champion:
		after.append(sq)
	var champ := d._champion_squad()
	var out := d.elapsed
	var w := {"fast": 0.0, "was": champ.lead(), "near": -1.0, "ring": -1.0, "foot": 0.0, "at": after.map(func(sq: WarSquad) -> Vector2: return sq.lead()), "ram": 0}
	var ride := WarPace.ride_speed(float(WarUnits.stats(WarUnits.H4).pace))
	Dir._run(s, 160.0, func() -> void:
		_hold(d)
		if d.champion != null and is_instance_valid(d.champion):
			d.champion.health = maxf(d.champion.health, 1.0)
		if champ.riding():
			w.fast = maxf(float(w.fast), champ.lead().distance_to(w.was) / Dir.DT)
		w.was = champ.lead()
		if float(w.near) < 0.0 and champ.any_alive():
			for c in d._battle_companies:
				if c.name == "centre" and champ.lead().distance_to(c.at) < 6.0:
					w.near = d.elapsed - out
		for i in after.size():
			if not is_instance_valid(after[i]) or not after[i].any_alive():
				continue
			if after[i].current_order == WarSquad.Order.MARCH:
				w.foot = maxf(float(w.foot), after[i].lead().distance_to(w.at[i]) / Dir.DT)
			elif after[i].current_order == WarSquad.Order.GUARD and float(w.ring) < 0.0:
				w.ring = d.elapsed - out
			w.at[i] = after[i].lead())
	print("  last charge: the Champion %.2f a second, at our centre after %.1f s; his guard %.2f a second, with him after %.1f s; the ram's crew %s" % [w.fast, w.near, w.foot, w.ring, d.ram.crews_left() if is_instance_valid(d.ram) else "-"])
	t.check(after.size() == 2, "his guard and his priest set out after him (%d)" % after.size())
	t.check(absf(float(w.fast) - ride) < 0.12, "the Champion rides at the knights' speed (%.2f of %.2f)" % [w.fast, ride])
	t.check(float(w.near) > 0.0 and float(w.near) <= 60.0, "he is at our centre within a minute (%.1f s)" % w.near)
	t.check(float(w.foot) <= 1.0, "nobody runs to catch him up (%.2f a second)" % w.foot)
	t.check(float(w.ring) >= 60.0 and float(w.ring) <= 120.0, "they ring him when they have come up with him (%.1f s)" % w.ring)
	Dir._done(s)


## CX-2-11: he rides as the knights do, in their art, to our front; there he leaves his horse in a puff of dust, and from then on he is himself and goes on foot. His health, his blow and his reach stay as they are, and
## the stakes that stop a horse are not for him.
static func _the_champion_dismounts(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	var champ := d._champion_squad()
	var c := d.champion
	var had := [c.health, champ._blow[c], c.fight_reach, c.fight_swing, c.pace]
	# The stakes: a knight who rides onto them is hurt and halted, the Champion on his horse is not.
	var knight := _knights(d).members()[0]
	var row: PackedVector2Array = WarDeploy.work_spots(d.field).stakes
	var stood := [c.ground_pos, knight.ground_pos, knight.health]
	var works := d.works
	d.works = WarWorks.new().setup(d.field, {"works": {"stakes": 1}})
	c.ground_pos = (row[0] + row[1]) * 0.5
	knight.ground_pos = c.ground_pos
	d._work_effects(0.25)
	t.check(knight.health < float(stood[2]) and c.health == float(had[0]) and c.wait == 0.0, "the stakes stop a knight, and cost the Champion nothing (%.1f, %.1f)" % [knight.health, c.health])
	c.ground_pos = stood[0]
	knight.ground_pos = stood[1]
	d.works.free()
	d.works = works
	for p: Person in [c, knight]:
		p.free_pace(d._hold_key)
	d.dust = WarDust.new()
	var w := {"rode": 0.0, "wrong": 0, "left": -1.0, "from": -1.0, "dust": 0, "foot": 0.0, "soon": 0.0, "off": c.ground_pos, "was": c.ground_pos, "back": 0, "blow": false}
	var foot := WarPace.lead_speed(c.pace, 1.0, WarSquad.Order.CHARGE, false, 0.0)
	Dir._run(s, 70.0, func() -> void:
		_hold(d)
		if not is_instance_valid(c) or not c.is_alive():
			return
		var step := c.ground_pos.distance_to(w.was) / Dir.DT
		w.was = c.ground_pos
		if float(w.left) < 0.0 and c.design_wanted == "champion":
			w.left = d.elapsed
			w.from = _to_line(d, c.ground_pos)
			w.dust = d.dust.live()
			w.blow = c.struck_at >= 0.0 or c.swing_rest() > 0.0
			w.off = c.ground_pos
			return
		if float(w.left) < 0.0:
			w.rode = d.elapsed
			w.wrong += int(c.design_wanted != "holy_knight" or not champ.riding() or not champ.mounted())
		else:
			w.back += int(c.design_wanted != "champion" or champ.mounted())
			if d.elapsed - float(w.left) <= 5.05:
				w.soon = c.ground_pos.distance_to(w.off) / 5.0
			if c.mind != Person.Mind.FIGHT and not c.is_down() and d.elapsed - float(w.left) > 1.0:
				w.foot = maxf(float(w.foot), step))
	d.dust.free()
	d.dust = null
	var most := foot * (WarPace.DRESS_CAP + WarPace.CLOSE_GAIN * WarPace.CLOSE_MAX)  # (as any man on foot who closes up to his place)
	print("  last charge: the Champion leaves his horse %.1f before our line (%s); on foot %.2f a second, %.2f at most (%.2f, %.2f)" % [w.from, "a blow" if w.blow else "no blow", w.soon, w.foot, foot, most])
	t.check(float(w.rode) > 0.0 and int(w.wrong) == 0, "he rides in the knights' art from the camp on (%d wrong)" % w.wrong)
	t.check(float(w.left) > 0.0 and float(w.from) <= 4.5 and (float(w.from) >= 3.0 or bool(w.blow)), "about 4 before our line, or at the first blow there, he leaves his horse (%.1f)" % w.from)
	t.check(int(w.back) == 0, "and does not mount again")
	t.check(int(w.dust) >= 2, "in a puff of dust (%d)" % w.dust)
	t.check(float(w.soon) > 0.1 and float(w.soon) <= foot and float(w.foot) <= most + 0.02, "from then on he goes at his own pace on foot (%.2f of %.2f, %.2f of %.2f)" % [w.soon, foot, w.foot, most])
	t.check([had[1], had[2], had[3], had[4]] == [champ._blow[c], c.fight_reach, c.fight_swing, c.pace], "his blow, reach, swing and pace are as they were")
	Dir._done(s)


## He leaves his horse where he is, too, when his knights are gone; and he comes on, on foot. A power that kills every knight in the camp: he sets out on foot. When no company of ours stands he rides on with his knights, and
## leaves his horse before the gate.
static func _his_ride_ends_early(t) -> void:
	var g := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var gd: CrusadeDirector = g.d
	_till_out(g, 100.0)
	Dir._run(g, 8.0, func() -> void: _hold(gd))
	Dir._run(g, 1.0, func() -> void:
		_hold(gd)
		for c in gd._battle_companies:
			c.broken = true)
	var rider := gd._champion_squad()
	gd._battle_companies.clear()
	t.check(gd.champion.design_wanted == "holy_knight" and rider.riding() and not gd._his_ride_is_over(rider, INF), "no company of ours stands: he rides on")
	gd.champion.ground_pos = gd.field.gate_front() + Vector2(-3.5, 0.0)
	t.check(gd._his_ride_is_over(rider, INF), "and leaves his horse before the gate")
	Dir._done(g)
	for why: String in ["knights", "camp"]:
		var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
		var d: CrusadeDirector = s.d
		if why == "camp":
			Dir._run(s, d.last_charge.earliest() - 1.0, func() -> void: _hold(d))
			_fell_knights(s, 1.0)
			_till_out(s, d.elapsed + 1.0)
		else:
			_till_out(s, 100.0)
			Dir._run(s, 8.0, func() -> void: _hold(d))
			t.check(d.champion.design_wanted == "holy_knight" and d._champion_squad().riding(), "%s: he rides" % why)
			_fell_knights(s, 1.0)
		Dir._run(s, 1.0, func() -> void: _hold(d))
		var at := d.champion.ground_pos
		t.check(d.champion.design_wanted == "champion" and not d._champion_squad().riding() and not d._champion_squad().mounted(), "%s: he is on foot (%s)" % [why, d.champion.design_wanted])
		Dir._run(s, 6.0, func() -> void: _hold(d))
		var went := (d.champion.ground_pos.x - at.x) / 6.0
		t.check(went > 0.2 and went < WarPace.ride_speed(float(WarUnits.stats(WarUnits.H4).pace)) * 0.85, "%s: and comes on at a foot's pace (%.2f a second)" % [why, went])
		Dir._done(s)


## Before he is at our front a man of ours who gets a blow in brings him off his horse; an arrow from far away does not.
static func _struck_from_his_horse(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	var c := d.champion
	while d.elapsed < 160.0 and _to_line(d, c.ground_pos) > 8.5:
		Dir._run(s, Dir.DT, func() -> void: _hold(d))
	var man: Person = d.ours[0].members()[0]
	c.hurt(0.5, man)
	Dir._run(s, 0.6, func() -> void: _hold(d))
	t.check(man.ground_pos.distance_to(c.ground_pos) > WarSquad.BLOCKS and c.design_wanted == "holy_knight" and d._champion_squad().riding(), "a blow from far away leaves him on his horse (%.1f before our line)" % _to_line(d, c.ground_pos))
	man.ground_pos = c.ground_pos + Vector2(0.6, 0.0)
	c.hurt(0.5, man)
	Dir._run(s, 0.3, func() -> void: _hold(d))
	t.check(c.design_wanted == "champion" and not d._champion_squad().riding() and _to_line(d, c.ground_pos) > 0.0, "a man at his side brings him off it (%s)" % c.design_wanted)
	Dir._done(s)


## Kills `share` of the knights where they stand, the men drawn as ranks first.
static func _fell_knights(s: Dictionary, share: float) -> void:
	var d: CrusadeDirector = s.d
	var kn := _knights(d)
	var left := ceili(float(kn.alive_count()) * share)
	for i in kn.ranks.size():
		if left > 0 and kn.ranks.is_living(i):
			kn.ranks.kill(i)
			left -= 1
	for p in kn.members().duplicate():
		if left > 0:
			Dir._kill(s, p)
			left -= 1


## Review focus 1: a power that kills two thirds of the knights in their camp opens nothing before the rest set out, and then at once.
static func _killed_in_the_camp(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	Dir._run(s, d.last_charge.earliest() - 1.0, func() -> void: _hold(d))
	_fell_knights(s, 2.0 / 3.0)
	Dir._run(s, 12.0, func() -> void: _hold(d))
	t.check(d.morale.locked() and d.morale.theirs_floor == WarMorale.LOCK_FLOOR and d.last_charge.state == WarLastCharge.State.WAITING, "two thirds of the knights are dead in the camp: the lock stays shut")
	_till_out(s, d.elapsed)
	t.check(d.morale.theirs_floor == WarMorale.LOCK_FLOOR or d.last_charge.how == "spent", "till the rest set out")
	Dir._run(s, 1.0, func() -> void: _hold(d))
	t.check(d.last_charge.how == "spent" and d.morale.theirs_floor < WarMorale.LOCK_FLOOR and _knights(d).riding(), "then it opens at once, and the rest ride (%s, floor %.1f)" % [d.last_charge.how, d.morale.theirs_floor])
	Dir._run(s, WarMorale.LOCK_OPENS_IN, func() -> void: _hold(d))
	t.check(not d.morale.locked(), "15 s later it is gone")
	Dir._done(s)


## With every knight dead the Champion still comes, and the battle can still be won.
static func _all_killed_in_the_camp(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	Dir._run(s, d.last_charge.earliest() - 1.0, func() -> void: _hold(d))
	_fell_knights(s, 1.0)
	Dir._run(s, 0.5)
	t.check(d._count_knights().able == 0, "every knight is dead in the camp")
	_till_out(s, d.elapsed + 1.0)
	Dir._run(s, WarMorale.LOCK_OPENS_IN + 1.0, func() -> void: _hold(d))
	t.check(d.champion != null and d.champion.is_alive() and d.last_charge.how == "spent" and not d.morale.locked() and d.strike_in() < 0.0, "the Champion comes, the lock is gone, no strike is foretold (%s)" % d.last_charge.how)
	t.check((s.banners as Array).has(WarScenes.rides_line_at(-1, d.field)) and not (s.banners as Array).has(CrusadeDirector.BANNER_KNIGHTS % d.field.flank_name()), "the banner names the Champion and says nothing of the knights")
	d.morale.theirs = 5.0
	for i in 2:
		d.morale.bearer_fell()
	Dir._run(s, 0.5)
	t.check(d.phase == CrusadeDirector.Phase.WON and d.reason() == "broken", "and the battle is won (%s)" % d.reason())
	Dir._done(s)


## Review focus 2: the Champion is felled while the spirit stands at the lock: his 40 is owed, paid once as the lock opens, and the bar never goes up by it.
static func _owed_at_the_lock(t) -> void:
	var s := Dir._world(1, SAME, GH.muster_of("dev"), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	_till_out(s, 100.0)
	d.morale.theirs = WarMorale.LOCK_FLOOR
	for i in 3:
		Dir._kill(s, d.champion)
	Dir._run(s, 1.0, func() -> void: d.morale.ours = 100.0)
	t.check(d.last_charge.state == WarLastCharge.State.RIDING and d.morale.theirs >= WarMorale.LOCK_FLOOR and d.morale.theirs < WarMorale.LOCK_FLOOR + 1.0 and d.morale.owed >= WarMorale.CHAMPION_FELLED and d.morale.owed < WarMorale.CHAMPION_FELLED + 5.0,
		"at the lock his fall is owed (%.1f, owed %.1f)" % [d.morale.theirs, d.morale.owed])
	var w := {"was": d.morale.theirs, "up": 0.0, "won": -1.0, "opened": -1.0}
	Dir._run(s, 70.0, func() -> void:
		d.morale.ours = 100.0
		if float(w.opened) < 0.0 and d.last_charge.open_at >= 0.0:
			w.opened = d.elapsed
		w.up = maxf(float(w.up), d.morale.theirs - float(w.was))
		w.was = d.morale.theirs)
	t.check(float(w.opened) > 0.0 and d.phase == CrusadeDirector.Phase.WON and d.reason() == "broken", "it is paid as the lock opens, and Halcyon breaks (%s)" % d.reason())
	t.check(d.elapsed - float(w.opened) >= WarMorale.LOCK_OPENS_IN * 0.9 and d.elapsed - float(w.opened) <= WarMorale.LOCK_OPENS_IN + 1.0, "evenly over 15 s, not in one blow (%.1f s)" % (d.elapsed - float(w.opened)))
	t.check(float(w.up) <= 1.0, "the bar never jumps up (%.2f at most, men who rally)" % w.up)
	Dir._done(s)

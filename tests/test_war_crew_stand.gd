extends RefCounted
## Where the engines' crews stand (Crusade War 4 C3, art round 1): the authored stand points (parts_spec.json "crew", screen px from the engine's foot) put each pusher's hands on
## the machine's body as seen on screen, nobody stands in the ram log's way, every point is within a walking crew's reach, a crew faces its engine, and the haulers' rope exists only
## while they haul.

const CDT := preload("res://tests/test_crusade_director.gd")
const DIR := "res://assets/pixellab/war/parts/"
const ENGINES := ["ram", "tower", "catapult"]


## The body's opaque pixels, relative to the foot: the sheet's body cell with the parts and the wheel set at rest on it (the log, the arm, the ramp raised).
static func body_mask(name: String, side: String) -> Dictionary:
	var e := WarParts.engine(name, side)
	var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + String(e.png)))
	var cell: Array = e.cell
	var foot: Array = e.foot
	var out := {}
	var take := func(rect: Array, attach: Array, pivot: Array) -> void:
		var at := Vector2i(int(float(attach[0]) - float(pivot[0])), int(float(attach[1]) - float(pivot[1])))
		for y in int(rect[3]):
			for x in int(rect[2]):
				if img.get_pixel(int(rect[0]) + x, int(rect[1]) + y).a > 0.0:
					out[Vector2i(at.x + x - int(foot[0]), at.y + y - int(foot[1]))] = true
	for y in int(cell[1]):
		for x in int(cell[0]):
			if img.get_pixel(x, y).a > 0.0:
				out[Vector2i(x - int(foot[0]), y - int(foot[1]))] = true
	for pname in e.parts:
		var p: Dictionary = e.parts[pname]
		if not p.get("loose", false):
			take.call(p.rect, p.attach, p.pivot)
	for w: Dictionary in e.get("wheels", []):
		take.call([w.rect[0], w.rect[1], w.rect[2], w.rect[3]], w.attach, w.pivot)
	return out


## The hands' signed distance to the body: positive outside (to the nearest opaque pixel), negative inside (to the nearest clear one).
static func hand_gap(mask: Dictionary, at: Vector2) -> float:
	var c := Vector2i(roundi(at.x), roundi(at.y))
	if mask.has(c):
		var best := 99.0
		for r in range(1, 9):
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					if not mask.has(c + Vector2i(dx, dy)):
						best = minf(best, Vector2(dx, dy).length())
		return -best
	var near := 99.0
	for k in mask:
		near = minf(near, (Vector2(k) - at).length())
	return near


static func run(t) -> void:
	_hands(t)
	_log_sweep(t)
	_reach(t)
	_rope(t)
	_facing(t)
	_fix_round(t)
	_hands_more(t)
	_opening(t)


static func _hands(t) -> void:
	for name in ENGINES:
		for side in ["se", "sw"]:
			var mask := body_mask(name, side)
			var left: bool = side == "sw"
			var n := WarParts.crew_count(name, side, &"push")
			t.check(n >= 3, "%s %s has push points (%d)" % [name, side, n])
			var worst := 0.0
			for k in n:
				var foot := WarParts.crew_px(name, side, &"push", k)
				var gap := hand_gap(mask, foot + WarRig.hand_px(&"push", left))
				worst = maxf(worst, absf(gap))
				t.check(gap <= WarRig.HAND_TOUCH and gap >= -WarRig.HAND_TOUCH, "%s %s pusher %d: hands %.1f px from the body (at most %.0f)" % [name, side, k, gap, WarRig.HAND_TOUCH])
			t.check(worst > 0.0 or n == 0, "%s %s pushers touch the body" % [name, side])
		# The ram has four pushers: two behind and one on each rear flank.
	for side in ["se", "sw"]:
		var sgn := -1.0 if side == "sw" else 1.0
		var ys := []
		for k in 4:
			ys.append(WarParts.crew_px("ram", side, &"push", k).y)
		var behind := 0
		for k in 4:
			var p := WarParts.crew_px("ram", side, &"push", k)
			behind += 1 if p.x * sgn < -10.0 else 0
		t.check(behind == 4 and ys.max() - ys.min() >= 15.0, "ram %s: four pushers behind its front, spread down its rear edge (%d behind)" % [side, behind])


## The haul and load points' hands too: a hauler's hands are where the rope's hand end is drawn (within 2 px, over the real director's step), and the loader's hands are at the
## cup of the arm at its load angle (within 2 px of the cup's pixels).
static func _hands_more(t) -> void:
	for side in ["se", "sw"]:
		var e := WarParts.engine("catapult", side)
		var left: bool = side == "sw"
		var arm: Dictionary = e.parts.arm
		var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + String(e.png)))
		var cup := []
		var rot := deg_to_rad(WarRig.ARM_COCKED * (1.0 if left else -1.0))  # the arm winched down tips back toward the wheels (counter-clockwise facing se)
		var piv := Vector2(arm.pivot[0], arm.pivot[1])
		for y in 7:
			for x in int(arm.rect[2]):
				if img.get_pixel(int(arm.rect[0]) + x, int(arm.rect[1]) + y).a > 0.0:
					var local := Vector2(float(x) + 0.5, float(y) + 0.5) - piv
					cup.append(local.rotated(rot) + Vector2(arm.attach[0], arm.attach[1]) - Vector2(e.foot[0], e.foot[1]))
		var hand := WarParts.crew_px("catapult", side, &"load", 0) + WarRig.hand_px(&"load", left)
		var best := 99.0
		for c: Vector2 in cup:
			best = minf(best, c.distance_to(hand))
		t.check(cup.size() > 5 and best <= WarRig.HAND_TOUCH, "catapult %s: the loader's hands are %.1f px from the cup at the load angle (at most %.0f)" % [side, best, WarRig.HAND_TOUCH])
	var s := CDT._world(1)
	var sc := _gate_scene(s)
	var d: CrusadeDirector = sc[0]
	var ram: WarRam = sc[1]
	var sq: WarSquad = sc[2]
	var n: int = sc[3]
	d._engine_crew(ram, sq, &"ram", 0.1)
	var origin := Iso.ground_to_screen(ram.ground_pos)
	var matched := 0
	for end in ram.rope.ends():
		for k in range(n - 2, n):
			var p: Person = sq.members()[k]
			var mine := Iso.ground_to_screen(p.ground_pos) - origin + WarRig.hand_px(&"haul", ram.drawn_left())
			if mine.distance_to(end) <= 2.0:
				matched += 1
				break
	t.check(matched == 2 and ram.rope.ends().size() == 2, "each rope hand end is within 2 px of a hauler's hands (%d of %d)" % [matched, ram.rope.ends().size()])
	var side := "sw" if ram.drawn_left() else "se"
	for k in 2:
		var foot := WarParts.crew_px("ram", side, &"haul", k)
		var hand := foot + WarRig.hand_px(&"haul", ram.drawn_left())
		var e := WarParts.engine("ram", side)
		var anchor := WarParts.part_point(e, {}, "log")
		t.check(hand.distance_to(anchor) > 10.0 and hand.x * (-1.0 if ram.drawn_left() else 1.0) < anchor.x * (-1.0 if ram.drawn_left() else 1.0), "haul point %d: the hands are behind the log's rear end, a rope's length off" % k)
	CDT._done(s)


static func _log_sweep(t) -> void:
	for side in ["se", "sw"]:
		var e := WarParts.engine("ram", side)
		var log_p: Dictionary = e.parts.log
		var rear := Vector2(float(log_p.attach[0]) - float(e.foot[0]), float(log_p.attach[1]) - float(e.foot[1]))
		var dir := -1.0 if side == "sw" else 1.0
		# The log's sweep on screen: from its rear end forward its own length (+4), a log's thickness and a swing's lift either side of it.
		var x0 := minf(rear.x - 3.0, rear.x + dir * (float(log_p.rect[2]) + 4.0))
		var x1 := maxf(rear.x + 3.0, rear.x + dir * (float(log_p.rect[2]) + 4.0))
		var sweep := Rect2(x0, rear.y - 10.0, x1 - x0, 20.0)
		for kind in [&"push", &"haul"]:
			for k in WarParts.crew_count("ram", side, kind):
				var foot := WarParts.crew_px("ram", side, kind, k)
				var body := Rect2(foot.x - 3.0, foot.y - 20.0, 6.0, 20.0)
				t.check(not body.intersects(sweep), "ram %s %s point %d is clear of the log's sweep" % [side, kind, k])
				t.check(foot.x * dir < rear.x * dir, "ram %s %s point %d is behind the log's rear end" % [side, kind, k])


static func _reach(t) -> void:
	for name in ENGINES:
		for side in ["se", "sw"]:
			for kind in [&"push", &"haul", &"load"]:
				var n := WarParts.crew_count(name, side, kind)
				var wanted: bool = kind == &"push" or (name == "ram" and kind == &"haul") or (name == "catapult" and kind != &"push")
				t.check((n > 0) == (wanted or (name == "catapult" and kind == &"push")), "%s %s has its %s points (%d)" % [name, side, kind, n])
				for k in n:
					var g := Iso.screen_to_ground(WarParts.crew_px(name, side, kind, k))
					t.check(g.length() <= 1.45, "%s %s %s point %d is within 1.45 of the engine (%.2f)" % [name, side, kind, k, g.length()])
	var rope_ok := true
	for name in ["ram", "catapult"]:
		for side in ["se", "sw"]:
			rope_ok = rope_ok and WarParts.rope_px(name, side) != Vector2.INF
	t.check(rope_ok, "the ram and the catapult have a rope's tied end for each facing")


static func _rope(t) -> void:
	var r := WarRope.new()
	t.check(r.ends().is_empty() and r.signature() == 0, "a rope with no hands has no ends")
	r.set_hands(PackedVector2Array([Vector2(-20, -10), Vector2(-20, -4)]), 2.0)
	t.check(r.ends().size() == 2, "a rope held by two hands has two ends")
	r.step(WarRope.SHOW + 0.01)
	t.check(r.ends().is_empty(), "a rope nobody holds any more is gone")
	r.set_hands(PackedVector2Array([Vector2(-20, -10)]), 0.0)
	r.clear()
	t.check(r.ends().is_empty(), "a cleared rope has no ends")
	# In a real crusade: whenever the ram's or the catapult's rope has an end, a hauler of its crew shows the haul move.
	var haul := PeopleArt.ANIMS.find(&"haul")
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var seen := 0
	var violations := 0
	# The ram's road takes 200 s, and since the Battle Line our side wins this battle, with no god acting, before the ram is at the gate: it is set down a unit short of its road's end with its crew
	# about it, and all that follows (the last of the roll, the halt, each wind-up and blow) is the battle's own.
	CDT._run(s, 30.0)
	d.ram._s = d.ram._road_len - 1.0
	d.ram.ground_pos = d.ram._point(d.ram._s)
	d.ram._sync_position()
	var crew := d._crew_squad.members()
	for k in crew.size():
		crew[k].ground_pos = d.ram.ground_pos + d.ram.crew_stand(k, crew.size())
	t.check(crew.size() == 4 and d.ram.rope.ends().is_empty() and d.ram.blow_in() == INF, "(the ram a unit short of the gate, its crew of %d about it: no blow, no rope)" % crew.size())
	for i in 600:
		if d.phase != CrusadeDirector.Phase.BATTLE:
			break
		CDT._run(s, 0.5)
		for pair in [[d.ram, d._crew_squad], [d.catapult, d._cat_crew]]:
			var eng = pair[0]
			var sq: WarSquad = pair[1]
			if eng == null or not is_instance_valid(eng) or sq == null or eng.rope.ends().is_empty():
				continue
			seen += 1
			var hauling := false
			for p in sq.members():
				hauling = hauling or (p.crew_anim == haul and p.crew_show_left > 0.0)
			violations += 0 if hauling else 1
		if d.catapult != null and i > 120 and seen > 0:
			break
	t.check(seen > 0, "the real crusade's ram or catapult held a rope out (%d draws)" % seen)
	t.check(violations == 0, "a rope end exists only while a hauler hauls (%d rope draws, %d without a hauler)" % [seen, violations])
	CDT._done(s)


static func _facing(t) -> void:
	var p := Person.new()
	p.setup_person(true, Vector2.ZERO, null)
	p.set_process(false)
	p._facing = -1
	p._back = true
	var push := PeopleArt.ANIMS.find(&"push")
	p.show_crew(push, 1.0, -1.0, 1)
	t.check((p._sprite_pose_code() & 3) == PeopleArt.Facing.SE, "a crew figure shown facing right pushes facing se whichever way he last stepped")
	p.show_crew(push, 1.0, -1.0, -1)
	t.check((p._sprite_pose_code() & 3) == PeopleArt.Facing.SW, "and facing left pushes facing sw")
	p.free()



## Puts the real crusade's ram at its gate in the wind-up and its crew on their points (the haulers on the rope's), and returns [director, ram, squad, n].
static func _gate_scene(s) -> Array:
	var d := s.d as CrusadeDirector
	CDT._run(s, 30.0)
	var ram := d.ram
	var sq := d._crew_squad
	ram._s = ram._road_len
	ram.ground_pos = ram._point(ram._s)
	ram._strike_in = 0.6
	ram._sync_position()
	var n := sq.members().size()
	for k in n:
		var p: Person = sq.members()[k]
		p.mind = Person.Mind.POST
		p.ground_pos = ram.ground_pos + ram.crew_stand(k, n)
	return [d, ram, sq, n]


static func _fix_round(t) -> void:
	var haul := PeopleArt.ANIMS.find(&"haul")
	var s := CDT._world(1)
	var sc := _gate_scene(s)
	var d: CrusadeDirector = sc[0]
	var ram: WarRam = sc[1]
	var sq: WarSquad = sc[2]
	var n: int = sc[3]
	t.check(n >= 4 and ram.blow_in() < INF, "the gate scene: a crew of %d at a ram winding up" % n)
	d._engine_crew(ram, sq, &"ram", 0.1)
	t.check(ram.rope.ends().size() == 2, "two healthy ropemen hold the rope (%d hands)" % ram.rope.ends().size())
	# One by one a hauler is put out of the squad's hands: no glide, no clip, no rope hand.
	var hauler: Person = sq.members()[n - 1]
	var states := {
		"down": func(p: Person) -> void: p.knock_down(3.0, true),
		"frozen": func(p: Person) -> void: p.freeze(5.0),
		"whispered": func(p: Person) -> void: p.mind = Person.Mind.WHISPERED,
		"compelled": func(p: Person) -> void: p.mind = Person.Mind.COMPELLED,
		"confused": func(p: Person) -> void: p.mind = Person.Mind.CONFUSED,
		"panicking": func(p: Person) -> void: p.mind = Person.Mind.PANIC,
		"fleeing": func(p: Person) -> void: p.mind = Person.Mind.FLEE}
	for name in states:
		var q: Person = hauler
		q.mind = Person.Mind.POST
		q._frozen = 0.0  # the last state's hold wears off
		q._down_pending = false
		q._down_left = 0.0
		q._getup_left = 0.0
		q.state = DummyEnemy.State.WANDER
		q.show_crew(-1, 0.0)
		q.ground_pos = ram.ground_pos + ram.crew_stand(n - 1, n) + Vector2(0.5, 0.2)
		d._crew_last.erase(q.get_instance_id())  # (set down by the test, not walked: no steering to account for)
		(states[name] as Callable).call(q)
		var before := q.ground_pos
		d._engine_crew(ram, sq, &"ram", 0.1)
		t.check(q.ground_pos == before, "%s: a hauler does not glide toward his point" % name)
		t.check(not (q.crew_show_left > 0.0 and q.crew_anim == haul), "%s: and shows no haul clip" % name)
		t.check(ram.rope.ends().size() == 1, "%s: and holds no rope (%d hands)" % [name, ram.rope.ends().size()])
		# He recovers: the glide takes him on again.
		q.mind = Person.Mind.POST
		if name == "down" or name == "frozen":
			continue
		var d0 := q.ground_pos.distance_to(ram.ground_pos + ram.crew_stand(n - 1, n))
		d._engine_crew(ram, sq, &"ram", 0.1)
		t.check(q.ground_pos.distance_to(ram.ground_pos + ram.crew_stand(n - 1, n)) < d0, "%s: recovered, he is glided back to his point" % name)
	# A crew member who dies leaves nothing gliding.
	var victim: Person = sq.members()[0]
	victim.mind = Person.Mind.POST
	victim.ground_pos = ram.ground_pos + ram.crew_stand(0, n) + Vector2(0.5, 0.2)
	victim.die(&"test")
	var at := victim.ground_pos
	d._engine_crew(ram, sq, &"ram", 0.1)
	t.check(victim.ground_pos == at, "a crew member who has died is not glided")
	# A wrecked engine moves nobody: the director steps no crew for it.
	var other: Person = sq.members()[1]
	other.mind = Person.Mind.POST
	other.ground_pos = ram.ground_pos + ram.crew_stand(1, n) + Vector2(0.5, 0.2)
	ram.state = DummyEnemy.State.DEAD
	var at2 := other.ground_pos
	d._engines_step(0.1)
	t.check(ram.wrecked() and other.ground_pos == at2, "a wrecked engine's crew is left where they are")
	CDT._done(s)
	# A point on an unwalkable cell moves nobody into it.
	var s2 := CDT._world(1)
	var sc2 := _gate_scene(s2)
	var d2: CrusadeDirector = sc2[0]
	var grid: WalkGrid = d2.crowd._grid
	var q2: Person = (sc2[2] as WarSquad).members()[0]
	var blocked := Vector2.INF
	var free := Vector2.INF
	for r in range(5, 120):
		for a in 24:
			var g: Vector2 = q2.ground_pos + Vector2.from_angle(float(a) * TAU / 24.0) * (float(r) * 0.1)
			if blocked == Vector2.INF and not grid.walkable(g):
				var back: Vector2 = g + (q2.ground_pos - g).normalized() * 0.5
				if grid.walkable(back):
					blocked = g
					free = back
	if blocked != Vector2.INF:
		q2.ground_pos = free
		var before := q2.ground_pos
		d2._crew_glide(q2, blocked, 1.0)
		t.check(grid.walkable(q2.ground_pos) and q2.ground_pos.distance_to(blocked) > 0.01, "a stand point on an unwalkable cell moves nobody into it")
		t.check(q2.ground_pos == before or q2.ground_pos.distance_to(blocked) <= before.distance_to(blocked), "and the figure is not worse off")
	else:
		t.check(false, "the scene has an unwalkable cell near a crew figure to test with")
	CDT._done(s2)
	# The tower never hauls, docked or not.
	var s3 := CDT._world(1)
	var d3 := s3.d as CrusadeDirector
	CDT._run(s3, 30.0)
	var tw := WarTower.new()
	t.check(not tw.hauls_rope() and tw.blow_in() == INF, "the tower has no rope and no blow coming")
	var any := false
	for k in 4:
		any = any or tw.crew_hauls(k, 4)
	t.check(not any, "no tower crew member is ever a hauler")
	tw.free()
	CDT._done(s3)
	# The rope's tied end stays on the log's rear end over a whole swing.
	var s4 := CDT._world(1)
	var sc4 := _gate_scene(s4)
	var r4: WarRam = sc4[1]
	var worst := 0.0
	var moved := 0.0
	var rest := r4.rope_anchor()
	for i in 41:
		r4._strike_in = float(i) * (WarRig.WIND_UP + WarRig.STRIKE) / 40.0
		var e := WarParts.engine(r4._parts_name(), "sw" if r4._faces_left() else "se")
		var pose := r4._parts_pose(e)
		var lg: Dictionary = e.parts.log
		var set: Array = pose.parts.log
		var rear := Vector2(float(lg.attach[0]) - float(e.foot[0]), float(lg.attach[1]) - float(e.foot[1])) + (pose.shift as Vector2) + (set[1] as Vector2)
		var a := r4.rope_anchor()
		worst = maxf(worst, a.distance_to(rear))
		moved = maxf(moved, a.distance_to(rest))
	t.check(worst <= 1.0, "the rope's tied end is within 1 px of the log's rear end over a swing (worst %.2f)" % worst)
	t.check(moved >= 1.5, "and it follows the log's wind-up shift (moved %.1f px)" % moved)
	CDT._done(s4)


## A crew is on its points when its engine first rolls, set down (Person.warps) and not slid there: for the ram at the battle's opening and for the tower and the catapult when they come.
static func _opening(t) -> void:
	var m := CrusadeMuster.make("aldermere", 198, 0, 5)
	var s := CDT._world(1, [], m, Town.Look.DAY)
	var d := s.d as CrusadeDirector
	var seen := {}
	var skated := 0
	var last := {}
	for i in 2400:
		CDT._run(s, 0.1)
		for pair in [["ram", d.ram, d._crew_squad], ["tower", d.tower, d._tower_crew], ["catapult", d.catapult, d._cat_crew]]:
			var eng = pair[1]
			var sq: WarSquad = pair[2]
			if eng == null or not is_instance_valid(eng) or sq == null or seen.has(pair[0]):
				continue
			var n := sq.members().size()
			var all_on := n > 0
			var warped := true
			for k in n:
				var p: Person = sq.members()[k]
				all_on = all_on and p.ground_pos.distance_to(eng.ground_pos + eng.crew_stand(k, n)) < 0.35
				warped = warped and p.warps >= 1
			t.check(all_on, "%s: its crew stand on their points the first step its engine is in play" % pair[0])
			t.check(warped, "%s: they were set down there (each counts a warp)" % pair[0])
			seen[pair[0]] = true
		# Nobody is taken faster than a man walks by steering and glide together (the audit's own rule at the speeds that matter here).
		for sq in [d._crew_squad, d._tower_crew, d._cat_crew]:
			if sq == null:
				continue
			for p in sq.members():
				var id: int = p.get_instance_id()
				if last.has(id) and (last[id] as Array)[1] == p.warps and ((last[id] as Array)[0] as Vector2).distance_to(p.ground_pos) / 0.1 > 1.6:
					skated += 1
				last[id] = [p.ground_pos, p.warps]
		if seen.size() == 3 and i > 50:
			break
	t.check(seen.size() == 3, "the ram, the tower and the catapult all came into play (%d)" % seen.size())
	t.check(skated == 0, "no crew figure is taken faster than 1.6 u/s without a warp (%d steps)" % skated)
	CDT._done(s)

extends RefCounted
## The siege engines' new pictures (battle visuals, round 1): the table and the sheets agree, the pose follows the engine, the body cuts the engine into slices in the draw order, its helpers stand for the
## crew, arrows stick, and a wreck stays on the field after the engine is gone. `--engines=old` keeps WarParts' drawing.

const RT := preload("res://tests/test_war_ram.gd")
const CT := preload("res://tests/test_war_catapult.gd")
const TT := preload("res://tests/test_war_tower.gd")
const SQ := preload("res://tests/test_war_squad.gd")
const RigSquad := preload("res://tests/test_war_ranks_powers.gd")
const NAMES := ["ram", "catapult", "tower"]
const SIDES := ["se", "sw"]


static func run(t) -> void:
	WarEngineArt.set_on(true)
	_table(t)
	_poses(t)
	_slices(t)
	_crew(t)
	_rules(t)
	_drawn(t)
	_catapult(t)
	_tower(t)
	_beside(t)
	_shafts(t)
	_fire(t)
	_light_only(t)
	_struck(t)
	_wreck(t)
	_sinks(t)
	_works(t)
	_old(t)
	WarEngineArt.set_on(true)


static func _table(t) -> void:
	for name: String in NAMES:
		for side: String in SIDES:
			var e := WarEngineArt.engine(name, side)
			t.check(not e.is_empty(), "engine art: %s %s has a table and a sheet" % [name, side])
			var f: Dictionary = e.frames
			var parts: int = {"ram": 8, "catapult": 20, "tower": 6}[name]
			t.check((f.base as Array).size() == 1 and (f.wheels as Array).size() == WarEngineArt.wheel_steps() and (f.part as Array).size() == parts and (f.wreck as Array).size() == 6 and (f.shadow as Array).size() == 2,
				"engine art: %s %s has every frame" % [name, side])
			var size: Vector2 = (e.tex as Texture2D).get_size()
			var inside := true
			for key: String in f:
				for r: Array in f[key]:
					inside = inside and Rect2(Vector2.ZERO, size).encloses(Rect2(r[0], r[1], r[2], r[3]))
			t.check(inside, "engine art: every frame of %s %s lies in its sheet" % [name, side])
			t.check((e.arrows as Array).size() >= WarEngineBody.ARROWS, "engine art: %s %s has a place for each arrow" % [name, side])


static func _poses(t) -> void:
	for name: String in NAMES:
		var half: float = WarEngineArt.table().wheel_half_turn_px[name]
		t.check(WarEngineArt.wheel(name, 0.0) == 0 and WarEngineArt.wheel(name, half) == 0, "engine art: %s's wheels look the same after half a turn" % name)
		var seen := {}
		for k in 64:
			seen[WarEngineArt.wheel(name, half * float(k) / 64.0)] = true
		t.check(seen.size() == WarEngineArt.wheel_steps(), "engine art: %s's wheels show all their steps in half a turn (%d)" % [name, seen.size()])
	t.check(WarEngineArt.swing(0.0) == 0 and WarEngineArt.swing(-28.0) == 7 and WarEngineArt.swing(5.0) == 0, "engine art: the log hangs, swings back and strikes")
	t.check(WarEngineArt.arm(0.0, false) == 0 and WarEngineArt.arm(60.0, false) == 15 and WarEngineArt.arm(60.0, true) == 16 and WarEngineArt.arm(0.0, true) == 19, "engine art: the arm, empty and loaded")
	for side: String in SIDES:
		var up := WarEngineArt.cup(side, 0.0)
		var down := WarEngineArt.cup(side, 60.0)
		t.check(up.y < down.y and (down.x < up.x) == (side == "se"), "engine art: the cup comes down behind the catapult (%s)" % side)


static func _slices(t) -> void:
	var s: Dictionary = RT._ram_world()
	var ram: WarRam = s.ram
	ram._take_body()
	var b := ram.body
	t.check(b != null and ram.y_sort_enabled and b.y_sort_enabled, "engine body: the ram has one, in the draw order")
	var x := -INF
	var whole := true
	for q: WarEngineBody.Slice in b._slices:
		whole = whole and (x == -INF or q.x0 == x) and q.x1 > q.x0
		x = q.x1
	var f: Dictionary = WarEngineArt.engine("ram", b.side).frames
	for r: Array in [f.base[0], f.wreck[0], f.wreck[5]]:
		whole = whole and float(r[4]) >= b._slices[0].x0 and float(r[4]) + float(r[2]) <= x
	t.check(whole, "engine body: its slices lie side by side over the whole picture")
	t.check(b._slices.any(func(q: Node2D) -> bool: return q.position.y > 4.0) and b._slices.any(func(q: Node2D) -> bool: return q.position.y < b._slices.map(func(z: Node2D) -> float: return z.position.y).max() - 12.0),
		"engine body: a slice sorts where the engine stands on the ground there")
	RT._done(s)


static func _crew(t) -> void:
	var s: Dictionary = RT._ram_world()
	var ram: WarRam = s.ram
	ram._take_body()
	RT._go(s, 2.0)
	ram.body.follow(0.1)
	var places := WarEngineArt.crew_count("ram", ram.body.side, &"help")
	t.check(ram.crew_beside() == 4 and ram.body.helpers.size() == places, "engine crew: the whole crew brings all its helpers (%d of %d)" % [ram.body.helpers.size(), places])
	var fell: Person = ram.crew[0]
	var last := ram.body.helpers.duplicate()
	fell.die(&"fire")
	RT._go(s, 0.2)
	ram.body.follow(0.1)
	var gone := last.filter(func(h: WarEngineHand) -> bool: return h.fate != &"")
	t.check(not gone.is_empty() and gone.all(func(h: WarEngineHand) -> bool: return h.fate == &"falls" and h.is_in_group(WarEngineBody.LEFT)), "engine crew: he falls dead, for a man died")
	t.check(ram.body.helpers.size() == roundi(float(places) * 0.75), "engine crew: a helper falls with a man of the crew (%d)" % ram.body.helpers.size())
	for k in 4:
		var px := WarEngineArt.crew_px("ram", "se", &"push", k)
		t.check(px != Vector2.INF and not ram.body.covers(ram.ground_pos + Iso.screen_to_ground(px)), "engine crew: pusher %d stands beside the ram, not in it" % k)
	RT._done(s)


## Where the rules have the crew is the old table's, with the new pictures and without; only where they are drawn is new, and near enough to draw them there.
static func _rules(t) -> void:
	var s: Dictionary = RT._ram_world()
	var ram: WarRam = s.ram
	var c: Dictionary = CT._world()
	var cat: WarCatapult = c.cat
	var far := 0.0
	for eng: Variant in [ram, cat]:
		var was := range(4).map(func(k: int) -> Vector2: return eng.crew_stand(k, 4))
		var seen_was := range(4).map(func(k: int) -> Vector2: return eng.crew_seen(k, 4))
		eng._take_body()
		var now := range(4).map(func(k: int) -> Vector2: return eng.crew_stand(k, 4))
		var seen := range(4).map(func(k: int) -> Vector2: return eng.crew_seen(k, 4))
		t.check(was == now and seen_was == was, "engine rules: the crew stand where they always stood")
		t.check(seen != now, "engine rules: and are drawn at the larger engine")
	for name: String in NAMES:
		for side: String in SIDES:
			for kind: StringName in [&"push", &"haul", &"load"]:
				for k in mini(WarEngineArt.crew_count(name, side, kind), WarParts.crew_count(name, side, kind)):
					far = maxf(far, WarEngineArt.crew_px(name, side, kind, k).distance_to(WarParts.crew_px(name, side, kind, k)))
	t.check(far > 0.0 and far <= CrusadeDirector.CREW_ASIDE - 15.0, "engine rules: no place is so far that he would not be drawn there (%.0f px)" % far)
	RT._done(s)
	CT._done(c)


## The director draws a crewman at his place, and gives him back: at once when he falls or freezes, step by step when he walks off.
static func _drawn(t) -> void:
	var s: Dictionary = SQ._world()
	var d := CrusadeDirector.new()
	var men: Array[Person] = []
	for i in 3:
		men.append(s.crowd.add_soldier(Vector2(-20.0 + float(i), -20.0)))
	var stood := men.map(func(p: Person) -> Vector2: return p.ground_pos)
	for k in 60:
		d._crew_turn += 1
		for p in men:
			d._crew_drawn(p, p.ground_pos + Vector2(1.0, 0.0), 0.05)
		d._crew_released(0.05)
	t.check(men.all(func(p: Person) -> bool: return p.elbow.distance_to(Vector2(32.0, 16.0)) < 0.01 and p.aim_ground() == p.ground_pos), "engine crew: he is drawn at his place, and aimed at where he stands")
	t.check(men.map(func(p: Person) -> Vector2: return p.ground_pos) == stood, "engine crew: and nothing moves him")
	men[0].die(&"fire")
	men[1].freeze(5.0)
	d._crew_turn += 1
	d._crew_released(0.05)
	t.check(men[0].elbow == Vector2.ZERO and men[1].elbow == Vector2.ZERO, "engine crew: one who dies or freezes lies and stands where the rules have him")
	t.check(men[2].elbow != Vector2.ZERO and men[2].elbow.length() < 35.0, "engine crew: one who leaves goes back step by step")
	for k in 60:
		d._crew_turn += 1
		d._crew_released(0.05)
	t.check(men[2].elbow == Vector2.ZERO and d._crew_shown.is_empty(), "engine crew: and is back")
	var r: Dictionary = RT._ram_world()
	d.ram = r.ram
	d.ram._take_body()
	d.ram.body.follow()
	var g := d.ram.ground_pos
	t.check(d.arrow_in_engine(g + Vector2(12.0, 0.0), g) and d.arrow_in_engine(g + Vector2(0.0, 12.0), g + Vector2(0.0, -2.0)) and d.ram.body.arrows.size() == 2, "engine arrows: one that comes down on the ram, or through it, sticks in it")
	t.check(not d.arrow_in_engine(g + Vector2(12.0, 5.0), g + Vector2(0.0, 5.0)) and d.ram.body.arrows.size() == 2, "engine arrows: one that passes it does not")
	d.ram = null
	RT._done(r)
	d.teardown()
	if d is Object and not d is RefCounted:
		d.free()
	SQ._done(s)


## The catapult's body: its stones when it stands, the stone in the air between the loader's hands and the cup.
static func _catapult(t) -> void:
	var s: Dictionary = CT._world()
	var cat: WarCatapult = s.cat
	cat._take_body()
	cat.body.follow(0.1)
	t.check(not cat.body._ready_stones.visible and cat.body._flying.at == Vector2.INF, "catapult body: it rolls without its heap of stones")
	var air := PackedVector2Array()
	CT._go(s, 60.0, func() -> void:
		cat.body.follow(CT.DT)
		if cat.body._flying.at != Vector2.INF:
			air.append(cat.body._flying.at))
	t.check(cat.is_emplaced() and cat.body._ready_stones.visible, "catapult body: the heap lies there when it stands")
	t.check(air.size() > 3 and air[-1].distance_to(WarEngineArt.cup(cat.body.side, cat.arm_angle())) < 60.0, "catapult body: the stone is seen on its way to the cup (%d looks)" % air.size())
	CT._done(s)


## The tower's load is drawn out of the one doorway, and where it stands when the crossing ends in any way; its wreck and its men are known as left behind.
static func _tower(t) -> void:
	for how: String in ["halt", "wreck", "die", "whole"]:
		var s: Dictionary = SQ._world()
		var tw := TT._tower(s, WarField.fixed([0, 0, 0, 0, 0]))
		tw._take_body()
		tw._dock_clock = 0.0
		tw._landed = true
		var men: Array[Person] = []
		for i in 4:
			var p: Person = s.crowd.add_soldier(Vector2(-20.0, -20.0))
			p.ground_pos = Vector2(WarTower.RAMP_X, WarTower.wall_slot(i, tw._dock_point()).y)
			men.append(p)
		tw._load = men
		tw._cross = 0.0
		tw._cross_ramp(0.3)
		t.check(men.any(func(p: Person) -> bool: return p.elbow != Vector2.ZERO), "tower crossing: they come out of one doorway")
		match how:
			"halt":
				tw.halt()
			"wreck":
				tw._wreck()
				t.check(tw.body.is_in_group(WarEngineBody.LEFT) and tw.body.burnt >= 0.0, "tower body: its wreck is known as left behind")
			"die":
				for p in men:
					p.die(&"fire")
				tw._cross_ramp(0.1)
			"whole":
				tw._cross_ramp(WarTower.CROSS_SECONDS)
		t.check(men.all(func(p: Person) -> bool: return p.elbow == Vector2.ZERO), "tower crossing (%s): nobody keeps his offset" % how)
		var body := tw.body
		TT._free_tower(s)
		if is_instance_valid(body):
			body.free()
		SQ._done(s)


## A squad is drawn in one batch with one place in the draw order. Whoever of it passes an engine on its other side is drawn apart, so that nobody walks over a roof.
static func _beside(t) -> void:
	var s: Dictionary = RT._ram_world()
	var ram: WarRam = s.ram
	ram._take_body()
	ram.body.follow()
	var layer := WarRankLayer.new()
	s.world.add_child(layer)
	var foot := ram.position
	var line := ram.body.ground_y(0.0)
	t.check(ram.body in WarEngineBody.standing.values() and ram.body.cover.has_point(foot + Vector2(0.0, line)), "engine order: the engine is known to the squads")
	# (feet, relative to the ram's: behind it, before it, and far from it)
	var feet := PackedVector2Array([Vector2(0.0, line - 6.0), Vector2(0.0, line + 6.0), Vector2(400.0, 0.0)])
	for front: float in [40.0, -90.0]:
		var at := foot + Vector2(0.0, front)
		layer.position = at
		layer._rel = PackedVector2Array()
		for f in feet:
			layer._rel.append(foot + f - at)
		layer._order = PackedInt32Array([0, 1, 2])
		var near: Array[WarEngineBody] = [ram.body]
		layer._sort_out(near)
		var odd := 0 if front > 0.0 else 1
		var a := layer._asides[odd]
		t.check(layer.at_home(layer._order) == PackedInt32Array([1 - odd, 2]), "engine order: only the man on the other side leaves his batch (front %.0f)" % front)
		var key := layer.position.y + a.position.y
		t.check(a.men.order == PackedInt32Array([odd]) and (key < ram.body._slices.map(func(q: Node2D) -> float: return ram.position.y + q.position.y).min() if odd == 0 else key > ram.body._slices.map(func(q: Node2D) -> float: return ram.position.y + q.position.y).max()),
			"engine order: he is drawn on his side of the whole engine")
		t.check(a.position + a.men.position == Vector2.ZERO, "engine order: and on the spot where he stands")
	var none: Array[WarEngineBody] = []
	layer._sort_out(none)
	t.check(layer.at_home(layer._order) == layer._order and layer._asides.all(func(a: Node2D) -> bool: return a.men.order.is_empty()), "engine order: past the engine all are one batch again")
	layer.free()
	RT._done(s)
	t.check(WarEngineBody.standing.is_empty(), "engine order: an engine that is gone is forgotten")


## Wherever it is shot from, an arrow that stands in an engine shows a shaft: one shot along the viewer's line would be a dot, and an upright one is lost among the planks.
static func _shafts(t) -> void:
	for k in 8:
		var s: Dictionary = RT._ram_world()
		s.ram._take_body()
		var body: WarEngineBody = s.ram.body
		for i in WarEngineBody.ARROWS:
			body.stick(s.ram.ground_pos + Vector2.from_angle(TAU * float(k) / 8.0) * 8.0)
		t.check(body.arrows.size() > 7 and body.arrows.all(func(a: Array) -> bool: return absf(a[1].x) >= 5.0 and a[1].length() <= 14.0), "engine arrows: every one shows its shaft (shot from %d eighths)" % k)
		RT._done(s)


## A wreck's flames light the night round it, and take their light with them, however they end.
static func _fire(t) -> void:
	var was: Variant = TownLook.active
	for look: Town.Look in [Town.Look.DAY, Town.Look.NIGHT]:
		for how: String in ["cold", "sunk", "freed"]:
			var s: Dictionary = RT._ram_world()
			TownLook.active = look  # (after the world: making one sets it)
			var ram: WarRam = s.ram
			var lights := LightField.new()
			lights.ambient = 0.4
			ram.lights = lights
			ram._take_body()
			ram.body.lights = lights
			ram.body.wreck()
			var body := ram.body
			body._look = 0.0
			body._process(1.0)
			var night := look == Town.Look.NIGHT
			t.check((lights.sample(ram.ground_pos).r > 0.3) == night and (body._glow != null) == night, "engine fire: it lights the field by night only")
			t.check(not lights.reaches(Rect2(ram.ground_pos - Vector2.ONE, Vector2.ONE * 2.0)), "engine fire: its light is for show only")
			t.check(absf(body._fire.modulate.r * body.modulate.r - 1.0) < 0.01, "engine fire: the flames themselves are never darkened")
			match how:
				"cold":
					body.burnt = WarEngineBody.COLD
					body._acc = 1.0
					body._look = 0.0
					body._process(0.1)
					body._look = 0.0
					body._process(0.1)
				"sunk":
					body.sink(Vector2.INF)
				"freed":
					body.free()
			t.check(lights.sample(ram.ground_pos).r < 0.01, "engine fire: its light goes with it (%s)" % how)
			if is_instance_valid(body):
				body.free()
			RT._done(s)
	TownLook.active = was


## The light of a wreck's fire is for show: it colours the ranks near it and leaves their world points as they were last made. (A light that reached them had the points made anew at once, so those who
## stepped out of a marching column did so some frames further on: one battle of 114 went another way, crusade_night_passage_play_3.)
static func _light_only(t) -> void:
	for shown: bool in [true, false]:
		var s: Dictionary = RigSquad.world()
		var lights := LightField.new()
		lights.ambient = 0.4
		(s.field as EnemyField).lights = lights
		var sq := RigSquad.block(s)
		var layer := sq.rank_layer
		RigSquad.run_for(s, 0.5)
		lights.add_static(sq.rank_world(8), 6.0, Color(1.0, 0.5, 0.2), 0.8, 0.25, shown)
		for k in WarRankLayer.EVERY:
			layer.tick(1.0 / 60.0)
		t.check(layer.light_of(8) != Color.WHITE and layer._lit_shown == shown, "a light%s: it colours the ranks" % (" for show" if shown else ""))
		var was := sq.ranks.pos.duplicate()
		sq.ranks.set_frame(sq.lead() + Vector2(1.0, 0.0), sq.facing)  # (the block has gone on, and nobody has asked for its places yet)
		layer._light_ranks(not shown, shown)
		t.check((sq.ranks._stale and sq.ranks.pos == was) == shown, "a light%s: the places are %s" % [" for show" if shown else "", "left alone" if shown else "made anew"])
		RigSquad.done(s)
		lights.free()


static func _struck(t) -> void:
	var s: Dictionary = RT._ram_world()
	var ram: WarRam = s.ram
	ram._take_body()
	ram.body.follow()
	t.check(ram.body.over.a < 0.01 and ram.body._slices[0].material == null, "engine body: no colour lies over it at first")
	ram.take_blow(&"fire")
	ram.body.follow()
	t.check(ram.body.over == Color.WHITE and ram.body._slices[0].material != null, "engine body: a blow lights it white")
	ram._flash = 0.0
	ram.body.follow()
	t.check(ram.body._slices[0].material == null, "engine body: and the white goes")
	for k in WarEngineBody.ARROWS + 5:
		ram.body.stick(ram.ground_pos + Vector2(6.0, 0.0))
	t.check(ram.body.arrows.size() == WarEngineBody.ARROWS, "engine body: no more arrows stick than it has places for")
	t.check(ram.body.covers(ram.ground_pos + ram.heading() * 0.2) and not ram.body.covers(ram.ground_pos + Vector2(0.0, 4.0), 0.25), "engine body: it knows what ground it stands on")
	RT._done(s)


static func _wreck(t) -> void:
	var s: Dictionary = RT._ram_world()
	var ram: WarRam = s.ram
	ram._take_body()
	RT._go(s, 1.0)
	ram.body.follow(0.1)
	var body := ram.body
	var hands := body.helpers.duplicate()
	while not ram.wrecked():
		ram._flash = 0.0
		ram.take_blow(&"fire")
		RT._go(s, 1.0)
	t.check(is_instance_valid(body) and body.get_parent() == s.world and body.burnt >= 0.0, "engine wreck: the body leaves the engine and stays on the field")
	t.check(body.helpers.is_empty() and hands.all(func(h: WarEngineHand) -> bool: return h.fate == &"runs"), "engine wreck: its helpers run")
	t.check(WarEngineBody.wreck_frame(0.0) == 0 and WarEngineBody.wreck_frame(WarEngineBody.STANDS - 0.1) == 0 and WarEngineBody.wreck_frame(WarEngineBody.STANDS + WarEngineBody.FALL) == 5,
		"engine wreck: it stands burning, then falls in")
	body.burnt = WarEngineBody.STANDS + WarEngineBody.FALL
	body._process(0.1)
	t.check(int(body.pose.wreck) == 5 and body._fire != null, "engine wreck: it lies there and burns")
	body.burnt = WarEngineBody.COLD
	body._process(0.1)
	t.check(is_instance_valid(body) and body._fire == null, "engine wreck: the fire goes out and the wreck stays")
	body.over_hole = func(_at: Vector2) -> bool: return true
	body._look = 0.0
	body._process(0.1)
	t.check(body.gone >= 0.0, "engine wreck: it goes when the ground goes from under it")
	body._process(WarEngineBody.GOES_DOWN + 0.1)
	t.check(body.is_queued_for_deletion(), "engine wreck: and is gone")
	for h: Variant in hands:
		if is_instance_valid(h):
			h.free()
	RT._done(s)


static func _sinks(t) -> void:
	var s: Dictionary = RT._ram_world()
	var ram: WarRam = s.ram
	ram._take_body()
	var body := ram.body
	ram.sink(ram.ground_pos + Vector2(1.0, 0.0))
	t.check(body.gone >= 0.0 and body.burnt < 0.0 and body.get_parent() == s.world, "engine sinks: a whole engine goes down whole")
	body.wreck()
	t.check(body.burnt < 0.0, "engine sinks: and leaves no wreck")
	body.free()
	RT._done(s)


## The field works' rows: what each length shows as they are built, struck and broken.
static func _works(t) -> void:
	var field := WarField.new()
	var w := WarWorks.new().setup(field, {"works": {"stakes": 1, "barricade": 1}}, 0.0)
	var row := w._stakes_row
	var bar := w._bar_row
	t.check(row.kinds.size() == w.stakes_in_row() and row.kinds.all(func(k: StringName) -> bool: return k == &"") and bar.kinds.all(func(k: StringName) -> bool: return k == &""), "works: nothing is there before it is built")
	w.lay("stakes", 0, 0.5)
	w.lay("barricade", 0, 0.5)
	t.check(row.kinds.count(&"stakes") == w.stakes_drawn() and row.kinds.count(&"") > 0, "works: half the stakes stand")
	t.check(bar.kinds.count(&"bar") > 0 and bar.kinds.count(&"bar_half") > 0 and bar.kinds.count(&"") > 0, "works: the barricade grows from one end")
	w.lay("stakes", 0, 1.0)
	w.lay("barricade", 0, 1.0)
	t.check(row.kinds.count(&"stakes") == row.kinds.size() and bar.kinds.count(&"bar") == bar.kinds.size(), "works: both whole")
	for kind: String in WarEngineArt.works().frames:
		for f: Array in WarEngineArt.works().frames[kind]:
			t.check(f.size() == 6 and float(f[2]) > 0.0 and Rect2(Vector2.ZERO, WarEngineArt.works().tex.get_size()).encloses(Rect2(f[0], f[1], f[2], f[3])), "works: %s lies in its sheet" % kind)
	w._row_broken[2] = true
	w._refresh()
	t.check(row.kinds[2] == &"stakes_broken" and row.kinds.count(&"stakes_broken") == 1, "works: a length that has struck a horse is broken")
	w.strike_barricade()
	t.check(bar.kinds.count(&"bar_hurt") > 0 and bar.kinds.count(&"bar") > 0, "works: the first blow breaks its middle")
	w.strike_barricade()
	t.check(bar.kinds.count(&"bar_hurt") == bar.kinds.size(), "works: the second all of it")
	w.strike_barricade()
	t.check(bar.kinds.count(&"bar_down") == bar.kinds.size() and bar._pieces.all(func(p: Node2D) -> bool: return p.z_index < 0 and not p.z_as_relative), "works: the last leaves a heap under everyone")
	w.fall(func(at: Vector2) -> bool: return at.distance_to(w._row_at(0.0)) < 1.0)
	t.check(row.kinds[0] == &"" and row.kinds[-1] == &"stakes", "works: what stood where the ground fell in is gone")
	w.free()
	var b := WarWorks.new().setup(field, {"works": {"barricade": 1}})
	b.fall(func(_at: Vector2) -> bool: return true)
	t.check(b._bar_row.kinds.all(func(k: StringName) -> bool: return k == &""), "works: no heap over a hole")
	b.free()


static func _old(t) -> void:
	WarEngineArt.set_on(false)
	var s: Dictionary = RT._ram_world()
	var ram: WarRam = s.ram
	ram._take_body()
	t.check(ram.body == null and WarEngineArt.engine("ram", "se").is_empty() and WarEngineArt.stone().is_empty(), "engines=old: nothing of the new pictures")
	RT._done(s)

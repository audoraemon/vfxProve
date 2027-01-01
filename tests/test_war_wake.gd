extends RefCounted
## The waking and the sleeping of the Great Host (Crusade War 4, Task A3): a rank becomes a Person in place, on the very cell it was drawn with, whatever it was doing; quiet for three seconds he falls back in, never
## while anything has hold of him; the pool behind it all makes nobody during the battle, keeps its parked out of every list and gives them back whole; the god's words move a block's ranks as one body, asleep.

const Dir := preload("res://tests/test_crusade_director.gd")
const Rig := preload("res://tests/test_war_ranks_powers.gd")
const Line := preload("res://tests/test_war_line.gd")
const DT := 0.05
const POWER := WarSquad.Wake.POWER
const CONTACT := WarSquad.Wake.CONTACT


static func run(t) -> void:
	for how: String in ["in line", "mid-step", "fleeing", "walking back", "kneeling"]:
		_same_cell(t, how)
	_same_cell_in_a_column(t)
	for look: int in [Town.Look.CURRENT, Town.Look.DAY, Town.Look.NIGHT]:
		for kneeling in [false, true]:
			await _looks_alike(t, look, kneeling)
	await _look_turns(t)
	_sleeps(t)
	_never_sleeps(t)
	_walks_back(t)
	_keeps_what_he_is(t)
	_contact(t)
	_contact_by_row(t)
	_blade_first(t)
	_promoted(t)
	_all_out_then_a_death(t)
	_dry_pool(t)
	_long_way(t)
	for how: String in ["in the camp's tents", "off the map's edge", "on the march past a tent"]:
		_no_ground(t, how)
	_no_ground_thrown(t)
	_no_way_back(t)
	_no_ring(t)
	_breaks_while_out(t)
	_wiped_while_out(t)
	_ends_while_out(t)
	_late_ranks(t)
	_rests(t)
	_rests_freed(t)
	_stands_afresh(t)
	_parked(t)
	_round_trip(t)
	_voice(t)
	_second_word(t)
	_hundred(t)
	_budget(t)


## The pose a Person shows now as an atlas rect (what `_draw_sprite` would cut), without drawing.
static func _cell(p: Person) -> Rect2:
	var code := p._sprite_pose_code()
	return Person.sprite_src(p._design(), code >> 2 & 31, code & 3, code >> 7)


static func _host(s: Dictionary) -> WarHost:
	return (s.d as Rig.RigDirector).war_host


## A Person who tells what shadow he drew.
class Shaded extends Person:
	var shadow := []

	func _draw_shadow(r: Rect2, c: Color) -> void:
		shadow = Person.foot_shadow(PeopleArt.under(PeopleArt.info(_design()), _sprite_pose_code() & 127, r), c)
		super(r, c)


## A rank and a Person at the same place: the same shadow under the same feet (standing or kneeling), and the same light on both, the look's own and a fire's, asleep and at the moment he wakes.
static func _looks_alike(t, look: int, kneeling: bool) -> void:
	var what := "%s, %s" % [Town.Look.find_key(look), "kneeling" if kneeling else "standing"]
	var s := Rig.world()
	var lights := LightField.new()
	lights.tint = TownLook.light_tint(look)
	lights.ambient = TownLook.ambient(look)
	(s.field as EnemyField).lights = lights
	var was_look: Variant = TownLook.active
	var was_cast := Structure.cast_shadows
	TownLook.active = look
	Structure.cast_shadows = look == Town.Look.CURRENT
	var sq := Rig.block(s)
	Rig.run_for(s, 0.5)
	if kneeling:
		(s.field as EnemyField).compel_ranks(&"kneel", 5.0, sq.lead() + Vector2(4.0, 0.0), 0.0)
		Rig.run_for(s, 0.5)
	var layer := sq.rank_layer
	var near := 8
	var far := 8
	for i in sq.ranks.size():
		far = i if sq.rank_world(i).distance_to(sq.rank_world(near)) > sq.rank_world(far).distance_to(sq.rank_world(near)) else far
	lights.pulse(sq.rank_world(near) + Vector2(0.3, 0.0), 2.0, Color(1.0, 0.5, 0.2), 0.4, 60.0)
	t.root.add_child(s.node)
	for k in 6:
		layer.tick(1.0 / 60.0)
		await t.process_frame
	var bad := PackedStringArray()
	for i: int in [near, far]:
		var p := Shaded.new()
		p.soldier = true
		p.design_wanted = WarUnits.design(WarUnits.H1)
		p.lights = lights
		t.root.add_child(p)
		p.set_process(false)
		p.mind = Person.Mind.COMPELLED if kneeling else Person.Mind.HOLD
		p.compel_pose = &"kneel" if kneeling else &""
		p.ground_pos = sq.rank_world(i)
		p._sync_position()
		p._light_in = 0.0
		p._refresh(0.0)
		p.queue_redraw()
		await t.process_frame
		var drawn: Variant = layer.get("drawn_shadow")
		var at := layer.position + layer._rel[i]
		if not drawn is Array or p.shadow.size() != 2:
			bad.append("rank %d has no shadow (his is %s)" % [i, p.shadow])
		elif not Rect2(at + (drawn[0] as Rect2).position, (drawn[0] as Rect2).size).is_equal_approx(Rect2(p.position + p._draw_origin + (p.shadow[0] as Rect2).position, (p.shadow[0] as Rect2).size)) or drawn[1] != p.shadow[1]:
			bad.append("rank %d's shadow is %s, a Person's %s" % [i, drawn, p.shadow])
		var lit: Color = layer.modulate * (layer.call("light_of", i) as Color if layer.has_method("light_of") else Color.WHITE)
		if not lit.is_equal_approx(p.modulate):
			bad.append("rank %d is drawn in %s, a Person in %s" % [i, lit, p.modulate])
		p.free()
	t.check(bad.is_empty(), "%s: a rank and a Person at one place look alike (%s)" % [what, "; ".join(bad)])
	if not kneeling:
		var awake := _host(s).wake(sq, near, POWER)
		var lit: Color = layer.modulate * (layer.call("light_of", near) as Color if layer.has_method("light_of") else Color.WHITE)
		t.check(awake.modulate.is_equal_approx(lit), "%s: he wakes in the light he stood in (%s, the rank's %s)" % [what, awake.modulate, lit])
	t.root.remove_child(s.node)
	Rig.done(s)
	TownLook.active = was_look
	Structure.cast_shadows = was_cast
	lights.free()


## The look of the hour changes in mid-night (dawn breaks, a power dims the scene): the shadows under the ranks and a fire's light on them follow at the next frame, not at the block's next record.
static func _look_turns(t) -> void:
	var s := Rig.world()
	var lights := LightField.new()
	(s.field as EnemyField).lights = lights
	var was_look: Variant = TownLook.active
	var was_cast := Structure.cast_shadows
	var sq := Rig.block(s)
	Rig.run_for(s, 0.5)
	var layer := sq.rank_layer
	lights.pulse(sq.rank_world(8) + Vector2(0.3, 0.0), 2.0, Color(1.0, 0.5, 0.2), 0.4, 60.0)
	t.root.add_child(s.node)
	for look: int in [Town.Look.DAY, Town.Look.NIGHT, Town.Look.CURRENT]:
		for k in 8:
			layer.tick(1.0 / 60.0)
			await t.process_frame
		while (layer._tick + 1 + sq.index) % WarRankLayer.EVERY == 0 or int((layer._clock + 0.001) * PeopleArt.FPS_AT[layer._anim]) != layer._base_frame:
			layer.tick(1.0 / 60.0)
		await t.process_frame
		TownLook.active = look
		Structure.cast_shadows = look == Town.Look.CURRENT
		lights.tint = TownLook.light_tint(look)
		lights.ambient = TownLook.ambient(look)
		layer.tick(0.001)  # (no turn of the block's own to record, and no new cell of the clip)
		await t.process_frame
		var due := Person.foot_shadow(PeopleArt.under(layer._info, layer._anim * 4 + layer._face_idx, Rect2(-4, -1, 9, 2)), DummyEnemy.COL_SHADOW)
		t.check(layer.drawn_shadow == due, "%s: the shadows under the ranks are the new look's at the next frame (%s, due %s)" % [Town.Look.find_key(look), layer.drawn_shadow, due])
		var l := lights.sample(sq.rank_world(8))
		var amb := lights.ambient
		var want := DummyEnemy.lit(l, amb, lights.tint)
		var lit := layer.modulate * layer.light_of(8)
		t.check(lit.is_equal_approx(want), "%s: and so is the light on them (%s, due %s)" % [Town.Look.find_key(look), lit, want])
	t.root.remove_child(s.node)
	Rig.done(s)
	TownLook.active = was_look
	Structure.cast_shadows = was_cast
	lights.free()


## A squad standing with its ranks, stepped to rest.
static func _standing(ranks := 40) -> Array:
	var s := Rig.world()
	var sq := Rig.block(s, 20, ranks)
	Rig.run_for(s, 1.0)
	return [s, sq]


# --- The same man, the same place, the same cell -----------------------------

static func _same_cell(t, how: String) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var ranks := sq.ranks
	var i := 8
	var men := 60
	match how:
		"mid-step":
			ranks.kill(1)
			ranks.settle_file(1)
			men -= 1
			Rig.run_for(s, 0.3)
			t.check(ranks.state[i] == WarRanks.State.STEPPING, "%s: the rank is on its way up" % how)
		"fleeing", "walking back", "kneeling":
			(s.field as EnemyField).compel_ranks(&"kneel" if how == "kneeling" else &"flee", 3.0, sq.lead() + Vector2(4.0, 0.0), 0.0)
			Rig.run_for(s, 3.4 if how == "walking back" else 1.35)
			t.check(ranks.detached() and ranks.free_moving() == (how != "kneeling"), "%s: the ranks are away on the god's word" % how)
	var at := sq.rank_world(i)
	var src := sq.rank_layer.src_of(i)
	var hp: float = ranks.hp[i]
	var p := _host(s).wake(sq, i, POWER)
	t.check(p != null and p.ground_pos.distance_to(at) < 0.01, "%s: he stands where the rank stood" % how)
	t.check(_cell(p) == src, "%s: he shows the cell the rank showed (%s, %s)" % [how, _cell(p), src])
	t.check(is_equal_approx(p.health, hp) and p.side == sq.side and sq.out_place(p) == i and ranks.state[i] == WarRanks.State.OUT and sq.alive_count() == men, "%s: he is that man, his place kept, and the squad counts the men it did (%d)" % [how, sq.alive_count()])
	var home := sq.lead() + Vector2(-sq.facing.y, sq.facing.x) * ranks.local[i].x - sq.facing * ranks.local[i].y
	t.check(sq.slot_of(p).distance_to(home) < 0.001, "%s: the place kept for him is the one he was on his way to (%.3f off)" % [how, sq.slot_of(p).distance_to(home)])
	t.check((p.mind == Person.Mind.COMPELLED) == (how == "fleeing" or how == "kneeling"), "%s: the word that held the rank holds him, and no other" % how)
	Rig.done(s)


static func _same_cell_in_a_column(t) -> void:
	var s := Dir._world(1, [], CrusadeMuster.make("aldermere", 198, 0, 7))
	var d: CrusadeDirector = s.d
	var sq: WarSquad = null
	var secs := 0.0
	while sq == null and secs < 80.0:
		Dir._run(s, 2.0)
		secs += 2.0
		for b in d.battalions:
			if b.members().is_empty() or b.arrangement() != WarBattalion.COLUMN:
				continue
			for m in b.members():
				if sq == null and m.ranks != null and m.ranks.count_alive() >= 4 and m.rank_layer != null and m.rank_layer.in_trail() and b.straight_back() < b._back_of(m):
					sq = m
	t.check(sq != null, "a column on a bend with ranks is found (%.0f s)" % secs)
	if sq != null:
		sq.rank_layer.tick(0.016)
		var i := -1
		for k in sq.ranks.size():
			if sq.ranks.is_living(k):
				i = k
		var at := sq.rank_world(i)
		var src := sq.rank_layer.src_of(i)
		var p := d.wake_rank(sq, i, POWER)
		t.check(p.ground_pos.distance_to(at) < 0.01 and _cell(p) == src, "in a column on a bend: he stands where the rank was drawn (%.4f off), on its cell (%s, %s)" % [p.ground_pos.distance_to(at), _cell(p), src])
		t.check(sq.slot_of(p).distance_to(at) < 0.01, "and his place in the column is still that one")
	Dir._done(s)


# --- Back into the ranks -----------------------------------------------------

## Three quiet seconds and he is a rank again, standing where he stood, with the health he has; the Person is back in the pool.
static func _sleeps(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var host := _host(s)
	var pool := host.pooled()
	var p := host.wake(sq, 17, POWER)
	var id := p.get_instance_id()
	p.health *= 0.5
	var hp := p.health
	t.check(host.pooled() == pool - 1 and sq.out_count() == 1 and sq.front_count() == 20, "one man is out of the pool and out of the ranks, the front is as it was")
	var up := 0.0
	var last := Vector2.INF
	while up < 8.0 and not p.parked:
		last = p.ground_pos
		Rig.step(s)
		up += DT
	t.check(p.parked and up >= WarHost.SLEEP_AFTER - 0.3 and up <= WarHost.SLEEP_AFTER + 1.0, "he falls back in after three quiet seconds (%.2f)" % up)
	t.check(sq.ranks.is_living(17) and is_equal_approx(sq.ranks.hp[17], hp) and sq.ranks.count_alive() == 40 and sq.ranks.count_out() == 0 and sq.out_count() == 0 and sq.alive_count() == 60, "the rank is his again, hurt as he is")
	t.check(sq.rank_world(17).distance_to(last) < 0.06, "he takes up the rank from where he stood (%.3f off)" % sq.rank_world(17).distance_to(last))
	Rig.run_for(s, 1.0)
	t.check(sq.ranks.state[17] == WarRanks.State.IN_RANK and sq.ranks.cur[17] == sq.ranks.local[17], "and steps into his place")
	t.check(host.pooled() == pool and not (s.crowd as Crowd).soldiers.has(p) and not (s.field as EnemyField).alive().has(p) and not sq.members().has(p) and (s.d as Rig.RigDirector).forgotten == 1, "the Person is back in the pool, and in nobody's list")
	t.check(p.get_instance_id() == id and host.made_new == 0, "nobody was made for it")
	Rig.done(s)


## Whatever has hold of a man keeps him awake; when it lets go he sleeps.
static func _never_sleeps(t) -> void:
	for what: String in ["whispered", "frozen", "stunned", "burning", "sick", "compelled", "marked", "carrying a law", "slowed", "scared", "down", "fighting", "a foe near"]:
		var a := _standing()
		var s: Dictionary = a[0]
		var sq: WarSquad = a[1]
		var host := _host(s)
		var p := host.wake(sq, 17, CONTACT)
		var foe: Person = null
		match what:
			"whispered":
				p.whisper(p.ground_pos + Vector2(1.0, 0.0), 6.0)
			"compelled":
				p.compel(p.ground_pos, 6.0, Person.WILL_ABSOLUTE, Color.WHITE)
			"stunned":
				p.stun(6.0)
			"fighting", "a foe near":
				foe = (s.crowd as Crowd).add_soldier(p.ground_pos + Vector2(-(WarHost.CONTACT_WAKE_R + WarSquad.REST_MORE_W - 0.2) if what == "a foe near" else -1.0, 0.0))  # (A6: a man behind the fighting rank is kept awake by a foe at his blade, the front's rest rule)
				foe.side = WarSquad.SIDE_OURS
				foe.compel(foe.ground_pos, 30.0, Person.WILL_ABSOLUTE, Color.WHITE)
				foe.health = 1.0e6
		var slept := false
		for k in roundi(5.0 / DT):
			match what:  # (held on him all along)
				"frozen":
					p.freeze(0.5)
				"burning":
					p.scorched_left = 0.5
				"sick":
					if k == 0:
						p.sick_left = 4.5  # (longer than a quiet man waits)
				"marked":
					p.statuses[&"frail"] = 1.0
				"carrying a law":
					p.carried_laws[LawZone.DISORDER] = 1.0
				"slowed":
					p.hold_pace(12345, 0.5)
				"scared":
					p.panic(p.ground_pos + Vector2(0.5, 0.0), 1.0, &"beast")
				"down":
					p.knock_down()
			Rig.step(s)
			slept = slept or p.parked
		t.check(not slept and (what == "sick" or sq.out_place(p) == 17), "%s: he stays awake as long as it lasts" % what)
		if foe != null:
			(s.crowd as Crowd).park(foe)
			foe.queue_free()
		p.statuses.clear()
		p.carried_laws.clear()
		p.free_pace(12345)
		if what == "sick":  # (the plague ends him: a sick man does not come back)
			t.check(p.state == DummyEnemy.State.DEAD, "sick: he dies of it as any man does")
			Rig.done(s)
			continue
		var up := 0.0
		while up < 40.0 and sq.out_count() > 0:
			Rig.step(s)
			up += DT
		t.check(p.parked and sq.out_count() == 0 and sq.front_count() == 20 and sq.ranks.count_alive() + 20 == sq.alive_count() and sq.alive_count() >= 58, "%s: it is over, and he and all who woke with him are back (%.1f s, %d men)" % [what, up, sq.alive_count()])
		Rig.done(s)


## A man thrown out of his place walks back to it and only then sleeps.
static func _walks_back(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	(s.field as EnemyField).knock_from(sq.rank_world(17) + Vector2(0.1, 0.0), 0.0, 0.6, 20.0)  # (a lesser blow the block's lock makes good at once: WarSquad._lock)
	var p: Person = null
	for q in sq.members():
		if sq.out_place(q) == 17:
			p = q
	t.check(p != null and sq.out_count() == 1, "the blow wakes the man it strikes, and him alone (%d)" % sq.out_count())
	var far := 0.0
	var near_at_last := INF
	var up := 0.0
	while up < 120.0 and not p.parked:
		far = maxf(far, p.ground_pos.distance_to(sq.slot_of(p)))
		near_at_last = p.ground_pos.distance_to(sq.slot_of(p))
		Rig.step(s)
		up += DT
	t.check(far > WarSquad.LOCK_REACH and p.parked and near_at_last <= WarSquad.LOCK_REACH, "thrown %.2f out of his place he walks back to it (%.2f) and falls in (%.1f s)" % [far, near_at_last, up])
	Rig.done(s)


## The next man out of the pool is nobody's memory of the last, and is dressed as the squad's own are.
static func _keeps_what_he_is(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var host := _host(s)
	var first := host.wake(sq, 3, POWER)
	var odd := PackedStringArray()
	var life := ["ground_pos", "position", "stand_px", "rng", "stagger", "ticked", "warps", "post", "anchor", "_target", "_draw_origin", "health", "leash", "pace_holds", "speed_cap", "_skin", "_hair", "_look", "war_look", "_war_look_seen", "_anim", "_think_due", "_light_in"]
	first.set_meta(&"left", 1)
	first.struck_at = 3.0
	first.statuses[&"frail"] = 1.0
	first.statuses.clear()
	first.badge_left = 0.0
	while not first.parked and Person.frame_no < 400:
		Rig.step(s)
	host._pool.erase(first)
	host._pool.push_front(first)
	var again := host.wake(sq, 5, POWER)
	var spawned: Person = sq.make_figure(sq.rank_world(20))
	spawned.face_toward(sq.facing)
	(s.d as Rig.RigDirector).dress_woken(sq, spawned)
	t.check(again == first and not again.has_meta(&"left"), "the same Person stands up as another man")
	for prop in spawned.get_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and not life.has(String(prop.name)):
			var x: Variant = again.get(prop.name)
			var y: Variant = spawned.get(prop.name)
			if (x is int or x is float or x is bool or x is String or x is StringName or x is Vector2 or x is Color) and x != y:
				odd.append("%s %s/%s" % [prop.name, x, y])
	t.check(odd.is_empty(), "he differs from a spawned figure only in his looks of birth and his clocks (%s)" % ", ".join(odd))
	Rig.done(s)


## A foe's fighter at a rank's blade wakes him, six of a squad at a look at most.
static func _contact(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var foe: Person = (s.crowd as Crowd).add_soldier(sq.rank_world(37) + Vector2(-0.9, 0.0))
	foe.side = WarSquad.SIDE_OURS
	foe.compel(foe.ground_pos, 30.0, Person.WILL_ABSOLUTE, Color.WHITE)
	var near := sq.ranks_in_radius(foe.ground_pos, WarHost.CONTACT_WAKE_R).size()
	Rig.run_for(s, WarSquad.LOOK + DT)
	t.check(near >= 2 and sq.out_count() == mini(near, WarHost.CONTACT_WAKES_PER_LOOK), "the ranks he has come to are awake (%d of %d)" % [sq.out_count(), near])
	Rig.done(s)


## The front two rows fight (the Battle Line, Task 4): a rank in a fighting row wakes for a foe within WAKE_FIGHT_R, the ranks behind it within CONTACT_WAKE_R, a squad that holds no line by CONTACT_WAKE_R.
static func _contact_by_row(t) -> void:
	# [who, the rank's row, how far the foe stands from his place (ahead of row 1, behind row 2), holds a line, wakes]
	for c: Array in [["row 1", 1, 2.2, true, true], ["row 1, too far", 1, 2.6, true, false], ["row 2", 2, 2.2, true, false], ["row 2 at his blade", 2, 1.4, true, true], ["no line", 1, 2.2, false, false]]:
		var s := Rig.world()
		var sq := Line.company(s, WarSquad.SIDE_OURS, 5, 10, 5, Rig.AT, Vector2(-1.0, 0.0))
		sq.hold_line = c[3]
		Rig.run_for(s, 1.0)
		var i := 0
		for k in sq.ranks.size():
			if sq.ranks.row_of(k) == int(c[1]):
				i = k
				break
		var at: Vector2 = sq.rank_world(i) + Vector2(-1.0 if int(c[1]) == 1 else 1.0, 0.0) * float(c[2])
		var foe: Person = (s.crowd as Crowd).add_soldier(at)
		foe.side = WarSquad.SIDE_HALCYON
		foe.compel(at, 30.0, Person.WILL_ABSOLUTE, Color.WHITE)
		Rig.run_for(s, WarSquad.LOOK + DT)
		var rows := {}
		for p in sq.members():
			if sq.out_place(p) >= 0:
				rows[sq.fight_row(p)] = int(rows.get(sq.fight_row(p), 0)) + 1
		t.check(rows.has(int(c[1])) == bool(c[4]) and (bool(c[4]) or rows.is_empty()), "%s: a foe %.1f off %s him (woken by row: %s)" % [c[0], c[2], "wakes" if c[4] else "does not wake", rows])
		Rig.done(s)


## A look's six go to the ranks at a blade first, whatever foe they are at: seven ranks of the second row stand within a fighting row's reach of the first foe, and one behind them at a later foe's blade.
static func _blade_first(t) -> void:
	var s := Rig.world()
	var sq := Line.company(s, WarSquad.SIDE_OURS, 9, 18, 9, Rig.AT, Vector2(-1.0, 0.0))
	Rig.run_for(s, 1.0)
	var second: Array[int] = []
	var third: Array[int] = []
	for k in sq.ranks.size():
		if sq.ranks.row_of(k) == 1:
			second.append(k)
		elif sq.ranks.row_of(k) == 2:
			third.append(k)
	var mid := Vector2.ZERO
	for k in second:
		mid += sq.rank_world(k) / float(second.size())
	var blade: int = third[0]
	var spots := [mid + Vector2(-1.7, 0.0), sq.rank_world(blade) + Vector2(1.0, 0.0)]
	var far := 0
	for k in second:
		var d: float = sq.rank_world(k).distance_to(spots[0])
		far += 1 if d > WarHost.CONTACT_WAKE_R and d <= WarHost.WAKE_FIGHT_R else 0
	for at: Vector2 in spots:
		var foe: Person = (s.crowd as Crowd).add_soldier(at)
		foe.side = WarSquad.SIDE_HALCYON
		foe.compel(at, 30.0, Person.WILL_ABSOLUTE, Color.WHITE)
		foe.ground_pos = at
		foe._sync_position()
	var secs := 0.0
	while sq.out_count() == 0 and secs < 2.0 * WarSquad.LOOK:
		Rig.run_for(s, DT)
		secs += DT
	t.check(far >= WarHost.CONTACT_WAKES_PER_LOOK and sq.ranks.state[blade] == WarRanks.State.OUT, "with %d ranks in a fighting row's reach of one foe, the rank at another's blade is up at the first look (%d woke)" % [far, sq.out_count()])
	Rig.done(s)


## A place in the front comes free while men of the file are awake behind it: the nearest of them steps up himself, and nobody is woken.
static func _promoted(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var host := _host(s)
	var hole := 14
	var p := host.wake(sq, sq.ranks.step_up_for(sq._tmpl[hole].x), POWER)
	var pool := host.pooled()
	for q in sq.members():
		if int(sq._slot_of.get(q, -1)) == hole:
			(s.field as EnemyField).kill(q, &"mob")
			break
	Rig.run_for(s, 0.6)
	t.check(host.pooled() == pool and sq.out_count() == 0 and int(sq._slot_of.get(p, -1)) == hole and sq.front_count() == 20 and sq.ranks.count_alive() == 39 and sq.ranks.count_out() == 0, "the man awake behind the hole fills it")
	Rig.run_for(s, 6.0)
	t.check(not p.parked and sq.alive_count() == 59, "he is of the front now, and stays awake")
	Rig.done(s)


## With every rank awake a hole in the front is filled all the same, and a hole nobody can fill now waits.
static func _all_out_then_a_death(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	for i in sq.ranks.size():
		_host(s).wake(sq, i, POWER)
	for q in sq.members():
		if sq.out_place(q) >= 0:
			q.compel(q.ground_pos, 1.5, Person.WILL_ABSOLUTE, Color.WHITE)
	(s.field as EnemyField).kill(sq.members()[3], &"mob")
	Rig.run_for(s, 1.0)
	t.check(sq.front_count() == 19 and sq.ranks.count_out() == 40, "nobody the god holds steps up")
	Rig.run_for(s, 1.5)
	t.check(sq.front_count() == 20 and sq.ranks.count_out() == 39, "let go, one of them does (%d, %d)" % [sq.front_count(), sq.ranks.count_out()])
	Rig.done(s)


# --- The pool ----------------------------------------------------------------

static func _dry_pool(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var host := _host(s)
	t.check(host.pooled() == WarHost.WAKE_POOL, "the pool is made ahead (%d)" % host.pooled())
	while host.pooled() > 2:
		(host._pool.pop_back() as Person).free()
	var woken: Array[Person] = []
	for i in 5:
		woken.append(host.wake(sq, i, POWER))
	t.check(host.made_new == 3 and host.pooled() == 0 and woken.all(func(p: Person) -> bool: return p != null and p.is_alive() and p.side == sq.side), "a pool run dry makes the rest anew and counts them (%d)" % host.made_new)
	Rig.run_for(s, 5.0)
	t.check(host.pooled() == 5 and sq.ranks.count_alive() == 40, "they join the pool as they fall in (%d)" % host.pooled())
	Rig.done(s)


## A whole file has fallen but its last man: his place is rows off, so he wakes, walks there like a fighter and falls back in; with nobody left in the pool he steps, and a single row is always a step.
static func _long_way(t) -> void:
	for what: String in ["rows", "dry", "one row"]:
		var a := _standing()
		var s: Dictionary = a[0]
		var sq: WarSquad = a[1]
		var ranks := sq.ranks
		var host := _host(s)
		if what == "dry":
			while host.pooled() > 0:
				(host._pool.pop_back() as Person).free()
		var file: Array[int] = []
		for i in ranks.size():
			if ranks.file_of(i) == 3:
				file.append(i)
		file.sort_custom(func(x: int, y: int) -> bool: return ranks.slot[x] < ranks.slot[y])
		var last: int = file.pop_back()
		var from := ranks.world_of(last)
		for i in (file if what != "one row" else file.slice(-1)):
			ranks.kill(i)
		ranks.settle_file(3)
		var way := from.distance_to(sq.lead() + Vector2(-sq.facing.y, sq.facing.x) * ranks.local[last].x - sq.facing * ranks.local[last].y)
		Rig.run_for(s, WarSquad.LOOK)
		var out := sq.ranks.count_out()
		match what:
			"rows":
				var p: Person = sq.out_rows().values()[0].p if out > 0 else null
				t.check(out == 1 and way > 1.2 and p != null and p.ground_pos.distance_to(from) < 0.25, "a man with rows to go wakes where he stood (%d out, %.1f units to go)" % [out, way])
				Rig.run_for(s, 15.0)
				t.check(ranks.count_out() == 0 and ranks.count_alive() == 40 - file.size() and ranks.world_of(last).distance_to(from) > way - 0.3, "he walks there and falls back in (%d out, %d stand)" % [ranks.count_out(), ranks.count_alive()])
			"dry":
				t.check(out == 0 and host.made_new == 0 and ranks.state[last] == WarRanks.State.STEPPING, "with the pool dry he steps, and nobody is made for it")
			"one row":
				t.check(out == 0 and ranks.state[last] == WarRanks.State.STEPPING, "one row is a step, and wakes nobody (%d out)" % out)
		Rig.done(s)


## Where man `i` of the squad's ranks is, a rank or a man awake (INF: he has fallen).
static func _man_at(sq: WarSquad, i: int) -> Vector2:
	if sq.ranks.is_living(i):
		return sq.rank_world(i)
	for id: int in sq.out_rows():
		var row: Dictionary = sq.out_rows()[id]
		if int(row.i) == i and is_instance_valid(row.p):
			return (row.p as Person).ground_pos
	return Vector2.INF


## The nearest two of `spots` to each other.
static func _nearest_pair(spots: Array[Vector2]) -> float:
	var near := INF
	for a in spots.size():
		for b in range(a + 1, spots.size()):
			near = minf(near, spots[a].distance_to(spots[b]))
	return near


## A block that is not locked on its slots (the camp's archers), standing with its rear ranks where no figure can stand or no ground is.
static func _on_no_ground(at: Vector2) -> Array:
	var s := Rig.world()
	var sq := Rig.block(s, 20, 40, WarSquad.SIDE_HALCYON, at)
	sq.hold_line = false
	Rig.run_for(s, 1.0)
	return [s, sq]


## Ranks stand in the camp's tents and off the map's edge, where no figure can. Woken there each stands on his own place, on nobody else, walks with the column, and falls back in; nobody jumps.
static func _no_ground(t, how: String) -> void:
	var edge := how.begins_with("off")
	var march := how.begins_with("on")
	var a := _on_no_ground(Vector2(-36.0, 18.0) if edge else Vector2(-35.0, -10.0))
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var grid: WalkGrid = s.grid
	if march:
		sq.order(WarSquad.Order.MARCH, Vector2(-16.0, -10.0))
		for k in 400:  # (the ranks walk from the line to the column's places, passing one another: they are woken once they stand in them)
			Rig.step(s)
			if sq.shape() == WarFormation.Shape.COLUMN and sq.ranks.stepping() == 0:
				break
	var n := sq.ranks.size()
	var closed := 0
	var last: Array[Vector2] = []
	for i in n:
		last.append(_man_at(sq, i))
		if not grid.walkable(last[i]):
			closed += 1
	t.check(closed >= 4, "%s: %d places have no ground a figure can stand on" % [how, closed])
	var before := _nearest_pair(last)
	(s.field as EnemyField).wake_radius(sq.ranks.centroid(), 9.0)
	t.check(sq.ranks.count_out() == n, "%s: all are awake (%d)" % [how, sq.ranks.count_out()])
	var near := INF
	var jump := 0.0
	var up := 0.0
	var back := -1.0
	while up < 15.0:
		Rig.step(s)
		up += DT
		var now: Array[Vector2] = []
		for i in n:
			now.append(_man_at(sq, i))
			jump = maxf(jump, now[i].distance_to(last[i]))
		near = minf(near, _nearest_pair(now))
		last = now
		if back < 0.0 and sq.ranks.count_out() == 0:
			back = up
	t.check(near > minf(0.35, before - 0.05), "%s: nobody stands on another man (nearest two %.2f, asleep %.2f)" % [how, near, before])
	t.check(jump < 0.3, "%s: nobody jumps (%.2f in a step at most)" % [how, jump])
	t.check(sq.ranks.count_out() == 0 and back > 0.0, "%s: all are back in the ranks (%d out, after %.1f s)" % [how, sq.ranks.count_out(), back])
	Rig.done(s)


## A man thrown out of a place in a tent walks back to it as the ranks go there, straight.
static func _no_ground_thrown(t) -> void:
	for how: String in ["tent", "edge"]:
		var a := _on_no_ground(Vector2(-36.0, 18.0) if how == "edge" else Vector2(-35.0, -10.0))
		var s: Dictionary = a[0]
		var sq: WarSquad = a[1]
		var i := -1
		for k in sq.ranks.size():
			if not (s.grid as WalkGrid).walkable(sq.rank_world(k)) and (i < 0 or sq.rank_world(k).x < sq.rank_world(i).x):
				i = k
		var at := sq.rank_world(i)
		var p := _host(s).wake(sq, i, POWER)
		p.knock(Vector2(0.0, 8.0))
		var last := p.ground_pos
		var far := 0.0
		var jump := 0.0
		var up := 0.0
		while up < 20.0 and not p.parked:
			Rig.step(s)
			up += DT
			if not p.parked:
				jump = maxf(jump, p.ground_pos.distance_to(last))
				last = p.ground_pos
				far = maxf(far, last.distance_to(at))
		t.check(far > WarSquad.LOCK_REACH and p.parked and last.distance_to(at) < WarSquad.LOCK_REACH and jump < 0.5, "%s: thrown %.2f off his place (%.2f in a step at most) he walks back to %.2f of it and falls in (%.1f s)" % [how, far, jump, last.distance_to(at), up])
		Rig.done(s)


## A man no way leads back for (the ground closed between him and his place) does not stand out there for ever: when he has stood a while with nothing on him he goes the rest of the way as a rank.
static func _no_way_back(t) -> void:
	var a := _on_no_ground(Vector2(24.0, -5.0))
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var at := sq.rank_world(17)
	var p := _host(s).wake(sq, 17, POWER)
	p.ground_pos = at + Vector2(0.0, 6.0)
	p._sync_position()
	var grid: WalkGrid = s.grid
	var moat := Rect2(p.ground_pos - Vector2(1.5, 1.5), Vector2(3.0, 3.0))
	for side: Rect2 in [Rect2(moat.position, Vector2(3.0, 0.6)), Rect2(moat.position, Vector2(0.6, 3.0)), Rect2(moat.position + Vector2(0.0, 2.4), Vector2(3.0, 0.6)), Rect2(moat.position + Vector2(2.4, 0.0), Vector2(0.6, 3.0))]:
		grid.stamp(side, true)
	t.check(grid.walkable(at) and grid.walkable(p.ground_pos) and grid.path(p.ground_pos, at).is_empty(), "he and his place are on open ground, and no route joins them")
	Rig.run_for(s, 6.0)
	t.check(p.parked and sq.ranks.count_out() == 0, "shut in %.1f from his place he goes back as a rank (%d out)" % [6.0, sq.ranks.count_out()])
	Rig.run_for(s, 6.0)
	t.check(sq.rank_world(17).distance_to(at) < 0.1, "and he is in his place again (%.2f off)" % sq.rank_world(17).distance_to(at))
	Rig.done(s)


## A man woken in the last rows, far behind the squad's lead, stands in his place: he is no straggler and wears no ring. Thrown that far from his place he is one. The squad's own ring stays on its front.
static func _no_ring(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s, 14, 40, WarSquad.SIDE_HALCYON, Vector2(24.0, -5.0), WarUnits.H5)
	Rig.run_for(s, 1.0)
	var marks := WarMarks.new()
	marks.add_squad(sq)
	marks._collect()
	var asleep := marks.ring_count()
	var at := marks.ring_at(0)
	(s.field as EnemyField).wake_radius(sq.ranks.centroid(), 9.0)
	var behind := 0
	for p in sq.members():
		behind += 1 if p.ground_pos.distance_to(sq.lead()) > WarSquad.STRAGGLE else 0
	marks._collect()
	t.check(behind > 0 and marks.ring_count() == asleep, "%d men are awake over %.0f behind the lead, and none wears a ring for it (%d rings, asleep %d)" % [behind, WarSquad.STRAGGLE, marks.ring_count(), asleep])
	t.check(marks.ring_at(0).distance_to(at) < 0.1, "the squad's own ring stays where it was (%.2f off)" % marks.ring_at(0).distance_to(at))
	var p: Person = sq.members().back()
	p.ground_pos += Vector2(-WarSquad.STRAGGLE - 0.5, 0.0)
	marks._collect()
	t.check(marks.ring_count() == asleep + 1, "one thrown that far from his place wears one (%d rings)" % marks.ring_count())
	marks.free()
	Rig.done(s)


## A squad whose woken men run breaks as the same squad all of fighters does, and rallies as it does: when fewer than RALLY_SHARE of the whole of it still run, not as soon as its calm front is asked.
static func _breaks_while_out(t) -> void:
	for front_too in [false, true]:
		var a := _standing()
		var s: Dictionary = a[0]
		var sq: WarSquad = a[1]
		(s.field as EnemyField).wake_radius(sq.ranks.centroid(), 9.0)
		var front := 4 if front_too else 0
		var men := 0
		for p in sq.members():
			if sq.out_place(p) >= 0:
				if men < 32:
					p.panic(sq.lead() + Vector2(6.0, 0.0), 4.0, &"choke", false)
					men += 1
			elif front > 0:
				p.panic(sq.lead() + Vector2(6.0, 0.0), 4.0, &"choke", false)
				front -= 1
		var broke := false
		var early := 0
		var rallied := false
		var up := 0.0
		while up < 60.0 and not rallied:
			Rig.step(s)
			up += DT
			var running := 0
			for p in sq.members():
				running += 1 if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE else 0
			if sq.broken():
				broke = true
			elif broke:
				rallied = true
				early = maxi(running - int(60.0 * WarSquad.RALLY_SHARE), 0)
		t.check(broke and rallied and early <= 1, "%s runs: the squad breaks, and rallies when the whole of it does (%s, %s after %.1f s, %d too many still running)" % ["some of the front, too," if front_too else "only woken men", broke, rallied, up, early])
		t.check(sq.current_order == WarSquad.Order.HOLD, "it is under its old order again")
		Rig.run_for(s, 40.0)
		t.check(sq.ranks.count_out() == 0 and sq.ranks.count_alive() == 40, "and its men fall back in (%d out, %d stand)" % [sq.ranks.count_out(), sq.ranks.count_alive()])
		Rig.done(s)


## The whole squad falls while its ranks are out, some bodies gone at once: every man's fall is booked once, no place is kept for anyone, the ground is empty to every power, and the night goes on.
static func _wiped_while_out(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var field: EnemyField = s.field
	var crowd: Crowd = s.crowd
	var ground := sq.ranks.centroid()
	field.wake_radius(ground, 9.0)
	var out := sq.out_count()
	Rig.run_for(s, 0.5)
	var fell := {}
	var twice := 0
	var men := sq.members()
	for i in men.size():
		field.kill(men[i], &"smite")
		if i % 3 == 0:  # (a crack takes the body off the field at once)
			field.remove(men[i])
			crowd.soldiers.erase(men[i])
			men[i].free()
	var up := 0.0
	while up < 6.0:
		Rig.step(s)
		up += DT
		for f in sq.take_fallen():
			twice += int(fell.has(f.id))
			fell[f.id] = true
	t.check(out == 40 and fell.size() == 60 and twice == 0, "all sixty fell with forty of them out of the ranks: each is booked once (%d booked, %d twice)" % [fell.size(), twice])
	t.check(sq.members().is_empty() and sq.out_rows().is_empty() and sq.ranks.count_out() == 0 and sq.ranks.count_alive() == 0 and sq.alive_count() == 0, "nobody is left, and no place is kept (%d rows, %d places)" % [sq.out_rows().size(), sq.ranks.count_out()])
	t.check(field.in_radius(ground, 20.0).is_empty() and field.wake_nearest(ground, 5) == 0 and field.rank_points().is_empty(), "no power finds anyone there")
	t.check(_host(s).pooled() + 40 == WarHost.WAKE_POOL, "none of the dead went back to the pool (%d wait)" % _host(s).pooled())
	Rig.done(s)


## The night ends while a power has men out of the ranks: the parked are freed, the field asks no block any more, and the men who are out are soldiers of the crowd like any others, freed with it. The
## same field fights the next night.
static func _ends_while_out(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	var field: EnemyField = s.field
	var crowd: Crowd = s.crowd
	Dir._run(s, 1.0)
	var sq: WarSquad = null
	for h in d.halcyon:
		if h.ranks != null and not h.offstage and (sq == null or h.ranks.count_alive() > sq.ranks.count_alive()):  # (CW4 A4: a column beyond the map's edge is woken by nothing)
			sq = h
	var ground := sq.ranks.centroid()
	field.wake_radius(ground, 2.5)
	Dir._run(s, 0.3)
	var men: Array[Person] = []
	for id: int in sq.out_rows():
		men.append(sq.out_rows()[id].p)
	var pool: Array = d.war_host._pool.duplicate()
	d.teardown()
	var parked_left := 0
	for q: Variant in pool:
		parked_left += int(is_instance_valid(q) and not (q as Object).is_queued_for_deletion())
	t.check(men.size() >= 8 and d.war_host == null and parked_left == 0, "the night ends with %d men out of the ranks: the parked are gone (%d left)" % [men.size(), parked_left])
	t.check(field.rank_hosts.is_empty() and field.rank_points().is_empty(), "the field asks no block any more")
	var known := 0
	for p in men:
		known += int(crowd.soldiers.has(p) and field.alive().has(p) and not p.parked)
	t.check(known == men.size() and field.in_radius(ground, 2.5).size() >= 1, "the men who are out are soldiers of the crowd (%d of %d)" % [known, men.size()])
	(s.rules as Rules).director = null
	for i in 20:
		crowd.step_people(DT)
		crowd.advance(DT)
	var again := (s.rules as Rules).mission.make_director() as CrusadeDirector
	again.setup(s.rules, crowd, s.town, null)
	(s.rules as Rules).director = again
	t.check(again.war_host != null and again.war_host.pooled() + again._builder_rank.size() == WarHost.WAKE_POOL and field.rank_hosts.size() == again.war_host.blocks.size(), "the next night has a host of its own (%d blocks asked, %d stand)" % [field.rank_hosts.size(), again.war_host.blocks.size() if again.war_host != null else -1])
	s.d = again
	Dir._run(s, 0.5)
	Dir._done(s)
	var left := 0
	for p: Variant in men:
		left += int(is_instance_valid(p) and not (p as Object).is_queued_for_deletion())
	t.check(left == 0, "and the woken of the first are gone with the crowd (%d left)" % left)


## A battle that begins with no ranks at all has its host all the same: a squad that comes with ranks later has them woken by a power like any other's.
static func _late_ranks(t) -> void:
	CrusadeMuster.front_override = CrusadeMuster.ALL_FIGHTERS
	var s := Dir._world(1)
	CrusadeMuster.front_override = -1
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var behind := 0
	for list: Array[WarSquad] in [d.halcyon, d.ours, d.host_reserve]:
		for q in list:
			behind += int(q.ranks != null)
	var sq := d.halcyon[0]
	d._host_ranks(sq, WarUnits.H1, WarSquad.SIDE_HALCYON, 24)
	Dir._run(s, 0.5)
	(s.field as EnemyField).wake_radius(sq.ranks.centroid(), 1.5)
	t.check(behind == 0 and d.war_host != null and sq.out_count() >= 3, "a squad with ranks comes to a battle that had none: a power wakes them (%d ranked before, a host %s, %d out)" % [behind, d.war_host != null, sq.out_count()])
	Dir._done(s)


## A Person is one man for as long as any power may remember him: back in the pool he rests until every power that ran when he fell back in has ended, however short the pool. What one did to him meanwhile
## is gone. With no power about he may stand up again at once.
static func _rests(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var host := _host(s)
	while host.pooled() > 1:
		(host._pool.pop_back() as Person).free()
	var alone := host.wake(sq, 30, POWER)
	Rig.run_for(s, 5.0)
	t.check(alone.parked and host.wake(sq, 31, POWER) == alone and host.made_new == 0, "with no power about the one Person of the pool is one man after another, and nobody is made")
	Rig.run_for(s, 5.0)
	var fx: Array[FxTimeline] = [FxTimeline.new(), FxTimeline.new()]
	for f in fx:
		(s.rules as Rules)._casts.append({"key": "gravecall", "fx": f, "at": Vector2.ZERO, "until": 0.0})
	var seen := {}
	var same := 0
	for i in 4:
		var p := host.wake(sq, 10 + i, POWER)
		same += int(seen.has(p.get_instance_id()))
		seen[p.get_instance_id()] = true
		var up := 0.0
		while up < 8.0 and not p.parked:
			Rig.step(s)
			up += DT
	t.check(same == 0 and host.pooled() == 4, "four ranks wake one after another out of a pool of one: four men, none of them the last one again (%d were)" % same)
	var first: Person = instance_from_id(seen.keys()[0])
	first.statuses[&"frail"] = 9.0
	first.set_meta(&"left", 1)
	fx[0].finished = true
	Rig.run_for(s, 1.0)
	t.check(host._pool.is_empty(), "one of the two powers that ran has ended: they rest on (%d do not)" % host._pool.size())
	fx[1].finished = true
	Rig.run_for(s, 1.0)
	var made := host.made_new
	var again := host.wake(sq, 3, POWER)
	t.check(again == first and host.made_new == made, "both have: he stands up again as another (%d made)" % (host.made_new - made))
	t.check(again.statuses.is_empty() and not again.has_meta(&"left"), "and nothing is on him that a power laid on him while he was away")
	for f in fx:
		f.free()
	Rig.done(s)


## A Person freed while he rested is passed over: the others are made blank and go back to the pool.
static func _rests_freed(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var host := _host(s)
	var fx := FxTimeline.new()
	(s.rules as Rules)._casts.append({"key": "gravecall", "fx": fx, "at": Vector2.ZERO, "until": 0.0})
	var men: Array[Person] = [host.wake(sq, 20, POWER), host.wake(sq, 21, POWER), host.wake(sq, 22, POWER)]
	Rig.run_for(s, 5.0)
	t.check(host._resting.size() == 3, "three rest while the power runs (%d)" % host._resting.size())
	var pool := host._pool.size()
	var last := men[2]
	men[0].free()
	fx.finished = true
	Rig.run_for(s, 1.0)
	t.check(host._resting.is_empty() and host._pool.size() == pool + 2 and host._pool.back() == last, "the freed one is dropped, the other two are back in the pool (%d)" % (host._pool.size() - pool))
	fx.free()
	Rig.done(s)


## Where a man stood when he was last away from his place is forgotten once he is back at it: thrown out again to that same spot he is on his way anew, not at rest there.
static func _stands_afresh(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var host := _host(s)
	var p := host.wake(sq, 17, CONTACT)
	var row: Dictionary = sq.out_rows()[p.get_instance_id()]
	var home := sq.slot_of(p)
	var off := home + Vector2(WarSquad.LOCK_REACH + 1.0, 0.0)
	var nobody: Array[Person] = []
	p.ground_pos = off
	t.check(not host._quiet(sq, p, nobody, row) and host._quiet(sq, p, nobody, row), "a man away from his place is at rest at the second look he has not moved at")
	p.ground_pos = home
	t.check(host._quiet(sq, p, nobody, row), "back at his place he is quiet")
	p.ground_pos = off
	t.check(not host._quiet(sq, p, nobody, row), "thrown out to the same spot again he is on his way, not at rest")
	Rig.done(s)


## A parked figure is in no list, no blow or query finds him, and the end of the night frees him with the pool.
static func _parked(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var crowd: Crowd = s.crowd
	var field: EnemyField = s.field
	var host := _host(s)
	var p: Person = host._pool[0]
	var hp := p.health
	p.hurt(1.0e6, null)
	p.die(&"fire")
	t.check(p.parked and p.health == hp and p.state != DummyEnemy.State.DEAD and p.resists_mind(), "nothing harms or rules a parked man")
	p.knock_down(2.0, true)
	p.knock_down()
	p.stun(5.0)
	p.freeze(5.0)
	p.pull_step(p.ground_pos + Vector2(1.0, 0.0), 2.0, 0.0, DT)
	p.knock(Vector2(3.0, 0.0))
	p.scream(2.0)
	t.check(not p.is_down() and p.wait <= 0.0 and not p.is_frozen() and p.state == DummyEnemy.State.WANDER and not p.is_screaming(), "nor does a power that still holds him throw him about (down %s, wait %.1f, frozen %s, state %d, screaming %s)" % [p.is_down(), p.wait, p.is_frozen(), p.state, p.is_screaming()])
	t.check(not crowd.soldiers.has(p) and not field.alive().has(p) and field.in_radius(p.ground_pos, 1.0).is_empty() and not p.visible and not p.is_processing(), "nobody's list has him, no query finds him")
	var kept: Array = host._pool.duplicate()
	var sq: WarSquad = a[1]
	var out := host.wake(sq, 2, POWER)
	Rig.done(s)
	var left := 0
	for q: Variant in kept:
		left += int(is_instance_valid(q) and not (q as Object).is_queued_for_deletion())
	t.check(left == 0 and not (is_instance_valid(out) and not out.is_queued_for_deletion()), "the night over, the pool and the woken are gone (%d left)" % left)


## The whole town parked and set back: the crowd is what it was, and lives on as its twin that never was parked.
static func _round_trip(t) -> void:
	var digests := []
	for parks in [false, true]:
		City.use(&"aldermere")
		var env := EnvironmentField.new()
		var node := Node2D.new()
		env.world_parent = node
		var ground := Node2D.new()
		var town := Town.new()
		town.build(env, ground)
		var grid := WalkGrid.new().setup(env, town)
		var field := EnemyField.new()
		field.env = env
		field.bounds = City.current().map()
		var crowd := Crowd.new().setup(field, env, town, grid, node, 21)
		crowd.spawn(90, 24)
		Person.frame_no = 0
		var step := func(n: int) -> void:
			for i in n:
				Person.frame_no += 1
				crowd.step_people(DT)
				crowd.advance(DT)
		step.call(60)
		var before := _digest(crowd, field)
		if parks:
			var all: Array = field.alive().duplicate()
			for e in all:
				if e is Person:
					crowd.park(e)
			t.check(crowd.soldiers.is_empty() and crowd.citizens.is_empty() and all.size() > 100, "the whole town is parked (%d)" % all.size())
			for e in all:
				if e is Person:
					crowd.unpark(e, (e as Person).ground_pos)
			t.check(_digest(crowd, field) == before, "set back in the same order, it is the town it was")
		step.call(100)
		digests.append(_digest(crowd, field))
		Person.frame_no = -1
		crowd.clear()
		field.clear()
		field.free()
		town.teardown()
		env.clear()
		env.free()
		town.free()
		crowd.free()
		node.free()
		ground.free()
	t.check(digests[0] == digests[1], "and five seconds later it is where its twin is that never was parked")


static func _digest(crowd: Crowd, field: EnemyField) -> int:
	var rows := []
	for e in field.alive():
		var p := e as Person
		if p != null:
			rows.append([p.ground_pos, p.mind, p.state, p.health, p.rng.state, p.visible, p.inside, p.is_processing(), crowd.soldiers.find(p), crowd.citizens.find(p)])
	rows.append(crowd._rng.state)
	return hash(rows)


# --- The god's word ----------------------------------------------------------

## Flee: the ranks go as one body, asleep, wait, come back and take their slots again; each is counted as fled once.
static func _voice(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var ranks := sq.ranks
	var awake := (s.field as EnemyField).alive().size()
	var home := ranks.centroid()
	var from := sq.lead() + Vector2(4.0, 0.0)
	(s.field as EnemyField).compel_ranks(&"flee", 10.0, from, 0.0)
	var shape := PackedVector2Array()
	for i in ranks.size():
		shape.append(sq.rank_world(i) - sq.rank_world(0))
	var bent := 0.0
	var far := 0.0
	var woke := 0
	var secs := 0.0
	while secs < 60.0 and ranks.detached():
		Rig.step(s)
		secs += DT
		if ranks.held_left() > 0.0:
			for i in ranks.size():
				bent = maxf(bent, (sq.rank_world(i) - sq.rank_world(0)).distance_to(shape[i]))
			far = maxf(far, ranks.centroid().distance_to(home))
		woke = maxi(woke, (s.field as EnemyField).alive().size() - awake)
	t.check(bent < 0.001 and far > 6.0 and far <= VoiceOfGodFx.FLEE_RUN + 0.6, "they run as one body (%.4f bent), as far as a fighter so commanded (%.1f)" % [bent, far])
	t.check(woke == 0 and ranks.count_alive() == 40, "nobody wakes for it (%d)" % woke)
	Rig.run_for(s, 3.0)
	var off := 0.0
	for i in ranks.size():
		off = maxf(off, ranks.cur[i].distance_to(ranks.local[i]))
	t.check(not ranks.detached() and off < 0.001 and ranks.centroid().distance_to(home) < 0.3 and ranks.stepping() == 0, "they walk back and take their slots (%.1f s, %.2f from home)" % [secs, ranks.centroid().distance_to(home)])
	t.check(ranks.fled == 40, "each has fled once (%d)" % ranks.fled)
	Rig.done(s)


## A word upon a word, a wave on its way, a death and a hole while the ranks are away.
static func _second_word(t) -> void:
	var a := _standing()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var ranks := sq.ranks
	var field: EnemyField = s.field
	field.compel_ranks(&"kneel", 4.0, ranks.centroid() + Vector2(12.0, 0.0), 6.0)
	Rig.run_for(s, 1.5)
	t.check(not ranks.detached(), "the word is not there before its wave (1.5 s of 2)")
	Rig.run_for(s, 1.0)
	t.check(ranks.detached() and ranks.free_state() == WarRanks.State.KNEEL and ranks.held_left() < 2.0, "it takes them when it comes, for what is left of it")
	field.compel_ranks(&"flee", 3.0, sq.lead() + Vector2(4.0, 0.0), 0.0)
	Rig.run_for(s, 1.0)
	t.check(ranks.free_state() == WarRanks.State.FLEEING, "a later word takes the place of the first")
	(field.kill(sq.members()[2], &"mob"))
	var dead := field.in_radius(ranks.centroid(), 0.7)
	for e in dead:
		field.kill(e, &"mob")
	t.check(dead.size() >= 1 and ranks.count_alive() == 40 - dead.size(), "a power finds them where they are now (%d)" % dead.size())
	Rig.run_for(s, 20.0)
	t.check(not ranks.detached() and sq.front_count() == 20 and sq.alive_count() == 59 - dead.size(), "back, they fill the hole that waited for them (%d, %d)" % [sq.front_count(), sq.alive_count()])
	Rig.done(s)


# --- What it costs -----------------------------------------------------------

## A hundred ranks woken by one power, in one call: at most 6 ms, and nobody is made.
static func _hundred(t) -> void:
	var best := INF
	var n := 0
	var made := 0
	for k in 4:
		var a := _standing(120)
		var s: Dictionary = a[0]
		var sq: WarSquad = a[1]
		var c := sq.ranks.centroid()
		var r := 0.0
		while sq.ranks.in_radius(c, r).size() < 100:
			r += 0.05
		var t0 := Time.get_ticks_usec()
		var got := (s.field as EnemyField).in_radius(c, r)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		best = minf(best, ms)
		n = sq.out_count()
		made = _host(s).made_new
		t.check(got.size() >= n, "the query answers with them all (%d of %d)" % [got.size(), n])
		Rig.done(s)
	print("  waking %d ranks in one call: %.2f ms" % [n, best])
	t.check(n >= 100 and made == 0 and best <= 6.0, "a hundred ranks wake in one call within 6 ms (%d, %.2f ms, %d made)" % [n, best, made])


## The Capital at war level 7, nobody playing: the fighters the budget speaks of never exceed it by more than twenty, in any second of the battle.
static func _budget(t) -> void:
	var s := Dir._world(1, [], CrusadeMuster.make("capital", 250, 10, 7))
	var d: CrusadeDirector = s.d
	var most := [0, 0]
	var secs := 0.0
	var astray := 0
	while secs < 240.0 and d.phase != CrusadeDirector.Phase.LOST:
		Dir._run(s, 1.0)
		secs += 1.0
		var n := d.war_host.fighters_steady()
		if n > most[0]:
			most = [n, secs]
		for list: Array[WarSquad] in [d.halcyon, d.ours]:
			for sq in list:
				var ids := sq._roll.keys()
				astray += absi(ids.size() - sq._members.size())
				for k in mini(ids.size(), sq._members.size()):
					astray += int(is_instance_valid(sq._members[k]) and sq._members[k].get_instance_id() != ids[k])
	t.check(astray == 0, "every squad's roll holds its members in their order, all battle long (%d astray)" % astray)
	print("  Capital, war level 7: most fighters %d at %d s, %d made anew" % [most[0], most[1], d.war_host.made_new])
	t.check(most[0] <= CrusadeMuster.FIGHTER_BUDGET + 20, "the fighters keep within their budget (%d at %d s)" % [most[0], most[1]])
	t.check(d.phase == CrusadeDirector.Phase.LOST and not d.morale.routed_theirs(), "and doing nothing still loses (%s at %.0f s)" % [d.reason(), d.elapsed])
	Dir._done(s)

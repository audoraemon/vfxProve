extends RefCounted
## The Crusade War's foot soldiers are not all alike (docs/superpowers/specs/2026-12-31-kak-war-men-look-design.md): each has a look of his kind's, which he keeps in the ranks, as a fighter, at
## rest and lying dead; standing men stir; men near a falling arrow cover themselves. None of it is read by a rule.

const Dir := preload("res://tests/test_crusade_director.gd")
const Rig := preload("res://tests/test_war_ranks_powers.gd")
const KINDS := {"crusader_footman": 10, "militia_spear": 10, "pikeman": 5, "crossbowman": 5, "flagellant": 4, "militia_archer": 5, "zealot_brawler": 5, "shield_veteran": 5}


static func run(t) -> void:
	_sheet(t)
	_by_others(t)
	_names(t)
	_dealt(t)
	_apart(t)
	_stands(t)
	_keeps(t)
	_lies(t)
	_covers(t)
	_volley(t)
	_same_battle(t)
	_old(t)


## Every look has a picture for every move his kind has, on the sheet, and the art of the first is the kind's own.
static func _sheet(t) -> void:
	var img: Image = (load(PeopleArt.HD_DIR + "looks.png") as Texture2D).get_image()
	for kind: String in KINDS:
		t.check(PeopleArt.looks_of(kind) == KINDS[kind], "%s has %d looks" % [kind, KINDS[kind]])
		var ever := PeopleArt.info(kind)
		var bad := ""
		for k in PeopleArt.looks_of(kind):
			var info := PeopleArt.info("%s~%d" % [kind, k])
			for a in PeopleArt.ANIMS.size():
				var own_row := a == PeopleArt.UNDER_ARROWS or a == PeopleArt.LIMP  # (rows of the looks alone)
				if a != 0 and not own_row and not PeopleArt.has_anim(kind, a):
					continue
				for f in 4:
					var row := a * 4 + f
					var n: int = info[15][row]
					if not own_row and int(info[4][row]) != int(ever[4][row]):  # (who draws a man without knowing of the looks goes round this many)
						bad = "%d: %s goes round %d frames, his kind %d" % [k, PeopleArt.ANIMS[a], info[4][row], ever[4][row]]
					if n != (PeopleArt.Alive.COVER + 1 if a == 0 else int(info[4][row])):
						bad = "%d: %s has %d frames on the sheet" % [k, PeopleArt.ANIMS[a], n]
					for i in n:
						for from: Vector2 in [info[0], info[1]]:
							var cell := img.get_region(Rect2i(Vector2i(from + Vector2(i, info[9][row]) * 32.0), Vector2i(32, 32)))
							if cell.get_used_rect().get_area() < 60:
								bad = "%d: no man in %s %d" % [k, PeopleArt.ANIMS[a], i]
			if info[2] != ever[2] or info[3] != ever[3] or info[5] != ever[5] or info[7] != ever[7] or (info[13] as PackedFloat32Array).slice(0, PeopleArt.UNDER_ARROWS * 4) != (ever[13] as PackedFloat32Array).slice(0, PeopleArt.UNDER_ARROWS * 4):
				bad = "%d: another foot, size or shadow than his kind's" % k
		t.check(bad == "", "%s: every look has all his kind's moves (%s)" % [kind, bad])


## Who only draws a soldier (an engine's crew, the raised dead, a man who waits in the ending) sees him breathe: never a shield held up for nothing.
static func _by_others(t) -> void:
	var hand := WarEngineHand.new().setup(0)
	hand._anim = 0
	var most := 0
	for k in 200:
		hand._t = float(k) * 0.11
		most = maxi(most, hand._frame())
	hand.free()
	t.check(most == 3, "an engine's crew stands and breathes (frame %d at most)" % most)
	var feet := PeopleArt.info("militia_spear~2")
	var r := Rect2(-4, -1, 9, 2)
	t.check(PeopleArt.under(feet, PeopleArt.UNDER_ARROWS * 4 + 1, r) == PeopleArt.under(feet, 4 + 1, r), "his shadow under arrows is the walking man's")


static func _names(t) -> void:
	t.check(PeopleArt.look_name("militia_spear", 23) == "militia_spear~3", "a number is one of the kind's looks")
	t.check(PeopleArt.look_name("militia_spear", -1) == "militia_spear", "no number, no look")
	t.check(PeopleArt.look_name("halcyon_rider", 7) == "halcyon_rider", "a rider has the one look he has")
	t.check(PeopleArt.plain("militia_spear~3") == "militia_spear" and PeopleArt.has("militia_spear~3") and PeopleArt.in_hd("militia_spear~3"), "a look is of its kind")
	t.check(PeopleArt.design_named("militia_spear~3", true) == "militia_spear~3", "and is worn when it is asked for")
	t.check(PeopleArt.cheer_of("militia_spear~3").at != PeopleArt.cheer_of("militia_spear").at, "he cheers in his own look")
	var ever: Array = WarRout.HATS["militia_spear"]
	t.check(PeopleArt.hat_of("militia_spear", 0, ever) == ever[0] and PeopleArt.hat_of("militia_spear~1", 0, ever).has_area() and not PeopleArt.hat_of("militia_spear~4", 0, ever).has_area(),
		"a hatted man has a hat to throw, a bare-headed one has none")


## A company shows every look, no man stands beside his double, and two companies are not dressed alike.
static func _dealt(t) -> void:
	var stores: Array[WarRanks] = []
	for salt in 3:
		var r := WarRanks.new()
		r.setup("H1", WarSquad.SIDE_HALCYON, "crusader_footman", 0, 90, 15, 2.0)
		r.dress(salt)
		stores.append(r)
	var seen := {}
	var twins := 0
	for i in 90:
		seen[stores[0].look[i] % 10] = true
		if i > 0 and (stores[0].look[i] % 10 == stores[0].look[i - 1] % 10 or stores[0].look[i] % 5 == stores[0].look[i - 1] % 5 or stores[0].look[i] % 4 == stores[0].look[i - 1] % 4):
			twins += 1
	t.check(seen.size() == 10 and twins == 0, "ninety men show all ten looks, no two alike side by side (%d looks, %d pairs)" % [seen.size(), twins])
	t.check(stores[0].look != stores[1].look and stores[1].look != stores[2].look, "another company is dressed otherwise")
	var again := WarRanks.new()
	again.setup("H1", WarSquad.SIDE_HALCYON, "crusader_footman", 0, 90, 15, 2.0)
	again.dress(0)
	t.check(again.look == stores[0].look, "the same company is dressed the same in every battle")


## A standing man mostly breathes, now and then does something, and never holds his shield up for nothing.
static func _stands(t) -> void:
	var idle := 0
	var does := {}
	var apart := 0
	for beat in 256:
		var shown := []
		for look in 40:
			var f := PeopleArt.stand_frame(look, beat)
			if f < 4:
				idle += 1
			else:
				does[f] = int(does.get(f, 0)) + 1
				shown.append(look)
		apart = maxi(apart, shown.size())
	var share := float(idle) / (256.0 * 40.0)
	t.check(share > 0.65 and share < 0.92, "standing men mostly stand (%.2f of the time)" % share)
	t.check(does.has(PeopleArt.Alive.LOOK) and does.has(PeopleArt.Alive.SHIFT) and does.has(PeopleArt.Alive.LIFT) and not does.has(PeopleArt.Alive.COVER), "they look round, shift and lift (%s)" % does)
	t.check(apart < 24, "they never all do it at once (at most %d of 40)" % apart)


static func _cell(p: Person) -> Rect2:
	var code := p._sprite_pose_code()
	return Person.sprite_src(p._design(), code >> 2 & 31, code & 3, code >> 7)


## Both armies as they stand at the start: hardly a man has the headgear of the man at his elbow, and every kind is seen in all its looks.
static func _apart(t) -> void:
	for key: String in ["dev", "cap7"]:
		var s := Dir._world(1, [], preload("res://tests/test_crusade_great_host.gd").muster_of(key))
		var d: CrusadeDirector = s.d
		var kinds := {}
		var pairs := 0
		var twins := 0
		var elbows := 0
		var near := 0
		var t0 := Time.get_ticks_usec()
		var stood := {}
		for sq: WarSquad in d.halcyon + d.ours + d.host_reserve:
			sq.dress_apart(stood)
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		for sq: WarSquad in d.halcyon + d.ours:
			var design := WarUnits.design(sq.unit())
			var many := PeopleArt.looks_of(design)
			if many == 1 or sq.ranks == null:
				continue
			var heads := mini(many, 5)
			var seen: Dictionary = kinds.get_or_add(design, {})
			for i in sq.ranks.size():
				seen[sq.ranks.look[i] % many] = true
				for j in i:
					var apart := sq.ranks.local[i].distance_to(sq.ranks.local[j])
					if apart < 0.95:
						var same := 1 if sq.ranks.look[i] % heads == sq.ranks.look[j] % heads else 0
						pairs += 1
						twins += same
						elbows += 1 if apart < 0.5 else 0
						near += same if apart < 0.5 else 0
		var all := true
		for design: String in kinds:
			all = all and (kinds[design].size() == PeopleArt.looks_of(design) or kinds[design].size() >= 4)
		t.check(elbows > 40 and near * 20 <= elbows and twins * 8 <= pairs and all, "%s: %d of %d men at each other's elbows, %d of %d near ones wear the same on their heads; looks seen %s" % [
			key, near, elbows, twins, pairs, kinds.keys().map(func(k: String) -> int: return kinds[k].size())])
		print("  %s: %d of %d elbows, %d of %d near, %.1f ms" % [key, near, elbows, twins, pairs, ms])
		Dir._done(s)


## In a real battle: every company's men and fighters are dressed, a man struck down in the ranks or at the blade lies there in his own look, and the horsemen have the one they always had.
static func _lies(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var remains: Remains = (s.crowd as Crowd).remains
	remains.enabled = true
	var fell := 0
	var fought := 0
	var bad := ""
	var worn := {}
	for sq: WarSquad in d.halcyon + d.ours:
		var design := WarUnits.design(sq.unit())
		var many := PeopleArt.looks_of(design)
		for p in sq.members():
			if p.design_wanted == design and p._design() != PeopleArt.look_name(design, p.war_look):
				bad = "a fighter in %s is not dressed as %s" % [p._design(), design]
			if many > 1 and not "~" in p._design():
				bad = "a %s without a look" % design
			worn[p._design()] = true
		if many > 1 and not sq.members().is_empty():
			var p: Person = sq.members()[0]
			var look := p._design()
			var before := remains._list.size()
			(s.field as EnemyField).kill(p, &"frenzy", Vector2.INF)
			if remains._list.size() > before:  # (an archer who falls on the wall leaves no body on the field)
				fought += 1
				if remains._list[-1].design != look:
					bad = "a fighter of %s fell in another look (%s, not %s)" % [design, remains._list[-1].design, look]
		if many > 1 and sq.ranks != null:
			for i in sq.ranks.size():
				if sq.ranks.is_living(i):
					var look: int = sq.ranks.look[i]
					d.hurt_rank(sq, i, 999.0, &"frenzy")
					fell += 1
					if remains._list.is_empty() or remains._list[-1].design != PeopleArt.look_name(design, look):
						bad = "a man of the ranks of %s fell in another look" % design
					break
	t.check(bad == "" and fell >= 4 and fought >= 6 and worn.size() >= 20, "the dead lie in their own looks (%d of the ranks, %d fighters, %d looks among the fighters; %s)" % [fell, fought, worn.size(), bad])
	Dir._done(s)


## A man keeps his look: out of the ranks and back in them.
static func _keeps(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	Rig.run_for(s, 0.5)
	var bad := ""
	for i: int in [3, 7, 11]:
		var look: int = sq.ranks.look[i]
		var was := sq.rank_layer.src_of(i)
		var p := (s.d as Rig.RigDirector).war_host.wake(sq, i, WarSquad.Wake.POWER)
		if p.war_look != look or p._design() != PeopleArt.look_name(sq.ranks.design, look):
			bad = "rank %d woke in another look" % i
		if _cell(p) != was:
			bad = "rank %d woke on another picture (%s, %s)" % [i, _cell(p), was]
		sq.ranks.look[i] = 0
		if not sq.release_to_rank(p) or sq.ranks.look[i] != look:
			bad = "rank %d fell in again in another look" % i
	t.check(bad == "", "a man wakes and falls in again in his own look (%s)" % bad)
	Rig.done(s)


## An arrow: the men beside it cover themselves, those farther off do not, and in two seconds all stand again. Nothing of the battle's is made anew for it.
static func _covers(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	Rig.run_for(s, 0.5)
	var layer := sq.rank_layer
	var at := sq.ranks.pos[8]
	var before := [sq.ranks.pos.duplicate(), sq.ranks.changes, layer.records]
	layer.cover_at(at, 1.5, 1.5)
	var near := 0
	var bad := 0
	for i in sq.ranks.size():
		if not sq.ranks.is_living(i):
			continue
		var close := sq.ranks.pos[i].distance_to(at) <= 1.5
		near += 1 if close else 0
		if layer.covers(i) != close:
			bad += 1
	t.check(near >= 2 and bad == 0, "the %d men beside the arrow cover themselves, nobody else (%d wrong)" % [near, bad])
	t.check(layer.src_of(8).position.x == (layer._info[0] as Vector2).x + layer._look_at[sq.ranks.look[8] % layer._look_at.size()].x + PeopleArt.Alive.COVER * 32.0, "he is drawn so")
	t.check(before == [sq.ranks.pos, sq.ranks.changes, layer.records], "no man's place is made anew for it")
	Rig.run_for(s, 2.2)
	t.check(not layer.covers(8) and layer._covers.is_empty(), "then he stands as he stood")
	var p := (s.d as Rig.RigDirector).war_host.wake(sq, 8, WarSquad.Wake.POWER)
	p.cover(1.0)
	p.mind = Person.Mind.HOLD
	var held := p._sprite_pose_code() >> 7
	p.mind = Person.Mind.FIGHT
	t.check(held == PeopleArt.Alive.COVER and p._sprite_pose_code() >> 7 < 4, "a fighter covers himself, but not at the blade")
	(s.field as EnemyField).compel_ranks(&"kneel", 6.0, sq.lead() + Vector2(4.0, 0.0), 0.0)
	layer.cover_at(sq.ranks.pos[7], 1.5, 1.5)
	var idle := 0
	for k in 40:
		Rig.run_for(s, 0.1)
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and sq.ranks.detached() and layer.src_of(i).position.x - PeopleArt.info(PeopleArt.look_name(sq.ranks.design, sq.ranks.look[i]))[0].x >= 4 * 32.0:
				idle += 1
	t.check(sq.ranks.detached() and idle == 0, "men on their knees by a god's word neither lift a weapon nor a shield (%d)" % idle)
	Rig.done(s)


## Arrows that land on the field: at the next look, and not arrow by arrow, the men beside them cover themselves, in the ranks and out of them.
static func _volley(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	Rig.run_for(s, 0.5)
	var d := CrusadeDirector.new()
	d.halcyon.append(sq)
	var m := WarMoments.new().setup(d, null)
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.set_process(false)
	m._process(0.02)
	var p := (s.d as Rig.RigDirector).war_host.wake(sq, 8, WarSquad.Wake.POWER)
	p.mind = Person.Mind.HOLD
	var at := p.ground_pos
	for k in 20:
		m._arrow_landed(at + Vector2(9.0, 0.0), at + Vector2(0.01 * float(k), 0.0), WarShots.Kind.ARROW)
	var beside := range(sq.ranks.size()).filter(func(i: int) -> bool: return sq.ranks.is_living(i) and sq.ranks.pos[i].distance_to(at) <= 1.4)
	var hid := func() -> int: return beside.filter(func(i: int) -> bool: return sq.rank_layer.covers(i)).size()
	t.check(not beside.is_empty() and hid.call() == 0 and p._sprite_pose_code() >> 7 < 4, "nobody is looked for while the arrows fall")
	m._process(0.02)
	t.check(hid.call() == beside.size() and p._sprite_pose_code() >> 7 == PeopleArt.Alive.COVER and m._fell.is_empty(), "at the next look the %d men beside them cover themselves, and so does the one out of the ranks" % beside.size())
	m._arrow_landed(at + Vector2(9.0, 0.0), at, WarShots.Kind.ARROW)
	m._process(0.02)
	var waits := m._fell.size() == 1
	m._process(WarMoments.COVER_LOOK)
	t.check(waits and m._fell.is_empty(), "the look after that comes %.2f s later" % WarMoments.COVER_LOOK)
	m.teardown()
	m.free()
	d.halcyon.clear()
	Rig.done(s)


## The looks change no battle: the same block on the same march and under the same arrows, with looks and without.
static func _same_battle(t) -> void:
	var ends := []
	for on: bool in [true, false]:
		PeopleArt.set_war_looks(on)
		var s := Rig.world()
		var sq := Rig.block(s)
		var told := []
		for k in 8:
			Rig.run_for(s, 0.4)
			sq.rank_layer.cover_at(sq.ranks.pos[k], 1.5, 1.5)
			if k == 3:
				(s.d as Rig.RigDirector).war_host.wake(sq, 9, WarSquad.Wake.POWER)
			told.append([sq.ranks.pos.duplicate(), sq.ranks.phase.duplicate(), sq.ranks.changes, sq.lead()])
		for p in sq.members():
			told.append([p.ground_pos, p.health])
		ends.append(told)
		Rig.done(s)
	PeopleArt.set_war_looks(true)
	t.check(ends[0] == ends[1], "the battle is the same with the looks and without")


static func _old(t) -> void:
	PeopleArt.set_war_looks(false)
	t.check(PeopleArt.looks_of("crusader_footman") == 1 and PeopleArt.look_name("crusader_footman", 7) == "crusader_footman" and PeopleArt.looks_at("crusader_footman").is_empty(),
		"without the looks all are alike")
	PeopleArt.set_war_looks(true)

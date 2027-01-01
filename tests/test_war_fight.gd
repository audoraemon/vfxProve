extends RefCounted
## The Crusade's fight as it is shown (docs/superpowers/specs/2027-01-01-kak-war-fight-look-design.md): a struck man gives way when the blade is down and never turns white, blades leave streaks
## and sparks, arrows come down when their blow falls. None of it is read by a rule.

const CDT := preload("res://tests/test_crusade_director.gd")
const Fig := preload("res://tests/test_war_figures.gd")
const DT := 0.05


static func run(t) -> void:
	_given(t)
	_sparks(t)
	_reels(t)
	_falls(t)
	_told(t)
	_volley(t)
	_shoots(t)
	_limps(t)
	_lame_ranks(t)
	_bleeds(t)
	_stirs(t)
	_horses(t)
	_helpers(t)


static func _given(t) -> void:
	t.check(WarFight.on, "the fight is shown the new way unless --fight=old")
	t.check(WarFight.given(-0.1) == 0.0 and WarFight.given(WarFight.REEL) == 0.0 and WarFight.given(WarFight.OUT) == 1.0 and WarFight.given(0.2) > 0.0 and WarFight.given(0.2) < 1.0,
		"he is thrown back at once and comes forward again")
	for design: String in WarFight.GUARD:
		var n: int = PeopleArt.info(design)[4][7 * 4]
		t.check(WarFight.guard_of(design + "~2") == WarFight.GUARD[design] and WarFight.GUARD[design] < n, "%s has his guard among the %d pictures of his swing, in every look" % [design, n])
	t.check(WarFight.guard_of("flagellant") == -1 and WarFight.guard_of("champion") == -1 and WarFight.arm_of("villager_m") == WarFight.Arm.NONE, "who has no shield or shaft has no guard, a townsman no arm")


static func _sparks(t) -> void:
	var w := WarSparks.new()
	w.blow(Vector2.ZERO, Vector2(0.8, 0.0), WarFight.Arm.NONE, WarFight.Hit.STEEL)
	t.check(w.written == 0, "an unarmed one leaves nothing")
	w.blow(Vector2.ZERO, Vector2(0.8, 0.0), WarFight.Arm.BLADE, WarFight.Hit.CLOTH)
	t.check(w.written == 1 and w.live() == 0, "on cloth a blade leaves its streak alone, and not before it comes down")
	w.step(WarFight.BLADE_DOWN)
	t.check(w.live() == 1, "the streak shows as the blade comes down")
	w.blow(Vector2.ZERO, Vector2(0.8, 0.0), WarFight.Arm.HEAVY, WarFight.Hit.WOOD)
	w.step(WarFight.BLADE_DOWN + 0.02)
	t.check(w.live() >= 5, "a shaft splinters (%d pieces)" % w.live())
	w.step(WarSparks.LIFE)
	t.check(w.live() == 0, "and all of it is over soon")
	for i in 400:
		w.blow(Vector2(float(i), 0.0), Vector2(float(i) + 0.8, 0.0), WarFight.Arm.BLADE, WarFight.Hit.STEEL)
	w.step(WarFight.BLADE_DOWN + 0.01)
	t.check(w.written > WarSparks.CAP and w.live() <= WarSparks.CAP, "a melee of 400 at once takes no more than %d pieces" % WarSparks.CAP)
	w.free()


## Two soldiers of a town, the one dressed as a footman of the war: [made, struck, striker].
static func _pair(shown: bool) -> Array:
	var made := Fig._setup()
	var crowd: Crowd = made[0]
	Fig._clear_town(crowd)
	var at := (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var a: Person = crowd.soldiers[0]
	var b: Person = crowd.soldiers[1]
	for p: Person in [a, b]:
		p.state = DummyEnemy.State.WANDER
		p.health = 2.0
		p.war_fight = shown
	a.ground_pos = at
	b.ground_pos = at + Vector2(0.8, 0.0)
	a.design_wanted = "crusader_footman"
	b.design_wanted = "zealot_brawler"
	a.side = 1
	b.side = 2
	return [made, a, b]


static func _reels(t) -> void:
	var told := []
	for shown: bool in [true, false]:
		var s := _pair(shown)
		var a: Person = s[1]
		var b: Person = s[2]
		var way := []
		a.hurt(0.5, b)
		if shown:
			t.check(a._flash == 0.0 and a._sprite_tint().a == 0.0, "a struck man of the war is not white")
			t.check(a._sprite_pose_code() >> 2 & 31 != 7, "and stands as he stood until the blade is down")
		else:
			t.check(a._flash > 0.0 and a._sprite_tint() == Color.WHITE, "in a town he flashes as ever")
		for k in 16:
			a.tick(DT)
			way.append([a.ground_pos, a.health, a.state, a.mind])
			if shown and k == 4:
				t.check(a._sprite_pose_code() >> 2 & 31 == 7 and a._sprite_pose_code() >> 7 == WarFight.GUARD.crusader_footman, "then his shield is before him")
				t.check(a._sprite_tint().a == 0.0 and WarFight.given(a._life_t - a._reel_at) > 0.0 and a._reel_way.length() > 2.0, "he gives way, in his own colours")
				t.check(a._reel_way.dot(Iso.ground_to_screen(a.ground_pos) - Iso.ground_to_screen(b.ground_pos)) > 0.0, "away from him who struck")
		if shown:
			t.check(a._life_t > a._blows_until and a._sprite_tint().a == 0.0, "and it is over within the second")
		told.append(way)
		Fig._done(s[0])
	t.check(told[0] == told[1], "where he goes, his health and his mind are the same either way")


static func _falls(t) -> void:
	var s := _pair(true)
	var a: Person = s[1]
	a.hurt(5.0, s[2])
	t.check(a.state == DummyEnemy.State.DEAD and a._flash == 0.0, "dead at once by the rules, and not white")
	a.tick(DT)
	t.check(a._sprite_pose_code() >> 2 & 31 == 0, "but on his feet until the blade is down")
	for k in 5:
		a.tick(DT)
	t.check(a._sprite_pose_code() >> 2 & 31 == 4 and a._sprite_pose_code() >> 7 <= 1, "then he falls from the first picture on")
	for k in 20:
		a.tick(DT)
	t.check(a._sprite_pose_code() >> 7 == int(PeopleArt.info(a.design_worn())[4][16]) - 1, "to the last")
	Fig._done(s[0])


## On the field: a blow between the two sides is told to the sparks, one among the same side is not.
static func _told(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var m := WarMoments.new().setup(d, null)
	var ours: Person = null
	var theirs: Person = null
	for sq: WarSquad in d.ours:
		for p in sq.members():
			if p.design_worn().begins_with("militia_spear"):
				ours = p
	for sq: WarSquad in d.halcyon:
		for p in sq.members():
			if p.design_worn().begins_with("crusader_footman"):
				theirs = p
	t.check(ours != null and theirs != null and ours.war_fight and theirs.war_fight, "the figures of both sides show the fight")
	if ours != null and theirs != null:
		ours._seen = true
		theirs._seen = true
		var n := m.sparks.written
		theirs.hurt(0.01, ours)
		t.check(m.sparks.written > n, "a blow between the sides is seen")
		n = m.sparks.written
		theirs._seen = false
		theirs.hurt(0.01, ours)
		t.check(m.sparks.written == n, "not one the camera does not see")
	m.teardown()
	m.free()
	CDT._done(s)


static func _volley(t) -> void:
	var arrow := WarShots.Kind.ARROW
	var bolt := WarShots.Kind.BOLT
	var from := Vector2.ZERO
	var to := Vector2(7.0, 0.0)
	t.check(WarVolley.flight(from, to, arrow) > WarVolley.flight(from, to, bolt) and WarVolley.arc(from, to, arrow, false) > 3.0 * WarVolley.arc(from, to, bolt, false), "a bolt is faster and flatter than an arrow")
	t.check(WarVolley.arc(from, to, arrow, true) < WarVolley.arc(from, to, arrow, false) and WarVolley.arc(from, Vector2(50.0, 0.0), arrow, false) == WarVolley.ARC_ARROW_MOST, "one from the wall flies lower, none higher than %d px" % int(WarVolley.ARC_ARROW_MOST))
	var shots := WarShots.new()
	var told := []
	shots.landed = func(a: Vector2, b: Vector2, kind: int) -> void: told.append([a, b, kind])
	shots.loose(from, to, bolt, 0.4)
	shots.volley.step(0.35)
	t.check(told.is_empty() and shots.volley.live() == 1, "an arrow in the air has hit nothing yet")
	shots.volley.step(0.1)
	t.check(told == [[from, to, bolt]] and shots.volley.live() == 0, "it is told once, when it comes down")
	shots.volley.step(0.5)
	t.check(told.size() == 1, "and never again")
	shots.free()


## An archer at his shooting: every arrow but the first comes down with its blow, the blows fall when they always did.
static func _shoots(t) -> void:
	var ends := []
	for shown: bool in [true, false]:
		var s := _pair(shown)
		var a: Person = s[1]
		var b: Person = s[2]
		var at := a.ground_pos
		b.free_pace(Fig.PIN)
		b.health = 100.0
		a.health = 100.0
		var shots := WarShots.new()
		var lands := []
		var clock := [0.0]
		shots.landed = func(_f: Vector2, _to: Vector2, _k: int) -> void: lands.append(clock[0])
		a.design_wanted = "militia_archer"
		a.fight_reach = 7.0
		a.fight_swing = 2.0
		a.shot_layer = shots
		a.fight(b, 30.0, 0.35, Person.FightRule.TARGET_ONLY, 8.0)
		var hits := []
		var last := b.health
		var drawn := 0
		for i in roundi(8.6 / DT):
			b.ground_pos = at + Vector2(6.0, 0.0)
			clock[0] += DT
			a.tick(DT)
			if b.health < last:
				hits.append(clock[0])
				last = b.health
			if shown:
				shots.volley.step(DT) if shots.volley != null else null
				drawn += int(a._sprite_pose_code() >> 2 & 31 == 7)
		ends.append([hits, b.health, a.ground_pos])
		if shown:
			t.check(hits.size() >= 4 and lands.size() == hits.size(), "one arrow a blow (%d blows, %d arrows)" % [hits.size(), lands.size()])
			var worst := 0.0
			for k in range(1, mini(hits.size(), lands.size())):
				worst = maxf(worst, absf(float(hits[k]) - float(lands[k])))
			t.check(worst <= 2.0 * DT + 0.001, "and it comes down when the blow falls (%.2f s apart at the most)" % worst)
			t.check(hits.size() > 0 and lands.size() > 0 and float(lands[0]) - float(hits[0]) <= WarVolley.QUICK + 2.0 * DT, "the first, with no time to loose it, flies at once")
			t.check(drawn > 20, "he is seen drawing (%d ticks)" % drawn)
			# His man is gone while an arrow is in the air: it comes down all the same.
			var n := lands.size()
			shots.loose(a.ground_pos, b.ground_pos, WarShots.Kind.ARROW, 0.4)
			b.state = DummyEnemy.State.DEAD
			shots.volley.step(0.5)
			t.check(lands.size() == n + 1, "an arrow whose man is gone goes into the ground")
		a.stop_fighting()
		a.shot_layer = null
		shots.free()
		Fig._done(s[0])
	t.check(ends[0] == ends[1], "the blows, their hour and what they take are the same either way")


## At half his health a soldier walks lame, as far as ever, and there is a spot on his cloth; nobody else has any of it.
static func _limps(t) -> void:
	var at_end := []
	for shown: bool in [true, false]:
		var s := _pair(shown)
		var a: Person = s[1]
		a.war_health = 2.0
		a.war_look = 3
		var from := a.ground_pos
		a.health = 1.1
		t.check(not a.badly_hurt(), "just over half his health he is sound")
		a.health = 1.0
		t.check(a.badly_hurt(), "at half of it he is badly hurt")
		t.check(a._soldier_frame(5, 1, 0) >> 2 & 31 == (PeopleArt.LIMP if shown else 1), "he walks lame on the field, not in a town")
		for k in 30:
			a.tick(DT)
		at_end.append([a.ground_pos - from, a.health, a.state, a.mind])
		Fig._done(s[0])
	t.check(at_end[0] == at_end[1], "lame or not, he is where he would have been")
	for kind: String in ["crusader_footman", "militia_spear", "pikeman", "crossbowman", "flagellant", "militia_archer", "zealot_brawler", "shield_veteran"]:
		var few := ""
		for k in PeopleArt.looks_of(kind):
			var info := PeopleArt.info("%s~%d" % [kind, k])
			var spots: PackedByteArray = info[17][1]
			for f in 4:
				var row: int = PeopleArt.LIMP * 4 + f
				if int(info[15][row]) != int(info[15][4 + f]):
					few += " %d: %d steps lame, %d sound;" % [k, info[15][row], info[15][4 + f]]
				var on := 0
				for n in int(info[15][row]):
					on += int(spots[(int(info[9][row]) * 8 + n) * 2] != 126)
				if on * 2 < int(info[15][row]) and kind != "shield_veteran":  # (black leather: on two of them no cloth shows from behind)
					few += " %d: a spot in %d steps only;" % [k, on]
		t.check(few == "", "every look of %s limps, and the spot stays on him%s" % [kind, few])


## A rank at half his health: the block draws its lame one by one, and only then.
static func _lame_ranks(t) -> void:
	var r := WarRanks.new()
	t.check(not r.lame, "no one in a sound block is lame")
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var sq: WarSquad = null
	for other: WarSquad in d.halcyon:
		if other.ranks != null and other.ranks.count_alive() > 4:
			sq = other
			break
	t.check(sq != null, "(a squad with ranks)")
	if sq != null:
		var i := 0
		while sq.ranks.state[i] == WarRanks.State.DEAD:
			i += 1
		var was := sq.ranks.hp[i]
		d.hurt_rank(sq, i, was * 0.25, &"fire")
		t.check(not sq.ranks.lame, "a scratch makes nobody lame")
		d.hurt_rank(sq, i, was * 0.35, &"fire")
		t.check(sq.ranks.lame and sq.ranks.hp[i] > 0.0, "half his health does")
	CDT._done(s)


static func _bleeds(t) -> void:
	var w := WarStains.new()
	w.add(Vector2(1.0, 1.0))
	w.add(Vector2(4.0, 1.0), true)
	w.add(Vector2(1.1, 1.1))
	t.check(w.count() == 2, "one stain a man, none over another")
	for k in 3:
		w.sink(func(at: Vector2) -> bool: return at.x > 3.0)
	t.check(w.count() == 1, "the ground that falls away takes its stain with it")
	for k in WarStains.CAP + 50:
		w.add(Vector2(float(k % 60) - 30.0, float(k / 60) - 8.0))
	t.check(w.count() == WarStains.CAP and w._taken.size() == WarStains.CAP, "never more than %d" % WarStains.CAP)
	w.free()
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var scars := WarScars.new().setup(d.field, d, d.crowd)
	t.check(scars.stains != null and d.crowd.remains.stirs, "the Crusade's field has stains, and fallen who stir")
	var p: Person = d.halcyon[0].members()[0]
	var n := scars.stains.count()
	d.crowd._field.kill(p, &"frenzy")
	t.check(scars.stains.count() == n + 1, "a blade leaves blood")
	p = d.halcyon[0].members()[1]
	d.crowd._field.kill(p, &"fire")
	t.check(scars.stains.count() == n + 1, "a fire leaves none")
	scars.free()
	CDT._done(s)


## About one in four of the felled props himself up once or twice; then he lies still for good. In a town nobody does.
static func _stirs(t) -> void:
	var r := Remains.new()
	r.enabled = true
	var list := []
	for k in 200:
		list.append(r.add_value(Vector2(float(k) * 0.37, float(k % 7)), "crusader_footman~%d" % (k % 10), k % 4, true, &"frenzy"))
	var burnt := r.add_value(Vector2(3.0, 3.0), "crusader_footman", 0, true, &"fire")
	r._clock += 3.0
	var up := 0
	for one in list:
		up += int(r._back(one) > 0)
	t.check(up == 0, "in a town the dead lie still")
	r.stirs = true
	var who := {}
	var most := 0
	for k in 160:
		r._clock += 0.1
		for one in list:
			var b := r._back(one)
			most = maxi(most, b)
			if b > 0:
				who[one] = true
		if burnt != null:
			most = maxi(most, 9 * int(r._back(burnt) > 0))
	t.check(who.size() > 30 and who.size() < 70, "%d of 200 felled men stir" % who.size())
	t.check(most == 2, "they prop themselves up, no more, and the burnt do not")
	up = 0
	for one in list:
		up += int(r._back(one) > 0)
	t.check(up == 0, "within %d seconds all of them lie still" % roundi(r._clock))
	r.free()


static func _still(d: CrusadeDirector) -> Array:
	var out := []
	for list: Array in [d.halcyon, d.ours]:
		for sq: WarSquad in list:
			out.append([sq.alive_count(), sq.lead(), [sq.ranks._walk_s, sq.ranks._seen_at, sq.ranks.changes, sq.ranks.cur] if sq.ranks != null else []])
	return [out, d.crowd._rng.state]


## A rider falls: about every second horse runs, never through what is shut, and off the field or away; the battle does not know of it.
static func _horses(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var strays := WarStrays.new().setup(d, null)
	d.phase = CrusadeDirector.Phase.BATTLE
	var p: Person = d.halcyon[0].members()[0]
	var was := p.ground_pos
	var before := _still(d)
	var ran := 0
	for k in 12:
		p.ground_pos = was + Vector2(float(k) * 0.5, 0.0)
		p.design_wanted = "halcyon_rider"
		strays.unhorse(p)
		ran += int(p.design_wanted != "halcyon_rider")
	p.ground_pos = was
	t.check(ran >= 2 and ran <= WarStrays.HORSES and strays.strays.size() == ran, "%d of 12 riders' horses live, at most %d at once" % [ran, WarStrays.HORSES])
	t.check(not strays.bolts(p.get_parent(), was, 0, "crusader_footman~3") and PeopleArt.plain(strays.on_foot(was)) == "crusader_footman", "who came on foot has no horse")
	p.design_wanted = "halcyon_rider_captain"
	strays.unhorse(p)
	t.check(p.design_wanted == "halcyon_rider_captain", "a captain keeps his own fall")
	var shut := 0
	var far := 0.0
	for k in roundi(40.0 / DT):
		strays.step(DT)
		for one in strays.strays:
			shut += int(one.does == WarStrays.Does.RUNS and one.gone > 0.5 and strays._blocked(d, one.at))
			far = maxf(far, one.gone)
	t.check(shut == 0 and far > 4.0, "they run %.0f units and never through what is shut" % far)
	t.check(strays.strays.is_empty(), "and all of them are gone within forty seconds")
	t.check(_still(d) == before, "nobody in the battle is any different")
	strays.free()
	CDT._done(s)


## Two helpers fetch a body that lies where nobody fights, and take it home.
static func _helpers(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var scars := WarScars.new().setup(d.field, d, d.crowd)
	var strays := WarStrays.new().setup(d, scars)
	d.phase = CrusadeDirector.Phase.BATTLE
	var gate := d.field.gate_front()
	var at := Vector2.INF
	for k in 12:
		var g := gate + Vector2(-6.0 - 0.5 * float(k), 1.0)
		if not strays._blocked(d, g) and strays._quiet(strays._fighting(d), g):
			at = g
			break
	t.check(at != Vector2.INF, "(there is quiet ground before the gate)")
	scars.lay_body(at + Vector2(0.0, 3.0), "crusader_footman", 0)
	strays._send(d, WarSquad.SIDE_OURS)
	t.check(strays.strays.is_empty(), "ours leave their dead alone")
	scars.lay_body(at, "militia_spear~2", 0)
	strays._send(d, WarSquad.SIDE_OURS)
	t.check(strays.strays.size() == 1, "a pair sets out for one of ours")
	t.check(strays.strays[0].at == WarStrays.DOOR, "from the door on his side of the gate, not out of the gate itself")
	for near: float in [1.0, -1.0]:
		t.check(not strays._blocked(d, strays._home(d, WarSquad.SIDE_OURS, Vector2(30.0, near))), "a man can stand at the door (%.0f)" % near)
	strays._send(d, WarSquad.SIDE_OURS)
	t.check(strays.strays.size() == 1, "nobody else goes for the same one")
	var n: int = scars.counts().bodies
	var bore := false
	for k in roundi(40.0 / DT):
		strays._next = {1: 99.0, 2: 99.0}
		strays.step(DT)
		for one in strays.strays:
			bore = bore or one.does == WarStrays.Does.BRINGS
	t.check(bore and strays.fetched == 1 and int(scars.counts().bodies) == n - 1, "they lift him and the ground there is empty")
	t.check(strays.strays.is_empty(), "and go home with him")
	var was: LightField = d.crowd._field.lights
	var lights := LightField.new()
	d.crowd._field.lights = lights
	lights.ambient = 0.4
	scars._light()
	t.check(is_equal_approx(d.crowd.remains.modulate.r, 0.4 * lights.tint.r) and is_equal_approx(scars._body_layer.modulate.r, WarScars.BODY_TINT.r * 0.4 * lights.tint.r), "the fallen lie in the night's light, as the living stand in it")
	d.crowd._field.lights = was
	lights.free()
	strays.free()
	scars.free()
	CDT._done(s)

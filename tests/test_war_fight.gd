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
				t.check(a._sprite_tint() == WarFight.LIGHT and WarFight.given(a._life_t - a._reel_at) > 0.0 and a._reel_way.length() > 2.0, "there is light on him and he gives way")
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

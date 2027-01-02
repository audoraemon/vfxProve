extends RefCounted
## WarSound (Crusade War Task 11) and WarEar (the battle as it is heard): every director cue plays its catalog cue once; a blow is heard when the blade is down, by what struck and what it met, the nearest
## first and never more than the gates let through; many strings are one volley; the roar grows with the men who fight; nothing sounds on a bench, there is no march loop, and the battle's dice stay where they were.

const CrusadeDirectorTest := preload("res://tests/test_crusade_director.gd")


## A stand-in for the battlefield's Sfx that writes down what it was asked to play.
class Rec extends Node:
	var played: Array = []

	func play(cue: StringName, at: Vector2, db := 0.0) -> Variant:
		played.append([cue, at, db])
		return null

	func cues_seen() -> Array:
		var out := []
		for r in played:
			if not out.has(r[0]):
				out.append(r[0])
		return out

	func count(cue: StringName) -> int:
		var n := 0
		for r in played:
			if r[0] == cue:
				n += 1
		return n


static func run(t) -> void:
	_catalog(t)
	_levels(t)
	_signals(t)
	_bench(t)
	_blows(t)
	_arrows(t)
	_crowded(t)
	_told_once(t)
	_beds(t)
	_meets(t)
	_mood(t)
	_hosts(t)
	_rare(t)
	_held(t)
	_man(t)
	_mixer(t)
	_apart(t)


static func _catalog(t) -> void:
	for kind: StringName in WarSound.CUES:
		var cue: StringName = WarSound.CUES[kind][0]
		t.check(Sfx.CATALOG.has(cue) and Sfx.paths_for(cue).size() >= (2 if kind in WarSound.TASK_11 and kind != WarSound.MARCH else 1), "%s plays the cue %s, and what sounds again has takes to vary" % [kind, cue])
		t.check(cue != &"msn_mob" and not Sfx.CATALOG[cue].get("loop", false), "%s is a one-shot, not a loop" % kind)
	for kind: StringName in WarSound.CW2:
		t.check(WarSound.CUES.has(kind) and Sfx.CATALOG.has(WarSound.CUES[kind][0]) and not Sfx.CATALOG[WarSound.CUES[kind][0]].get("loop", false), "CW2 kind %s maps to an existing one-shot cue" % kind)
	t.check(WarSound.CW2.size() == 7 and WarSound.CUES[WarSound.RIDERS_HOOVES][0] != &"msn_mob", "seven CW2 kinds; the hooves are one shot at the charge")
	for kind: StringName in [WarSound.LINE_BREAKS, WarSound.NAMED_FALLS, WarSound.COMMANDER_HORN]:
		t.check(WarSound.CUES.has(kind) and Sfx.CATALOG.has(WarSound.CUES[kind][0]) and not Sfx.CATALOG[WarSound.CUES[kind][0]].get("loop", false), "CW3 kind %s maps to an existing one-shot cue" % kind)
	for cue: StringName in WarEar.BEDS:
		t.check(bool(Sfx.CATALOG.get(cue, {}).get("loop", false)) and int(Sfx.CATALOG[cue].voices) == 1, "the bed %s is a loop of one voice" % cue)
	for cue: StringName in WarEar.MET.values() + _voices() + _rares() + [&"war_heavy", &"war_mail", &"war_scream", &"war_bow", &"war_xbow", &"war_volley", &"war_arrow_by", &"war_arrow_in", &"war_arrow_shield", &"war_arrow_man", &"war_meet", &"war_shriek", &"war_ride_by", &"war_breath", &"war_pant", &"war_heart"]:
		t.check(Sfx.CATALOG.has(cue) and not Sfx.CATALOG[cue].get("loop", false) and Sfx.paths_for(cue).size() >= 2, "%s is a one-shot with takes to vary" % cue)
	for kind: StringName in WarSound.CW4:
		t.check(WarSound.CUES.has(kind) and Sfx.CATALOG.has(WarSound.CUES[kind][0]) and not Sfx.CATALOG[WarSound.CUES[kind][0]].get("loop", false), "CW4 kind %s maps to an existing one-shot cue" % kind)
	for kind: StringName in WarSound.CW4_ENGINES:
		t.check(WarSound.CUES.has(kind) and Sfx.CATALOG.has(WarSound.CUES[kind][0]) and not Sfx.CATALOG[WarSound.CUES[kind][0]].get("loop", false), "CW4 engine kind %s maps to an existing one-shot cue" % kind)
	t.check(WarSound.CW4_ENGINES.size() == 3 and not WarSound.CUES.has(&"roll") and not WarSound.CUES.has(&"engine_roll"), "three engine cues (ratchet, arm slam, ramp thud) and no rolling sound")
	t.check(WarSound.CUES.size() == 35 and not Sfx.CATALOG.has(&"war_march") and not Sfx.CATALOG.has(&"march_drum"), "35 cues (26 and three each for the works, the bridge and the engines), no march sound")


static func _voices() -> Array:
	var out := []
	for kind: StringName in WarEar.VOICES:
		out.append_array(WarEar.VOICES[kind])
	return out


static func _rares() -> Array:
	var out := []
	for part: WarTale.Part in WarTale.RARE:
		out.append_array(WarTale.RARE[part].keys())
	return out


static func _levels(t) -> void:
	t.check(WarEar.roar_of(0) == 0.0 and WarEar.roar_of(WarEar.ROAR_FROM - 1) == 0.0, "no roar under %d at the blade" % WarEar.ROAR_FROM)
	t.check(WarEar.roar_of(10) < WarEar.roar_of(40) and WarEar.roar_of(40) < WarEar.roar_of(WarEar.ROAR_FULL) and WarEar.roar_of(900) == 1.0, "the roar grows with the men who fight, and has an end")
	t.check(WarEar.zoom_db(0.6) < WarEar.zoom_db(1.2) and WarEar.zoom_db(1.2) < WarEar.zoom_db(2.0) and WarEar.zoom_db(9.0) == WarEar.ZOOM_MOST, "single blows are louder from near")
	t.check(WarEar.bed_db(&"war_fray", 1.0, 0.6) < WarEar.bed_db(&"war_fray", 1.0, 1.8) and WarEar.bed_db(&"war_roar", 1.0, 1.0) - WarEar.bed_db(&"war_roar", 1.0, 1.5) > 3.0 and WarEar.bed_db(&"war_roar", 1.0, 0.6) > WarEar.bed_db(&"war_roar", 1.0, 1.8), "from afar the roar, from near the fray")
	t.check(WarEar.bed_db(&"war_roar", 0.25, 1.0) < WarEar.bed_db(&"war_roar", 1.0, 1.0) - 6.0, "a small fight is a small roar")


static func _signals(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var rec := Rec.new()
	var ctx := FxContext.new()
	ctx.sfx = rec
	var snd := WarSound.new().setup(d, ctx)
	for kind: StringName in WarSound.CUES:
		d.cue.emit(kind, Vector2(5, 5))
		t.check(rec.count(WarSound.CUES[kind][0]) >= 1, "the %s cue plays its sound" % kind)
	for cue: StringName in rec.cues_seen():
		var shared := 0  # kinds that map to the same catalog cue (the horn: the waves, the knights, the riders and the herald; the chant: ring and pulse)
		for k: StringName in WarSound.CUES:
			if WarSound.CUES[k][0] == cue:
				shared += 1
		t.check(rec.count(cue) == shared, "the cue %s sounds once for each of its %d kinds" % [cue, shared])
	t.check(rec.played.size() == WarSound.CUES.size(), "each signal made exactly one sound (%d)" % rec.played.size())
	for r in rec.played:
		if r[0] == &"msn_chant":
			t.check(float(r[2]) < 0.0, "a priest's chant is quiet")
		if r[0] == &"msn_chant" or r[0] == &"war_ram":
			t.check(r[1] == Vector2(5, 5), "%s sounds where it happens" % r[0])
	rec.played.clear()
	d.cue.emit(&"no_such_kind", Vector2(1, 1))
	d.cue.emit(WarSound.RAM, Vector2.INF)
	t.check(rec.played.is_empty(), "an unknown kind or a moment with no place plays nothing")
	# The director's own moments reach it: the march at the start (before the node listened), a gate blow, a win.
	d._on_gate_struck(5)
	t.check(rec.count(&"war_ram") == 1, "a ram blow on the gate is heard once")
	d._end(CrusadeDirector.Phase.WON, "broken")
	t.check(rec.count(&"war_win") == 1, "the win cheers once")
	snd.free()
	rec.free()
	CrusadeDirectorTest._done(s)


static func _bench(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var rec := Rec.new()
	var ctx := FxContext.new()
	ctx.sfx = rec
	var snd := WarSound.new().setup(d, ctx)
	d.bench()
	d.cue.emit(WarSound.MARCH, Vector2(5, 5))
	snd.ear.view = [Vector2.ZERO, 800.0, 1.2]
	snd.ear.blow(Vector2.ZERO, WarFight.Arm.BLADE, WarFight.Hit.STEEL)
	snd.ear.step(5.0)
	t.check(rec.played.is_empty(), "no cue and no blow on a bench")
	snd.free()
	rec.free()
	CrusadeDirectorTest._done(s)


## A battle and its ear, the camera over `at` (a ground point).
static func _listen(at: Vector2, zoom := 1.2) -> Dictionary:
	var s := CrusadeDirectorTest._world(1)
	var rec := Rec.new()
	var ctx := FxContext.new()
	ctx.sfx = rec
	var snd := WarSound.new().setup(s.d, ctx)
	snd.ear.view = [Iso.ground_to_screen(at), 800.0, zoom]
	return {"s": s, "d": s.d, "rec": rec, "snd": snd, "ear": snd.ear}


static func _still(w: Dictionary) -> void:
	w.snd.free()
	w.rec.free()
	CrusadeDirectorTest._done(w.s)


static func _blows(t) -> void:
	var w := _listen(Vector2.ZERO)
	var ear: WarEar = w.ear
	var rec: Rec = w.rec
	ear.blow(Vector2(1, 0), WarFight.Arm.BLADE, WarFight.Hit.STEEL)
	ear.step(WarFight.BLADE_DOWN - WarEar.LEAD - 0.03)
	t.check(rec.played.is_empty(), "the blade is still up: nothing is heard")
	ear.step(0.05)
	t.check(rec.count(&"war_steel") + rec.count(&"war_mail") == 1, "the swing begins so long before the blade is down that steel rings with it")
	for row: Array in [[WarFight.Arm.HEAVY, WarFight.Hit.STEEL, &"war_heavy"], [WarFight.Arm.POINT, WarFight.Hit.WOOD, &"war_board"], [WarFight.Arm.BLADE, WarFight.Hit.CLOTH, &"war_body"]]:
		ear.step(1.0)
		rec.played.clear()
		ear.blow(Vector2.ZERO, row[0], row[1])
		ear.step(0.4)
		t.check(rec.count(row[2]) + (rec.count(&"war_mail") if row[1] == WarFight.Hit.CLOTH else 0) == 1, "what met it is heard: %s" % row[2])
	rec.played.clear()
	ear.step(1.0)
	ear.blow(Vector2(6, 0), WarFight.Arm.BLADE, WarFight.Hit.STEEL)
	ear.blow(Vector2(1, 1), WarFight.Arm.BLADE, WarFight.Hit.WOOD)
	ear.step(0.4)
	t.check(rec.count(&"war_board") == 1 and rec.count(&"war_steel") + rec.count(&"war_mail") == 0, "of two at once the nearest is heard")
	rec.played.clear()
	ear.blow(Vector2(90, 0), WarFight.Arm.BLADE, WarFight.Hit.STEEL)
	ear.blow(Vector2.ZERO, WarFight.Arm.NONE, WarFight.Hit.STEEL)
	ear.step(0.4)
	t.check(rec.played.is_empty(), "nothing single from beyond the screen, and nothing of an empty hand")
	ear.view[2] = 0.4
	ear.blow(Vector2.ZERO, WarFight.Arm.BLADE, WarFight.Hit.STEEL)
	ear.step(0.4)
	t.check(rec.played.is_empty(), "from far above there are no single blows")
	# One who falls to a blade cries out; whom a power kills has the power's sound.
	ear.view[2] = 1.2
	var p: Person = (w.d as CrusadeDirector).ours[0].members()[0]
	ear.view[0] = Iso.ground_to_screen(p.ground_pos)
	w.snd._on_killed(p, &"fire")
	ear.step(0.5)
	t.check(rec.count(&"war_fall") + rec.count(&"war_scream") == 0, "a power's dead are the power's to tell")
	w.snd._on_killed(p, &"frenzy")
	ear.step(0.5)
	t.check(rec.count(&"war_fall") + rec.count(&"war_scream") == 1, "a man who falls to a blade is heard")
	_still(w)


static func _arrows(t) -> void:
	var w := _listen(Vector2.ZERO)
	var ear: WarEar = w.ear
	var rec: Rec = w.rec
	(w.d as CrusadeDirector).shots.loose(Vector2(1, 0), Vector2(5, 0), WarShots.Kind.BOLT, 0.2)
	ear.step(0.02)
	t.check(rec.count(&"war_xbow") == 1 and rec.count(&"war_bow") == 0, "a crossbow is heard as it looses")
	ear.step(2.0)
	rec.played.clear()
	for i in 20:
		ear.loosed(Vector2(0.2 * i, 0), Vector2(0.2 * i, 9), false, 0.3)
	for i in 30:
		ear.step(0.02)
	t.check(rec.count(&"war_volley") == 1 and rec.count(&"war_bow") <= 3, "twenty strings at once are one volley (%d single bows)" % rec.count(&"war_bow"))
	rec.played.clear()
	for i in 20:
		ear.arrow_in(Vector2(0, 0.2 * i))
	ear.step(0.05)
	t.check(rec.count(&"war_arrow_in") == 1, "and where they come down at once, one is heard")
	ear.step(1.0)
	for row: Array in [[WarFight.Hit.CLOTH, &"war_arrow_man"], [WarFight.Hit.STEEL, &"war_arrow_shield"], [WarFight.Hit.WOOD, &"war_arrow_shield"]]:
		rec.played.clear()
		ear.arrow_in(Vector2(1, 1))
		ear.arrow_met(Vector2(1, 1), row[0], WarSquad.SIDE_OURS)
		ear.step(0.01)
		ear.step(0.05)
		t.check(rec.count(row[1]) == 1 and rec.count(&"war_arrow_in") == 0, "an arrow that finds a man is %s, and not the ground" % row[1])
		for i in 30:
			ear.step(0.03)
	_still(w)


## Two hundred figures fighting for a minute: no more single sounds than the gates let through, nowhere near the mixer's pool, and the battle's own dice untouched.
static func _crowded(t) -> void:
	var w := _listen(Vector2.ZERO)
	var d: CrusadeDirector = w.d
	var ear: WarEar = w.ear
	var rec: Rec = w.rec
	var n := 0
	var here := 0  # (a squad that is not on the field yet is not heard)
	for list: Array[WarSquad] in [d.halcyon, d.ours]:
		for sq in list:
			for p in sq.members():
				n += 1
				here += int(not sq.offstage)
				p.mind = Person.Mind.FIGHT
	t.check(n >= 100, "the muster holds a real host (%d figures)" % n)
	var e := d.engaged()
	t.check(int(e.n) == n and e.at != Vector2.INF, "every fighting figure is counted (%d)" % int(e.n))
	var dice := d.crowd._rng.state
	var spots := RandomNumberGenerator.new()
	spots.seed = 5
	seed(99)
	var before := randi()
	seed(99)
	for i in 3600:
		for k in 3:
			ear.blow(Vector2(spots.randf_range(-6, 6), spots.randf_range(-6, 6)), (1 + i % 3) as WarFight.Arm, (i + k) % 3 as WarFight.Hit)
		ear.step(1.0 / 60.0)
	t.check(randi() == before and d.crowd._rng.state == dice, "it listens with random numbers of its own")
	var blows := rec.count(&"war_steel") + rec.count(&"war_heavy") + rec.count(&"war_board") + rec.count(&"war_body") + rec.count(&"war_mail")
	t.check(blows >= 160 and blows <= 330, "ten thousand blows in a minute: %d are heard, three to five a second, so that each stands alone" % blows)
	var men := rec.count(&"war_effort") + rec.count(&"war_hurt") + rec.count(&"war_effort_host") + rec.count(&"war_hurt_host")
	t.check(men >= 30 and men <= 86, "and a man's voice every half second at most (%d)" % men)
	t.check(ear.fighting == here and here >= 50 and ear.middle != Vector2.INF, "all who fight on the field were seen, squad by squad (%d of %d)" % [ear.fighting, here])
	_still(w)


## The town's own voices (a spear's thrust, a grunt and mail) leave the blows and the dead of the two hosts to the battle, and keep everything else.
static func _told_once(t) -> void:
	var w := _listen(Vector2.ZERO)
	var d: CrusadeDirector = w.d
	var rec: Rec = w.rec
	var was: Node = d.crowd.sfx
	d.crowd.sfx = rec
	var a: Person = d.ours[0].members()[0]
	var b: Person = d.halcyon[0].members()[0]
	t.check(a.war_fight and b.war_fight, "both hosts fight the new way")
	d.crowd._on_struck(a, b)
	d.crowd._voice_death(a, &"frenzy")
	t.check(rec.played.is_empty(), "a blow and a death by the blade are the battle's to tell, and are not told twice (%s)" % [rec.cues_seen()])
	d.crowd._voice_death(a, &"fire")
	t.check(rec.played.size() == 1, "whom a power kills still cries out")
	a.war_fight = false
	d.crowd._on_struck(a, b)
	t.check(rec.played.size() == 2, "and a blow on someone of the town is the town's")
	d.crowd.sfx = was
	_still(w)


static func _beds(t) -> void:
	var w := _listen(Vector2.ZERO)
	var d: CrusadeDirector = w.d
	var ear: WarEar = w.ear
	for i in 400:
		ear.step(0.05)
	t.check(ear.heard_of(&"war_field").x > 0.9 and ear.heard_of(&"war_roar").y == 0.0, "before the fight: the open field's wind and no roar")
	t.check(ear.heard_of(&"war_host").y > 0.1, "and the host in its harness (%.2f)" % ear.heard_of(&"war_host").y)
	for list: Array[WarSquad] in [d.halcyon, d.ours]:
		for sq in list:
			for p in sq.members():
				p.mind = Person.Mind.FIGHT
	for i in 60:
		ear.step(0.01)
	var rising := ear.heard_of(&"war_roar")
	t.check(rising.x < 0.5 and rising.y == 1.0, "the roar swells, it does not jump")
	for i in 400:
		ear.step(0.05)
	t.check(ear.heard_of(&"war_roar").x == 1.0 and ear.heard_of(&"war_field").x < 0.5, "and drowns the wind")
	# The tower's wheels, as long as it rolls.
	t.check(ear.heard_of(&"war_tower_roll").y == 0.0, "no wheels while nothing rolls")
	d.benching = true
	ear.step(0.1)
	t.check(ear.heard_of(&"war_roar") == Vector2.ZERO, "a bench silences it")
	_still(w)


static func _meets(t) -> void:
	var w := _listen(Vector2.ZERO)
	var d: CrusadeDirector = w.d
	var ear: WarEar = w.ear
	var rec: Rec = w.rec
	for i in 300:
		ear.step(0.05)
	t.check(rec.count(&"war_meet") == 0 and rec.count(&"war_cry") == 0, "no cry before the lines meet")
	for sq in d.halcyon:
		for p in sq.members():
			p.mind = Person.Mind.FIGHT
	for i in 300:
		ear.step(0.05)
	t.check(rec.count(&"war_meet") == 1 and rec.count(&"war_cry") == 1 and rec.count(&"war_cry_host") == 1, "the lines meet: one crash, and one cry of each host")
	_still(w)


static func _mood(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	t.check(d.music_mood() == &"", "no chase music before the Champion rides")
	d._stage["champion"] = true
	t.check(d.music_mood() == &"chase", "the chase stems play while the Champion rides")
	d.phase = CrusadeDirector.Phase.WON
	t.check(d.music_mood() == &"", "and stop with the battle")
	d.phase = CrusadeDirector.Phase.BATTLE
	CrusadeDirectorTest._done(s)


## Each host has its own voices, and nobody screams twice within nine seconds.
static func _hosts(t) -> void:
	var w := _listen(Vector2.ZERO)
	var ear: WarEar = w.ear
	var rec: Rec = w.rec
	for i in 400:
		ear.blow(Vector2.ZERO, WarFight.Arm.BLADE, WarFight.Hit.STEEL, WarSquad.SIDE_HALCYON, WarSquad.SIDE_OURS)
		ear.step(0.05)
	t.check(rec.count(&"war_effort_host") > 0 and rec.count(&"war_hurt") > 0, "Halcyon strikes with its own voice, and ours cry out")
	t.check(rec.count(&"war_effort") == 0 and rec.count(&"war_hurt_host") == 0, "and not the other way about")
	rec.played.clear()
	for i in 1200:
		ear.fell(Vector2.ZERO, WarSquad.SIDE_HALCYON)
		ear.step(0.05)
	t.check(rec.count(&"war_fall_host") > 20 and rec.count(&"war_fall") == 0, "the fallen have their host's voice (%d)" % rec.count(&"war_fall_host"))
	t.check(rec.count(&"war_scream") >= 2 and rec.count(&"war_scream") <= 7, "a minute of falling men: screams stay rare (%d)" % rec.count(&"war_scream"))
	t.check(rec.count(&"war_dying") >= 1 and rec.count(&"war_dying") <= 5, "and so does a dying breath (%d)" % rec.count(&"war_dying"))
	rec.played.clear()
	for i in 600:
		ear.blow(Vector2.ZERO, WarFight.Arm.BLADE, WarFight.Hit.STEEL, WarSquad.SIDE_OURS, WarSquad.SIDE_HALCYON, true)
		ear.step(0.05)
	t.check(rec.count(&"war_shriek") >= 1 and rec.count(&"war_shriek") <= 5, "a horse is heard when it is struck, now and then (%d)" % rec.count(&"war_shriek"))
	_still(w)


## The wait has its small sounds, and the field its own when it is over.
static func _rare(t) -> void:
	var w := _listen(Vector2.ZERO)
	var d: CrusadeDirector = w.d
	var ear: WarEar = w.ear
	var rec: Rec = w.rec
	ear.step(0.05)
	for i in 100:
		ear.step(0.05)
	ear.view[0] = Iso.ground_to_screen(ear._host_at)
	for i in 1200:
		ear.step(0.05)
	t.check(ear.tale.part == WarTale.Part.WAITING, "nobody fights: the wait")
	t.check(rec.count(&"war_gear") >= 8 and rec.count(&"war_cough") >= 1 and rec.count(&"war_prayer") >= 1, "harness, a cough, a prayer (%s)" % [rec.cues_seen()])
	t.check(rec.count(&"war_raven") == 0 and rec.count(&"war_scream") == 0, "and nothing of the dead")
	rec.played.clear()
	ear._dead_at = ear._host_at
	d.phase = CrusadeDirector.Phase.WON
	for i in 120:
		ear.step(0.05)  # (the cheer goes first)
	rec.played.clear()
	for i in 1200:
		ear.step(0.05)
	t.check(ear.tale.part == WarTale.Part.SILENCE and ear.heard_of(&"war_after").x > 0.9, "it is over: the quiet")
	t.check(rec.count(&"war_raven") >= 2 and rec.count(&"war_dying") >= 1 and rec.count(&"war_gear") == 0, "ravens, and who still lies there (%s)" % [rec.cues_seen()])
	d.phase = CrusadeDirector.Phase.BATTLE
	_still(w)


static func _held(t) -> void:
	t.check(WarEar.gap_between(PackedVector2Array([Vector2.ZERO, Vector2(9, 0)]), PackedVector2Array([Vector2(12, 0), Vector2(0, 40)])) == 3.0, "the gap between two lines is that of their nearest")
	t.check(WarEar.gap_between(PackedVector2Array(), PackedVector2Array([Vector2.ZERO])) == INF, "and there is none to an empty field")
	var w := _listen(Vector2.ZERO)
	var ear: WarEar = w.ear
	var d: CrusadeDirector = w.d
	ear._begin_look()
	var sides := [0, 0]
	for list: Array[WarSquad] in [d.halcyon, d.ours]:
		for sq in list:
			ear._look_at(sq)
			if not sq.offstage and not sq.members().is_empty():
				sides[0 if sq.side == WarSquad.SIDE_OURS else 1] += 1
	t.check(ear._look.ours.size() == sides[0] and ear._look.theirs.size() == sides[1] and sides[0] > 0 and sides[1] > 0, "every squad on the field is seen on its own side (%s)" % [sides])
	_still(w)


## The man beside the camera: his breath from near, none when everybody holds it, and dull ears that open again.
static func _man(t) -> void:
	var was := Settings.live_moments
	Settings.live_moments = true
	var man := WarMan.new().setup(false)
	for i in 400:
		man.step(0.05, 0.2, false, true, 0.7)
	t.check(man.played.is_empty(), "from above nobody breathes")
	for i in 400:
		man.step(0.05, 0.2, false, true, 1.4)
	var calm := man.played.count(&"war_breath")
	t.check(calm >= 4 and calm <= 7 and man.played.count(&"war_pant") == 0 and man.played.count(&"war_heart") == 0, "near and calm: a slow breath, no heart (%d in 20 s)" % calm)
	man.played.clear()
	for i in 60:
		man.step(0.05, 1.0, true, true, 1.4)
	t.check(man.played.count(&"war_breath") + man.played.count(&"war_pant") <= 1 and man.played.count(&"war_heart") >= 3, "the lines are about to meet: no breath, and his heart (%s)" % [man.played])
	man.played.clear()
	for i in 200:
		man.step(0.05, 1.0, false, true, 1.4)
	t.check(man.played.count(&"war_heart") == 0, "and there nobody hears his heart")
	t.check(man.played.count(&"war_pant") >= 6, "in the fight he pants (%d in 10 s)" % man.played.count(&"war_pant"))
	man.played.clear()
	for i in 100:
		man.step(0.05, 0.8, false, true, 1.4, true)
	t.check(man.played.count(&"war_heart") >= 6, "they come nearer: he hears it before they meet (%d in 5 s)" % man.played.count(&"war_heart"))
	var bus := AudioServer.get_bus_index(WarMan.BUS)
	t.check(not man.stunned(0.9, 1.4) and not man.stunned(0.1, 0.7), "a stone far off, or seen from above, leaves his ears alone")
	t.check(man.stunned(0.1, 1.4) and AudioServer.is_bus_effect_enabled(bus, 0) and AudioServer.get_bus_volume_db(bus) < -6.0, "one beside him does not")
	for i in 80:
		man.step(0.05, 1.0, false, true, 1.4)
	t.check(man.ears == 0.0 and not AudioServer.is_bus_effect_enabled(bus, 0) and AudioServer.get_bus_volume_db(bus) == 0.0, "after three seconds the world is back, all of it")
	t.check(not man.stunned(0.1, 1.4), "and the next stone so soon is only a stone")
	for i in 400:
		man.step(0.05, 1.0, false, true, 1.4)
	t.check(man.stunned(0.1, 1.4), "twenty seconds later it may be again")
	man.hush()
	t.check(AudioServer.get_bus_volume_db(bus) == 0.0 and not AudioServer.is_bus_effect_enabled(bus, 0), "hushed, his ears are open")
	Settings.live_moments = false
	for i in 500:
		man.step(0.05, 1.0, false, true, 1.4)
	t.check(not man.stunned(0.0, 1.4), "no dull ears without Great moments")
	t.check(WarMan.cut_at(1.0) < 700.0 and WarMan.cut_at(0.0) > 19000.0 and WarMan.cut_at(0.5) < 5000.0, "the world opens slowly at first")
	Settings.live_moments = was
	man.free()


## Near over beds: the beds' bus gives way to what the near bus plays, so the near bus is mixed first (a higher index).
static func _mixer(t) -> void:
	var war := AudioServer.get_bus_index(WarMan.BUS)
	var bed := AudioServer.get_bus_index(WarEar.BUS_BED)
	var near := AudioServer.get_bus_index(&"WarNear")
	t.check(war > 0 and bed > war and near > bed, "three buses in order: War, WarBed, WarNear")
	t.check(AudioServer.get_bus_send(war) == Sfx.BUS and AudioServer.get_bus_send(bed) == WarMan.BUS and AudioServer.get_bus_send(near) == WarMan.BUS, "all under the Sounds slider")
	var gives := false
	for k in AudioServer.get_bus_effect_count(bed):
		var fx := AudioServer.get_bus_effect(bed, k) as AudioEffectCompressor
		gives = gives or (fx != null and fx.sidechain == &"WarNear")
	t.check(gives, "the beds listen to what is near")
	for cue: StringName in [&"war_steel", &"war_effort", &"war_scream", &"war_gear"]:
		t.check(Sfx.CATALOG[cue].get("near", &"") == &"WarNear", "%s keeps its edge" % cue)


static func _apart(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	Sfx._recent.erase(&"war_scream")
	var last: Array[int] = []
	var twice := false
	for i in 60:
		var k := Sfx._rested(&"war_scream", 7, 4, rng)
		twice = twice or last.slice(-4).has(k)
		last.append(k)
	t.check(not twice, "no scream is heard again within four")
	var seen := {}
	for k in last:
		seen[k] = true
	t.check(seen.size() == 7, "and all of them are heard")
	t.check(Sfx._rested(&"war_x", 1, 4, rng) == 0, "one take alone is always that one")
	Sfx._recent.erase(&"war_x")

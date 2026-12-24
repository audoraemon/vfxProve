extends RefCounted
## WarSound (Crusade War Task 11): every director cue plays its catalog cue once, the melee bed is one voice that grows with the fighting
## and stays far under the mixer's pool with 200 figures, nothing sounds on a bench, no new sound file, and no march loop.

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
	_bed(t)
	_signals(t)
	_bench(t)
	_crowded(t)
	_mood(t)


static func _catalog(t) -> void:
	for kind: StringName in WarSound.CUES:
		var cue: StringName = WarSound.CUES[kind][0]
		t.check(Sfx.CATALOG.has(cue) and Sfx.paths_for(cue).size() >= (2 if kind in WarSound.TASK_11 else 1), "%s plays the existing cue %s" % [kind, cue])
		t.check(cue != &"msn_mob" and not Sfx.CATALOG[cue].get("loop", false), "%s is a one-shot, not a loop" % kind)
	for kind: StringName in WarSound.CW2:
		t.check(WarSound.CUES.has(kind) and Sfx.CATALOG.has(WarSound.CUES[kind][0]) and not Sfx.CATALOG[WarSound.CUES[kind][0]].get("loop", false), "CW2 kind %s maps to an existing one-shot cue" % kind)
	t.check(WarSound.CW2.size() == 7 and WarSound.CUES[WarSound.RIDERS_HOOVES][0] != &"msn_mob", "seven CW2 kinds; the hooves are one shot at the charge")
	for kind: StringName in [WarSound.LINE_BREAKS, WarSound.NAMED_FALLS, WarSound.COMMANDER_HORN]:
		t.check(WarSound.CUES.has(kind) and Sfx.CATALOG.has(WarSound.CUES[kind][0]) and not Sfx.CATALOG[WarSound.CUES[kind][0]].get("loop", false), "CW3 kind %s maps to an existing one-shot cue" % kind)
	t.check(Sfx.CATALOG.has(WarSound.MOB) and int(Sfx.CATALOG[WarSound.MOB].voices) == 1, "the melee bed is a one-voice cue")
	for kind: StringName in WarSound.CW4:
		t.check(WarSound.CUES.has(kind) and Sfx.CATALOG.has(WarSound.CUES[kind][0]) and not Sfx.CATALOG[WarSound.CUES[kind][0]].get("loop", false), "CW4 kind %s maps to an existing one-shot cue" % kind)
	for kind: StringName in WarSound.CW4_ENGINES:
		t.check(WarSound.CUES.has(kind) and Sfx.CATALOG.has(WarSound.CUES[kind][0]) and not Sfx.CATALOG[WarSound.CUES[kind][0]].get("loop", false), "CW4 engine kind %s maps to an existing one-shot cue" % kind)
	t.check(WarSound.CW4_ENGINES.size() == 3 and not WarSound.CUES.has(&"roll") and not WarSound.CUES.has(&"engine_roll"), "three engine cues (ratchet, arm slam, ramp thud) and no rolling sound")
	t.check(WarSound.CUES.size() == 35 and not Sfx.CATALOG.has(&"war_march") and not Sfx.CATALOG.has(&"march_drum"), "35 cues (26 and three each for the works, the bridge and the engines), no march sound")


static func _bed(t) -> void:
	t.check(WarSound.bed(0).is_empty() and WarSound.bed(WarSound.MOB_MIN - 1).is_empty(), "no bed under %d engaged" % WarSound.MOB_MIN)
	var few := WarSound.bed(WarSound.MOB_MIN)
	var many := WarSound.bed(WarSound.MOB_FULL)
	var over := WarSound.bed(500)
	t.check(float(many[1]) > float(few[1]) and float(many[0]) < float(few[0]), "more fighters: louder and more often")
	t.check(over == many, "the bed stops growing at %d engaged" % WarSound.MOB_FULL)
	t.check(float(many[0]) >= 1.0, "even the full bed lets a take ring out (%.1f s apart)" % float(many[0]))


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
		var shared := 0  # kinds that map to the same catalog cue (the horn: wave and herald; the chant: ring and pulse; the fanfare: march and Champion)
		for k: StringName in WarSound.CUES:
			if WarSound.CUES[k][0] == cue:
				shared += 1
		t.check(rec.count(cue) == shared, "the cue %s sounds once for each of its %d kinds" % [cue, shared])
	t.check(rec.played.size() == WarSound.CUES.size(), "each signal made exactly one sound (%d)" % rec.played.size())
	for r in rec.played:
		if r[0] == &"msn_chant":
			t.check(float(r[2]) < 0.0, "a priest's chant is quiet")
		if r[0] == &"msn_chant" or r[0] == &"msn_knock":
			t.check(r[1] == Vector2(5, 5), "%s sounds where it happens" % r[0])
	rec.played.clear()
	d.cue.emit(&"no_such_kind", Vector2(1, 1))
	d.cue.emit(WarSound.RAM, Vector2.INF)
	t.check(rec.played.is_empty(), "an unknown kind or a moment with no place plays nothing")
	# The director's own moments reach it: the march at the start (before the node listened), a gate blow, a win.
	d._on_gate_struck(5)
	t.check(rec.count(&"msn_knock") == 1, "a ram blow on the gate knocks once")
	d._end(CrusadeDirector.Phase.WON, "broken")
	t.check(rec.count(&"msn_cheer") == 1, "the win cheers once")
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
	snd._process(5.0)
	t.check(rec.played.is_empty(), "no cue on a bench")
	snd.free()
	rec.free()
	CrusadeDirectorTest._done(s)


## Two hundred figures fighting for a minute: the bed is one voice, a take every few seconds, nowhere near the mixer's pool.
static func _crowded(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var rec := Rec.new()
	var ctx := FxContext.new()
	ctx.sfx = rec
	var snd := WarSound.new().setup(d, ctx)
	var n := 0
	for list: Array[WarSquad] in [d.halcyon, d.ours]:
		for sq in list:
			n += sq.members().size()
	t.check(n >= 100, "the muster holds a real host (%d figures)" % n)
	for list: Array[WarSquad] in [d.halcyon, d.ours]:
		for sq in list:
			for p in sq.members():
				p.mind = Person.Mind.FIGHT
	var e := d.engaged()
	t.check(int(e.n) == n and e.at != Vector2.INF, "every fighting figure is counted (%d)" % int(e.n))
	for i in 600:
		snd._process(0.1)
	var mobs := rec.count(WarSound.MOB)
	t.check(mobs >= 12 and mobs <= 45, "one bed voice over a minute, not one per figure (%d takes for %d figures)" % [mobs, n])
	t.check(rec.played.size() == mobs, "nothing else sounded")
	t.check(mobs * 1.0 < Sfx.POOL_SIZE * 2, "far under the mixer's cap")
	snd.free()
	rec.free()
	CrusadeDirectorTest._done(s)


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

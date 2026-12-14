extends RefCounted
## WarSanctum (Crusade War Task 6): the priest's chant, the ring's place and life, a cast refused before payment, a power's death spared
## inside and not outside, the priest killable, melee unspared, the ring lifting with its priest, healing inside.

const SQ := preload("res://tests/test_war_squad.gd")
const RAM := preload("res://tests/test_war_ram.gd")
const DT := SQ.DT


static func _priest_world(first_in := 1.0) -> Dictionary:
	var s := SQ._world()
	var priest := SQ._melee("H6", "war_priest", 1, "priest")
	priest.stats.blow = 0.0
	priest.stats.health = 1.0
	var sq := SQ._squad(s, WarSquad.SIDE_HALCYON, [priest, SQ._melee("H1", "crusader_footman", 8)], Vector2(-20.0, -20.0), 0)
	sq.order(WarSquad.Order.HOLD, Vector2(-18.0, -20.0))
	var sanctum := WarSanctum.new()
	sanctum.add_priest(sq.priest, sq, first_in)
	for p in sq.members():
		if p != sq.priest:
			sanctum.protect(p)
	s["sanctum"] = sanctum
	s["squad"] = sq
	return s


static func _go(s: Dictionary, seconds: float) -> void:
	var sanctum: WarSanctum = s.sanctum
	SQ._run(s, seconds, func() -> void: sanctum.step(DT))


static func run(t) -> void:
	_chant_and_ring(t)
	_refusal(t)
	_spares(t)
	_lift_with_priest(t)
	_heal(t)


static func _chant_and_ring(t) -> void:
	var s := _priest_world(1.0)
	var sanctum: WarSanctum = s.sanctum
	var sq: WarSquad = s.squad
	var priest := sq.priest
	_go(s, 0.5)
	t.check(sanctum.chant_left(priest) == 0.0 and sanctum.rings().is_empty(), "he walks with his squad before the chant")
	_go(s, 1.0)
	t.check(sanctum.chant_left(priest) > 3.5 and sanctum.chant_left(priest) <= WarSanctum.CHANT_SECONDS and ceili(sanctum.chant_left(priest)) <= 5,
		"he stops and chants for %d s (%.1f left)" % [WarSanctum.CHANT_SECONDS, sanctum.chant_left(priest)])
	var stood := priest.ground_pos
	_go(s, 2.0)
	t.check(priest.ground_pos.distance_to(stood) < 0.05 and sanctum.rings().is_empty(), "he does not move while he chants, and no ring yet")
	_go(s, 2.6)
	var rings := sanctum.rings()
	t.check(rings.size() == 1 and sanctum.chant_left(priest) == 0.0, "the chant ends in one ring")
	if rings.size() == 1:
		var ahead := priest.ground_pos + sq.facing.normalized() * WarSanctum.RING_AHEAD
		t.check((rings[0].at as Vector2).distance_to(ahead) < 0.3 and is_equal_approx(float(rings[0].r), 4.0) and float(rings[0].left) > 24.0,
			"a ring of 4.0 lies 3.0 in front of him (the way his squad faces) for 25 s")
		t.check(sanctum.in_ring(rings[0].at) and not sanctum.in_ring(rings[0].at + Vector2(4.5, 0.0)), "inside and outside its edge")
	_go(s, 26.0)
	t.check(sanctum.rings().is_empty() or sanctum.chant_left(priest) > 0.0, "the ring does not outlast RING_SECONDS")
	t.check(sanctum.rings().size() <= 1, "no more than one at a time from one priest")
	SQ._done(s)


## A cast aimed into a ring is refused before anything is paid and starts no cooldown; one aimed at the priest, or outside, is not.
static func _refusal(t) -> void:
	var s := _priest_world(0.2)
	var sanctum: WarSanctum = s.sanctum
	var sq: WarSquad = s.squad
	_go(s, 6.0)
	var ring: Dictionary = sanctum.rings()[0]
	var dir := RAM.RamDir.new()
	dir.crowd = s.crowd
	dir.sanctum = sanctum
	var rules := Rules.new().setup(PackedStringArray(["smite", "ember"]), null, s.env, s.field, s.crowd, s.town)
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	rules.director = dir
	var refused: Array[String] = []
	rules.cast_refused.connect(func(_slot: int, reason: String) -> void: refused.append(reason))
	t.check(sanctum.refusal(ring.at) == WarSanctum.WORDS, "a point in the ring is refused with its words")
	var cd := rules.cooldown_left(0)
	t.check(rules.cast(0, ring.at, {}) == null and refused == ["ground"] and rules.cooldown_left(0) == cd and dir.refused_words(0, "ground") == "SANCTIFIED GROUND - STRIKE ITS PRIEST",
		"a cast into Sanctified Ground is refused before payment, no cooldown (%s)" % str(refused))
	t.check(sanctum.refusal(ring.at + Vector2(6.0, 0.0)) == "", "a cast outside is not refused")
	t.check(sanctum.at_priest(sq.priest.ground_pos) and sanctum.refusal(sq.priest.ground_pos) == "", "a cast aimed at the priest is never refused, ring or not")
	rules.cast(0, ring.at + Vector2(6.0, 0.0), {})
	t.check(rules.cooldown_left(0) > 0.0 and refused == ["ground"], "outside, the cast goes and its cooldown starts")
	rules.free()
	SQ._done(s)


## An area cast straddling the edge: those outside die, those inside are spared; melee kills inside; the priest is killable.
static func _spares(t) -> void:
	var s := _priest_world(0.2)
	var sanctum: WarSanctum = s.sanctum
	var sq: WarSquad = s.squad
	var field: EnemyField = s.field
	_go(s, 6.0)
	var ring: Dictionary = sanctum.rings()[0]
	var foot: Array[Person] = []
	for p in sq.members():
		if p != sq.priest:
			foot.append(p)
	foot[0].ground_pos = ring.at + Vector2(1.0, 0.0)
	foot[1].ground_pos = ring.at + Vector2(0.0, 3.0)
	foot[2].ground_pos = ring.at + Vector2(0.0, 5.0)
	foot[3].ground_pos = ring.at + Vector2(-5.0, 0.0)
	foot[4].ground_pos = ring.at
	var res := []
	for k in 4:
		res.append(field.kill(foot[k], &"lightning"))
	t.check(foot[0].is_alive() and foot[1].is_alive() and not res[0] and not res[1], "an area cast spares the figures inside the ring")
	t.check(not foot[2].is_alive() and not foot[3].is_alive() and res[2] and res[3], "and kills those outside it")
	field.kill(foot[4], &"frenzy")
	t.check(not foot[4].is_alive(), "melee kills inside a ring")
	# The priest is killable, and the ring lifts the step he falls.
	var saved := foot[0]
	t.check(sanctum.spares(saved, &"fire") and sanctum.in_ring(saved.ground_pos), "before: a crusader inside is spared by fire too")
	var dead := field.kill(sq.priest, &"lightning")
	t.check(dead and not sq.priest.is_alive(), "the priest is killed by a power")
	t.check(sanctum.rings().is_empty() and not sanctum.in_ring(saved.ground_pos) and not sanctum.spares(saved, &"fire"),
		"his ring lifts at once: no ring, nobody spared")
	t.check(field.kill(saved, &"lightning") and not saved.is_alive(), "and the crusader who stood inside it now dies to a power")
	SQ._done(s)


static func _lift_with_priest(t) -> void:
	var s := _priest_world(0.2)
	var sanctum: WarSanctum = s.sanctum
	_go(s, 6.0)
	t.check(sanctum.rings().size() == 1, "a ring lies")
	s.squad.priest.die(&"lightning")
	t.check(sanctum.rings().is_empty(), "the ring is gone with its priest, before the next step")
	_go(s, 0.1)
	t.check(sanctum.rings().is_empty(), "and stays gone")
	SQ._done(s)


## Crusaders inside heal a tenth a second.
static func _heal(t) -> void:
	var s := _priest_world(0.2)
	var sanctum: WarSanctum = s.sanctum
	var sq: WarSquad = s.squad
	_go(s, 6.0)
	var ring: Dictionary = sanctum.rings()[0]
	var hurt: Person = sq.members()[1]
	var out: Person = sq.members()[2]
	hurt.ground_pos = ring.at
	out.ground_pos = ring.at + Vector2(8.0, 0.0)
	hurt.health = 1.0
	out.health = 1.0
	sanctum.protect(hurt)
	hurt.health = 1.0
	sanctum.protect(out)
	hurt.health = 1.0  # (the most was taken at protect(): 2.0 is set again below)
	sanctum._protected[hurt] = 2.0
	sanctum._protected[out] = 2.0
	var h0 := hurt.health
	for i in roundi(5.0 / DT):
		sanctum.step(DT)
	t.near(hurt.health - h0, 0.5, 0.06, "a crusader inside a ring heals 0.1 a second")
	t.check(out.health == 1.0, "one outside does not")
	SQ._done(s)

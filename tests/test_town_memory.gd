extends RefCounted
## Town Talk Task 2: what a town remembers -- this night as it happens and the god's last three nights there, saved with the god --
## and the facts it hands TalkText.fits() at a place.

const CM := preload("res://tests/test_clear_mind.gd")
const FILE := "user://test_town_memory.cfg"


static func run(t) -> void:
	_keeps_three(t)
	_bad_save(t)
	_words(t)
	_round_trip(t)
	_bank(t)
	_forfeit(t)
	_facts(t)
	_events(t)
	_signs(t)
	_unseen(t)
	_seen(t)
	_past(t)
	_unwatch(t)
	_quiet(t)


static func _keeps_three(t) -> void:
	var past: Array = []
	for i in 5:
		past = TownMemory.add(past, TownMemory.entry("m%d" % i, i % 2 == 0, {}))
	t.check(past.size() == 3 and past[0].mission == "m4" and past[2].mission == "m2", "the last three nights, newest first")
	t.check(past[0].won and past[0].dead == "none" and past[0].fell.is_empty(), "a night nobody watched: mission and result only")


static func _bad_save(t) -> void:
	t.check(TownMemory.clean("x") == [] and TownMemory.clean([1, {"won": true}, {"mission": 7}]) == [], "damage reads as no memory")
	var big: Array = []
	for i in 9:
		big.append(TownMemory.entry("warning", true, {"looks": ["fire", "storm", "flood", "quake"], "dead": "lots"}))
	var ok := TownMemory.clean(big)
	t.check(ok.size() == 3 and ok[0].looks.size() == 3 and ok[0].dead == "none", "too long is cut, an unknown word is dropped")
	var odd := TownMemory.clean([{"mission": "warning", "won": false, "looks": ["fire", "noise", 4, "fire"], "fell": ["moon", "tavern",
		"house", "dock"], "bell": "yes"}])
	t.check(odd.size() == 1 and odd[0].looks == [&"fire"] and odd[0].fell == [&"tavern", &"house"] and not odd[0].bell and not odd[0].known,
		"only known words stay, once each, and no more than two buildings (%s)" % str(odd))


static func _building(role: StringName, tag := &"", at := Vector2.ZERO) -> Structure:
	return Structure.new().setup(Rect2(at - Vector2(0.5, 0.5), Vector2.ONE), 40.0, Structure.Kind.HOUSE, 1, role, tag)


static func _words(t) -> void:
	for row: Array in [[&"house", &"tavern", &"tavern"], [&"temple", &"", &"cathedral"], [&"temple", &"bell_tower", &"bell_tower"],
			[&"citadel", &"keep", &"citadel"], [&"farm", &"windmill", &"windmill"], [&"market", &"", &"market"], [&"wall", &"gate", &""]]:
		var s := _building(row[0], row[1])
		t.check(TownMemory.word(s) == row[2], "a %s/%s is remembered as '%s' (%s)" % [row[0], row[1], row[2], TownMemory.word(s)])
		s.free()


static func _round_trip(t) -> void:
	var slot := GodSlot.make(1, "ruin", 7)
	slot.remember_night("aldermere", TownMemory.entry("warning", true, {"looks": ["fire"], "dead": "few", "fell": ["tavern"], "bell": true}))
	slot.remember_night("capital", TownMemory.entry("trial", false, {"known": true}))
	slot.remember_night("nowhere", TownMemory.entry("trial", false, {}))
	t.check(not slot.town_nights.has("nowhere") and slot.nights_in("nowhere") == [], "an unknown town remembers nothing")
	slot.write(FILE)
	var read := GodSlot.read(FILE)
	t.check(read.town_nights == slot.town_nights and read.nights_in("aldermere").size() == 1 and read.nights_in("capital")[0].known,
		"the nights are saved with the god and read back (%s)" % str(read.town_nights))
	var cfg := ConfigFile.new()
	cfg.set_value(GodSlot.SECTION, "type", "ruin")
	cfg.save(FILE)
	t.check(GodSlot.read(FILE).town_nights == {}, "an old save has no memory")
	cfg.set_value(GodSlot.SECTION, "town_nights", {"nowhere": [TownMemory.entry("warning", true, {})], 4: [], "capital": "x",
		"aldermere": [{"mission": "warning", "won": true, "looks": ["fire"], "fell": ["tavern"]}]})
	cfg.save(FILE)
	read = GodSlot.read(FILE)
	t.check(read.town_nights.keys() == ["aldermere"], "an unknown town and a damaged one are dropped (%s)" % str(read.town_nights))
	for odd: Variant in ["x", 7, [1, 2]]:
		cfg.set_value(GodSlot.SECTION, "town_nights", odd)
		cfg.save(FILE)
		t.check(GodSlot.read(FILE).town_nights == {}, "a town_nights that is no Dictionary reads as none (%s)" % str(odd))
	cfg.set_value(GodSlot.SECTION, "town_nights", {"aldermere": [TownMemory.entry("warning", true, {"looks": ["fire"]})]})
	cfg.save(FILE)
	read = GodSlot.read(FILE)
	var copy := read.nights_in("aldermere")
	copy[0].looks.append(&"storm")
	copy[0].won = false
	t.check(read.nights_in("aldermere")[0].looks == [&"fire"] and read.nights_in("aldermere")[0].won, "nights_in() hands out copies, not the save's own")
	cfg.set_value(GodSlot.SECTION, "town_nights", {"aldermere": [{"mission": "warning", "won": true, "looks": ["fire"], "fell": ["tavern"]}]})
	cfg.save(FILE)
	read = GodSlot.read(FILE)
	var m := TownMemory.new().setup("", read.nights_in("aldermere"), true, -1)
	var facts := m.about(&"past", Vector2.ZERO, 0.0)
	t.check(TalkText.fits({"lines": ["a", "b"], "look": &"fire"}, facts) and TalkText.fits(_row("past", "fell"), facts)
		and TalkText.fits({"lines": ["a", "b"], "mission": "warning", "won": true}, facts),
		"words written as plain text in a save still answer the rows (%s)" % str(facts))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


## The first row of TalkText.ROWS under `topic` that names `need`.
static func _row(topic: String, need: String) -> Dictionary:
	for row: Dictionary in TalkText.ROWS:
		if row.topic == StringName(topic) and row.has(need):
			return row
	return {}


static func _slot(mission: String) -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.in_night = mission
	return s


static func _bank(t) -> void:
	var s := _slot("warning")
	GodNight.bank(s, "warning", PackedStringArray(), {"descend": {"main": true}, "town_night": {"dead": "many"}})
	var past := s.nights_in(s.last_town)
	t.check(past.size() == 1 and past[0].mission == "warning" and past[0].won and past[0].dead == "many", "a banked night is remembered (%s)" % str(past))
	s = _slot("")
	GodNight.bank(s, "", PackedStringArray(), {"descend": {"main": true}})
	t.check(s.town_nights == {}, "a night with no mission adds nothing")
	var rite: String = RiteBook.RITES[0].id
	s = _slot(rite)
	GodNight.bank(s, rite, PackedStringArray(), {"won": true, "town_night": {"dead": "many"}})
	t.check(s.town_nights == {}, "a rite adds nothing")
	for sieged: bool in [true, false]:
		s = _slot(CrusadeBook.ID)
		if sieged:
			s.crusade_at["aldermere"] = 0
		var out := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": true}})
		past = s.nights_in("aldermere")
		t.check(past.size() == 1 and past[0].mission == "crusade" and past[0].won == bool(out.crusade.won) and past[0].won == sieged,
			"a crusade is remembered as it was banked (%s)" % str(past))
	var hunt: String = HuntBook.HUNTS[0].id
	s = _slot(hunt)
	GodNight.bank(s, hunt, PackedStringArray(), {"descend": {"main": true}, "town_night": {"dead": "few"}})
	past = s.nights_in("aldermere")
	t.check(past.size() == 1 and past[0].mission == hunt and past[0].won and past[0].dead == "few", "a Hunt night is remembered (%s)" % str(past))


static func _forfeit(t) -> void:
	var s := _slot("warning")
	GodNight.forfeit(s)
	var past := s.nights_in("aldermere")
	t.check(past.size() == 1 and past[0].mission == "warning" and not past[0].won and past[0].dead == "none", "a night given up is a lost one (%s)" % str(past))
	s = _slot("warning")
	GodNight.forfeit(s, -1, {"dead": "few"})
	t.check(s.nights_in("aldermere")[0].dead == "few", "with what was seen until then")
	s = _slot("")
	GodNight.forfeit(s)
	t.check(s.town_nights == {}, "no night open: nothing to remember")
	var hunt: String = HuntBook.HUNTS[0].id
	s = _slot(hunt)
	GodNight.forfeit(s, -1, {"dead": "few"})
	past = s.nights_in("aldermere")
	t.check(past.size() == 1 and past[0].mission == hunt and not past[0].won and past[0].dead == "few", "a Hunt given up is a lost night (%s)" % str(past))
	s = _slot(RiteBook.RITES[0].id)
	GodNight.forfeit(s)
	t.check(s.town_nights == {}, "a rite given up adds nothing")
	s = _slot(CrusadeBook.ID)
	GodNight.forfeit(s)
	past = s.nights_in("aldermere")
	t.check(past.size() == 1 and past[0].mission == "crusade" and not past[0].won, "a crusade given up: the town fell (%s)" % str(past))


static func _spot(crowd: Crowd) -> Vector2:
	return crowd.citizens[0].ground_pos


static func _facts(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var m := TownMemory.new().setup("trial", [], true, -1)
	m.watch(crowd, made[1], made[3])
	var at := _spot(crowd)
	t.check(m.about(&"now", at, 0.0) == {} and m.about(&"past", at, 0.0) == {}, "nothing has happened yet")
	t.check(m.about(&"daily", at, 0.0) == {"light": &"night", "state": &"calm", "quiet": true} and m.about(&"faith", at, 0.0) != {}
		and m.about(&"tonight", at, 0.0).mission == "trial" and m.about(&"gossip", at, 0.0) == {},
		"daily, faith and tonight are always true; an unknown topic never")
	t.check(TalkText.fits(_row("tonight", "mission").merged({"mission": "trial"}, true), m.about(&"tonight", at, 0.0)), "tonight names its mission")
	crowd.danger_landed.emit("ember", [at] as Array[Vector2], 1.0)
	var now := m.about(&"now", at, 0.0)
	t.check(now.get("event") == &"cast" and now.get("look") == &"fire" and now.light == &"night" and now.state == &"calm", "a cast is seen where it lands (%s)" % str(now))
	t.check(TalkText.fits({"topic": &"now", "event": &"cast", "look": &"fire", "lines": ["a", "b"]}, now)
		and TalkText.fitting(&"now", now).size() > 0, "and a row about it may be said")
	t.check(m.about(&"now", at + Vector2(40.0, 0.0), 0.0) == {}, "not 40 units away")
	m.step(61.0)
	t.check(m.about(&"now", at, 0.0) == {}, "and not after a minute")
	t.check(m.about(&"strange", at, 0.0) == {}, "a calm town finds nothing strange")
	crowd.suspicion.add(Suspicion.UNEASY_AT / crowd.suspicion.wary)
	var strange := m.about(&"strange", at, 0.0)
	t.check(strange.get("state") == &"uneasy" and TalkText.fits(_row("strange", "state"), strange), "an uneasy one does (%s)" % str(strange))
	crowd.suspicion.know("a test")
	strange = m.about(&"strange", at, 0.0)
	t.check(strange.get("state") == &"known" and not TalkText.fitting(&"strange", strange).is_empty() and m.seen().known, "and one that knows")
	t.check(m.about(&"coming", at, 0.0) == {}, "no crusade planned")
	m.setup("trial", [], false, 2)
	t.check(m.about(&"coming", at, 0.0).get("nights") == 2 and m.about(&"coming", at, 0.0).light == &"day", "a crusade two nights off")
	m.setup("trial", [], false, Conquest.WARN_NIGHTS + 1)
	t.check(m.about(&"coming", at, 0.0) == {}, "one farther off is not spoken of yet")
	t.check(m.about(&"now", at, 0.0) == {} and m.seen().looks == [] and not m.seen().known, "setup() starts a new night")
	m.unwatch()
	CM._done(made)


static func _events(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var env: EnvironmentField = made[1]
	var field: EnemyField = made[3]
	var m := TownMemory.new().setup("warning", [], true, -1)
	m.watch(crowd, env, field)
	var at := _spot(crowd)
	crowd.danger_landed.emit("clearmind", [at] as Array[Vector2], 1.0)
	t.check(PowerBook.look("clearmind") == Suspicion.NONE and m.about(&"now", at, 0.0) == {}, "a power with no look is no event")

	var wall := _building(&"wall", &"", at)
	env.structure_destroyed.emit(wall, &"blast")
	t.check(m.about(&"now", at, 0.0) == {}, "a wall's fall has no word")
	var tavern := _building(&"house", &"tavern", at)
	env.structure_destroyed.emit(tavern, &"blast")
	var now := m.about(&"now", at, 0.0)
	t.check(now.get("event") == &"collapse" and now.get("fell") == &"tavern" and TalkText.fits({"event": &"collapse", "fell": &"tavern", "lines": ["a", "b"]}, now),
		"a fallen tavern is (%s)" % str(now))
	wall.free()
	tavern.free()
	m.step(TownMemory.FRESH + 1.0)

	var child: Person = crowd.citizens[1]
	child.profile.role = CitizenProfile.Role.CHILD
	child.ground_pos = at
	field.kill(child, &"blast")
	t.check(m.about(&"now", at, 0.0) == {} and m.seen().dead == "none", "nobody talks of a child's death, nor counts it")
	var dead: Person = crowd.citizens[2]
	dead.ground_pos = at
	field.kill(dead, &"blast")
	now = m.about(&"now", at, 0.0)
	t.check(now.get("event") == &"death" and not now.has("look") and m.seen().dead == "few", "a death is seen (%s)" % str(now))
	t.check(m.about(&"now", at + Vector2(TownMemory.DEATH_SIGHT + 0.5, 0.0), 0.0) == {}, "from less far than a power")

	# Two of one kind close in time and place are one; the roll picks among what is still true.
	var far := at + Vector2(100.0, 0.0)
	crowd.danger_landed.emit("ember", [far, far + Vector2(5.0, 0.0)] as Array[Vector2], 1.0)
	t.check(m._events.size() == 2, "two points 5 units apart are one event (%d)" % m._events.size())
	m.step(TownMemory.ONE_SECONDS + 0.5)
	crowd.danger_landed.emit("ember", [far] as Array[Vector2], 1.0)
	t.check(m._events.size() == 3, "the same cast later is another (%d)" % m._events.size())
	var lit := _building(&"house", &"", far)
	env.structure_destroyed.emit(lit, &"fire")
	lit.free()
	var first: StringName = m.about(&"now", far, 0.0).event
	var last: StringName = m.about(&"now", far, 0.999).event
	t.check(first == &"cast" and last == &"collapse", "the roll picks among them (%s, %s)" % [first, last])
	m.unwatch()
	CM._done(made)


static func _signs(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var m := TownMemory.new().setup("warning", [], true, -1)
	m.watch(crowd, made[1], made[3])
	var at := _spot(crowd)
	var who: Person = crowd.citizens[0]
	crowd.sign_seen.emit(who, &"fire", &"calm", &"calm")
	var now := m.about(&"now", at, 0.0)
	t.check(m._events.size() == 1 and now.get("event") == &"cast" and now.get("look") == &"fire",
		"a quiet power's sign is news where its witness stands (%s)" % str(now))
	for i in 40:
		var witness: Person = crowd.citizens[i]
		witness.ground_pos = at + Vector2(float(i % 8) * 1.5, float(i / 8))
		crowd.sign_seen.emit(witness, &"storm", &"calm", &"calm")
	t.check(m._events.size() == 2, "forty witnesses of one sign make one event (%d)" % m._events.size())
	who.ground_pos = at + Vector2(TownMemory.SIGHT + 1.0, 0.0)
	crowd.sign_seen.emit(who, &"storm", &"calm", &"calm")
	t.check(m._events.size() == 3, "one seen farther off is its own")
	m.step(TownMemory.ONE_SECONDS + 0.5)
	crowd.sign_seen.emit(who, &"storm", &"calm", &"calm")
	t.check(m._events.size() == 4, "and so is one seen later (%d)" % m._events.size())
	m.step(TownMemory.FRESH + 1.0)
	crowd.sign_seen.emit(who, Suspicion.NOISE, &"calm", &"calm")
	now = m.about(&"now", who.ground_pos, 0.0)
	t.check(now.get("event") == &"cast" and now.get("look") == Suspicion.NOISE and not m.seen().looks.has(Suspicion.NOISE),
		"a noise heard is news, but no look to remember (%s)" % str(now))
	m.unwatch()
	CM._done(made)


static func _unseen(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var field: EnemyField = made[3]
	var m := TownMemory.new().setup("warning", [], true, -1)
	m.watch(crowd, made[1], field)
	var away := Vector2(200.0, 200.0)  # nobody of the town is anywhere near
	var at_spot := func(i: int, at: Vector2) -> Person:
		var p: Person = crowd.citizens[i]
		p.profile.role = CitizenProfile.Role.RESIDENT
		p.inside = false
		p.ground_pos = at
		return p
	for kind: StringName in [&"doom", &"dreamless"]:
		field.kill(at_spot.call(0 if kind == &"doom" else 1, away), kind)
		t.check(m.about(&"now", away, 0.0) == {}, "a %s death is not news before the next step" % kind)
		m.step(0.1)
		t.check(m.about(&"now", away, 0.0) == {}, "nor after it, with nobody near (%s)" % kind)
	t.check(m.seen().dead == "few", "but the night counts them")
	var other := away + Vector2(30.0, 0.0)
	var witness: Person = at_spot.call(2, other + Vector2(0.5, 0.0))
	field.kill(at_spot.call(3, other), &"doom")
	m.step(0.1)
	t.check(witness.is_alive() and m.about(&"now", other, 0.0).get("event") == &"death", "a doom death somebody stood beside is news")
	m.step(TownMemory.FRESH + 1.0)

	# Two victims of one cast are no witnesses of each other.
	var pair := away + Vector2(60.0, 0.0)
	var first: Person = at_spot.call(4, pair)
	var second: Person = at_spot.call(5, pair + Vector2(0.5, 0.0))
	field.kill(first, &"doom")
	field.kill(second, &"doom")
	m.step(0.1)
	t.check(m.about(&"now", pair, 0.0) == {}, "the cast's own victims saw nothing")

	m.setup("warning", [], true, -1)
	var i := 6
	for kind: StringName in [&"gone"] + Crowd.SILENT_KINDS:
		field.kill(at_spot.call(i, away), kind)
		i += 1
	m.step(0.1)
	t.check(m.about(&"now", away, 0.0) == {} and m.seen().dead == "none", "gone and taken without a trace: no news, no dead")
	for kind: StringName in [&"grave", &"borrowed"]:
		field.kill(at_spot.call(i, away), kind)
		i += 1
	t.check(m.about(&"now", away, 0.0) == {} and m.seen().dead == "few", "the Walker's quiet kill: a body, but no news")

	var veiled := away + Vector2(0.0, 40.0)
	crowd.veil(veiled, 3.0, 20.0)
	field.kill(at_spot.call(i, veiled), &"blast")
	t.check(m.about(&"now", veiled, 0.0) == {}, "a death behind a veil is no news")
	var loud := away + Vector2(0.0, 80.0)
	crowd.hush(5.0)
	field.kill(at_spot.call(i + 1, loud), &"blast")
	t.check(m.about(&"now", loud, 0.0) == {}, "nor one in a hushed town")
	crowd._hush_until = 0.0
	field.kill(at_spot.call(i + 2, loud), &"blast")
	t.check(m.about(&"now", loud, 0.0).get("event") == &"death", "an ordinary loud kill is")
	m.unwatch()
	CM._done(made)


static func _seen(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var field: EnemyField = made[3]
	var m := TownMemory.new().setup("warning", [], true, -1)
	m.watch(crowd, made[1], field)
	var who: Person = crowd.citizens[0]
	for look: StringName in [&"fire", &"fire", Suspicion.NOISE, &"storm"]:
		crowd.sign_seen.emit(who, look, &"calm", &"calm")
	crowd.bell.rung.emit()
	t.check(not m.seen().known and m.seen().dead == "none", "the town does not know yet, and nobody has died")
	var killed := 0
	for p: Person in crowd.citizens:
		if killed < TownMemory.MANY and p.profile.role != CitizenProfile.Role.CHILD:
			field.kill(p, &"blast")
			killed += 1
	var seen := m.seen()
	t.check(seen.looks == [&"fire", &"storm"] and seen.bell and seen.known == crowd.suspicion.known and seen.dead == "many" and seen.fell == [],
		"the night so far: the looks once each, the bell, many dead (%s)" % str(seen))
	var night := TownMemory.entry("warning", false, seen)
	t.check(night.looks == seen.looks and night.dead == "many" and night.bell, "as entry() takes it")
	m.unwatch()
	CM._done(made)


static func _past(t) -> void:
	var past: Array = []
	for night: Array in [["spoiled_harvest", true, {}], ["lost_lamb", true, {"looks": ["storm"]}],
			["tax_collector", true, {"looks": ["fire"], "dead": "many", "fell": ["tavern"], "bell": true, "known": true}]]:
		past = TownMemory.add(past, TownMemory.entry(night[0], night[1], night[2]))
	var m := TownMemory.new().setup("", past, true, -1)
	var last := m.about(&"past", Vector2.ZERO, 0.0)
	t.check(last == {"light": &"night", "state": &"calm", "quiet": true, "mission": "tax_collector", "won": true, "look": [&"fire"], "dead": "many",
		"fell": [&"tavern"], "bell": true, "known": true, "ago": 1}, "one past night, by the needs' names (%s)" % str(last))
	t.check(TalkText.fits({"mission": "tax_collector", "won": true, "lines": ["a", "b"]}, last) and TalkText.fits({"dead": "many", "lines": ["a", "b"]}, last)
		and TalkText.fits({"fell": &"tavern", "lines": ["a", "b"]}, last)
		and TalkText.fits({"look": &"fire", "lines": ["a", "b"]}, last) and TalkText.fits({"bell": true, "lines": ["a", "b"]}, last),
		"its rows may be said")
	t.check(m.about(&"past", Vector2.ZERO, 0.59).ago == 1 and m.about(&"past", Vector2.ZERO, 0.61).ago == 2
		and m.about(&"past", Vector2.ZERO, 0.87).ago == 2 and m.about(&"past", Vector2.ZERO, 0.89).ago == 3
		and m.about(&"past", Vector2.ZERO, 1.0).ago == 3, "last night most (0.60), three nights ago least (0.12)")
	var two := m.about(&"past", Vector2.ZERO, 0.7)
	t.check(two.mission == "lost_lamb" and two.look == [&"storm"] and two.fell == [] and two.dead == "none", "never a mix of nights")
	m.setup("", past.slice(0, 1), true, -1)
	t.check(m.about(&"past", Vector2.ZERO, 0.99).ago == 1, "one night remembered: always that one")


static func _unwatch(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var env: EnvironmentField = made[1]
	var field: EnemyField = made[3]
	var m := TownMemory.new().setup("warning", [], true, -1)
	var signals: Array[Signal] = [crowd.sign_seen, crowd.danger_landed, field.enemy_killed, env.structure_destroyed, crowd.bell.rung,
		crowd.suspicion.became_known]
	m.watch(crowd, env, field)
	m.watch(crowd, env, field)  # a second watch must not connect twice
	var heard := func() -> int:
		var n := 0
		for s in signals:
			for c: Dictionary in s.get_connections():
				if (c.callable as Callable).get_object() == m:
					n += 1
		return n
	t.check(heard.call() == 6, "it watches six signals (%d)" % heard.call())
	m.unwatch()
	t.check(heard.call() == 0, "and lets all of them go")
	m.watch(crowd, env, field)
	CM._done(made)
	crowd.free()
	t.check(m.about(&"daily", Vector2.ZERO, 0.0).state == &"calm", "a town that is gone leaves the memory calm")
	m.unwatch()
	t.check(m.seen().dead == "none", "and it lets go without a fault")


## Quiet: no look, no dead, nothing fallen, no bell, not known, and a calm town.
static func _quiet(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var m := TownMemory.new().setup("trial", [], true, -1)
	m.watch(crowd, made[1], made[3])
	t.check(m.about(&"tonight", Vector2.ZERO, 0.0).quiet == true, "a night with nothing in it is quiet")
	for what: String in ["_looks", "_dead", "_fell", "_rung", "_known"]:
		m.setup("trial", [], true, -1)
		match what:
			"_looks":
				m._looks.append(&"lightning")
			"_dead":
				m._dead = 1
			"_fell":
				m._fell.append(&"house")
			"_rung":
				m._rung = true
			"_known":
				m._known = true
		t.check(m.about(&"tonight", Vector2.ZERO, 0.0).quiet == false, "not quiet with %s" % what)
	m.setup("trial", [], true, -1)
	crowd.suspicion.add(Suspicion.UNEASY_AT / crowd.suspicion.wary)
	t.check(m.about(&"daily", Vector2.ZERO, 0.0).quiet == false, "nor in an uneasy town")
	t.check(not TalkText.fits({"topic": &"daily", "quiet": true, "lines": []}, {}) and TalkText.fits({"topic": &"daily", "lines": []}, {"quiet": false}),
		"a row without the need never minds")
	m.unwatch()
	CM._done(made)

extends RefCounted
## CrusadeCensus (Battle Line Task 1): the count of who fights. Its summary from plain rows, and what it reads off a real War Field.

const D := preload("res://tests/test_crusade_director.gd")
const CO := preload("res://tests/test_crusade_companies.gd")


static func run(t) -> void:
	_summary(t)
	_field(t)
	_through(t)
	_limits(t)


static func _row(at: float, fighting: int, near: bool) -> Dictionary:
	return {"t": at, "ours": 100, "fighting": fighting, "theirs": 100, "theirs_fighting": 0, "near": near, "home_max": 0.0, "through": 0}


static func _summary(t) -> void:
	var census := CrusadeCensus.new()
	for row in [_row(0.0, 40, true), _row(1.0, 0, true), _row(2.0, 0, true), _row(3.0, 0, false)]:
		census.note(row)
	var sum := census.summary()
	t.near(float(sum.share), 0.133, 0.001, "share is the mean of fighting/ours over the rows with the enemy near")
	t.near(float(sum.idle_max), 2.0, 0.001, "idle_max is the longest run with the enemy near and nobody fighting")
	t.check(int(sum.rows) == 3 and float(sum.home_max) == 0.0 and int(sum.through) == 0, "rows counts the near rows (%d)" % sum.rows)
	var broken := CrusadeCensus.new()  # two idle runs of one second each, a fight between them
	for row in [_row(0.0, 0, true), _row(1.0, 5, true), _row(2.0, 0, true)]:
		broken.note(row)
	t.near(float(broken.summary().idle_max), 1.0, 0.001, "a fighter ends the idle run")
	var far := CrusadeCensus.new()
	for row in [_row(0.0, 0, false), _row(1.0, 0, false)]:
		far.note(row)
	var none := far.summary()
	t.check(float(none.share) == 0.0 and float(none.idle_max) == 0.0 and int(none.rows) == 0, "with the enemy never near: share 0, rows 0")
	# Our foot gone (Task 13): how long nobody of his strikes before the Prophet, and how long before the archers alone.
	var alone := CrusadeCensus.new()
	var at := 0.0
	for r: Array in [[5, 0, true], [0, 0, true], [0, 0, true], [0, 0, true], [0, 2, true], [0, 0, true], [0, 0, false], [0, 0, false]]:
		alone.note({"t": at, "ours": r[0], "fighting": 0, "theirs": 100, "theirs_fighting": 3, "near": false, "home_max": 0.0, "through": 0, "at_front": true, "blades": r[1], "prophet": r[2]})
		at += 1.0
	var ends := alone.summary()
	t.near(float(ends.get("lone_max", -1.0)), 3.0, 0.001, "lone_max is the longest run before our Prophet, our foot gone, in which no blade of his fights (his crossbows do)")
	t.near(float(ends.get("wall_max", -1.0)), 2.0, 0.001, "wall_max the same with only the archers left")
	t.check(float(ends.idle_max) == 0.0, "and neither is in idle_max")


static func _field(t) -> void:
	var s := D._world(1)
	var d: CrusadeDirector = s.d
	var row := CrusadeCensus.read(d)
	var foot := d.muster.count(WarUnits.F1) + d.muster.count(WarUnits.F3) + d.muster.count(WarUnits.F4)
	t.check(int(row.ours) == foot, "at 0 s ours is the muster's spears, brawlers and veterans (%d of %d)" % [row.ours, foot])
	t.check(int(row.fighting) == 0 and int(row.theirs_fighting) == 0 and int(row.theirs) > 0 and not bool(row.near),
		"at 0 s nobody fights and the enemy is far (%s)" % str(row))
	var foe: Person = null
	for sq in d.halcyon:
		if String(d._role.get(sq, "")) == "line" and foe == null:
			foe = sq.members()[0]
	var mine: Person = null
	for sq in d.ours:
		if String(d._role.get(sq, "")) == "line" and mine == null:
			mine = sq.members()[0]
	var was := foe.ground_pos
	foe.ground_pos = mine.ground_pos + Vector2(-5.0, 0.0)
	t.check(bool(CrusadeCensus.read(d).near), "one of Halcyon's 5 from ours is near")
	foe.ground_pos = was
	t.check(not bool(CrusadeCensus.read(d).near), "and no longer once he is gone")
	t.check(not bool(CrusadeCensus.read(d).get("at_front", true)) and bool(CrusadeCensus.read(d).get("prophet", false)), "nobody of his stands before our front, and our Prophet lives")
	foe.ground_pos = d.line_front() + d._anchors.facing * 4.0
	t.check(bool(CrusadeCensus.read(d).get("at_front", false)), "one of his 4 before it does")
	foe.ground_pos = was
	D._run(s, 60.0)  # (ours rest, ranks and all: everyone is still counted once)
	var men := 0
	for sq in d.ours:
		if ["line", "gate", "charge"].has(String(d._role.get(sq, ""))):
			men += sq.alive_count()
	t.check(int(CrusadeCensus.read(d).ours) == men, "after 60 s ours is every living man, fighter, resting or rank (%d of %d)" % [CrusadeCensus.read(d).ours, men])
	D._done(s)


## Who came through our line (ruling BL-R4): a man of Halcyon's behind a company that stands, whose body was never sent round one of our ends.
static func _through(t) -> void:
	var s := D._world(1)
	var d: CrusadeDirector = s.d
	D._run(s, 2.0)
	var foe: Person = null
	var body: WarSquad = null
	for sq in d.halcyon:
		if String(d._role.get(sq, "")) == "line" and body == null:
			body = sq
			foe = sq.members()[0]
	var left: WarBattleLine.Company = null
	for c in d._battle_companies:
		if c.name == "left":
			left = c
	var back := float(CrusadeCensus._line_ends(d).back) + 0.3
	foe.ground_pos = Vector2(back, left.home.y)
	t.check(int(CrusadeCensus.read(d).through) == 1, "a man of Halcyon's behind our left company's rear row came through it (%d)" % CrusadeCensus.read(d).through)
	left.broken = true
	t.check(int(CrusadeCensus.read(d).through) == 0, "with the left company gone nobody came through it (%d)" % CrusadeCensus.read(d).through)
	left.broken = false
	d.wrap_log.append({"t": 1.0, "s": 1, "to": Vector2.ZERO, "role": "line", "n": 1, "who": [body.get_instance_id()]})
	t.check(int(CrusadeCensus.read(d).through) == 0, "a man of a body that was sent round our end came round it, not through (%d)" % CrusadeCensus.read(d).through)
	D._done(s)


## The first night of both towns with no god, to its end (Battle Line Task 10): a third of our foot fights while the enemy is near (at the Capital a fifth at least: the user accepted about a quarter there, ruling BL-34), nobody stands before him with idle hands for more than ten seconds, no company is led
## past 7.0 from home, nobody of Halcyon's comes through our line, and without a god the battle is lost.
static func _limits(t) -> void:
	for town: String in ["aldermere", "capital"]:
		var s := D._world(1, [], CO.capital() if town == "capital" else null)
		var d: CrusadeDirector = s.d
		var census := CrusadeCensus.new()
		var lg := {"next": 0.0, "at": 0.0}
		D._run(s, 300.0, func() -> void:
			lg.at = d.elapsed
			if d.phase == CrusadeDirector.Phase.BATTLE and d.elapsed >= float(lg.next):
				lg.next = floorf(d.elapsed) + 1.0
				census.note(CrusadeCensus.read(d)))
		var sum := census.summary()
		var said := "%s: share %.3f, idle %.0f s, from home %.2f, through %d, %d looks, before the Prophet %.0f s, before the wall %.0f s, ended at %.0f s" % [town, sum.share, sum.idle_max, sum.home_max,
			sum.through, sum.rows, sum.get("lone_max", INF), sum.get("wall_max", INF), lg.at]
		var want := 0.2 if town == "capital" else 0.333
		t.check(float(sum.share) >= want, "at least %.3f of our foot fights (%s)" % [want, said])
		t.check(float(sum.idle_max) <= 10.0, "nobody stands idle before the enemy for more than ten seconds (%s)" % said)
		t.check(float(sum.get("lone_max", INF)) <= 10.0, "nor before our Prophet once our foot has fallen (%s)" % said)
		t.check(float(sum.home_max) <= WarBattleLine.TURN_MAX + 0.001, "no company is led past 7.0 from home (%s)" % said)
		t.check(int(sum.through) == 0, "nobody comes through our line (%s)" % said)
		t.check(d.morale.routed_ours() and not d.morale.routed_theirs(), "without a god the battle is lost (%s)" % said)
		D._done(s)

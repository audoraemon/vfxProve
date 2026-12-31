extends RefCounted
## What feet leave on the War Field (WarTread): who is counted, where nothing is ever trodden, and that counting changes nobody.

const SQ := preload("res://tests/test_war_squad.gd")


static func run(t) -> void:
	_walk(t)
	_count(t)
	_ranks(t)
	_turns(t)
	_dust(t)
	_river(t)
	_arrows(t)
	_ruts(t)


## Dust, clods: how much by the ground, and that a flood of it stays capped.
static func _dust(t) -> void:
	var d := WarDust.new()
	d.fed = true
	var foot := _raised(d, false, 0.3)
	var horse := _raised(d, true, 0.3)
	t.check(foot > 0 and horse > foot, "feet raise dust off dry earth, hooves more (%d, %d of 100)" % [foot, horse])
	var mud := _raised(d, false, 0.8)
	t.check(mud < foot, "mud raises less than dry earth (%d < %d)" % [mud, foot])
	for i in 100:
		d.fought(Vector2.ZERO, 0.2)
	t.check(d.live() == 0, "a fight on whole ground throws no earth")
	for i in 100:
		d.fought(Vector2.ZERO, 0.6)
	t.check(d.live() > 0, "in mud it does (%d)" % d.live())
	for i in WarDust.CAP * 2:
		d.add(Vector2(float(i % 50), 0.0))
	t.check(d.live() == WarDust.CAP, "a flood is capped (%d)" % d.live())
	d.step(WarDust.LIFE + 0.1)
	t.check(d.live() == 0, "and all of it settles")
	for i in ceili(WarDust.SWEEP) + 1:
		d.step(1.0)
	t.check(d._life.count(0.0) == WarDust.CAP and WarDust.SWEEP + WarDust.LIFE < WarDust.ROUND, "no slot keeps what is over until the clock comes round")
	var floor_node := WarFieldFloor.new()
	t.check(floor_node.dry(Vector2(0.0, 0.0)) == 0.0, "a ground not painted raises none")
	floor_node.free()
	d.free()


static func _raised(d: WarDust, horse: bool, worn: float) -> int:
	d.step(WarDust.LIFE + 0.1)
	for i in 100:
		d.walked(Vector2(float(i) * 0.1, 0.0), Vector2(0.5, 0.0), horse, worn)
	var n := d.live()
	d.step(WarDust.LIFE + 0.1)
	return n


## Who wades: rings round him, drops when he moves, nothing trodden.
static func _river(t) -> void:
	var before := WarLand.here
	WarLand.here = WarField.new()
	var y := WarLand.here.ford_y() + 6.0
	var banks := WarLand.banks(WarLand.here, y)
	var mid := Vector2((banks.x + banks.y) * 0.5, y)
	t.check(WarLand.wet(mid), "the spot lies in the river (%s)" % mid)
	var w := WarTread.new()
	w.dust = WarDust.new()
	w._go(mid, mid, WarTread.FOOT, false)
	t.check(w.dust.live() == 1, "a man who stands in the river has a ring round him (%d)" % w.dust.live())
	w._go(mid - Vector2(0.0, 0.4), mid, WarTread.FOOT, false)
	t.check(w.dust.live() == 5, "one who wades on throws up drops too (%d)" % w.dust.live())
	t.check(w.at(mid) == 0.0, "and the river's bed is not trodden")
	w.dust.step(WarDust.LIFE + 0.1)
	w.dust.splash(Vector2(mid.x, WarLand.here.ford_y() + WarLand.DECK_HALF + 0.3))
	t.check(w.dust.live() == 0, "close to the bridge its wall hides the water")
	w.dust.splash(Vector2(banks.x + 0.2, y))
	w.dust.splash(Vector2(banks.y - 0.2, y))
	t.check(w.dust.live() == 0, "and on the banks there is none")
	w.dust.free()
	w.free()
	WarLand.here = before


## Missed arrows stand in the ground, break under feet, and never pass their cap.
static func _arrows(t) -> void:
	var w := WarTread.new()
	var a := WarArrows.new().setup(null, w)
	for i in 100:
		a.land(Vector2(-10.0, -20.0), Vector2(5.0 + float(i % 10) * 0.2, -20.0), i % 4 == 0)
	var n := a.arrows.size()
	t.check(n > 30 and n < 80, "a part of what is loosed is found again (%d of 100)" % n)
	t.check(a.counts() == Vector2i(n, 0), "all of them stand")
	var past := true
	for one in a.arrows:
		past = past and one.at.x > 5.0
	t.check(past, "behind the man they were meant for")
	for k in 12:
		for y in 40:
			w.walk(Vector2(0.0, -25.0 + float(y) * WarTread.SPOT), Vector2(15.0, -25.0 + float(y) * WarTread.SPOT), WarTread.FOOT)
	for k in 4:
		a.tread_on()
	t.check(a.counts() == Vector2i(0, n), "where feet went over them they lie broken (%s)" % a.counts())
	a.land(Vector2.ZERO, Vector2(200.0, 0.0), false)
	a.land(Vector2.ZERO, Vector2(200.0, 0.0), false)
	a.land(Vector2(0.0, 0.0), Vector2(WarFieldFloor.WALL_X, 0.0), false)
	t.check(a.arrows.size() == n, "none stands past the map or in the wall")
	for i in 1000:
		a.land(Vector2(-10.0, -20.0), Vector2(5.0, -20.0), false)
	t.check(a.arrows.size() == WarArrows.CAP, "the oldest go once there are %d (%d)" % [WarArrows.CAP, a.arrows.size()])
	a.free()
	w.free()


## An engine's two wheels cut soft ground and leave no line on stone.
static func _ruts(t) -> void:
	var s := WarScars.new().setup(WarField.new(), null, null)
	s.dry = func(_g: Vector2) -> float: return 0.0
	s.rut(Vector2(0.0, -20.0), Vector2(2.0, -20.0))
	t.check(s._dirty_chunks.is_empty(), "hard ground takes no rut")
	s.dry = func(_g: Vector2) -> float: return 1.0
	s.rut(Vector2(0.0, -20.0), Vector2(2.0, -20.0))
	t.check(not s._dirty_chunks.is_empty(), "earth does")
	s._dirty_chunks.clear()
	s.rut(Vector2(0.0, -20.0), Vector2(2.0, -20.0), WarEngineArt.GAUGE.tower)
	t.check(not s._dirty_chunks.is_empty(), "and under broad wheels too")
	s.free()


static func _walk(t) -> void:
	var w := WarTread.new()
	w.walk(Vector2(0.0, 0.1), Vector2(4.0, 0.1), WarTread.FOOT)
	t.check(is_equal_approx(w.at(Vector2(2.0, 0.1)), float(WarTread.FOOT) / 255.0), "a man's way is trodden once (%.3f)" % w.at(Vector2(2.0, 0.1)))
	t.check(w.at(Vector2(2.0, 0.6)) == 0.0 and w.at(Vector2(4.6, 0.1)) == 0.0, "beside it and past its end nothing is")
	for i in 80:
		w.walk(Vector2(0.0, 0.1), Vector2(4.0, 0.1), WarTread.HORSE)
	t.check(w.at(Vector2(2.0, 0.1)) == 1.0, "a spot is full at 1 (%.3f)" % w.at(Vector2(2.0, 0.1)))
	var m := WarField.MAP
	for g: Vector2 in [m.position - Vector2(0.5, 0.5), m.end + Vector2(0.5, 0.5), Vector2(200.0, 0.0)]:
		w.walk(g, g, WarTread.HORSE)
		t.check(w.at(g) == 0.0, "past the map nothing is trodden (%s)" % g)
	w.walk(m.position - Vector2(3.0, 3.0), m.end + Vector2(3.0, 3.0), WarTread.HORSE)
	var img := w.texture().get_image()
	var rim := 0
	for x in img.get_width():
		rim += int(img.get_pixel(x, 0).r > 0.0) + int(img.get_pixel(x, img.get_height() - 1).r > 0.0)
	for y in img.get_height():
		rim += int(img.get_pixel(0, y).r > 0.0) + int(img.get_pixel(img.get_width() - 1, y).r > 0.0)
	t.check(rim == 0, "the picture's rim stays clean, so no mark is smeared over the country (%d)" % rim)
	w.free()


static func _count(t) -> void:
	var s := SQ._world()
	var sq: WarSquad = SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 10)], Vector2(-26.0, -20.0))
	var w := WarTread.new()
	sq.order(WarSquad.Order.HOLD, Vector2(-26.0, -20.0))
	SQ._run(s, 2.0)
	w.count(sq)
	w.count(sq)
	t.check(_sum(w) == 0.0, "men who stand leave no marks (%.2f)" % _sum(w))
	sq.order(WarSquad.Order.MARCH, Vector2(-10.0, -20.0))
	for i in 8:
		SQ._run(s, 0.5)
		w.count(sq)
	var before := _sum(w)
	t.check(before > 0.0 and w.at(sq.members()[0].ground_pos) > 0.0, "men who march do (%.2f)" % before)
	# (one is carried off by a power, another is dead)
	var p: Person = sq.members()[0]
	var home := p.ground_pos
	p.ground_pos = home + Vector2(20.0, 20.0)
	w.count(sq)
	t.check(w.at(home + Vector2(10.0, 10.0)) == 0.0, "one who was carried leaves none on his way")
	var places: Array[Vector2] = []
	for q: Person in sq.members():
		places.append(q.ground_pos)
	w.count(sq)
	for i in places.size():
		t.check(sq.members()[i].ground_pos == places[i], "counting moves nobody")
	w.free()
	SQ._done(s)


## The ranks behind the fighters are places, no figures: they tread as well.
static func _ranks(t) -> void:
	var s := SQ._world()
	var sq: WarSquad = SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 2)], Vector2(-26.0, -20.0))
	var r := WarRanks.new()
	r.setup("H1", WarSquad.SIDE_HALCYON, "crusader_footman", 2, 10, 5, 2.0)
	r.set_frame(Vector2(-6.0, 10.0), Vector2.RIGHT)
	r.refresh()
	sq.ranks = r
	var w := WarTread.new()
	w.count(sq)
	r.set_frame(Vector2(-4.0, 10.0), Vector2.RIGHT)
	r.refresh()
	r.kill(3)
	var dead := r.pos[3]
	w.count(sq)
	var trod := 0
	for i in r.size():
		trod += int(i != 3 and w.at(r.pos[i]) > 0.0)
	t.check(trod == 9, "every living rank leaves his marks (%d of 9)" % trod)
	t.check(w.at(dead) < w.at(r.pos[2]) or r.pos[3] == r.pos[2], "a dead one leaves none (%.3f, %.3f)" % [w.at(dead), w.at(r.pos[2])])
	sq.ranks = null
	w.free()
	SQ._done(s)


## Everyone's turn comes once in ROUND seconds, whatever the frame rate, and a headless run counts nothing by itself.
static func _turns(t) -> void:
	var d := CrusadeDirector.new()
	var s := SQ._world()
	for i in 7:
		d.halcyon.append(SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 2)], Vector2(-26.0, -20.0 + 4.0 * float(i)), i))
	var w := WarTread.new().watch(d)
	for i in 31:
		w.step(WarTread.ROUND / 30.0)
	t.check(w._men.size() == 14, "in half a second everyone was counted (%d of 14)" % w._men.size())
	var quiet := WarTread.new().watch(d)
	quiet._process(1.0)
	t.check(quiet._men.is_empty(), "a headless run counts nobody")
	w.free()
	quiet.free()
	SQ._done(s)


static func _sum(w: WarTread) -> float:
	var sum := 0.0
	for v in w._worn:
		sum += float(v) / 255.0
	return sum

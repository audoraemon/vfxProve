extends RefCounted
## What feet leave on the War Field (WarTread): who is counted, where nothing is ever trodden, and that counting changes nobody.

const SQ := preload("res://tests/test_war_squad.gd")


static func run(t) -> void:
	_walk(t)
	_count(t)
	_ranks(t)
	_turns(t)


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

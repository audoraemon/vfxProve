extends RefCounted
## Room for horses (WarElbows; Crusade War, the climax): where the fighters of a mounted body stand before the foes they strike. Points in, points out: no world. How it goes in a battle is test_crusade_last_charge's.


static func run(t) -> void:
	_a_front(t)
	_one_foe(t)
	_they_keep_their_places(t)
	_who_counts_first(t)


## `n` men in a wedge, the first of them `off` before the foes' front, which is the line x = 0; they come from the west.
static func _wedge(n: int, off: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in WarFormation.slots(WarUnits.H4, WarFormation.Shape.WEDGE, n):
		out.append(Vector2(-off - p.y, p.x))
	return out


static func _ids(n: int, from: int) -> PackedInt64Array:
	var out := PackedInt64Array()
	for i in n:
		out.append(from + i)
	return out


static func _look(e: WarElbows, men: PackedVector2Array, foes: PackedVector2Array, weights := []) -> void:
	var w := PackedInt32Array()
	for j in foes.size():
		w.append(int(weights[j]) if j < weights.size() else 0)
	e.look(_ids(men.size(), 100), men, _ids(foes.size(), 500), foes, w, e.out if e.on else Vector2.LEFT)


## The least way between two of their places.
static func _least(e: WarElbows) -> float:
	var at: Array = e.at.values()
	var out := INF
	for i in at.size():
		for j in range(i + 1, at.size()):
			out = minf(out, (at[i] as Vector2).distance_to(at[j]))
	return out


static func _a_front(t) -> void:
	var men := _wedge(11, 2.0)
	var foes := PackedVector2Array()
	for i in 14:
		foes.append(Vector2(0.0, float(i) * 0.7 - 4.55))  # a line of foot, closer together than horses can stand
	var e := WarElbows.new()
	_look(e, men, foes)
	var own := {}
	for id: int in e.foe:
		own[e.foe[id]] = true
	t.check(e.on and e.at.size() == 11, "every one of them has a place (%d)" % e.at.size())
	t.check(_least(e) >= WarElbows.ROOM - 0.02, "no two places are nearer than a horse's room (%.2f)" % _least(e))
	t.check(e.foe.size() >= 5 and own.size() == e.foe.size(), "they spread along the front, each on a foe of his own (%d on %d)" % [e.foe.size(), own.size()])
	var back := true
	for id: int in e.at:
		var x: float = (e.at[id] as Vector2).x
		back = back and (absf(x + WarElbows.BLADE) < 0.01 if e.foe.has(id) else x < -WarElbows.BLADE - 0.5)
	t.check(back, "who fights stands a blade's length before the front, and who has no room behind them")
	t.check(e.depth(Vector2.ZERO) > 1.0 and e.depth(Vector2.ZERO) < 9.0, "and the last of them is not far behind (%.1f)" % e.depth(Vector2.ZERO))


## One man alone is not ridden down by eleven, and those who have no foe press round the one who fights: not a file one behind the other.
static func _one_foe(t) -> void:
	var e := WarElbows.new()
	_look(e, _wedge(11, 1.0), PackedVector2Array([Vector2.ZERO]))
	t.check(e.depth(Vector2.ZERO) <= 5.0, "the ten who wait stand within five of him (%.1f; a file would be eleven deep)" % e.depth(Vector2.ZERO))
	t.check(e.foe.size() == 1 and e.at.size() == 11 and _least(e) >= WarElbows.KEEP, "one goes for one man, and the others wait behind him (%d, %.2f)" % [e.foe.size(), _least(e)])
	e.clear()
	t.check(not e.on and e.at.is_empty() and e.foe.is_empty(), "when it is over nobody has a place")


## Looked at again with nothing changed, nobody is sent anywhere else, and two such bodies stand alike.
static func _they_keep_their_places(t) -> void:
	var foes := PackedVector2Array()
	for i in 10:
		foes.append(Vector2(0.0, float(i) * 0.8 - 3.6))
	var a := WarElbows.new()
	var b := WarElbows.new()
	_look(a, _wedge(11, 2.0), foes)
	_look(b, _wedge(11, 2.0), foes)
	t.check(a.at == b.at and a.foe == b.foe, "the same men before the same foes stand alike")
	var men := PackedVector2Array()
	for i in 11:
		men.append(a.at[100 + i])
	var was := a.at.duplicate()
	var most := 0.0
	for k in 4:
		_look(a, men, foes)
		for id: int in was:
			most = maxf(most, (was[id] as Vector2).distance_to(a.at[id]))
	t.check(most < 0.02, "who stands on his place keeps it (%.2f)" % most)


## A foe of a lower weight is taken before a nearer one.
static func _who_counts_first(t) -> void:
	var e := WarElbows.new()
	_look(e, PackedVector2Array([Vector2(-1.0, 0.0)]), PackedVector2Array([Vector2.ZERO, Vector2(0.0, 2.0)]), [1, 0])
	t.check(int(e.foe.get(100, 0)) == 501, "he goes for the one who counts more, though another is nearer (%d)" % int(e.foe.get(100, 0)))

extends RefCounted
## The shared bot helpers (Tier 1 groundwork G6): GodT1.posted(), each() and lift_out(). The Warning's policy calls them (test_god_routes pins that it still
## plays; the gate's 6/6 pins that it plays the same).

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")


## A stand-in for the behaviour check: its Skylift slot is ready or not.
class FakeBc:
	extends RefCounted
	var ready := false

	func _slot_ready(_rules, _slots, _key: String) -> bool:
		return ready


static func run(t) -> void:
	_posted(t)
	_each(t)
	_lift(t)


static func _posted(t) -> void:
	var rows := GodT1.posted(["a", "b", "c"], func(w: String) -> int: return "abc".find(w), func(i: int) -> float: return [30.0, 10.0, 20.0][i])
	t.check(rows.size() == 3 and rows[0].w == "b" and rows[1].w == "c" and rows[2].w == "a", "posted: the soonest set-off first")
	t.check(int(rows[0].i) == 1 and is_equal_approx(float(rows[0].eta), 10.0), "posted: each row carries its index and its eta")
	t.check(GodT1.posted([], func(_w) -> int: return 0, func(_i) -> float: return 0.0).is_empty(), "posted: no targets, no rows")


static func _each(t) -> void:
	var seen: Array = []
	var did := GodT1.each([1, 2, 3], func(w: int) -> String:
		seen.append(w)
		return "moved %d" % w if w == 2 else "")
	t.check(did == "moved 2" and seen == [1, 2], "each: the first target a move serves, and no further")
	t.check(GodT1.each([1, 2], func(w: int) -> String: return "x%d" % w, func(w: int) -> String: return "tag %d" % w) == "x1 [tag 1]", "each: the tag follows in brackets")
	t.check(GodT1.each([1], func(_w) -> String: return "") == "" and GodT1.each([], func(_w) -> String: return "x") == "", "each: nothing served, nothing said")


static func _lift(t) -> void:
	var bc := FakeBc.new()
	var rules := Rules.new()
	var p := Person.new()
	var ctx := {"rules": rules, "slots": {}}
	t.check(GodT1.lift_out(bc, ctx, p, func(_f: Vector2) -> Vector2: return Vector2(1, 1)) == "", "lift_out: the lift not ready, nothing done")
	bc.ready = true
	t.check(GodT1.lift_out(bc, ctx, p, func(_f: Vector2) -> Vector2: return Vector2.INF, false) == "", "lift_out: no ground beyond, nothing done")
	p.free()

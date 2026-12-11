extends RefCounted
## The Cube's neutral hooks in shared code (Cube Awaken, Task 4): held time, closed casts, rite id/light, Thornwall length, the flee rule.
## Every default leaves a night as it was; CubeDirector (Task 5) overrides them.

const RD := preload("res://tests/test_raise_dead.gd")
const TW := preload("res://tests/test_thornwall.gd")


class Stub extends MissionDirector:
	var hold := false
	var open := true
	var thorn := -1.0
	var stepped := 0.0

	func holds_time() -> bool:
		return hold

	func casts_open() -> bool:
		return open

	func step(delta: float) -> void:
		stepped += delta

	func thorn_length(_at: Vector2, _dir: Vector2, length: float) -> float:
		return length if thorn < 0.0 else thorn


static func run(t) -> void:
	var made := RD._setup()
	var crowd: Crowd = made[0]
	var rules := Rules.new().setup(PackedStringArray(["deathmark"]), null, made[1], made[3], made[0], made[6], MissionBook.last_judgement())
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline:
		return null
	var stub := Stub.new()
	rules.director = stub
	rules.might = MightPool.make(20)
	rules.might.value = 5.0
	var refused: Array = []
	rules.cast_refused.connect(func(_slot: int, reason: String): refused.append(reason))
	stub.hold = true
	rules._cooldowns[0] = 3.0
	var t0 := rules.time_left
	var m0 := rules._mission_elapsed
	var cd := rules._cooldowns.duplicate()
	rules.advance(5.0)
	t.check(rules.time_left == t0 and rules._mission_elapsed == m0 and rules.might.value == 5.0 and rules._cooldowns == cd,
		"held: clock, Might and cooldowns frozen")
	t.check(stub.stepped >= 5.0, "the director still steps while time is held")
	stub.open = false
	rules._cooldowns[0] = 0.0
	t.check(rules.cast(0, Vector2.ZERO) == null and not refused.is_empty() and refused[-1] == "plan" and rules.might.value == 5.0,
		"no cast while closed, nothing paid")
	stub.open = true
	stub.hold = false
	rules.advance(5.0)
	t.check(rules.time_left < t0 and rules.might.value > 5.0, "released: all run again")

	var d := MissionDirector.new()
	t.check(not d.holds_time() and d.casts_open() and d.rite_id() == "" and d.rite_light() == Vector2.INF
		and d.thorn_length(Vector2.ZERO, Vector2.RIGHT, 3.0) == 3.0, "neutral defaults")

	var p: Person = crowd.citizens[0]
	t.check(crowd.flee_point(p, Vector2(3, 4)) == Vector2(3, 4), "no flee rule: the wanted point")
	crowd.flee_rule = func(_who: Person, want: Vector2) -> Vector2:
		return want + Vector2(1, 0)
	t.check(crowd.flee_point(p, Vector2(3, 4)) == Vector2(4, 4), "a flee rule answers instead")
	crowd.flee_rule = Callable()

	var base := ThornwallFx.rects(Vector2(5, 5), Vector2.RIGHT)
	t.check(base.size() == 5 and is_equal_approx(base[0].get_center().x, 5.0 - 1.2) and is_equal_approx(base[4].get_center().x, 5.0 + 1.2),
		"default Thornwall layout: 5 x 0.6")
	for len in [1.0, 1.7, 2.4, 4.5]:
		var rs := ThornwallFx.rects(Vector2(5, 5), Vector2.RIGHT, len)
		var gapless := rs.size() == ceili(len / ThornwallFx.SEG - 0.0001)
		for i in rs.size() - 1:
			gapless = gapless and rs[i + 1].get_center().x - rs[i].get_center().x <= ThornwallFx.SEG + 0.0001
		var span := rs[-1].get_center().x - rs[0].get_center().x + ThornwallFx.SEG
		t.check(gapless and span >= len - 0.0001, "Thornwall of %.1f has no gaps (%d segments)" % [len, rs.size()])

	rules.free()
	RD._done(made)
	_real_wall(t)


## A real Thornwall under a director that says 4.0: the wall that grows spans 4.0 with no gaps (R16's wiring, not only rects()).
static func _real_wall(t) -> void:
	var made := TW._setup()
	var ctx: FxContext = made[5]
	var r := Rules.new()
	var d := Stub.new()
	d.thorn = 4.0
	r.director = d
	ctx.rules = r
	var fx: ThornwallFx = FxTimeline.cast(load("res://src/fx/control/thornwall.gd"), ctx, Vector2(2.75, 11.25), {"dir": Vector2(1, 0)})
	var xs: Array[float] = []
	for s in fx.segments:
		xs.append(s.center().x)
	xs.sort()
	var gapless := not xs.is_empty()
	for i in xs.size() - 1:
		gapless = gapless and xs[i + 1] - xs[i] <= ThornwallFx.SEG + 0.0001
	t.check(gapless and xs.size() == 7 and xs[-1] - xs[0] + ThornwallFx.SEG >= 4.0 - 0.0001 and xs[-1] - xs[0] + ThornwallFx.SEG < 4.0 + ThornwallFx.SEG,
		"a real Thornwall under a 4.0 director spans 4.0, no gaps (%d segments)" % xs.size())
	fx.free()
	ctx.rules = null
	r.free()
	TW._done(made)

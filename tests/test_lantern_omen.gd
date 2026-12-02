extends RefCounted
## The Lantern's omen kind (Tier 2 groundwork, the user's bell ruling for The Three Omens): the toll calls the director and says its own
## banner, and the Lantern never turns -- no beam, no Bearer, no Gaze, no clock change. The watch kind is the control.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const DT := 0.05


## A director that counts its tolls.
class Counting:
	extends MissionDirector
	var tolls := 0

	func on_toll() -> void:
		tolls += 1


static func run(t) -> void:
	_calls_director(t)
	_never_turns(t)
	_watch_control(t)


## A bell-ringers town with a counting director, a Gaze, and a Lantern of `kind`.
static func _world(kind: String) -> Dictionary:
	var def := MissionBook.bell_ringers()
	def.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [HeraldObjective.new()]
		return out
	var d := Counting.new()
	var s := Kit.world(def, d)
	d.gaze = GazeMeter.new()
	var lw := LanternWatch.new().setup(s.rules, s.crowd, s.town, null, kind)
	(s.rules as Rules).lantern = lw
	s["lw"] = lw
	return s


static func _ring(s: Dictionary) -> void:
	var bell: BellNetwork = (s.crowd as Crowd).bell
	bell.state = BellNetwork.State.CLIMBING
	bell._ring()


static func _run(s: Dictionary, seconds: float) -> void:
	for i in roundi(seconds / DT):
		(s.rules as Rules).advance(DT)


static func _calls_director(t) -> void:
	var s := _world(LanternWatch.KIND_OMEN)
	var lw: LanternWatch = s.lw
	var d: Counting = s.d
	_ring(s)
	t.check(d.tolls == 1 and lw.tolled and lw.tolled_at >= 0.0, "an omen toll calls the director's on_toll once and latches")
	lw.on_toll()
	(s.crowd as Crowd).unring_bell()
	_ring(s)
	t.check(d.tolls == 1, "and a second toll calls it no more")
	t.check((s.banners as Array).count(LanternWatch.OMEN_BANNER) == 1 and LanternWatch.OMEN_BANNER == "THE BELL TOLLS - MORE PRIESTS COME"
		and not (s.banners as Array).has(LanternWatch.TOLL_BANNER), "the omen toll's banner is its own, said once")
	Kit.done(s)


static func _never_turns(t) -> void:
	var s := _world(LanternWatch.KIND_OMEN)
	var lw: LanternWatch = s.lw
	var r: Rules = s.rules
	var gaze: float = (s.d as MissionDirector).gaze.value
	_ring(s)
	_run(s, LanternBearer.AFTER + 5.0)
	t.check(lw.stage == LanternWatch.Stage.ASLEEP and is_equal_approx(lw.rate(), 1.0) and is_equal_approx(r.clock_rate, 1.0),
		"an omen toll leaves the Lantern's stage and clock rate alone")
	t.check(not lw.light.on and lw.bearer == null and lw._bearer_due == INF
		and is_equal_approx((s.d as MissionDirector).gaze.value, gaze), "no beam, no Bearer scheduled or sent, no Gaze added")
	t.check(lw.strip_rows().is_empty() and lw.tags().is_empty(), "and the strip advertises no Bearer")
	Kit.done(s)


static func _watch_control(t) -> void:
	var s := _world(LanternWatch.KIND_WATCH)
	var lw: LanternWatch = s.lw
	_ring(s)
	t.check((s.d as Counting).tolls == 1 and lw.stage == LanternWatch.Stage.STIRRING and lw.light.on and lw._bearer_due < INF
		and is_equal_approx(lw.rate(), 1.5) and (s.banners as Array).has(LanternWatch.TOLL_BANNER), "a watch toll still turns the Lantern")
	_run(s, LanternBearer.AFTER + 5.0)
	t.check(lw.bearer != null, "(and its Bearer sets out in the same stretch the omen's never does)")
	Kit.done(s)

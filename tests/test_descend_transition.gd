extends RefCounted
## Descend transition Task 1: the DescendTransition node's phase machine on a hand-driven clock (pull, sky, dive, idle), the clouds'
## minimum and the short mode's none, skip() in each phase, the 20 s fallback (it lifts the clouds even with no dive asked for), the dive's
## driver (called every dive frame with a t that never goes back, from 0 to exactly 1; once with 1 when short; 1 after a skip), the
## headless no-op, the info line, the fall's shape and the dive's zoom (the intro's zoom at the end, a small settle before it).

const DT := 1.0 / 60.0


static func run(t) -> void:
	_headless_noop(t)
	DescendTransition.test_force = true
	_phases(t)
	_chamber_hold(t)
	_minimum(t)
	_short(t)
	_skip(t)
	_fallback(t)
	_driver(t)
	_busy(t)
	DescendTransition.test_force = false
	_info_line(t)
	_fall(t)
	_zoom(t)


static func _make() -> DescendTransition:
	var d := DescendTransition.new()
	d.manual_clock = true
	return d


static func _info(look := Town.Look.NIGHT, chamber := false) -> Dictionary:
	return {"title": "The Warning", "line": DescendTransition.info_line(look, 1), "look": look, "chamber": chamber}


## Steps the clock by `seconds` in frames of DT.
static func _run_for(d: DescendTransition, seconds: float) -> void:
	var n := int(ceil(seconds / DT))
	for i in n:
		d.advance(DT)


## A driver that records every t it is given (the array is shared, so the test reads it back).
static func _recorder(seen: Array) -> Callable:
	return func(x: float) -> void: seen.append(x)


static func _headless_noop(t) -> void:
	DescendTransition.test_force = false
	var d := _make()
	t.check(not DescendTransition.active(), "headless and not forced: the transition is off")
	d.pull_up(_info())
	t.check(d.phase() == DescendTransition.Phase.IDLE and not d.visible, "headless: pull_up() does nothing")
	var seen := []
	d.dive(_recorder(seen))
	t.check(d.phase() == DescendTransition.Phase.IDLE and seen.is_empty(), "headless: dive() does nothing, the driver is never called")
	d.free()


static func _phases(t) -> void:
	var d := _make()
	t.check(DescendTransition.active(), "forced: the transition is on")
	t.check(d.phase() == DescendTransition.Phase.IDLE and not d.visible, "a new transition is idle and hidden")
	t.check(d.layer == DescendTransition.LAYER and d.layer > 100, "it draws above the Fader (layer 100)")
	t.check(d.process_mode == Node.PROCESS_MODE_ALWAYS, "it runs while the mission is frozen")
	d.pull_up(_info())
	t.check(d.phase() == DescendTransition.Phase.PULL and d.visible, "pull_up starts the pull and shows the node")
	_run_for(d, DescendTransition.PULL_SECONDS - 0.05)
	t.check(d.phase() == DescendTransition.Phase.PULL, "still pulling just before PULL_SECONDS")
	_run_for(d, 0.1)
	t.check(d.phase() == DescendTransition.Phase.SKY, "then the sky")
	var seen := []
	d.dive(_recorder(seen))
	_run_for(d, 0.5)
	t.check(d.phase() == DescendTransition.Phase.SKY and seen.is_empty(), "dive() waits: not ready yet, the camera not touched")
	d.set_ready()
	_run_for(d, DescendTransition.MIN_SKY)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "ready and past the minimum: the dive")
	t.check(not seen.is_empty() and seen[0] == 0.0, "the driver is called as the dive begins, with 0")
	_run_for(d, DescendTransition.DIVE_SECONDS + 0.05)
	t.check(d.phase() == DescendTransition.Phase.IDLE and not d.visible, "after the dive: idle and hidden")
	t.check(seen[seen.size() - 1] == 1.0, "the driver's last t is exactly 1")
	d.free()


static func _chamber_hold(t) -> void:
	var d := _make()
	d.pull_up(_info(Town.Look.NIGHT, true))
	_run_for(d, DescendTransition.PULL_SECONDS + 0.05)
	t.check(d.phase() == DescendTransition.Phase.PULL, "the god flow's Chamber hold comes before the vortex")
	_run_for(d, DescendTransition.CHAMBER_HOLD)
	t.check(d.phase() == DescendTransition.Phase.SKY, "then the sky after hold + pull")
	d.free()


static func _minimum(t) -> void:
	var d := _make()
	d.pull_up(_info())
	_run_for(d, DescendTransition.PULL_SECONDS + 0.05)
	d.set_ready()  # ready at once: the clouds still stay MIN_SKY
	d.dive(Callable())
	_run_for(d, DescendTransition.MIN_SKY - 0.1)
	t.check(d.phase() == DescendTransition.Phase.SKY, "ready early: the clouds stay until the minimum")
	_run_for(d, 0.15)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "the minimum passed: the dive")
	# A long frozen frame (the town's build) counts toward the minimum: the clouds do not stay a second more after it.
	var d2 := _make()
	d2.pull_up(_info())
	_run_for(d2, DescendTransition.PULL_SECONDS + 0.05)
	d2.dive(Callable())
	d2.advance(1.4)
	d2.set_ready()
	d2.advance(DT)
	t.check(d2.phase() == DescendTransition.Phase.DIVE, "a frozen build longer than the minimum: the dive right after ready")
	d.skip()
	d2.skip()
	d.free()
	d2.free()


static func _short(t) -> void:
	var d := _make()
	d.pull_up(_info(), true)
	t.check(d.phase() == DescendTransition.Phase.SKY, "short: no vortex, the sky at once")
	var seen := []
	d.dive(_recorder(seen))
	d.set_ready()
	d.advance(DT)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "short: no minimum on the clouds")
	_run_for(d, DescendTransition.SHORT_FADE + 0.05)
	t.check(d.phase() == DescendTransition.Phase.IDLE, "short: a %.1f s cloud fade, then idle" % DescendTransition.SHORT_FADE)
	t.check(seen == [1.0], "short: the driver is called once, with 1 (got %s)" % [seen])
	d.free()


static func _skip(t) -> void:
	var d := _make()
	d.skip()
	t.check(d.phase() == DescendTransition.Phase.IDLE, "skip() while idle does nothing")
	d.pull_up(_info())
	d.advance(0.1)
	d.skip()
	t.check(d.phase() == DescendTransition.Phase.SKY, "skip() in the pull jumps to the sky")
	d.skip()
	d.advance(0.1)
	t.check(d.phase() == DescendTransition.Phase.SKY, "skip() on the clouds does nothing: they wait for the town")
	var seen := []
	d.dive(_recorder(seen))
	d.set_ready()
	_run_for(d, DescendTransition.MIN_SKY)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "the dive began")
	d.advance(0.2)
	var before := seen.size()
	d.skip()
	t.check(d.phase() == DescendTransition.Phase.IDLE, "skip() in the dive lands at once")
	t.check(seen.size() == before + 1 and seen[seen.size() - 1] == 1.0, "and the driver is given 1: the camera lands where the intro begins")
	d.free()


static func _fallback(t) -> void:
	var d := _make()
	d.pull_up(_info())
	_run_for(d, DescendTransition.PULL_SECONDS + 0.05)
	d.advance(DescendTransition.READY_FALLBACK - 0.5)
	t.check(d.phase() == DescendTransition.Phase.SKY and not d.is_ready_set(), "no ready yet before the fallback")
	d.advance(0.6)
	t.check(d.is_ready_set(), "the fallback sets ready itself after READY_FALLBACK")
	t.check(d.phase() == DescendTransition.Phase.DIVE, "and lifts the clouds over whatever is there, with no dive asked for")
	_run_for(d, DescendTransition.DIVE_SECONDS + 0.05)
	t.check(d.phase() == DescendTransition.Phase.IDLE and not d.visible, "the screen never sticks")
	d.free()


## The driver: every dive frame, t never going back, 0 to exactly 1.
static func _driver(t) -> void:
	var d := _make()
	var seen := []
	d.pull_up(_info())
	d.skip()
	d.set_ready()
	d.dive(_recorder(seen))
	_run_for(d, DescendTransition.MIN_SKY + 0.001)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "the dive began")
	var frames := 1  # the frame it began on
	while d.phase() == DescendTransition.Phase.DIVE and frames < 1000:
		d.advance(DT)
		frames += 1
	t.check(seen.size() == frames, "the driver is called on every dive frame (%d calls, %d frames)" % [seen.size(), frames])
	var mono := true
	for i in range(1, seen.size()):
		if float(seen[i]) < float(seen[i - 1]):
			mono = false
	t.check(mono, "t never goes back")
	t.check(seen[0] == 0.0 and seen[seen.size() - 1] == 1.0, "t runs from 0 to exactly 1")
	var split_frames := int(DescendTransition.SPLIT_SECONDS / DT) - 1
	t.check(float(seen[split_frames]) == 0.0, "through the split the camera waits far above")
	t.check(float(seen[split_frames + 6]) > 0.0, "then it falls")
	d.free()


static func _busy(t) -> void:
	var d := _make()
	d.pull_up(_info())
	d.pull_up(_info(Town.Look.DAY))
	t.check(d.phase() == DescendTransition.Phase.PULL, "a second pull_up while running is ignored")
	d.skip()
	d.set_ready()
	d.dive(Callable())
	_run_for(d, DescendTransition.MIN_SKY + 0.05)
	d.pull_up(_info())
	t.check(d.phase() == DescendTransition.Phase.DIVE, "a pull_up during the dive does not restart it")
	d.skip()
	t.check(d.phase() == DescendTransition.Phase.IDLE, "and the dive still ends")
	d.free()


static func _info_line(t) -> void:
	t.check(DescendTransition.info_line(Town.Look.NIGHT, 2) == "Night · Tier 2", "NIGHT: \"Night · Tier 2\"")
	t.check(DescendTransition.info_line(Town.Look.DAY, 1) == "Day · Tier 1", "DAY: \"Day · Tier 1\"")
	t.check(DescendTransition.info_line(Town.Look.DAY, 1, "Veil") == "Day · Tier 1 · Veil", "a God Night names its god")
	t.check(DescendTransition.info_line(Town.Look.CURRENT, 3) == "Tier 3", "CURRENT names no time of day")
	t.check(UiTheme.base_font().has_char("·".unicode_at(0)), "the pixel font has the middle dot")
	t.check(DescendTransition.palette_key(Town.Look.NIGHT) == "night", "NIGHT: moonlit clouds")
	t.check(DescendTransition.palette_key(Town.Look.DAY) == "day" and DescendTransition.palette_key(Town.Look.CURRENT) == "day",
		"DAY and CURRENT: gold clouds")


static func _fall(t) -> void:
	var f := func(x: float) -> float: return DescendTransition.fall(x)
	t.check(f.call(0.6) - f.call(0.5) > 2.0 * (f.call(1.0) - f.call(0.9)), "the fall is fast in the middle and brakes at the end")
	t.check(f.call(0.1) < 0.05, "and starts slowly")
	var b := DescendTransition.FALL_BRAKE_AT
	var v1: float = (f.call(b) - f.call(b - 0.001)) / 0.001
	var v2: float = (f.call(b + 0.001) - f.call(b)) / 0.001
	t.near(v1, v2, 0.05, "no jolt where the brake begins")
	t.near(f.call(1.0), 1.0, 0.0001, "the fall ends at 1")
	var split := DescendTransition.split_share()
	t.near(split * DescendTransition.DIVE_SECONDS, DescendTransition.SPLIT_SECONDS, 0.0001, "the split comes first")
	t.check(DescendTransition.dive_t(split * 0.9) == 0.0 and DescendTransition.dive_t(split + 0.1) > 0.0, "t waits through the split, then rises")
	t.check(DescendTransition.dive_t(1.0) == 1.0, "and ends at 1")
	t.check(DescendTransition.Z_NEAR < DescendTransition.Z_FAR and DescendTransition.Z_FAR < DescendTransition.Z_MIST \
		and DescendTransition.Z_MIST < DescendTransition.CAM_END and DescendTransition.CAM_END < DescendTransition.Z_SKY,
		"near, far band, mist: the camera passes them in that order, never the sky")


static func _zoom(t) -> void:
	t.check(DescendTransition.DIVE_TO_ZOOM == Mission.INTRO_FROM_ZOOM, "the dive ends on the zoom the intro sweep begins at")
	t.check(DescendTransition.DIVE_FROM_ZOOM == Settings.ZOOM_OUT_FAR, "it starts at the player's furthest zoom-out (ground drawn out to there)")
	t.near(DescendTransition.dive_zoom(0.0), DescendTransition.DIVE_FROM_ZOOM, 0.0001, "t 0: far above")
	t.near(DescendTransition.dive_zoom(1.0), DescendTransition.DIVE_TO_ZOOM, 0.000001, "t 1: exactly the intro's zoom")
	var peak := 0.0
	for i in 101:
		peak = maxf(peak, DescendTransition.dive_zoom(float(i) / 100.0))
	t.check(peak > DescendTransition.DIVE_TO_ZOOM and peak < DescendTransition.DIVE_TO_ZOOM * 1.05, "the landing runs a hair past and settles back")

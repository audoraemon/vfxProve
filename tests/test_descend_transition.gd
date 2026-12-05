extends RefCounted
## Descend transition Task 1: the DescendTransition node's phase machine on a hand-driven clock (pull, sky, dive, idle), the clouds'
## minimum and the short mode's none, skip() in each phase, the 20 s fallback (it lifts the clouds even with no dive asked for), the dive
## putting the display back exactly as found, the headless no-op, the info line, and the dive's pose ending on the identity.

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
	_restore(t)
	_busy(t)
	DescendTransition.test_force = false
	_info_line(t)
	_pose(t)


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


static func _headless_noop(t) -> void:
	DescendTransition.test_force = false
	var d := _make()
	t.check(not DescendTransition.active(), "headless and not forced: the transition is off")
	d.pull_up(_info())
	t.check(d.phase() == DescendTransition.Phase.IDLE and not d.visible, "headless: pull_up() does nothing")
	var r := TextureRect.new()
	d.dive(r)
	t.check(d.phase() == DescendTransition.Phase.IDLE and r.material == null, "headless: dive() does nothing")
	r.free()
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
	var r := TextureRect.new()
	d.dive(r)
	_run_for(d, 0.5)
	t.check(d.phase() == DescendTransition.Phase.SKY, "dive() waits: not ready yet")
	d.set_ready()
	_run_for(d, DescendTransition.MIN_SKY)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "ready and past the minimum: the dive")
	t.check(r.material is ShaderMaterial, "the dive draws the display through the tilted-plane shader")
	_run_for(d, DescendTransition.DIVE_SECONDS + 0.05)
	t.check(d.phase() == DescendTransition.Phase.IDLE and not d.visible, "after the dive: idle and hidden")
	t.check(r.material == null, "the dive's material is removed")
	r.free()
	d.free()


static func _chamber_hold(t) -> void:
	var d := _make()
	d.pull_up(_info(Town.Look.NIGHT, true))
	_run_for(d, DescendTransition.PULL_SECONDS + 0.05)
	t.check(d.phase() == DescendTransition.Phase.PULL, "the god flow's Chamber hold comes before the vortex")
	_run_for(d, DescendTransition.CHAMBER_HOLD)
	t.check(d.phase() == DescendTransition.Phase.SKY, "then the sky after hold + pull")
	d.skip()
	d.free()


static func _minimum(t) -> void:
	var d := _make()
	d.pull_up(_info())
	_run_for(d, DescendTransition.PULL_SECONDS + 0.05)
	d.set_ready()  # ready at once: the clouds still stay MIN_SKY
	var r := TextureRect.new()
	d.dive(r)
	_run_for(d, DescendTransition.MIN_SKY - 0.1)
	t.check(d.phase() == DescendTransition.Phase.SKY, "ready early: the clouds stay until the minimum")
	_run_for(d, 0.15)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "the minimum passed: the dive")
	# A long frozen frame (the town's build) counts toward the minimum: the clouds do not stay a second more after it.
	var d2 := _make()
	d2.pull_up(_info())
	_run_for(d2, DescendTransition.PULL_SECONDS + 0.05)
	d2.dive(r)
	d2.advance(1.4)
	d2.set_ready()
	d2.advance(DT)
	t.check(d2.phase() == DescendTransition.Phase.DIVE, "a frozen build longer than the minimum: the dive right after ready")
	d.skip()
	d2.skip()
	r.free()
	d.free()
	d2.free()


static func _short(t) -> void:
	var d := _make()
	d.pull_up(_info(), true)
	t.check(d.phase() == DescendTransition.Phase.SKY, "short: no vortex, the sky at once")
	var r := TextureRect.new()
	d.dive(r)
	d.set_ready()
	d.advance(DT)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "short: no minimum on the clouds")
	t.check(r.material == null, "short: no tilted dive, the display is not touched")
	_run_for(d, DescendTransition.SHORT_FADE + 0.05)
	t.check(d.phase() == DescendTransition.Phase.IDLE, "short: a %.1f s cloud fade, then idle" % DescendTransition.SHORT_FADE)
	r.free()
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
	var r := TextureRect.new()
	d.dive(r)
	d.set_ready()
	_run_for(d, DescendTransition.MIN_SKY)
	t.check(d.phase() == DescendTransition.Phase.DIVE, "the dive began")
	d.advance(0.2)
	d.skip()
	t.check(d.phase() == DescendTransition.Phase.IDLE and r.material == null, "skip() in the dive lands at once, the display put back")
	r.free()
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


static func _restore(t) -> void:
	var d := _make()
	var r := TextureRect.new()
	var mat := CanvasItemMaterial.new()
	r.material = mat
	r.position = Vector2(3.0, 7.0)
	r.scale = Vector2(1.0, 1.0)
	r.pivot_offset = Vector2(11.0, 13.0)
	r.size = Vector2(640.0, 360.0)
	d.pull_up(_info())
	d.skip()
	d.set_ready()
	d.dive(r)
	_run_for(d, DescendTransition.MIN_SKY + 0.05)
	t.check(r.material != mat and r.material is ShaderMaterial, "mid-dive the display wears the dive shader")
	r.size = Vector2(697.0, 360.0)  # the window resized mid-dive: WorldView gives the display the new size
	_run_for(d, DescendTransition.DIVE_SECONDS + 0.05)
	t.check(r.material == mat, "the display's own material is put back")
	t.check(r.position == Vector2(3.0, 7.0) and r.scale == Vector2.ONE and r.pivot_offset == Vector2(11.0, 13.0),
		"position, scale and pivot exactly as found")
	t.check(r.size == Vector2(697.0, 360.0), "the new layout's size is kept")
	# A display freed during the dive: the transition still ends.
	var gone := TextureRect.new()
	d.pull_up(_info())
	d.skip()
	d.set_ready()
	d.dive(gone)
	_run_for(d, DescendTransition.MIN_SKY + 0.05)
	gone.free()
	_run_for(d, DescendTransition.DIVE_SECONDS + 0.05)
	t.check(d.phase() == DescendTransition.Phase.IDLE, "a display freed mid-dive: the transition still ends")
	r.free()
	d.free()


static func _busy(t) -> void:
	var d := _make()
	d.pull_up(_info())
	d.pull_up(_info(Town.Look.DAY))
	t.check(d.phase() == DescendTransition.Phase.PULL, "a second pull_up while running is ignored")
	d.skip()
	d.set_ready()
	var a := TextureRect.new()
	d.dive(a)
	_run_for(d, DescendTransition.MIN_SKY + 0.05)
	d.pull_up(_info())
	t.check(d.phase() == DescendTransition.Phase.DIVE, "a pull_up during the dive does not restart it")
	d.skip()
	t.check(d.phase() == DescendTransition.Phase.IDLE, "and the dive still ends")
	a.free()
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


static func _pose(t) -> void:
	var p0 := DescendTransition.dive_pose(0.0)
	var p1 := DescendTransition.dive_pose(1.0)
	t.near(p0.zoom, DescendTransition.DIVE_FROM_SCALE, 0.0001, "the dive starts at DIVE_FROM_SCALE")
	t.check(p0.tilt > 0.5, "the dive starts steeply tilted")
	t.check(DescendTransition.DIVE_SECONDS > 1.5 and DescendTransition.DIVE_FROM_SCALE < 0.2, "a long fall from far above")
	var split := DescendTransition.split_share()
	t.near(split * DescendTransition.DIVE_SECONDS, DescendTransition.SPLIT_SECONDS, 0.0001, "the split comes first")
	t.near(DescendTransition.dive_pose(split * 0.9).zoom, DescendTransition.DIVE_FROM_SCALE, 0.0001,
		"through the split the town waits far below")
	t.check(DescendTransition.dive_pose(split + 0.1).zoom > DescendTransition.DIVE_FROM_SCALE, "then it falls")
	t.check(DescendTransition.Z_NEAR < DescendTransition.Z_FAR and DescendTransition.Z_FAR < DescendTransition.Z_MIST 		and DescendTransition.Z_MIST < DescendTransition.CAM_END and DescendTransition.CAM_END < DescendTransition.Z_SKY,
		"near, far band, mist: the camera passes them in that order, never the sky")
	t.check(p1.zoom == 1.0 and p1.tilt == 0.0 and p1.lift == 0.0, "the dive ends on the identity")
	var mid := DescendTransition.dive_pose(0.5)
	t.check(mid.zoom > p0.zoom and mid.zoom < 1.0 and mid.tilt < p0.tilt, "the pose eases between")
	t.near(p0.haze, DescendTransition.DIVE_HAZE, 0.0001, "the far town starts under the sky's haze")
	t.check(p1.haze == 0.0, "and lands clear")
	var share := DescendTransition.fall_share()
	t.near(DescendTransition.dive_pose(share).zoom, DescendTransition.DIVE_OVERSHOOT, 0.0001, "the fall ends just past the iso view")
	t.near((1.0 - share) * DescendTransition.DIVE_SECONDS, DescendTransition.DIVE_SETTLE, 0.0001, "and settles over DIVE_SETTLE")
	t.check(DescendTransition.dive_pose(share + (1.0 - share) * 0.5).zoom < DescendTransition.DIVE_OVERSHOOT, "settling down to 1")
	# Fast through the middle, braking at the end: the fall covers more in its middle tenth than in its last tenth.
	var f := func(x: float) -> float: return DescendTransition.fall(x)
	t.check(f.call(0.6) - f.call(0.5) > 2.0 * (f.call(1.0) - f.call(0.9)), "the fall is fast in the middle and brakes at the end")
	t.check(f.call(0.1) < 0.05, "and starts slowly")
	var b := DescendTransition.FALL_BRAKE_AT
	var v1: float = (f.call(b) - f.call(b - 0.001)) / 0.001
	var v2: float = (f.call(b + 0.001) - f.call(b)) / 0.001
	t.near(v1, v2, 0.05, "no jolt where the brake begins")
	t.near(f.call(1.0), 1.0, 0.0001, "the fall ends at 1")
	t.check(DescendTransition.ease_in_out_cubic(0.0) == 0.0 and DescendTransition.ease_in_out_cubic(1.0) == 1.0, "the ease's ends")

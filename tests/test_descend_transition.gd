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
	_chamber_card_symbol(t)
	_minimum(t)
	_short(t)
	_skip(t)
	_fallback(t)
	_driver(t)
	_busy(t)
	_beats(t)
	_dive_sounds(t)
	_skip_sounds(t)
	_time_scale(t)
	DescendTransition.test_force = false
	_info_line(t)
	for area in [Vector2(1920, 1080), Vector2(1280, 720), Vector2(2560, 1080)]:
		var cr := DescendTransition.chamber_card_rect(area)
		t.check(Rect2(Vector2.ZERO, area).encloses(cr) and cr.get_center().distance_to(area * DescendTransition.CENTRE_CHAMBER) < 1.0, "the card sits at the vortex centre in %s (%s)" % [area, cr])
	_fall(t)
	_zoom(t)
	_pieces(t)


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


## The vortex card wears the mission's own symbol (not the Hunt's), and its control is one of the art viewport's full-area controls.
static func _chamber_card_symbol(t) -> void:
	var d := _make()
	var info := _info(Town.Look.NIGHT, true)
	info["card"] = {"id": "warning", "tier": 1, "dark": false, "god": "ruin", "name": "The Warning", "type": TierBook.type_of("warning")}
	d.pull_up(info)
	d._build()  # headless pull_up builds nothing: build the art viewport by hand
	t.check(d._chamber_card != null and d._controls().has(d._chamber_card), "the chamber card exists and is one of the art controls")
	var f := DescendTransition.chamber_face(info.card)
	t.check(f.symbol == "intercept", "the Warning's vortex card wears its own symbol (%s)" % [f.symbol])
	var marked := (info["card"] as Dictionary).duplicate()
	marked.merge({"look": "day", "cleared": true, "best": "4:32"})
	var mf := DescendTransition.chamber_face(marked)
	t.check(mf.look == "day" and mf.cleared and mf.best == "4:32", "the vortex card keeps the picked card's sky, laurel and best time")
	var crusade := {"id": "warning", "tier": 1, "dark": true, "god": "ruin", "name": "Crusade", "type": "Crusade"}
	t.check(DescendTransition.chamber_face(crusade).symbol == "crusade", "a crusade card wears the crusade symbol")
	d.skip()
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
	var lead_frames := int((DescendTransition.ANTICIPATION + DescendTransition.PART_LEAD) / DT) - 1
	t.check(float(seen[lead_frames]) == 0.0, "through the breath and the walls' first parting the camera waits far above")
	t.check(float(seen[lead_frames + 6]) > 0.0, "then it falls")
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
	var start := DescendTransition.fall_start()
	t.near(start * DescendTransition.DIVE_SECONDS, DescendTransition.ANTICIPATION + DescendTransition.PART_LEAD, 0.0001,
		"the breath and the walls' first parting come first")
	t.check(DescendTransition.dive_t(start * 0.9) == 0.0 and DescendTransition.dive_t(start + 0.1) > 0.0, "t waits until the fall starts, then rises")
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
	var mono := true
	var last := 0.0
	for i in 1001:
		var z := DescendTransition.dive_zoom(float(i) / 1000.0)
		peak = maxf(peak, z)
		mono = mono and z >= last
		last = z
	t.check(peak <= DescendTransition.DIVE_TO_ZOOM and mono, "the landing eases onto the intro's zoom: never past it, never back (no overshoot, no dip)")
	t.check(DescendTransition.dive_zoom(DescendTransition.dive_t(1.0)) == DescendTransition.DIVE_TO_ZOOM, "and the dive ends exactly on it")


## A transition already in its dive (pulled, skipped to the sky, ready, past the minimum), recording the driver into `seen`.
static func _diving(seen: Array, short := false) -> DescendTransition:
	var d := _make()
	d.pull_up(_info(), short)
	d.skip()
	d.set_ready()
	d.dive(_recorder(seen))
	_run_for(d, DescendTransition.MIN_SKY + 0.001)
	return d


## Pass A's beats in order (rounds 2-3: no added light, nothing at the centre, the clouds move aside): the walls' breath before they part,
## then each wall moving off its own side, the clouds' shadows through the fall, the falling mist, all gone at the landing; the whole
## dive at most 0.3 s longer than before pass A (2.0 s).
static func _beats(t) -> void:
	var D := DescendTransition
	var ant := D.ANTICIPATION
	t.check(ant >= 0.2 and ant <= 0.3, "the breath is about 0.25 s (%.2f)" % ant)
	t.check(D.DIVE_SECONDS <= 2.0 + 0.3 + 0.0001, "pass A lengthens the dive by at most 0.3 s (%.2f s)" % D.DIVE_SECONDS)
	t.near((1.0 - D.fall_start()) * D.DIVE_SECONDS, 1.5, 0.0001, "the fall itself is as long as before (1.5 s)")
	t.check(D.anticipation(0.0) == 0.0 and D.anticipation(ant * 0.5) > 0.0 and D.anticipation(ant) == 1.0,
		"the walls breathe outward before they part")
	t.check(D.bulge(0.0) == 0.0 and D.bulge(ant) == D.BULGE and D.BULGE > 0.0 and D.BULGE < 0.05, "they swell only a little")
	t.check(D.BREATH > 0.0 and D.BREATH < 0.05, "and ease out only a little")
	t.check(D.part(ant - 0.01) == 0.0 and D.part(ant + 0.05) > 0.0, "the parting begins after the breath")
	# Each wall moves aside, off its own side, never back: every depth layer, all through the dive; the front faster than the back.
	var mono := true
	var outward := true
	for li in D.WALL_LAYERS.size():
		for side: float in [-1.0, 1.0]:
			var last := 0.0
			for i in 221:
				var u := D.DIVE_SECONDS * float(i) / 220.0
				var x := D.wall_shift(u, side, li) * side
				mono = mono and x >= last - 0.000001
				outward = outward and x >= 0.0
				last = x
	t.check(mono and outward, "each wall layer moves off its own side, never back toward the centre")
	var front := D.WALL_LAYERS.size() - 1
	t.check(absf(D.wall_shift(ant + 0.4, -1.0, front)) > absf(D.wall_shift(ant + 0.4, -1.0, 0)), "the front layer moves faster than the back (parallax)")
	t.check(absf(D.wall_shift(ant + D.PART_SECONDS, -1.0, front)) >= 0.8 and D.wall_shift(ant + D.PART_SECONDS, 1.0, front) >= 0.8,
		"the front walls are off the screen when their parting is done")
	t.check(D.WALL_LAYERS.size() >= 2 and D.WALL_LAYERS.size() <= 3, "2-3 depth layers")
	t.check(D.ALL_LAYERS == range(D.WALL_LAYERS.size()) and D.FRONT_LAYER == [D.WALL_LAYERS.size() - 1],
		"the dive draws every layer back to front, the sky the front alone")
	# No added light (round 2), no torn pieces, shreds or gust (round 3).
	var names := {}
	for m: Dictionary in (load("res://src/game/ui/descend_transition.gd") as Script).get_script_method_list():
		names[m.name] = true
	t.check(names.has("shadow_k") and not names.has("seam") and not names.has("pillar") and not names.has("_draw_seam")
		and not names.has("_draw_pillar") and not "light" in D.PALETTES["night"] and not "light" in D.PALETTES["day"],
		"no seam of light and no light pillar")
	var consts := (load("res://src/game/ui/descend_transition.gd") as Script).get_script_constant_map()
	var gone := true
	for c: String in ["TEAR_LEFT", "TEAR_RIGHT", "COVER_CUTS", "STRIP_CUTS", "SHREDS", "SHRED_GROW", "GUST_SECONDS", "GUST_LEAVES", "SETTLE_OVERSHOOT",
			"SETTLE_DIP", "TEAR"]:
		gone = gone and not consts.has(c)
	t.check(gone and not names.has("_draw_gust") and not names.has("gust_k") and not names.has("piece_k") and not names.has("seam_x")
		and not names.has("_draw_walls"), "no torn pieces, no shreds, no touchdown gust")
	# The clouds' shadows: none before the walls part, on the town through the fall, gone at touchdown; lighter at NIGHT.
	var fall_at := func(x: float) -> float: return D.DIVE_SECONDS * (D.fall_start() + (1.0 - D.fall_start()) * x)
	t.check(D.shadow_k(ant) == 0.0 and D.shadow_k(ant * 0.5) == 0.0, "no cloud shadows before the walls part")
	t.check(D.shadow_k(fall_at.call(0.3)) > 0.9, "the clouds' shadows lie on the town early in the fall")
	t.check(D.shadow_k(D.DIVE_SECONDS - 0.03) < 0.1 and D.shadow_k(D.DIVE_SECONDS) == 0.0, "and are gone by touchdown")
	t.check((D.PALETTES["night"].shadow as Color).a < (D.PALETTES["day"].shadow as Color).a
		and (D.PALETTES["night"].shade as Color).a < (D.PALETTES["day"].shade as Color).a, "NIGHT's shadows are lighter than DAY's")
	# The falling mist: only in the fall, all passed before the landing.
	var mist_mid := false
	for i in D.FALL_MIST.size():
		t.check(D.mist_alpha(i, ant) == 0.0, "no falling mist before the fall")
		t.check(D.mist_alpha(i, D.DIVE_SECONDS) == 0.0, "a mist wisp is gone at the landing")
		t.check(float(D.FALL_MIST[i].z) < D.CAM_END, "a mist wisp is passed before the landing")
		for x: float in [0.2, 0.4, 0.6]:
			mist_mid = mist_mid or D.mist_alpha(i, fall_at.call(x)) > 0.5
	t.check(mist_mid and D.FALL_MIST.size() >= 2 and D.FALL_MIST.size() <= 3, "2-3 mist wisps drift past through the fall")
	for look: String in ["night", "day"]:
		t.check(D.WISPS[look].size() >= 4, "%s: the wisps' art regions" % look)
	# The beats on the node's own clock.
	var seen := []
	var d := _diving(seen)
	t.check(d.phase() == DescendTransition.Phase.DIVE and d.clock() < ant, "the dive begins on the breath")
	_run_for(d, ant + D.PART_LEAD + 0.05)
	t.check(d.phase() == DescendTransition.Phase.DIVE and float(seen[seen.size() - 1]) > 0.0, "the fall comes after the breath and the parting")
	d.free()


## The dive's sounds: the wind from the breath, the soft whoosh as the walls part (from PART_AT), the town's bed once the fall is well under
## way, the whump at the landing; none in the short transition.
static func _dive_sounds(t) -> void:
	var seen := []
	var d := _diving(seen)
	t.check(d.sounds_asked == [DescendTransition.WIND], "the wind starts with the dive (%s)" % [d.sounds_asked])
	_run_for(d, DescendTransition.PART_AT - 0.03)
	t.check(not d.sounds_asked.has(DescendTransition.PART), "no whoosh at the very start")
	_run_for(d, 0.06)
	t.check(d.sounds_asked.has(DescendTransition.PART) and DescendTransition.PART_AT < DescendTransition.ANTICIPATION,
		"the whoosh swells in as the walls breathe and part")
	_run_for(d, DescendTransition.DIVE_SECONDS)
	var bed: StringName = DescendTransition.BEDS["night"]
	t.check(d.sounds_asked == [DescendTransition.WIND, DescendTransition.PART, bed, DescendTransition.LAND],
		"then the night's town bed and the whump at the landing, each once (%s)" % [d.sounds_asked])
	t.check(Sfx.CATALOG.has(DescendTransition.WIND) and Sfx.CATALOG.has(DescendTransition.PART) and Sfx.CATALOG.has(DescendTransition.LAND)
		and Sfx.CATALOG.has(bed) and Sfx.CATALOG.has(DescendTransition.BEDS["day"]), "every dive cue is in the sound catalog")
	d.free()
	var seen2 := []
	var s := _diving(seen2, true)
	_run_for(s, DescendTransition.SHORT_FADE + 0.05)
	t.check(s.phase() == DescendTransition.Phase.IDLE and s.sounds_asked.is_empty(), "short: no dive sounds (%s)" % [s.sounds_asked])
	s.free()


## A skip lands at once from any beat of the dive: nothing left over, the landing's whump heard.
static func _skip_sounds(t) -> void:
	for at: float in [0.05, DescendTransition.ANTICIPATION + 0.1, DescendTransition.DIVE_SECONDS * 0.6]:
		var seen := []
		var d := _diving(seen)
		_run_for(d, at)
		d.skip()
		t.check(d.phase() == DescendTransition.Phase.IDLE and not d.visible and seen[seen.size() - 1] == 1.0,
			"a skip %.2f s into the dive lands at once" % at)
		t.check(d.sounds_asked[d.sounds_asked.size() - 1] == DescendTransition.LAND, "with the landing's whump")
		d.free()


## The time scale (hit-stop, the slow-motion ending) never slows the transition: its clock is real time.
static func _time_scale(t) -> void:
	var seen := []
	var d := _diving(seen)
	d.manual_clock = false
	var was := Engine.time_scale
	Engine.time_scale = 0.25
	var c0 := d.clock()
	d._process(DT * 0.25)  # the engine's delta is scaled; the transition undoes it
	var stepped := d.clock() - c0
	Engine.time_scale = was
	t.near(stepped, DT, 0.0001, "under a 0.25 time scale the dive still steps a real frame")
	d.skip()
	d.free()


## No flat band: the far band's puffs each have their own depth (at least three apart), part up and down, cut the band into pieces narrower
## than a third of it; the mist's likewise.
static func _pieces(t) -> void:
	var D := DescendTransition
	t.check(D.FAR_Z.size() == D.FAR_CUTS.size() - 1 and D.FAR_RISE.size() == D.FAR_Z.size() and D.MIST_Z.size() == D.FAR_Z.size()
		and D.MIST_RISE.size() == D.FAR_Z.size(), "one depth and one parting per puff")
	var depths := {}
	var ups := 0
	var downs := 0
	var widest := 0.0
	for j in D.FAR_Z.size():
		depths[D.FAR_Z[j]] = true
		ups += 1 if float(D.FAR_RISE[j]) < 0.0 else 0
		downs += 1 if float(D.FAR_RISE[j]) > 0.0 else 0
		widest = maxf(widest, float(D.FAR_CUTS[j + 1]) - float(D.FAR_CUTS[j]))
		t.check(float(D.FAR_Z[j]) > D.Z_NEAR and float(D.FAR_Z[j]) < D.Z_MIST, "a far puff lies between the near clouds and the mist")
		t.check(float(D.MIST_Z[j]) > D.Z_FAR and float(D.MIST_Z[j]) < D.CAM_END, "a mist puff lies above the roofs, passed before the landing")
	t.check(depths.size() >= 3, "the far puffs are at %d depths" % depths.size())
	t.check(ups > 0 and downs > 0, "they part up and down")
	t.check(widest < 0.34, "no puff is a long strip (widest %.2f of the band)" % widest)

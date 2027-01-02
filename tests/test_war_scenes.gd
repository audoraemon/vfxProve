extends RefCounted
## The Crusade's scenes and living feedback (polish lane M): the herald's and Prophet's lines, the 4 s opening pan and its quick pace, the wave telegraph, the Champion's
## entrance, a ram blow's shake and stop, the gate's fall, the rout and cheer cues, the ending's banners, the music's tiers, the pooled effects (sparks, dust, flags) with
## their caps, and that none of it changes how the battle plays (the camera and the stop only in real play).

const CrusadeDirectorTest := preload("res://tests/test_crusade_director.gd")


## An Impact that writes down its hit-stops and never touches Engine.time_scale.
class RecImpact extends Impact:
	var stops: Array = []

	func hitstop(real_seconds: float, scale := 0.04) -> void:
		if hitstop_enabled:
			stops.append([real_seconds, scale])


static func run(t) -> void:
	_lines(t)
	_tour_pace(t)
	_director_virtuals(t)
	_telegraph(t)
	_champion_entrance(t)
	_cues_and_moments(t)
	_no_camera_off_play(t)
	_ending(t)
	_fx_pool(t)
	_flags(t)
	_music_tiers(t)
	_battle_unchanged(t)
	_mission_opening(t)


static func _lines(t) -> void:
	var seen := {}
	for combo in WarField.combinations():
		var f := WarField.fixed(combo)
		var pair := WarScenes.proclamation(f)
		seen[pair[0]] = true
		t.check(pair.size() == 2 and String(pair[0]).begins_with("THE HERALD:") and String(pair[1]).begins_with("OUR PROPHET:"), "a herald line, then the Prophet's")
		t.check(String(WarScenes.champion_line(f)).contains(","), "the Champion's banner has a name and a title")
	t.check(seen.size() == WarScenes.PROCLAMATIONS.size(), "every pair is drawn on some field (%d)" % seen.size())
	for pair: Array in WarScenes.PROCLAMATIONS:
		for l: String in pair:
			t.check(l == l.to_upper() and l.length() <= 60, "a banner line is capitals and short: %s" % l)
	for l: String in WarScenes.CHAMPIONS:
		t.check(l == l.to_upper() and l.length() <= 44, "a Champion's banner is capitals and short: %s" % l)
	t.check(WarScenes.proclamation(null) == WarScenes.PROCLAMATIONS[WarScenes._pick(null, 3, 3)], "no field: the first pair, no error")
	t.check(WarScenes.proclamation(WarField.fixed([0, 0, 0, 0, 0])) == WarScenes.proclamation(WarField.fixed([0, 0, 0, 0, 0])), "the same field says the same lines")


static func _tour_pace(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var stops := d.tour()
	t.check(stops.size() == 3 and stops[0][0] == d.field.camp().get_center() and stops[1][0] == Vector2(WarDeploy.GATE_LINE_X, 0.0) and stops[2][0] == d.field.gate_at(),
		"the pan shows Halcyon's host, then our line, then the gate")
	var tour := IntroTour.new().setup(Vector2(-20, 0), stops, Vector2.ZERO, d.tour_pace())
	t.check(is_equal_approx(tour.seconds(), 4.0), "the opening pan is 4 s (%.2f)" % tour.seconds())
	tour.step(1.0)
	t.check(not tour.done() and tour.camera() != Vector2(-20, 0), "it moves")
	tour.skip()
	t.check(tour.done(), "it can be skipped to its end")
	var plain := IntroTour.new().setup(Vector2.ZERO, stops, Vector2.ZERO)
	t.check(is_equal_approx(plain.seconds(), 11.2), "a tour with no pace given is as long as before (%.1f)" % plain.seconds())
	t.check(d.skip_on_any_key() and not MissionDirector.new().skip_on_any_key(), "any key skips the Crusade's opening, and no other mission's")
	var other := MissionDirector.new()
	t.check(other.tour_pace() == Vector2.ZERO and other.opening_lines().is_empty() and other.ending_seconds() == 0.0 and other.music_heat() == 0.0,
		"the base director asks for none of it")
	CrusadeDirectorTest._done(s)


static func _director_virtuals(t) -> void:
	var s := CrusadeDirectorTest._world(2)
	var d := s.d as CrusadeDirector
	var lines := d.opening_lines()
	t.check(lines.size() == 2 and lines[0].begins_with("THE HERALD") and lines[1].begins_with("OUR PROPHET"), "two opening lines: the herald, then the Prophet")
	var heard := []
	d.cue.connect(func(kind: StringName, at: Vector2) -> void: heard.append([kind, at]))
	d.opening_said(0)
	d.opening_said(1)
	t.check(heard.size() == 2 and heard[0][0] == WarSound.HERALD and heard[1][0] == WarSound.PROPHET, "the herald's horn sounds, then the Prophet answers")
	t.check(d.ending_seconds() > 3.0, "the ending plays long enough for the banner")
	t.check(d.elapsed == 0.0, "the opening is no battle time: the clock is still at 0 (%.2f)" % d.elapsed)
	CrusadeDirectorTest._done(s)


## A horn and a plume 8 s before the second and third waves leave camp, the clock untouched.
static func _telegraph(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var horns: Array[float] = []
	d.cue.connect(func(kind: StringName, _at: Vector2) -> void:
		if kind == WarSound.HORN:
			horns.append(d.elapsed))
	CrusadeDirectorTest._run(s, CrusadeDirector.SECOND_WAVE_AT - CrusadeDirector.TELEGRAPH - 1.0)
	t.check(horns.is_empty(), "no horn before the telegraph")
	CrusadeDirectorTest._run(s, 2.0)
	t.check(horns.size() == 1 and absf(horns[0] - (CrusadeDirector.SECOND_WAVE_AT - CrusadeDirector.TELEGRAPH)) < 0.2, "the second wave's horn sounds 8 s ahead (%s)" % [horns])
	t.check(d.elapsed < CrusadeDirector.SECOND_WAVE_AT, "and the wave has not left camp yet")
	CrusadeDirectorTest._run(s, CrusadeDirector.KNIGHTS_AT - CrusadeDirector.TELEGRAPH - d.elapsed + 0.5, func() -> void: d.morale.theirs = 100.0)  # (his spirit high: the clock calls them)
	t.check(horns.size() == 2 and absf(horns[1] - (CrusadeDirector.KNIGHTS_AT - CrusadeDirector.TELEGRAPH)) < 0.2, "the third wave's horn too (%s)" % [horns])
	CrusadeDirectorTest._run(s, 20.0)
	t.check(horns.size() == 2, "no horn twice")
	CrusadeDirectorTest._done(s)


static func _champion_entrance(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var banners: Array[String] = s.banners
	var heard := []
	d.cue.connect(func(kind: StringName, _at: Vector2) -> void: heard.append(kind))
	CrusadeDirectorTest._run(s, CrusadeDirector.CHAMPION_AT + 1.0)
	t.check(heard.has(WarSound.CHAMPION), "the Champion's entrance is a cue")
	var i := banners.find(CrusadeDirector.BANNER_KNIGHTS % d.field.flank_name())
	t.check(i >= 0 and i + 1 < banners.size() and banners[i + 1] == WarScenes.champion_line(d.field) + ", RIDES", "his banner names him right after the knights' (%s)" % [banners.slice(maxi(i, 0), i + 2)])
	CrusadeDirectorTest._done(s)


static func _moments(d: CrusadeDirector, impact: Impact, shake: CameraShake) -> WarMoments:
	var ctx := FxContext.new()
	ctx.impact = impact
	ctx.shake = shake
	return WarMoments.new().setup(d, ctx)


## The great dust in the air: WarFx's by day, WarDust's by night (WarNight).
static func _dust(m: WarMoments, d: CrusadeDirector) -> int:
	return m.fx.live() + d.dust.live()


static func _cues_and_moments(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var impact := RecImpact.new()
	impact.hitstop_enabled = true
	var cam := CameraShake.new()
	var m := _moments(d, impact, cam)
	d.cue.emit(WarSound.HORN, Vector2(-30, 0))
	t.check(_dust(m, d) > 0, "the horn raises a dust plume")
	t.check(cam._kick.length() > 1.0 and cam._kick.x < 0.0, "and the view is nudged toward it (%s)" % [cam._kick])
	var puffs := _dust(m, d)
	d.cue.emit(WarSound.RAM, d.field.gate_front())
	t.check(cam.trauma >= WarMoments.SHAKE_RAM - 0.001 and impact.stops.size() == 1, "a ram blow shakes the view and stops the world a moment")
	var tr := cam.trauma
	d.cue.emit(WarSound.GATE_BREAK, d.field.gate_front())
	t.check(cam.trauma > tr and impact.stops.size() == 2 and float(impact.stops[1][0]) > float(impact.stops[0][0]), "the gate's fall shakes harder and stops longer")
	t.check(_dust(m, d) > puffs, "and throws up its dust")
	d.cue.emit(WarSound.CHAMPION, d.field.champion_start())
	t.check(impact.stops.size() == 2 and not m._glide.is_empty(), "the view goes to the Champion first")
	m._process(0.8)
	t.check(impact.stops.size() == 3 and float(impact.stops[2][0]) >= 0.9 and float(impact.stops[2][1]) < 0.5, "the Champion's entrance slows the world for a second")
	d.cue.emit(WarSound.ROUT, Vector2(0, 0))
	t.check(m.flags.of_kind(WarFlags.Kind.FALLEN) == 1, "a routed squad drops its banner")
	var before := m.fx.live()
	d.cue.emit(WarSound.CAST, Vector2(30, 0))
	m.fx.step(0.3)
	t.check(m.fx.live() > before, "the militia cheer when the god casts")
	# A priest's ring pulses on its own beat.
	var pulses := []
	d.cue.connect(func(kind: StringName, _at: Vector2) -> void:
		if kind == WarSound.PULSE:
			pulses.append(1))
	d.sanctum.rings()
	t.check(d.sanctum.rings().is_empty(), "no ring, no pulse")
	# The horn's dust rolls in at the edge of the view when the camp is far off screen.
	var camp := d.field.camp().get_center()
	var half := Vector2(540.0, 300.0)
	var shown := WarMoments.horizon(camp, Vector2.ZERO, half)
	var on := Iso.ground_to_screen(shown)
	t.check(shown != camp and absf(on.x) <= half.x + 0.5 and absf(on.y) <= half.y + 0.5 and on.x < 0.0,
		"a far camp's dust is drawn at the view's western edge, on screen (%s)" % [shown])
	t.check(WarMoments.horizon(Vector2(1, 1), Vector2.ZERO, half) == Vector2(1, 1), "and a near one where it is")
	m.free()
	cam.free()
	impact.free()
	CrusadeDirectorTest._done(s)


## Off real play (a gate, a routes run, a test with no context) the camera is never touched and the world is never stopped.
static func _no_camera_off_play(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var impact := RecImpact.new()
	impact.hitstop_enabled = false
	var cam := CameraShake.new()
	var m := _moments(d, impact, cam)
	d.cue.emit(WarSound.HORN, Vector2(-30, 0))
	d.cue.emit(WarSound.RAM, d.field.gate_front())
	d.cue.emit(WarSound.GATE_BREAK, d.field.gate_front())
	d.cue.emit(WarSound.CHAMPION, d.field.champion_start())
	d.cue.emit(WarSound.WIN, d.field.gate_front())
	t.check(cam.trauma == 0.0 and cam._kick == Vector2.ZERO and impact.stops.is_empty() and m._glide.is_empty(),
		"with hit-stop off (a gate run) nothing shakes, nudges, stops or glides")
	t.check(_dust(m, d) > 0 and m.flags.count() == 1, "but the drawing still happens")
	d.benching = true
	impact.hitstop_enabled = true
	d.cue.emit(WarSound.RAM, d.field.gate_front())
	t.check(cam.trauma == 0.0 and impact.stops.is_empty(), "and none on a bench")
	d.benching = false
	m.free()
	cam.free()
	impact.free()
	CrusadeDirectorTest._done(s)


static func _ending(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var m := _moments(d, null, null)
	WarPalette.set_god_colour(Color("c040ff"))
	d._end(CrusadeDirector.Phase.WON, "broken")
	t.check(m.flags.of_kind(WarFlags.Kind.GOD) == 1 and m.flags.of_kind(WarFlags.Kind.SUN) == 0, "a win raises the god's banner")
	m.flags.step(0.0)
	t.check(m.flags.risen(0) < 0.1, "from the foot of its pole")
	m.flags.step(10.0)
	t.check(m.flags.risen(0) == 1.0, "to the top")
	CrusadeDirectorTest._done(s)
	var s2 := CrusadeDirectorTest._world(1)
	var d2 := s2.d as CrusadeDirector
	var m2 := _moments(d2, null, null)
	var lost := []
	d2.cue.connect(func(kind: StringName, _at: Vector2) -> void: lost.append(kind))
	d2._end(CrusadeDirector.Phase.LOST, "gate")
	t.check(lost.has(WarSound.LOSE) and not lost.has(WarSound.WIN), "a loss is its own cue")
	t.check(m2.flags.of_kind(WarFlags.Kind.SUN) == 1 and m2.flags.of_kind(WarFlags.Kind.GOD) == 0, "a loss raises Halcyon's sun banner over the gate")
	CrusadeDirectorTest._done(s2)
	WarPalette.reset()


static func _fx_pool(t) -> void:
	var fx := WarFx.new()
	for i in 200:
		fx.clash(Vector2(float(i), 0.0))
	t.check(fx.refused > 0 and fx.live() <= WarFx.FRAME_BUDGET, "a frame accepts at most %d sparks, the rest are refused (%d)" % [WarFx.FRAME_BUDGET, fx.refused])
	fx.step(0.05)
	for i in 80:
		fx.clash(Vector2.ZERO)
		fx.step(0.016)
	t.check(fx._count <= WarFx.CAP, "the pool never grows past %d" % WarFx.CAP)
	fx.step(5.0)
	t.check(fx.live() == 0, "every spark dies in under a second")
	fx.clash(Vector2(5, 5))
	fx.step(0.05)
	var s := fx._state(fx._head - 1)
	t.check(float(s.h) > 0.0, "a spark flies up and away")
	fx.step(0.5)
	var low := fx._state_at(fx._head - 1, 0.45)
	t.check(low.y >= Iso.ground_to_screen(Vector2(5, 5)).y - 40.0, "and comes back down (an arc, not a rocket)")
	fx.free()
	var fx2 := WarFx.new()
	fx2.plume(Vector2(-30, 0), 8.0)
	t.check(fx2._count >= 12, "a plume schedules a dozen puffs over its 8 s (%d)" % fx2._count)
	fx2.step(1.0)
	t.check(fx2.live() >= 1, "puffs rise as it goes")
	fx2.step(7.0)
	var n := fx2.live()
	t.check(n >= 4 and n <= 24, "a plume holds a few puffs at a time (%d)" % n)
	fx2.step(20.0)
	t.check(fx2.live() == 0, "and is gone")
	fx2.ring(Vector2.ZERO, 3.0, Color.WHITE)
	fx2.cheer(Vector2.ZERO, Color.WHITE)
	fx2.step(0.01)
	t.check(fx2.live() >= 1, "a ring and a cheer")
	fx2.free()
	var shots := WarShots.new()
	var got := []
	shots.landed = func(from: Vector2, to: Vector2, kind: int) -> void: got.append([from, to, kind])
	shots.add(Vector2(1, 1), Vector2(5, 5), WarShots.Kind.BOLT)
	t.check(got.size() == 1 and got[0][1] == Vector2(5, 5) and got[0][2] == WarShots.Kind.BOLT, "WarShots tells where each streak lands")
	shots.free()


static func _flags(t) -> void:
	var f := WarFlags.new()
	for i in 12:
		f.drop(Vector2(float(i), 0.0), Color.RED)
	t.check(f.count() == WarFlags.CAP, "the flags never pass %d" % WarFlags.CAP)
	f.raise_sun(Vector2(33, 0))
	t.check(f.count() == WarFlags.CAP and f.of_kind(WarFlags.Kind.SUN) == 1, "a banner of the ending pushes out a dropped one")
	f.step(30.0)
	t.check(f.count() == 1 and f.of_kind(WarFlags.Kind.SUN) == 1, "a dropped banner lies a while, then goes; the raised one stays")
	var big: Vector2 = WarFlags.SIZES[WarFlags.Kind.SUN][1]
	var small: Vector2 = WarFlags.SIZES[WarFlags.Kind.GOD][1]
	t.check(big.x > small.x and big.y > small.y, "the sun banner over the gate is the larger")
	f.free()


static func _music_tiers(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var heat: Array[float] = [d.music_heat()]
	t.check(heat[0] == CrusadeDirector.HEAT_OPENING and heat[0] > Music.tension_gain(0.0) - 1.0, "the opening is the tension stem's")
	CrusadeDirectorTest._run(s, 5.0)
	heat.append(d.music_heat())
	CrusadeDirectorTest._run(s, CrusadeDirector.SECOND_WAVE_AT - d.elapsed + 1.0)
	heat.append(d.music_heat())
	CrusadeDirectorTest._run(s, CrusadeDirector.KNIGHTS_AT - d.elapsed + 1.0)
	heat.append(d.music_heat())
	t.check(heat[1] < heat[2] and heat[2] < heat[3] and heat[1] > heat[0], "the music steps up with each wave: %s" % [heat])
	t.check(Music.stem_gains(heat[1])[0] > 0.9 and Music.stem_gains(heat[1])[1] == 0.0, "wave 1: the base stem, no drums")
	t.check(Music.stem_gains(heat[2])[1] > 0.5, "wave 2: the drums come in")
	t.check(Music.chasing(d.music_mood(), heat[3]), "the Champion rides: the chase stems play")
	d._champ_down = true
	t.check(d.music_heat() > heat[3] and Music.stem_gains(d.music_heat())[2] > 0.9, "his fall opens the whole battle, the lead too")
	d._champ_down = false
	CrusadeDirectorTest._done(s)


## The scenes are look and sound only: a night's battle ends the same second with the moments listening and without.
static func _battle_unchanged(t) -> void:
	var out := []
	for with in [false, true]:
		var s := CrusadeDirectorTest._world(3)
		var d := s.d as CrusadeDirector
		var impact := RecImpact.new()
		impact.hitstop_enabled = false
		var cam := CameraShake.new()
		var m: WarMoments = _moments(d, impact, cam) if with else null
		CrusadeDirectorTest._run(s, 260.0)
		out.append([d.phase, d.elapsed, d.morale.ours, d.morale.theirs])
		if m != null:
			m.free()
		cam.free()
		impact.free()
		CrusadeDirectorTest._done(s)
	t.check(out[0] == out[1], "the battle ends the same with the moments listening (%s v %s)" % [out[0], out[1]])


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


## Mission's side of the opening: the lines go up after the tour, one at a time, each with its cue; any key skips the whole opening, and nothing of it is left on
## the banner; a mission whose director does not ask for it still skips on Space, Enter and a click only.
static func _mission_opening(t) -> void:
	var s := CrusadeDirectorTest._world(1)
	var d := s.d as CrusadeDirector
	var m := Mission.new()
	m._bf = Battlefield.new()
	m._bf.hud_layer = CanvasLayer.new()
	m._bf.camera = CameraShake.new()
	m._rules = Rules.new()
	m._aim = Targeting.new()
	m._hud = Hud.new()
	m._def = MissionBook.crusade()
	m._director = d
	var said: Array[String] = []
	var heard := []
	m._rules.banner.connect(func(text: String) -> void: said.append(text))
	d.cue.connect(func(kind: StringName, _at: Vector2) -> void: heard.append(kind))
	m._speech = d.opening_lines()
	m._speech_i = 0
	m._speech_t = 0.0
	m._intro_left = 4.0 + 2.0 * Mission.SPEECH_GAP
	m._say_opening(0.1)
	t.check(said.size() == 1 and said[0] == m._speech[0] and heard == [WarSound.HERALD], "the herald speaks first, with his horn")
	m._say_opening(1.0)
	t.check(said.size() == 1, "and the Prophet waits for the herald's line to be read")
	m._say_opening(Mission.SPEECH_GAP)
	t.check(said.size() == 2 and said[1] == m._speech[1] and heard == [WarSound.HERALD, WarSound.PROPHET], "then the Prophet answers")
	m._say_opening(10.0)
	t.check(said.size() == 2, "no line twice")
	m._hud.push_banner("A")
	m._hud.push_banner("B")
	t.check(m._hud.banner_up(), "banners wait on the HUD")
	var plain := _key(KEY_A)
	t.check(not Mission.skips_tour(plain) and d.skip_on_any_key(), "A is no tour-skipping key, but the Crusade's opening takes any key")
	m._unhandled_input(plain)
	t.check(not m.in_intro() and not m._hud.banner_up() and m._speech.is_empty(), "a key skips the pan and the speeches, and drops their banners")
	# A mission with no such director skips on Space only.
	m._director = MissionDirector.new()
	m._intro_left = 5.0
	m._unhandled_input(plain)
	t.check(m.in_intro(), "any other mission's intro ignores a letter key")
	m._unhandled_input(_key(KEY_SPACE))
	t.check(not m.in_intro(), "and takes Space")
	m._bf.camera.free()
	m._bf.hud_layer.free()
	m._bf.free()
	m._rules.free()
	m._aim.free()
	m._hud.free()
	m.free()
	CrusadeDirectorTest._done(s)

extends RefCounted
## The war's mood and its great moments (docs/superpowers/specs/2027-01-02-war-drama.md): the light follows the battle, light stays on the fight, the smoke grows, and none of it is read by a rule.

const Drama := preload("res://tests/test_drama.gd")


static func run(t) -> void:
	_dials(t)
	_goal(t)
	_break(t)
	_over_the_dawn(t)
	_smoke(t)
	_moments(t)


## Calm is today's light, every key turns the same dials, and the men at the front keep their light whatever the sky does.
static func _dials(t) -> void:
	for by_night in [false, true]:
		var tag := "night" if by_night else "day"
		var calm := WarMood.war_mood(0.0, by_night)
		t.check(calm.hi == Vector3.ONE and calm.lo == Vector3.ONE and calm.sat == 1.0 and calm.con == 1.0 and calm.edge == 0.0 and calm.cloud == 1.0 and calm.gap == 0.0 and calm.pall == 0.0
			and calm.ash == 0.0 and calm.embers == 0.0 and calm.smoke == 0.0, "%s: before the battle the light is today's" % tag)
		var keys := calm.keys()
		for list: Array in [WarMood.WAR_NIGHT if by_night else WarMood.WAR_DAY, WarMood.END_NIGHT if by_night else WarMood.END_DAY]:
			for k: Dictionary in list:
				t.check(k.keys() == keys, "%s: every mood turns the same dials" % tag)
		var least := 9.0
		for i in 31:
			var d := WarMood.war_mood(i * 0.1, by_night)
			# (what the break gives back: the light is multiplied by gap_tint / hi where it is open, grade shader)
			var field := ((d.hi as Vector3) * Vector3(0.299, 0.587, 0.114)).dot(Vector3.ONE)
			var front := lerpf(field, ((d.gap_tint as Vector3) * Vector3(0.299, 0.587, 0.114)).dot(Vector3.ONE), d.gap)
			if i >= 10:
				least = minf(least, front)
				t.check(front >= field, "%s %.1f: the fight is no darker than the field round it" % [tag, i * 0.1])
		t.check(least > 0.85, "%s: the front never has less than 85 %% of today's light (%.2f)" % [tag, least])


static func _goal(t) -> void:
	var S := WarLastCharge.State
	t.check(WarMood.goal_of(false, false, 100.0, S.WAITING, false) == 0.0, "the host comes under today's light")
	t.check(WarMood.goal_of(true, false, 100.0, S.WAITING, false) == WarMood.AT_HORN, "clouds gather at the horn")
	t.check(WarMood.goal_of(true, true, 100.0, S.WAITING, false) == WarMood.AT_MEET, "the sky closes when the lines meet")
	var last := 0.0
	var falls := true
	for spirit in range(100, -1, -10):
		var g := WarMood.goal_of(true, true, spirit, S.WAITING, false)
		falls = falls and g >= last
		last = g
	t.check(falls and last == WarMood.AT_WORN, "and darkens as a side's spirit sinks")
	t.check(WarMood.goal_of(true, true, 90.0, S.WAITING, true) == WarMood.AT_BREACH, "our line broken, or the gate half down, is worse")
	t.check(WarMood.goal_of(true, true, 50.0, S.CALLED, false) == WarMood.AT_CALL and WarMood.goal_of(true, true, 50.0, S.RIDING, false) == WarMood.AT_CHARGE
		and WarMood.goal_of(true, true, 50.0, S.OPEN, true) == WarMood.AT_CHARGE, "the last charge turns it red, and it stays red")


## The break in the clouds lies along the front.
static func _break(t) -> void:
	var line := WarMood.band(PackedVector2Array([Vector2(24, -8), Vector2(25, 0), Vector2(24, 8)]))
	var a := Iso.screen_to_ground(Vector2(line.x, line.y))
	var b := Iso.screen_to_ground(Vector2(line.z, line.w))
	t.check(absf(a.x - b.x) < 1.5 and absf(a.y - b.y) > 14.0 and a.y < b.y, "it follows the line of the fight (%s to %s)" % [a, b])
	var one := WarMood.band(PackedVector2Array([Vector2(3, 4)]))
	t.check(absf(Iso.screen_to_ground(Vector2(one.x, one.y)).distance_to(Vector2(3, 4)) - WarMood.GAP_LEAST) < 0.1, "round a single fight it is small")
	var far := WarMood.band(PackedVector2Array([Vector2(0, -24), Vector2(0, 24)]))
	t.check(Iso.screen_to_ground(Vector2(far.x, far.y)).distance_to(Iso.screen_to_ground(Vector2(far.z, far.w))) <= WarMood.GAP_MOST * 2.0 + 0.1, "and never the whole field")


## WarDawn's light and the mood's over it: at no mood nothing is changed, and both go on together.
static func _over_the_dawn(t) -> void:
	for look in [Town.Look.DAY, Town.Look.NIGHT]:
		var parts: Array = Drama._build(look)
		var town: Town = parts[0]
		var dawn := WarDawn.new().setup(town, look == Town.Look.NIGHT)
		var mat := dawn.grade.mat
		dawn.set_progress(0.3)
		var was := {}
		for k: String in ["warm", "cool", "vignette", "gain", "lift"]:
			was[k] = mat.get_shader_parameter(k)
		var fire := WarFire.new()
		var m := WarMood.new().watch(null, dawn, fire, 0.16)
		m.step(0.1)
		var same := true
		for k: String in was:
			same = same and mat.get_shader_parameter(k) == was[k]
		t.check(same, "no mood, no change")
		m.mood = 3.0
		m.step(0.1)
		var red: Vector3 = mat.get_shader_parameter("warm")
		t.check(red != was.warm and red.is_equal_approx((was.warm as Vector3) * (m.dials().hi as Vector3)), "the mood lies over the dawn's light")
		dawn.set_progress(0.9)
		var late: Vector3 = mat.get_shader_parameter("warm")
		t.check(late.is_equal_approx((dawn.values_at(0.9).warm as Vector3) * (m.dials().hi as Vector3)), "and the dawn goes on under it")
		t.check(float(mat.get_shader_parameter("gap_open")) == 0.0, "no break in the clouds where nobody fights")
		_by_frames(t, m)
		m.end_with(0.0)
		t.check(m.ending and m.grim == 0.0, "the end has its own light")
		m.free()
		dawn.write()
		t.check((mat.get_shader_parameter("warm") as Vector3).is_equal_approx(dawn.values_at(0.9).warm), "with the mood gone the dawn's light is its own again")
		fire.free()
		Drama._free(parts)


## The dials are set every so often only and the break drifts at every one: after a second both are where they would be, set at every frame.
static func _by_frames(t, m: WarMood) -> void:
	var from := Vector4(0.0, 0.0, 10.0, 200.0)
	var to := Vector4(400.0, 100.0, 420.0, 300.0)
	m.opened = 1.0
	m._gap_wanted = true
	m._gap_share = 0.5
	m.gap_line = from
	m._gap_goal = to
	var moved := 0
	for k in 60:
		var was := m.gap_line
		m._process(1.0 / 60.0)
		moved += int(m.gap_line != was)
	t.check(moved == 60, "the break drifts at every frame (%d of 60)" % moved)
	t.check(m.gap_line.distance_to(from.lerp(to, 1.0 - exp(-WarMood.DRIFT))) < 0.5, "as far in a second as if all were set at every frame")
	t.check(m._owed < WarMood.EVERY, "and no time is lost")
	m._gap_wanted = false
	m.opened = 0.0


static func _smoke(t) -> void:
	var w := WarFire.new().setup(WarField.new(), false)
	var before := w.counts()
	t.check(w._tall.all(func(s: Dictionary) -> bool: return Iso.screen_to_ground(s.at).y < -8.0), "the tall columns rise north of the field, where they hide nobody")
	w.grow(0.4)
	t.check(w.counts() == before and w.hay_burns().is_empty(), "the haystacks stand while the sky only closes")
	w.grow(1.0)
	var more := WarFire.HAY.size() * WarFire.HAY_FLAMES.size()
	for k: int in WarFire.STEADS:
		t.check(not WarFarm.STEADS[k].burn and w.stead_burns(k), "a farmhouse that stood whole burns")
		more += (WarFarm.BURN_FLAMES[WarFarm.STEADS[k].set] as Array).size()
	t.check(w.counts().flames == before.flames + more, "under the red sky they burn")
	var wrote := w.written
	w._process(6.0)
	t.check(w.written == wrote and w.hay_burns().all(func(h: Vector3) -> bool: return h.z == 1.0), "and light the ground round them without a slot written anew")
	w.grow(0.2)
	t.check(w.counts().flames == before.flames + more, "what has caught fire burns on")
	w.free()


static func _moments(t) -> void:
	for kind: StringName in GreatMoment.WAR:
		var how: Dictionary = GreatMoment.OF_SIGHT.get(GreatMoment.WAR[kind], {})
		var long := float(how.get("in", GreatMoment.IN)) + float(how.get("hold", GreatMoment.HOLD)) + float(how.get("out", GreatMoment.OUT))
		t.check(not how.is_empty() and long < 3.5, "%s: shown in its own way, and the player has the battle back in %.1f s" % [kind, long])
	t.check(GreatMoment.WAR.has(WarSound.CHAMPION) and GreatMoment.WAR.has(WarSound.TOWER_DOCKS) and GreatMoment.WAR.has(WarLastCharge.STRIKE), "the Champion, the strike and the tower")
	var g := GreatMoment.new().setup(null)
	var d := CrusadeDirector.new()
	g.listen_war(d)
	d.cue.emit(WarSound.CHAMPION, Vector2.ZERO)
	t.check(g._struck.is_empty() and not g.running() and g._rider_in > 0.0, "the Champion is waited for until he is in the picture")
	g.step(0.1, 0.1)
	t.check(g._rider_in == 0.0 and not g.running(), "and no longer if there is none")
	d.cue.emit(WarLastCharge.STRIKE, Vector2.ZERO)
	t.check(g._struck.is_empty() and not g.running(), "none without a night to show it in")
	g.listen_war(d)
	t.check(d.cue.get_connections().size() == 1, "a battle is listened to once")
	var widest := 0.0
	for i in WarScenes.CHAMPIONS.size():
		widest = maxf(widest, UiTheme.width_in(WarScenes.rides_line_at(i), UiTheme.SIZE_BIG, 9999.0))
	t.check(widest < 640.0 * 0.8, "every Champion's name fits the bar (%d px at most)" % widest)
	g.bars.free()
	g.free()


extends RefCounted
## The mission's first-time events (Task 7): each event fires once, on its edge, and never twice in a night; threat_cleared needs the loss warning's card
## up and then down; cube_plan only in the Cube's Plan phase; the mission builds a MissionTips only while tips are on, on a god night that is not the
## Crusade War (F19). A headless Warning world with a real HUD, as the host tests build it.

const SETTINGS := "user://test_mission_tips_settings.cfg"
const Host := preload("res://tests/test_mission_tip_host.gd")
const CubeKit := preload("res://tests/test_cube_director.gd")


static func run(t) -> void:
	Tips.reset()
	await t.process_frame
	_edges(t)
	_first_step(t)
	_cube(t)
	_threat(t)
	_hosts(t)
	UiScale.clear_test_area()
	Tips.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))


## What a step names, as a plain array.
static func _names(mt: MissionTips) -> Array:
	var out := []
	for n: String in mt.step():
		out.append(n)
	return out


## Steps until the slow reads have run (SLOW_EVERY calls), gathering every name.
static func _settle(mt: MissionTips, into := []) -> Array:
	for i in MissionTips.SLOW_EVERY + 1:
		into.append_array(_names(mt))
	return into


static func _edges(t) -> void:
	var s := Host.world(t, Vector2(640.0, 360.0), null, Host.god_loadout())
	var m: Mission = s.m
	var hud: Hud = s.hud
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	var d: StarfallDirector = s.d
	m._town = s.town
	(s.town as Town).look = Town.Look.NIGHT
	Host.step(s, 3.0)
	var mt := MissionTips.new().setup(m)
	var seen := _settle(mt)
	# Every name came once; with the night as it is, nothing that needs a trigger of its own has fired.
	for n in [&"first_cast", &"first_why_not", &"first_gaze", &"first_suspicion", &"keeper_sent", &"first_traits", &"threat_cleared", &"ascend_shown",
			&"cube_plan", &"first_day", &"first_dawn", &"first_tier2_night", &"first_hunt", &"wish_failed"]:
		t.check(not seen.has(String(n)), "edges: %s does not fire before its edge (%s)" % [n, seen])
	t.check(seen.has("first_tag"), "edges: first_tag fires with a tag on screen (%s)" % [seen])
	var all := seen.duplicate()
	t.check(_settle(mt).is_empty(), "edges: a quiet night names nothing twice")
	# first_cast
	rules.cast_made.emit(0, "x", Vector2.ZERO)
	var got := _names(mt)
	all.append_array(got)
	t.check(got == ["first_cast"], "edges: a cast names first_cast (%s)" % [got])
	rules.cast_made.emit(0, "x", Vector2.ZERO)
	t.check(_names(mt).is_empty(), "edges: a second cast names nothing")
	# first_why_not
	hud.why_count += 1
	got = _names(mt)
	all.append_array(got)
	t.check(got == ["first_why_not"], "edges: a why-not banner names first_why_not (%s)" % [got])
	hud.why_count += 1
	t.check(_names(mt).is_empty(), "edges: a second why-not names nothing")
	# first_gaze: only a fraction above 0
	d.gaze = GazeMeter.new()
	t.check(_names(mt).is_empty(), "edges: a Gaze at 0 names nothing")
	d.gaze.add(10.0)
	got = _names(mt)
	all.append_array(got)
	t.check(got == ["first_gaze"], "edges: the Gaze rising names first_gaze (%s)" % [got])
	d.gaze.add(10.0)
	t.check(_names(mt).is_empty(), "edges: the Gaze rising again names nothing")
	# first_suspicion
	crowd.suspicion.value = 0.2
	got = _names(mt)
	all.append_array(got)
	t.check(got == ["first_suspicion"], "edges: suspicion above 0 names first_suspicion (%s)" % [got])
	crowd.suspicion.value = 0.4
	t.check(_names(mt).is_empty(), "edges: suspicion rising names nothing again")
	# keeper_sent: the bell called
	crowd.bell.state = BellNetwork.State.IDLE
	t.check(_names(mt).is_empty(), "edges: an idle bell names nothing")
	crowd.bell.state = BellNetwork.State.CALLED
	got = _names(mt)
	all.append_array(got)
	t.check(got == ["keeper_sent"], "edges: the bell called names keeper_sent (%s)" % [got])
	crowd.bell.state = BellNetwork.State.RUNG
	t.check(_names(mt).is_empty(), "edges: the bell ringing names nothing again")
	# first_traits
	s.descent.tier = TraitBook.TIER
	s.descent.set_traits([TraitBook.by_id("thunderstorm")] as Array[TraitDef])
	t.check(_names(mt).is_empty(), "edges: traits before the plate is up name nothing")
	hud.play_began()
	got = _names(mt)
	all.append_array(got)
	t.check(got == ["first_traits"], "edges: the traits plate up names first_traits (%s)" % [got])
	# ascend_shown
	rules.main_done = true
	got = _names(mt)
	all.append_array(got)
	t.check(got == ["ascend_shown"], "edges: the ascend plate names ascend_shown (%s)" % [got])
	# wish_failed: a wish row turns failed (on the slow cadence)
	var wishes: Array[Wish] = rules.descent.wishes
	t.check(wishes.size() > 0, "edges: the world has wishes")
	wishes[0].status = Objective.Status.FAILED
	got = _settle(mt)
	all.append_array(got)
	t.check(got == ["wish_failed"], "edges: a failed wish names wish_failed (%s)" % [got])
	t.check(_settle(mt).is_empty(), "edges: nothing repeats")
	# Once a night: the sum has no duplicates
	var uniq := {}
	for n in all:
		uniq[n] = true
	t.check(uniq.size() == all.size(), "edges: no event twice in a night (%s)" % [all])
	t.check(all.has("first_wish") or m._hud.wishes_rect() == Rect2(), "edges: first_wish fires when the wishes plate has area")
	m._rules.cast_made.disconnect(mt._on_cast)
	Host.done(t, s)


## At the first step: the DAY look, a Tier 2 night, a Hunt (and none of them on a plain Tier 1 night).
static func _first_step(t) -> void:
	var s := Host.world(t, Vector2(640.0, 360.0))
	var m: Mission = s.m
	m._town = s.town
	(s.town as Town).look = Town.Look.DAY
	m._def.tier = 2
	m.mission_id = MissionBook.SILENCE_WITNESS
	var mt := MissionTips.new().setup(m)
	var got := _names(mt)
	t.check(got.has("first_day") and got.has("first_tier2_night") and got.has("first_hunt"), "first step: DAY, tier 2 and a Hunt are named (%s)" % [got])
	t.check(not got.has("first_dawn"), "first step: a day without a dawn's mist does not tell of one")
	(s.crowd as Crowd).mist = DawnMist.over(City.current().mist_quarters(), 7)
	t.check(_names(MissionTips.new().setup(m)).has("first_dawn"), "first step: a dawn's mist is told")
	(s.crowd as Crowd).mist = null
	t.check(not _settle(mt).has("first_day") and not _names(mt).has("first_hunt"), "first step: they are named at the first step only")
	m._rules.cast_made.disconnect(mt._on_cast)
	var s2 := Host.world(t, Vector2(640.0, 360.0))
	var m2: Mission = s2.m
	m2._town = s2.town
	(s2.town as Town).look = Town.Look.NIGHT
	m2._def.tier = 1
	var mt2 := MissionTips.new().setup(m2)
	got = _names(mt2)
	t.check(not got.has("first_day") and not got.has("first_tier2_night") and not got.has("first_hunt"), "first step: a Tier 1 night is none of them (%s)" % [got])
	m2._rules.cast_made.disconnect(mt2._on_cast)
	Host.done(t, s2)
	Host.done(t, s)


## cube_plan: raised while the rite is in its Plan phase, never in a later phase.
static func _cube(t) -> void:
	var core := CubeKit._world()
	core["free"] = func() -> void: CubeKit._done(core)
	var s := Host.attach(t, core, Vector2(640.0, 360.0))
	var m: Mission = s.m
	var d: CubeDirector = s.d
	var mt := MissionTips.new().setup(m)
	d.phase = CubeDirector.Phase.FIGHT
	t.check(not _settle(mt).has("cube_plan"), "cube: no cube_plan outside the Plan phase")
	d.phase = CubeDirector.Phase.PLAN
	var got := _names(mt)
	t.check(got == ["cube_plan"], "cube: the Plan phase names cube_plan (%s)" % [got])
	d.phase = CubeDirector.Phase.FIGHT
	d.phase = CubeDirector.Phase.PLAN
	t.check(_names(mt).is_empty(), "cube: a second Plan names nothing (once a night)")
	m._rules.cast_made.disconnect(mt._on_cast)
	Host.done(t, s)
	City.use(&"aldermere")


## threat_cleared needs the loss warning's card up and then down.
static func _threat(t) -> void:
	var s := Host.world(t, Vector2(640.0, 360.0))
	var m: Mission = s.m
	var alert := ThreatAlert.new()
	m._alert = alert
	var mt := MissionTips.new().setup(m)
	_settle(mt)
	t.check(not _names(mt).has("threat_cleared"), "threat: a card never shown names nothing")
	alert.state = ThreatAlert.State.CARD
	alert.visible = true
	t.check(not _names(mt).has("threat_cleared"), "threat: the card up names nothing yet")
	alert.visible = false
	var got := _names(mt)
	t.check(got == ["threat_cleared"], "threat: the card going down names threat_cleared (%s)" % [got])
	alert.state = ThreatAlert.State.CARD
	alert.visible = true
	_names(mt)
	alert.visible = false
	t.check(_names(mt).is_empty(), "threat: a second clearing names nothing")
	m._alert = null
	alert.free()
	m._rules.cast_made.disconnect(mt._on_cast)
	Host.done(t, s)


## F19: the mission builds a MissionTips only while tips are on, on a god night that is not the Crusade War.
static func _hosts(t) -> void:
	var s := Host.world(t, Vector2(640.0, 360.0))
	var m: Mission = s.m
	m._tips_ready()
	t.check(m._mission_tips == null, "hosts: with no Tips (tips off) the mission builds no MissionTips")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	var tips := Tips.new().setup(Settings.new(), SETTINGS, null)
	t.root.add_child(tips)
	m.god_night = false
	m._tips_ready()
	t.check(m._mission_tips == null, "hosts: a night with no god gets none")
	m.god_night = true
	m.mission_id = CrusadeBook.ID
	m._tips_ready()
	t.check(m._mission_tips == null, "hosts: a Crusade War night gets none")
	m.mission_id = "warning"
	m._tips_ready()
	t.check(m._mission_tips != null, "hosts: a god's night with tips on builds one")
	var first := m._mission_tips
	m._tips_ready()
	t.check(m._mission_tips == first, "hosts: a second intro's end keeps the same poller")
	Tips.screen_gone(m)
	m._rules.cast_made.disconnect(first._on_cast)
	m._mission_tips = null
	m.tree_exiting.emit()
	tips.free()
	Tips.reset()
	Host.done(t, s)

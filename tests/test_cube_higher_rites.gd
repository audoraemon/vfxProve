extends RefCounted
## Awaken at levels 20, 30 and 40 (Cube higher Awakens §2, §5, Task 9): the three higher chambers' rites are offered at their caps, built
## from the god, banked with their tier and gift, survive a save and have their words. The Sapling's def is what it was.

const Rite := preload("res://tests/test_god_rite.gd")
const Rig := preload("res://tests/cube_rig.gd")

const FILE := "user://test_cube_higher_rites_%s.cfg"
## Chamber id, god tier, level, name, stage, gift, plate's tier words.
const ROWS := [
	["cube_t2", 2, 20, "The Young Tree", "Young Tree", "walls_that_hold", "WRATH"],
	["cube_t3", 3, 30, "The Elder Tree", "Elder Tree", "plagues_stay_away", "RECKONING"],
	["cube_t4", 4, 40, "The Ancient Tree", "Ancient Tree", "halcyons_voice", "ASCENDANCE"],
]
const PLATES := {"cube_t2": "Plant a new seed in the Cube. Grow a Young Tree before dawn.",
	"cube_t3": "Plant a new seed in the Cube. Grow an Elder Tree before dawn.",
	"cube_t4": "Plant a new seed in the Cube. Grow an Ancient Tree before dawn."}
const THIRD := {"cube_t2": "A lantern bearer wakes the frightened and the sleeping near him.",
	"cube_t3": "A stone-breaker breaks the first raised gate on his road in 10 seconds.",
	"cube_t4": "Deaths that marchers see fill Halcyon's Gaze; full, it stops the tree."}
const HINTS := {"cube_t2": "Raise gate stones (1-8), then press Enter. Kill the lantern bearer first, then each inquisitor (red).",
	"cube_t3": "Raise gate stones (1-9), then press Enter. Stop the stone-breaker before he breaks a gate.",
	"cube_t4": "Raise gate stones (1-9), then press Enter. Strike where no other marcher sees it."}
const STEPS := {"cube_t2": ["Shape the maze", "Stop the inquisitors", "Put out the lantern"],
	"cube_t3": ["Shape the maze", "Stop the inquisitors", "Put out the lantern", "Stop the breaker"],
	"cube_t4": ["Shape the maze", "Stop the inquisitors", "Put out the lantern", "Stop the breaker", "Kill unseen"]}


static func run(t) -> void:
	GodTree.dev_fill = true
	City.use(&"aldermere")
	_offered(t)
	_def(t)
	_won(t)
	_lost(t)
	_saves(t)
	_words(t)
	_sapling_def(t)
	_dev_tab(t)
	_four_gifts(t)
	_play(t)
	_shows(t)
	_next_line(t)
	_hint_sapling(t)
	_hint_bearer(t)
	_hint_breaker(t)
	_hint_unseen(t)
	GodTree.dev_fill = false
	City.use(&"aldermere")
	Hud.reset_session()


## A god of `tier` at its cap with a full bar.
static func _god(tier: int) -> GodSlot:
	var s := GodSlot.make(1, Rite._type(), 5)
	s.tier = tier
	s.level = s.cap()
	s.divine_power = s.need()
	return s


static func _offered(t) -> void:
	for row: Array in ROWS:
		var id := String(row[0])
		var s := _god(int(row[1]))
		t.check(s.level == int(row[2]), "%s: the cap of tier %d is level %d" % [id, row[1], row[2]])
		t.check(GodNight.awaken_state(s) == "rite" and String(GodNight.rite_for(s).get("id", "")) == id and Game.awaken_target(s) == id,
			"%s: Awaken opens it (%s, %s)" % [id, GodNight.awaken_state(s), Game.awaken_target(s)])
		var st := HubStatus.new(s)
		t.check(st.awaken_shown() and not st.awaken_dim() and st.press("awaken").emit == "awaken", "%s: Awaken is lit in the hub" % id)
		s.notice = 100
		var hunt := GodNight.draw(s)
		t.check(HuntBook.has(hunt) and Game.awaken_target(s) == hunt, "%s: with the Notice full the Hunt comes first (%s)" % [id, Game.awaken_target(s)])
	var low := _god(2)
	low.level = 19
	t.check(GodNight.awaken_state(low) == "" and Game.awaken_target(low) == "", "level 19: nothing")
	var top := _god(5)
	top.level = GodSlot.MAX_LEVEL
	t.check(GodNight.awaken_state(top) == "" and Game.awaken_target(top) == "", "level 50: nothing")


static func _def(t) -> void:
	for row: Array in ROWS:
		var id := String(row[0])
		var s := _god(int(row[1]))
		s.bought["clock"] = 1
		s.gifts = PackedStringArray([RiteBook.WATCHFUL_BELL])
		var d := GodNight.def_for(s, id)
		var chamber := CubeChamber.for_id(id)
		t.check(d != null and d.id == id and d.tier == int(row[1]), "%s: the def and the god's tier" % id)
		if d == null:
			continue
		t.check(d.director == CubeDirector and d.city == StringName(id), "%s: the chamber's director and city (%s)" % [id, d.city])
		t.check(s.extra_clock() > 0.0 and is_equal_approx(d.clock, chamber.dawn + s.extra_clock()), "%s: dawn plus the Faith clock (%s)" % [id, d.clock])
		t.check(d.intro_banner == "%s - DAWN IN %s" % [String(row[3]).to_upper(), UiTheme.clock(d.clock)], "%s: the banner (%s)" % [id, d.intro_banner])
		t.check(d.camera_at == chamber.map.get_center(), "%s: the camera on the chamber" % id)
		t.check(GodNight.look_for(s, id) == Town.Look.NIGHT, "%s: a Night look" % id)
		t.check(d.pool == GodNight.pool_for(s) and d.slots == s.slots() and d.dp_capacity == s.max_might() and d.god_type == s.type,
			"%s: the god's learned abilities, slots and Might" % id)
		t.check(d.gifts == s.gifts, "%s: it carries the gifts already held (%s)" % [id, d.gifts])
	var banners := []
	for row: Array in ROWS:
		banners.append(GodNight.def_for(_god(int(row[1])), String(row[0])).intro_banner)
	t.check(banners == ["THE YOUNG TREE - DAWN IN 6:30", "THE ELDER TREE - DAWN IN 7:00", "THE ANCIENT TREE - DAWN IN 7:30"], "the three banners (%s)" % [banners])


static func _won(t) -> void:
	var s := _god(2)
	for row: Array in ROWS:
		var id := String(row[0])
		var tier := int(row[1])
		s.level = s.cap()
		var cap := s.cap()
		var points := s.points
		var won := GodNight.bank(s, id, PackedStringArray(), {"won": true, "rite": {"growth": 100}})
		t.check(s.tier == tier + 1 and s.cap() == cap + 10, "%s: won, the tier and the cap rise (tier %d, cap %d)" % [id, s.tier, s.cap()])
		t.check(s.points == points + GodSlot.AWAKEN_POINTS and won.points == 2, "%s: 2 points" % id)
		t.check(s.gifts.count(String(row[5])) == 1 and won.rite.gift == String(row[5]) and won.rite.stage == String(row[4]) and won.rite.name == String(row[3]),
			"%s: the gift once (%s, %s)" % [id, s.gifts, won.rite])
		var lines := RiteBook.plate_lines(id)
		var gift: Dictionary = RiteBook.GIFTS[String(row[5])]
		t.check(lines.size() == 3 and lines[0] == "AWAKENED - %s" % row[6] and lines[1] == "+2 ability points"
			and lines[2] == "Stolen: %s - %s" % [gift.name, gift.stolen], "%s: the plate's lines (%s)" % [id, lines])
		var out := ResultsScreen.god_lines({"god": won, "won": true})
		t.check(out.has("Stolen: %s - %s" % [gift.name, gift.stolen]), "%s: the results name the gift (%s)" % [id, out])
	t.check(s.gifts.size() == 3, "three gifts after three rites (%s)" % [s.gifts])


static func _lost(t) -> void:
	for row: Array in ROWS:
		var id := String(row[0])
		var s := _god(int(row[1]))
		var lost := GodNight.bank(s, id, PackedStringArray(), {"won": false, "reason": "dawn", "rite": {"growth": 40}})
		t.check(s.tier == int(row[1]) and s.capped() and s.gifts.is_empty() and s.notice == GodNight.NOTICE_LOST_RITE
			and lost.notice_change == GodNight.NOTICE_LOST_RITE and lost.rite.gift == "", "%s: lost, Notice +25, still capped, no gift" % id)
		var lines := ResultsScreen.god_lines({"god": lost, "won": false})
		t.check(lines.has("The %s grew to 40%%" % row[4]), "%s: the lost line names the stage (%s)" % [id, lines])


static func _saves(t) -> void:
	for row: Array in ROWS:
		var id := String(row[0])
		var file := FILE % id
		var s := _god(int(row[1]))
		s.in_night = id
		t.check(s.write(file) == OK, "%s: the file writes" % id)
		var back := GodSlot.read(file)
		t.check(back != null and back.in_night == id, "%s: the open night reads back (%s)" % [id, back.in_night if back != null else "null"])
		if back != null:
			var f := GodNight.forfeit(back)
			t.check(f.rite.id == id and f.rite.name == String(row[3]) and not f.rite.won and back.notice == GodNight.NOTICE_LOST_RITE, "%s: forfeit is a lost rite of that name (%s)" % [id, f.rite])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var file := FILE % "gifts"
	var s := _god(4)
	s.gifts = PackedStringArray([RiteBook.WATCHFUL_BELL, RiteBook.WALLS_THAT_HOLD, RiteBook.PLAGUES_STAY_AWAY, RiteBook.HALCYONS_VOICE])
	s.write(file)
	var back := GodSlot.read(file)
	t.check(back != null and back.gifts == s.gifts, "four gifts survive a write and a read (%s)" % [back.gifts if back != null else "null"])
	var old := _god(2)  # a save from before this work: capped at 20, nothing open
	old.write(file)
	back = GodSlot.read(file)
	t.check(back != null and GodNight.awaken_state(back) == "rite" and Game.awaken_target(back) == "cube_t2", "a capped level-20 save offers the rite")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


static func _words(t) -> void:
	for row: Array in ROWS:
		var id := String(row[0])
		var stage := String(row[4])
		var r := RiteBook.row(id)
		t.check(r.level == int(row[2]) and r.name == row[3] and r.stage == stage and r.gift == row[5] and r.plate == PLATES[id]
			and r.lose_line == "Dawn comes, or too few believers are left.", "%s: the row (%s)" % [id, r])
		var m := MissionBook.cube_rite(id)
		t.check(m.id == id and m.name == row[3] and m.tier == int(row[1]) and m.goal == "Grow the %s before dawn" % stage
			and m.goal_label == "The %s ripens" % stage and m.lose == r.lose_line and m.brief.size() == 3 and m.brief[2] == THIRD[id], "%s: the mission's words (%s)" % [id, m.brief])
		t.check(MissionHints.line(id) == HINTS[id], "%s: the hint (%s)" % [id, MissionHints.line(id)])
		var steps := []
		for st: Dictionary in MissionSteps.steps(id):
			steps.append(String(st.t))
		t.check(steps == STEPS[id], "%s: the steps (%s)" % [id, steps])
		t.check(MissionNeeds.of(id) == MissionNeeds.of("cube_t1"), "%s: the needs are the Sapling's" % id)
		var e := MissionInfo.entry(id)
		t.check(MissionInfo.IDS.has(id) and not e.is_empty(), "%s: an Info Panel entry" % id)
		var texts: Array[String] = [m.name, m.goal, m.goal_label, m.intro_banner, MissionHints.line(id), r.plate]
		texts.append_array(Array(m.brief))
		for o: Objective in m.objectives():
			texts.append(o.label)
		if not e.is_empty():
			var purpose := String(e.purpose)
			t.check(purpose != "" and purpose.length() <= MissionInfo.PURPOSE_MAX and PowerBook.named_in(purpose) == "", "%s: the purpose (%d)" % [id, purpose.length()])
			t.check(e.cards.size() >= MissionInfo.MIN_CARDS and e.cards.size() <= MissionInfo.MAX_CARDS, "%s: %d cards" % [id, e.cards.size()])
			texts.append(purpose)
			for c: Dictionary in e.cards:
				var words := "%s %s" % [c.title, c.text]
				t.check(String(c.title).length() <= MissionInfo.TITLE_MAX and String(c.text).length() <= MissionInfo.TEXT_MAX and PowerBook.named_in(words) == "",
					"%s: a card within limits (%s: %d, %s)" % [id, c.title, String(c.text).length(), PowerBook.named_in(words)])
				texts.append(words)
		City.use(StringName(id))
		var director := CubeDirector.new()
		director.chamber = CubeChamber.for_id(id)
		director.maze = CubeMaze.of(director.chamber)
		director.believers = CubeBelievers.new()
		var tour := director.tour()
		t.check(tour.size() >= 3, "%s: a tour (%d)" % [id, tour.size()])
		for stop: Array in tour:
			texts.append(String(stop[1]))
		City.use(&"aldermere")
		var saplings := texts.filter(func(x: String) -> bool: return x.contains("Sapling"))
		t.check(saplings.is_empty(), "%s: no Sapling in any of its words (%s)" % [id, saplings])


static func _sapling_def(t) -> void:
	var m := MissionBook.cube_t1()
	t.check(m.id == "cube_t1" and m.name == "The Sapling" and m.tier == 1 and m.city == &"cube_t1" and m.director == CubeDirector,
		"the Sapling: id, name, tier, city, director")
	t.check(m.brief == PackedStringArray(["Raise gate stones to lengthen Halcyon's road; the tree must stay reachable.",
		"Believers chant to grow the tree; a burning Lantern stone stops it.", "Grow the Sapling before dawn. Gates move only while you plan."]), "the Sapling: brief")
	t.check(m.goal == "Grow the Sapling before dawn" and m.goal_label == "The Sapling ripens" and m.lose == "Dawn comes, or too few believers are left.", "the Sapling: goal and lose")
	t.check(m.lose_titles == {CubeDirector.LOST_NONE: "NO BELIEVER IS LEFT", CubeDirector.LOST_FEW: "TOO FEW ARE LEFT TO CHANT",
		CubeDirector.LOST_LATE: "DAWN IS TOO NEAR"}, "the Sapling: lose titles")
	t.check(m.slots == 4 and m.dp_capacity == 0 and m.clock == 360.0 and m.profile == "unaware" and m.intro_banner == "THE SAPLING", "the Sapling: numbers and banner")
	t.check(m.camera_at == Vector2.ZERO and m.intro_from == Vector2(0.0, 10.0), "the Sapling: camera")
	t.check(m.default_loadout == GodTree.starting("ruin") + GodTree.starting("dominion"), "the Sapling: loadout")
	var o := m.objectives()
	t.check(o.size() == 2 and o[0] is CubeObjective and o[0].label == "Grow the Sapling" and o[1] is ClockObjective, "the Sapling: objectives")


static func _dev_tab(t) -> void:
	var want := ["cube_t1", "cube_t2", "cube_t3", "cube_t4"]
	t.check(MissionBook.rite_missions().map(func(m: MissionDef) -> String: return m.id) == want, "rite_missions: the four in order")
	var board := MissionBoard.new()
	board.dev = true
	board.setup(SaveFile.new(), "warning")
	board.open_tab(MissionBoard.DEV_TIER)
	var ids := Array(board.missions())
	t.check(ids.slice(ids.size() - 4) == want, "the DEV tab's last four cards (%s)" % [ids])
	var room := MissionBoard.card_rect(0, mini(ids.size(), MissionBoard.DEV_PAGE)).size.x - 2.0 * MissionBoard.PAD
	for id: String in want:
		for line in UiTheme.wrap(board.card_title(id), room, UiTheme.SIZE_BIG):
			t.check(UiTheme.width(line, UiTheme.SIZE_BIG) <= room, "%s: the card's title fits (%s)" % [id, line])
	board.free()


static func _four_gifts(t) -> void:
	var s := _god(4)
	s.gifts = PackedStringArray([RiteBook.WATCHFUL_BELL, RiteBook.WALLS_THAT_HOLD, RiteBook.PLAGUES_STAY_AWAY, RiteBook.HALCYONS_VOICE])
	var line := HubStatus.new(s).gifts_line()
	t.check(line.contains("The Watchful Bell") and line.contains("Halcyon's Voice") and UiTheme.width(line, UiTheme.SIZE_BODY) <= GodChamber.LINE_WIDTH,
		"the hub's gifts line fits one row (%s px: %s)" % [UiTheme.width(line, UiTheme.SIZE_BODY), line])
	var ids: Array = [RiteBook.SAPLING, "cube_t2", "cube_t3", "cube_t4", "warning", "feud"]
	for id: String in ids:
		var god := _god(maxi(1, ROWS.map(func(r: Array) -> String: return r[0]).find(id) + 2))
		god.gifts = s.gifts.duplicate()
		var prep := PrepareScreen.new()
		prep.god = god
		prep.setup(GodNight.def_for(god, id), PackedStringArray())
		var hint_lines := UiTheme.wrap(prep.hint_text(), PrepareScreen.PANEL.size.x - 8.0, UiTheme.SIZE_SMALL).size()
		var limit := PrepareScreen.PANEL.end.y - 8.0 - UiTheme.LINE_SMALL * float(hint_lines)
		var bare := _god(god.tier)
		var none := PrepareScreen.new()
		none.god = bare
		none.setup(GodNight.def_for(bare, id), PackedStringArray())
		if not prep.is_rite():
			limit = maxf(limit, none.brief_bottom())  # some boards' rows are tall without any gift: the four may add nothing to them
		none.free()
		t.check(prep.brief_bottom() <= limit, "%s: Prepare with four gifts ends at %s, limit %s" % [id, prep.brief_bottom(), limit])
		if not prep.is_rite():
			var words := ""
			for r: Array in prep.brief_rows():
				if r[0] == "GIFTS":
					words = String(r[1])
			t.check(words == "slower bell, weaker walls, faster plagues, quicker panic", "%s: the GIFTS row says all four in short (%s)" % [id, words])
		prep.free()


static func _play(t) -> void:
	t.check(Game.play_id("cube_t3", "") == "cube_t3" and Game.play_id("cube_t4", "") == "cube_t4", "--play takes a higher rite's id")
	t.check(Game.play_tier("cube_t2") == 2 and Game.play_tier("cube_t3") == 3, "its tier is the chamber's")
	t.check(Game.play_might_tier("cube_t4", "ruin", false, false) == 4, "and so is its Might")


static func _shows(t) -> void:
	for id: String in CubeChamber.IDS:
		t.check(Game.show_chamber(PackedStringArray(["--cube-chamber=" + id])) == id, "--cube-chamber=%s photographs that chamber" % id)
	t.check(Game.show_chamber(PackedStringArray()) == "cube_t1" and Game.show_chamber(PackedStringArray(["--cube-chamber=cube_t9"])) == "cube_t1",
		"none or an unknown one: The Sapling")


## The HUD's two long sentences are two rows each in a higher chamber (one row widens the panel over the clock); The Sapling's are one.
static func _next_line(t) -> void:
	for id: String in CubeChamber.IDS:
		var s := Rig.world(id)
		var d: CubeDirector = s.d
		var rows := Array(d.hud_rows()).filter(func(x: String) -> bool: return x.begins_with("NEXT") or x.begins_with("FROM THE"))
		if id == "cube_t1":
			t.check(rows == [d.next_line()] and d.hud_rows() == d.hud_lines(), "%s: one row (%s)" % [id, rows])
		else:
			t.check(rows.size() == 2 and rows[1].begins_with("FROM THE ") and "%s %s" % rows == d.next_line(), "%s: two rows (%s)" % [id, rows])
			d.begin()
			d._force_lit(true)
			var held := Array(d.hud_rows())
			var i := held.find("THE TREE IS NOT GROWING -")
			t.check(i >= 0 and held[i + 1] == CubeDirector.WHY_LIT, "%s: why it does not grow, on its own row (%s)" % [id, held])
		# The pace warning is not said over "not growing" in the higher chambers; the Sapling says both.
		if id == "cube_t1":
			d.begin()
			d._force_lit(true)
		s.rules.time_left = 1.0
		var said := Array(d.hud_lines())
		t.check(not d.will_ripen() and (CubeDirector.PACE_WARNING in said) == (id == "cube_t1"), "%s: not growing, the pace line (%s)" % [id, said])
		d._force_lit(false)
		t.check(d.not_growing() != "" or CubeDirector.PACE_WARNING in d.hud_lines(), "%s: growing again but too slow, it is warned (%s)" % [id, d.hud_lines()])
		Rig.done(s)


## The step line's words for the chamber's own mission (the rig wears The Sapling's mission frame).
static func _step_now(s: Dictionary) -> String:
	s.def.id = (s.d as CubeDirector).chamber.id
	return String(MissionSteps.current(s.rules).get("t", ""))


static func _hint_sapling(t) -> void:
	var s := Rig.world("cube_t1")
	var d: CubeDirector = s.d
	t.check(d.hint_phases() == PackedStringArray(["plan", "stop"]) and d.hint_phase() == "plan", "The Sapling: its two phases")
	d.begin()
	Rig.step(s, 3.0)
	t.check(d.hint_phase() == "stop", "The Sapling: stop in the Fight")
	Rig.done(s)
	for row: Array in ROWS:
		var id := String(row[0])
		var own := MissionBook.cube_rite(id).make_director().hint_phases()
		var want := {"cube_t2": ["plan", "stop", "bearer"], "cube_t3": ["plan", "stop", "bearer", "breaker"], "cube_t4": ["plan", "stop", "bearer", "breaker", "unseen"]}
		t.check(own == PackedStringArray(want[id]), "%s: its director's phases before setup (%s)" % [id, own])


static func _hint_bearer(t) -> void:
	var s := Rig.world("cube_t2")
	var d: CubeDirector = s.d
	Rig.wave(s, [{"entrance": 0, "soldiers": 3, "bearer": true}])
	d.lone = true
	t.check(d.hint_phase() == "plan", "a Plan is a plan")
	d.begin()
	Rig.step(s, 3.0)
	var rule := d.rule(&"bearer") as CubeBearer
	t.check(d.hint_phase() == "bearer" and _step_now(s) == "Put out the lantern", "a bearer in the maze: the lantern's step (%s)" % _step_now(s))
	rule.bearer().die(&"smite")
	Rig.step(s, 0.2)
	t.check(d.hint_phase() == "stop" and _step_now(s) == "Stop the inquisitors", "he is dead: the inquisitors' step (%s)" % _step_now(s))
	Rig.done(s)


static func _hint_breaker(t) -> void:
	var s := Rig.world("cube_t3")
	var d: CubeDirector = s.d
	var gate := int(CubeBreaker.first_gate(d.maze, d.maze.entrance_spawns()[0], _all_up(d)).gate)
	d.toggle_gate(gate)
	Rig.wave(s, [{"entrance": 0, "soldiers": 3, "bearer": true, "breaker": true}])
	d.lone = true
	d.begin()
	Rig.step(s, 3.0)
	t.check(d.hint_phase() == "breaker" and _step_now(s) == "Stop the breaker", "walking to a raised gate: his step, before the lantern's (%s)" % _step_now(s))
	var limit := Rig.until(s, 200.0, func() -> bool: return not d.raised[gate])
	t.check(limit < 200.0 and d.hint_phase() == "bearer", "the gate is down and none is ahead: the lantern's again (%s, %.0f s)" % [d.hint_phase(), limit])
	Rig.done(s)


static func _hint_unseen(t) -> void:
	var s := Rig.world("cube_t4")
	var d: CubeDirector = s.d
	Rig.wave(s, [{"entrance": 0, "soldiers": 3}])
	d.lone = true
	d.begin()
	Rig.step(s, 3.0)
	var gaze := d.rule(&"gaze") as CubeGaze
	gaze.value = 49.0
	t.check(d.hint_phase() == "stop", "the Gaze under 50: stop (%s)" % d.hint_phase())
	gaze.value = 50.0
	t.check(d.hint_phase() == "unseen" and _step_now(s) == "Kill unseen", "at 50: kill unseen (%s)" % _step_now(s))
	Rig.done(s)


static func _all_up(d: CubeDirector) -> Array:
	var up := []
	up.resize(d.maze.slots().size())
	up.fill(true)
	return up

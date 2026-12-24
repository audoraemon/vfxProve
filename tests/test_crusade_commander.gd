extends RefCounted
## Crusade War 3 Task 7 (spec §8.1, §8.2, §8.5; CW3-31 to CW3-33): Halcyon's commander. The pick (the Marshal first, then never the same twice in a row,
## fixed by a hash, no saved key), the words (verbs only), the plan knobs (the Marshal's are CW2's numbers; no knob is a figure's number), the muster
## that carries him, and what every screen says before the clock: the plate row, the plate's heading, the hub line, Prepare's LEADER row, the Deploy
## dock and the Info Panel card.

const TOWNS := ["aldermere", "capital"]


static func run(t) -> void:
	GodTree.dev_fill = true  # a gauge night: Prepare is read-only with the crusade's one-line hint, as in the game
	_pick(t)
	_names(t)
	_words(t)
	_plan(t)
	_muster(t)
	_slot_pick(t)
	_screens(t)
	_deploy(t)
	_info(t)
	GodTree.dev_fill = false
	City.use(&"aldermere")


static func _slot(n := 0, p_seed := 7) -> GodSlot:
	var s := GodSlot.make(1, "ruin", p_seed)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": 198, "capital": 385}
	s.night = 6
	s.crusades = {"aldermere": n, "capital": n}
	s.crusade_at = {"aldermere": s.night, "capital": s.night + 2}
	s.veterans = {"aldermere": 5, "capital": 5}
	s.trophies = {"aldermere": 4, "capital": 4}
	return s


static func _pick(t) -> void:
	t.check(WarCommander.IDS == ["marshal", "zealot", "siege", "hunter"], "four commanders, the Marshal first")
	var differ := false
	for seed_n in [1, 7, 42, 31337, 987654321]:
		for town: String in TOWNS:
			t.check(CrusadeBook.commander_for(seed_n, town, 0) == "marshal", "seed %d %s: the first crusade is the Marshal's" % [seed_n, town])
			var prev := "marshal"
			var seen := {}
			for n in range(1, 21):
				var c := CrusadeBook.commander_for(seed_n, town, n)
				seen[c] = true
				if c == prev or c == "marshal" or not WarCommander.IDS.has(c):
					t.check(false, "seed %d %s crusade %d: %s after %s breaks the rule" % [seed_n, town, n, c, prev])
				t.check(c == CrusadeBook.commander_for(seed_n, town, n), "the pick is deterministic")
				prev = c
			t.check(seen.size() == 3, "seed %d %s: all three temperaments take a turn in twenty crusades (%s)" % [seed_n, town, seen.keys()])
	# Walked, not stored: any n gives the same answer however it is reached; towns and seeds differ somewhere.
	for n in range(0, 21):
		differ = differ or CrusadeBook.commander_for(7, "aldermere", n) != CrusadeBook.commander_for(7, "capital", n) \
			or CrusadeBook.commander_for(7, "aldermere", n) != CrusadeBook.commander_for(8, "aldermere", n)
	t.check(differ, "towns and seeds do not share one sequence")
	t.check(CrusadeBook.commander_for(7, "aldermere", -3) == "marshal" and CrusadeBook.commander_for(7, "aldermere", 500) != "marshal", "a negative count is the first crusade; a huge one still answers")
	# past the banners' 99: the count the god keeps goes on past it, and the pick never repeats there
	t.check(Conquest.CRUSADES_CAP > Conquest.TROPHY_CAP + 50, "the crusades fought are counted past the banners' 99 (cap %d)" % Conquest.CRUSADES_CAP)
	var repeats := 0
	for n in range(90, 140):
		if CrusadeBook.commander_for(7, "aldermere", n) == CrusadeBook.commander_for(7, "aldermere", n - 1):
			repeats += 1
	t.check(repeats == 0, "the commander never repeats across crusades 90 to 139 (%d repeats)" % repeats)


static func _names(t) -> void:
	for id in WarCommander.IDS:
		t.check((CrusadeBook.COMMANDER_NAMES[id] as Array).size() == 4, "%s has four names" % id)
	var seen := {}
	for seed_n in [1, 7, 42, 99]:
		for n in range(0, 21):
			var id := CrusadeBook.commander_for(seed_n, "aldermere", n)
			var nm := CrusadeBook.commander_name(seed_n, "aldermere", n)
			t.check((CrusadeBook.COMMANDER_NAMES[id] as Array).has(nm), "seed %d crusade %d: %s is one of %s's names" % [seed_n, n, nm, id])
			t.check(nm == CrusadeBook.commander_name(seed_n, "aldermere", n), "the name is deterministic")
			seen[nm] = true
	t.check(seen.size() >= 8, "the names vary (%d seen)" % seen.size())
	var all := {}
	for id in WarCommander.IDS:
		for nm: String in CrusadeBook.COMMANDER_NAMES[id]:
			t.check(not all.has(nm), "%s is used once" % nm)
			all[nm] = true


static func _words(t) -> void:
	var lint = load("res://tests/test_mission_info.gd")
	for id in WarCommander.IDS:
		var w := WarCommander.words(id)
		t.check(String(w.title).begins_with("the ") and String(w.tell) != "" and String(w.counter) != "", "%s has a title, a tell and a counter" % id)
		for key in ["title", "tell", "counter"]:
			t.check(lint._names_power(String(w[key])) == "", "%s's %s names no power (%s)" % [id, key, lint._names_power(String(w[key]))])
	t.check(WarCommander.words("marshal").tell == "He fights by the book." and WarCommander.words("zealot").title == "the Zealot" and WarCommander.words("siege").title == "the Siege-master"
		and WarCommander.words("hunter").title == "the Hunter", "the spec's words")
	for god in GodTree.RING:
		for id in ["zealot", "siege", "hunter"]:
			var line := String(WarCommander.words(id, god).counter)
			t.check(line != "" and lint._names_power(line) == "", "%s vs %s: a counter in verbs that names no power (%s)" % [god, id, line])
			if god != "ruin":
				t.check(line != String(WarCommander.words(id).counter), "%s vs %s: the counter is not Ruin's (%s)" % [god, id, line])
	t.check(WarCommander.words("zealot", "decree").counter != WarCommander.words("zealot", "dominion").counter and WarCommander.words("zealot", "nogod").counter == WarCommander.words("zealot").counter, "the counter follows the god; no god keeps the default")
	t.check(WarCommander.words("nope") == WarCommander.words("marshal") and WarCommander.valid("") == "marshal", "an unknown id is the Marshal")
	t.check(WarCommander.led_by("zealot", "Brother Osric") == "Led by Brother Osric, the Zealot" and WarCommander.led_clause("hunter", "") == "led by the Hunter"
		and WarCommander.tell_clause("zealot") == "he charges early: stakes and a held line blunt him", "the led-by forms and the tell's clause")


static func _plan(t) -> void:
	var m := WarCommander.plan("marshal")
	t.check(is_equal_approx(float(m.second_wave_at), CrusadeDirector.SECOND_WAVE_AT) and is_equal_approx(float(m.halt_short), CrusadeDirector.HOST_STANDS_SHORT)
		and is_equal_approx(float(m.push_after), CrusadeDirector.PUSH_AFTER), "the Marshal's plan is CW2's numbers")
	t.check((m.escort as Array).is_empty() and not bool(m.siege_hold) and not bool(m.vanguard_first) and not bool(m.press_at_once) and not bool(m.crossbow_flanks)
		and (m.hunt as Array).is_empty() and not bool(m.hunt_guard), "the Marshal has no escort, no hold, no hunt")
	var z := WarCommander.plan("zealot")
	t.check(is_equal_approx(float(z.second_wave_at), CrusadeDirector.SECOND_WAVE_AT - WarCommander.ZEALOT_EARLY) and is_equal_approx(float(z.second_wave_at), 70.0)
		and float(z.halt_short) == 0.0 and is_equal_approx(float(z.push_after), 10.0) and bool(z.press_at_once) and bool(z.vanguard_first), "the Zealot: wave 2 at 70, no halt, push 10, flagellants first")
	var s := WarCommander.plan("siege")
	t.check(float(s.halt_short) == 9.0 and bool(s.siege_hold) and float(s.siege_wait) == 30.0 and (s.escort as Array) == ["ram", "engine"] and int(s.wall_every) == 1
		and bool(s.crossbow_flanks) and is_equal_approx(float(s.second_wave_at), 84.0), "the Siege-master: halts at 9, waits 30, escorts the ram and the engine, every stone at the wall")
	var h := WarCommander.plan("hunter")
	t.check((h.hunt as Array) == ["flank", "riders", "vanguard"] and bool(h.hunt_guard) and is_equal_approx(float(h.second_wave_at), 84.0), "the Hunter hunts with knights, riders and vanguard, and his guard joins")
	var keys := (m as Dictionary).keys()
	for id in WarCommander.IDS:
		t.check((WarCommander.plan(id) as Dictionary).keys() == keys, "%s's plan has every knob" % id)
		for k: String in WarCommander.plan(id):
			t.check(not (k in ["health", "blow", "reach", "pace", "count", "morale"]), "%s: knob %s is not a figure's number" % [id, k])
	t.check(WarCommander.plan("zealot").second_wave_at >= 0.0 and WarCommander.ZEALOT_EARLY < CrusadeDirector.SECOND_WAVE_AT, "the early wave is still after 0:00")
	t.check(WarCommander.SIEGE_WAIT <= CrusadeDirector.LONGEST_WAIT, "the Siege-master's wait is within the 60 s rule")


## A temperament never changes a figure's numbers (CW3-31): the muster's unit table is the same for every commander.
static func _muster(t) -> void:
	var base := CrusadeMuster.make("aldermere", 198, 4, 5)
	t.check(base.commander == "marshal" and base.commander_name == "", "a plain muster is the Marshal's, unnamed (dev runs)")
	for id in WarCommander.IDS:
		var m := CrusadeMuster.make("aldermere", 198, 4, 5, -1, [], id)
		t.check(m.commander == id and m.units == base.units and m.tools == base.tools and m.squads(1) == base.squads(1) and m.squads(0) == base.squads(0)
			and m.total(1) == base.total(1) and m.total(0) == base.total(0), "%s: the same figures and squads as the Marshal's" % id)
	t.check(CrusadeMuster.make("aldermere", 198, 4, 1, -1, [], "wizard").commander == "marshal", "an unknown commander is the Marshal")


static func _slot_pick(t) -> void:
	for n in range(0, 12):
		var s := _slot(n)
		var m := CrusadeBook.muster_for(s, "aldermere")
		var want := CrusadeBook.commander_for(s.seed, "aldermere", n)
		t.check(m.commander == want and m.commander_name == CrusadeBook.commander_name(s.seed, "aldermere", n), "crusade %d: the muster carries %s" % [n, want])
		t.check(String(CrusadeBook.commander_of(s, "aldermere").id) == want, "commander_of answers the same")
		if n == 0:
			t.check(m.commander == "marshal" and m.commander_name != "", "the first crusade is the Marshal, with a name")
	t.check(CrusadeBook.commander_of(null, "aldermere") == {"id": "marshal", "name": ""}, "no slot (dev): the Marshal, unnamed")
	var odd := _slot(3)
	odd.crusades = {"aldermere": -4}
	t.check(String(CrusadeBook.commander_of(odd, "aldermere").id) == "marshal", "a negative saved count is the first crusade")
	# The def the night is built from carries him (Prepare, Deploy and the Info Panel read it there).
	var s2 := _slot(2)
	var def := GodNight.def_for(s2, CrusadeBook.ID, "aldermere", s2.tier)
	t.check(def.muster.commander == CrusadeBook.commander_for(s2.seed, "aldermere", 2), "the night's def carries the commander")


static func _map(god: GodSlot) -> WorldMap:
	var map := WorldMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.setup(god)
	map._page_sound = false
	return map


## A slot at crusade `n` of every temperament: find the n whose commander is `id`.
static func _n_for(id: String, p_seed := 7) -> int:
	for n in range(0, 60):
		if CrusadeBook.commander_for(p_seed, "aldermere", n) == id:
			return n
	return -1


static func _screens(t) -> void:
	for id in WarCommander.IDS:
		var n := _n_for(id)
		t.check(n >= 0, "a crusade with %s exists" % id)
		var s := _slot(n)
		s.crusades = {"aldermere": n, "capital": n}
		var lead := CrusadeBook.commander_of(s, "aldermere")
		var said := WarCommander.led_clause(id, String(lead.name))
		# Hub line and the plate's heading.
		var hub := HubStatus.crusade_words(s, "aldermere")
		var marks := HubStatus.marks_line(s, "aldermere")
		t.check(not hub.contains(WarCommander.tell_clause(id)) and (marks.contains(said) or marks.contains(String(lead.name))) and UiTheme.width(marks, UiTheme.SIZE_SMALL) <= HubStatus.MARKS_ROOM,
			"%s: the hub's marks line names the leader and fits (%s)" % [id, marks])
		var map := _map(s)
		var head := map.crusade_line("aldermere")
		t.check(head.ends_with(" - " + WarCommander.tell_clause(id)) and head.contains(said), "%s: the plate's heading adds what he does (%s)" % [id, head])
		# The plate row: first, and it fits above the seal; every row still fits.
		for town: String in TOWNS:
			s.crusades[town] = n
			var rows := map.crusade_plate_rows(town)
			t.check(not rows.is_empty() and String(rows[0][0]).contains(String(CrusadeBook.commander_of(s, town).name).split(",")[0]), "%s %s: the plate's first row names the leader (%s)" % [id, town, rows[0][0] if not rows.is_empty() else ""])
			t.check(rows.size() == 5, "%s %s: the plate stays at five rows (%d)" % [id, town, rows.size()])
			for k in rows.size():
				var at := map.plate_row_at(town, k)
				t.check(UiTheme.width_in(String(rows[k][0]), UiTheme.SIZE_SMALL, float(at.room)) <= float(at.room), "%s %s: row '%s' fits its %.0f units" % [id, town, rows[k][0], at.room])
			t.check(float(map.plate_row_at(town, 0).room) >= map.full_room() - 0.5, "the leader row has the full width")
		map.free()
		# Prepare's LEADER row.
		var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere", s.tier)
		var prep := PrepareScreen.new()
		prep.god = s
		prep.setup(def, PackedStringArray())
		var rows := prep.brief_rows()
		var labels := PackedStringArray()
		for r: Array in rows:
			labels.append(String(r[0]))
		t.check(labels[1] == "LEADER" and labels.size() == 8, "%s: Prepare's second row is LEADER (%s)" % [id, labels])
		t.check(String(rows[1][1]) == "%s, %s" % [lead.name, WarCommander.words(id).title], "%s: the LEADER row says name and temperament (%s)" % [id, rows[1][1]])
		var limit := PrepareScreen.PANEL.end.y - 8.0 - UiTheme.LINE_SMALL * float(UiTheme.wrap(prep.hint_text(), PrepareScreen.PANEL.size.x - 8.0, UiTheme.SIZE_SMALL).size())
		t.check(prep.brief_bottom() <= limit, "%s: the briefing with LEADER ends at %s, above the hint's %s" % [id, prep.brief_bottom(), limit])
		prep.free()
	# Every name at its widest still fits the plate's full row, in some form.
	for id in WarCommander.IDS:
		for nm: String in CrusadeBook.COMMANDER_NAMES[id]:
			var text := WorldMap.leader_text(id, nm, WorldMap.PLATE.size.x - 28.0)
			t.check(UiTheme.width(text, UiTheme.SIZE_SMALL) <= WorldMap.PLATE.size.x - 28.0, "%s fits the plate's top row as '%s'" % [nm, text])
	# The hub's widest lines still fit the frame, at the deepest level (two tools) and with every name.
	var widest := 0.0
	var widest_marks := 0.0
	for id in WarCommander.IDS:
		for fought in [_n_for(id), _n_for(id) + 3]:
			var s := _slot(fought)
			s.crusade_at = {"aldermere": s.night + 2}
			s.crusades = {"aldermere": fought}
			s.veterans = {"aldermere": 13}
			s.trophies = {"aldermere": 99}
			widest = maxf(widest, UiTheme.width(HubStatus.crusade_words(s, "aldermere"), UiTheme.SIZE_BODY))
			widest_marks = maxf(widest_marks, UiTheme.width(HubStatus.marks_line(s, "aldermere"), UiTheme.SIZE_SMALL))
	t.check(widest + 10.0 <= 630.0 and widest_marks + 10.0 <= 630.0, "the longest hub lines fit the frame (%.0f, marks %.0f)" % [widest, widest_marks])


static func _deploy(t) -> void:
	for id in WarCommander.IDS:
		var s := _slot(_n_for(id))
		s.crusades = {"aldermere": _n_for(id)}
		s.faith = 100
		var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere")
		var o := CrusadeDeploy.options_for(def, 198)
		var lead := CrusadeBook.commander_of(s, "aldermere")
		t.check(o.commander == id and o.commander_name == lead.name and o.commander_title == WarCommander.words(id).title and o.commander_tell == WarCommander.words(id).tell,
			"%s: the Deploy options carry the commander" % id)
		var panel := CrusadeDeploy.new().setup(o)
		var texts := panel.texts()
		var at := texts.find("HALCYON'S COMMANDER")
		var title := String(WarCommander.words(id).title)
		t.check(at >= 0 and at < texts.find("HALCYON BRINGS") and texts[at + 1] == String(lead.name) and texts[at + 2] == title.substr(0, 1).to_upper() + title.substr(1),
			"%s: HALCYON'S COMMANDER stands above HALCYON BRINGS with the name and the temperament (%s)" % [id, texts.slice(0, 5)])
		var tell := ""
		for line in UiTheme.wrap(String(WarCommander.words(id).tell), CrusadeDeploy.RIGHT_W - 2.0 * CrusadeDeploy.PAD, UiTheme.SIZE_SMALL):
			t.check(texts.has(line), "%s: the tell's line '%s' is on the dock" % [id, line])
			tell += line + " "
		t.check(panel.overflow().is_empty(), "%s: no dock line runs past its edge (%s)" % [id, panel.overflow()])
		var r: Dictionary = panel.rects()
		t.check((r.right as Rect2).end.y < CrusadeDeploy.VIEW.y * 0.8, "%s: the right dock stays short of the screen's foot (%.0f)" % [id, (r.right as Rect2).end.y])
		panel.free()
	var dev := CrusadeDeploy.options_for(MissionDef.new())
	t.check(dev.commander == "marshal" and dev.commander_name == "", "a def with no muster: the Marshal")


static func _info(t) -> void:
	var lint = load("res://tests/test_mission_info.gd")
	for id in WarCommander.IDS:
		var s := _slot(_n_for(id))
		s.crusades = {"aldermere": _n_for(id)}
		var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere", s.tier)
		var rules := Rules.new()
		rules.mission = def
		var cards: Array = MissionInfo.panel_for(rules).cards
		var last: Dictionary = cards[cards.size() - 1]
		var w := WarCommander.words(id)
		t.check(String(last.title) == String(w.title).substr(0, 1).to_upper() + String(w.title).substr(1) and String(last.text) == "%s %s" % [w.tell, w.counter] and String(last.spot) == "",
			"%s: the panel's last card is the commander (%s)" % [id, last.title])
		t.check(String(last.title).length() <= MissionInfo.TITLE_MAX and String(last.text).length() <= MissionInfo.TEXT_MAX and lint._names_power(String(last.text)) == "",
			"%s: the card keeps the book's limits and names no power (%d)" % [id, String(last.text).length()])
		t.check(UiTheme.wrap(String(last.text), InfoPanel.CARD_W, UiTheme.TEXT_S).size() <= InfoPanel.TEXT_LINES, "%s: the card wraps within the card's lines" % id)
		rules.free()
	t.check(MissionInfo.entry(CrusadeBook.ID).cards.size() == 6, "the book's own entry stays six cards")

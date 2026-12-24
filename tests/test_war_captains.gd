extends RefCounted
## Crusade War 4 (D2): the captains' table: every commander, level, town and host size gives one valid, deterministic, lint-clean choice; the rows hit as the table says; the director stands the host
## at the choice before the clock; Prepare shows the line before the battle and Results after it.

const HS := [8, 60, 119, 230, 250]
const LEVELS := [1, 2, 3, 4, 5, 6, 7]


const Dir := preload("res://tests/test_crusade_director.gd")


static func run(t) -> void:
	_counts(t)
	_rows(t)
	_everywhere(t)
	_director(t)
	_screens(t)


static func _counts(t) -> void:
	for pair: Array in [[8, 1], [60, 2], [119, 2], [230, 4], [250, 4]]:
		t.check(WarCaptains.works_count(int(pair[0])) == int(pair[1]), "works_count(%d) = %d" % [pair[0], pair[1]])


static func _rows(t) -> void:
	var z := WarCaptains.choose(WarCommander.ZEALOT, ["tower", "riders"], 250, 900)
	t.check(z.why == "zealot" and z.at == "ford" and z.works == ["oil", "oil", "stakes", "barricade"], "a Zealot: the ford, oil first (%s)" % [z])
	var advice := WarCommander.tell_of(WarCommander.ZEALOT)
	for god in ["", "ruin", "death", "veil", "passage", "decree", "dominion"]:
		advice += " " + String(WarCommander.words(WarCommander.ZEALOT, god).counter)
	t.check(WarCaptains.choose(WarCommander.ZEALOT, [], 8, 900).works == ["oil"] and advice.contains("ford") and advice.contains("oil") and not advice.contains("stake") and not advice.contains("barricade"),
		"what answers the Zealot names only what stands on every night of his: the ford and the oil (%s)" % advice)
	var s := WarCaptains.choose(WarCommander.SIEGE, [], 250, 900)
	t.check(s.why == "siege" and s.at == "gate" and s.works == ["barricade", "stakes", "oil", "oil"], "a Siege-master: the gate, a barricade first")
	var h := WarCaptains.choose(WarCommander.HUNTER, ["tower"], 250, 900)
	t.check(h.why == "hunter" and h.at == "hill" and h.works[0] == "stakes" and h.banner.ends_with("STAKES FOR THE KNIGHTS"), "a Hunter: the hill, stakes first, for the knights when he brings no riders (%s)" % h.banner)
	t.check(WarCaptains.choose(WarCommander.HUNTER, ["riders"], 250, 900).banner.ends_with("STAKES FOR THE RIDERS"), "for the riders when he does")
	var r := WarCaptains.choose(WarCommander.MARSHAL, ["riders", "tower"], 250, 900)
	t.check(r.why == "riders" and r.at == "hill", "riders in the tools: the hill, before the engines")
	var e := WarCaptains.choose(WarCommander.MARSHAL, ["catapult"], 250, 900)
	t.check(e.why == "engines" and e.at == "gate" and e.banner.contains("BARRICADE"), "a catapult: the gate and a barricade")
	var e2 := WarCaptains.choose(WarCommander.MARSHAL, ["tower"], 8, 900)
	t.check(e2.why == "engines" and e2.works == ["barricade"], "a small host builds one work: the barricade")
	var p := WarCaptains.choose(WarCommander.MARSHAL, [], 250, 900)
	t.check(p.why == "plain" and p.at == "ford" and p.works == ["stakes", "oil", "oil", "barricade"] and p.banner.ends_with("STAKES FOR THE KNIGHTS"), "otherwise the ford")
	t.check(String(p.line) == "Your captains hold the ford against a great host of 900: stakes, two oil pots, a barricade.", "the line names the size and the works (%s)" % p.line)
	t.check(WarCaptains.choose(WarCommander.MARSHAL, [], 60, 300).line == "Your captains hold the ford against a host of 300: stakes, an oil pot.", "two works: stakes, one oil pot")
	t.check(WarCaptains.choose(WarCommander.MARSHAL, [], 60, 300).works == ["stakes", "oil"], "the order is the table's")
	var f := WarCaptains.choose_at(WarCommander.MARSHAL, [], 250, 900, "hill")
	t.check(f.at == "hill" and f.works[0] == "stakes", "a forced position takes the table's row for it")
	t.check(WarCaptains.choose_at(WarCommander.MARSHAL, [], 250, 900, "ford") == p, "a forced position that is the natural one changes nothing")


static func _everywhere(t) -> void:
	var bad := PackedStringArray()
	var most := {"stakes": 1, "oil": 2, "barricade": 1}
	var checked := 0
	for cmd: String in WarCommander.IDS:
		for lv in LEVELS:
			for town in ["aldermere", "capital"]:
				for h: int in HS:
					var c := 300 if town == "aldermere" else 1000
					var tools := Array(CrusadeBook.tools_for(lv))
					var a := WarCaptains.choose(cmd, tools, h, c)
					var b := WarCaptains.choose(cmd, tools, h, c)
					checked += 1
					var tag := "%s lv%d %s h%d" % [cmd, lv, town, h]
					if a != b:
						bad.append("%s: not twice equal" % tag)
					if not String(a.at) in WarDeploy.AT:
						bad.append("%s: at %s" % [tag, a.at])
					if (a.works as Array).size() != WarCaptains.works_count(h):
						bad.append("%s: %d works" % [tag, (a.works as Array).size()])
					var have := {}
					for w: String in a.works:
						have[w] = int(have.get(w, 0)) + 1
					for w: String in have:
						if not most.has(w) or int(have[w]) > int(most[w]):
							bad.append("%s: %s x%d" % [tag, w, have[w]])
					for text: String in [a.banner, a.line]:
						if text == "" or _names_power(text) != "":
							bad.append("%s: text '%s'" % [tag, text])
	t.check(bad.is_empty() and checked == WarCommander.IDS.size() * 70, "every commander x level x town x host: one valid, equal, lint-clean choice (%d, %s)" % [checked, bad.slice(0, 4)])
	t.check(WarCommander.IDS.size() == 4, "four commanders")


static func _names_power(text: String) -> String:
	var lint = load("res://tests/test_mission_info.gd")
	return lint._names_power(text)


static func _muster(commander: String, tools: Array) -> CrusadeMuster:
	var m := CrusadeMuster.make("aldermere", 230, 2)
	m.commander = commander
	m.tools = PackedStringArray(tools)
	return m


## The director stands our host where the captains chose before the clock, tells it at 0 s, and reports it.
static func _director(t) -> void:
	var cases := [[WarCommander.ZEALOT, [], "ford"], [WarCommander.SIEGE, [], "gate"], [WarCommander.HUNTER, [], "hill"], [WarCommander.MARSHAL, ["riders"], "hill"],
		[WarCommander.MARSHAL, ["tower"], "gate"], [WarCommander.MARSHAL, [], "ford"]]
	for c: Array in cases:
		var s := Dir._world(1, [], _muster(c[0], c[1]), Town.Look.NIGHT, "", true)
		var d: CrusadeDirector = s.d
		var want := WarCaptains.choose(c[0], c[1], d.muster.host, d.muster.crusade)
		t.check(d.elapsed == 0.0 and String(d._anchors.at) == c[2] and d.captains() == want, "%s %s: the host stands at the %s before the clock" % [c[0], c[1], c[2]])
		t.check((s.banners as Array).has(want.banner), "%s %s: the banner is told at 0 s" % [c[0], c[1]])
		var site: WarWorksSite = d.works_site()  # (D3: the works are marked out and the builders raise them in view from 0 s)
		t.check(d.works != null and site != null and site.count() == (want.works as Array).size() and site.progress(0) == 0.0 and not site.builders().is_empty(),
				"%s %s: the captains' works are marked out, %d to build, none built at 0 s" % [c[0], c[1], (want.works as Array).size()])
		t.check(d.report().crusade.captains == want, "%s %s: the report carries the choice" % [c[0], c[1]])
		d.force_captains_at("hill")
		t.check(String(d._anchors.at) == "hill" and d.captains().at == "hill", "%s %s: the dev override forces the position" % [c[0], c[1]])
		Dir._done(s)


static func _screens(t) -> void:
	var slot := GodSlot.make(1, "ruin", 7)
	slot.opened = PackedStringArray(["aldermere", "capital"])
	slot.believers = {"aldermere": 198, "capital": 385}
	slot.night = 6
	slot.crusade_at = {"aldermere": slot.night}
	slot.veterans = {"aldermere": 8}
	slot.crusades = {"aldermere": 2}
	var prep := PrepareScreen.new()
	prep.god = slot
	var def := GodNight.def_for(slot, CrusadeBook.ID, "aldermere", slot.tier)
	prep.setup(def, PackedStringArray())
	var want := WarCaptains.choose(def.muster.commander, Array(def.muster.tools), def.muster.host, def.muster.crusade)
	var row := prep.captains_caption()
	t.check(row == String(want.line) and row != "", "Prepare shows the captains' line before the battle (%s)" % row)
	var labels := PackedStringArray()
	for r: Array in prep.brief_rows():
		labels.append(String(r[0]))
	t.check(labels.has("HOSTS") and not labels.has("PLAN"), "the HOSTS row stays in the briefing")
	for look: int in [Town.Look.DAY, Town.Look.NIGHT]:
		prep.look = look
		var lay: Dictionary = prep.caption_layout()
		t.check(float(lay.left) >= prep.header_end() + 8.0, "%s: the captains' line starts at %s, clear of the header that ends at %s" % [look, lay.left, prep.header_end()])
		var shown := " ".join(PackedStringArray(lay.lines))
		t.check((lay.lines as PackedStringArray).size() <= 2 and shown == row, "%s: the whole line shows, on two lines at most (%s)" % [look, shown])
		for s: String in lay.lines:
			t.check(float(lay.left) + UiTheme.width_in(s, UiTheme.SIZE_SMALL, PrepareScreen.CAPTION_RIGHT - float(lay.left)) <= PrepareScreen.CAPTION_RIGHT, "%s: '%s' ends inside the header" % [look, s])
	prep.free()
	var out := PackedStringArray()
	ResultsScreen._works_line(out, {"captains": want})
	t.check(out == PackedStringArray([want.line]), "Results says the same line after the battle")
	out.clear()
	ResultsScreen._works_line(out, {"captains": {"line": ""}})
	ResultsScreen._works_line(out, {})
	t.check(out.is_empty(), "no line for an outcome from before the captains")
	var titles := PackedStringArray()
	for c: Dictionary in MissionInfo._with_crusade_cards(MissionInfo.entry(def.id, def.tier).cards, def):
		titles.append(String(c.title))
	t.check(titles.has("Your captains"), "the Mission Info Panel has the captains' card")

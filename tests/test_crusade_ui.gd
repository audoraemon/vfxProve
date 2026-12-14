extends RefCounted
## Crusade War Task 10 (spec 3.2, 4; CW3, CW4, CW33): what the player reads of a crusade -- the World Map's plate lines at 5, 2, 1 and 0 nights, the
## looping crossed-swords symbol (shown, animated, its phase, its rect clear of the ribbon, the plate and the buttons at four window sizes), a
## besieged town that pays no Faith, the one crusade card, the hub's line, Prepare's briefing, the results plate for a win and a loss, and the Mission
## Info Panel's entry with its live pictures.

const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1024, 768)]


static func run(t) -> void:
	# Every case sets the tree-fill switch for itself and puts it back, so a case that stops early cannot leave it on for the suites after.
	await _case(t, _plate_lines)
	await _case(t, _symbol)
	await _case(t, _pose)
	await _case(t, _symbol_rect)
	await _case(t, _window_sizes)
	await _case(t, _besieged_pays_no_faith)
	await _case(t, _card)
	await _case(t, _hub)
	await _case(t, _prepare)
	await _case(t, _results)
	await _case(t, _info)
	GodTree.dev_fill = false


static func _case(t, body: Callable) -> void:
	GodTree.dev_fill = true
	await body.call(t)
	GodTree.dev_fill = false


static func _slot(aldermere := 198, capital := 385) -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": aldermere, "capital": capital}
	s.night = 6
	return s


static func _map(god: GodSlot) -> WorldMap:
	var map := WorldMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.setup(god)
	map._page_sound = false
	return map


## A slot whose Aldermere crusade is `left` nights away.
static func _in(left: int, aldermere := 198) -> GodSlot:
	var s := _slot(aldermere)
	s.crusade_at = {"aldermere": s.night + left}
	return s


static func _plate_lines(t) -> void:
	var want := {5: "Held - the next crusade in 5 nights", 2: "Crusade marches on Aldermere in 2 nights", 1: "Crusade marches on Aldermere in 1 night",
		0: "Crusade at the gates of Aldermere"}
	for left: int in [5, 2, 1, 0]:
		var map := _map(_in(left))
		var lines := map.info_lines("aldermere")
		t.check(lines.size() == 4 and lines[3] == want[left], "%d nights: the plate says '%s' (%s)" % [left, want[left], lines])
		var rows := map.plate_rows("aldermere")
		var filled := true
		for row: Array in rows:
			filled = filled and String(row[0]) != ""
		t.check(rows.size() == 2 and filled, "%d nights: the plate keeps two lower rows, the crusade and the pay (%s)" % [left, rows])
		if left > 0:
			var pays := false
			for row: Array in rows:
				pays = pays or String(row[0]).contains("Faith")
			t.check(pays, "%d nights: the pay line is still there (%s)" % [left, rows])
		var red := String(rows[0][1]) == "red" if left <= 2 else String(rows[1][1]) == "soft"
		t.check(red, "%d nights: warned and besieged lines are red, a held one soft" % left)
		var room := map.descend_rect().position.x - (WorldMap.PLATE.position.x + 18.0) - 2.0
		var fit := true
		for row: Array in rows:
			fit = fit and UiTheme.width(String(row[0]), UiTheme.SIZE_SMALL) <= room
		t.check(fit, "%d nights: both plate rows fit beside the seal, nothing clipped (%s in %.0f u)" % [left, rows, room])
		map.free()
	var short := _map(_in(0))
	t.check(short.crusade_plate_line("aldermere") == "Crusade at the gates" and _map(_in(2)).crusade_plate_line("aldermere") == "Crusade in 2 nights"
		and _map(_in(5)).crusade_plate_line("aldermere") == "Next crusade in 5 nights", "the plate's short forms drop the town, its heading names it")
	short.free()
	var none := _map(_slot())
	t.check(none.info_lines("aldermere").size() == 3 and none.crusade_line("aldermere") == "", "no crusade planned: no crusade line")
	none.free()
	var shut := _map(_slot())
	var locked := GodSlot.make(1, "ruin", 7)
	locked.crusade_at = {"capital": 0}
	var lm := _map(locked)
	t.check(lm.crusade_line("capital") == "" and lm.crusade_state("capital") == "" and lm.crusade_line("vael") == "",
		"a locked town and a sealed spot carry no crusade line")
	lm.free()
	shut.free()


static func _symbol(t) -> void:
	var held := _map(_in(5))
	t.check(not held.battle_symbol("aldermere").shown, "held (5 nights): no symbol")
	held.free()
	var none := _map(_slot())
	t.check(not none.battle_symbol("aldermere").shown and not none.battle_symbol("capital").shown, "no crusade: no symbol")
	none.free()
	for left: int in [2, 1]:
		var warned := _map(_in(left))
		var s := warned.battle_symbol("aldermere")
		t.check(s.shown and not s.animated and is_zero_approx(float(s.phase)), "%d nights: the symbol is shown and still (%s)" % [left, s])
		warned._process(0.4)
		t.check(is_zero_approx(float(warned.battle_symbol("aldermere").phase)), "%d nights: it stays still as time passes" % left)
		warned.free()
	var gates := _map(_in(0))
	var g := gates.battle_symbol("aldermere")
	t.check(g.shown and g.animated, "at the gates: shown and animated (%s)" % g)
	var before: float = g.phase
	gates._process(0.3)
	var after: float = gates.battle_symbol("aldermere").phase
	t.check(after > before and is_equal_approx(after - before, 0.3 / WorldMap.SWORDS_LOOP), "the phase advances with the map's time (%f -> %f)" % [before, after])
	gates._process(WorldMap.SWORDS_LOOP * 0.9)
	var wrapped: float = gates.battle_symbol("aldermere").phase
	t.check(wrapped >= 0.0 and wrapped < 1.0 and wrapped < after, "and wraps at the loop length (%f)" % wrapped)
	t.check(not gates.battle_symbol("capital").shown, "the other town, with no crusade, shows none")
	for id in ["thornwick", "saltmere", "greyhollow", "vael"]:
		t.check(not gates.battle_symbol(id).shown, "%s (sealed) never shows it" % id)
	gates.free()
	# Two besieged towns each show one.
	var two := _slot()
	two.crusade_at = {"aldermere": two.night, "capital": two.night}
	var tm := _map(two)
	t.check(tm.battle_symbol("aldermere").animated and tm.battle_symbol("capital").animated, "two besieged towns each show the animated symbol")
	var a := WorldMap.symbol_rect("aldermere")
	var b := WorldMap.symbol_rect("capital")
	t.check(not a.intersects(b), "and the two symbols do not meet")
	tm.free()
	# A locked town is never shown, whatever its timer says.
	var closed := GodSlot.make(1, "ruin", 7)
	closed.crusade_at = {"capital": 0}
	var cm := _map(closed)
	t.check(not cm.battle_symbol("capital").shown, "a locked town never shows it")
	cm.free()


static func _pose(t) -> void:
	var apart: Dictionary = WorldMap.sword_pose(0.0)
	var blow: Dictionary = WorldMap.sword_pose(0.5)
	var settle: Dictionary = WorldMap.sword_pose(0.9)
	t.check(float(apart.angle) < 0.0 and float(apart.spark) == 0.0, "the loop starts with the swords apart and no spark (%s)" % apart)
	t.check(float(blow.angle) > 0.5 and float(blow.spark) > 0.9, "at the blow they cross and spark (%s)" % blow)
	t.check(float(settle.angle) < float(blow.angle) and float(settle.spark) == 0.0, "then settle back, the spark gone (%s)" % settle)
	var worst := 0.0
	for k in 120:
		var a := float(WorldMap.sword_pose(float(k) / 120.0).angle)
		var b := float(WorldMap.sword_pose(float(k + 1) / 120.0).angle)
		worst = maxf(worst, absf(b - a))
	t.check(worst < 0.15, "the swing never jumps between frames (worst step %.3f rad)" % worst)
	t.check(is_equal_approx(float(WorldMap.sword_pose(0.0).angle), float(WorldMap.sword_pose(1.0).angle)), "the loop closes on itself")


## The symbol's square keeps inside the vellum and clear of every name ribbon, the plate, the Back and Descend buttons and the other towns' spots.
static func _symbol_rect(t) -> void:
	var map := _map(_in(0))
	var plate := WorldMap.PLATE
	for id in ["aldermere", "capital"]:
		var r := WorldMap.symbol_rect(id)
		var rib := WorldMap.name_ribbon(id, WorldMap.bold_width(WorldLayout.name_of(id).to_upper(), WorldMap.NAME_SIZE))
		t.check(WorldLayout.LAND.encloses(r) and Rect2(0.0, 0.0, 640.0, 360.0).encloses(r), "%s: the symbol is on the vellum (%s)" % [id, r])
		t.check(not r.intersects(rib), "%s: it never covers its own name ribbon (%s vs %s)" % [id, r, rib])
		t.check(not r.intersects(plate) and not r.intersects(map.back_rect()) and not r.intersects(map.descend_rect()), "%s: nor the plate or the buttons" % id)
		for other in WorldLayout.ids():
			if other == id:
				continue
			var orib := WorldMap.name_ribbon(other, WorldMap.bold_width(WorldLayout.name_of(other).to_upper(), WorldMap.NAME_SIZE)) if WorldLayout.is_town(other) \
				else WorldLayout.ribbon(other)
			t.check(not r.intersects(orib), "%s: nor the ribbon of %s" % [id, other])
			t.check(not r.intersects(WorldLayout.spot_rect(other)), "%s: nor the spot of %s" % [id, other])
		t.check(not r.intersects(Rect2(WorldLayout.TITLE_AT - Vector2(120.0, 14.0), Vector2(240.0, 20.0))), "%s: nor the title" % id)
	map.free()


## Two real frames, so the nodes' own _draw runs (a draw call outside it is an error the suite counts).
static func _frames() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	await tree.process_frame


static func _window_sizes(t) -> void:
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var map := _map(_in(0))
		var back := UiScale.backdrop(map._ui)
		for id in ["aldermere", "capital"]:
			var r := WorldMap.symbol_rect(id)
			t.check(back.encloses(r), "%s: the symbol of %s is on the screen" % [area, id])
			# On screen it is at least 30 px square and inside the real screen rect at every window (the frame's own transform, not a scale guess).
			var on_screen: Rect2 = map._ui.get_global_transform() * r
			t.check(on_screen.size.x >= 30.0 and on_screen.size.y >= 30.0 and Rect2(Vector2.ZERO, Vector2(area)).grow(0.5).encloses(on_screen),
				"%s: the symbol of %s is %s on the real screen" % [area, id, on_screen])
		var rib := WorldMap.name_ribbon("aldermere", WorldMap.bold_width("ALDERMERE", WorldMap.NAME_SIZE))
		t.check(not WorldMap.symbol_rect("aldermere").intersects(rib) and not WorldMap.symbol_rect("aldermere").intersects(WorldMap.PLATE),
			"%s: off the ribbon and the plate" % area)
		map._process(0.3)
		await _frames()  # the layers really draw: the banner, the swords, their glow, at this window
		map.free()
		var prep := _crusade_prepare()
		(Engine.get_main_loop() as SceneTree).root.add_child(prep)
		await _frames()  # Prepare's briefing at this window: six rows that end above the hint line
		var hint_lines := UiTheme.wrap(prep.hint_text(), PrepareScreen.PANEL.size.x - 8.0, UiTheme.SIZE_SMALL).size()
		t.check(prep.brief_bottom() <= PrepareScreen.PANEL.end.y - 8.0 - UiTheme.LINE_SMALL * float(hint_lines),
			"%s: Prepare's crusade rows end at %s, above the hint (%d lines)" % [area, prep.brief_bottom(), hint_lines])
		prep.free()
		UiScale.clear_test_area()
	# The still symbol draws as well (warned).
	var warned := _map(_in(2))
	await _frames()
	warned.free()


static func _besieged_pays_no_faith(t) -> void:
	var s := _slot(220, 385)
	s.crusade_at = {"aldermere": s.night}
	var map := _map(s)
	t.check(Conquest.conquered(s, "aldermere") and map.spot_state("aldermere") == "besieged", "a 100%% besieged town is 'besieged', not 'conquered' (%s)" % map.spot_state("aldermere"))
	var lines := map.info_lines("aldermere")
	t.check(not lines.has("Conquered") and lines[3] == "Crusade at the gates of Aldermere", "its plate has no 'Conquered' (%s)" % [lines])
	var night := map.night_lines("aldermere")
	t.check(night.size() == 2 and night[0] == "The crusade: Aldermere" and night[1] == WorldMap.BESIEGED_LINE and WorldMap.BESIEGED_LINE == "Besieged: pays no Faith",
		"it says 'Besieged: pays no Faith' (%s)" % [night])
	var rows := map.plate_rows("aldermere")
	t.check(String(rows[1][0]) == "Besieged: pays no Faith", "and the plate draws it (%s)" % [rows])
	t.check(Conquest.bonus(s) == 0, "the besieged town adds nothing to the conquered Faith bonus (%d)" % Conquest.bonus(s))
	t.check(map.selectable("aldermere"), "a besieged town can be chosen")
	map.free()
	var held := _slot(220, 385)
	held.crusade_at = {"aldermere": held.night + 5}
	var hm := _map(held)
	t.check(hm.spot_state("aldermere") == "conquered" and hm.night_lines("aldermere")[1].begins_with("Conquered:") and Conquest.bonus(held) == Conquest.CONQUER_FAITH,
		"a held 100%% town is conquered and pays as before")
	hm.free()


static func _card(t) -> void:  # (draws a frame with the fan up)
	var s := _in(0)
	var map := _map(s)
	map.select("aldermere")
	map.press_descend()
	t.check(map.fan_open and map.cards.size() == 1 and map.cards[0].crusade and map.cards[0].id == CrusadeBook.ID,
		"Descend on a besieged town opens a fan of one crusade card (%d)" % map.cards.size())
	var tx := map.card_text(map.cards[0])
	t.check(tx.type == "Crusade" and String(tx.goal).contains("Aldermere") and String(tx.pay) == "Faith +%d · Divine Power +%d" % [CrusadeBook.CRUSADE_FAITH * s.tier, GodNight.MAIN_DP * s.tier],
		"the card is typed Crusade with its goal and pay line (%s)" % [tx])
	t.check((tx.lines as Array).size() == 2 and String(tx.lines[0]).begins_with("Your 39 v their 117") and String(tx.lines[1]).contains("falls to 50%"),
		"and says the two hosts and the stake (%s)" % [tx.lines])
	await _frames()
	map.pick_card(0)
	t.check(map.picked != null and map.picked.crusade, "picking it takes the crusade")
	map.free()
	# Another town, not besieged, draws as usual.
	var other := _in(0)
	var om := _map(other)
	om.select("capital")
	om.press_descend()
	t.check(om.cards.size() >= 1 and not om.cards[0].crusade, "the Capital, not besieged, deals its ordinary cards")
	om.free()


## The most pressing hub crusade line ("" when none): the first of crusade_lines().
static func _hub_line(st: HubStatus) -> String:
	var all := st.crusade_lines()
	return "" if all.is_empty() else all[0]


static func _hub(t) -> void:
	var s := _in(0)
	var st := HubStatus.new(s)
	var map := _map(s)
	t.check(_hub_line(st) == "Crusade at the gates of Aldermere" and _hub_line(st) == map.crusade_line("aldermere"),
		"the hub line matches the plate (%s)" % _hub_line(st))
	t.check(_hub_line(HubStatus.new(_in(2))) == "Crusade marches on Aldermere in 2 nights", "a warning: the marches line")
	t.check(_hub_line(HubStatus.new(_in(5))) == "" and _hub_line(HubStatus.new(_slot())) == "", "held, or none: no hub line")
	var both := _slot()
	both.crusade_at = {"aldermere": both.night + 1, "capital": both.night}
	var lines := HubStatus.new(both).crusade_lines()
	t.check(lines == PackedStringArray(["Crusade at the gates of The Capital".replace("The Capital", Conquest.town_name("capital")),
		"Crusade marches on Aldermere in 1 night"]), "two crusades: the besieged first (%s)" % [lines])
	map.free()
	# The hub draws up to three lines under its bar and keeps them clear of the Rite Door at every window.
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var god := _in(0)
		god.notice = 100
		god.sealed = "smite"
		god.seal_nights = 3
		var ch := GodChamber.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(ch)
		ch.setup(god, "", false, "")
		var door_top := 1000.0
		for m: float in [-1.0, 1.0]:
			door_top = minf(door_top, ChamberLayout.rect_of("awaken", Vector2(m, m)).position.y)
		t.check(ch.under_bar_baseline(2) + 4.0 < door_top, "%s: the Hunt, seal and crusade lines stay clear of the Rite Door (%s vs %s)" % [area, ch.under_bar_baseline(2), door_top])
		await _frames()
		ch.free()
		UiScale.clear_test_area()


static func _crusade_prepare() -> PrepareScreen:
	var s := _in(0)
	var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere", s.tier)
	var prep := PrepareScreen.new()
	prep.god = s
	prep.setup(def, PackedStringArray())
	return prep


static func _prepare(t) -> void:
	var prep := _crusade_prepare()
	t.check(prep.header_text() == PrepareScreen.CRUSADE_HEADER, "Prepare's header is the crusade's (%s)" % prep.header_text())
	var rows := prep.brief_rows()
	var labels := PackedStringArray()
	for r: Array in rows:
		labels.append(String(r[0]))
	t.check(labels == PackedStringArray(["BATTLE", "WIN", "LOSE", "HOSTS", "IF WON", "IF LOST"]), "the briefing is the battle's six rows (%s)" % [labels])
	t.check(String(rows[3][1]) == "39 yours, 0 veterans; 117 crusaders", "the hosts row names both (%s)" % rows[3][1])
	t.check(String(rows[5][1]).contains("falls to 50%") and String(rows[4][1]).contains("Faith +20"), "the stake and the pay are said before it is played")
	prep.free()


static func _results(t) -> void:
	# A win: the Champion fell. The result is the night's bank, shaped as Game hands it to the screen.
	var s := _in(0)
	s.last_town = "aldermere"
	s.in_night = CrusadeBook.ID
	var won := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": true, "survivors": 30, "reason": "cleared"}})
	var res := {"mission": "crusade", "won": true, "reason": "cleared", "time": 200.0, "goal": {"label": "The crusade is driven off", "done": true}, "god": won}
	var lines := ResultsScreen.god_lines(res)
	var text := "\n".join(lines)
	t.check(lines[0] == "Divine Power +%d" % (GodNight.MAIN_DP * s.tier), "won: the plate opens on Divine Power (%s)" % lines[0])
	t.check(text.contains("Aldermere is held: 90% believe") and text.contains("Veterans kept for Aldermere: 13") and text.contains("Faith +20, ")
		and text.contains("The next crusade: in 5 nights") and text.contains("Night %d" % s.night), "won: held percent, veterans, Faith, next crusade (%s)" % text)
	t.check(not text.contains("Lantern Notice") and not text.contains("Believers"), "a crusade has no Notice or believers line")
	t.check(ResultsScreen.title_for(true, "cleared", MissionBook.crusade()) == "THE FIELD IS CLEARED" and ResultsScreen.title_for(true, "broken", MissionBook.crusade()) == "THE CRUSADE IS BROKEN"
		and ResultsScreen.title_for(true, "broken", MissionBook.crusade()) == "THE CRUSADE IS BROKEN", "won: THE CRUSADE IS BROKEN")
	t.check(ResultsScreen.crusade_called(res) == "Halcyon's Crusade  -  Aldermere", "the mission line names the town (%s)" % ResultsScreen.crusade_called(res))
	t.check(ResultsScreen.descend_rows(res) == [["The crusade is driven off", "", "ok", ""]], "the goal row is ticked (%s)" % [ResultsScreen.descend_rows(res)])
	await _draw(t, res)
	# Each loss: the gate, the host, dawn.
	var l := _in(0)
	l.last_town = "aldermere"
	l.in_night = CrusadeBook.ID
	l.veterans["aldermere"] = 5
	var lost := GodNight.bank(l, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": false, "survivors": 0, "reason": "gate"}})
	var lres := {"mission": "crusade", "won": false, "reason": "gate", "time": 232.0, "goal": {"label": "The crusade is driven off", "done": false}, "god": lost}
	var llines := ResultsScreen.god_lines(lres)
	var ltext := "\n".join(llines)
	t.check(ltext.contains("ALDERMERE FALLS TO 50%  (from 90%)") and ltext.contains("veterans are lost")
		and ltext.contains("No crusade until Aldermere passes 90% again"), "lost: the fall in percent, veterans lost, no crusade (%s)" % ltext)
	t.check(not ltext.contains("Faith") and not ltext.contains("Divine Power") and ResultsScreen.crusade_lost(lres) and not ResultsScreen.crusade_lost(res),
		"lost: no Faith and no Divine Power line at all (%s)" % ltext)
	# A town already under the fall holds: the line says so and no percent falls.
	var under := {"mission": "crusade", "won": false, "reason": "gate", "goal": {"label": "x", "done": false},
		"god": {"divine_power": 0, "levels": PackedInt32Array(), "lost": 0, "capped": false, "night": 8, "faith": 0, "faith_total": 4,
			"crusade": {"town": "aldermere", "won": false, "faith": 0, "veterans": 0, "percent_before": 40, "percent": 40, "next_in": -1}}}
	var utext := "\n".join(ResultsScreen.god_lines(under))
	t.check(utext.contains("Aldermere holds at 40%") and not utext.contains("FALLS"), "a town under 50%% holds at its percent (%s)" % utext)
	# A seal that ran out and the Hunt that is due are said on a crusade night as on any other.
	var sealed: Dictionary = under.god.duplicate(true)
	sealed["unsealed"] = "tsunami"
	sealed["hunt_next"] = true
	var stext := "\n".join(ResultsScreen.god_lines({"god": sealed, "divine_power": 0, "mission": "crusade"}))
	t.check(stext.contains("is no longer sealed") and stext.contains("THE LANTERN HUNTS") and stext.rfind("Night 8") > stext.find("THE LANTERN HUNTS"),
		"a crusade night names a seal that ended and the Hunt due next (%s)" % stext)
	for k: Array in [["gate", "THE GATE IS BROKEN"], ["routed", "THE HOST BREAKS"], ["dawn", "THE CRUSADE HOLDS THE FIELD"]]:
		t.check(ResultsScreen.title_for(false, String(k[0]), MissionBook.crusade()) == k[1], "lost by %s reads %s" % [k[0], k[1]])
	t.check(ResultsScreen.descend_rows(lres) == [["The crusade is driven off", "", "x", ""]], "the lost goal row is crossed")
	t.check(ResultsScreen.god_line_color(String(llines[0])) == UiTheme.COL_BAD, "the fall is drawn red")
	await _draw(t, lres)
	# Every title fits the panel at its size.
	for title: String in ResultsScreen.CRUSADE_TITLES.values():
		t.check(UiTheme.width(title, UiTheme.TEXT_XL) <= ResultsScreen.PANEL.size.x - 20.0, "'%s' fits the title line" % title)
	# Plate lines all fit the panel.
	for line in lines + ResultsScreen.god_lines(lres):
		t.check(UiTheme.width(line, UiTheme.SIZE_BODY) <= ResultsScreen.PANEL.size.x - 20.0, "'%s' fits the plate" % line)


static func _draw(t, res: Dictionary) -> void:
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var scr := ResultsScreen.new().setup(res)
		(Engine.get_main_loop() as SceneTree).root.add_child(scr)
		await _frames()
		t.check(scr.endless and scr.descend, "%s: the crusade's results draw as a god night" % area)
		scr.free()
		UiScale.clear_test_area()


## A crusade world for the panel: the pocket field, the director and rules, as test_crusade_director builds one.
static func _world() -> Dictionary:
	City.use(&"crusade_field")
	var fc := City.current() as WarFieldCity
	fc.draw(1)
	fc.town_name = "Aldermere"
	var env := EnvironmentField.new()
	var world := Node2D.new()
	env.world_parent = world
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.NIGHT
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 1)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn(0, 0)
	var def := MissionBook.crusade()
	var rules := Rules.new().setup(def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	Person.frame_no = 0
	var d := def.make_director() as CrusadeDirector
	d.setup(rules, crowd, town, null)
	rules.director = d
	return {"env": env, "town": town, "world": world, "ground": ground, "field": field, "crowd": crowd, "rules": rules, "d": d}


static func _info(t) -> void:
	# The book's entry obeys the book's own limits and its verbs-only rule (test_mission_info sweeps every entry; this one is named here).
	var e := MissionInfo.entry(CrusadeBook.ID)
	t.check(not e.is_empty() and MissionInfo.ids().has(CrusadeBook.ID) and MissionInfo.IDS.has(CrusadeBook.ID), "the Info Panel has an entry for the crusade")
	var s := _world()
	var rules: Rules = s.rules
	var d: CrusadeDirector = s.d
	var panel := MissionInfo.panel_for(rules)
	t.check(not bool(panel.fallback) and (panel.cards as Array).size() == 6 and String(panel.name) == "The Crusade", "the panel is the book's, not the automatic one")
	var ip := InfoPanel.new().setup(panel, rules, false)
	var shown := 0
	var keys := PackedStringArray()
	for c: Dictionary in ip.cards():
		if bool(c.picture):
			shown += 1
		keys.append(String(c.title))
	var by := {}
	for c: Dictionary in ip.cards():
		by[String(c.title)] = c
	t.check(bool(by["The ram"].picture) and bool(by["The Champion"].picture) and bool(by["The war priests"].picture) and bool(by["The gate"].picture),
		"live pictures of the ram, a priest ring, the Champion and the gate (%d pictures of %s)" % [shown, keys])
	t.check(bool(by["The standard bearers"].picture) and not bool(by["The spirit bars"].picture), "the bearers have a picture, the bars do not")
	# Before wave 3 the Champion is not on the field (CW-P17): his card rings the place he comes from. Once he has arrived it rings him.
	var rear: Vector2 = by["The Champion"].ring_at
	t.check(d.champion == null and bool(by["The Champion"].ring) and rear.distance_to(d.field.champion_start()) < 0.01,
		"before wave 3 the Champion's picture rings his rear place (%s)" % rear)
	d._arrive_champion()
	var arrived := InfoPanel.new().setup(panel, rules, false)
	var by2 := {}
	for c: Dictionary in arrived.cards():
		by2[String(c.title)] = c
	var ring_at: Vector2 = by2["The Champion"].ring_at
	t.check(d.champion != null and bool(by2["The Champion"].ring) and ring_at.distance_to(d.champion.ground_pos) < 0.01, "once he is on the field the picture rings him (%s)" % ring_at)
	arrived.free()
	for c: Dictionary in (panel.cards as Array):
		var rows: int = UiTheme.wrap(String(c.text), InfoPanel.CARD_W, UiTheme.TEXT_S).size()
		t.check(rows <= InfoPanel.TEXT_LINES or String(c.spot) == "", "the card '%s' wraps to %d lines, within the card's %d" % [c.title, rows, InfoPanel.TEXT_LINES])
	t.check(String(e.cards[1].text).length() > 0 and "defects" in String(e.cards[2].text) and "cannot break before wave 3" in String(e.cards[5].text),
		"the cards carry the defection rule and the no-break-before-wave-3 rule")
	var priest: Dictionary = CrusadeInfo.spot(d, "priest")
	t.check(not priest.is_empty() and (priest.people as Array).size() == 1 and priest.people[0] == d.priests[0], "the priest spot is the first living priest")
	t.check(CrusadeInfo.spot(d, "nope").is_empty() and CrusadeInfo.spot(null, "ram").is_empty(), "an unknown key or no director answers nothing")
	t.check(d.info_spot("ram") == CrusadeInfo.spot(d, "ram") and d.info_spot("@10,20").at == Vector2(10.0, 20.0) and d.info_spot("nope").is_empty(),
		"the director answers its own spots and leaves the default's (the panel asks only the director)")
	ip.free()
	# The panel draws at the four windows, its header leaves the card row its room, and every card keeps its picture.
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var shown_ip := InfoPanel.new().setup(panel, rules, false)
		(Engine.get_main_loop() as SceneTree).root.add_child(shown_ip)
		await _frames()
		t.check(shown_ip.header_shrink() <= InfoPanel.PIC_H - InfoPanel.MIN_PIC_H and shown_ip.header_bottom() < InfoPanel.FOOT_Y,
			"%s: the Info Panel's header (%.0f) leaves the cards their room above the footer" % [area, shown_ip.header_bottom()])
		shown_ip.free()
		UiScale.clear_test_area()
	d.teardown()
	rules.teardown()
	rules.free()
	Person.frame_no = -1
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.town as Town).teardown()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()
	(s.ground as Node).free()
	City.use(&"aldermere")

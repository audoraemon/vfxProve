extends RefCounted
## World Map + Conquer Progress Task 5: the World Map page -- six spots (two towns, four sealed), the sealed and the locked refuse, the
## last town, Enter and Esc, the arrows, the blocked and dim lines, the conquered seal, and the page at four window shapes.


const Tarot := preload("res://tests/test_tarot_card.gd")


static func run(t) -> void:
	GodTree.dev_fill = true
	_six_spots(t)
	_sealed_refuse(t)
	_locked_refuse(t)
	_starts_on_last(t)
	_locked_last_town(t)
	_enter_descends(t)
	_cards_fan(t)
	_card_content(t)
	_tarot_layout(t)
	_flip_one_at_a_time(t)
	_space_flips_focus(t)
	_descend_from_either_side(t)
	_seal(t)
	_views_freed(t)
	_focus_reaches_views(t)
	_click_flips_one(t)
	_motion_timing(t)
	_enter_during_motion_emits_once(t)
	_short_skips_motion(t)
	_motion_state(t)
	_card_sounds(t)
	_lifted_card_hits(t)
	_hover_lettering_stays(t)
	_card_marks(t)
	_deal_clicks_and_enter(t)
	_esc_backs(t)
	_arrows(t)
	_blocked(t)
	_dim_town(t)
	_conquered_seal(t)
	_starts_on_aldermere_when_nothing_draws(t)
	_conquered_dim_and_line(t)
	_window_sizes(t)
	_painted_map(t)
	GodTree.dev_fill = false


static func _click(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	return e


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


static func _slot() -> GodSlot:
	return GodSlot.make(1, "ruin", 7)


## A god with both towns open (the Capital opened by Aldermere's 132).
static func _open_both() -> GodSlot:
	var god := _slot()
	god.believers["aldermere"] = 132
	god.opened.append("capital")
	return god


## A map on the tree, its actions collected: [map, got].
static func _make(god: GodSlot) -> Array:
	var map := WorldMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.setup(god)
	var got := []
	map.action.connect(func(what: String) -> void: got.append(what))
	return [map, got]


static func _six_spots(t) -> void:
	t.check(WorldLayout.ids().size() == 6, "the map has six spots (%s)" % [WorldLayout.ids()])
	var towns := 0
	var sealed := 0
	for id in WorldLayout.ids():
		if WorldLayout.is_town(id):
			towns += 1
		else:
			sealed += 1
	t.check(towns == 2 and sealed == 4, "two towns and four sealed spots (%d, %d)" % [towns, sealed])
	var ids := WorldLayout.ids()
	for i in ids.size():
		var r := WorldLayout.spot_rect(ids[i])
		t.check(WorldLayout.LAND.encloses(r) and r.position.y >= ChamberLayout.BAR_H, "%s sits inside the land and below the bar" % ids[i])
		t.check(WorldLayout.at(WorldLayout.spot(ids[i]).place) == ids[i], "at(place) finds %s" % ids[i])
		for j in range(i + 1, ids.size()):
			t.check(not r.intersects(WorldLayout.spot_rect(ids[j])), "%s and %s do not touch" % [ids[i], ids[j]])
	t.check(WorldLayout.at(Vector2(5.0, 5.0)) == "", "a point far from every spot finds none")
	t.check(WorldLayout.name_of("aldermere") == "Aldermere" and WorldLayout.name_of("vael") == "Vael Crossing", "names: towns from Conquest, sealed spots their own")


static func _sealed_refuse(t) -> void:
	var made := _make(_open_both())
	var map: WorldMap = made[0]
	var got: Array = made[1]
	var before := map.selected
	for id: String in ["thornwick", "saltmere", "greyhollow", "vael"]:
		map.click(WorldLayout.spot(id).place)
		t.check(map.selected == before and got.is_empty(), "a click on sealed %s selects nothing and emits nothing (%s, %s)" % [id, map.selected, got])
		t.check(map.info_lines(id)[1] == "Beyond your reach" and map.spot_state(id) == "sealed", "%s says it is beyond reach" % id)
	t.check(not map.select("thornwick"), "select(thornwick) is refused")
	map.free()


static func _locked_refuse(t) -> void:
	var made := _make(_slot())
	var map: WorldMap = made[0]
	var got: Array = made[1]
	t.check(map.spot_state("capital") == "locked", "a fresh god: the Capital is locked (%s)" % map.spot_state("capital"))
	map.click(WorldLayout.spot("capital").place)
	t.check(map.selected == "aldermere" and got.is_empty(), "a click on the locked Capital selects nothing (%s)" % map.selected)
	t.check(map.info_lines("capital")[1] == "Conquer 60% of Aldermere", "the lock line (%s)" % [map.info_lines("capital")])
	map.free()


static func _starts_on_last(t) -> void:
	var god := _open_both()
	god.last_town = "capital"
	var made := _make(god)
	t.check((made[0] as WorldMap).selected == "capital", "the map opens on the town last played (%s)" % (made[0] as WorldMap).selected)
	(made[0] as WorldMap).free()


static func _locked_last_town(t) -> void:
	var god := _slot()
	god.last_town = "capital"  # in memory only: never opened
	var made := _make(god)
	var map: WorldMap = made[0]
	var got: Array = made[1]
	t.check(map.selected == "aldermere", "a last town that is not open falls back to Aldermere (%s)" % map.selected)
	map._unhandled_input(_key(KEY_ENTER))
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got == ["descend"] and map.selected == "aldermere", "Enter, then Enter on the card, descends into Aldermere (%s)" % [got])
	map.free()


static func _enter_descends(t) -> void:
	var made := _make(_slot())
	var map: WorldMap = made[0]
	var got: Array = made[1]
	map._unhandled_input(_key(KEY_ENTER))
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got == ["descend"], "Enter opens the fan, Enter picks: descend once (%s)" % [got])
	got.clear()
	map._unhandled_input(_key(KEY_KP_ENTER))
	map._unhandled_input(_key(KEY_KP_ENTER))
	t.check(got == ["descend"], "KP Enter does the same (%s)" % [got])
	got.clear()
	map._on_gui_input(_click(WorldLayout.spot("aldermere").place))
	map._on_gui_input(_click(WorldMap.card_rect(0, 1).get_center()))
	t.check(got.is_empty() and map.flipped == 0, "a click on the selected spot opens the fan, a click on the card flips it (%s)" % [got])
	map._on_gui_input(_click(WorldMap.card_descend_rect(0, 1).get_center()))
	t.check(got == ["descend"], "a click on the back's DESCEND descends (%s)" % [got])
	got.clear()
	map._on_gui_input(_click(map.descend_rect().get_center()))
	t.check(map.fan_open and got.is_empty(), "the Descend button opens the fan (%s)" % [got])
	map._on_gui_input(_click(WorldMap.card_rect(0, 1).get_center()))
	map._on_gui_input(_click(WorldMap.card_descend_rect(0, 1).get_center()))
	t.check(got == ["descend"], "and the turned card picks (%s)" % [got])
	map.free()


## Mission Cards §3: Descend opens the fan and emits nothing; a pick emits once; Esc folds the fan; a tier-1 god has one card; a due Hunt
## has only the Hunt card, again after Esc; the plate says how many cards.
static func _cards_fan(t) -> void:
	var made := _make(_slot())
	var map: WorldMap = made[0]
	var got: Array = made[1]
	map._unhandled_input(_key(KEY_ENTER))
	t.check(map.fan_open and got.is_empty(), "_descend_opens_fan: Enter opens the fan, no descend yet (%s)" % [got])
	t.check(map.cards.size() == 1 and map.focus == 0, "_single_card_tier1: a tier-1 god's fan has one card (%d)" % map.cards.size())
	map._unhandled_input(_key(KEY_ESCAPE))
	t.check(not map.fan_open and got.is_empty(), "_esc_folds_fan: Esc folds the fan and does not go back (%s)" % [got])
	map._unhandled_input(_key(KEY_ENTER))
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got == ["descend"] and map.picked != null and map.picked.id == map.cards[0].id and not map.fan_open, "_single_card_tier1: Enter picks it (%s)" % [got])
	map.free()
	var god2 := _slot()
	god2.tier = 2
	var made2 := _make(god2)
	var m2: WorldMap = made2[0]
	var got2: Array = made2[1]
	t.check(m2.night_lines("aldermere")[0] == "Tonight: choose one of 2", "_night_lines_choose: a tier-2 god's card says so (%s)" % [m2.night_lines("aldermere")])
	m2.open_fan()
	t.check(m2.cards.size() == 2 and m2.focus == 1, "a tier-2 god's fan rests on the god-tier card (%d, %d)" % [m2.cards.size(), m2.focus])
	m2._unhandled_input(_key(KEY_LEFT))
	t.check(m2.focus == 0 and m2.selected == "aldermere", "arrows move the card focus, not the town (%d)" % m2.focus)
	m2._unhandled_input(_key(KEY_RIGHT))
	m2._unhandled_input(_key(KEY_RIGHT))
	t.check(m2.focus == 1, "the focus stops at the last card (%d)" % m2.focus)
	m2.pick_card(0)
	t.check(got2 == ["descend"] and m2.picked.id == m2.cards[0].id, "_pick_emits: pick_card(0) emits one descend for card 0 (%s)" % [got2])
	m2.free()
	var god5 := _slot()
	god5.tier = 5
	var m5: WorldMap = _make(god5)[0]
	m5.open_fan()
	var fits := true
	for i in m5.cards.size():
		fits = fits and Rect2(0.0, 0.0, 640.0, 360.0).encloses(WorldMap.card_rect(i, m5.cards.size()))
	t.check(m5.cards.size() == 5 and fits, "five cards fit the page (%d)" % m5.cards.size())
	m5.free()
	var hunted := _slot()
	hunted.notice = 100
	var mh: WorldMap = _make(hunted)[0]
	mh.press_descend()
	var hunt_id := mh.cards[0].id if not mh.cards.is_empty() else ""
	t.check(mh.cards.size() == 1 and mh.cards[0].hunt, "_hunt_card: a due Hunt is the one card")
	mh._unhandled_input(_key(KEY_ESCAPE))
	mh.press_descend()
	t.check(mh.fan_open and mh.cards.size() == 1 and mh.cards[0].hunt and mh.cards[0].id == hunt_id, "_hunt_card: Esc then Descend again is still exactly the Hunt card")
	mh.free()


## Mission Cards §3, §7: what a card says, its reserved band, and the placeholder art.
static func _card_content(t) -> void:
	var god := _slot()
	god.tier = 2
	var map: WorldMap = _make(god)[0]
	var raised := map.card_text(MissionCard.make("warning", 1, 2))
	t.check(raised.badge == "TIER II" and raised.raised == "▲ raised from I", "_card_text_raised: badge and tag (%s)" % [raised])
	var plain := map.card_text(MissionCard.make("warning", 1, 1))
	t.check(plain.badge == "TIER I" and plain.raised == "", "an unraised card has no tag (%s)" % [plain])
	t.check(plain.pay == "Believers ×1 · Divine Power ×1", "_card_text_pay: Tier 1 (%s)" % plain.pay)
	t.check((raised.pay as String).contains("×1.5") and raised.pay == "Believers ×1.5 · Divine Power ×2", "_card_text_pay: Tier 2 (%s)" % raised.pay)
	var every := true
	var seen := 0
	for k in [1, 2]:
		for id in TierBook.missions(k):
			var tx := map.card_text(MissionCard.make(id, k, k))
			seen += 1
			every = every and (tx.lines as Array).size() == 2 and tx.lines[0] != "" and tx.type == TierBook.type_of(id) and tx.name != "" and tx.goal != ""
	t.check(every and seen == 10, "_card_lines_two: two lines, a type, a name and a goal on every Tier 1-2 card (%d)" % seen)
	t.check(raised.traits.is_empty(), "_trait_band_empty: no traits on a Tier 2 card")
	# The back holds every card's text (the layout is Task 3's; the fan's back is BACK_SIZE on every fan).
	var back := Rect2(Vector2.ZERO, WorldMap.BACK_SIZE)
	var jobs := Tarot._all_card_jobs()
	var bad := []
	for j in jobs:
		if not TarotCard.back_text_fits(back, map.card_text(MissionCard.make(j[0], j[1], j[2]))):
			bad.append("%s@%d" % [j[0], j[2]])
	t.check(bad.is_empty() and not jobs.is_empty(), "_text_fits_back: %d cards, none cut (%s)" % [jobs.size(), bad])
	var bands := []
	for n in [1, 2, 5]:
		bands.append(TarotCard.back_layout(WorldMap.card_back_rect(0, n)).band.size)
	t.check(bands[0] == bands[1] and bands[1] == bands[2] and bands[0].y > 0.0, "_trait_band_empty: the back's band keeps its height on every fan (%s)" % [bands])
	t.check(WorldMap.card_rect(0, 1).size.y > WorldMap.card_rect(0, 5).size.y and WorldMap.card_back_rect(0, 1).size == WorldMap.card_back_rect(0, 5).size, "a front scales with the fan, a back does not")
	var hunt := map.card_text(MissionCard.make("warning", 2, 2, true))
	t.check(hunt.type == "Lantern Hunt", "a Hunt card names itself (%s)" % hunt.type)
	t.check(MissionCardArt.texture("warning") != null and MissionCardArt.texture("warning") == MissionCardArt.texture("warning"), "_art_fallback: a cached placeholder")
	t.check(MissionCardArt.texture("a_hunt_with_no_type") != null, "a mission of no type still has art")
	map.free()


static func _esc_backs(t) -> void:
	var made := _make(_slot())
	var map: WorldMap = made[0]
	var got: Array = made[1]
	map._unhandled_input(_key(KEY_ESCAPE))
	t.check(got == ["back"], "Esc backs out (%s)" % [got])
	got.clear()
	map._on_gui_input(_click(map.back_rect().get_center()))
	t.check(got == ["back"], "the Back button backs out (%s)" % [got])
	map.free()


static func _arrows(t) -> void:
	var made := _make(_open_both())
	var map: WorldMap = made[0]
	t.check(map.selected == "aldermere", "both open: the map starts on Aldermere")
	map._unhandled_input(_key(KEY_RIGHT))
	t.check(map.selected == "capital", "Right from Aldermere selects the Capital (%s)" % map.selected)
	map._unhandled_input(_key(KEY_LEFT))
	t.check(map.selected == "aldermere", "Left returns (%s)" % map.selected)
	map.free()
	# Arrows never select a sealed or locked spot, though one lies that way: with the Capital locked, no arrow leaves Aldermere; with
	# both open, every arrow from either town ends on a spot that can be selected.
	var dirs := {KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT}
	for god: GodSlot in [_slot(), _open_both()]:
		var m: WorldMap = _make(god)[0]
		for start in ["aldermere", "capital"]:
			if not m.select(start):
				continue
			for code: Key in dirs:
				var from: Vector2 = WorldLayout.spot(start).place
				var barred := false  # a spot that cannot be selected lies in this direction
				for id in WorldLayout.ids():
					if not m.selectable(id) and ((WorldLayout.spot(id).place as Vector2) - from).normalized().dot(dirs[code]) > 0.0:
						barred = true
				m.select(start)
				m._unhandled_input(_key(code))
				t.check(m.selectable(m.selected) and WorldLayout.is_town(m.selected),
					"%s, arrow %d from %s lands on a selectable town, not a barred spot (%s; barred spot that way: %s)" % [god.opened, code, start, m.selected, barred])
		m.free()
	var locked: WorldMap = _make(_slot())[0]
	var barred_any := false
	for id in WorldLayout.ids():
		barred_any = barred_any or not locked.selectable(id)
	t.check(barred_any and not locked.select("capital") and locked.selected == "aldermere", "a locked Capital cannot be selected, and a sealed spot exists to be refused")
	locked.free()


static func _blocked(t) -> void:
	GodTree.dev_fill = false
	GodTree.use_table(GodTree.blank())
	var made := _make(_slot())
	var map: WorldMap = made[0]
	var got: Array = made[1]
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got.is_empty() and map.line == HubStatus.BLOCKED, "nothing to draft: Enter emits nothing and says so (%s, %s)" % [got, map.line])
	map.free()
	GodTree.use_table({})
	GodTree.dev_fill = true


static func _dim_town(t) -> void:
	var made := _make(_open_both())
	var map: WorldMap = made[0]
	var got: Array = made[1]
	t.check(map.spot_state("capital") == "open", "the open Capital hosts a tier 1 night: open (%s)" % map.spot_state("capital"))
	map.select("capital")
	map._unhandled_input(_key(KEY_ENTER))
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got == ["descend"], "Enter, Enter on the open Capital emits descend (%s)" % [got])
	map.free()
	var god := _dim_god()
	t.check(GodNight.draw(god, "capital") == "" and GodNight.draw(god, "aldermere") != "", "setup: a Hunt is due; the Capital draws nothing, Aldermere still does (%s, %s)" % [GodNight.draw(god, "capital"), GodNight.draw(god, "aldermere")])
	var made2 := _make(god)
	var map2: WorldMap = made2[0]
	var got2: Array = made2[1]
	t.check(map2.spot_state("capital") == "dim", "a Hunt night is due and the Capital does not host it: dim (%s)" % map2.spot_state("capital"))
	map2.select("capital")
	map2._unhandled_input(_key(KEY_ENTER))
	t.check(got2.is_empty() and map2.line == WorldMap.NO_NIGHT, "Enter on a dim town emits nothing and says so (%s, %s)" % [got2, map2.line])
	map2.free()


## An open Capital where no night is drawn: Notice is full, so a Hunt night is due, and the Hunt is Aldermere-only.
static func _dim_god() -> GodSlot:
	var god := _open_both()
	god.notice = 100
	return god


## Final review 4: the last town is the Capital, but no night is drawn there (a Hunt is due, and the Hunt is not hosted in the Capital): the map opens on Aldermere.
static func _starts_on_aldermere_when_nothing_draws(t) -> void:
	var god := _dim_god()
	god.last_town = "capital"
	t.check(GodNight.draw(god, "capital") == "" and GodNight.draw(god, "aldermere") != "", "setup: a Hunt is due, nothing is drawn in the Capital")
	var made := _make(god)
	var map: WorldMap = made[0]
	t.check(map.selected == "aldermere", "the last town draws nothing: the map starts on Aldermere (%s)" % map.selected)
	map.free()


## Final review 5: a conquered town that draws nothing is dim (spec 4.6), still marked Conquered on its plate; and a refusal's line goes
## when the selection moves.
static func _conquered_dim_and_line(t) -> void:
	var god := _dim_god()
	god.believers["capital"] = Conquest.population("capital")
	var made := _make(god)
	var map: WorldMap = made[0]
	t.check(map.spot_state("capital") == "dim", "a conquered Capital where no night is drawn is dim (%s)" % map.spot_state("capital"))
	t.check(Array(map.info_lines("capital")).has("Conquered"), "its plate still says Conquered (%s)" % [map.info_lines("capital")])
	map.select("capital")
	t.check(map.selected == "capital", "a dim town is selectable")
	map.press_descend()
	t.check(map.line == WorldMap.NO_NIGHT, "a refusal says so (%s)" % map.line)
	map.select("aldermere")
	t.check(map.line == "", "moving the selection clears the line (%s)" % map.line)
	map.free()


static func _conquered_seal(t) -> void:
	var god := _slot()
	god.believers["aldermere"] = Conquest.population("aldermere")
	var made := _make(god)
	var map: WorldMap = made[0]
	t.check(map.spot_state("aldermere") == "conquered", "a full town is conquered (%s)" % map.spot_state("aldermere"))
	t.check(Array(map.info_lines("aldermere")).has("Conquered"), "its plate says Conquered (%s)" % [map.info_lines("aldermere")])
	map.free()


static func _window_sizes(t) -> void:
	for area: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1024, 768)]:
		UiScale.set_test_area(area)
		var made := _make(_open_both())
		var map: WorldMap = made[0]
		var back := UiScale.backdrop(map._ui)
		t.check(back.encloses(map.back_rect()) and back.encloses(map.descend_rect()), "%s: the Back and Descend buttons are on the screen" % area)
		t.check(map._ui.mouse_filter == Control.MOUSE_FILTER_IGNORE and (map._ui.get_parent() as Control).mouse_filter == Control.MOUSE_FILTER_STOP,
			"%s: the blocker takes the mouse, the 640x360 child ignores it" % area)
		for id in WorldLayout.ids():
			var r := WorldLayout.spot_rect(id)
			t.check(not r.intersects(map.back_rect()) and not r.intersects(map.descend_rect()), "%s: the buttons stay off %s" % [area, id])
		# the real path: the blocker's units (frame units scaled and offset), through its gui_input signal
		var blocker := map._ui.get_parent() as Control
		var f: float = map._ui.scale.x
		blocker.gui_input.emit(_click(map._ui.position + WorldLayout.spot("capital").place * f))
		t.check(map.selected == "capital", "%s: a click on the Capital through the blocker selects it (%s)" % [area, map.selected])
		blocker.gui_input.emit(_click(map._ui.position + map.back_rect().get_center() * f))
		t.check((made[1] as Array) == ["back"], "%s: a click on Back through the blocker emits back (%s)" % [area, made[1]])
		map._on_gui_input(_click(WorldLayout.spot("capital").place))
		map.close_fan()  # a click on the chosen town opened the fan
		map._on_gui_input(_click(WorldLayout.spot("aldermere").place))
		t.check(map.selected == "aldermere", "%s: a click on Aldermere selects it (%s)" % [area, map.selected])
		map.free()
		UiScale.clear_test_area()


## The painted map: every spot has its ribbon and picture on the vellum, the card and the tab keep clear of them, names fit their ribbons,
## the fog lies on what the god cannot reach, and the god's colour is the type's.
static func _painted_map(t) -> void:
	t.check(ResourceLoader.exists("res://assets/chamber/map.png"), "the painted map is in the project")
	var page := Rect2(0.0, 0.0, 640.0, 360.0)
	t.check(page.encloses(WorldMap.PLATE) and WorldLayout.LAND.encloses(WorldMap.PLATE), "the info card lies on the vellum")
	t.check(page.encloses(WorldMap.BACK), "the Back tab is on the page")
	for id in WorldLayout.ids():
		var rib := WorldLayout.ribbon(id)
		var span := WorldLayout.span(id)
		var p: Vector2 = WorldLayout.spot(id).place
		t.check(rib.size.x > 40.0 and WorldLayout.LAND.encloses(rib), "%s has a ribbon on the vellum (%s)" % [id, rib])
		t.check(rib.end.y < p.y and absf(rib.get_center().x - p.x) < span.x, "%s's ribbon is above its picture" % id)
		t.check(not rib.intersects(WorldMap.PLATE) and not Rect2(p - span, span * 2.0).intersects(WorldMap.PLATE), "%s keeps clear of the info card" % id)
		if WorldLayout.is_town(id):  # a sealed spot keeps its painted ribbon, blank
			var words := WorldLayout.name_of(id).to_upper()
			var w := WorldMap.bold_width(words, WorldMap.NAME_SIZE)
			var drawn := WorldMap.name_ribbon(id, w)
			t.check(drawn.size.x - WorldMap.RIBBON_END * 2.0 >= w + 8.0 and drawn.encloses(rib.grow_individual(0.0, -3.0, 0.0, -3.0)) and WorldLayout.LAND.encloses(drawn),
				"%s's name ribbon holds its name at the UI's size and covers the painted one (%s over %s)" % [id, drawn, rib])
			t.check(not drawn.intersects(WorldMap.PLATE), "%s's name ribbon keeps clear of the card" % id)
	for r: Dictionary in WorldLayout.ROUTES:
		t.check(WorldLayout.is_town(r.from) and not WorldLayout.is_town(r.to) and WorldLayout.LAND.has_point(r.via), "a way runs from a town to a sealed spot (%s to %s)" % [r.from, r.to])
	var fresh: WorldMap = _make(_slot())[0]
	t.check(fresh.fog_of("aldermere") == 0.0 and fresh.fog_of("capital") > 0.5 and fresh.fog_of("capital") < 1.0 and fresh.fog_of("vael") == 1.0,
		"fog: none on an open town, some on a locked one, all on a sealed one (%s %s %s)" % [fresh.fog_of("aldermere"), fresh.fog_of("capital"), fresh.fog_of("vael")])
	t.check(fresh.god_color() == WorldMap.GOD_COL["ruin"], "the faith on the map is the god's colour")
	t.check(not WorldMap.moving and fresh._reveal.is_empty(), "a headless map is at rest: nothing drifts, nothing is revealed")
	fresh.free()
	var both: WorldMap = _make(_open_both())[0]
	t.check(both.fog_of("capital") == 0.0, "an opened Capital has no fog")
	both.free()
	t.check(WorldMap.GOD_COL == GodSelectScreen.GOD_COL, "the map's god colours are the God's Paths screen's")
	# The second round: painted pieces, the land-shaped faith, the coded road, the cloud banks.
	for name: String in ["land", "note", "seal", "seal_off", "tag", "pointer", "ship_0", "ship_1", "cloud_0", "cloud_5"]:
		t.check(ResourceLoader.exists("res://assets/chamber/map/%s.png" % name), "the map's %s is in the project" % name)
	t.check(ResourceLoader.exists("res://src/game/ui/world_faith.gdshader"), "the faith shader is in the project")
	t.check(WorldMap.faith_reach(0.0) == 0.0 and WorldMap.faith_reach(0.1) > 30.0 and WorldMap.faith_reach(1.0) > WorldMap.faith_reach(0.5),
		"faith reaches nowhere at 0, some way at once, further as the people turn")
	var page2 := Rect2(0.0, 0.0, 640.0, 360.0)
	for id in WorldLayout.ids():
		var full := WorldMap.cloud_bank(id)
		var thin := WorldMap.cloud_bank(id, true)
		t.check(full.size() >= 4 and thin.size() < full.size(), "%s: a sealed bank covers, a locked one is a ring (%d, %d)" % [id, full.size(), thin.size()])
		var rib2 := WorldLayout.ribbon(id)
		var clear := true
		for c: Array in full:
			var w: float = c[2]
			clear = clear and not Rect2((c[1] as Vector2) - Vector2(w, w * 0.4) * 0.5, Vector2(w, w * 0.4)).grow(-6.0).intersects(rib2)
		t.check(clear, "%s's clouds leave its ribbon to be read" % id)
	for id: String in WorldLayout.ROAD_PATHS:
		var path: Array = WorldLayout.ROAD_PATHS[id]
		var on_page := true
		for q: Vector2 in path:
			on_page = on_page and WorldLayout.LAND.has_point(q)
		t.check(WorldLayout.is_town(id) and path.size() >= 3 and on_page, "the road to %s runs over the vellum" % id)
	for q: Vector2 in WorldLayout.SHIPS:
		t.check(page2.has_point(q) and not WorldMap.PLATE.has_point(q), "a ship rides off the card (%s)" % q)
	var m1: WorldMap = _make(_slot())[0]
	t.check(m1.road_part("capital") < 1.0 and m1.road_part("capital") > 0.0, "the road to a locked Capital is inked part of the way")
	t.check((m1.faith_colors()[0] as Color) != WorldMap.GOD_COL["ruin"], "Ruin's hold is an ember, not the vellum's own orange")
	m1.free()
	var m2: WorldMap = _make(_open_both())[0]
	t.check(m2.road_part("capital") == 1.0, "the road to an open Capital is whole")
	t.check(page2.encloses(m2.descend_rect()) and WorldMap.PLATE.encloses(m2.descend_rect()), "the Descend seal is on the card")
	# The third round: what waits in a town, the mouse, the opening scene.
	var night := m2.night_lines("aldermere")
	t.check(night.size() == 2 and night[0] == "Tonight: choose one of 1" and night[1] == "When conquered: +%d Faith" % Conquest.CONQUER_FAITH,
		"the card says the night drawn in Aldermere and what the town is worth (%s)" % [night])
	t.check(m2.night_lines("vael").is_empty() and not m2.hunt_due("aldermere"), "a sealed spot has no night; no Hunt is due for a fresh god")
	m2.hover(WorldLayout.spot("thornwick").place)
	t.check(m2.hovered == "thornwick" and m2.selected != "thornwick", "the mouse over a sealed spot hovers it without choosing it")
	m2.hover(WorldLayout.ribbon("capital").get_center())
	t.check(m2.hovered == "capital", "a ribbon is its town to the mouse")
	m2.hover(m2.descend_rect().get_center())
	t.check(m2.hovered_button == "descend" and m2.hovered == "", "the seal knows the mouse is on it")
	m2.hover(m2.back_rect().get_center())
	t.check(m2.hovered_button == "back", "so does the Back plate")
	m2.click(WorldLayout.ribbon("capital").get_center())
	t.check(m2.selected == "capital", "a click on a ribbon chooses its town")
	t.check(not m2.busy(), "a map at rest takes input")
	m2._scene = 1.0
	var was := m2.selected
	m2.click(WorldLayout.spot("aldermere").place)
	m2._unhandled_input(_key(KEY_ESCAPE))
	t.check(m2.selected == was, "while a town's opening plays, clicks and keys wait")
	m2._scene = 0.0
	var hunted := _open_both()
	hunted.notice = 100
	var m3: WorldMap = _make(hunted)[0]
	t.check(m3.hunt_due("aldermere") and m3.night_lines("aldermere")[0].begins_with(WorldMap.HUNT_LINE.left(-2)), "a due Hunt is named on the card (%s)" % [m3.night_lines("aldermere")])
	for id in HuntBook.ids():
		var line: String = WorldMap.HUNT_LINE % String(HuntBook.row(id).title)
		for k in 2:
			var row_room: float = m3.plate_row_at("aldermere", k).room
			t.check(WorldMap._clip(line, row_room) == line, "row %d of the plate shows the whole of '%s' (%.0f of %.0f u)" % [k, line, UiTheme.width(line, UiTheme.SIZE_SMALL), row_room])
	t.check(m3.night_lines("capital")[0] == "The Hunt is abroad", "and the Capital says why no night waits there")
	m3.free()
	var held: WorldMap = _make(_open_both())[0]
	t.check(ResourceLoader.exists("res://assets/chamber/map/plate.png"), "the Back plate is in the project")
	# The match cut with the World Table: at rest the generic fade is used; moving, the page rises from the table's map and sinks back.
	var frame := GodChamber.end_frame("descend")
	t.check(not held.chamber_arrival(frame) and not held.chamber_departure(frame, func() -> void: pass), "a map at rest leaves the fade to the Chamber")
	t.check(held.TABLE_MAP == ChamberLife.FILES["map_lit"].rect, "the table's map is where the room's life has it")
	var cut: WorldMap = _make(_open_both())[0]
	WorldMap.moving = true  # after setup: a headless setup puts the map at rest
	t.check(cut.chamber_arrival(frame) and cut.busy(), "moving: the map takes its own way in, and waits while it rises")
	var from := cut.table_rect()
	t.check(Rect2(0.0, 0.0, 640.0, 360.0).encloses(from) and from.size.x > 300.0 and from.size.y < 100.0, "it starts lying in the table's map (%s)" % from)
	t.check(cut._ui.scale.y < cut._ui.scale.x * 0.5 and cut._over.color.a == 1.0 and cut._over.color.r == (frame.color as Color).r,
		"its first frame is the table's colour, the page a strip")
	for i in 60:
		cut._process(0.02)
	t.check(not cut.busy() and is_equal_approx(cut._ui.scale.x, cut._ui.scale.y) and cut._ui.position.is_equal_approx(UiScale.design_offset()) and not cut._over.visible,
		"then it fills the frame, square, and the sheets are gone (%s %s)" % [cut._ui.scale, cut._ui.position])
	var calls := [0]
	t.check(cut.chamber_departure(frame, func() -> void: calls[0] += 1) and cut.busy(), "Back: the map takes its own way out")
	t.check(cut.chamber_departure(frame, func() -> void: calls[0] += 100), "a second Back is taken, and dropped")
	for i in 60:
		cut._process(0.02)
	t.check(calls[0] == 1 and cut._ui.scale.y < cut._ui.scale.x * 0.5, "it sinks into the table's map and calls on once (%d)" % calls[0])
	cut.free()
	WorldMap.moving = false

	held.free()

	m2.free()



## A map of a god of `n` cards (tier n, up to 2 here; 5 cards at tier 5) with the fan open: [map, got] when `got` is a given array, else the map.
## `motion` turns the map's motion on after setup (R3); tests restore WorldMap.moving = false.
static func _fan(n: int, got := [], short := false, motion := false) -> WorldMap:
	var god := _slot()
	god.tier = n
	var map := WorldMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.setup(god, false, short)
	map.action.connect(func(what: String) -> void: got.append(what))
	WorldMap.moving = motion
	map.open_fan()
	return map


static func _tarot_layout(t) -> void:
	for n in range(1, 6):
		for i in n:
			var r := WorldMap.card_rect(i, n)
			t.check(Rect2(0, 0, 640, 360).encloses(r) and is_equal_approx(r.size.y, roundf(r.size.x * TarotCard.TAROT)), "%d/%d: a tarot front on the page (%s)" % [i, n, r])
			t.check(Rect2(0, 0, 640, 360).encloses(WorldMap.card_back_rect(i, n)) and WorldMap.card_back_rect(i, n).size == WorldMap.BACK_SIZE, "%d/%d: the back on the page" % [i, n])
	t.check(WorldMap.card_rect(0, 1).size.x == WorldMap.FRONT_MAX_W and WorldMap.card_rect(0, 5).size.x < WorldMap.FRONT_MAX_W, "fewer cards are larger")


static func _flip_one_at_a_time(t) -> void:
	var map := _fan(2)
	map.flip(0)
	t.check(map.flipped == 0 and map.views[0].flip_to == 1.0 and map.views[0].showing_back(), "flip(0) turns card 0 over (instant headless)")
	map.flip(1)
	t.check(map.flipped == 1 and map.views[0].flip_to == 0.0 and map.views[1].flip_to == 1.0, "flipping card 1 turns card 0 back")
	map.flip(1)
	t.check(map.flipped == -1 and map.views[1].flip_to == 0.0, "flipping the flipped card turns it back")
	map.free()


static func _space_flips_focus(t) -> void:
	var map := _fan(2)
	map.hover(WorldMap.card_rect(0, 2).get_center())
	map._unhandled_input(_key(KEY_RIGHT))
	t.check(map.focus == 1, "arrows move the focus off the hovered card")
	map._unhandled_input(_key(KEY_SPACE))
	t.check(map.flipped == 1, "Space flips the focused card, not the hovered one")
	map._unhandled_input(_key(KEY_LEFT))
	t.check(map.flipped == -1 and map.focus == 0 and not map.views[1].showing_back(), "an arrow turns the flipped card back and moves on")
	map._unhandled_input(_key(KEY_SPACE))
	map._unhandled_input(_key(KEY_ENTER))
	t.check(map.picked != null and map.picked.id == map.cards[0].id, "Enter descends from the back too")
	map.free()


static func _descend_from_either_side(t) -> void:
	var got := []
	var map := _fan(2, got)
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got == ["descend"] and map.picked.id == map.cards[1].id, "Enter descends from the front")
	var got2 := []
	var m2 := _fan(2, got2)
	m2._on_gui_input(_click(WorldMap.card_rect(0, 2).get_center()))
	t.check(got2.is_empty() and m2.flipped == 0, "a click on a card flips it, no descend")
	m2._on_gui_input(_click(WorldMap.card_descend_rect(0, 2).get_center()))
	t.check(got2 == ["descend"] and m2.picked.id == m2.cards[0].id, "the back's DESCEND descends")
	var m3 := _fan(2)
	m3.flip(0)
	m3._on_gui_input(_click(WorldMap.card_back_rect(0, 2).position + Vector2(20.0, 30.0)))
	t.check(m3.flipped == -1 and m3.fan_open, "a click on another part of the back turns it back")
	m3._on_gui_input(_click(Vector2(2.0, 2.0)))
	t.check(not m3.fan_open, "a click outside every card folds the fan")
	map.free()
	m2.free()
	m3.free()


static func _seal(t) -> void:
	WorldMap._cracked.clear()
	var map := _fan(2)
	t.check(map.seal_state(0) == 1, "a never-played mission wears an intact seal")
	map.flip(0)
	t.check(map.seal_state(0) == 2, "flipping cracks it")
	map._slot.bests[map.cards[1].id] = {"cleared": false, "fastest": 0.0, "most_wishes": 0}
	t.check(map.seal_state(1) == 0, "a played mission (lost counts) has no seal")
	map.free()
	WorldMap._cracked.clear()


static func _views_freed(t) -> void:
	var map := _fan(2)
	var v: TarotCardView = map.views[0]
	t.check(map.views.size() == 2 and v.get_parent() == map._ui and v.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the fan has a view per card, off the mouse")
	map.close_fan()
	t.check(map.views.is_empty() and map.flipped == -1, "folding the fan frees the views")
	map.open_fan()
	map.free()
	t.check(true, "freeing the map with the fan open is clean")
	WorldMap.moving = false


## Not moving (no _process): focus, lit and the pointer's shine still reach the views.
static func _focus_reaches_views(t) -> void:
	var map := _fan(2)
	t.check(not WorldMap.moving and map.views[1].lit == 1.0 and map.views[0].lit == 0.0, "open: the focused card (the last) is the lit one")
	map.hover(WorldMap.card_rect(0, 2).get_center())
	t.check(map.focus == 0 and map.views[0].lit == 1.0 and map.views[1].lit == 0.0 and map.views[0].pointer_x >= 0.0, "hover lights the card under the pointer")
	map._unhandled_input(_key(KEY_RIGHT))
	t.check(map.views[1].lit == 1.0 and map.views[0].lit == 0.0, "KEY_RIGHT lights card 1 only")
	t.check(map.views[0].pointer_x == -1.0 and map.views[1].pointer_x == -1.0, "keyboard focus clears the pointer's shine")
	map.free()


## Click A, B, B through the input path: one card turned at a time, ending turned back.
static func _click_flips_one(t) -> void:
	var map := _fan(2)
	map._on_gui_input(_click(WorldMap.card_rect(0, 2).get_center()))
	t.check(map.flipped == 0, "click A: A is turned")
	map._on_gui_input(_click(WorldMap.card_rect(1, 2).get_center()))
	t.check(map.flipped == 1 and not map.views[0].showing_back() and map.views[1].showing_back(), "click B: B turned, A back")
	map._on_gui_input(_click(WorldMap.card_rect(1, 2).get_center()))
	t.check(map.flipped == -1 and not map.views[0].showing_back() and not map.views[1].showing_back(), "click B again: none turned")
	map.free()


static func _motion_timing(t) -> void:
	t.check(WorldMap.deal_seconds(5) <= 1.2 and WorldMap.deal_seconds(1) == WorldMap.DEAL_FLY + WorldMap.DEAL_TURN, "the deal ends by 1.2 s with five cards (%.2f)" % WorldMap.deal_seconds(5))
	t.check(WorldMap.deal_state(0.0, 0) == Vector2.ZERO and WorldMap.deal_state(WorldMap.deal_seconds(5), 4) == Vector2.ONE, "the deal starts down and ends up")
	t.check(WorldMap.deal_state(0.1, 1).x == 0.0, "card 1 waits its stagger")
	t.check(WorldMap.curl_at(0.0) == 0.0 and WorldMap.curl_at(0.15 + WorldMap.CURL_SECONDS * 0.5) > 0.5 and WorldMap.curl_at(0.15 + WorldMap.CURL_EVERY + WorldMap.CURL_SECONDS * 0.5) > 0.5, "the corner curl comes and repeats")
	t.check(WorldMap.glint_at(1.5) == -1.0, "no glint between sweeps")
	t.check(WorldMap.glint_at(0.15 + WorldMap.GLINT_SECONDS * 0.5) > 0.4 and WorldMap.glint_at(0.15 + WorldMap.GLINT_SECONDS * 0.5) < 0.6, "the glint sweeps in step with the curl")


static func _enter_during_motion_emits_once(t) -> void:  # Review Focus 2
	WorldMap.moving = true
	var got := []
	var map := _fan(2, got, false, true)  # moving: the deal runs
	t.check(map._deal_t >= 0.0 and map.views[0].deal_fly < 1.0, "moving: the deal runs (cards below the page, face down)")
	map._unhandled_input(_key(KEY_ENTER))  # during the deal
	t.check(map.choosing and got.is_empty() and map._deal_t < 0.0, "Enter during the deal picks at once and the rise begins")
	map._unhandled_input(_key(KEY_ENTER))  # during the rise: skips it
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got == ["descend"], "one descend, however many Enters (%s)" % [got])
	map.free()
	WorldMap.moving = false


static func _short_skips_motion(t) -> void:
	WorldMap.moving = true
	var got := []
	var map := _fan(2, got, true, true)  # short transitions
	t.check(map.views[0].deal_fly == 1.0 and map.views[0].flip_k == 0.0, "short: cards appear face up, no deal")
	map.pick_card(0)
	t.check(got == ["descend"] and not map.choosing, "short: the pick descends at once")
	map.free()
	WorldMap.moving = false


static func _motion_state(t) -> void:
	var got := []
	var map := _fan(3, got, false, true)
	map._advance_views(0.5)
	t.check(map.views[2].deal_fly == 0.0 or map.views[2].deal_fly < 1.0, "mid-deal: the last card still flies")
	map._advance_views(2.0)
	t.check(map._deal_t < 0.0 and map.views[0].deal_turn == 1.0 and map.views[0].flip_k == 0.0, "the deal ends: face up")
	map._advance_views(0.5)
	t.check(map.views[2].lit == 1.0 and map.views[0].lit == 0.0, "the focused card is lit after HOVER_IN")
	var rest := map.views[2].drawn_rect()
	t.check(rest.position.y < WorldMap.card_rect(2, 3).position.y and rest.size.x > WorldMap.card_rect(2, 3).size.x, "the lit card lifts and grows")
	map.pick_card(2)
	map._advance_views(0.25)
	t.check(map.choosing and map.views[0].leaving and map.views[2].choose_k > 0.4 and got.is_empty(), "choosing: the others fall away, no descend yet")
	map._advance_views(0.5)
	t.check(got == ["descend"], "the rise ends with one descend (%s)" % [got])
	map.free()
	WorldMap.moving = false


static func _card_sounds(t) -> void:  # Tarot cards Task 6: deal / flip / choose
	WorldMap.moving = true
	var map := _fan(3, [], false, true)
	UiSound.asked.clear()
	map._advance_views(0.2)
	t.check(UiSound.asked.count(&"card_deal") == 0, "no card has landed 0.2 s in: no deal swish")
	map._advance_views(0.15)
	t.check(UiSound.asked.count(&"card_deal") == 1, "the first card lands at 0.3 s: one swish")
	map._advance_views(2.0)
	t.check(UiSound.asked.count(&"card_deal") == 3, "one swish per card, once each (%d)" % UiSound.asked.count(&"card_deal"))
	UiSound.asked.clear()
	map.flip(1)
	t.check(UiSound.asked == [&"card_flip"], "a flip plays card_flip (%s)" % [UiSound.asked])
	UiSound.asked.clear()
	map.pick_card(1)
	t.check(UiSound.asked.has(&"card_choose") and not UiSound.asked.has(&"ui_click"), "the pick plays card_choose")
	map.free()
	WorldMap.moving = false


## Final review I2: the focused card is drawn lifted and grown while the map moves; the hit test and the tutorial's rects follow the drawing.
static func _lifted_card_hits(t) -> void:
	WorldMap.moving = true
	var map := _fan(2, [], false, true)
	t.check(map.tips_blocked(), "the deal runs: the tutorial's tips wait")
	map._advance_views(3.0)
	map._advance_views(0.5)
	t.check(not map.tips_blocked() and map.focus == 1 and map.views[1].lit == 1.0, "the deal over: tips may show, the last card is lit")
	var drawn := map.views[1].drawn_rect()
	var rest := WorldMap.card_rect(1, 2)
	t.check(drawn.position.y < rest.position.y, "the lit card is drawn above its resting top")
	var top := Vector2(drawn.get_center().x, drawn.position.y + 1.0)  # the lifted medallion's top: outside the resting rect
	t.check(not rest.has_point(top) and map.card_at(top) == 1, "a point on the lifted top belongs to the focused card (%s)" % [map.card_at(top)])
	map._on_gui_input(_click(top))
	t.check(map.fan_open and map.flipped == 1, "a click on the lifted top turns the card, it does not fold the fan")
	map.free()
	var one := _fan(1, [], false, true)
	one._advance_views(3.0)
	one._advance_views(0.5)
	t.check(one.tip_rect(&"first_card") == one.views[0].drawn_rect(), "the first-card spotlight follows the drawn card")
	one.free()
	WorldMap.moving = false


## The pointer at a lit card's edge: the painting is not narrowed under the lettering (it once tilted, and the text slid off the plate),
## and the face carries the fan's resting width for the lettering's wrap.
static func _hover_lettering_stays(t) -> void:
	WorldMap.moving = true
	var map := _fan(2, [], false, true)
	map._advance_views(3.0)
	var rest := WorldMap.card_rect(0, 2)
	map.hover(rest.position + Vector2(1.0, rest.size.y * 0.5))
	map._advance_views(0.5)
	var v: TarotCardView = map.views[0]
	t.check(map.focus == 0 and v.lit == 1.0 and v.pointer_x >= 0.0 and v.pointer_x < 0.05, "the pointer sits at card 0's left edge (%.2f)" % v.pointer_x)
	t.check(v._art.scale.x == 1.0 and v._art.size.is_equal_approx(v.size), "the painting keeps the card's full width under the pointer (scale %.3f)" % v._art.scale.x)
	t.check(is_equal_approx(float(v.face.get("wrap_w", 0.0)), rest.size.x), "the face wraps its lettering at the fan's resting width (%s)" % [v.face.get("wrap_w")])
	map.free()
	WorldMap.moving = false


## The card tells tonight's sky (the night's own roll, GodNight.look_for) and what this god has done there: the laurel and the fastest
## clear once conquered, neither when only lost.
static func _card_marks(t) -> void:
	var seen := {}
	for night in range(1, 40):
		var god := _slot()
		god.tier = 2
		god.night = night
		var map := WorldMap.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(map)
		map.setup(god, false, false)
		map.open_fan()
		for i in map.cards.size():
			var want := "day" if GodNight.look_for(god, map.cards[i].id) == Town.Look.DAY else "night"
			seen[map.views[i].face.look == want] = true
			seen[want] = true
		map.free()
	t.check(seen.has("day") and seen.has("night") and not seen.has(false), "every card's sun or moon is the night's own roll (%s)" % [seen.keys()])
	var map := _fan(2)
	t.check(not map._face(0).cleared and map._face(0).best == "", "a never-played mission has no laurel")
	map._slot.bests[map.cards[0].id] = {"cleared": false, "fastest": 0.0, "most_wishes": 1}
	map._slot.bests[map.cards[1].id] = {"cleared": true, "fastest": 271.4, "most_wishes": 0}
	t.check(not map._face(0).cleared and not map._face(0).unplayed, "a lost mission has neither seal nor laurel")
	t.check(map._face(1).cleared and map._face(1).best == UiTheme.clock(271.4) and not map._face(1).unplayed, "a conquered one wears the laurel and its fastest clear (%s)" % map._face(1).best)
	map.free()


## Final review M2/M3: a missed click during the deal only skips it; Enter picks the turned card, not the hovered neighbour.
static func _deal_clicks_and_enter(t) -> void:
	WorldMap.moving = true
	var map := _fan(2, [], false, true)
	t.check(map._deal_t >= 0.0, "the deal runs")
	map._on_gui_input(_click(Vector2(2.0, 2.0)))
	t.check(map.fan_open and map._deal_t < 0.0, "a missed click during the deal skips it and keeps the fan")
	map._on_gui_input(_click(Vector2(2.0, 2.0)))
	t.check(not map.fan_open, "a missed click at rest folds the fan")
	map.free()
	WorldMap.moving = false
	var got := []
	var m2 := _fan(2, got)
	m2.flip(0)
	m2.focus = 1  # the pointer moved over the neighbour
	m2._unhandled_input(_key(KEY_ENTER))
	t.check(m2.picked != null and m2.picked.id == m2.cards[0].id, "Enter picks the turned card, not the hovered neighbour")
	m2.free()

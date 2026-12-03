extends RefCounted
## Civilization Traits step 1, Task 4 (spec §6.1-§6.2): what the player sees. The traits on a Tier 3+ mission card (before choosing), the
## 8-second traits plate at night start, and the TAB list all night.

const Wiring := preload("res://tests/test_civ_traits_wiring.gd")


static func run(t) -> void:
	_card(t)
	await _game(t)
	await _night(t)


## The card line is the night's own draw: the same seed, tier, tags and town as Mission's; none below Tier 3.
static func _card(t) -> void:
	City.use(&"aldermere")
	var save := SaveFile.new()
	var board := MissionBoard.new().setup(save, "warning")
	var found := 0
	for tier in [1, 2, 3, 4, 5]:
		board.open_tab(tier)
		for id in board.missions():
			var def: MissionDef = TierBook.board(id)
			var want := TraitBook.draw(Descent.seed_for(save.descend.night, id), tier, def.mission_tags, City.by_id(def.city))
			var names := PackedStringArray()
			for d in want:
				names.append(d.name)
			if tier < 3:
				t.check(board.trait_line(id) == "" and board.trait_details(id).is_empty(), "tier %d card %s: no traits" % [tier, id])
				continue
			found += want.size()
			t.check(board.trait_line(id) == " · ".join(names) and board.trait_details(id).size() == want.size(),
				"tier %d card %s: the line is the night's draw (%s)" % [tier, id, board.trait_line(id)])
			for i in want.size():
				t.check(board.trait_details(id)[i] == "%s: %s / %s" % [want[i].name, want[i].gain, want[i].cost], "the detail line reads name: gain / cost (%s)" % board.trait_details(id)[i])
	t.check(found > 0, "Tier 3-5 cards carry traits (%d in all)" % found)
	# After a night is counted the card shows the new draw.
	board.open_tab(4)
	var moved := 0
	for id in board.missions():
		var before := board.trait_line(id)
		save.descend.night += 1
		var def: MissionDef = TierBook.board(id)
		var names := PackedStringArray()
		for d in TraitBook.draw(Descent.seed_for(save.descend.night, id), 4, def.mission_tags, City.by_id(def.city)):
			names.append(d.name)
		t.check(board.trait_line(id) == " · ".join(names), "night +1: %s's line is the new draw (%s)" % [id, board.trait_line(id)])
		if board.trait_line(id) != before:
			moved += 1
	t.check(moved > 0, "a later night redraws some card (%d moved)" % moved)
	# The card's height rules are untouched (the lines sit under the frame): at most two lines a card, the details one line a trait, all of
	# it above the screen's foot with the hint between, at every tier and every night of a spread.
	var worst_band := 0
	var worst_detail := 0
	for tier in [3, 4, 5]:
		board.open_tab(tier)
		var count := board.missions().size()
		for night in 40:
			save.descend.night = night
			for i in count:
				var id := board.missions()[i]
				var r := MissionBoard.card_rect(i, count)
				var room := r.size.x - MissionBoard.PAD * 2.0
				worst_band = maxi(worst_band, board.trait_rows(id, room).size())
				worst_detail = maxi(worst_detail, board.trait_detail_rows(id).size())
	t.check(worst_band <= MissionBoard.TRAIT_BAND_ROWS, "no card's trait names take more than %d lines (%d)" % [MissionBoard.TRAIT_BAND_ROWS, worst_band])
	t.check(worst_detail <= 2, "the selected card's details take at most two lines (%d)" % worst_detail)
	var band_end := MissionBoard.CARD_TOP + MissionBoard.CARD.y + MissionBoard.TRAIT_BAND_Y + UiTheme.LINE_SMALL * float(MissionBoard.TRAIT_BAND_ROWS - 1)
	t.check(band_end + 3.0 < MissionBoard.TRAIT_HINT_Y - 8.0 and MissionBoard.TRAIT_HINT_Y + 3.0 < MissionBoard.TRAIT_DETAIL_Y - 8.0
		and MissionBoard.TRAIT_DETAIL_Y + UiTheme.LINE_SMALL * 1.0 <= 358.0, "the band, the hint and the details stack clear of each other and the foot (%.0f)" % band_end)
	board.free()


static func _night(t) -> void:
	var a := TraitBook.by_id("festival_night")
	var b := TraitBook.by_id("thunderstorm")
	var forced: Array[TraitDef] = [a, b]
	var m: Mission = await Wiring._start(t, "prisoner", "none", forced)
	var hud: Hud = m._hud
	t.check(is_instance_valid(hud) and hud.traits_plate_lines().size() == 2, "the HUD reads the night's two traits")
	t.check(hud.traits_plate_lines()[0] == "%s: %s / %s" % [a.name, a.gain, a.cost], "a plate line is name: gain / cost (%s)" % [hud.traits_plate_lines()])
	hud.intro = false
	hud.play_began()
	var was := Hud.details
	Hud.details = false
	for view: Vector2 in [Vector2(640.0, 360.0), Vector2(1920.0, 1080.0)]:
		hud.size = view
		hud.play_began()
		hud.advance(7.9)
		var plate := hud.traits_plate_rect()
		t.check(hud.traits_plate_up() and plate.has_area() and Rect2(Vector2.ZERO, view).encloses(plate), "%s: the plate is up at 7.9 s, on screen (%s)" % [view, plate])
		var bad := PackedStringArray()
		if plate.intersects(hud.stack_rect()):
			bad.append("stack")
		if plate.intersects(hud.events_rect(view.x)):
			bad.append("strip")
		for i in m._rules.loadout.size():
			if plate.intersects(hud.slot_rect(i)):
				bad.append("slot %d" % i)
		if plate.intersects(hud.ascend_rect()):
			bad.append("ascend")
		if plate.intersects(hud.status_rect()):
			bad.append("status")
		t.check(bad.is_empty(), "%s: the plate overlaps nothing (%s)" % [view, ", ".join(bad)])
		hud.advance(0.2)
		t.check(not hud.traits_plate_up() and not hud.traits_plate_rect().has_area(), "%s: and is gone at 8.1 s" % view)
	# TAB: the list stays all night, every trait in it, clear of the status plate and the strip.
	Hud.details = true
	for view: Vector2 in [Vector2(640.0, 360.0), Vector2(1920.0, 1080.0)]:
		hud.size = view
		hud.advance(100.0)
		var panel := hud.traits_panel_rect()
		var words := ""
		for row: Array in hud._trait_rows(Hud.TRAITS_PANEL_WRAP):
			words += String(row[0]) + "\n"
		t.check(panel.has_area() and Rect2(Vector2.ZERO, view).encloses(panel) and words.contains(a.name) and words.contains(b.name),
			"%s: TAB lists both traits long after the plate (%s)" % [view, panel])
		t.check(not panel.intersects(hud.status_rect()) and not panel.intersects(hud.events_rect(view.x)) and not panel.intersects(hud.suspicion_plate()),
			"%s: the TAB list overlaps no plate" % view)
	Hud.details = false
	hud.advance(0.1)
	t.check(not hud.traits_panel_rect().has_area(), "TAB closed: no list")
	Hud.details = was
	hud.size = Vector2.ZERO
	t.check(Hud.TRAITS_PLATE_SECONDS == 8.0, "the plate stays 8 seconds")
	await Wiring._free(t, m)
	# A night with none draws nothing.
	var plain: Mission = await Wiring._start(t, "prisoner")
	plain._hud.play_began()
	t.check(plain._hud.traits_plate_lines().is_empty() and not plain._hud.traits_plate_up() and not plain._hud.traits_panel_rect().has_area(), "no traits: no plate, no list")
	await Wiring._free(t, plain)


## The card against the game: a Mission started in "draw" mode as Game starts a board night (night 0's seed) carries exactly the traits
## the card names, for every Tier 3-5 mission. No Tier 3+ board def carries unaware_town today (15 compared, 0 differ from
## TierBook.mission_tags), so the card takes the board def's own tags, as Mission does, and any that did would be compared too.
static func _game(t) -> void:
	var board := MissionBoard.new().setup(SaveFile.new(), "warning")
	var differing := 0
	var same := 0
	for tier in [3, 4, 5]:
		board.open_tab(tier)
		for id in board.missions():
			var def: MissionDef = TierBook.board(id)
			if def.mission_tags != TierBook.mission_tags(id):
				differing += 1
			var m: Mission = await Wiring._start(t, id, "draw")
			var ids := PackedStringArray()
			for tr in m._descent.traits:
				ids.append(tr.def.id)
			var card := PackedStringArray()
			for d in board.trait_defs(id):
				card.append(d.id)
			t.check(ids == card, "%s: the game's traits (%s) are the card's (%s)" % [id, ids, card])
			same += 1
			await Wiring._free(t, m)
	t.check(same > 0, "%d missions compared, %d with tags that differ from the bare mission tags (unaware_town)" % [same, differing])
	board.free()

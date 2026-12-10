extends RefCounted
## Civilization Traits step 2, Task 2: what the player sees of a trait wish. The words (WishDef.label(), the trait's name before the
## believers on the HUD), the prayers plate's notes, the results' wish rows, and the mission card's wish row with its room.

const TW := preload("res://tests/test_trait_wishes.gd")
const Wiring := preload("res://tests/test_civ_traits_wiring.gd")


static func run(t) -> void:
	_label(t)
	await _hud(t)
	await _plate(t)
	await _results(t)
	_card(t)
	await _card_equals_night(t)


static func _label(t) -> void:
	var ruin := TW._def("festival_ruin")
	t.check(ruin.trait_name() == "Festival Night" and ruin.label() == "Ruin the festival (Festival Night)", "a trait wish's label names its trait (%s)" % ruin.label())
	var plain := WishBook.pool()[0]
	t.check(plain.trait_name() == "" and plain.label() == plain.text, "an ordinary wish's label is its text (%s)" % plain.label())
	for tr in TraitBook.pool():
		for d in WishBook.trait_pool(tr.id):
			t.check(d.trait_name() == tr.name, "%s names %s" % [d.id, tr.name])


static func _rows(m: Mission) -> Array:
	var out := []
	for r: Array in m._hud.wish_rows():
		out.append(String(r[0]))
	return out


static func _hud(t) -> void:
	var m := await TW._start(t, "prisoner", TW._defs(["curfew"]), {"curfew": TW._options([TW._def("curfew_captain")])})
	var d: Descent = m._descent
	var rows := _rows(m)
	var w: Wish = d.wishes[2]
	t.check(w.def.id == "curfew_captain" and rows.has("Strike down the curfew captain (Curfew) (+%d)" % w.reward),
		"the Curfew wish reads its trait before the believers (%s)" % [rows])
	t.check(rows[0] == "%s (+%d)" % [d.wishes[0].def.text, d.wishes[0].reward] or rows[0].begins_with(d.wishes[0].def.text),
		"ordinary rows are unchanged (%s)" % rows[0])
	for k in 2:
		t.check(not (d.wishes[k] as Wish).trait_tag() != "" and not rows[k].contains("(Curfew)"), "ordinary wish %d carries no trait tag" % k)
	await TW._free(t, m)
	var s := await TW._start(t, "prisoner", TW._defs(["thunderstorm"]), {"thunderstorm": TW._options([TW._def("storm_bailiff")])})
	var sd: Descent = s._descent
	var sw: Wish = sd.wishes[sd.wishes.size() - 1]
	var srows := _rows(s)
	t.check(sw.def.id == "storm_bailiff" and srows.has("%s before he reaches the door (Thunderstorm) (+%d)" % [sw.def.text, sw.reward]),
		"the bailiff wish puts its trait before the believers (%s)" % [srows])
	await TW._free(t, s)


static func _plate(t) -> void:
	var no := TW._no()
	var m := await TW._start(t, "prisoner", TW._defs(["curfew"]), {"curfew": TW._options([no, TW._def("curfew_window")])})
	var d: Descent = m._descent
	var hud: Hud = m._hud
	t.check(not d.notes.is_empty(), "the forced fallback leaves a note (%s)" % [d.notes])
	t.check(hud.prayer_notes() == d.notes, "the plate's notes are the descent's")
	var hows := 0
	for h in hud.wish_hows():
		hows += 1 if String(h) != "" else 0
	t.check(hud.prayer_lines().size() == d.wishes.size() + hows + d.notes.size(),
		"the plate holds the wishes, their hows and the notes (%d lines)" % hud.prayer_lines().size())
	var last: Array = hud.prayer_lines()[hud.prayer_lines().size() - 1]
	t.check(String(last[0]) == d.notes[d.notes.size() - 1] and last[1] == UiTheme.COL_DIM, "the notes come last, dim")
	await TW._free(t, m)
	var plain := await TW._start(t, "prisoner", [])
	t.check(plain._hud.prayer_notes().is_empty(), "a night with no fallback has no notes")
	await TW._free(t, plain)


static func _results(t) -> void:
	var m := await TW._start(t, "prisoner", TW._defs(["curfew"]), {"curfew": TW._options([TW._def("curfew_captain")])})
	var d: Descent = m._descent
	var w: Wish = d.wishes[2]
	w.status = Objective.Status.DONE
	var rules: Rules = m._rules
	rules.ascended = true
	var rep: Dictionary = d.report(rules)
	var res := {"descend": rep["descend"], "goal": {"label": "The goal"}}
	var row: Dictionary = (rep["descend"]["wishes"] as Array)[2]
	t.check(row["text"] == w.def.label() and row["trait"] == "Curfew", "the report row names the trait (%s)" % [row])
	t.check(String((rep["descend"]["wishes"] as Array)[0]["trait"]) == "", "an ordinary row has no trait")
	var shown := ResultsScreen.descend_rows(res)
	var found := false
	for r: Array in shown:
		if String(r[0]) == w.def.label() and String(r[2]) == "ok":
			found = true
	t.check(found, "the results' wish rows hold the trait wish granted (%s)" % [shown])
	rules.ascended = false
	var lost: Dictionary = d.report(rules)
	var lost_found := false
	for r: Array in ResultsScreen.descend_rows({"descend": lost["descend"], "goal": {"label": "The goal"}}):
		if String(r[0]) == w.def.label() and String(r[2]) == "lost":
			lost_found = true
	t.check(lost_found, "not ascended: the granted trait wish is struck as lost like any wish")
	await TW._free(t, m)


static func _ids(defs: Array) -> Array:
	var out := []
	for d in defs:
		out.append(d.id)
	return out


## The block under the cards (trait details, then the wish row): in the formula the night uses, within three rows, clear of the band
## above and the screen's foot, the hint drawn only when the block is two rows or fewer.
static func _card(t) -> void:
	City.use(&"aldermere")
	var save := SaveFile.new()
	var board := MissionBoard.new().setup(save, "warning")
	var worst := 0
	var firsts := 0
	var moved := false
	var compared := 0
	for tier in [1, 2, 3, 4, 5]:
		board.open_tab(tier)
		for night in 40:
			save.descend.night = night
			for id in board.missions():
				var def: MissionDef = TierBook.board(id)
				var got := board.trait_wish_defs(id)
				if tier < 3:
					t.check(got.is_empty() and board.trait_wish_row(id) == "", "tier %d %s: no wish row" % [tier, id])
					continue
				var seed := Descent.seed_for(night, id)
				var want := []
				for tr in board.trait_defs(id):
					var p := WishBook.trait_pick(tr.id, Descent.trait_seed(seed, tr.id), def.mission_tags)
					if p != null:
						want.append(p.id)
				t.check(_ids(got) == want, "tier %d %s night %d: the card's wishes are the formula's (%s)" % [tier, id, night, want])
				var parts := PackedStringArray()
				for g in got:
					parts.append("Wish: " + g.text)
				t.check(board.trait_wish_row(id) == " · ".join(parts), "the row is built from them (%s)" % board.trait_wish_row(id))
				# A Descent's own first picks on the same seed (ruling R19).
				var dd := Descent.new().setup(def, seed)
				dd.set_traits(board.trait_defs(id))
				if night < 6:
					compared += 1
					t.check(_ids(dd.first_picks()) == want, "tier %d %s night %d: a Descent's first picks agree (%s)" % [tier, id, night, want])
				var idx := board.missions().find(id)
				board.selected = idx
				var block := board.trait_block(id)
				worst = maxi(worst, block.size())
				var band_end := MissionBoard.CARD_TOP + MissionBoard.CARD.y + MissionBoard.TRAIT_BAND_Y + UiTheme.LINE_SMALL * float(MissionBoard.TRAIT_BAND_ROWS - 1)
				var top := board.trait_block_top(block.size())
				var end := top + UiTheme.LINE_SMALL * float(block.size() - 1)
				if block.size() > MissionBoard.TRAIT_BLOCK_ROWS or top < band_end + 11.0 - MissionBoard.TRAIT_FULL_LIFT or end > 358.0 or board.trait_block_bottom(block.size()) > 360.0:
					t.check(false, "tier %d %s night %d: the block (%d rows, %.0f to %.0f) fits" % [tier, id, night, block.size(), top, end])
				if board.trait_block_bottom(block.size()) > 360.0:
					t.check(false, "tier %d %s night %d: the block's last row, descender and shadow reach %.1f, past the 360 canvas" % [tier, id, night, board.trait_block_bottom(block.size())])
				if block.size() > 2:
					t.check(top < MissionBoard.TRAIT_DETAIL_Y and top >= MissionBoard.TRAIT_HINT_Y - MissionBoard.TRAIT_FULL_LIFT, "a full block takes the hint's row")
				if night == 0:
					firsts += 1
		# night + 1 changes at least one row of the tab.
		save.descend.night = 0
		var before := PackedStringArray()
		for id in board.missions():
			before.append(board.trait_wish_row(id))
		save.descend.night = 1
		for k in board.missions().size():
			if board.trait_wish_row(board.missions()[k]) != before[k]:
				moved = true
	t.check(moved, "night + 1 changes some card's wish row")
	t.check(worst <= MissionBoard.TRAIT_BLOCK_ROWS and compared > 0, "no block over four rows (%d); %d first picks compared" % [worst, compared])
	board.free()


## The card against the night: Tier 3-5 missions on Aldermere at night 0 in "draw" mode hear, when no note says otherwise, the wishes the
## card named, in order.
static func _card_equals_night(t) -> void:
	City.use(&"aldermere")
	var save := SaveFile.new()
	var board := MissionBoard.new().setup(save, "warning")
	var picked := []
	for tier in [3, 4, 5]:
		board.open_tab(tier)
		for id in board.missions():
			if picked.size() < 5 and not board.trait_wish_defs(id).is_empty():
				picked.append(id)
	var compared := 0
	for id in picked:
		var want := _ids(board.trait_wish_defs(id))
		var m := await Wiring._start(t, id, "draw")
		var d: Descent = m._descent
		if d != null and d.notes.is_empty():
			var heard := []
			for w in d.wishes:
				if w.def.trait_id != "":
					heard.append(w.def.id)
			compared += 1
			t.check(heard == want, "%s: the night hears the card's wishes (%s vs %s)" % [id, heard, want])
		await Wiring._free(t, m)
	t.check(compared > 0, "at least one mission was compared (%d of %d)" % [compared, picked.size()])
	board.free()

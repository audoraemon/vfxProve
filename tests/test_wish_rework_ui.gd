extends RefCounted
## Wish Rework WR-10 (spec §6.1, §10): what the player sees of a Tier 1 mission wish. The card's wish row, the prayers plate's "Title
## (Type): text" and how-lines, a held keep wish's row, the summary and the A WISH IS HELD banner, and the results' rows with their
## type and their one plain reason. No Tier 1 family has real candidates in this branch, so every test registers stub definitions
## (MissionWishes.register_for_test()) and clears them.

const DH := preload("res://tests/test_descend_hud.gd")
const Wishes := preload("res://tests/test_wishes.gd")
const DT := 0.05


## A candidate the tests drive by hand: a keep wish is held when `on` says so.
class StubWish extends MissionWish:
	var on := false

	func held() -> bool:
		return on


static func run(t) -> void:
	_card_row(t)
	await _card_equals_night(t)
	await _card_is_night(t)
	_card_rows_fit(t)
	_plate_lines(t)
	_held_mark(t)
	_summary_text(t)
	_results_states(t)
	_fits(t)
	MissionWishes.clear_test()


static func _def(id: String, title: String, cat: StringName, keep := false) -> WishDef:
	var d := WishDef.make(id, "The words of " + id, cat, 10, StubWish).with_how("Do the %s thing (look for the tag)" % id)
	d.title = title
	d.keep = keep
	return d


static func _stubs() -> Array[WishDef]:
	return [_def("a", "Unheard Omen", &"malice"), _def("b", "Peaceful Streets", &"salvation", true),
		_def("c", "The Rider Who Never Came", &"reunion"), _def("d", "A Debt Paid in Full and Then Some", &"vengeance"),
		_def("e", "Bread for the Hungry Quarter", &"prosperity", true), _def("f", "Open the Gates at Dusk", &"freedom"),
		_def("g", "The Magistrate Unmoved", &"ambition")]


static func _ids(defs: Array) -> Array:
	var out := []
	for d in defs:
		out.append(d.id)
	return out


static func _board(save: SaveFile) -> MissionBoard:
	City.use(&"aldermere")
	return MissionBoard.new().setup(save, "warning")


## A Tier 1 card shows the pick, Tier 2 is unchanged, Tier 3+ keeps its trait row.
static func _card_row(t) -> void:
	MissionWishes.register_for_test("warning", _stubs())
	var save := SaveFile.new()
	var board := _board(save)
	board.open_tab(1)
	var def: MissionDef = TierBook.board("warning")
	var want := Wishes.pick_for("warning", Descent.seed_for(0, "warning"), def.powers())
	var row := board.pool_wish_row("warning")
	t.check(want.size() == 2 and row == "Wishes: %s (%s) · %s (%s)" % [want[0].text, want[0].type_name(), want[1].text, want[1].type_name()],
		"a Tier 1 card shows the pick's words and type (%s)" % row)
	var block := board.trait_block("warning")
	t.check(block.size() >= 1 and String(block[0][0]).begins_with("Wishes: ") and block[0][1] == Wish.COLOR, "the block holds it in Wish blue")
	t.check(board.pool_wish_defs("no_such_family").is_empty() and board.pool_wish_row("no_such_family") == "",
		"a mission with no family wishes shows no row")
	save.descend.night = 1
	t.check(_ids(board.pool_wish_defs("warning")) == _ids(Wishes.pick_for("warning", Descent.seed_for(1, "warning"), def.powers())),
		"the next night draws its own pick")
	save.descend.night = 0
	board.open_tab(2)
	var tier2 := board.missions()
	var shown := 0
	for id in tier2:
		var r2 := board.pool_wish_row(id)
		if r2 != "":
			shown += 1
			t.check(r2.begins_with("Wishes: ") and board.trait_wish_row(id) == "", "Tier 2 %s: the ordinary row, no trait wish" % id)
	t.check(not tier2.is_empty() and shown == tier2.size(), "every Tier 2 card shows a row (%d of %d)" % [shown, tier2.size()])
	board.open_tab(3)
	var traits := 0
	for id in board.missions():
		var tw := board.trait_wish_row(id)
		var all := board.pool_wish_row(id, true)
		t.check(all.begins_with("Wishes: ") or tw != "", "Tier 3 %s has a mission row (%s)" % [id, all])
		if tw != "":
			traits += 1
			t.check(all.contains(" · " + tw.split(" · ")[0]) and board.trait_block(id).size() > 0
				and String(board.trait_block(id)[board.trait_block(id).size() - 1][0]).length() > 0,
				"Tier 3 %s: the ordinary picks, then its trait wish" % id)
	t.check(traits > 0, "some Tier 3 card has a trait wish row (%d)" % traits)
	board.free()
	MissionWishes.clear_test()


## The card against the night: a Tier 1 night hears, in order, the wishes its card named.
static func _card_equals_night(t) -> void:
	MissionWishes.register_for_test("warning", _stubs())
	var save := SaveFile.new()
	var board := _board(save)
	board.open_tab(1)
	var def: MissionDef = TierBook.board("warning")
	var compared := 0
	for night in 6:
		save.descend.night = night
		var card := _ids(board.pool_wish_defs("warning"))
		var s := Wishes._world()
		var d := Descent.new().setup(def, Descent.seed_for(night, "warning"))
		d.hear(s.crowd, s.town, def.powers())
		var heard := []
		for w in d.wishes:
			heard.append(w.def.id)
		if d.notes.is_empty():
			compared += 1
			t.check(heard == card, "night %d: the night hears the card's wishes (%s vs %s)" % [night, heard, card])
		d.release()
		Wishes._done(s)
	t.check(compared == 6, "every night compared (%d)" % compared)
	board.free()
	MissionWishes.clear_test()


## "Title (Type): text (+N)" for a mission's wish, "Text (Type) (+N)" for an ordinary one, the how-line dim under it, no power named.
static func _plate_lines(t) -> void:
	MissionWishes.register_for_test("warning", _stubs())
	var s := DH._world(TierBook.board("warning"))
	var hud: Hud = s.hud
	var d: Descent = s.descent
	var lines := hud.prayer_lines()
	t.check(d.wishes.size() == 2 and lines.size() == 4, "two wishes, each with its how-line (%d lines)" % lines.size())
	for i in 2:
		var w: Wish = d.wishes[i]
		t.check(String(lines[i * 2][0]) == "%s (%s): %s (+%d)" % [w.def.title, w.def.type_name(), w.def.text, w.reward] and lines[i * 2][1] == UiTheme.COL_TEXT,
			"row %d reads Title (Type): text (%s)" % [i, lines[i * 2][0]])
		t.check(String(lines[i * 2 + 1][0]) == w.def.how and lines[i * 2 + 1][1] == UiTheme.COL_DIM, "row %d's how-line is dim under it" % i)
	var ordinary := WishBook.pool()[0].instance()
	var line := hud.prayer_text(ordinary, "unused")
	t.check(line == "%s (%s) (+%d)" % [ordinary.def.text, ordinary.def.type_name(), ordinary.reward], "an ordinary wish reads Text (Type) (%s)" % line)
	var named := []
	for key in PowerBook.keys():
		var nm := String(PowerBook.get_power(key).get("name", ""))
		for l: Array in lines:
			var text := String(l[0]).to_lower()
			if text.contains(key.to_lower()) or (nm != "" and text.contains(nm.to_lower())):
				named.append("%s in %s" % [key, text])
	t.check(named.is_empty(), "no line names a power (%s)" % [named])
	DH._done(s)
	MissionWishes.clear_test()


## A held keep wish: its row's state, the banner once when it first turns held after being open, never when it holds from the start.
static func _held_mark(t) -> void:
	MissionWishes.register_for_test("warning", [_def("k", "The Temple Stands", &"salvation", true), _def("m", "The Mill Burns", &"malice")])
	var s := DH._world(TierBook.board("warning"))
	var hud: Hud = s.hud
	var d: Descent = s.descent
	var rules: Rules = s.rules
	var banners: Array[String] = []
	rules.banner.connect(func(text: String) -> void: banners.append(text))
	var keep: StubWish = null
	for w in d.wishes:
		if w.def.keep:
			keep = w
	t.check(keep != null, "the night hears the keep wish")
	if keep == null:
		DH._done(s)
		MissionWishes.clear_test()
		return
	var at := d.wishes.find(keep)
	t.check(hud.wish_rows()[at][1] == "open", "not held: an open row")
	d.step(rules, DT)
	keep.on = true
	d.step(rules, DT)
	t.check(hud.wish_rows()[at][1] == "held" and banners.count(Descent.HELD_BANNER) == 1, "held: the row says held, one banner (%s)" % [banners])
	d.step(rules, DT)
	t.check(banners.count(Descent.HELD_BANNER) == 1, "held again next frame: no second banner")
	keep.on = false
	d.step(rules, DT)
	keep.on = true
	d.step(rules, DT)
	t.check(banners.count(Descent.HELD_BANNER) == 1, "held, lost and held again: still the one banner")
	t.check(hud.wish_rows()[at][1] == "held", "and its row says held")
	t.check(Wish.state_name(Objective.Status.PENDING, true) == "held" and Wish.state_name(Objective.Status.DONE, true) == "granted",
		"a granted wish is never held")
	DH._done(s)
	# A wish held from its first frame says nothing.
	var q := DH._world(TierBook.board("warning"))
	var qd: Descent = q.descent
	var quiet: Array[String] = []
	(q.rules as Rules).banner.connect(func(text: String) -> void: quiet.append(text))
	for w in qd.wishes:
		if w.def.keep:
			(w as StubWish).on = true
	qd.step(q.rules, DT)
	qd.step(q.rules, DT)
	t.check(quiet.count(Descent.HELD_BANNER) == 0, "held from the first frame: no banner")
	DH._done(q)
	MissionWishes.clear_test()


static func _summary_text(t) -> void:
	MissionWishes.register_for_test("warning", [_def("k", "The Temple Stands", &"salvation", true), _def("m", "The Mill Burns", &"malice")])
	Hud.details = false
	var s := DH._world(TierBook.board("warning"))
	var hud: Hud = s.hud
	var d: Descent = s.descent
	var keep: StubWish = null
	var deed: Wish = null
	for w in d.wishes:
		if w.def.keep:
			keep = w
		else:
			deed = w
	t.check(hud.wish_summary() == "Wishes: 0 of 2 granted", "nothing held: today's words (%s)" % hud.wish_summary())
	keep.on = true
	t.check(hud.wish_summary() == "Wishes: 0 granted, 1 held of 2", "one held (%s)" % hud.wish_summary())
	deed.status = Objective.Status.DONE
	t.check(hud.wish_summary() == "Wishes: 1 granted, 1 held of 2", "one granted, one held (%s)" % hud.wish_summary())
	t.check(hud.wish_rows_shown().size() == 1, "collapsed: still the one summary row")
	keep.status = Objective.Status.DONE
	t.check(hud.wish_summary() == "Wishes: 2 of 2 granted" and hud.wish_rows_shown()[0][1] == "granted", "both granted (%s)" % hud.wish_summary())
	DH._done(s)
	MissionWishes.clear_test()


## The results' rows by state: granted, held then granted on the ascent, failed, unanswered and lost, each with its type, and a reason
## on the two that did not happen.
static func _results_states(t) -> void:
	MissionWishes.register_for_test("warning", [_def("k", "The Temple Stands", &"salvation", true), _def("m", "The Mill Burns", &"malice")])
	var s := DH._world(TierBook.board("warning"))
	var d: Descent = s.descent
	var rules: Rules = s.rules
	var lay := Wish.lay(s.crowd, [])
	var made := {}
	var k := 0
	for id in ["failed", "unanswered", "held"]:
		var w := _def(id, id.capitalize() + " Wish", &"freedom", id == "held").instance() as StubWish
		w.heard_as(7, "warning")
		w.wisher = lay[k]
		k += 1
		made[id] = w
		d.wishes.append(w)
	var done: Wish = d.wishes[0]
	for w in d.wishes:
		if w.wisher == null:
			w.wisher = lay[k]
			k += 1
	done.status = Objective.Status.DONE
	(made["failed"] as Wish).status = Objective.Status.FAILED
	(made["held"] as StubWish).on = true
	rules.ascended = true
	rules.main_done = true
	d.close(rules)
	var rep: Dictionary = d.report(rules)
	var rows: Array = rep["descend"]["wishes"]
	var by := {}
	for r: Dictionary in rows:
		by[r["text"]] = r
	var shown := ResultsScreen.descend_rows({"descend": rep["descend"], "goal": {"label": "The goal"}})
	var marks := {}
	for r: Array in shown:
		marks[String(r[0])] = r
	t.check(by[done.def.label()]["state"] == "granted" and marks[done.def.label()][2] == "ok", "granted: a tick and its believers")
	t.check(by["Held Wish"]["state"] == "granted" and marks["Held Wish"][2] == "ok" and marks["Held Wish"][1] == "+%d" % (made["held"] as Wish).reward,
		"held, then granted on the ascent: a tick and its believers")
	t.check(by["Failed Wish"]["state"] == "failed" and marks["Failed Wish"][2] == "x" and marks["Failed Wish"][3] == (made["failed"] as Wish).why_not()
		and String(marks["Failed Wish"][3]) != "", "failed: a cross and its reason (%s)" % [marks["Failed Wish"]])
	t.check(by["Unanswered Wish"]["state"] == "unanswered" and marks["Unanswered Wish"][2] == "open"
		and marks["Unanswered Wish"][3] == (made["unanswered"] as Wish).why_not() and String(marks["Unanswered Wish"][3]) != "",
		"unanswered: dim, with its reason (%s)" % [marks["Unanswered Wish"]])
	for r: Array in shown.slice(1):
		t.check(String(r[4]) != "", "%s: its type is on the row (%s)" % [r[0], r[4]])
	t.check(String(marks["Failed Wish"][4]) == "Freedom", "the row's type is the wish's type")
	# A row without a reason of its own (an old save's, a custom one) still says something.
	var bare := ResultsScreen.descend_rows({"descend": {"wishes": [{"text": "x", "state": "unanswered"}, {"text": "y", "state": "failed"}]},
		"goal": {"label": "g"}})
	t.check(bare[1][3] == ResultsScreen.UNANSWERED_NOTE and bare[2][3] == Wish.UNANSWERED, "no reason given: the plain words (%s)" % [bare])
	# The same night, not ascended: the granted ones are lost, the reason unchanged for the rest.
	var gone_rules := rules
	gone_rules.ascended = false
	var lost: Dictionary = d.report(gone_rules)
	var lost_rows := ResultsScreen.descend_rows({"descend": lost["descend"], "goal": {"label": "g"}})
	var lost_marks := {}
	for r: Array in lost_rows:
		lost_marks[String(r[0])] = r
	t.check(lost_marks[done.def.label()][2] == "lost" and lost_marks[done.def.label()][3] != "" and String(lost_marks["Held Wish"][2]) == "lost",
		"not ascended: a granted wish is lost, struck, with the night's reason")
	t.check(lost_marks["Failed Wish"][2] == "x" and lost_marks["Unanswered Wish"][2] == "open", "a failed or unanswered wish reads as it did")
	DH._done(s)
	MissionWishes.clear_test()


## The card's block stays inside its rows at the worst: long titles, every night, every tab-1 card: no more than two rows, none wider
## than the board, the last above the screen's foot (the 640 x 360 board scales whole to 1280 x 720).
static func _fits(t) -> void:
	MissionWishes.register_for_test("warning", _stubs())
	var save := SaveFile.new()
	var board := _board(save)
	board.open_tab(1)
	var worst := 0
	var widest := 0.0
	var bad := 0
	for night in 60:
		save.descend.night = night
		board.selected = board.missions().find("warning")
		var block := board.trait_block("warning")
		worst = maxi(worst, block.size())
		var top := board.trait_block_top(block.size())
		var end := top + UiTheme.LINE_SMALL * float(block.size() - 1)
		for r: Array in block:
			widest = maxf(widest, UiTheme.width(String(r[0]), UiTheme.SIZE_SMALL))
		if block.size() > 2 or end > 358.0 or block.is_empty():
			bad += 1
	t.check(bad == 0 and worst <= 2, "no card's block is over two rows or past the foot (worst %d rows, %d bad)" % [worst, bad])
	t.check(widest <= 640.0 - MissionBoard.BOARD_MARGIN * 2.0, "no row is wider than the board (%.0f)" % widest)
	board.free()
	MissionWishes.clear_test()


## Every board mission, nights 0-19: the card's ordinary ids, then its traits' first picks, are what the night draws before choose():
## the same ranked pool with the traits' shadows left out, then each trait's own pick. The night is built with the card's powers.
static func _card_is_night(t) -> void:
	MissionWishes.clear_test()
	var save := SaveFile.new()
	var board := _board(save)
	var compared := 0
	var bad := 0
	var every_tier := {}
	for tr in range(1, 6):
		board.open_tab(tr)
		for id in board.missions():
			var def: MissionDef = TierBook.board(id)
			every_tier[def.tier] = true
			for night in 20:
				save.descend.night = night
				var card := _ids(board.pool_wish_defs(id))
				var seed := Descent.seed_for(night, id)
				var d := Descent.new().setup(def, seed)
				d.set_traits(board.trait_defs(id))
				var want := WishPool.pick(d._ranked(def.powers(), d.first_skip()), maxi(TierBook.wishes(d.tier) - d.traits.size(), 0))
				compared += 1
				if card != _ids(want) or _ids(board.trait_wish_defs(id)) != _ids(d.first_picks()):
					bad += 1
					t.check(false, "%s night %d: card %s, night %s" % [id, night, card, _ids(want)])
				d.release()
	t.check(compared >= 25 * 20 and bad == 0 and every_tier.size() == 5, "the card names the night's picks (%d compared, %d bad, tiers %s)" % [compared, bad, every_tier.keys()])
	# SP-11 finding 4: the card and the night agree on the god type. Unknown on the Board screen (Game puts the god down) and for the night built
	# from it; a real type on both when one is set (a --play night, a god's night via def.god_type), so a card never promises a wish the night skips.
	var typed := 0
	var wrong := 0
	for type: String in ["", "ruin", "veil", "passage"]:
		board.god_type = type
		board._pool_wish_cache.clear()
		for tr in range(1, 6):
			board.open_tab(tr)
			for id in board.missions():
				var def2: MissionDef = TierBook.board(id)
				for night in 8:
					save.descend.night = night
					var card2 := _ids(board.pool_wish_defs(id))
					var d2 := Descent.new().setup(def2, Descent.seed_for(night, id))
					d2.god_override = type
					d2.set_traits(board.trait_defs(id))
					var want2 := WishPool.pick(d2._ranked(def2.powers(), d2.first_skip()), maxi(TierBook.wishes(d2.tier) - d2.traits.size(), 0))
					typed += 1
					if card2 != _ids(want2):
						wrong += 1
						t.check(false, "%s night %d god '%s': card %s, night %s" % [id, night, type, card2, _ids(want2)])
					d2.release()
	t.check(typed >= 4 * 25 * 8 and wrong == 0, "card == night for the unknown type and three god types (%d compared, %d wrong)" % [typed, wrong])
	board.god_type = ""
	board.free()


## Every tier, nights 0-49: the selected card's block (details, then the wish row) takes at most TRAIT_BLOCK_ROWS, each row inside the board.
static func _card_rows_fit(t) -> void:
	MissionWishes.clear_test()
	var save := SaveFile.new()
	var board := _board(save)
	var worst := 0
	var bad := 0
	var widest := 0.0
	var typed := 0
	var total := 0
	var ladder := {}
	for tr in range(1, 6):
		board.open_tab(tr)
		for id in board.missions():
			for night in 50:
				save.descend.night = night
				var block := board.trait_block(id)
				total += 1
				var lv := board.block_level(id)
				if lv > 0:
					ladder["T%d L%d" % [tr, lv]] = int(ladder.get("T%d L%d" % [tr, lv], 0)) + 1
				for d in board.pool_wish_defs(id):
					if d.title != "" and d.title != d.text and board.pool_wish_row(id).contains(d.title):
						bad += 1
						t.check(false, "%s shows a title (%s)" % [id, d.title])
				worst = maxi(worst, block.size())
				if block.size() > MissionBoard.TRAIT_BLOCK_ROWS or block.is_empty():
					bad += 1
					t.check(false, "Tier %d %s night %d: %d rows" % [tr, id, night, block.size()])
				for r: Array in block:
					widest = maxf(widest, UiTheme.width(String(r[0]), UiTheme.SIZE_SMALL))
				if board.pool_wish_row(id).contains("("):
					typed += 1
	t.check(bad == 0 and worst <= MissionBoard.TRAIT_BLOCK_ROWS, "no block passes %d rows (worst %d, %d bad of %d)" % [MissionBoard.TRAIT_BLOCK_ROWS, worst, bad, total])
	t.check(widest <= 640.0 - MissionBoard.BOARD_MARGIN * 2.0, "no row is wider than the board (%.0f)" % widest)
	print("SP5 ladder counts: ", ladder, " of ", total)
	t.check(typed > 0, "some cards keep their types (%d)" % typed)
	board.free()

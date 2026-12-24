class_name MissionBoard
extends Node
## The tier board (v0.11 M1, spec §3.1), between the Title and Prepare, in place of v0.08's board of three cards. Since god P1
## (spec §3, ruling C3) it is a test mode: every tier, mission and power is open, and nothing is banked but bests.
## - Five tabs, one per Awakening Tier, and the open tab's missions as cards: name, type, two-line brief, best result, and a
##   tick once cleared.
## - No tier is locked, so there is no padlock and no unlock rule; the header says TEST_HEADER and there is no Upgrades button.
## - Input: the mouse, Left and Right choose a card; Tab or 1-5 a tier; a click or Enter picks the card; Esc goes back to the title.
## - With --dev (Game sets `dev`), a DEV tab beside the title holds the dev-only missions (MissionBook.dev_missions(): the
##   capital's sandbox, then each town's hostable missions as composite ids, `tax_collector@capital`: v0.12), always open;
##   D opens it. A town mission's card shows its name, the town (gold) and its type, no brief. Nothing of it shows without the flag.
## - God P3 (MS §1 R6, Ruling P3-7): with --dev the DEV tab ends with the Awaken rites (MissionBook.rite_missions()), titled "<name> (rite)", for
##   testing and the scripted check; they are on no tier tab. Tier 2's new missions (MissionBook.tier2_new_missions(), plan 1 pre-flight B5)
##   follow the rites until the board switch.
## - God P5 (MS §1, plan Ruling C6, P5-22): with --dev the DEV tab has a second row under the first, one compact card for each Lantern Hunt
##   (HuntBook), titled "<title> (Hunt)" when that fits its card in two lines, else the title alone. Row 1 and every pin on it are unchanged;
##   the Hunts are on no tier tab. The hint moves below row 2 on the DEV tab only. Down and Up move the selection between the rows.
## - With --dev, an ENDLESS button beside DEV (god P1, Ruling P14) emits "endless": Game opens Endless Night's slot select.

## "pick" (the player chose `chosen`) or "back" (Esc).
signal action(name: String)

## The tabs' row under the title: five tabs sharing the screen less its margins.
## The header (title, buttons, the mode line) fills this much of the top; the tabs keep the gap TAB_TOP - 22 under it (SP-5: the header moved up 6 px with the tabs).
const HEADER_RECT := Rect2(0.0, 0.0, 640.0, 22.0)
const TAB_TOP := 28.0
const TAB_H := 18.0
const TAB_GAP := 4.0
const BOARD_MARGIN := 8.0
## A card at most CARD wide, the gap between cards, the top of their row (centred on the screen), and a card's padding.
const CARD := Vector2(300.0, 230.0)
const CARD_GAP := 12.0
const CARD_TOP := 56.0  # 6 px up from 62: the block's fourth row (SP-5) needs the room under the cards; the tabs, 6 px up too, end at 46
const PAD := 8.0
## The most lines a card's brief may wrap to (v0.11 M2): five cards a tab are 115 px wide, and seven lines end above the rule
## in the worst case, a best that wraps to three lines (a cleared card with a wide time and wishes; card 230 high: two name
## lines, the type, then 15 px a line, which leaves 5 px).
const BRIEF_LINES := 7
## Where the header's Upgrades button was (v0.11 M1). The test mode has none (god P1, spec §3): nothing is drawn or hit here.
const UPGRADES_RECT := Rect2(548.0, 2.0, 84.0, 20.0)
## The header's line in the test mode (god P1, spec §3, ruling C3), where the night and the believers were.
const TEST_HEADER := "TEST MODE: every tier, mission and power open"
## The hint under the cards.
const HINT := "Left and Right: missions   Tab or number keys: tiers   Enter: prepare   Esc: title"
## The hint on the DEV tab when it has a second row (god P5, review minor): Up and Down move between the rows.
const HINT_DEV := "Up and Down: rows   Left and Right: missions   Tab or number keys: tiers   Enter: prepare   Esc: title"
## The DEV tab (--dev only): its tier number, past the five, and its button in the header beside the title.
const DEV_TIER := 6
## Row 1 of the DEV tab shows at most this many cards at a time (it holds the sandbox, every town's missions and the rite).
const DEV_PAGE := 6
## The paging markers "< N" and "N >" above row 1's ends: where they are drawn and clicked (between the tabs and the cards).
const MARK_Y := 47.0
const MARK_W := 56.0
const MARK_H := 8.0
const DEV_RECT := Rect2(112.0, 2.0, 40.0, 20.0)
## The ENDLESS button (god P1, Ruling P14; --dev only), beside DEV in the header: it opens Endless Night's slot select. A card would need
## a fake MissionDef, so it is a button. A click emits "endless".
const ENDLESS_RECT := Rect2(158.0, 2.0, 72.0, 20.0)

## The DEV tab's second row (god P5, plan Ruling C6, P5-22): the five Hunts' cards, equal across the screen under row 1 (CARD_TOP + CARD.y + 6),
## each DEV_ROW2_H high (36: the plan's 40 left the hint touching the cards; Ruling P5-T14-1), padded HUNT_PAD at the sides. On the DEV tab the hint is drawn at DEV_HINT_Y so it clears them.
const DEV_ROW2_TOP := CARD_TOP + 230.0 + 6.0
const DEV_ROW2_H := 36.0
const HUNT_PAD := 4.0
const DEV_HINT_Y := 344.0
## Civilization Traits on a Tier 3+ tab (§6.1): each card's trait names under its frame (first baseline TRAIT_BAND_Y below it, at most
## TRAIT_BAND_ROWS lines), the hint moved down to TRAIT_HINT_Y, and the selected card's details (one line a trait) under it from TRAIT_DETAIL_Y.
const TRAIT_BAND_Y := 12.0
const TRAIT_BAND_ROWS := 2
const TRAIT_HINT_Y := 322.0
const TRAIT_DETAIL_Y := 334.0
## The selected card's wish row starts with this before each trait wish ("Wish: Ruin the festival"), drawn in Wish.COLOR (Trait Wishes).
const WISH_PREFIX := "Wish: "
## A card's ordinary wish row starts with this ("Wishes: Unheard Omen (Malice) · Peaceful Streets (Salvation)"), in Wish.COLOR (Wish Rework §10).
const MISSION_WISH_PREFIX := "Wishes: "
## The most rows the selected card's block (its trait details, then its wish row) may take: four 12 px rows from TRAIT_HINT_Y end at the screen's foot (358).
const TRAIT_BLOCK_ROWS := 4
## How far a block of all TRAIT_BLOCK_ROWS moves up from TRAIT_HINT_Y, so its last row (baseline 358 before) and its descender end inside the 360 canvas.
const TRAIT_FULL_LIFT := 4.0
## The most lines a Hunt card's label may wrap to (god P5, MS §1).
const HUNT_LINES := 2

## The mission picked, once "pick" is emitted.
var chosen := ""
## Whether the DEV tab shows (--dev, set before setup()).
var dev := false
## The god type of the night the cards stand for (Game.god.type; "" = unknown, as in a test board): the wishes a card shows are the ones that type may hear.
var god_type := ""
## The tier whose tab is open (1-5, or DEV_TIER), and the selected card on it.
var tier := 1
var selected := 0
## Whether the selection is on the DEV tab's Hunt row (god P5): `selected` then indexes dev_hunts(), else missions().
var row2 := false
## The first card of row 1's window on the DEV tab (see dev_window()).
var dev_first := 0

var _save: SaveFile
var _ui: Control
var _hover := ""
## Each board mission's def, for its card's words (built once).
var _defs := {}
## trait_defs() by "night|id".
var _trait_cache := {}
## trait_wish_defs() by "night|id".
var _wish_cache := {}
## pool_wish_defs() by "night|id".
var _pool_wish_cache := {}


func setup(save: SaveFile, current: String) -> MissionBoard:
	_save = save
	for id in TierBook.all():
		_defs[id] = TierBook.board(id)
	if dev:
		for m in MissionBook.dev_missions():
			_defs[m.id] = m
		for id in _missions_of(DEV_TIER):
			if not _defs.has(id):
				_defs[id] = Mission.def_for(id, true, _state())
		for id in dev_hunts():
			_defs[id] = Mission.def_for(id, true, _state())
	tier = 1
	selected = 0
	var at := _tier_of(current)
	if at > 0 and _is_open(at):
		tier = at
		selected = maxi(_missions_of(at).find(current), 0)
		if at == DEV_TIER and dev_hunts().has(current):  # the board reopens on the Hunt last picked (god P5)
			row2 = true
			selected = dev_hunts().find(current)
	_follow()
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_ui = UiScale.design_frame(layer, Control.MOUSE_FILTER_STOP)  # the board is 640x360 and centred in the area (it is not stretched)
	_ui.draw.connect(_draw_ui)
	_ui.gui_input.connect(_on_gui_input)
	return self


## The board's state: the save's, or a fresh one with no save.
func _state() -> DescendState:
	if _save == null:
		_save = SaveFile.new()
	return _save.descend


## Tab `i` (from 0): the five share the screen less its margins.
static func tab_rect(i: int) -> Rect2:
	var count := TierBook.NAMES.size()
	var w := floorf((640.0 - BOARD_MARGIN * 2.0 - TAB_GAP * float(count - 1)) / float(count))
	return Rect2(Vector2(BOARD_MARGIN + float(i) * (w + TAB_GAP), TAB_TOP), Vector2(w, TAB_H))


## Where card `i` of `count` sits: side by side, the row centred on 320; a card narrows when `count` of CARD's width would
## not fit (five missions a tier from M6).
static func card_rect(i: int, count: int) -> Rect2:
	var size := CARD
	size.x = minf(CARD.x, floorf((640.0 - BOARD_MARGIN * 2.0 - float(maxi(count - 1, 0)) * CARD_GAP) / float(maxi(count, 1))))
	var total := float(count) * size.x + float(maxi(count - 1, 0)) * CARD_GAP
	var left := roundf(320.0 - total * 0.5)
	return Rect2(Vector2(left + float(i) * (size.x + CARD_GAP), CARD_TOP), size)


## Where Hunt card `i` of `count` sits (god P5, plan Ruling C6): the DEV tab's second row, `count` equal cards across the screen less its margins,
## CARD_GAP apart, centred on 320 as card_rect() is.
static func hunt_rect(i: int, count: int) -> Rect2:
	var w := floorf((640.0 - BOARD_MARGIN * 2.0 - float(maxi(count - 1, 0)) * CARD_GAP) / float(maxi(count, 1)))
	var total := float(count) * w + float(maxi(count - 1, 0)) * CARD_GAP
	var left := roundf(320.0 - total * 0.5)
	return Rect2(Vector2(left + float(i) * (w + CARD_GAP), DEV_ROW2_TOP), Vector2(w, DEV_ROW2_H))


## The DEV tab's Hunts (god P5): HuntBook's ids in tier order with --dev, else none.
func dev_hunts() -> PackedStringArray:
	return HuntBook.ids() if dev else PackedStringArray()


## A Hunt card's label (god P5, plan Ruling C6): "<title> (Hunt)" when it wraps to the card's room in at most HUNT_LINES lines that each fit,
## else the Hunt's title alone. Measured with UiTheme at SIZE_SMALL; the room is the same for the five cards.
func hunt_label(id: String) -> String:
	var title := String(HuntBook.row(id).get("title", id))
	var room := hunt_rect(0, maxi(dev_hunts().size(), 1)).size.x - 2.0 * HUNT_PAD
	var full := "%s (Hunt)" % title
	var lines := UiTheme.wrap(full, room, UiTheme.SIZE_SMALL)
	if lines.size() > HUNT_LINES:
		return title
	for line in lines:
		if UiTheme.width(line, UiTheme.SIZE_SMALL) > room:
			return title
	return full


## The DEV tab's button (--dev only).
static func dev_rect() -> Rect2:
	return DEV_RECT


## Whether row 1 is paged: the DEV tab with more than DEV_PAGE cards.
func dev_paged() -> bool:
	return dev and tier == DEV_TIER and missions().size() > DEV_PAGE


## Row 1's window as (first card, cards shown): all of them unless paged.
func dev_window() -> Vector2i:
	var n := missions().size()
	if not dev_paged():
		return Vector2i(0, n)
	return Vector2i(clampi(dev_first, 0, n - DEV_PAGE), DEV_PAGE)


## Row 1's card `i`, where it is drawn and hit; Rect2() when it is outside the window.
func row1_rect(i: int) -> Rect2:
	var w := dev_window()
	if i < w.x or i >= w.x + w.y:
		return Rect2()
	return card_rect(i - w.x, w.y)


## Moves the window the least that holds the selected card of row 1 (nothing while the selection is on the Hunts).
func _follow() -> void:
	if not dev_paged():
		dev_first = 0
		return
	if row2:
		return
	dev_first = follow_first(dev_first, selected, missions().size())


## The window start after the selection moved to `sel` among `count` cards: the least movement that holds it.
static func follow_first(first: int, sel: int, count: int) -> int:
	if sel < first:
		first = sel
	elif sel >= first + DEV_PAGE:
		first = sel - DEV_PAGE + 1
	return clampi(first, 0, maxi(count - DEV_PAGE, 0))


## The cards hidden left and right of the window.
func hidden_sides() -> Vector2i:
	if not dev_paged():
		return Vector2i.ZERO
	var w := dev_window()
	return Vector2i(w.x, missions().size() - w.x - w.y)


## The marker "page:-1" or "page:1": its rect, or Rect2() when no card is hidden that way.
func marker_rect(dir: int) -> Rect2:
	var h := hidden_sides()
	if (h.x if dir < 0 else h.y) <= 0:
		return Rect2()
	if dir < 0:
		return Rect2(BOARD_MARGIN, MARK_Y, MARK_W, MARK_H)
	return Rect2(640.0 - BOARD_MARGIN - MARK_W, MARK_Y, MARK_W, MARK_H)


## The open tab's missions, by id.
func missions() -> PackedStringArray:
	return _missions_of(tier)


## Tier `t`'s missions: TierBook's, or on the DEV tab (--dev) the dev-only ones, then (v0.12) each town's but Aldermere's hostable
## missions, `<mission>@<city>`, in tier order.
func _missions_of(t: int) -> PackedStringArray:
	if t == DEV_TIER:
		var out := PackedStringArray()
		if dev:
			for m in MissionBook.dev_missions():
				out.append(m.id)
			for city: StringName in City.ids():
				if city != &"aldermere":
					out.append_array(MissionBook.town_missions(city))
			# The rites come after the towns' missions, so a slice of the list that stops at the towns is unchanged (god P3, Ruling P3-7).
			for m in MissionBook.rite_missions():
				out.append(m.id)
		return out
	return TierBook.missions(t)


## The tab a mission is on: its tier, DEV_TIER for a dev one or a Hunt (--dev), or 0.
func _tier_of(id: String) -> int:
	if dev and (_missions_of(DEV_TIER).has(id) or dev_hunts().has(id)):
		return DEV_TIER
	return TierBook.tier_of(id)


## The tab a mission is on (god P5): `_tier_of()`, public; DEV_TIER for a Hunt id with --dev.
func tab_of(id: String) -> int:
	return _tier_of(id)


## Whether tab `t` is open (god P1, ruling C3): the five tiers always, the DEV tab with --dev.
func _is_open(t: int) -> bool:
	return dev if t == DEV_TIER else t >= 1 and t <= TierBook.NAMES.size()


## The open tier's rule while it is locked (v0.11 M1: "Clear 3 Omen missions"); always "" now that no tier is locked (god P1, C3).
func lock_line() -> String:
	return ""


## The header's line (god P1, spec §3): TEST_HEADER. It was the night to come and the believers (v0.11 M1); the test mode banks neither.
func header_text() -> String:
	return TEST_HEADER


## A card's best, part by part (spec §3.1, §3.5; v0.11 M2, Task 8): "Not yet cleared", or "Cleared" with its fastest clear and most
## wishes when it has them.
func best_parts(id: String) -> PackedStringArray:
	var s := _state()
	if not s.cleared.has(id):
		return PackedStringArray(["Not yet cleared"])
	var parts := PackedStringArray(["Cleared"])
	if s.fastest.has(id):
		parts.append("best %s" % UiTheme.clock(float(s.fastest[id])))
	if int(s.most_wishes.get(id, 0)) > 0:
		parts.append("wishes %d" % int(s.most_wishes[id]))
	return parts


## A card's best (spec §3.1, §3.5): its parts, two spaces apart.
func best_line(id: String) -> String:
	return "  ".join(best_parts(id))


## A card's brief wrapped to `room`, line by line (v0.11 M2: Whisper's five cards are 115 px wide).
func brief_lines(id: String, room: float, size := UiTheme.SIZE_BODY) -> PackedStringArray:
	var out := PackedStringArray()
	var def: MissionDef = _defs.get(id)
	if def != null and MissionBook.split_city(id)[1] == &"" and not RiteBook.has(id) and not HuntBook.has(id):  # a rite's card, like a town's, has no brief (god P3)
		for brief in def.brief:
			out.append_array(UiTheme.wrap(brief, room, size))
	return out


## The Civilization Traits a Tier 3+ card's night will carry (Civilization Traits §6.1): the same TraitBook.draw() the night makes, fed the
## night's seed (Descent.seed_for) and the board def's tier, tags and town. None below Tier 3, on a town's, rite's or Hunt's card, or
## on the DEV tab. Cached per night and card (the draw is cheap, a card is drawn every redraw).
func trait_defs(id: String) -> Array[TraitDef]:
	var night := _state().night
	var key := "%d|%s" % [night, id]
	if _trait_cache.has(key):
		return _trait_cache[key]
	var out: Array[TraitDef] = []
	var def: MissionDef = _defs.get(id)
	if def != null and tier != DEV_TIER and MissionBook.split_city(id)[1] == &"" and not RiteBook.has(id) and not HuntBook.has(id):
		out = TraitBook.draw(Descent.seed_for(night, id), maxi(def.tier, 1), def.mission_tags, City.by_id(def.city))
	_trait_cache[key] = out
	return out


## The wish each of a Tier 3+ card's traits will hear first (Trait Wishes), in trait order: the same WishBook.trait_pick() the night makes,
## from the night's seed, the trait's salted seed and the mission's tags; a trait whose pool the tags empty adds none. Cached like
## trait_defs(). The night itself may fall back to another of the trait's wishes when the town cannot give this one (its plate says so).
func trait_wish_defs(id: String) -> Array[WishDef]:
	var night := _state().night
	var key := "%d|%s" % [night, id]
	if _wish_cache.has(key):
		return _wish_cache[key]
	var out: Array[WishDef] = []
	var def: MissionDef = _defs.get(id)
	if def != null:
		var seed := Descent.seed_for(night, id)
		for tr in trait_defs(id):
			var w := WishBook.trait_pick(tr.id, Descent.trait_seed(seed, tr.id), def.mission_tags)
			if w != null:
				out.append(w)
	_wish_cache[key] = out
	return out


## The selected card's wish row, "Wish: A", two traits "Wish: A · Wish: B"; "" below Tier 3.
func trait_wish_row(id: String) -> String:
	var parts := PackedStringArray()
	for w in trait_wish_defs(id):
		parts.append(WISH_PREFIX + w.text)
	return " · ".join(parts)


## The ordinary wishes a card's night will hear (Shared Wish Pool §9): the same WishPool draw the night makes, from the night's seed, the
## card's powers (the mission's allowed set: the night's own loadout can only narrow it, and the plate says when the town fell back), the
## town's caps and the shadows of the traits' first picks, as many as the tier hears less its traits. Any tier; empty on the DEV tab and
## on a town's, rite's or Hunt's card. Cached per night and card like trait_wish_defs().
func pool_wish_defs(id: String) -> Array[WishDef]:
	var night := _state().night
	var key := "%d|%s" % [night, id]
	if _pool_wish_cache.has(key):
		return _pool_wish_cache[key]
	var out: Array[WishDef] = []
	var def: MissionDef = _defs.get(id)
	if def != null and def.tier >= 1 and tier != DEV_TIER and MissionBook.split_city(id)[1] == &"" and not RiteBook.has(id) and not HuntBook.has(id):
		var skip := PackedStringArray()
		for w in trait_wish_defs(id):
			skip.append_array(w.shadows)
		var caps := WishPool.caps(id, def, City.by_id(def.city))
		out = WishPool.pick(WishPool.ranked(Descent.seed_for(night, id), def.tier, def.mission_tags, def.powers(), caps, skip, id, god_type),
				maxi(TierBook.wishes(def.tier) - trait_defs(id).size(), 0))
	_pool_wish_cache[key] = out
	return out


## A card's wish row. Tier 1-2: "Wishes: Title (Type) · Title (Type)". Tier 3-5: the ordinary picks, then the trait picks, in one row,
## "Wishes: A (Type) · B (Type) · Wish: C" (each wish's own words, the wisher's prayer); with `types` false the ordinary picks lose their type, with `trait_prefix` false the trait
## picks lose their "Wish: " (one "Wishes:" leads the row). "" with none.
func pool_wish_row(id: String, types := true, trait_prefix := true) -> String:
	var parts := PackedStringArray()
	for d in pool_wish_defs(id):
		parts.append("%s (%s)" % [d.text, d.type_name()] if types else d.text)
	var traits := PackedStringArray()
	for w in trait_wish_defs(id):
		traits.append(WISH_PREFIX + w.text if trait_prefix else w.text)
	if parts.is_empty() and traits.is_empty():
		return ""
	if traits.is_empty():
		return MISSION_WISH_PREFIX + " · ".join(parts)
	if parts.is_empty():
		return (" · ".join(traits) if trait_prefix else MISSION_WISH_PREFIX + " · ".join(traits))
	return MISSION_WISH_PREFIX + " · ".join(parts) + " · " + " · ".join(traits)


## The selected card's block under the cards: its trait detail rows, then the wish row, as [text, colour], each wrapped to the board's
## width. At most TRAIT_BLOCK_ROWS (Q2): the row's types are dropped when the block would pass it.
func trait_block(id: String) -> Array[Array]:
	return _block(id)[0]


## How far trait_block() fell back (0 none, 1 types dropped, 2 and the trait prefix, 3 and the details cut to names).
func block_level(id: String) -> int:
	return _block(id)[1]


func _block(id: String) -> Array:
	var out: Array[Array] = []
	var details := trait_detail_rows(id)
	var width := 640.0 - BOARD_MARGIN * 2.0
	var row := pool_wish_row(id)
	var lines := UiTheme.wrap(row, width, UiTheme.SIZE_SMALL) if row != "" else PackedStringArray()
	var level := 0
	if details.size() + lines.size() > TRAIT_BLOCK_ROWS and row != "":
		level = 1
		lines = UiTheme.wrap(pool_wish_row(id, false), width, UiTheme.SIZE_SMALL)
		if details.size() + lines.size() > TRAIT_BLOCK_ROWS:
			level = 2
			lines = UiTheme.wrap(pool_wish_row(id, false, false), width, UiTheme.SIZE_SMALL)
		if details.size() + lines.size() > TRAIT_BLOCK_ROWS:
			level = 3
			details = UiTheme.wrap(trait_line(id), width, UiTheme.SIZE_SMALL)  # last: the traits' names alone
	for line in details:
		out.append([line, UiTheme.COL_TEXT])
	for line in lines:
		out.append([line, Wish.COLOR])
	return [out, level]


## Where the block's first baseline sits: TRAIT_DETAIL_Y under the hint, or, when the block takes all of TRAIT_BLOCK_ROWS, TRAIT_HINT_Y
## and no hint is drawn.
func trait_block_top(rows: int) -> float:
	if rows >= TRAIT_BLOCK_ROWS:
		return TRAIT_HINT_Y - TRAIT_FULL_LIFT  # a full block is lifted so its last row's descender stays on the 360 canvas (SP-11)
	return TRAIT_HINT_Y if rows > 2 else TRAIT_DETAIL_Y


## The lowest pixel the block's last row can reach: its baseline, the font's descender and the text's 1 px shadow.
func trait_block_bottom(rows: int) -> float:
	var f := UiTheme.font_for(UiTheme.SIZE_SMALL)
	return trait_block_top(rows) + UiTheme.LINE_SMALL * float(rows - 1) + ceilf(f.get_descent(UiTheme.px(UiTheme.SIZE_SMALL))) + 1.0


## A card's traits by name, " · " between ("Festival Night · Thunderstorm"); "" with none (Tier 1-2).
func trait_line(id: String) -> String:
	var names := PackedStringArray()
	for d in trait_defs(id):
		names.append(d.name)
	return " · ".join(names)


## One "<name>: <gain> / <cost>" line a trait, for the selected card's detail under the hint.
func trait_details(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for d in trait_defs(id):
		out.append("%s: %s / %s" % [d.name, d.gain, d.cost])
	return out


## The trait line wrapped to a card's `room`, small type.
func trait_rows(id: String, room: float) -> PackedStringArray:
	var line := trait_line(id)
	return UiTheme.wrap(line, room, UiTheme.SIZE_SMALL) if line != "" else PackedStringArray()


## The selected card's detail lines wrapped to the board's width, drawn under the hint (TRAIT_DETAIL_Y).
func trait_detail_rows(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in trait_details(id):
		out.append_array(UiTheme.wrap(line, 640.0 - BOARD_MARGIN * 2.0, UiTheme.SIZE_SMALL))
	return out


## A card's best wrapped to `room` (v0.11 M2: Whisper's five cards are 115 px wide), between its parts and never inside one, so
## "best 3:12" stays whole and the two spaces between parts survive on a line. A part wider than `room` wraps by its words.
func best_lines(id: String, room: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for part in best_parts(id):
		if UiTheme.width(part, UiTheme.SIZE_SMALL) > room:
			if line != "":
				lines.append(line)
				line = ""
			lines.append_array(UiTheme.wrap(part, room, UiTheme.SIZE_SMALL))
			continue
		var tried := part if line == "" else line + "  " + part
		if line != "" and UiTheme.width(tried, UiTheme.SIZE_SMALL) > room:
			lines.append(line)
			line = part
		else:
			line = tried
	if line != "":
		lines.append(line)
	return lines


## The most lines any card of the open tab's best takes (v0.11 M2, Task 8). Every card's rule is lifted by this many, so the rules
## of a row sit level, a short best on one card and a long one beside it.
func best_rows() -> int:
	var ids := missions()
	var room := card_rect(0, dev_window().y).size.x - PAD * 2.0
	var rows := 1
	for id in ids:
		rows = maxi(rows, best_lines(id, room).size())
	return rows


## The y of the rule above a card's best, when `rows` lines of it sit under it (v0.11 M2, Task 8).
static func rule_y(r: Rect2, rows: int) -> float:
	return r.end.y - PAD - UiTheme.LINE_SMALL * float(rows) - 6.0


## The lines under a card's name, each drawn small and upper-case (v0.12, D21): a town mission's town, then its type; any other card's
## type, or "Dev sandbox" on the DEV tab.
func kind_lines(id: String) -> PackedStringArray:
	var parts := MissionBook.split_city(id)
	if parts[1] != &"":
		return PackedStringArray([String(parts[1]).to_upper(), TierBook.type_of(parts[0]).to_upper()])
	if RiteBook.has(id):
		return PackedStringArray(["RITE"])
	if HuntBook.has(id):
		return PackedStringArray(["HUNT"])  # (a Hunt's compact card draws its label only; the kind is for the line a test reads, god P5)
	return PackedStringArray([("Dev sandbox" if tier == DEV_TIER else TierBook.type_of(id)).to_upper()])


## A card's title: the mission's name, "<name> (rite)" for an Awaken rite (god P3, MS §1 R6), and hunt_label() for a Hunt (god P5).
func card_title(id: String) -> String:
	if HuntBook.has(id):
		return hunt_label(id)
	var def: MissionDef = _defs.get(id)
	if def == null:
		return id
	return "%s (rite)" % def.name if RiteBook.has(id) else def.name


## The y of the first line of a card's brief (v0.11 M2, Task 8): under its name, however many lines that wraps to, and its type.
func brief_top(id: String, r: Rect2) -> float:
	var names := UiTheme.wrap(card_title(id), title_room(id, r), title_size(id, r)).size()
	return r.position.y + PAD + 14.0 + (UiTheme.LINE_BODY + 3.0) * float(names) + UiTheme.LINE_SMALL * float(kind_rows(id, r).size()) + 8.0


## A card's name size: the same on every card of the open tab (a row of mixed type reads as a mistake). SIZE_BIG, or SIZE_BODY, or SIZE_SMALL when a
## word of some card's name is wider than its room at the larger one ("Collector" on the DEV tab's seven 78 px cards ran out of its frame).
func title_size(id: String, r: Rect2) -> int:
	var size := _name_size(id, r)
	for other in missions():
		size = mini(size, _name_size(other, r))
	return size


func _name_size(id: String, r: Rect2) -> int:
	var room := title_room(id, r)
	var title := card_title(id)
	for size in [UiTheme.SIZE_BIG, UiTheme.SIZE_BODY]:
		var fits := true
		for line in UiTheme.wrap(title, room, size):
			if UiTheme.width(line, size) > room:
				fits = false
		if fits:
			return size
	return UiTheme.SIZE_SMALL


## The room for a card's name: the card less its padding, and less the tick's 12 once the mission is cleared (an uncleared card has no tick).
func title_room(id: String, r: Rect2) -> float:
	return r.size.x - PAD * 2.0 - (12.0 if _state().cleared.has(id) else 0.0)


## kind_lines() wrapped to the card's room, so "DEV SANDBOX" breaks into two rows on a narrow card instead of running out of its frame.
func kind_rows(id: String, r: Rect2) -> PackedStringArray:
	var out := PackedStringArray()
	for line in kind_lines(id):
		out.append_array(UiTheme.wrap(line, r.size.x - PAD * 2.0, UiTheme.SIZE_SMALL))
	return out


## Where a card's brief ends (v0.11 M2, Task 8): its last line's baseline and a few pixels of descender.
func brief_bottom(id: String, r: Rect2) -> float:
	var room := r.size.x - PAD * 2.0
	return brief_top(id, r) + brief_step(r) * float(maxi(brief_lines(id, room, brief_size(r)).size() - 1, 0)) + 3.0


## The brief's size on a card `r`: SIZE_BODY, or SIZE_SMALL on a card under 100 px wide (the DEV tab's seven), where 13 u wraps one or two words a line
## and the sandbox's brief ran through the rule.
static func brief_size(r: Rect2) -> int:
	return UiTheme.SIZE_BODY if r.size.x >= 100.0 else UiTheme.SIZE_SMALL


static func brief_step(r: Rect2) -> float:
	return UiTheme.LINE_BODY if brief_size(r) == UiTheme.SIZE_BODY else UiTheme.LINE_SMALL


## Opens tier `t`'s tab -- locked or not: a locked one shows its rule -- on its first card.
func open_tab(t: int) -> void:
	t = DEV_TIER if dev and t == DEV_TIER else clampi(t, 1, TierBook.NAMES.size())
	if t == tier:
		return
	tier = t
	selected = 0
	row2 = false
	dev_first = 0
	UiSound.play(&"ui_click")
	_redraw()


## Picks a mission by id, as a click on its card would (the FLOW test, --show): its tier's tab opens, and the mission is
## picked only when that tier is open.
func choose(id: String) -> void:
	var t := _tier_of(id)
	if t == 0:
		push_warning("KAK has no board mission called " + id)
		return
	tier = t
	row2 = dev_hunts().has(id)
	selected = maxi((dev_hunts() if row2 else _missions_of(t)).find(id), 0)
	_follow()
	if _is_open(t):
		_pick()
	else:
		_redraw()


## What is under a point: "endless" (--dev only), "tab:<tier>", "card:<i>" (the open tier's), "hunt:<i>" (the DEV tab's second row), or "".
func hit(point: Vector2) -> String:
	if dev and ENDLESS_RECT.has_point(point):
		return "endless"
	if dev and DEV_RECT.has_point(point):
		return "tab:%d" % DEV_TIER
	for i in TierBook.NAMES.size():
		if tab_rect(i).has_point(point):
			return "tab:%d" % (i + 1)
	for dir in [-1, 1]:
		if marker_rect(dir).has_point(point):
			return "page:%d" % dir
	var ids := missions()
	for i in ids.size():
		if row1_rect(i).has_point(point):
			return "card:%d" % i
	if dev and tier == DEV_TIER:
		var hunts := dev_hunts()
		for i in hunts.size():
			if hunt_rect(i, hunts.size()).has_point(point):
				return "hunt:%d" % i
	return ""


func _pick() -> void:
	if not _is_open(tier) or _row().is_empty():
		return
	chosen = _row()[selected]
	UiSound.play(&"ui_manifest")
	_redraw()
	action.emit("pick")


## The row the selection is on (god P5): the DEV tab's Hunts, or the open tab's missions.
func _row() -> PackedStringArray:
	return dev_hunts() if row2 and tier == DEV_TIER else missions()


func _select(i: int) -> void:
	var ids := _row()
	if ids.is_empty():
		return
	i = posmod(i, ids.size())
	if i != selected:
		selected = i
		_follow()
		UiSound.play(&"ui_hover")
		_redraw()


## Down or Up on the DEV tab (god P5): the selection crosses to the other row, on the card nearest by x. Elsewhere, nothing.
func _cross_rows(to_hunts: bool) -> void:
	if not dev or tier != DEV_TIER or row2 == to_hunts or dev_hunts().is_empty() or missions().is_empty():
		return
	var from := _row().size()
	var here := (hunt_rect(selected, from) if row2 else row1_rect(selected)).get_center().x
	var ids := dev_hunts() if to_hunts else missions()
	var best := 0
	var gap := INF
	for i in ids.size():
		var r := hunt_rect(i, ids.size()) if to_hunts else row1_rect(i)
		if r.size == Vector2.ZERO:
			continue
		var at := r.get_center().x
		if absf(at - here) < gap:
			gap = absf(at - here)
			best = i
	row2 = to_hunts
	selected = best
	_follow()
	UiSound.play(&"ui_hover")
	_redraw()


func _redraw() -> void:
	if _ui != null:
		_ui.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key == KEY_ESCAPE:
			UiSound.play(&"ui_click")
			action.emit("back")
		elif key == KEY_D and dev:
			open_tab(DEV_TIER)
		elif key == KEY_DOWN:
			_cross_rows(true)
		elif key == KEY_UP:
			_cross_rows(false)
		elif key == KEY_LEFT:
			_select(selected - 1)
		elif key == KEY_RIGHT:
			_select(selected + 1)
		elif key == KEY_TAB:
			open_tab(posmod(tier - 1 + (-1 if event.shift_pressed else 1), TierBook.NAMES.size()) + 1)
		elif key >= KEY_1 and key <= KEY_5:
			open_tab(key - KEY_1 + 1)
		elif key in [KEY_ENTER, KEY_KP_ENTER]:
			_pick()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := hit(event.position)
		if h != _hover:
			_hover = h
			if h.begins_with("card:"):
				_cross_rows(false)
				_select(int(h.substr(5)))
			elif h.begins_with("hunt:"):
				_cross_rows(true)
				_select(int(h.substr(5)))
			_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click(event.position)


## A left click at a screen point: ENDLESS (--dev) opens Endless Night, a tab opens, a card (or a Hunt's) is picked.
func click(point: Vector2) -> void:
	var h := hit(point)
	if h == "endless":
		UiSound.play(&"ui_click")
		action.emit("endless")
	elif h.begins_with("tab:"):
		open_tab(int(h.substr(4)))
	elif h.begins_with("page:"):
		var dir := int(h.substr(5))
		var w := dev_window()
		dev_first = clampi(w.x + dir * DEV_PAGE, 0, missions().size() - DEV_PAGE)
		row2 = false
		selected = dev_first if dir > 0 else dev_first + DEV_PAGE - 1
		_follow()
		UiSound.play(&"ui_hover")
		_redraw()
	elif h.begins_with("card:"):
		row2 = false
		selected = int(h.substr(5))
		_pick()
	elif h.begins_with("hunt:"):
		row2 = true
		selected = int(h.substr(5))
		_pick()


func _draw_ui() -> void:
	_ui.draw_rect(UiScale.backdrop(_ui), Color(0.03, 0.03, 0.05, 1.0))
	UiTheme.text(_ui, Vector2(8, 18), "THE TIERS", UiTheme.SIZE_BIG, UiTheme.COL_GOLD)
	var head := header_text()
	UiTheme.text(_ui, Vector2(632.0 - UiTheme.width(head, UiTheme.SIZE_SMALL), 16.0), head, UiTheme.SIZE_SMALL, UiTheme.COL_GOLD)
	for i in TierBook.NAMES.size():
		_draw_tab(i)
	if dev:
		_draw_dev_tab()
		_draw_endless_button()
	if _is_open(tier):
		var ids := missions()
		var rows := best_rows()
		for i in ids.size():
			var r := row1_rect(i)
			if r.size != Vector2.ZERO:
				_draw_card(r, ids[i], i == selected and not row2, rows)
		var hid := hidden_sides()
		if hid.x > 0:
			UiTheme.text(_ui, Vector2(BOARD_MARGIN, MARK_Y + MARK_H - 1.0), "< %d" % hid.x, UiTheme.SIZE_SMALL, UiTheme.COL_GOLD)
		if hid.y > 0:
			var label := "%d >" % hid.y
			UiTheme.text(_ui, Vector2(640.0 - BOARD_MARGIN - UiTheme.width(label, UiTheme.SIZE_SMALL), MARK_Y + MARK_H - 1.0), label, UiTheme.SIZE_SMALL, UiTheme.COL_GOLD)
		if dev and tier == DEV_TIER:
			var hunts := dev_hunts()
			for i in hunts.size():
				_draw_hunt_card(hunt_rect(i, hunts.size()), hunts[i], i == selected and row2)
	var hint_y := DEV_HINT_Y if dev and tier == DEV_TIER else (TRAIT_HINT_Y if tier >= TraitBook.TIER else 322.0)
	var block: Array[Array] = []
	if _is_open(tier) and not row2 and selected >= 0 and selected < missions().size():
		block = trait_block(missions()[selected])
	var hint := hint_text()
	if block.size() <= 2:  # a full block (Tier 4-5) takes the hint's row
		UiTheme.text(_ui, Vector2(roundf(320.0 - UiTheme.width(hint, UiTheme.SIZE_SMALL) * 0.5), hint_y), hint,
			UiTheme.SIZE_SMALL, UiTheme.COL_DIM)
	for i in block.size():
		UiTheme.text(_ui, Vector2(BOARD_MARGIN, trait_block_top(block.size()) + UiTheme.LINE_SMALL * float(i)), String(block[i][0]),
			UiTheme.SIZE_SMALL, block[i][1])


## One compact Hunt card on the DEV tab's second row (god P5): its label (hunt_label()) in small gold type, centred, one or two lines.
func _draw_hunt_card(r: Rect2, id: String, on: bool) -> void:
	_ui.draw_rect(r, Color(0.1, 0.09, 0.07, 0.9) if on else UiTheme.COL_PANEL)
	UiTheme.frame(_ui, r, on)
	var room := r.size.x - 2.0 * HUNT_PAD
	var lines := UiTheme.wrap(hunt_label(id), room, UiTheme.SIZE_SMALL)
	var top := r.position.y + roundf((r.size.y - UiTheme.LINE_SMALL * float(lines.size())) * 0.5) + UiTheme.LINE_SMALL - 3.0
	for k in lines.size():
		UiTheme.text(_ui, Vector2(roundf(r.get_center().x - UiTheme.width(lines[k], UiTheme.SIZE_SMALL) * 0.5), top + UiTheme.LINE_SMALL * float(k)),
			lines[k], UiTheme.SIZE_SMALL, UiTheme.COL_GOLD if on else UiTheme.COL_GOLD_MID)


## The hint under the cards: HINT_DEV on the DEV tab with its Hunt row, else HINT.
func hint_text() -> String:
	return HINT_DEV if dev and tier == DEV_TIER and not dev_hunts().is_empty() else HINT


## The DEV tab's button (--dev): gold-framed while open.
func _draw_dev_tab() -> void:
	var open := tier == DEV_TIER
	_ui.draw_rect(DEV_RECT, Color(0.12, 0.1, 0.05, 0.95) if open else (Color(0.1, 0.09, 0.07, 0.9)
		if _hover == "tab:%d" % DEV_TIER else UiTheme.COL_PANEL))
	UiTheme.frame(_ui, DEV_RECT, open)
	UiTheme.text(_ui, Vector2(roundf(DEV_RECT.get_center().x - UiTheme.width("DEV", UiTheme.SIZE_SMALL) * 0.5),
		DEV_RECT.end.y - 6.0), "DEV", UiTheme.SIZE_SMALL, UiTheme.COL_GOLD if open else UiTheme.COL_TEXT)


## The ENDLESS button (--dev, god P1): lit while the mouse is over it.
func _draw_endless_button() -> void:
	var lit := _hover == "endless"
	_ui.draw_rect(ENDLESS_RECT, Color(0.12, 0.1, 0.05, 0.95) if lit else UiTheme.COL_PANEL)
	UiTheme.frame(_ui, ENDLESS_RECT, lit)
	UiTheme.text(_ui, Vector2(roundf(ENDLESS_RECT.get_center().x - UiTheme.width("ENDLESS", UiTheme.SIZE_SMALL) * 0.5),
		ENDLESS_RECT.end.y - 6.0), "ENDLESS", UiTheme.SIZE_SMALL, UiTheme.COL_GOLD if lit else UiTheme.COL_TEXT)


## Tab `i`: "WHISPER", gold-framed while open. No tier is locked, so none is dim or carries a padlock (god P1, C3).
func _draw_tab(i: int) -> void:
	var r := tab_rect(i)
	var open := i + 1 == tier
	_ui.draw_rect(r, Color(0.12, 0.1, 0.05, 0.95) if open else (Color(0.1, 0.09, 0.07, 0.9) if _hover == "tab:%d" % (i + 1)
		else UiTheme.COL_PANEL))
	UiTheme.frame(_ui, r, open)
	# No digit in the label: the pixel font's 5 reads as an S ("S ASCENDANCE"); the keys 1-5 are in the hint.
	var label := TierBook.tier_name(i + 1).to_upper()
	UiTheme.text(_ui, Vector2(r.position.x + 5.0, r.end.y - 5.0), label, UiTheme.SIZE_SMALL,
		UiTheme.COL_GOLD if open else UiTheme.COL_TEXT)


## One card, top to bottom: its name and a tick once cleared, its type, its brief, then under a rule its best. `rows` is the most
## lines any card of the row has for its best (v0.11 M2, Task 8), so the rules sit level.
func _draw_card(r: Rect2, id: String, on: bool, rows: int) -> void:
	var def: MissionDef = _defs.get(id)
	_ui.draw_rect(r, Color(0.1, 0.09, 0.07, 0.9) if on else UiTheme.COL_PANEL)
	UiTheme.frame(_ui, r, on)
	var x := r.position.x + PAD
	var room := r.size.x - PAD * 2.0
	var text_col := UiTheme.COL_TEXT if on else UiTheme.COL_DIM
	var y := r.position.y + PAD + 14.0
	var name_size := title_size(id, r)
	for line in UiTheme.wrap(card_title(id), title_room(id, r), name_size):
		UiTheme.text(_ui, Vector2(x, y), line, name_size, UiTheme.COL_GOLD if on else UiTheme.COL_GOLD_MID)
		y += UiTheme.LINE_BODY + 3.0
	if _state().cleared.has(id):
		UiTheme.mark(_ui, Vector2(r.end.x - PAD - 7.0, r.position.y + PAD + 2.0), true)
	var town: bool = MissionBook.split_city(id)[1] != &""
	var kinds := kind_rows(id, r)
	for i in kinds.size():
		# A town mission's town is gold on every card (v0.12); the type follows the card's own colour.
		UiTheme.text(_ui, Vector2(x, y + UiTheme.LINE_SMALL * float(i)), kinds[i], UiTheme.SIZE_SMALL,
			UiTheme.COL_GOLD if on or (town and i == 0) else UiTheme.COL_DIM)
	y = brief_top(id, r)
	for line in brief_lines(id, room, brief_size(r)):
		UiTheme.text(_ui, Vector2(x, y), line, brief_size(r), text_col)
		y += brief_step(r)
	var best := best_lines(id, room)
	var rule := rule_y(r, maxi(rows, best.size()))
	_ui.draw_line(Vector2(x, rule), Vector2(r.end.x - PAD, rule), UiTheme.COL_GOLD_DARK, 1.0)
	for i in best.size():
		UiTheme.text(_ui, Vector2(x, rule + 4.0 + UiTheme.LINE_SMALL * float(i + 1)), best[i], UiTheme.SIZE_SMALL,
			UiTheme.COL_GOLD if on else UiTheme.COL_DIM)
	# The night's Civilization Traits (§6.1) under the card, outside its frame: the card's own height rules (a wide best, a long brief) leave
	# no room for a line inside it.
	var traits := trait_rows(id, room)
	for i in traits.size():
		UiTheme.text(_ui, Vector2(x, r.end.y + TRAIT_BAND_Y + UiTheme.LINE_SMALL * float(i)), traits[i], UiTheme.SIZE_SMALL,
			UiTheme.COL_GOLD if on else UiTheme.COL_GOLD_MID)

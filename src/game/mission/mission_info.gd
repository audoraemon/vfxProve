class_name MissionInfo
extends RefCounted
## The mission info book (Mission Info Panel, spec 2/4): per mission, a short purpose and 3-6 picture cards (title, text, spot), written
## in verbs only (no power names or keys; test_mission_info enforces it). Data and logic only; the panel draws it. A mission with no entry
## falls back to its brief and its intro tour's stops (panel_for), so the panel never opens empty.

## Book limits (Global Constraints).
const MIN_CARDS := 3
const MAX_CARDS := 6
const TITLE_MAX := 24
const TEXT_MAX := 120
const PURPOSE_MAX := 200

## The ids the book is meant to cover (Tasks 3-4 fill them).
const IDS := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "three_omens", "feud", "mask", "usurper", "trial"]

## The entries, by mission id: {"purpose": String, "cards": [{"title", "text", "spot"}]}. Empty until Tasks 3-4.
const BOOK := {}

## Test hook: entries a test injects (they win over BOOK); clear with `extra.clear()`.
static var extra := {}


## The book's entry for a mission, {} when it has none.
static func entry(id: String) -> Dictionary:
	if extra.has(id):
		return extra[id]
	if BOOK.has(id):
		return BOOK[id]
	return {}


## Every id that has an entry (the book's, then injected ones).
static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for k in BOOK:
		out.append(String(k))
	for k in extra:
		if not out.has(String(k)):
			out.append(String(k))
	return out


## What the panel shows for this night: {"name", "purpose", "goal", "lose", "cards", "fallback"}. The book's entry; else the brief and
## the intro tour's stops (spot "@x,y", no title); else the header alone.
static func panel_for(rules: Rules) -> Dictionary:
	var out := {"name": "", "purpose": "", "goal": "", "lose": "", "cards": [], "fallback": false}
	if rules == null or rules.mission == null:
		return out
	var def: MissionDef = rules.mission
	out["name"] = def.name
	out["goal"] = def.goal
	out["lose"] = def.lose
	var e := entry(def.id)
	if not e.is_empty():
		out["purpose"] = String(e.get("purpose", ""))
		var cards: Array = []
		for c: Dictionary in e.get("cards", []):
			cards.append({"title": String(c.get("title", "")), "text": String(c.get("text", "")), "spot": String(c.get("spot", ""))})
		out["cards"] = cards
		return out
	out["fallback"] = true
	out["purpose"] = " ".join(def.brief)
	var cards: Array = []
	if rules.director != null:
		for stop: Array in rules.director.tour():
			var at: Vector2 = stop[0]
			cards.append({"title": "", "text": String(stop[1]), "spot": "@%s,%s" % [at.x, at.y]})
	out["cards"] = cards
	return out

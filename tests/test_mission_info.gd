extends RefCounted
## The mission info book (Mission Info Panel, Task 1): the book's shape and its verbs-only rule, the fallback from the intro tour, the
## default spot, and the HUD's last why-not.

const Kit := preload("res://tests/test_tier2_groundwork.gd")


## A director that sits in the phase a test sets, and shows a tour.
class PhaseStub extends MissionDirector:
	var phase := ""
	var stops: Array = []

	func hint_phase() -> String:
		return phase

	func tour() -> Array:
		return stops


static func run(t) -> void:
	MissionInfo.extra.clear()
	_book_shapes(t)
	_book_no_powers(t)
	_fallback_from_tour(t)
	_fallback_header_only(t)
	_default_spot(t)
	_last_why_not(t)
	MissionInfo.extra.clear()
	Hud.reset_session()
	UiScale.clear_test_area()


## Every entry present has 3-6 cards and the length limits; the ids are the Global Constraints' list (absent ones are fine for now).
static func _book_shapes(t) -> void:
	for id in MissionInfo.ids():
		t.check(MissionInfo.IDS.has(id), "%s is an id the book may hold" % id)
		var e := MissionInfo.entry(id)
		t.check(not e.is_empty() and String(e.get("purpose", "")).length() <= MissionInfo.PURPOSE_MAX, "%s: purpose within %d" % [id, MissionInfo.PURPOSE_MAX])
		var cards: Array = e.get("cards", [])
		t.check(cards.size() >= MissionInfo.MIN_CARDS and cards.size() <= MissionInfo.MAX_CARDS, "%s: 3-6 cards (%d)" % [id, cards.size()])
		for c: Dictionary in cards:
			t.check(String(c.title).length() <= MissionInfo.TITLE_MAX, "%s: title within %d (%s)" % [id, MissionInfo.TITLE_MAX, c.title])
			t.check(String(c.text).length() <= MissionInfo.TEXT_MAX, "%s: text within %d (%s)" % [id, MissionInfo.TEXT_MAX, c.text])
	MissionInfo.extra["__long"] = {"purpose": "x", "cards": []}
	t.check(MissionInfo.ids().has("__long") and MissionInfo.entry("__long").cards.size() == 0, "the test hook injects an entry")
	MissionInfo.extra.clear()
	t.check(MissionInfo.entry("nope").is_empty(), "an unknown id has no entry")


## A power's name or key as a whole word, case-insensitively, in any text the book shows.
static func _names_power(text: String) -> String:
	for p: Dictionary in PowerBook.POWERS:
		for word in [String(p.get("key", "")), String(p.get("name", ""))]:
			if word == "":
				continue
			var re := RegEx.create_from_string("(?i)\\b" + word + "\\b")
			if re.search(text) != null:
				return word
	return ""


static func _book_no_powers(t) -> void:
	t.check(_names_power("Smite the guard with a bolt") == "smite", "the checker catches a power's key")
	t.check(_names_power("cast SILENT DOOM here") != "", "and a power in any case")
	t.check(_names_power("Walk the poor to the well") == "", "and passes plain verbs")
	t.check(_names_power("Embers glow") == "", "a longer word is not a power")
	var all := PackedStringArray()
	for id in MissionInfo.ids():
		var e := MissionInfo.entry(id)
		var bad := _names_power(String(e.get("purpose", "")))
		t.check(bad == "", "%s: purpose names no power (%s)" % [id, bad])
		for c: Dictionary in e.get("cards", []):
			bad = _names_power(String(c.title) + " " + String(c.text))
			t.check(bad == "", "%s: card names no power (%s)" % [id, bad])
	# Seeded: a bad entry is caught by the same sweep.
	MissionInfo.extra["__bad"] = {"purpose": "Burn it.", "cards": [{"title": "Strike", "text": "Cast Smite at the gate.", "spot": ""}]}
	var caught := false
	for id in MissionInfo.ids():
		for c: Dictionary in MissionInfo.entry(id).get("cards", []):
			if _names_power(String(c.title) + " " + String(c.text)) != "":
				caught = true
	t.check(caught, "a seeded entry naming a power is caught")
	MissionInfo.extra.clear()


static func _fallback_from_tour(t) -> void:
	var stub := PhaseStub.new()
	stub.stops = [[Vector2(3.5, -2.0), "The well."], [Vector2(-1.0, 4.0), "The gate."]]
	var s := Kit.world(MissionBook.lost_lamb(), stub)
	var p := MissionInfo.panel_for(s.rules)
	t.check(bool(p.fallback), "no entry: the fallback")
	t.check(p.cards.size() == 2, "a 2-stop tour gives 2 cards (%d)" % p.cards.size())
	t.check(p.cards[0].spot == "@3.5,-2.0" and p.cards[1].spot == "@-1.0,4.0" and p.cards[0].text == "The well." and p.cards[0].title == "", "cards carry @x,y spots and captions (%s)" % [p.cards])
	var def: MissionDef = s.rules.mission
	t.check(p.name == def.name and p.goal == def.goal and p.lose == def.lose and p.purpose == " ".join(def.brief), "header from MissionDef")
	# A spot the card names resolves through the director.
	t.check(stub.info_spot(p.cards[0].spot).get("at") == Vector2(3.5, -2.0), "the card's spot resolves")
	# An entry wins over the fallback.
	MissionInfo.extra[def.id] = {"purpose": "Lead the lamb.", "cards": [{"title": "Lead", "text": "Walk him west.", "spot": "@1,1"}]}
	p = MissionInfo.panel_for(s.rules)
	t.check(not bool(p.fallback) and p.purpose == "Lead the lamb." and p.cards.size() == 1, "an entry replaces the fallback")
	MissionInfo.extra.clear()
	Kit.done(s)


static func _fallback_header_only(t) -> void:
	var s := Kit.world(MissionBook.lost_lamb(), PhaseStub.new())
	var p := MissionInfo.panel_for(s.rules)
	var def: MissionDef = s.rules.mission
	t.check(p.cards.size() == 0 and bool(p.fallback), "no entry, no tour: no cards")
	t.check(p.name == def.name and p.goal == def.goal and p.lose == def.lose, "header from MissionDef")
	Kit.done(s)


static func _default_spot(t) -> void:
	var d := MissionDirector.new()
	var sp := d.info_spot("@3.5,-2")
	t.check(sp.get("at") == Vector2(3.5, -2.0) and (sp.get("people") as Array).is_empty() and sp.get("color") == Color.WHITE, "a point spot (%s)" % [sp])
	t.check(d.info_spot("nope").is_empty() and d.info_spot("@x,y").is_empty() and d.info_spot("").is_empty(), "anything else is {}")


static func _last_why_not(t) -> void:
	var stub := PhaseStub.new()
	var s := Kit.world(MissionBook.lost_lamb(), stub)
	var hud := Hud.new().setup(s.rules, s.crowd, s.town, null)
	hud.advance(0.0)
	t.check(hud.last_why_not == "", "starts empty")
	hud.last_why_not = "Too near."
	hud.advance(0.0)
	t.check(hud.last_why_not == "Too near.", "stays while the step holds")
	stub.phase = "running"
	hud.advance(0.0)
	t.check(hud.last_why_not == "", "cleared when the task step changes (%s)" % hud.task_text())
	hud.free()
	Kit.done(s)

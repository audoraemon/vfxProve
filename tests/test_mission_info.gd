extends RefCounted
## The mission info book (Mission Info Panel, Task 1): the book's shape and its verbs-only rule, the fallback from the intro tour, the
## default spot, and the HUD's last why-not.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")

## The five Tier 1 board missions (Task 3).
const TIER1 := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers"]
## The five Tier 2 board missions (Task 4).
const TIER2 := ["three_omens", "feud", "mask", "usurper", "trial"]


## A director that sits in the phase a test sets, and shows a tour.
class PhaseStub extends MissionDirector:
	var phase := ""
	var stops: Array = []
	var secs := 0.0

	func step_seconds() -> float:
		return secs

	func hint_phase() -> String:
		return phase

	func tour() -> Array:
		return stops


static func run(t) -> void:
	MissionInfo.extra.clear()
	_book_shapes(t)
	_tier_override(t)
	_panel_tier_info(t)
	_book_no_powers(t)
	_board_entries(t, TIER1)
	_board_entries(t, TIER2)
	_reviewed_words(t)
	_reviewed_spots(t)
	_spots_hide_nothing(t)
	_now_line(t)
	_fallback_from_tour(t)
	_fallback_header_only(t)
	_default_spot(t)
	_last_why_not(t)
	MissionInfo.extra.clear()
	Hud.reset_session()
	UiScale.clear_test_area()


## A regex-safe copy of `word` (a power's key or name may hold a metacharacter, as Will-o'-Wisp's hyphen or a dot).
static func _escape(word: String) -> String:
	var out := ""
	for ch in word:
		if "\\^$.|?*+()[]{}-".contains(ch):
			out += "\\"
		out += ch
	return out


## A power's name or key as a whole word, case-insensitively, in any text the book shows.
static func _names_power(text: String) -> String:
	for p: Dictionary in PowerBook.POWERS:
		for word in [String(p.get("key", "")), String(p.get("name", ""))]:
			if word == "":
				continue
			var re := RegEx.create_from_string("(?i)\\b" + _escape(word) + "\\b")
			if re.search(text) != null:
				return word
	return ""


## Every rule the book holds, for `ids`: ids the book may hold, purpose within its limit, 3-6 cards, title and text lengths, and no power named
## in the purpose, a title or a text. One line per breach; the real sweep and the seeded case both use it (ruling P5).
static func _violations(ids: PackedStringArray, tier := 0) -> PackedStringArray:
	var out := PackedStringArray()
	for id in ids:
		var e := MissionInfo.entry(id, tier)
		if not MissionInfo.IDS.has(id):
			out.append("%s: not an id the book may hold" % id)
		var purpose := String(e.get("purpose", ""))
		if purpose == "" or purpose.length() > MissionInfo.PURPOSE_MAX:
			out.append("%s: purpose length %d" % [id, purpose.length()])
		var bad := _names_power(purpose)
		if bad != "":
			out.append("%s: purpose names a power (%s)" % [id, bad])
		var cards: Array = e.get("cards", [])
		if cards.size() < MissionInfo.MIN_CARDS or cards.size() > MissionInfo.MAX_CARDS:
			out.append("%s: %d cards" % [id, cards.size()])
		for c: Dictionary in cards:
			var title := String(c.get("title", ""))
			var text := String(c.get("text", ""))
			if title == "" or title.length() > MissionInfo.TITLE_MAX:
				out.append("%s: title length (%s)" % [id, title])
			if text == "" or text.length() > MissionInfo.TEXT_MAX:
				out.append("%s: text length %d (%s)" % [id, text.length(), title])
			bad = _names_power(title)
			if bad != "":
				out.append("%s: title names a power (%s, %s)" % [id, title, bad])
			bad = _names_power(text)
			if bad != "":
				out.append("%s: text names a power (%s, %s)" % [id, title, bad])
	return out


## The breaches of every profile row's `info`, merged over the book at that row's tier.
static func _profile_violations() -> PackedStringArray:
	var out := PackedStringArray()
	var ids: Array = ScaleBook.PROFILES.keys()
	for id in ScaleBook.extra_rows:
		if not ids.has(id):
			ids.append(id)
	for id: String in ids:
		var tiers: Array = (ScaleBook.PROFILES.get(id, {}) as Dictionary).keys()
		for tr in (ScaleBook.extra_rows.get(id, {}) as Dictionary):
			if not tiers.has(tr):
				tiers.append(tr)
		for tier: int in tiers:
			if not ScaleBook.profile(id, tier).has("info"):
				continue
			for line in _violations(PackedStringArray([id]), tier):
				out.append("tier %d %s" % [tier, line])
	return out


static func _tier_override(t) -> void:
	var base := MissionInfo.entry("warning")
	ScaleBook.extra_rows = {"warning": {2: {"info": {"purpose": "Stop six runners.", "cards": [{"title": "Six", "text": "Walk.", "spot": ""}]}}}}
	var e2 := MissionInfo.entry("warning", 2)
	t.check(String(e2.get("purpose", "")) == "Stop six runners." and e2.cards.size() == 1, "a tier 2 profile's info replaces the book's sections")
	t.check(MissionInfo.entry("warning", 1) == base and MissionInfo.entry("warning") == base, "tier 1 and tier-less entries are the book's own")
	ScaleBook.extra_rows = {"warning": {2: {"info": {"purpose": "Only this."}}}}
	e2 = MissionInfo.entry("warning", 2)
	t.check(String(e2.purpose) == "Only this." and e2.cards == base.cards, "a key the info leaves out keeps the book's")
	ScaleBook.extra_rows = {}
	t.check(MissionInfo.entry("feud", 2) == MissionInfo.entry("feud"), "with no info in its row, tier 2 shows the book's entry")


static func _book_shapes(t) -> void:
	MissionInfo.extra["__long"] = {"purpose": "x", "cards": []}
	t.check(MissionInfo.ids().has("__long") and MissionInfo.entry("__long").cards.size() == 0, "the test hook injects an entry")
	MissionInfo.extra.clear()
	t.check(MissionInfo.entry("nope").is_empty(), "an unknown id has no entry")
	var bad := _violations(MissionInfo.ids())
	t.check(bad.is_empty(), "every entry in the book keeps its shape, limits and verbs-only rule (%s)" % [bad])
	# Every profile row's info (PROFILES and extra_rows) is checked at its tier by the same rules.
	bad = _profile_violations()
	t.check(bad.is_empty(), "every ScaleBook profile's info keeps the book's shape, limits and verbs-only rule (%s)" % [bad])
	ScaleBook.extra_rows = {"feud": {2: {"info": {"purpose": "x".repeat(MissionInfo.PURPOSE_MAX + 1), "cards": [{"title": "Ok", "text": "Walk.", "spot": ""}]}}}}
	t.check(not _profile_violations().is_empty(), "seeded: an over-limit profile info is reported")
	ScaleBook.extra_rows = {}
	# Seeded: an over-limit entry and a power-naming purpose are both reported by the same sweep.
	var long_text := "x".repeat(MissionInfo.TEXT_MAX + 1)
	var card := {"title": "Ok", "text": "Walk.", "spot": ""}
	MissionInfo.extra["feud"] = {"purpose": "x".repeat(MissionInfo.PURPOSE_MAX + 1), "cards": [card, card, {"title": "Ok", "text": long_text, "spot": ""}]}
	MissionInfo.extra["mask"] = {"purpose": "Cast Smite at the gate.", "cards": [card, card, card]}
	MissionInfo.extra["trial"] = {"purpose": "Walk.", "cards": [card, {"title": "Cast Silent Doom", "text": "Walk.", "spot": ""}, card]}
	var found := _violations(MissionInfo.ids())
	var joined := " | ".join(found)
	t.check(joined.contains("feud: purpose length") and joined.contains("feud: text length"), "the sweep reports an over-limit purpose and text (%s)" % joined)
	t.check(joined.contains("mask: purpose names a power"), "the sweep reports a power-naming purpose (%s)" % joined)
	t.check(joined.contains("trial: title names a power"), "the sweep reports a power-naming title (%s)" % joined)
	MissionInfo.extra.clear()


static func _book_no_powers(t) -> void:
	t.check(_names_power("Smite the guard with a bolt") == "smite", "the checker catches a power's key")
	t.check(_names_power("cast SILENT DOOM here") != "", "and a power in any case")
	t.check(_names_power("Walk the poor to the shrine") == "", "and passes plain verbs")
	t.check(_names_power("Embers glow") == "", "a longer word is not a power")
	t.check(_names_power("Will-o'-Wisp drifts") != "" and _names_power("a wisp (or two)") == "wisp", "names with metacharacters are escaped, not parsed")
	t.check(_escape("a.b(c)") == "a\\.b\\(c\\)", "the escape covers dots and brackets")


## The entries of `ids` (Tier 1, Task 3; Tier 2, Task 4): each exists, each spot is answered by its director on a built night (at least three at
## 0:00), a spot that names people names only people the map's tags mark, and a place a tag marks (rulings P1, P3).
static func _board_entries(t, ids: Array) -> void:
	for id in ids:
		var e := MissionInfo.entry(id)
		t.check(not e.is_empty(), "%s has a book entry" % id)
		var s := ClarityKit.world(TierBook.board(id))
		Kit.run_for(s, 0.5)
		var d: MissionDirector = s.d
		var tags := d.tags()
		var answered := 0
		for c: Dictionary in e.get("cards", []):
			var key := String(c.get("spot", ""))
			if key == "":
				continue
			var sp := d.info_spot(key)
			if sp.is_empty():
				continue
			answered += 1
			t.check(sp.has("at") and sp.has("people") and sp.has("color"), "%s: %s answers the spot's shape" % [id, key])
			var marked := false
			for tg: MapTag in tags:
				if tg.at.distance_to(sp.get("at", Vector2.INF)) <= 0.5 and tg.color.is_equal_approx(sp.get("color", Color.BLACK)):
					marked = true
			t.check(marked, "%s: %s stands on a tag of its colour (%s)" % [id, key, sp])
			for p: Variant in sp.get("people", []):
				var shown := false
				for tg: MapTag in tags:
					if tg.who == p or tg.at.distance_to((p as Person).ground_pos) <= 0.5:
						shown = true
				t.check(shown, "%s: %s names only a person the tags mark" % [id, key])
		t.check(answered >= 3, "%s: at least three spots answer at 0:00 (%d)" % [id, answered])
		if id == "mask":
			t.check(d.info_spot("eye").is_empty(), "mask: no Eye is shown at 0:00, so the eye spot answers {} (P14)")
		ClarityKit.done(s)


## The reviewed Mask, Usurper and Trial entries (t2review E): each card tells what the code does now, not what an earlier rule did.
static func _reviewed_words(t) -> void:
	var mask := _words("mask")
	for stale in ["shrugs off harm", "Twelve suspects stand", "shield", "until he is shown"]:
		t.check(not mask.contains(stale), "mask: the book no longer says \"%s\"" % stale)
	t.check(mask.contains("four groups of three") and mask.contains("stall to stall"), "mask: the groups walk from stall to stall")
	t.check(mask.contains("a minute") and mask.contains("shrugs off the sign kind"), "mask: the wrong-kill cost and the ward are told")
	t.check(mask.contains("before an Eye's group") and mask.contains("seen or not"), "mask: only an innocent seen by an Eye's group warns the Eyes, every one moves the walk-out (R-T1)")
	var u := _words("usurper")
	t.check(MissionInfo.entry("usurper").cards.size() == 6, "usurper: six cards")
	for must in ["sworn", "Watch House", "4:00", "vote", "three of six"]:
		t.check(u.contains(must), "usurper: the book tells \"%s\"" % must)
	var spots := PackedStringArray()
	for c: Dictionary in MissionInfo.entry("usurper").cards:
		spots.append(String(c.spot))
	for key in ["oren", "vey", "sworn", "cells", "council", "watch_house"]:
		t.check(spots.has(key), "usurper: a card looks at %s" % key)
	t.check(not u.contains("leaves the walls") and not u.contains("shield"), "usurper: no stale words")

	var tr := _words("trial")
	t.check(tr.contains("deck") and tr.contains("dazed") and tr.contains("Hall's fall"), "trial: the deck, the dazed fall and the Hall's fall are told")
	t.check(tr.contains("Watch House cell"), "trial: Hesta waits in the Watch House cell")


## Every word of an entry (purpose, titles, texts), one string.
static func _words(id: String) -> String:
	var e := MissionInfo.entry(id)
	var parts := PackedStringArray([String(e.get("purpose", ""))])
	for c: Dictionary in e.get("cards", []):
		parts.append(String(c.title))
		parts.append(String(c.text))
	return " | ".join(parts)


## The tag at `at` of `color` marks it (rulings P1, P3).
static func _marked(tags: Array, at: Vector2, color: Color) -> bool:
	for tg: MapTag in tags:
		if tg.at.distance_to(at) <= 0.5 and tg.color.is_equal_approx(color):
			return true
	return false


## The new spots answer on a built night (t2review E): the Usurper's sworn men, council and Watch House at 0:00; the Mask's group:N while the
## groups walk, the eye spot only once an Eye is unmasked or running.
static func _reviewed_spots(t) -> void:
	var s := ClarityKit.world(TierBook.board("usurper"))
	Kit.run_for(s, 0.5)
	var d: MissionDirector = s.d
	for key in ["sworn", "council", "watch_house"]:
		var sp := d.info_spot(key)
		t.check(not sp.is_empty() and sp.has("at") and sp.has("people") and sp.has("color"), "usurper: %s answers at 0:00 (%s)" % [key, sp])
		t.check(_marked(d.tags(), sp.get("at", Vector2.INF), sp.get("color", Color.BLACK)), "usurper: %s stands on a tag of its colour" % key)
	t.check((d.info_spot("sworn").people as Array).size() == 2, "usurper: sworn names the two men of one rival, as a tag marks them (%d)" % (d.info_spot("sworn").people as Array).size())
	t.check((d.info_spot("council").people as Array).size() == 6, "usurper: council names the six councillors (%d)" % (d.info_spot("council").people as Array).size())
	ClarityKit.done(s)
	s = ClarityKit.world(TierBook.board("mask"))
	Kit.run_for(s, 0.5)
	var m: MissionDirector = s.d
	var walking := 0
	for second in 70:
		Kit.run_for(s, 1.0)
		for g in 4:
			if (m as MaskDirector).chatting(g):
				continue
			var sp := m.info_spot("group:%d" % g)
			if sp.is_empty():
				continue
			walking += 1
			var tags := m.tags()
			t.check(_marked(tags, sp.at, sp.color), "mask: group:%d follows its walking group (%s)" % [g, sp.at])
			for p: Variant in sp.people:
				t.check(_marked(tags, (p as Person).ground_pos, sp.color) or _tagged(tags, p), "mask: group:%d names only a person a tag marks" % g)
	t.check(walking > 0, "mask: a group was seen walking in 70 s (%d)" % walking)
	t.check(m.info_spot("eye").is_empty(), "mask: no Eye shown while none is unmasked or running")
	var eye: Person = (m as MaskDirector).eyes[0]
	(m as MaskDirector)._warn_eye(eye)
	var sp := m.info_spot("eye")
	t.check(not sp.is_empty() and (sp.people as Array).has(eye) and _marked(m.tags(), sp.at, sp.color), "mask: the eye spot answers once an Eye runs (%s)" % [sp])
	ClarityKit.done(s)


static func _tagged(tags: Array, p: Variant) -> bool:
	for tg: MapTag in tags:
		if tg.who == p:
			return true
	return false


## No spot shows what the tags do not (P3): at 0:00 and at three later times, for the three reviewed missions, each answered spot sits on a tag
## of its colour and names only people a tag marks.
static func _spots_hide_nothing(t) -> void:
	for id in ["mask", "usurper", "trial"]:
		var s := ClarityKit.world(TierBook.board(id))
		Kit.run_for(s, 0.5)
		var d: MissionDirector = s.d
		for round in 4:
			var tags := d.tags()
			for c: Dictionary in MissionInfo.entry(id).cards:
				var key := String(c.spot)
				if key == "":
					continue
				var sp := d.info_spot(key)
				if sp.is_empty():
					continue
				t.check(_marked(tags, sp.at, sp.color), "%s @%ds: %s stands on a tag of its colour" % [id, round * 40, key])
				for p: Variant in sp.people:
					t.check(_tagged(tags, p) or _marked(tags, (p as Person).ground_pos, sp.color), "%s @%ds: %s names only people the tags mark" % [id, round * 40, key])
			Kit.run_for(s, 40.0)
		ClarityKit.done(s)


static func _fallback_from_tour(t) -> void:
	var stub := PhaseStub.new()
	stub.stops = [[Vector2(3.5, -2.0), "The well."], [Vector2(-1.0, 4.0), "The gate."]]
	var s := Kit.world(MissionBook.bell_ringers(), stub)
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


static func _panel_tier_info(t) -> void:
	var s := Kit.world(MissionBook.bell_ringers(), PhaseStub.new())
	var def: MissionDef = s.rules.mission
	def.tier = 2
	var card := {"title": "Six", "text": "Walk.", "spot": ""}
	MissionInfo.extra[def.id] = {"purpose": "Tier one text.", "cards": [card]}
	ScaleBook.extra_rows = {def.id: {2: {"info": {"purpose": "Tier two text."}}}}
	var p := MissionInfo.panel_for(s.rules)
	t.check(p.purpose == "Tier two text." and p.cards.size() == 1 and not bool(p.fallback), "panel_for at tier 2 shows the profile's overridden text")
	def.tier = 1
	t.check(MissionInfo.panel_for(s.rules).purpose == "Tier one text.", "panel_for at tier 1 shows the book's text")
	ScaleBook.extra_rows = {}
	MissionInfo.extra.clear()
	Kit.done(s)


static func _fallback_header_only(t) -> void:
	var s := Kit.world(MissionBook.bell_ringers(), PhaseStub.new())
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
	# A ticking counter is not a new step (final review I1): the line changes, the reason stays.
	stub.phase = ""
	stub.secs = 10.0
	hud.advance(0.0)
	hud.last_why_not = "Too near."
	var before := hud.task_text()
	stub.secs = 8.0
	hud.advance(0.0)
	t.check(hud.task_text() != before and hud.last_why_not == "Too near.", "stays while the counter ticks (%s -> %s)" % [before, hud.task_text()])
	hud.free()
	Kit.done(s)


## The panel's Now line is the HUD's task line, word for word (P8): the "(gold)" in a step's label is a colour cue the HUD draws as written (there is
## no icon token in it), and no brace or token shows in either.
static func _now_line(t) -> void:
	var s := ClarityKit.world(TierBook.board("tax_collector"))
	Kit.run_for(s, 0.5)
	var hud := Hud.new()
	hud._rules = s.rules
	var panel := InfoPanel.new()
	panel.rules = s.rules
	panel.hud = hud
	var line := panel.now_text()
	t.check(line != "" and line == hud.task_text() and line == MissionSteps.line(s.rules), "the panel's Now line is the HUD's task line (%s)" % line)
	t.check(not line.contains("{") and not line.contains("}") and line.contains("(gold)"), "it carries the HUD's own colour cue and no icon token (%s)" % line)
	panel.free()
	hud.free()
	ClarityKit.done(s)

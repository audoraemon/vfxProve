extends RefCounted
## Tarot mission cards: the lore and the art lookups (Task 1).


static func run(t) -> void:
	_lore(t)
	_fallbacks(t)
	_art_lookups(t)


static func _lore(t) -> void:
	for id: String in MissionCardArt.PAINTED:
		t.check(CardLore.FATE.has(id) and CardLore.fate(id).length() <= 42, "fate line for %s (%s)" % [id, CardLore.fate(id)])
	t.check(MissionCardArt.PAINTED.size() == 18, "eighteen painted missions (%d)" % MissionCardArt.PAINTED.size())
	for id: String in CardLore.LIFE:
		var items: Array = CardLore.LIFE[id]
		t.check(items.size() <= 4, "%s: at most 4 living touches" % id)
		for it: Dictionary in items:
			t.check(["glint", "flicker", "drift"].has(it.kind) and Rect2(0, 0, 1, 1).has_point(it.at) and float(it.size) > 0.0 and float(it.period) > 0.0, "%s: a living touch in range (%s)" % [id, it])


static func _fallbacks(t) -> void:
	t.check(CardLore.fate(TutorialNight.ID) == CardLore.fate("warning"), "the guided night has the Warning's fate line")
	t.check(CardLore.fate("long_night") == CardLore.FATE["unknown"] and CardLore.fate("no_such_id") == CardLore.FATE["unknown"], "an unpainted mission has the unknown fate")
	t.check(CardLore.life("no_such_id") == CardLore.LIFE["unknown"], "an unpainted mission has the unknown living touches")
	for id in ["long_night", "no_such_id", TutorialNight.ID, "crusade", "hide_faithful"]:
		t.check(MissionCardArt.texture(id) != null, "%s has a picture" % id)


static func _art_lookups(t) -> void:
	t.check(MissionCardArt.metal(1, false) == "bronze" and MissionCardArt.metal(2, false) == "silver" and MissionCardArt.metal(5, false) == "radiant", "metal per tier")
	t.check(MissionCardArt.metal(9, false) == "radiant" and MissionCardArt.metal(0, false) == "bronze" and MissionCardArt.metal(2, true) == "dark", "metal clamps; dark for Hunt/Crusade")
	t.check(MissionCardArt.symbol_slug("Three acts") == "three_acts" and MissionCardArt.symbol_slug("Lantern Hunt") == "hunt" and MissionCardArt.symbol_slug("Crusade") == "crusade" and MissionCardArt.symbol_slug("Guided night") == "intercept", "symbol slugs")
	for type: String in TierBook.TYPES.values():
		t.check(MissionCardArt.symbol_slug(type) != "", "a slug for %s" % type)
	t.check(MissionCardArt.piece("no_such_piece") == null and MissionCardArt.piece("no_such_piece") == null, "a missing kit piece is null, twice")
	t.check(MissionCardArt.emblem("ruin") != null and MissionCardArt.emblem("no_god") == null, "god emblem lookup")
	t.check(MissionCardArt.is_day("trial") and not MissionCardArt.is_day("warning"), "day list")

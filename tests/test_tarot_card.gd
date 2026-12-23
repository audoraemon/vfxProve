extends RefCounted
## Tarot mission cards: the lore and the art lookups (Task 1); TarotCard's geometry, text fitting and drawing (Task 3).


static func run(t) -> void:
	_lore(t)
	_fallbacks(t)
	_art_lookups(t)
	_front_layout(t)
	_names_fit(t)
	_fan_banners(t)
	_hover_keeps_wrap(t)
	_back_fits(t)
	_every_dealt_card_painted(t)
	await _draw_smoke(t)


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


static func _slot(tier: int) -> GodSlot:
	var god := GodSlot.make(1, "ruin", 5)
	god.tier = tier
	return god


static func _map(t, tier: int) -> WorldMap:
	var map := WorldMap.new()
	t.root.add_child(map)  # setup() needs the tree
	map.setup(_slot(tier))
	return map


## [id, own_tier, tier]: every Tier 1-2 card at its own tier, every painted mission, and every ScaleBook profile row.
static func _all_card_jobs() -> Array:
	var jobs: Array = []
	for k in [1, 2]:
		for id in TierBook.missions(k):
			jobs.append([id, k, k])
	for id in MissionCardArt.PAINTED:
		jobs.append([id, TierBook.board_tier(id), TierBook.board_tier(id)])
	for id in ScaleBook.PROFILES:
		for tier: int in ScaleBook.PROFILES[id]:
			if not ScaleBook.profile(id, tier).is_empty():
				jobs.append([id, TierBook.board_tier(id), tier])
	return jobs


static func _front_layout(t) -> void:
	var base := WorldMap.card_rect(0, 3)
	var frac := Rect2(base.position + Vector2(0.3, -2.7), base.size + Vector2(0.4, 0.4))
	t.check(TarotCard.front_layout(frac, "The Trial").art.size == TarotCard.front_layout(Rect2(frac.position, frac.size.round()), "The Trial").art.size,
		"a fractional card size lays out on whole units")
	for w in [116.0, 150.0]:
		var r := Rect2(100.0, 50.0, w, roundf(w * TarotCard.TAROT))
		var L := TarotCard.front_layout(r, "The Broken Harvest")
		for key in ["medallion", "banner", "art", "plate", "symbol", "seal", "gem"]:
			t.check(r.grow(2.0).encloses(L[key]), "%d wide: %s inside the card (%s)" % [w, key, L[key]])
		t.check(not L.banner.intersects(L.art) and not L.art.intersects(L.plate) and L.art.size.y > r.size.y * 0.45, "%d wide: banner, art, plate stacked; art is the card's bulk" % w)
		t.check(L.art.encloses(L.symbol.grow(4.0)) and L.art.encloses(L.seal), "%d wide: symbol and seal sit on the art" % w)
		var bare := TarotCard.front_layout(r, "The Broken Harvest", true)
		t.check(bare.art.size.y > L.art.size.y and bare.banner == Rect2() and bare.plate == Rect2() and r.grow(2.0).encloses(bare.art), "%d wide: the art-only face grows the art, banner and plate empty" % w)


## A fan whose names need 1 and 2 lines: every card's art window has the same top and height.
static func _fan_banners(t) -> void:
	var n := 5
	var w := WorldMap.card_rect(0, n).size.x
	var names := ["The Trial", "The Broken Harvest", "The Three Omens"]
	var lines := 0
	for nm in names:
		lines = maxi(lines, TarotCard.name_line_count(w, nm))
	t.check(TarotCard.name_line_count(w, "The Trial") == 1 and lines == 2, "the sample names need 1 and 2 lines (%d)" % lines)
	var first := Rect2()
	var same := true
	for i in names.size():
		var nm: String = names[i]
		var a: Rect2 = TarotCard.front_layout(WorldMap.card_rect(i, n), nm, false, lines).art
		if first == Rect2():
			first = a
		same = same and is_equal_approx(a.position.y, first.position.y) and is_equal_approx(a.size.y, first.size.y)
	t.check(same, "one banner height across the fan: equal art tops and heights")
	t.check(TarotCard.front_layout(WorldMap.card_rect(0, n), "The Trial").art.size.y > first.size.y, "a single card keeps its own count")


## Hover grows the lit card 4 %: its lettering keeps the wrap it has at rest (the face's wrap_w), so the name and the fate line are only
## centred in more room, never re-wrapped to the grown edge. A card drawn narrower than its rest wraps to what it has.
static func _hover_keeps_wrap(t) -> void:
	var regrown := PackedStringArray()
	var squeezed := PackedStringArray()
	for n in range(1, 6):
		var rest := WorldMap.card_rect(0, n)
		var grown := Rect2(rest.position - Vector2(2.0, 5.0), rest.size * 1.04)
		var narrow := Rect2(rest.position, rest.size * 0.8)
		for id: String in Array(MissionCardArt.PAINTED):
			var f := {"name": MissionBook.get_mission(id).name, "fate": CardLore.fate(id), "wrap_w": rest.size.x}
			var at_rest := TarotCard.front_layout(rest, f.name, false, 0, f.wrap_w)
			var lifted := TarotCard.front_layout(grown, f.name, false, 0, f.wrap_w)
			if lifted.name_lines != at_rest.name_lines or TarotCard.front_fate_lines(grown, f) != TarotCard.front_fate_lines(rest, f):
				regrown.append("%s@%d" % [id, n])
			var thin := TarotCard.front_layout(narrow, f.name, false, 0, f.wrap_w)
			if TarotCard.front_fate_lines(narrow, f) != TarotCard.wrap_lines(f.fate, TarotCard.fate_room(thin.plate.size.x), UiTheme.SIZE_SMALL, null):
				squeezed.append("%s@%d" % [id, n])
	t.check(regrown.is_empty(), "a lit (grown) card keeps its resting wrap: name and fate line (%s)" % [regrown])
	t.check(squeezed.is_empty(), "a card drawn narrower than its rest wraps to its own plate (%s)" % [squeezed])
	var harvest := {"name": "The Broken Harvest", "fate": CardLore.fate("spoiled_harvest"), "wrap_w": WorldMap.card_rect(0, 2).size.x}
	var r2 := WorldMap.card_rect(0, 2)
	t.check(TarotCard.front_fate_lines(Rect2(r2.position, r2.size * 1.04), harvest) == TarotCard.front_fate_lines(r2, harvest),
		"the reported case: 'Bread for the crown, or rot?' keeps its two lines when lit (%s)" % [TarotCard.front_fate_lines(r2, harvest)])


static func _names_fit(t) -> void:
	var r := Rect2(0.0, 0.0, 116.0, roundf(116.0 * TarotCard.TAROT))
	for id: String in Array(MissionCardArt.PAINTED) + [MissionCardArt.UNKNOWN]:
		var name := "The Unknown Night" if id == MissionCardArt.UNKNOWN else MissionBook.get_mission(id).name
		var L := TarotCard.front_layout(r, name)
		t.check(L.name_lines.size() >= 1 and L.name_lines.size() <= 2, "%s: name in 1-2 lines at the 5-card width (%s)" % [id, L.name_lines])
		t.check(not String(L.name_lines[-1]).ends_with(".."), "%s: the name is not cut (%s)" % [id, L.name_lines])
		t.check(TarotCard.wrap_lines(CardLore.fate(id), TarotCard.fate_room(L.plate.size.x), UiTheme.SIZE_SMALL, null).size() <= 2, "%s: fate line in 2 lines" % id)


static func _back_fits(t) -> void:
	# Every Tier 1-2 card at its own tier and every ScaleBook row, on the back at its fixed size (WorldMap.BACK_SIZE): nothing clipped.
	var map := _map(t, 2)
	var r := Rect2(Vector2(240.0, 26.0), WorldMap.BACK_SIZE)
	var bad := PackedStringArray()
	var jobs := _all_card_jobs()
	for job in jobs:
		if not TarotCard.back_text_fits(r, map.card_text(MissionCard.make(job[0], job[1], job[2]))):
			bad.append("%s@%d" % [job[0], job[2]])
	t.check(bad.is_empty() and not jobs.is_empty(), "the back fits every card's text (%d cards; %s)" % [jobs.size(), bad])
	var L := TarotCard.back_layout(r)
	t.check(r.encloses(L.text) and r.encloses(L.band) and r.encloses(L.pay) and r.encloses(L.descend) and L.text.end.y <= L.band.position.y and L.band.end.y <= L.pay.position.y and L.pay.end.y <= L.descend.position.y, "the back's parts are inside the card and stacked")
	map.free()


static func _draw_smoke(t) -> void:
	# All four draw calls run on a plain canvas, with or without kit art, for a plain, a dark, a raised and an unknown card.
	# A script error in them fails the run (the runner's ScriptErrorLog); the counter proves they ran to the end.
	var map := _map(t, 2)
	var faces := []
	for c: MissionCard in [MissionCard.make("warning", 1, 1), MissionCard.make("hide_faithful", 1, 1, true), MissionCard.make("warning", 1, 2), MissionCard.make("long_night", 3, 3)]:
		faces.append(TarotCard.face(c, "A Name", map.card_text(c), "ruin", true, c.id == "warning"))
	t.check(faces[1].dark and faces[1].metal == "dark" and faces[0].metal == "bronze" and faces[2].metal == "silver" and faces[0].fate == CardLore.fate("warning"), "face(): metal, dark and fate")
	var canvas := Control.new()
	t.root.add_child(canvas)
	var drawn := [0]
	var fx := {"t": 1.0, "lit": 1.0, "shine": 0.4, "curl": 0.5, "glint": 0.5}
	canvas.draw.connect(func() -> void:
		for f: Dictionary in faces:
			TarotCard.draw_front_art(canvas, Rect2(0, 0, 116, 197), f, fx)
			TarotCard.draw_front_ink(canvas, Rect2(0, 0, 116, 197), f, fx)
			TarotCard.draw_back_art(canvas, Rect2(Vector2.ZERO, WorldMap.BACK_SIZE), f, fx)
			TarotCard.draw_back_ink(canvas, Rect2(Vector2.ZERO, WorldMap.BACK_SIZE), f, fx)
			TarotCard.draw_front_art(canvas, Rect2(0, 0, 116, 197), f, {"no_text": true})
			TarotCard.draw_front_ink(canvas, Rect2(0, 0, 116, 197), f, {"no_text": true})
			drawn[0] += 1)
	canvas.queue_redraw()
	await (Engine.get_main_loop() as SceneTree).process_frame
	t.check(drawn[0] == 4, "all four faces drew front and back (%d)" % drawn[0])
	canvas.free()
	map.free()


static func _every_dealt_card_painted(t) -> void:  # Review Focus 4
	for id: String in Array(MissionCardArt.PAINTED) + [MissionCardArt.UNKNOWN]:
		t.check(ResourceLoader.exists(MissionCardArt.DIR % id), "%s has its painting" % id)
	for metal: String in MissionCardArt.METALS + [MissionCardArt.DARK]:
		for part in ["frame", "banner", "medallion", "plate"]:
			t.check(MissionCardArt.piece("%s_%s" % [part, metal]) != null, "kit: %s_%s" % [part, metal])
	for p in ["gem", "seal", "seal_cracked", "back"]:
		t.check(MissionCardArt.piece(p) != null, "kit: %s" % p)
	for type: String in TierBook.TYPES.values() + ["Lantern Hunt", "Crusade"]:
		t.check(MissionCardArt.piece("symbol_" + MissionCardArt.symbol_slug(type)) != null, "kit: symbol for %s" % type)
	# every card the deal can make today has its own painting
	var ids := {}
	for k in [1, 2]:
		for id: String in TierBook.missions(k):
			ids[id] = true  # the tier's live missions, as MissionCards.pick() draws them
	for id: String in TierBook.RETIRED:
		ids[id] = true
	for k in [1, 2]:
		ids[String(HuntBook.at_tier(k).id)] = true
	ids[CrusadeBook.ID] = true
	for id: String in ids:
		t.check(MissionCardArt.PAINTED.has(id), "%s is dealt and painted" % id)
	for id: String in MissionCardArt.PAINTED:
		t.check(not CardLore.life(id).is_empty() and CardLore.life(id) != CardLore.LIFE["unknown"], "%s has its own living touches" % id)
	for id: String in MissionCardArt.PAINTED:
		var n: int = CardLore.life(id).size()
		t.check(n >= 1 and n <= 4, "%s has 1-4 touches" % id)
	for id: String in MissionCardArt.PAINTED + [MissionCardArt.UNKNOWN]:
		for it: Dictionary in CardLore.life(id):
			var at := Vector2(it.at)
			t.check(at.x >= 0.0 and at.x <= 1.0 and at.y >= 0.0 and at.y <= 1.0 and float(it.period) > 0.0, "%s touch is in the painting and has a period" % id)
	# one painting point lands on the same painted spot in a 5-card and a 1-card art window
	var ts := Vector2(512, 768)
	var p := Vector2(0.62, 0.41)
	var windows: Array[Rect2] = [Rect2(66, 426, 300, 268), Rect2(40, 90, 380, 300)]
	for dst: Rect2 in windows:
		var m := TarotCard.cover_point(ts, dst, p)
		t.check(dst.has_point(m), "the point is inside the %s window" % dst.size)
		var k := maxf(dst.size.x / ts.x, dst.size.y / ts.y)
		var back: Vector2 = (m - dst.position) / k + (ts - dst.size / k) * 0.5
		t.check(back.distance_to(p * ts) <= 1.0, "cover_point round-trips in the %s window" % dst.size)
	t.check(not Rect2(0, 0, 300, 268).has_point(TarotCard.cover_point(ts, Rect2(0, 0, 300, 268), Vector2(0.5, 0.05))), "a point the crop hides is outside")
	# every touch's worst-case extent stays inside the art rect
	for id: String in MissionCardArt.PAINTED + [MissionCardArt.UNKNOWN]:
		for dst: Rect2 in windows:
			for it: Dictionary in CardLore.life(id):
				var at := TarotCard.cover_point(ts, dst, Vector2(it.at))
				if not dst.has_point(at):
					continue
				var edge := minf(minf(at.x - dst.position.x, dst.end.x - at.x), minf(at.y - dst.position.y, dst.end.y - at.y))
				var r := TarotCard.touch_radius(String(it.kind), float(it.size) * dst.size.x, edge)
				t.check(TarotCard.touch_reach(String(it.kind), r) <= edge + 0.001, "%s %s touch stays in the %s art" % [id, it.kind, dst.size])

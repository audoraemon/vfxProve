extends RefCounted
## Tarot mission cards: the lore and the art lookups (Task 1); TarotCard's geometry, text fitting and drawing (Task 3).


static func run(t) -> void:
	_lore(t)
	_fallbacks(t)
	_art_lookups(t)
	_front_layout(t)
	_names_fit(t)
	_nothing_stretched(t)
	_hover_keeps_wrap(t)
	_text_margins(t)
	_faces_whole(t)
	_back_fits(t)
	_every_dealt_card_painted(t)
	_painted_by_both_lights(t)
	_metal_and_ink(t)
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
		t.check(r.encloses(L.art) and L.art.grow(1.5).encloses(r), "%d wide: the painting is the whole card (%s)" % [w, L.art])
		t.check(not L.banner.intersects(L.window) and not L.window.intersects(L.plate) and L.window.size.y > r.size.y * 0.45, "%d wide: banner, open window, plate stacked; the window is the card's bulk" % w)
		t.check(L.window.encloses(L.symbol.grow(4.0)) and L.window.encloses(L.seal) and L.window.encloses(L.laurel), "%d wide: symbol, seal and laurel sit in the window" % w)
		var time := TarotCard.best_rect(L, "59:59")
		t.check(L.window.encloses(time) and not time.intersects(L.symbol.grow(4.0)), "%d wide: the best time fits between the symbol and the laurel (%s)" % [w, time])
		var bare := TarotCard.front_layout(r, "The Broken Harvest", true)
		t.check(bare.window.size.y > L.window.size.y and bare.banner == Rect2() and bare.plate == Rect2() and r.grow(2.0).encloses(bare.art), "%d wide: the art-only face opens the whole window, banner and plate empty" % w)


## Every banner is one line in the art's own proportions, in every fan, and the plate's riveted ends keep theirs: nothing is stretched.
static func _nothing_stretched(t) -> void:
	for metal in ["bronze", "silver", "gold", "gilded", "radiant", "dark"]:
		var b := MissionCardArt.piece("banner_%s" % metal)
		var q := MissionCardArt.piece("plate_%s" % metal)
		t.check(b != null and q != null and absf(b.get_size().aspect() / MissionCardArt.BANNER_ASPECT - 1.0) < 0.02 and absf(q.get_size().aspect() / MissionCardArt.PLATE_ASPECT - 1.0) < 0.02,
			"%s: the banner and the plate have the proportions the card is laid out for" % metal)
	var names := PackedStringArray(["The Trial", "The Broken Harvest", "Silence the Witness"])
	for n in range(1, 6):
		var w := WorldMap.card_rect(0, n).size.x
		var size := TarotCard.name_size(names, TarotCard.name_room(w - 2.0))
		var tops := {}
		for i in names.size():
			for k in [1.0, 1.04]:
				var L := TarotCard.front_layout(Rect2(Vector2.ZERO, WorldMap.card_rect(0, n).size * k), names[i], false, size, w)
				t.check(absf(L.banner.size.aspect() / MissionCardArt.BANNER_ASPECT - 1.0) < 0.04, "%d cards: %s's banner is not stretched (%s)" % [n, names[i], L.banner.size])
				t.check(L.name == names[i] and L.name_size == size, "%d cards: %s is whole, in the fan's lettering (%s at %d)" % [n, names[i], L.name, L.name_size])
				if k == 1.0:
					tops[L.window] = true
		t.check(tops.size() == 1, "%d cards: one painting window across the fan" % n)
	t.check(TarotCard.name_size(PackedStringArray(["The Trial"]), TarotCard.name_room(148.0)) == TarotCard.NAME_SIZE, "a short name on a wide card has the full lettering")
	var longest := TarotCard.name_size(PackedStringArray(["The Broken Harvest", "Silence the Witness", "Expel the Inquisitor"]), TarotCard.name_room(WorldMap.card_rect(0, 5).size.x - 2.0))
	t.check(longest > TarotCard.NAME_SIZE_MIN, "the longest names are lettered above the smallest size in a 5-card fan (%d)" % longest)
	t.check(TarotCard.name_cut("A Name Far Too Long For Any Banner", 10, 80.0).ends_with(".."), "a hopeless name is cut")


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
			var at_rest := TarotCard.front_layout(rest, f.name, false, TarotCard.NAME_SIZE, f.wrap_w)
			var lifted := TarotCard.front_layout(grown, f.name, false, TarotCard.NAME_SIZE, f.wrap_w)
			if lifted.name != at_rest.name or lifted.name_size != at_rest.name_size or TarotCard.front_fate_lines(grown, f) != TarotCard.front_fate_lines(rest, f):
				regrown.append("%s@%d" % [id, n])
			var thin := TarotCard.front_layout(narrow, f.name, false, TarotCard.NAME_SIZE, f.wrap_w)
			if TarotCard.front_fate_lines(narrow, f) != TarotCard._fate_lines(f.fate, TarotCard.fate_room(thin.plate.size.x)):
				squeezed.append("%s@%d" % [id, n])
	t.check(regrown.is_empty(), "a lit (grown) card keeps its resting wrap: name and fate line (%s)" % [regrown])
	t.check(squeezed.is_empty(), "a card drawn narrower than its rest wraps to its own plate (%s)" % [squeezed])
	var harvest := {"name": "The Broken Harvest", "fate": CardLore.fate("spoiled_harvest"), "wrap_w": WorldMap.card_rect(0, 2).size.x}
	var r2 := WorldMap.card_rect(0, 2)
	t.check(TarotCard.front_fate_lines(Rect2(r2.position, r2.size * 1.04), harvest) == TarotCard.front_fate_lines(r2, harvest),
		"the reported case: The Broken Harvest keeps its two lines when lit (%s)" % [TarotCard.front_fate_lines(r2, harvest)])


## The cards' own faces have every character a card can show, front and back (no other font steps in for one).
static func _faces_whole(t) -> void:
	for path in [TarotCard.FACE_BOLD, TarotCard.FACE_TEXT]:
		t.check(ResourceLoader.exists(path), "%s is in the project" % path)
	var bold := "IVX0123456789:.DESCEND"
	var text := "×·+-0123456789%:.\u00a0"
	for id: String in Array(MissionCardArt.PAINTED) + [MissionCardArt.UNKNOWN]:
		bold += CardLore.fate(id).replace("\n", "") + ("" if id == MissionCardArt.UNKNOWN else MissionBook.get_mission(id).name)
	var map := _map(t, 2)
	for job in _all_card_jobs():
		var tx: Dictionary = map.card_text(MissionCard.make(job[0], job[1], job[2]))
		bold += String(tx.name) + String(tx.badge)
		text += String(tx.type).to_upper() + String(tx.goal) + "".join(tx.lines) + String(tx.pay) + String(tx.raised).trim_prefix("▲")
	map.free()
	for pair in [[TarotCard.bold_face(), bold, "bold"], [TarotCard.text_face(), text, "text"]]:
		var lost := {}
		for k in String(pair[1]).length():
			if not (pair[0] as Font).has_char(String(pair[1]).unicode_at(k)):
				lost[String(pair[1])[k]] = true
		t.check(lost.is_empty(), "the %s face has every character on a card (missing: %s)" % [pair[2], lost.keys()])


## Every name and fate line stands TEXT_PAD clear of its piece's painted ends, at rest and lit, in every fan.
static func _text_margins(t) -> void:
	var tight := PackedStringArray()
	for n in range(1, 6):
		var rest := WorldMap.card_rect(0, n)
		for id: String in Array(MissionCardArt.PAINTED) + [MissionCardArt.UNKNOWN]:
			var name := "The Unknown Night" if id == MissionCardArt.UNKNOWN else MissionBook.get_mission(id).name
			var f := {"name": name, "fate": CardLore.fate(id), "wrap_w": rest.size.x}
			for r: Rect2 in [rest, Rect2(rest.position, rest.size * 1.04)]:
				var L := TarotCard.front_layout(r, name, false, TarotCard.NAME_SIZE, rest.size.x)
				if TarotCard._width(L.name, L.name_size, TarotCard.bold_face() if L.name_wide else TarotCard.name_face()) > L.banner.size.x * (1.0 - 2.0 * MissionCardArt.BANNER_FLAT) - 2.0 * TarotCard.TEXT_PAD:
					tight.append("%s@%d name" % [id, n])
				for line: String in TarotCard.front_fate_lines(r, f):
					if TarotCard._width(line, TarotCard.fate_size(TarotCard._front_fate_room(r, f)), TarotCard.bold_face()) > L.plate.size.x - 2.0 * TarotCard.plate_end() - 2.0 * TarotCard.TEXT_PAD:
						tight.append("%s@%d fate" % [id, n])
				if TarotCard.front_fate_lines(r, f).size() > TarotCard.FATE_LINES or L.name != name:
					tight.append("%s@%d cut" % [id, n])
	t.check(TarotCard.TEXT_PAD >= 2.0 and tight.is_empty(), "names and fate lines stand clear of the painted ends (%s)" % [tight])


static func _names_fit(t) -> void:
	var r := Rect2(0.0, 0.0, 116.0, roundf(116.0 * TarotCard.TAROT))
	for id: String in Array(MissionCardArt.PAINTED) + [MissionCardArt.UNKNOWN]:
		var name := "The Unknown Night" if id == MissionCardArt.UNKNOWN else MissionBook.get_mission(id).name
		var L := TarotCard.front_layout(r, name)
		t.check(L.name == name, "%s: the whole name on one line at the 5-card width (%s at %d)" % [id, L.name, L.name_size])
		var rows := TarotCard._fate_lines(CardLore.fate(id), TarotCard.fate_room(L.plate.size.x))
		t.check(rows.size() == 2 and "\n".join(rows) == CardLore.fate(id), "%s: the phrase is two beats, one to a row (%s)" % [id, rows])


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


## The painting always agrees with the sun or moon beside the tier: every mission that can play by both lights is painted by both.
static func _painted_by_both_lights(t) -> void:
	for id: String in MissionCardArt.PAINTED:
		if MissionBook.day_only(id):
			t.check(not MissionCardArt.TWINS.has(id) and MissionCardArt.is_day(id), "%s always plays by day: one painting, by day" % id)
			continue
		var twin := String(MissionCardArt.TWINS.get(id, ""))
		t.check(["day", "night"].has(twin) and MissionCardArt.has_twin(id, twin), "%s is painted by both lights (%s)" % [id, twin])
		var first := MissionCardArt.texture(id)
		var second := MissionCardArt.texture(id, twin)
		t.check(second != first and second.get_size() == first.get_size(), "%s: the %s painting is its own, the same size" % [id, twin])
		t.check(MissionCardArt.texture(id, "night" if twin == "day" else "day") == first, "%s: the other light keeps the first painting" % id)
		if twin == "day":
			var dead := CardLore.life(id, "day").filter(func(it: Dictionary) -> bool: return it.kind == "flicker" and not it.get("by_day", false))
			t.check(dead.is_empty() and not CardLore.life(id, "day").is_empty() and CardLore.life(id, "night") == CardLore.life(id), "%s: by day it still moves, and no dead lantern flickers" % id)
	t.check(MissionCardArt.texture(TutorialNight.ID, "night") == MissionCardArt.texture("warning"), "the guided night wears The Warning by night")
	t.check(MissionCardArt.texture("no_such_id", "day") != null, "an unpainted mission has a picture by day")


## Pale ink on the Hunt's dark iron, dark ink on the others, and a silver no brighter than the painting can bear.
static func _metal_and_ink(t) -> void:
	for part in ["banner", "plate", "medallion"]:
		t.check(TarotCard._ink_pair("%s_dark" % part, "dark")[0] == TarotCard.INK_ON_DARK, "%s_dark: pale ink" % part)
		t.check(TarotCard._ink_pair("%s_silver" % part, "silver")[0] == WorldMap.INK, "%s_silver: dark ink" % part)
	var img := MissionCardArt.piece("plate_silver").get_image()
	if img.is_compressed():
		img.decompress()
	var sum := 0.0
	for x in range(100, 368, 8):
		sum += img.get_pixel(x, img.get_height() / 2).get_luminance() / 34.0
	t.check(sum > 0.5 and sum < 0.8, "the silver plate is calm (%.2f)" % sum)


static func _draw_smoke(t) -> void:
	# All four draw calls run on a plain canvas, with or without kit art, for a plain, a dark, a raised and an unknown card.
	# A script error in them fails the run (the runner's ScriptErrorLog); the counter proves they ran to the end.
	var map := _map(t, 2)
	var faces := []
	for c: MissionCard in [MissionCard.make("warning", 1, 1), MissionCard.make("hide_faithful", 1, 1, true), MissionCard.make("warning", 1, 2), MissionCard.make("long_night", 3, 3)]:
		faces.append(TarotCard.face(c, "A Name", map.card_text(c), "ruin", true, c.id == "warning"))
	faces[0].merge({"look": "day", "cleared": true, "best": "4:32"}, true)
	faces[2].merge({"look": "night", "cleared": true, "best": "", "unplayed": false}, true)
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
	for p in ["gem", "seal", "seal_cracked", "back", "laurel"]:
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

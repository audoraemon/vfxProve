extends RefCounted
## What people hold at work is in their hands (docs/superpowers/specs/2026-12-31-work-in-their-hands.md): each townsman's own trade, the axe and the broom of
## the chores, the reaper's scythe and the shepherd's crook are drawn in the figures, not laid over them; what they hold is never dyed with their clothes;
## and each shows it only where it is his work.

const TRADES := ["farmer", "merchant_a", "merchant_b", "craft_a", "craft_b", "laborer", "clergy", "bellkeeper", "engineer", "innkeeper", "pedlar", "juggler"]
const CHOPPERS := ["resident_a", "farmer", "laborer", "craft_a", "merchant_a", "engineer", "juggler"]
const SWEEPERS := ["resident_a", "resident_b", "caregiver_a", "caregiver_b", "merchant_b", "craft_b", "farmwife", "maiden", "youth"]
## Drawn from behind too, where the others show their front instead.
const BACK_TOO := {&"sweep": ["youth"]}
const NEW := [&"trade", &"chop", &"sweep", &"crook", &"lean"]


static func run(t) -> void:
	var was := PeopleArt.hd
	PeopleArt.set_hd(true)
	var img: Image = PeopleArt.atlas_for("farmer").get_image()
	if img.is_compressed():
		img.decompress()
	_who(t)
	_drawn(t, img)
	_undyed(t, img)
	_reaper(t, img)
	_where(t)
	_chores(t)
	PeopleArt.set_hd(false)
	t.check(not PeopleArt.has_anim("farmer", 20) and PeopleArt.reap_of("farmer").is_empty() and PeopleArt.frame_count("farmer", &"trade", 0) == PeopleArt.frame_count("farmer", &"work", 0),
		"the older art has none of the new moves, and draws the work instead")
	PeopleArt.set_hd(was)


static func _who(t) -> void:
	var wrong := PackedStringArray()
	for d in PeopleArt._hd_designs:
		for pair: Array in [[&"trade", TRADES], [&"chop", CHOPPERS], [&"sweep", SWEEPERS], [&"crook", ["farmer"]], [&"lean", ["farmer"]]]:
			if PeopleArt.has_anim(d, PeopleArt.ANIMS.find(pair[0])) != (d in pair[1]):
				wrong.append("%s %s" % [d, pair[0]])
	t.check(wrong.is_empty(), "each new move is drawn for those who do it, and for nobody else (%s)" % ", ".join(wrong))
	t.check(PeopleArt.ANIMS.size() == 27 and PeopleArt.ANIMS.find(&"trade") == Person.TRADE_ANIM, "the new moves come after the twenty old ones")


static func _cell(img: Image, d: String, a: StringName, f: int, k: int) -> Image:
	return img.get_region(Rect2i(PeopleArt.frame_rect(d, a, f, k)))


## Every picture has a whole figure on the ground, the facings to the left are the ones to the right mirrored, and the picture changes from one to the next.
static func _drawn(t, img: Image) -> void:
	var bad := PackedStringArray()
	for a: StringName in NEW:
		for d in PeopleArt._hd_designs:
			if not PeopleArt.has_anim(d, PeopleArt.ANIMS.find(a)):
				continue
			var foot := PeopleArt.foot(d)
			var front_only: bool = a in [&"chop", &"sweep"] and not d in BACK_TOO.get(a, [])
			for f in 4:
				var n := PeopleArt.frame_count(d, a, f)
				var changes := 0
				for k in n:
					var cut := _cell(img, d, a, f, k)
					var used := cut.get_used_rect()
					if used.size.y < 17 or used.end.y < int(foot.y):
						bad.append("%s %s %d %d" % [d, a, f, k])
					changes += int(k > 0 and cut.get_data() != _cell(img, d, a, f, k - 1).get_data())
				if changes < (1 if a == &"lean" else 4) or n < 4:
					bad.append("%s %s %d stands still" % [d, a, f])
				if front_only and f >= 2 and PeopleArt.frame_rect(d, a, f, 0) != PeopleArt.frame_rect(d, a, f - 2, 0):
					bad.append("%s %s %d has a back view" % [d, a, f])
				var white := img.get_region(Rect2i(PeopleArt.silhouette_rect(d, a, f, 1)))
				if white.get_used_rect() != _cell(img, d, a, f, 1).get_used_rect():
					bad.append("%s %s %d: his white shape is another's" % [d, a, f])
	t.check(bad.is_empty(), "every picture of the new moves is a whole figure on its feet (%s)" % ", ".join(bad))


## The dye lies on his clothes and nothing else: inside his figure, less than the whole of it, and off the tool, which has colours of its own.
static func _undyed(t, img: Image) -> void:
	var tools := {}
	for hex: String in ["5c6470", "929aa6", "ccd3da", "be842a", "e6b842", "fae074", "945a2c", "7a5a34", "9c7646", "b8905a", "60181e", "862424", "b2342c"]:
		tools[Color(hex).to_rgba32()] = true
	var bad := PackedStringArray()
	for a: StringName in NEW:
		for d in PeopleArt._hd_designs:
			if not PeopleArt.has_anim(d, PeopleArt.ANIMS.find(a)) or not PeopleArt._hd_designs[d].has("cloth"):
				continue
			var info := PeopleArt.info(d + "#woad")
			var c: Vector2 = info[3]
			for f in [0, 2]:
				if f == 2 and a in [&"chop", &"sweep"] and not d in BACK_TOO.get(a, []):
					continue
				for k in PeopleArt.frame_count(d, a, f):
					var row: int = PeopleArt.ANIMS.find(a) * 4 + f
					var from: Vector2 = info[10] + Vector2(k * c.x, (info[11][row >> 2] * 2 + (row >> 1 & 1)) * c.y)
					var cloth := img.get_region(Rect2i(Rect2(from, c)))
					var body := _cell(img, d, a, f, k)
					var on := 0
					var stray := 0
					for y in body.get_height():
						for x in body.get_width():
							if cloth.get_pixel(x, y).a > 0.5:
								on += 1
								stray += int(body.get_pixel(x, y).a < 0.5 or tools.has(body.get_pixel(x, y).to_rgba32()))
					if on < 6 or stray > 0:
						bad.append("%s %s %d %d: %d dyed, %d wrong" % [d, a, f, k, on, stray])
	t.check(bad.is_empty(), "the dye is on the clothes and never on what they hold (%s)" % ", ".join(bad))


static func _reaper(t, img: Image) -> void:
	var r := PeopleArt.reap_of("farmer#woad")
	t.check(not r.is_empty() and r.frames[PeopleArt.Reap.MOW] == 12.0 and r.frames[PeopleArt.Reap.CARRY_SE] >= 6.0 and r.frames[PeopleArt.Reap.CARRY_NE] >= 6.0,
		"the reaper has a whole swing of the scythe and a walk with it on his shoulder")
	if r.is_empty():
		return
	var left := 0
	var right := 0
	var whole := true
	for row in 3:
		for k in int(r.frames[row]):
			var used := img.get_region(Rect2i(int(r.at[0]) + k * 48, int(r.at[1]) + row * 48, 48, 48)).get_used_rect()
			whole = whole and used.size.y >= 17 and used.position.x > 0 and used.end.x < 48
			if row == PeopleArt.Reap.MOW:
				left += int(used.position.x < 14)
				right += int(used.end.x > 36)
	t.check(whole, "no picture of his is cut at its edge")
	t.check(left >= 3 and right >= 3, "the scythe swings to both sides (%d pictures to the left, %d to the right)" % [left, right])


## A farmer hoes in the field and not at the mill or a stall; one who only wears another's looks does not do the other's trade.
static func _where(t) -> void:
	SpriteArt.set_enabled(true)
	var p := Person.new()
	var prof := CitizenProfile.new()
	p.profile = prof
	p.mind = Person.Mind.CALM
	var field: Rect2 = City.current().fields()[0]
	var shows := func(role: int, design: String, place: int, at: Vector2) -> StringName:
		prof.role = role
		p.design_wanted = design
		p.last_place = place
		p.anchor = at
		p._trade_for = Vector2.INF
		var a := p._interact_anim()
		return PeopleArt.ANIMS[a] if a >= 0 else &""
	var far := Vector2(-90.0, -90.0)
	t.check(shows.call(CitizenProfile.Role.FARMER, "farmer", RoutineManager.Place.WORK, field.get_center()) == &"trade", "in the field the farmer hoes")
	t.check(shows.call(CitizenProfile.Role.FARMER, "farmer", RoutineManager.Place.WORK, far) == &"work", "at the mill he works with his hands")
	t.check(shows.call(CitizenProfile.Role.FARMER, "farmer", RoutineManager.Place.ERRAND, field.get_center()) == &"work", "at a stall he holds no hoe")
	t.check(shows.call(CitizenProfile.Role.CRAFT, "craft_a", RoutineManager.Place.WORK, far) == &"trade", "the smith hammers at his work")
	t.check(shows.call(CitizenProfile.Role.WATCHMAN, "bellkeeper", RoutineManager.Place.WORK, far) == &"work", "the watchman, in the bell keeper's looks, does not sweep")
	t.check(shows.call(CitizenProfile.Role.RESIDENT, "resident_a", RoutineManager.Place.WORK, far) == &"work", "who has no trade works as before")
	p.free()


static func _chores(t) -> void:
	var p := Person.new()
	var moves := func(design: String, kind: int) -> StringName:
		p.design_wanted = design
		var a := HouseChores.with_tool(kind, p)
		return PeopleArt.ANIMS[a] if a >= 0 else &""
	t.check(moves.call("resident_a", HouseYards.FIREWOOD) == &"chop" and moves.call("resident_a", HouseChores.DOORSTEP) == &"sweep", "a man of the house splits the wood and sweeps")
	t.check(moves.call("clergy", HouseYards.FIREWOOD) == &"" and moves.call("clergy", HouseChores.DOORSTEP) == &"", "who is not drawn with an axe or a broom does neither")
	t.check(moves.call("bellkeeper", HouseChores.DOORSTEP) == &"trade" and moves.call("farmer", HouseChores.DOORSTEP) == &"", "the bell keeper sweeps with his own broom, and nobody else with his trade")
	p.free()

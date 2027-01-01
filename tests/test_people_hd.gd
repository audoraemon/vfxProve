extends RefCounted
## The sharper people (2026-12-25): off (`-- --sprites=today`), the game reads the people atlas exactly as before; on, the whole town (TOWN) is
## and the war's foot soldiers (WAR) are drawn from their own atlas on 32 px cells, the war's big figures (BIG) from another on 78 px cells that holds
## only the moves they have, and every frame is inside its atlas, solid (no half-transparent pixels) and standing on its foot. Whoever has a move of his own today has it in the sharper art too.

const CITIZENS := ["resident_a", "resident_b", "merchant_a", "merchant_b", "craft_a", "craft_b", "laborer", "caregiver_a", "caregiver_b",
	"farmer", "bellkeeper", "engineer", "clergy"]
const SOLDIERS := ["guard", "marshal", "escort", "rescue"]
const CHILDREN := ["child_a", "child_b", "child_c", "child_d"]
const TOWN := CITIZENS + SOLDIERS + CHILDREN
const HOST := ["crusader_footman", "pikeman", "crossbowman", "flagellant", "war_priest", "standard_bearer"]
const MILITIA := ["shield_veteran", "militia_spear", "militia_archer", "zealot_brawler", "prophet"]
const WAR := HOST + MILITIA
const RIDERS := ["holy_knight", "halcyon_rider", "halcyon_rider_captain"]
const BIG := RIDERS + ["champion"]
const ALL := TOWN + WAR + BIG
const MUST := [&"idle", &"walk", &"run", &"death", &"getup"]
const MUST_WAR := [&"idle", &"death", &"getup"]
## The war's foot soldiers are drawn smaller than the town: they stand in ranks (user, 2026-12-25).
const WAR_SCALE := 0.65
## The big figures keep today's size on the field: a mounted man twice a footman, the Champion a head and a half taller than his men.
const RIDER_SCALE := 0.8
const CHAMPION_SCALE := 0.7


static func run(t) -> void:
	var was := PeopleArt.hd
	PeopleArt.set_hd(false)
	var plain := {}
	for d in ALL:
		plain[d] = [PeopleArt.info(d), PeopleArt.atlas_for(d), PeopleArt.cell_of(d), _own(d)]
		t.check(not PeopleArt.in_hd(d) and PeopleArt.extra_height(d) == 0, "%s wears today's art while the sharper people are off" % d)
	_set_hd(true)
	t.check(PeopleArt.cell() == Vector2(24, 24), "the people atlas's own cell stays 24")
	var img := _image("resident_a")
	var big := _image("champion")
	for d in ALL:
		_design(t, d, plain[d], big if d in BIG else img)
	_big(t, plain, big)
	var files := {}  # the files' own pixels: the import colours the clear pixels at a cell's edge from the row beside it
	for f in ["atlas.png", "big.png"]:
		files[f] = Image.load_from_file(ProjectSettings.globalize_path(PeopleArt.HD_DIR + f))
	for d in ALL:
		_gait(t, d, files["big.png" if d in BIG else "atlas.png"])
	_animals(t)
	_tag(t)
	_size(t)
	_light(t)
	_one_batch(t)
	_unclipped(t)
	_no_key(t, img, TOWN + HOST)
	_no_key(t, big, BIG)
	_key(t, img)
	_set_hd(was)


static func _image(d: String) -> Image:
	var img: Image = PeopleArt.atlas_for(d).get_image()
	if img.is_compressed():
		img.decompress()
	return img


## The moves `d` has art of his own for, one bit each.
static func _own(d: String) -> int:
	var bits := 0
	for i in PeopleArt.ANIMS.size():
		bits |= int(PeopleArt.has_anim(d, i)) << i
	return bits


static func _set_hd(on: bool) -> void:
	PeopleArt.set_hd(on)
	Animal._sheets.clear()


## His shadow lies under his feet: standing and walking, whichever way he faces, its middle is within a step's half of the middle of what is drawn lowest, it
## reaches past the line of his soles and not far, and a child's is narrower than a grown man's.
static func _shadow(t, d: String, img: Image, foot: Vector2) -> void:
	var info := PeopleArt.info(d)
	var k: float = info[7]
	var off := PackedStringArray()
	for a in [&"idle", &"walk"]:
		for f in PeopleArt.Facing.values():
			var under := PeopleArt.under(info, PeopleArt.ANIMS.find(a) * 4 + f, Rect2(-4, -1, 9, 2))
			var n := PeopleArt.frame_count(d, a, f)
			var middle := 0.0
			for j in n:
				var cut := img.get_region(Rect2i(PeopleArt.frame_rect(d, a, f, j)))
				var used := cut.get_used_rect()
				var deep := 4 if cut.get_width() == 32 else 10
				var feet := cut.get_region(Rect2i(0, used.end.y - deep, cut.get_width(), deep)).get_used_rect()
				middle += ((feet.position.x + feet.end.x) * 0.5 - foot.x) * k / n
			if absf(under.get_center().x - middle) > (1.0 if not d in BIG else 3.0) or under.end.y <= 0.0 or under.end.y > 1.0:
				off.append("%s %d: %s, feet at %.1f" % [a, f, under, middle])
	t.check(off.is_empty(), "%s: his shadow lies under his feet (%s)" % [d, "; ".join(off)])
	var wide: float = info[14]
	t.check(wide > 12.0 if d in BIG else wide < 8.0 if d.begins_with("child") else wide <= 9.0, "%s: his shadow is as wide as he is (%.1f)" % [d, wide])


## Every picture from the tall sheets of the people and the war is drawn with clip_uv off: with it on, Godot holds the edges of a rect to half precision, 3
## rows off at the bottom of a sheet 13 000 pixels high, and the lowest row of a man's boots was drawn four times (seen in the game, 2026-12-26; no
## headless check can see it).
static func _unclipped(t) -> void:
	var bad := PackedStringArray()
	for path: String in ["res://src/environment/art/people_art.gd", "res://src/fx/veil/shadow_play.gd", "res://src/fx/veil/veil_cast_looks.gd", "res://src/game/crowd/person.gd",
			"res://src/game/crowd/remains.gd", "res://src/game/crowd/corpse_duty.gd", "res://src/game/ui/tag_outlines.gd", "res://src/game/war/war_rank_layer.gd",
			"res://src/game/war/war_cheer.gd", "res://src/game/war/war_scars.gd", "res://src/game/war/war_ram.gd", "res://src/game/war/war_tower.gd", "res://src/game/war/war_catapult.gd",
			"res://src/game/war/war_shots.gd", "res://src/game/war/war_strays.gd", "res://src/game/town/far_folk.gd"]:
		var text := FileAccess.get_file_as_string(path)
		var found := 0
		var at := text.find("draw_texture_rect_region(")
		while at >= 0:
			found += 1
			var depth := 0
			var end := at
			while end < text.length():
				depth += 1 if text[end] == "(" else -1 if text[end] == ")" else 0
				if text[end] == ")" and depth == 0:
					break
				end += 1
			if not text.substr(at, end - at).ends_with("false, false"):
				bad.append("%s: %s" % [path.get_file(), text.substr(at, 60)])
			at = text.find("draw_texture_rect_region(", end)
		if found == 0:
			bad.append("%s draws nothing any more" % path.get_file())
	t.check(bad.is_empty(), "every picture from the people's and the war's sheets is drawn unclipped (%s)" % "; ".join(bad))


## The moves in which a foot is always on the ground (make_people_hd.py's own list); the others may leave it for a moment, not all along.
const GROUNDED := [&"idle", &"walk", &"lurch", &"talk", &"work", &"trade", &"chop", &"sweep", &"crook", &"lean", &"pray", &"point", &"lookup", &"cower", &"stumble"]


static func _design(t, d: String, plain: Array, img: Image) -> void:
	var cell := Vector2(78, 78) if d in BIG else Vector2(32, 32)
	t.check(PeopleArt.in_hd(d) and PeopleArt.is_big(d) == (d in BIG) and PeopleArt.atlas_for(d) != plain[1] and PeopleArt.cell_of(d) == cell, "%s wears the sharper art" % d)
	var foot := PeopleArt.foot(d)
	var inside := true
	var stands := true
	var floats := PackedStringArray()
	var solid := true
	var filled := true
	for a in PeopleArt.ANIMS:
		if not PeopleArt.has_anim(d, PeopleArt.ANIMS.find(a)):
			continue
		for f in PeopleArt.Facing.values():
			var lowest := 0
			for k in PeopleArt.frame_count(d, a, f):
				var r := PeopleArt.frame_rect(d, a, f, k)
				inside = inside and Rect2(Vector2.ZERO, img.get_size()).encloses(r) and Rect2(Vector2.ZERO, img.get_size()).encloses(PeopleArt.silhouette_rect(d, a, f, k))
				var cut := img.get_region(Rect2i(r))
				var used := cut.get_used_rect()
				filled = filled and used.has_area()
				# A standing move's feet are on the ground point, within the two pixels a step lifts.
				if a == &"idle":
					stands = stands and absi(used.end.y - int(foot.y)) <= 2
				lowest = maxi(lowest, used.end.y)
				if a in GROUNDED and used.end.y < int(foot.y):
					floats.append("%s %d %d" % [a, f, k])
				for p in [used.position, used.get_center(), used.end - Vector2i.ONE]:
					var al := cut.get_pixelv(p).a
					solid = solid and (al < 0.01 or al > 0.99)
			if a in [&"run", &"scream", &"swing", &"douse"] and lowest < int(foot.y):
				floats.append("%s %d all along" % [a, f])
	_shadow(t, d, img, foot)
	t.check(floats.is_empty() or d in BIG, "%s: his feet are on the ground, not in the air over his shadow (%s)" % [d, ", ".join(floats)])
	t.check(inside, "%s: every frame and silhouette is inside the atlas" % d)
	t.check(filled, "%s: no frame of its own is empty" % d)
	t.check(stands, "%s stands on its foot" % d)
	t.check(solid, "%s has no half-transparent pixels" % d)
	for a in (MUST_WAR if d in WAR + BIG else MUST):
		t.check(PeopleArt.has_anim(d, PeopleArt.ANIMS.find(a)), "%s has its own %s" % [d, a])
	var lost := []
	for i in PeopleArt.ANIMS.size():
		if int(plain[3]) >> i & 1 and not PeopleArt.has_anim(d, i):
			lost.append(PeopleArt.ANIMS[i])
	t.check(lost.is_empty(), "%s keeps every move he has today (lost: %s)" % [d, lost])


## A design drawn only walking runs with his walk, and one drawn only running walks with his run, as in today's art: nobody glides over the ground on his standing pose.
static func _gait(t, d: String, img: Image) -> void:
	for pair in [[&"walk", &"run"], [&"run", &"walk"]]:
		if PeopleArt.has_anim(d, PeopleArt.ANIMS.find(pair[0])):
			continue
		var same := true
		for f in 4:
			var n := PeopleArt.frame_count(d, pair[0], f)
			same = same and n == PeopleArt.frame_count(d, pair[1], f)
			for k in n:
				same = same and _cut(img, d, pair[0], f, k).get_data() == _cut(img, d, pair[1], f, k).get_data()
		t.check(same, "%s has no %s of his own and moves with his %s" % [d, pair[0], pair[1]])


## The big figures: only the moves they have are in their texture (a move they have not is their idle, but for a walk or a run: _gait()), no figure is cut at his cell's edge, the charge is not the gallop, a gallop
## moves, the dead lie down, and they are as tall on the field as today's.
static func _big(t, plain: Dictionary, img: Image) -> void:
	var small := PeopleArt.info("pikeman")[9] as PackedInt32Array
	t.check(small == PackedInt32Array(range(PeopleArt.ANIMS.size() * 4)), "a foot soldier's rows are the moves' own numbers")
	for d in BIG:
		var rows := PeopleArt.info(d)[9] as PackedInt32Array
		var held := {}
		var right := true
		var cut := []
		for i in PeopleArt.ANIMS.size():
			for f in 4:
				right = right and (PeopleArt.has_anim(d, i) or PeopleArt.ANIMS[i] in [&"walk", &"run"] or _cut(img, d, PeopleArt.ANIMS[i], f, 0).get_data() == _cut(img, d, &"idle", f, 0).get_data())
				if PeopleArt.has_anim(d, i):
					right = right and not held.has(rows[i * 4 + f])
					held[rows[i * 4 + f]] = true
					for k in PeopleArt.frame_count(d, PeopleArt.ANIMS[i], f):
						var used := img.get_region(Rect2i(PeopleArt.frame_rect(d, PeopleArt.ANIMS[i], f, k))).get_used_rect()
						if used.position.x == 0 or used.position.y == 0 or used.end.x == 78 or used.end.y == 78:
							cut.append("%s %d %d" % [PeopleArt.ANIMS[i], f, k])
		t.check(right, "%s: each move has its own row, and a move he has not shows his idle" % d)
		t.check(cut.is_empty(), "%s: no frame touches its cell's edge (%s)" % [d, cut])
		for f in [PeopleArt.Facing.SE, PeopleArt.Facing.NE]:
			var stand := _cut(img, d, &"idle", f, 0).get_used_rect().size.y
			var last := _cut(img, d, &"death", f, PeopleArt.frame_count(d, &"death", f) - 1).get_used_rect().size.y
			t.check(last * 5 <= stand * 3, "%s: his death ends lying down (%d of %d px, facing %d)" % [d, last, stand, f])
			var gait: StringName = &"walk" if d == "champion" else &"run"
			t.check(PeopleArt.frame_count(d, gait, f) == 8 and _cut(img, d, gait, f, 0).get_data() != _cut(img, d, gait, f, 4).get_data(), "%s: his %s moves (facing %d)" % [d, gait, f])
			t.check(_cut(img, d, &"swing", f, 2).get_data() != _cut(img, d, gait, f, 2).get_data(), "%s: his blow is not his %s (facing %d)" % [d, gait, f])
	# As tall as today's art, feet to the top of the helmet (a lance and a banner stand higher).
	for d in ["holy_knight", "champion"]:
		var was: Texture2D = plain[d][1]
		var info: Array = plain[d][0]
		var old := was.get_image().get_region(Rect2i(Rect2(info[0], info[3]))).get_used_rect().size.y
		var now := _cut(img, d, &"idle", PeopleArt.Facing.SE, 0).get_used_rect().size.y * PeopleArt.HD_SCALE * float(PeopleArt._hd_designs[d].size)
		t.check(absf(now - old) <= 5.0, "%s is drawn as tall as today's (%.0f px, today %d)" % [d, now, old])


static func _cut(img: Image, d: String, a: StringName, f: int, k: int) -> Image:
	return img.get_region(Rect2i(PeopleArt.frame_rect(d, a, f, k)))


static func _animals(t) -> void:
	for b in Animal.DOGS + Animal.CATS:
		var sh := Animal.sheet(b)
		t.check(not sh.is_empty() and sh.tex.resource_path.begins_with(PeopleArt.HD_DIR), "breed %d wears its sharper sheet" % b)
		t.check(int(sh.frames[Animal.Row.WALK_SE]) > 1 and int(sh.frames[Animal.Row.WALK_NE]) > 1 and int(sh.frames[Animal.Row.LIE]) > 1,
			"breed %d walks both ways and lies down" % b)


## A map tag sits over the taller head, and comes down again with today's art.
static func _tag(t) -> void:
	var was_scale := PeopleArt.hd_scale
	PeopleArt.set_hd_scale(1.0)
	var p := Person.new()
	p.soldier = true
	p._design()
	t.check(p.tag_head() == Person.TAG_HEAD_SOLDIER + PeopleArt.extra_height("guard") and PeopleArt.extra_height("guard") >= 4,
		"a guard's tag is raised by his extra height (%.0f)" % p.tag_head())
	_set_hd(false)
	p._design()
	t.check(p.tag_head() == Person.TAG_HEAD_SOLDIER, "and is back at today's height without the sharper art")
	p.free()
	PeopleArt.set_hd_scale(was_scale)
	_set_hd(true)


## At the size they are drawn the sharper people stand as tall as today's, feet on the same spot, whoever draws them.
static func _size(t) -> void:
	t.check(is_equal_approx(PeopleArt.HD_SCALE, 0.75), "the sharper people are drawn at three quarters")
	var was_scale := PeopleArt.hd_scale
	PeopleArt.set_hd_scale(PeopleArt.HD_SCALE)
	for d in ALL:
		var info := PeopleArt.info(d)
		var scale := WAR_SCALE if d in WAR else RIDER_SCALE if d in RIDERS else CHAMPION_SCALE if d == "champion" else 0.75
		var at := Vector2(40, 60)
		var r := PeopleArt.dst(info, at)
		t.check(r.size.is_equal_approx((info[3] as Vector2) * float(info[7])) and absf(float(info[7]) - scale) < 0.001, "%s: the cell is drawn at %.2f" % [d, scale])
		t.check((r.position + (info[2] as Vector2) * float(info[7])).is_equal_approx(at) and Person.sprite_dst(d, at) == r, "%s: his feet stay on the spot" % d)
		# (The captain's plume and the escort's cap stand three pixels over today's heads; everyone else is as tall as before.)
		# A rider's sit over his helmet, not on his horse.
		if d in BIG:
			t.check(PeopleArt.extra_height(d) >= 8 and PeopleArt.extra_height(d) <= 20, "%s: his marks sit over his helmet (%d)" % [d, PeopleArt.extra_height(d)])
		else:
			t.check(PeopleArt.extra_height(d) <= (3 if d in SOLDIERS else 1), "%s: his marks sit where today's do (%d)" % [d, PeopleArt.extra_height(d)])
	_set_hd(false)
	t.check(PeopleArt.scale_of("champion") == 1.0 and PeopleArt.info("champion")[7] == 1.0, "today's art keeps its own size")
	_set_hd(true)
	PeopleArt.set_hd_scale(was_scale)


## His shadow and his rank are painted from the atlas his body is in: from another texture each would split the crowd's draw batch
## (+170 draw calls in the mission bench, 2026-12-25).
static func _one_batch(t) -> void:
	for d in ALL:
		var paint := PeopleArt.paint_of(d)
		var tex: Texture2D = paint[0]
		t.check(tex == PeopleArt.atlas_for(d), "%s: his shadow is painted from his body's atlas" % d)
		var at: Rect2 = paint[1]
		t.check(tex.get_image().get_pixelv(Vector2i(at.position)) == Color.WHITE, "%s: and from a white pixel of it" % d)
	var p := Person.new()
	p.soldier = true
	t.check(p.paint()[0] == PeopleArt.atlas_for(p._design()), "a guard paints from the sharper atlas")
	_set_hd(false)
	t.check(p.paint()[0] == PeopleArt.atlas(), "and from today's without the sharper art")
	p.free()
	_set_hd(true)


## Our militia hold the war's key green in every frame of theirs, front and back, standing and dead: it is where a Crusade paints the god's colour.
static func _key(t, img: Image) -> void:
	for d in MILITIA:
		var without := []
		for anim in [&"idle", &"walk", &"run", &"swing", &"death"]:
			if not PeopleArt.has_anim(d, PeopleArt.ANIMS.find(anim)):
				continue
			for f in [PeopleArt.Facing.SE, PeopleArt.Facing.NE]:
				for k in PeopleArt.frame_count(d, anim, f):
					var cut := img.get_region(Rect2i(PeopleArt.frame_rect(d, anim, f, k)))
					var held := 0
					for y in cut.get_height():
						for x in cut.get_width():
							held += int(WarPalette.is_key(cut.get_pixel(x, y)))
					if held < 3:
						without.append("%s %d %d" % [anim, f, k])
		t.check(without.is_empty(), "%s wears the god's colour in every frame (not in: %s)" % [d, without])


## No townsman and none of Halcyon's host holds the war's key green: a Crusade paints it in the god's colour (WarPalette), the living and the dead alike.
static func _no_key(t, img: Image, designs: Array) -> void:
	for d in designs:
		var held := 0
		for anim in [&"walk", &"run", &"death"]:
			for f in [PeopleArt.Facing.SE, PeopleArt.Facing.NE]:
				for k in PeopleArt.frame_count(d, anim, f):
					var r := Rect2i(PeopleArt.frame_rect(d, anim, f, k))
					var cut := img.get_region(r)
					for y in r.size.y:
						for x in r.size.x:
							held += int(WarPalette.is_key(cut.get_pixel(x, y)))
		t.check(held == 0, "%s holds none of the war's key green (%d)" % [d, held])


## Lamplight on a figure: untouched while dim, eased near a lamp, the lamp's side still the warmer one.
static func _light(t) -> void:
	var tint := Color(1.03, 0.93, 0.8)
	var dim := DummyEnemy.lit(Color(0, 0, 0), 1.0, tint)
	t.check(dim.is_equal_approx(Color(tint.r, tint.g, tint.b)), "no lamp: the evening's own colour")
	var last := 0.0
	var rising := true
	var under := true
	var warm := true
	for i in 21:
		var c := DummyEnemy.lit(Color(1.0, 0.7, 0.35) * (float(i) * 0.1), 1.0, tint)
		var top := maxf(c.r, maxf(c.g, c.b))
		rising = rising and top >= last - 0.0001
		under = under and top <= DummyEnemy.LIGHT_TOP + 0.0001
		warm = warm and is_equal_approx(c.a, 1.0) and c.r >= c.g and c.g >= c.b and c.b > 0.45
		last = top
	t.check(rising and under, "nearer a lamp he is brighter, never past LIGHT_TOP (%.2f)" % last)
	t.check(warm, "he is lit warm, and his blues do not go out")

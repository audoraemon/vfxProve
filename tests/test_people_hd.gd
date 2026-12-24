extends RefCounted
## The sharper people (2026-12-25): off (`-- --sprites=today`), the game reads the people atlas exactly as before; on, the whole town (TOWN) is
## and the war's foot soldiers (WAR) are drawn from their own atlas on 32 px cells, the war's big figures are not touched, and every frame is
## inside the atlas, solid (no half-transparent pixels) and standing on its foot. Whoever has a move of his own today has it in the sharper art too.

const CITIZENS := ["resident_a", "resident_b", "merchant_a", "merchant_b", "craft_a", "craft_b", "laborer", "caregiver_a", "caregiver_b",
	"farmer", "bellkeeper", "engineer", "clergy"]
const SOLDIERS := ["guard", "marshal", "escort", "rescue"]
const CHILDREN := ["child_a", "child_b", "child_c", "child_d"]
const TOWN := CITIZENS + SOLDIERS + CHILDREN
const HOST := ["crusader_footman", "pikeman", "crossbowman", "flagellant", "war_priest", "standard_bearer"]
const MILITIA := ["shield_veteran", "militia_spear", "militia_archer", "zealot_brawler", "prophet"]
const WAR := HOST + MILITIA
const ALL := TOWN + WAR
const TODAY := ["holy_knight", "champion"]
const MUST := [&"idle", &"walk", &"run", &"death", &"getup"]
const MUST_WAR := [&"idle", &"death", &"getup"]
## The war's foot soldiers are drawn smaller than the town: they stand in ranks (user, 2026-12-25).
const WAR_SCALE := 0.65


static func run(t) -> void:
	var was := PeopleArt.hd
	PeopleArt.set_hd(false)
	var plain := {}
	for d in ALL + TODAY:
		plain[d] = [PeopleArt.info(d), PeopleArt.atlas_for(d), PeopleArt.cell_of(d), _own(d)]
		t.check(not PeopleArt.in_hd(d) and PeopleArt.extra_height(d) == 0, "%s wears today's art while the sharper people are off" % d)
	_set_hd(true)
	for d in TODAY:
		t.check(PeopleArt.atlas_for(d) == plain[d][1] and PeopleArt.info(d)[0] == plain[d][0][0] and PeopleArt.cell_of(d) == plain[d][2],
			"%s, who has no sharper art, keeps today's" % d)
	t.check(PeopleArt.cell() == Vector2(24, 24), "the people atlas's own cell stays 24")
	var img: Image = PeopleArt.atlas_for("resident_a").get_image()
	if img.is_compressed():
		img.decompress()
	for d in ALL:
		_design(t, d, plain[d], img)
	_animals(t)
	_tag(t)
	_size(t)
	_light(t)
	_one_batch(t)
	_no_key(t, img)
	_key(t, img)
	_set_hd(was)


## The moves `d` has art of his own for, one bit each.
static func _own(d: String) -> int:
	var bits := 0
	for i in PeopleArt.ANIMS.size():
		bits |= int(PeopleArt.has_anim(d, i)) << i
	return bits


static func _set_hd(on: bool) -> void:
	PeopleArt.set_hd(on)
	Animal._sheets.clear()


static func _design(t, d: String, plain: Array, img: Image) -> void:
	t.check(PeopleArt.in_hd(d) and PeopleArt.atlas_for(d) != plain[1] and PeopleArt.cell_of(d) == Vector2(32, 32), "%s wears the sharper art" % d)
	var foot := PeopleArt.foot(d)
	var inside := true
	var stands := true
	var solid := true
	var filled := true
	for a in PeopleArt.ANIMS:
		if not PeopleArt.has_anim(d, PeopleArt.ANIMS.find(a)):
			continue
		for f in PeopleArt.Facing.values():
			for k in PeopleArt.frame_count(d, a, f):
				var r := PeopleArt.frame_rect(d, a, f, k)
				inside = inside and Rect2(Vector2.ZERO, img.get_size()).encloses(r) and Rect2(Vector2.ZERO, img.get_size()).encloses(PeopleArt.silhouette_rect(d, a, f, k))
				var cut := img.get_region(Rect2i(r))
				var used := cut.get_used_rect()
				filled = filled and used.has_area()
				# A standing move's feet are on the ground point, within the two pixels a step lifts.
				if a == &"idle":
					stands = stands and absi(used.end.y - int(foot.y)) <= 2
				for p in [used.position, used.get_center(), used.end - Vector2i.ONE]:
					var al := cut.get_pixelv(p).a
					solid = solid and (al < 0.01 or al > 0.99)
	t.check(inside, "%s: every frame and silhouette is inside the atlas" % d)
	t.check(filled, "%s: no frame of its own is empty" % d)
	t.check(stands, "%s stands on its foot" % d)
	t.check(solid, "%s has no half-transparent pixels" % d)
	for a in (MUST_WAR if d in WAR else MUST):
		t.check(PeopleArt.has_anim(d, PeopleArt.ANIMS.find(a)), "%s has its own %s" % [d, a])
	var lost := []
	for i in PeopleArt.ANIMS.size():
		if int(plain[3]) >> i & 1 and not PeopleArt.has_anim(d, i):
			lost.append(PeopleArt.ANIMS[i])
	t.check(lost.is_empty(), "%s keeps every move he has today (lost: %s)" % [d, lost])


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
		var scale := WAR_SCALE if d in WAR else 0.75
		var at := Vector2(40, 60)
		var r := PeopleArt.dst(info, at)
		t.check(r.size.is_equal_approx((info[3] as Vector2) * float(info[7])) and absf(float(info[7]) - scale) < 0.001, "%s: the cell is drawn at %.2f" % [d, scale])
		t.check((r.position + (info[2] as Vector2) * float(info[7])).is_equal_approx(at) and Person.sprite_dst(d, at) == r, "%s: his feet stay on the spot" % d)
		# (The captain's plume and the escort's cap stand three pixels over today's heads; everyone else is as tall as before.)
		t.check(PeopleArt.extra_height(d) <= (3 if d in SOLDIERS else 1), "%s: his marks sit where today's do (%d)" % [d, PeopleArt.extra_height(d)])
	t.check(PeopleArt.scale_of("champion") == 1.0 and PeopleArt.info("champion")[7] == 1.0, "today's art keeps its own size")
	PeopleArt.set_hd_scale(was_scale)


## His shadow and his rank are painted from the atlas his body is in: from another texture each would split the crowd's draw batch
## (+170 draw calls in the mission bench, 2026-12-25).
static func _one_batch(t) -> void:
	for d in ALL + TODAY:
		var paint := PeopleArt.paint_of(d)
		var tex: Texture2D = paint[0]
		var war: bool = PeopleArt.atlas_for(d) == PeopleArt.war_atlas()
		t.check(tex == (PeopleArt.atlas() if war else PeopleArt.atlas_for(d)), "%s: his shadow is painted from his body's atlas" % d)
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
static func _no_key(t, img: Image) -> void:
	for d in TOWN + HOST:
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

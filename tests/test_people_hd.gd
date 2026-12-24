extends RefCounted
## The sharper people (pilot, 2026-12-25): off, the game reads the people atlas exactly as before; on (`-- --sprites=hd`), the designs in
## assets/pixellab/people_hd are drawn from their own atlas on 32 px cells, everyone else is not touched, and every frame is inside the atlas,
## solid (no half-transparent pixels) and standing on its foot.

const PILOT := ["resident_a", "guard", "clergy", "child_a"]
const MUST := [&"idle", &"walk", &"run", &"death", &"getup", &"scream"]


static func run(t) -> void:
	var was := PeopleArt.hd
	PeopleArt.set_hd(false)
	var plain := {}
	for d in PILOT + ["merchant_a", "champion"]:
		plain[d] = [PeopleArt.info(d), PeopleArt.atlas_for(d), PeopleArt.cell_of(d)]
		t.check(not PeopleArt.in_hd(d) and PeopleArt.extra_height(d) == 0, "%s wears today's art while the sharper people are off" % d)
	_set_hd(true)
	for d in ["merchant_a", "champion"]:
		t.check(PeopleArt.atlas_for(d) == plain[d][1] and PeopleArt.info(d)[0] == plain[d][0][0] and PeopleArt.cell_of(d) == plain[d][2],
			"%s, who has no sharper art, keeps today's" % d)
	t.check(PeopleArt.cell() == Vector2(24, 24), "the people atlas's own cell stays 24")
	var img: Image = PeopleArt.atlas_for("resident_a").get_image()
	if img.is_compressed():
		img.decompress()
	for d in PILOT:
		_design(t, d, plain[d], img)
	_animals(t)
	_tag(t)
	_size(t)
	_light(t)
	_set_hd(was)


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
	for a in MUST:
		t.check(PeopleArt.has_anim(d, PeopleArt.ANIMS.find(a)), "%s has its own %s" % [d, a])


static func _animals(t) -> void:
	for b in [Animal.Breed.HOUND, Animal.Breed.TABBY]:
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
	for d in PILOT:
		var info := PeopleArt.info(d)
		var at := Vector2(40, 60)
		var r := PeopleArt.dst(info, at)
		t.check(r.size.is_equal_approx((info[3] as Vector2) * 0.75), "%s: the cell is drawn at three quarters" % d)
		t.check((r.position + (info[2] as Vector2) * 0.75).is_equal_approx(at) and Person.sprite_dst(d, at) == r, "%s: his feet stay on the spot" % d)
		t.check(PeopleArt.extra_height(d) <= 1, "%s: his marks sit where today's do (%d)" % [d, PeopleArt.extra_height(d)])
	t.check(PeopleArt.scale_of("resident_b") == 1.0 and PeopleArt.info("resident_b")[7] == 1.0, "today's art keeps its own size")
	PeopleArt.set_hd_scale(was_scale)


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

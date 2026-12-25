extends RefCounted
## Clothes in other colours (PeopleArt.DYES): a dyed design is the same person in every table, and his clothes lie on his body in every move.


static func run(t) -> void:
	var was := PeopleArt.dyes
	t.check(not PeopleArt.dyes and PeopleArt.dyed("resident_b", 1) == "resident_b", "headless nobody is dyed, so a suite meets the plain designs")
	PeopleArt.dyes = true
	_names(t)
	_colours(t)
	_on_the_body(t)
	_worn(t)
	PeopleArt.dyes = was


static func _cloth() -> Array:
	return PeopleArt.CITIZEN.reduce(func(all: Array, looks: Array) -> Array:
		for d: String in looks:
			if not d in all and PeopleArt.in_hd(d) and PeopleArt.dyed(d, 1) != d:
				all.append(d)
		return all, [])


static func _names(t) -> void:
	t.check(_cloth().size() == 14, "fourteen looks have clothes to dye (%d)" % _cloth().size())
	for d: String in ["clergy", "bellkeeper", "guard", "holy_knight"]:
		t.check(PeopleArt.dyed(d, 3) == d, "%s keeps his own colours" % d)
	var plain := PeopleArt.info("resident_b")
	var dyed := PeopleArt.info("resident_b#moss")
	t.check(PeopleArt.has("resident_b#moss") and PeopleArt.in_hd("resident_b#moss"), "a dyed design is there")
	t.check(plain.slice(0, 10) == dyed.slice(0, 10), "with the body, the frames and the size of the plain one")
	t.check(plain[10] == Vector2.INF and dyed[10] != Vector2.INF and dyed[12] == PeopleArt.DYES["moss"], "and clothes of its own")
	t.check(PeopleArt.head_y("child_a#woad") == PeopleArt.head_y("child_a") and PeopleArt.scale_of("child_a#woad") == PeopleArt.scale_of("child_a")
		and PeopleArt.extra_height("child_a#woad") == PeopleArt.extra_height("child_a") and PeopleArt.has_anim("child_a#woad", 9) == PeopleArt.has_anim("child_a", 9),
		"as tall as the plain one, with the same moves")
	t.check(PeopleArt.info("resident_b#no such dye")[10] == Vector2.INF, "a dye nobody knows is no dye")


static func _colours(t) -> void:
	var seen := {}
	for n in PeopleArt.DYES.size():
		seen[PeopleArt.dyed("resident_a", n)] = true
	t.check(seen.size() == PeopleArt.DYES.size(), "ten neighbours in ten colours")


## Every clothes frame is on opaque pixels of the body frame it is drawn over (mirrored for the views that face left), and a walk never loses its clothes.
static func _on_the_body(t) -> void:
	var atlas := Image.load_from_file(ProjectSettings.globalize_path(PeopleArt.HD_DIR + "atlas.png"))
	var off := 0
	var bare := 0
	for d: String in _cloth():
		var info := PeopleArt.info(d + "#moss")
		for anim in 17:
			for facing in 4:
				var row := anim * 4 + facing
				for f in int(info[4][row]):
					var body := Vector2i((info[0] as Vector2) + Vector2(f * 32, info[9][row] * 32))
					var cloth := Vector2i((info[10] as Vector2) + Vector2(f * 32, (info[11][anim] * 2 + (facing >> 1)) * 32))
					var some := 0
					for y in 32:
						for x in 32:
							if atlas.get_pixel(cloth.x + x, cloth.y + y).a > 0.5:
								some += 1
								off += int(atlas.get_pixel(body.x + (31 - x if facing & 1 == 1 else x), body.y + y).a < 0.5)
					bare += int(some < 4)  # (a child crouching behind its arms shows four)
	t.check(off == 0, "no clothes beside a body (%d pixels)" % off)
	t.check(bare == 0, "and no frame without clothes (%d)" % bare)


## A townsman is dyed, one with a part to play is not.
static func _worn(t) -> void:
	var made := preload("res://tests/test_clear_mind.gd")._setup()
	var crowd: Crowd = made[0]
	PeopleArt.set_hd(PeopleArt.hd)  # (the looks are worked out anew)
	var looks := {}
	for p: Person in crowd.citizens:
		looks[p._design()] = true
	t.check(looks.size() > 30, "a town wears %d looks" % looks.size())
	t.check(crowd.soldiers.all(func(p: Person) -> bool: return not "#" in p._design()), "no soldier is dyed")
	var someone: Person = crowd.citizens.filter(func(p: Person) -> bool: return "#" in p._design())[0]
	someone.design_wanted = "resident_b"
	t.check(someone._design() == "resident_b", "who has a part to play wears what he is known by")
	preload("res://tests/test_clear_mind.gd")._done(made)

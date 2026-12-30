extends RefCounted
## The PixelLab war atlas (Crusade War Task 12, spec 10, CW22, CW23, CW29): eleven war designs beside the town's blocks in the people atlas
## and the mounted knight, the Champion and the Battering Ram's sheet in the second atlas (assets/pixellab/war, 48 px cells). Checks the
## key green (#3cff3c and its two shades) survives the import exactly on the militia and appears on nobody else, every design resolves to
## itself, every clip the war asks for has frames in all four facings (mirrors counted), the cells, and that the town's manifest entries
## are as they were. Headless: it reads the imported textures, so the key pixels are checked after the engine's own import.

const WAR_NAMES := ["crusader_footman", "pikeman", "crossbowman", "holy_knight", "flagellant", "war_priest", "standard_bearer",
	"champion", "militia_spear", "militia_archer", "zealot_brawler", "shield_veteran", "prophet", "halcyon_rider", "halcyon_rider_captain"]
const MILITIA := ["militia_spear", "militia_archer", "zealot_brawler", "shield_veteran", "prophet"]
const BIG := ["holy_knight", "champion", "halcyon_rider", "halcyon_rider_captain"]
## The clips every war design must hold in all four facings (the animations Person plays for a soldier on the field).
const CLIPS := [&"idle", &"walk", &"run", &"swing", &"death", &"getup"]
## Designs with art of their own for the attack (the swing row): the standard bearer and the Prophet carry banners and never strike.
const NO_SWING := ["standard_bearer", "prophet"]
const KEY_SHADES := [Vector3i(60, 255, 60), Vector3i(40, 200, 40), Vector3i(25, 140, 25)]
## A hash of the town's 21 design entries, the white square and the cell in the people manifest as they were before Task 12.
const TOWN_DIGEST := 1264447354


static func run(t) -> void:
	var was := PeopleArt.hd
	PeopleArt.set_hd(false)  # (this suite is about today's two atlases; the sharper foot soldiers are test_people_hd's)
	_resolve(t)
	_cells(t)
	_clips(t)
	_town_unchanged(t)
	_crew(t)
	_import_settings(t)
	_keys(t)
	_person(t)
	_ram(t)
	_objects(t)
	_riders(t)
	PeopleArt.set_hd(was)


static func _resolve(t) -> void:
	for n in WAR_NAMES:
		t.check(PeopleArt.has(n) and PeopleArt.design_named(n, true) == n and PeopleArt.design_named(n, false) == n,
			"'%s' resolves to itself" % n)
		t.check(not PeopleArt.STAND_INS.has(n), "'%s' needs no stand-in" % n)
	t.check(PeopleArt.war_atlas() != null and not PeopleArt.ram_sheet().is_empty(), "the war atlas and the ram's sheet are loaded")


static func _cells(t) -> void:
	t.check(PeopleArt.cell() == Vector2(24, 24), "the people atlas's cell stays 24")
	t.check(int(PeopleArt.manifest().cell[0]) == 24 and int(PeopleArt.manifest().cell[1]) == 24, "and so does its manifest's")
	for n in WAR_NAMES:
		var want := Vector2(48, 48) if BIG.has(n) else Vector2(24, 24)
		var info := PeopleArt.info(n)
		t.check(PeopleArt.cell_of(n) == want and info[3] == want, "'%s' is on %s cells" % [n, want])
		t.check(info[6] == PeopleArt.atlas_for(n) and info[6] == (PeopleArt.war_atlas() if BIG.has(n) else PeopleArt.atlas()),
			"'%s' is drawn from the %s atlas" % [n, "war" if BIG.has(n) else "people"])
		var foot: Vector2 = info[2]
		t.check(Rect2(Vector2.ZERO, want).has_point(foot - Vector2(0, 1)), "'%s' stands inside its cell (foot %s)" % [n, foot])


static func _clips(t) -> void:
	for n in WAR_NAMES:
		var tex: Texture2D = PeopleArt.atlas_for(n)
		var size := Rect2(Vector2.ZERO, tex.get_size())
		var ok := true
		var mirrored := true
		for anim in CLIPS:
			for f in 4:
				var k := PeopleArt.frame_count(n, anim, f)
				ok = ok and k > 0 and k <= 8
				for i in k:
					ok = ok and size.encloses(PeopleArt.frame_rect(n, anim, f, i)) and size.encloses(PeopleArt.silhouette_rect(n, anim, f, i))
			mirrored = mirrored and PeopleArt.frame_count(n, anim, PeopleArt.Facing.SW) == PeopleArt.frame_count(n, anim, PeopleArt.Facing.SE) \
				and PeopleArt.frame_count(n, anim, PeopleArt.Facing.NW) == PeopleArt.frame_count(n, anim, PeopleArt.Facing.NE)
		t.check(ok, "'%s' has frames in the atlas for idle, walk, run, swing, death and getup in all four facings" % n)
		t.check(mirrored, "'%s' counts its SW and NW as the SE and NE mirrored" % n)
		var own := int(PeopleArt.info(n)[5])
		for a in [&"death", &"getup"]:
			t.check((own >> PeopleArt.ANIMS.find(a)) & 1 == 1, "'%s' has its own %s" % [n, a])
		# A design drawn only walking runs with it, and one drawn only running (the flagellant, the brawler, the knight's gallop) walks with it.
		t.check((own >> PeopleArt.ANIMS.find(&"walk")) & 1 == 1 or (own >> PeopleArt.ANIMS.find(&"run")) & 1 == 1, "'%s' has its own walk or run" % n)
		t.check((BIG.has(n) and n == "holy_knight") or (own >> PeopleArt.ANIMS.find(&"idle")) & 1 == 1, "'%s' has its own idle (the knight, drawn mounted and moving only, stands on its rotation image)" % n)
		t.check(((own >> PeopleArt.ANIMS.find(&"swing")) & 1 == 1) == not NO_SWING.has(n), "'%s' has its own swing unless it carries a banner" % n)
	t.check((int(PeopleArt.info("war_priest")[5]) >> PeopleArt.ANIMS.find(&"pray")) & 1 == 1, "the war priest's chant is his pray")
	# The art is there, not blank: an own row's last frame has opaque pixels.
	for n in ["crusader_footman", "holy_knight", "champion", "militia_archer"]:
		var img := PeopleArt.atlas_for(n).get_image()
		var swing := Rect2i(PeopleArt.frame_rect(n, &"swing", PeopleArt.Facing.SE, 2))
		t.check(not img.get_region(swing).is_invisible(), "'%s' swing frame 2 is drawn" % n)


## The town's entries in the people manifest are exactly what they were (their block, silhouette, foot, frame counts and own bits).
static func _town_unchanged(t) -> void:
	var designs: Dictionary = PeopleArt.manifest().designs
	var town := {}
	for k in designs:
		if not WAR_NAMES.has(k):
			town[k] = designs[k]
	t.check(town.size() == 21, "the town still has its 21 designs (%d)" % town.size())
	var digest := JSON.stringify({"cell": PeopleArt.manifest().cell, "white": PeopleArt.manifest().white, "designs": town}, "", true).hash()
	t.check(digest == TOWN_DIGEST, "the town's manifest entries, the white square and the cell are as before (digest %d)" % digest)
	var inside := true
	for n in WAR_NAMES:
		if not BIG.has(n):
			inside = inside and designs[n].block[0] >= 1152 and designs[n].sil[0] >= 1152
	t.check(inside, "the eleven 24 px war designs sit beside the town's blocks (x >= 1152)")


## The designs (all but the footman) whose blocks and silhouettes Crusade War 4 C3 left exactly as they were, and a hash of their pixels in the people atlas as C3 found them.
const OTHER_DESIGNS := ["bellkeeper", "caregiver_a", "caregiver_b", "child_a", "child_b", "child_c", "child_d", "clergy", "craft_a", "craft_b", "crossbowman", "engineer", "escort", "farmer",
	"flagellant", "guard", "laborer", "marshal", "merchant_a", "merchant_b", "militia_archer", "militia_spear", "pikeman", "prophet", "rescue", "resident_a", "resident_b", "shield_veteran",
	"standard_bearer", "war_priest", "zealot_brawler"]
const OTHER_CELLS_DIGEST := "38776fcbe810e357747499e8bc8ffad836187346b48196c99f8a079cccc70553"  # sha256 of the png's RGBA8 pixels (block then sil, in the list's order, 192 x 1632 each); the same hash of the atlas before C3


## CW4 C3: the footman's sheet owns the crew clips (push, haul, load: ANIMS 17-19, three more rows of his block, his silhouettes moved down below them); his 17 old rows and every other
## design's cells are the pixels they were.
static func _crew(t) -> void:
	var m := PeopleArt.manifest()
	var designs: Dictionary = m.designs
	var d: Dictionary = designs["crusader_footman"]
	var cell := int(m.cell[0])
	var rows := 20 * 4  # (the moves up to the crews' own: what came later is in the sharper art only)
	t.check(int(d.sil[1]) >= int(d.block[1]) + rows * cell and int(d.sil[0]) == int(d.block[0]), "the footman's silhouettes start below his %d rows (y %d)" % [rows, int(d.sil[1])])
	var frames: Dictionary = d.frames
	var counts := {"push": 6, "haul": 6, "load": 5}
	for mv in counts:
		var ok: bool = frames.has(mv)
		if ok:
			for dir in PeopleArt.DIR_NAMES:
				ok = ok and int(frames[mv][dir]) == int(counts[mv])
		t.check(ok, "the footman's %s has %d frames in each of four facings" % [mv, counts[mv]])
		t.check((int(d.own) >> PeopleArt.ANIMS.find(StringName(mv))) & 1 == 1, "the footman owns %s (own bit)" % mv)
	var img := PeopleArt.atlas().get_image()
	var aligned := true
	for anim in 20:
		for f in 4:
			var row := anim * 4 + f
			var n := PeopleArt.frame_count("crusader_footman", PeopleArt.ANIMS[anim], f)
			var last := PeopleArt.frame_rect("crusader_footman", PeopleArt.ANIMS[anim], f, n - 1)
			var sil := PeopleArt.silhouette_rect("crusader_footman", PeopleArt.ANIMS[anim], f, n - 1)
			var a := img.get_region(Rect2i(last))
			var b := img.get_region(Rect2i(sil))
			for y in cell:
				for x in cell:
					if (a.get_pixel(x, y).a > 0.0) != (b.get_pixel(x, y).a > 0.0):
						aligned = false
	t.check(aligned, "every footman cell's silhouette marks the same pixels, the crew rows included")
	var other := true
	for n in WAR_NAMES:
		if n != "crusader_footman" and not BIG.has(n):
			other = other and not (designs[n].frames as Dictionary).has("push")
	t.check(other, "no other design has crew rows (they draw `work` or what they did)")
	var raw := Image.load_from_file(ProjectSettings.globalize_path("res://assets/pixellab/people/atlas.png"))  # the file's own pixels, not the import's
	raw.convert(Image.FORMAT_RGBA8)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for n in OTHER_DESIGNS:
		var e: Dictionary = designs[n]
		for key in ["block", "sil"]:
			var r := Rect2i(int(e[key][0]), int(e[key][1]), 8 * cell, 68 * cell)
			ctx.update(raw.get_region(r).get_data())
	var h := ctx.finish().hex_encode()
	t.check(h == OTHER_CELLS_DIGEST, "every other design's block and silhouette cells are the pixels they were (sha256 %s)" % h)


static func _import_settings(t) -> void:
	for path in ["res://assets/pixellab/people/atlas.png.import", "res://assets/pixellab/war/atlas.png.import"]:
		var text := FileAccess.get_file_as_string(path)
		t.check(text.contains("compress/mode=0") and text.contains("process/premult_alpha=false") and text.contains("mipmaps/generate=false"),
			"%s imports lossless, unpremultiplied, without mipmaps (the key's pixels stay exact)" % path.get_file().get_basename())


static func _is_key_bytes(r: int, g: int, b: int, a: int) -> bool:
	if a == 0 or g <= r or g <= b:
		return false
	return WarPalette.is_key(Color8(r, g, b, a))


## Key pixels of one cell's frames (n frames from `from`) as {count, off, bad}: off = a key pixel that is not one of the three shades.
static func _count_keys(data: PackedByteArray, width: int, rect: Rect2i, acc: Dictionary) -> void:
	for y in range(rect.position.y, rect.end.y):
		var base := (y * width + rect.position.x) * 4
		for x in rect.size.x:
			var o := base + x * 4
			var a := data[o + 3]
			if a != 0 and _is_key_bytes(data[o], data[o + 1], data[o + 2], a):
				acc.count += 1
				if not KEY_SHADES.has(Vector3i(data[o], data[o + 1], data[o + 2])) or a != 255:
					acc.off += 1


static func _design_keys(n: String) -> Dictionary:
	var tex := PeopleArt.atlas_for(n)
	var img := tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	var data := img.get_data()
	var acc := {"count": 0, "off": 0}
	for anim in PeopleArt.ANIMS:
		if not PeopleArt._entry(n).frames.has(String(anim)):
			continue  # no such row in his atlas: Person draws another move for it (has_anim())
		for f in 4:
			for i in PeopleArt.frame_count(n, anim, f):
				_count_keys(data, img.get_width(), Rect2i(PeopleArt.frame_rect(n, anim, f, i)), acc)
	return acc


## CW29: the key green is the militia's and nobody else's, and what the engine imported still has its exact shades.
static func _keys(t) -> void:
	for n in WAR_NAMES:
		var k := _design_keys(n)
		if MILITIA.has(n):
			t.check(k.count > 100 and k.off == 0, "'%s' has key green, exactly the key's three shades, after the import (%d pixels, %d off)" % [n, k.count, k.off])
		else:
			t.check(k.count == 0, "'%s' has no key-green pixel (%d)" % [n, k.count])
	for n in ["resident_a", "resident_b", "guard", "escort", "marshal", "rescue", "farmer", "laborer", "clergy", "knight_none"]:
		if PeopleArt.has(n):
			var k := _design_keys(n)
			t.check(k.count == 0, "the town's '%s' has no key-green pixel (%d)" % [n, k.count])
	# The ram's sheet and the shader's own arithmetic over the three shades.
	var sheet := PeopleArt.ram_sheet()
	var img := PeopleArt.war_atlas().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var acc := {"count": 0, "off": 0}
	_count_keys(img.get_data(), img.get_width(), Rect2i(Vector2i(sheet.origin[0], 0), Vector2i(img.get_width() - int(sheet.origin[0]), img.get_height())), acc)
	t.check(acc.count == 0, "the object sheets (ram, tower, catapult) have no key-green pixel (%d)" % acc.count)
	for s in KEY_SHADES:
		var px := Color8(s.x, s.y, s.z)
		t.check(WarPalette.is_key(px), "the key shade %s is a key pixel" % [s])
	t.check(WarPalette.remap(Color8(60, 255, 60), Color("ff0000")).is_equal_approx(Color("ff0000")), "the key green becomes the god's colour exactly")


## A person of a big design draws from the war atlas, a small one from the people's; the overlays read the same atlas.
static func _person(t) -> void:
	var p := Person.new()
	p.soldier = true
	for n in ["champion", "holy_knight", "militia_spear", "crusader_footman"]:
		p.design_wanted = n
		p._design()
		t.check(p._design_info[6] == PeopleArt.atlas_for(n), "a Person wearing '%s' reads its frames from its own atlas" % n)
	p.free()


static func _ram(t) -> void:
	var sheet := PeopleArt.ram_sheet()
	var size := PeopleArt.war_atlas().get_size()
	var img := PeopleArt.war_atlas().get_image()
	for clip in ["roll", "hit", "wrecked"]:
		var n := int(sheet.rows[clip].frames)
		t.check(n == 8, "the ram's %s has %d frame(s)" % [clip, n])
		for side in ["se", "sw"]:
			var row := int(sheet.rows[clip][side])
			var ok := true
			for i in n:
				var r := Rect2i(Vector2i(sheet.origin[0] + i * 48, sheet.origin[1] + row * 48), Vector2i(48, 48))
				var s := Rect2i(Vector2i(sheet.sil[0] + i * 48, sheet.sil[1] + row * 48), Vector2i(48, 48))
				ok = ok and Rect2i(Vector2i.ZERO, Vector2i(size)).encloses(r) and Rect2i(Vector2i.ZERO, Vector2i(size)).encloses(s) \
					and not img.get_region(r).is_invisible() and not img.get_region(s).is_invisible()
			t.check(ok, "the ram's %s (%s) frames and silhouettes are in the atlas and drawn" % [clip, side])
	t.check(sheet.foot[1] > 30 and sheet.foot[1] < 48, "the ram's foot is on the wheels (%s)" % [sheet.foot])
	var ram := WarRam.new()
	ram.setup(null, null, PackedVector2Array([Vector2(0, 0), Vector2(10, 0)]))
	t.check(not ram._faces_left(), "a ram on the road east faces the south-east sheet")
	ram.free()


## CW2 art (spec 10 A1, A2): the siege tower's and the catapult's object sheets: every clip and side in the atlas, drawn, with a silhouette under it.
static func _objects(t) -> void:
	var size := Vector2i(PeopleArt.war_atlas().get_size())
	var img := PeopleArt.war_atlas().get_image()
	var want := {"tower": [Vector2i(64, 64), {"roll": 9, "wrecked": 9, "docked": 1}], "catapult": [Vector2i(48, 48), {"loaded": 1, "throw": 9, "wrecked": 9}]}
	for name in want:
		var sheet: Dictionary = PeopleArt.tower_sheet() if name == "tower" else PeopleArt.catapult_sheet()
		t.check(not sheet.is_empty(), "the war atlas has the %s's sheet" % name)
		if sheet.is_empty():
			continue
		var cell: Vector2i = want[name][0]
		t.check(Vector2i(int(sheet.cell[0]), int(sheet.cell[1])) == cell, "the %s's cell is %s" % [name, cell])
		for clip in want[name][1]:
			t.check(int(sheet.rows[clip].frames) == want[name][1][clip], "the %s's %s has %d frame(s)" % [name, clip, want[name][1][clip]])
			for side in ["se", "sw"]:
				var row := int(sheet.rows[clip][side])
				var ok := true
				for i in int(sheet.rows[clip].frames):
					var r := Rect2i(Vector2i(sheet.origin[0], sheet.origin[1]) + Vector2i(i, row) * cell, cell)
					var s := Rect2i(Vector2i(sheet.sil[0], sheet.sil[1]) + Vector2i(i, row) * cell, cell)
					ok = ok and Rect2i(Vector2i.ZERO, size).encloses(r) and Rect2i(Vector2i.ZERO, size).encloses(s) \
						and not img.get_region(r).is_invisible() and not img.get_region(s).is_invisible()
				t.check(ok, "the %s's %s (%s) frames and silhouettes are in the atlas and drawn" % [name, clip, side])
		t.check(float(sheet.foot[1]) > cell.y * 0.6 and float(sheet.foot[1]) < cell.y, "the %s's foot is on its base (%s)" % [name, sheet.foot])
	# The works' sprites are in the War Field atlas, the lit pot bottom-aligned with the unlit.
	for n in ["stakes_a", "stakes_b", "oil_pot_unlit", "oil_pot_lit", "barricade_whole", "barricade_broken"]:
		t.check(WarFieldAtlas.has(n) and WarFieldAtlas.rect(n).size.x > 0.0, "the War Field atlas has '%s'" % n)
	t.check(WarFieldAtlas.rect("oil_pot_lit").size.y - WarFieldAtlas.anchor("oil_pot_lit").y == WarFieldAtlas.rect("oil_pot_unlit").size.y - WarFieldAtlas.anchor("oil_pot_unlit").y,
		"the lit pot stands on the same foot as the unlit")
	t.check(WarFieldAtlas.rect("oil_pot_lit").size.y > WarFieldAtlas.rect("oil_pot_unlit").size.y, "the lit pot is the taller (it holds the wick's flame)")
	# The sides are mirrors: the south-east tower's still is the south-west's flipped.
	var sheet: Dictionary = PeopleArt.tower_sheet()
	var a := img.get_region(Rect2i(Vector2i(sheet.origin[0], sheet.origin[1]) + Vector2i(0, int(sheet.rows.docked.sw)) * 64, Vector2i(64, 64)))
	var b := img.get_region(Rect2i(Vector2i(sheet.origin[0], sheet.origin[1]) + Vector2i(0, int(sheet.rows.docked.se)) * 64, Vector2i(64, 64)))
	b.flip_x()
	var same := true
	for y in 64:
		for x in 64:
			var pa := a.get_pixel(x, y)
			var pb := b.get_pixel(x, y)
			same = same and (pa.a == 0.0 and pb.a == 0.0 or pa.is_equal_approx(pb))
	t.check(same, "the tower's south-east side is its south-west flipped")


## CW2 art (A3, A4): the riders' clips in the 48 px war atlas, eight frames, charge and death distinct from the gallop, both diagonals drawn.
static func _riders(t) -> void:
	for n in ["halcyon_rider", "halcyon_rider_captain"]:
		for anim in [&"idle", &"run", &"swing", &"death"]:
			for f in [PeopleArt.Facing.SE, PeopleArt.Facing.NE]:
				t.check(PeopleArt.frame_count(n, anim, f) == 8, "'%s' %s %s has 8 frames" % [n, anim, PeopleArt.DIR_NAMES[f]])
		var img := PeopleArt.atlas_for(n).get_image()
		var run := img.get_region(Rect2i(PeopleArt.frame_rect(n, &"run", PeopleArt.Facing.NE, 3)))
		var charge := img.get_region(Rect2i(PeopleArt.frame_rect(n, &"swing", PeopleArt.Facing.NE, 7)))
		t.check(run.get_data() != charge.get_data(), "'%s' charge (swing) is not the gallop" % n)
		var last := img.get_region(Rect2i(PeopleArt.frame_rect(n, &"death", PeopleArt.Facing.SE, 7)))
		var first := img.get_region(Rect2i(PeopleArt.frame_rect(n, &"death", PeopleArt.Facing.SE, 0)))
		t.check(last.get_used_rect().size.y < first.get_used_rect().size.y, "'%s' death ends lying down (%s, standing %s)" % [n, last.get_used_rect().size.y, first.get_used_rect().size.y])
		# Facing west: the south-west clip is the south-east flipped (the mirror is the atlas's, the foot stays in the cell).
		t.check(PeopleArt.frame_count(n, &"swing", PeopleArt.Facing.SW) == 8 and PeopleArt.frame_count(n, &"swing", PeopleArt.Facing.NW) == 8, "'%s' faces west on the mirrored rows" % n)

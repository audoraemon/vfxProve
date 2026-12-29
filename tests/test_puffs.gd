extends RefCounted
## Smoke, dust, flames and flying pieces drawn from one sheet (PuffArt, Breakage): docs/superpowers/specs/2026-12-29-smoke-and-debris.md.


static func run(t) -> void:
	_sheet(t)
	_what_burns(t)
	_what_breaks(t)
	_motion(t)


static func _sheet(t) -> void:
	t.check(PuffArt.on(), "the sheet is there")
	var img := PuffArt.sheet.get_image()
	if img.is_compressed():
		img.decompress()
	var whole := Rect2i(Vector2i.ZERO, img.get_size())
	var out := 0
	var empty := 0
	var dark := 0
	for rows: Array in [[PuffArt._puffs, PuffArt._variants * PuffArt._stages], [PuffArt._lit, PuffArt._variants * PuffArt._stages],
			[PuffArt._flames, PuffArt._variants * PuffArt._stages], [PuffArt._pieces, PuffArt._turns]]:
		for cell: Vector3i in rows[0]:
			for n in int(rows[1]):
				var r := Rect2i(cell.x + n * (cell.z + 1), cell.y, cell.z, cell.z)
				if not whole.encloses(r):
					out += 1
				elif cell.z >= 13 and not img.get_region(r).get_used_rect().has_area():
					empty += 1
	t.check(out == 0, "every picture lies in the sheet (%d do not)" % out)
	t.check(empty == 0, "and holds something (%d are empty)" % empty)
	for cell in PuffArt._puffs:
		if cell.z < 17:
			continue
		for v in PuffArt._variants:
			var at := Vector2i(cell.x + v * PuffArt._stages * (cell.z + 1), cell.y)
			var sun := Vector2.ZERO
			var shade := Vector2.ZERO
			for y in cell.z:
				for x in cell.z:
					var c := img.get_pixel(at.x + x, at.y + y)
					if c.a > 0.5:
						if x + y < cell.z:
							sun += Vector2(c.r, 1.0)
						else:
							shade += Vector2(c.r, 1.0)
			if sun.x / sun.y <= shade.x / shade.y:
				dark += 1
	t.check(dark == 0, "every billow is lit from the upper left (%d are not)" % dark)


static func _what_burns(t) -> void:
	t.check(PixelParticles._burns(PackedColorArray(FxParts.FIRE_LIFE)), "fire is drawn as flames")
	for ramp: Array in [FxParts.SMOKE_LIFE, FxParts.DUST_LIFE, FxParts.MIST_LIFE, FxParts.SNOW_LIFE, Breakage.PALE, Breakage.BROWN, Breakage.SOOTY]:
		t.check(not PixelParticles._burns(PackedColorArray(ramp)), "smoke, dust and mist are not (%s)" % ramp[0])


static func _what_breaks(t) -> void:
	var s := Structure.new()
	var odd := 0
	for k: int in Structure.Kind.values():
		s.kind = k as Structure.Kind
		var sum := 0.0
		for row: Array in Breakage.pieces(s):
			sum += float(row[1])
			if (row[2] as Array).is_empty():
				odd += 1
		if not is_equal_approx(sum, 1.0):
			odd += 1
	t.check(odd == 0, "every kind of building breaks into known pieces (%d do not)" % odd)
	s.kind = Structure.Kind.HOUSE
	s.sprite = {"name": "cottage_red"}
	var red: Color = Breakage.pieces(s)[0][2][1]
	s.sprite = {"name": "cottage_blue"}
	var blue: Color = Breakage.pieces(s)[0][2][1]
	t.check(red.r > red.b * 1.5 and blue.b > blue.r, "a house throws the tiles of its own roof (%s, %s)" % [red.to_html(false), blue.to_html(false)])
	t.check(Breakage.dust(s) == Breakage.PALE, "lime dust from a house")
	s.destroyed = true
	s.destroy_kind = &"fire"
	t.check(Breakage.dust(s) == Breakage.SOOTY, "soot from one that burned")
	s.destroy_kind = &"stone"
	t.check(Breakage.dust(s) == Breakage.PALE, "but not from one that was struck down")
	s.free()
	var missing: Array[String] = []
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Breakage.COLORS))
	for n: String in SpriteArt.manifest():
		if SpriteArt.manifest()[n].kind in ["HOUSE", "TEMPLE", "KEEP", "CASTLE_WALL", "GATE", "BARRACKS"] and not known.has(n):
			missing.append(n)
	t.check(missing.is_empty(), "every building's colour was read (tools/dev/fx_sheets/breakage.py): %s" % [missing])


static func _motion(t) -> void:
	var a := PixelParticles.new()
	var b := PixelParticles.new()
	for p: PixelParticles in [a, b]:
		p.rng.seed = 5
		p.auto_free = false
		p.burst(20, {"radius": 9.0, "speed": Vector2(4, 18), "alt": Vector2(0, 8), "alt_speed": Vector2(20, 50), "life": Vector2(3, 4), "size": Vector2(3, 6)})
	b.wind = FxParts.WIND
	for i in 30:
		a._process(1.0 / 30.0)
		b._process(1.0 / 30.0)
	var least := INF
	var most := -INF
	for i in a._particles.size():
		var d := b._particles[i].pos - a._particles[i].pos
		least = minf(least, d.x)
		most = maxf(most, d.x)
	t.check(least > 0.0 and most <= FxParts.WIND, "the wind carries smoke to the right, no faster than it blows (%.1f to %.1f px)" % [least, most])
	a.free()
	b.free()

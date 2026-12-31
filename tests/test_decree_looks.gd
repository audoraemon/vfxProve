extends RefCounted
## The looks of the Decree's ten powers: docs/superpowers/specs/2026-12-31-power-visuals-decree.md. A look only: a cast draws as many numbers from
## the god's dice as it always did, and what it lays down goes when it should.

const FxStage := preload("res://tests/fx_stage.gd")
const Bound := preload("res://tests/test_decree_bound.gd")
const Breath := preload("res://tests/test_decree_breath.gd")


static func run(t) -> void:
	_sheets(t)
	await t.process_frame  # the tree is live only now, and a power draws nothing outside it
	await _cut(t)
	await _bond(t)
	await _wall(t)
	await _dice(t)


## Every cell of the sheet of things has something in it, and nothing runs over its own edge.
static func _sheets(t) -> void:
	t.check(LawArt.on(), "the Decree's sheet is there")
	var img := LawArt.sheet.get_image()
	if img.is_compressed():
		img.decompress()
	var whole := Rect2(Vector2.ZERO, img.get_size())
	var bad := PackedStringArray()
	for name: StringName in LawArt._cells:
		for r: Rect2 in LawArt._cells[name]:
			var n := 0
			for y in range(int(r.position.y), int(r.end.y)):
				for x in range(int(r.position.x), int(r.end.x)):
					if img.get_pixel(x, y).a > 0.4:
						n += 1
			if not whole.encloses(r) or n < 8:
				bad.append("%s %s" % [name, r])
	t.check(bad.is_empty(), "every cell holds its picture (%s)" % ", ".join(bad))
	t.check(LawArt.count(&"bell") == 7 and LawArt.count(&"bell_over") == 5 and LawArt.count(&"link") == 32 and LawArt.count(&"slab") == 24
		and LawArt.count(&"shade") == LawArt._shades.size(), "seven leans of the bell, five of it mouth up, thirty-two links, twenty-four turns of a slab, and the shadows")
	var law: Texture2D = LawCut.SHEET
	t.check(law.get_size() == Vector2(640, 288), "the signs' sheet is as large as the shader thinks (%s)" % law.get_size())
	t.check(LawCut.Sign.size() == 10, "ten signs, one a power")


## A cut lies in the ground until its law is over, cools by itself when its cast is gone, and frees itself.
static func _cut(t) -> void:
	var bf: Battlefield = FxStage.make(6)
	var made := bf.ctx
	var fx := FxTimeline.new()
	fx.ctx = made
	bf.add_child(fx)
	var c := LawCut.lay(fx, Vector2(3, 4), 2.0, LawCut.Sign.BARS, 1.0, 0.1)
	t.check(c.get_parent() == made.ground and c.position == Vector2(3, 4) and c.is_in_group(SolarisPit.GROUP), "a cut lies on the ground at its place, and a restart clears it")
	c._process(0.05)
	t.check(not c.cooling(), "it is lit while its law holds")
	fx.free()
	c._process(0.05)
	t.check(c.cooling(), "its cast gone, it goes cold")
	c._process(LawCut.COOLS + LawCut.STAYS + LawCut.FILLS + 0.1)
	t.check(c.is_queued_for_deletion(), "and is gone when the dust has filled it")
	await t.process_frame
	FxStage.drop(bf)


## Bound in Law: the two rings in the paving are lit while the bond holds, and go cold with it, however early it ends.
static func _bond(t) -> void:
	var town: Array = Breath._setup()
	var pair: Array = Bound._pair(town)
	var bf: Battlefield = FxStage.make(6)
	var made := bf.ctx
	var own := made.field
	made.field = town[3]
	var fx := FxTimeline.cast(load(Bound.PATH), made, (pair[0] as Person).ground_pos, {"to": (pair[1] as Person).ground_pos})
	var cut: LawCut = fx.get("_cut")
	t.check(bool(fx.get("linked")) and cut != null, "a bond cuts its two rings")
	if cut != null:
		fx._process(1.0)
		cut._process(1.0)
		t.check(not cut.cooling(), "they are lit while it holds")
		made.field.kill(pair[0], &"frenzy")
		fx._process(0.1)
		t.check(not bool(fx.get("linked")) and cut.cooling() and not fx.finished, "one dies: the bond is over, and the rings go cold at once")
	fx.end_now()
	made.field = own
	await t.process_frame
	FxStage.drop(bf)
	Breath._done(town)


## The Closing Cage's wall: fewer bays as it closes, its pieces standing among the houses at their own feet, and nothing of it left when the cast is over.
static func _wall(t) -> void:
	t.check(LawArcade.bays_at(12.0) == 48 and LawArcade.bays_at(6.0) == 24 and LawArcade.bays_at(3.0) == 12 and LawArcade.bays_at(0.75) == 6,
		"48 bays at 12, and half as many whenever they get too narrow, never fewer than six")
	var bf: Battlefield = FxStage.make(6)
	var made := bf.ctx
	var before := made.world.get_child_count()
	made.rng.seed = 77
	var was: int = made.rng.state
	var fx := FxTimeline.new()
	fx.ctx = made
	bf.add_child(fx)
	var w := LawArcade.raise(fx, Vector2(3, 4), 5.0)
	var middle := Iso.ground_to_screen(Vector2(3, 4)).y
	var near := 0
	var far := 0
	for i in LawArcade.PIECES:
		if w._pieces[i].position.y > middle:
			near += 1
		else:
			far += 1
	t.check(made.world.get_child_count() == before + LawArcade.PIECES + 3 and near == far and near == LawArcade.PIECES / 2, "its pieces stand in the town, one half nearer than its middle (%d, %d)" % [near, far])
	t.check(made.rng.state == was, "and it takes nothing from the god's dice")
	fx.end_now()
	w.free()
	await t.process_frame
	t.check(made.world.get_child_count() == before, "the cast over, nothing of it is left in the town")
	FxStage.drop(bf)


## Every part a cast lays down in place of an older one takes as many numbers from the god's dice as that one did: none for a cut, dust or lumps,
## one for a carved sign (the proclamation's), two for chips and dust (the scatter's).
static func _dice(t) -> void:
	var bf: Battlefield = FxStage.make(6)
	var made := bf.ctx
	var fx := FxTimeline.new()
	fx.ctx = made
	bf.add_child(fx)
	var g := Vector2(2, 2)
	var parts := {
		"cut": [0, func() -> void: LawCut.lay(fx, g, 2.0, 0, 1.0, 0.2)],
		"strip": [0, func() -> void: LawCut.lay_strip(fx, g, Vector2.RIGHT, 4.0, 1.0, 0.2)],
		"engrave": [0, func() -> void: DecreeParts.engrave(fx, g, 2.0, 0, 1.0, 0.2)],
		"carve": [1, func() -> void: DecreeParts.carve(fx, g, 2.0, 0, 1.0, 0.2)],
		"chip_off": [2, func() -> void: DecreeParts.chip_off(fx, g, 8)],
		"dust_ring": [0, func() -> void: DecreeParts.dust_ring(fx, g, 2.0)],
		"pulse": [0, func() -> void: DecreeParts.pulse(fx, g, 2.0, Color.WHITE)],
		"lumps": [0, func() -> void: DecreeParts.leave_lumps(fx, Vector2.ZERO, [[Vector2.ZERO, Vector2.ZERO, 1.0, 0.2, 3.0, 0]], [Color.WHITE], 400.0)],
	}
	for name: String in parts:
		made.rng.seed = 77
		(parts[name][1] as Callable).call()
		var after: int = made.rng.state
		made.rng.seed = 77
		for i in int(parts[name][0]):
			made.rng.randi()
		t.check(after == made.rng.state, "%s takes %d numbers from the god's dice" % [name, int(parts[name][0])])
	fx.free()
	await t.process_frame
	FxStage.drop(bf)

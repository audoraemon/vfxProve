extends RefCounted
## The materials of the god powers' fire, lightning, blows and marks: docs/superpowers/specs/2026-12-30-power-visuals.md. A look only: nothing
## here may take from, or give to, the god's dice more than what it replaced did.

const FxStage := preload("res://tests/fx_stage.gd")
const CinderFx := preload("res://src/fx/set2/cinderfall_barrage.gd")


static func run(t) -> void:
	_sheet(t)
	_volcano(t)
	_dice(t)
	_marks(t)
	_bolt(t)
	_cracks(t)
	await t.process_frame  # the tree is live only now, and a power draws nothing outside it
	_storm(t)
	await _warm_up(t)


## The camera's shake counts its time from before the mission starts, and who stands in the picture steps more often than who does not. So a
## warm-up that takes one frame more moves people in every recorded mission with a shake in it (132 of 1204, 2026-12-31).
static func _warm_up(t) -> void:
	var stage := Node2D.new()
	t.root.add_child(stage)
	var most := [0]
	stage.child_entered_tree.connect(func(_n: Node) -> void: most[0] += 1)
	var from: int = Engine.get_process_frames()
	await FxParts.prewarm(stage)
	t.check(Engine.get_process_frames() - from == 81, "the warm-up takes 81 frames, however many shaders there are (%d)" % (Engine.get_process_frames() - from))
	t.check(most[0] >= 31, "and it draws every shader (%d)" % most[0])
	stage.queue_free()


static func _pixels(tex: Texture2D) -> Image:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	return img


static func _covered(img: Image, r: Rect2i) -> int:
	var n := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if img.get_pixel(x, y).a > 0.5:
				n += 1
	return n


static func _sheet(t) -> void:
	t.check(FireArt.ready(), "the fire sheet is there")
	var img := _pixels(FireArt.sheet)
	var whole := Rect2i(Vector2i.ZERO, img.get_size())
	var out := 0
	var empty := 0
	for kind: String in ["blasts", "flames", "soots"]:
		for shapes: Array in FireArt._shapes[kind]:
			for frames: Array in shapes:
				for cell: PackedVector2Array in frames:
					var r := Rect2i(Vector2i(cell[0]), Vector2i(cell[1]))
					if not whole.encloses(r):
						out += 1
					elif not img.get_region(r).get_used_rect().has_area():
						empty += 1
	t.check(out == 0 and empty == 0, "every picture lies in the sheet and holds something (%d outside, %d empty)" % [out, empty])
	for size: float in [13.0, 38.0]:
		var frames := FireArt.frames_of("blasts", size, 0.4)
		var cover: Array[int] = []
		for cell in frames:
			cover.append(_covered(img, Rect2i(Vector2i(cell[0]), Vector2i(cell[1]))))
		var most: int = cover.max()
		t.check(cover[0] < most / 2 and cover[-1] < most / 4 and cover.find(most) > 1,
			"a blast grows out of a small flash and tears away to rags, never cut off (%d, %d, %d px)" % [cover[0], most, cover[-1]])
		var feet := 0
		for cell in frames.slice(1, 6):
			feet += int(cell[2].y + cell[1].y >= 0.0 and cell[2].y < 0.0)
		t.check(feet == 5, "it stands on the ground while it burns")
	t.check(FireArt.frames_of("flames", 22.0, 0.0).size() == FireArt.flame_frames, "a flame is a whole loop")
	t.check(FireArt.frames_of("flames", 30.0, 0.999) == FireArt.frames_of("flames", 34.0, 0.999), "the nearest size is taken")


static func _volcano(t) -> void:
	CinderFx.Volcano.ready()
	var places: Dictionary = CinderFx.Volcano.places
	var img := _pixels(CinderFx.Volcano.sheet)
	var cell := Vector2i(int(places.cell[0]), int(places.cell[1]))
	var last := Vector2i.ZERO
	var tall: Array[int] = []
	var stray := 0
	for i in int(places.rises) + int(places.flows) - 1:
		var from := Vector2i(i % int(places.across), i / int(places.across)) * cell
		var used := img.get_region(Rect2i(from, cell)).get_used_rect()
		tall.append(used.size.y)
		last = from
		for y in range(0, cell.y, 7):
			for x in range(0, cell.x, 7):
				if img.get_pixel(from.x + x, from.y + y + int(places.lava_down)).a > 0.5 and img.get_pixel(from.x + x, from.y + y).a < 0.5:
					stray += 1
	t.check(last.y + cell.y <= int(places.lava_down) and stray == 0, "the lava lies on the mountain in every picture (%d px do not)" % stray)
	var grows := true
	for i in int(places.rises) - 1:
		grows = grows and tall[i + 1] >= tall[i]
	t.check(grows, "the mountain only grows while it rises %s" % [tall])
	var v := CinderFx.Volcano.new()
	v.rise = 1.0
	t.check(v.crater_top().y < -100.0, "what it throws out comes from its crater (%.0f px up)" % -v.crater_top().y)
	v.free()


## A blast takes from the god's dice what the dome took, a mark what the decal took, a flame what its tongues took: recorded nights replay the same.
static func _dice(t) -> void:
	var bf: Battlefield = FxStage.make(3)
	var fx := FxTimeline.new()
	fx.ctx = bf.ctx
	bf.ctx.overhead.add_child(fx)
	var plain := RandomNumberGenerator.new()
	for row: Array in [
			["a blast", func() -> void: FxParts.blast(fx, Vector2.ZERO, 30.0), func() -> void: plain.randf()],
			["a mark", func() -> void: FxParts.soot(fx, Vector2.ZERO, 1.0), func() -> void: plain.randf()],
			["a bolt", func() -> void: Set2Parts.bolt(fx, bf.ctx.overhead, Vector2(0, -200), Vector2.ZERO, 0.3), func() -> void: plain.randi()]]:
		plain.seed = 21
		plain.state = bf.ctx.rng.state
		(row[1] as Callable).call()
		(row[2] as Callable).call()
		t.check(plain.state == bf.ctx.rng.state, "%s takes one number, as before" % row[0])
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 8
	b.seed = 8
	var flame := FlameSprite.new()
	flame.setup(a, 4)
	for i in 20:
		b.randf()
	t.check(a.state == b.state, "a flame's four tongues take five numbers each, as before")
	flame.free()
	FxStage.drop(bf)


static func _marks(t) -> void:
	var bf: Battlefield = FxStage.make(4)
	var marks := GroundMarks.of(bf.ctx)
	t.check(GroundMarks.of(bf.ctx) == marks, "one node draws every mark")
	marks.add(Vector2(1, 1), 1.0)
	marks.add(Vector2(2, 1), 1.0, 0.0)
	var looks: Array[int] = []
	for age: float in [0.0, 1.0, 3.0, 5.0, 40.0, GroundMarks.COOLS[2] + GroundMarks.STAYS + 0.1, GroundMarks.COOLS[2] + GroundMarks.STAYS + GroundMarks.FADES + 0.1]:
		looks.append(GroundMarks.look_at_age(age))
	t.check(looks == ([0, 1, 2, 3, 3, 4, -1] as Array[int]), "a mark cools, stays, fades in steps and goes %s" % [looks])
	for i in 60:
		marks._process(0.5)
	t.check(marks.count() == 2, "it is still there half a minute later")
	for i in 80:
		marks._process(0.5)
	t.check(marks.count() == 0, "and gone after its time")
	for i in GroundMarks.MOST + 20:
		marks.add(Vector2(i * 0.1, 0), 0.5)
	t.check(marks.count() == GroundMarks.MOST, "never more than %d" % GroundMarks.MOST)
	bf.clear_effects()
	t.check(marks.count() == 0, "the night's end sweeps them away")
	FxStage.drop(bf)


static func _bolt(t) -> void:
	var paths: Array = []
	for s in 2:
		var bolt := LightningBolt.new()
		bolt.from = Vector2(20, -400)
		bolt.to = Vector2(0, 0)
		bolt.rng.seed = 5 + s
		bolt._build()
		paths.append(bolt._strokes[0])
		t.check(bolt._strokes[0][0] == bolt.from and bolt._strokes[0][-1] == bolt.to, "a stroke runs from the sky to where it strikes")
		var widest := 0.0
		for i in bolt._strokes[0].size() - 1:
			widest = maxf(widest, bolt._strokes[0][i].distance_to(bolt._strokes[0][i + 1]))
		t.check(widest < 24.0, "in small steps, no straight lengths (%.1f px at most)" % widest)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		bolt._spans(bolt._strokes[0], bolt._widths[0], Color.WHITE, pts, cols, idx)
		var whole := pts.size() > 0 and idx.size() == pts.size() / 4 * 6
		for p in pts:
			whole = whole and p == p.round()
		t.check(whole, "drawn in whole pixels")
		bolt.free()
	t.check(paths[0] != paths[1], "no two strokes are the same")


static func _cracks(t) -> void:
	var net := CrackNet.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 6
	net.build_radial(dice, 5, 1.3, 0.4, 0.6, 2, 0.15, Vector2i(1, 1))
	net.progress = 1.0
	net._process(0.1)
	var img := net._mask.get_image()
	var used := img.get_used_rect()
	t.check(used.has_area() and Rect2i(Vector2i.ZERO, img.get_size()).grow(-2).encloses(used), "the cracks' mask holds them all with room for their light")
	var centre := img.get_pixelv(Vector2i(-net._corner))
	t.check(centre.a > 0.5 and centre.r < 0.2, "and opens from the middle")
	net.free()


## A god's storm adds to the town's sky and gives it back however it ends.
static func _storm(t) -> void:
	var bf: Battlefield = FxStage.make(5)
	var was := TownAir.shown
	TownAir.shown = true
	var fx := FxTimeline.cast(load("res://src/fx/ruin/tempest.gd"), bf.ctx, Vector2.ZERO, {"level": 1})
	for i in 70:
		fx._process(0.1)
	t.check(TownAir.wrath_cloud > 0.9 and TownAir.wrath_rain > 0.9, "the storm closes the town's sky and brings its rain (%.2f, %.2f)" % [TownAir.wrath_cloud, TownAir.wrath_rain])
	fx.end_now()
	if is_instance_valid(fx) and fx.is_inside_tree():
		fx.get_parent().remove_child(fx)
	t.check(TownAir.wrath_cloud == 0.0 and TownAir.wrath_rain == 0.0 and TownAir.wrath_glow == 0.0, "cut short, it gives the sky back")
	var old := TownAir.new()
	var new := TownAir.new()
	for air: TownAir in [old, new]:
		air.set_process(false)
		t.root.add_child(air)
	t.root.remove_child(old)
	t.check(TownAir.shown, "a town built anew keeps its air when the old one leaves after it")
	t.root.remove_child(new)
	t.check(not TownAir.shown, "and with the last town the air is gone")
	old.free()
	new.free()
	TownAir.shown = was
	FxStage.drop(bf)
	if is_instance_valid(fx):
		fx.free()

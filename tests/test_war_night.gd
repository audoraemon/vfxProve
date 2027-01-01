extends RefCounted
## The Crusade's battle by night as it is shown (docs/superpowers/specs/2027-01-02-kak-war-night-look-design.md): the field's fires, the torches in the men's hands, the arrows that burn and the light of
## all of them. None of it is read by a rule.


static func run(t) -> void:
	_fires(t)


static func _fires(t) -> void:
	var f := WarField.new()
	var w := WarFire.new().setup(f, true)
	var c := w.counts()
	t.check(c.flames == w._flames.size() and c.smokes == 3 and c.puffs == 3 * WarFire.PUFFS, "every fire of the field burns (%s)" % c)
	var posts := w._flames.filter(func(x: Dictionary) -> bool: return x.has("post")).size()
	var gate := w._flames.filter(func(x: Dictionary) -> bool: return x.get("gate", false)).size()
	t.check(posts > 0 and gate > 0, "some on the bridge (%d), some at the gate (%d)" % [posts, gate])
	var before := w.written
	for i in 100:
		w._process(1.0 / 60.0)
	t.check(w.written == before, "they burn without a slot written anew")
	var lit: Array[bool] = []
	lit.resize(posts)
	w.set_posts(lit)
	t.check(w.counts().flames == c.flames - posts, "the bridge's fires go out")
	lit.fill(true)
	w.set_posts(lit)
	t.check(w.counts().flames == c.flames, "and burn again")
	w.set_gate(0)
	t.check(w.counts().flames == c.flames - gate + WarCurtain.flames(0).size() - WarCurtain.TOWERS.size(), "the gate's fall with it")
	w.free()
	var day := WarFire.new().setup(f, false)
	t.check(day.counts() == c, "by day the same fires burn")
	day.free()
	var img := WarFire.sheet().get_image()
	for i in WarFire.SIZES.size():
		var cell := WarFire.cell(WarFire.SIZES[i])
		var high := 0
		var same := 0
		var last: PackedByteArray
		for p in WarFire.PICTURES:
			var one := img.get_region(Rect2i(p * cell.x, int(WarFire.rows()[i].x), cell.x, cell.y))
			var used := one.get_used_rect()
			high = maxi(high, used.size.y)
			t.check(used.end.y == cell.y and used.position.x > 0 and used.end.x < cell.x, "size %.1f, picture %d: it stands on its foot and is whole (%s of %s)" % [WarFire.SIZES[i], p, used, cell])
			same += int(one.get_data() == last)
			last = one.get_data()
		t.check(high >= roundi(8.0 * WarFire.SIZES[i]) and same == 0, "size %.1f: %d px high at the most, no picture twice running" % [WarFire.SIZES[i], high])

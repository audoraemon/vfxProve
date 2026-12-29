extends RefCounted
## The War Field's layered land (docs/superpowers/plans/2026-12-29-war-terrain-part1.md): the footstep map, the rises, the river's banks, the stone
## bridge's place, its two pictures and what a hole does to it. Looks only: no rule of the battle may read any of it. The painting itself is looked at
## in photographs (a headless run paints nothing).

const HM := preload("res://tests/test_war_hazard_march.gd")


static func run(t) -> void:
	await t.process_frame
	_steps(t)
	_rises(t)
	_banks(t)
	_reeds(t)
	_litter(t)
	_pictures(t)
	_place(t)
	_order(t)
	_holes(t)
	_old(t)


## One field for each road and crossing, with every flank.
static func _fields() -> Array[WarField]:
	var out: Array[WarField] = []
	for picks: Array in WarField.combinations():
		out.append(WarField.fixed(picks))
	return out


static func _steps(t) -> void:
	var lines := WarLand.steps()
	var wide := true
	for l in lines:
		wide = wide and l.length() == 80
	t.check(lines.size() == 48 and wide, "the footstep map: 48 lines of 80 (%d)" % lines.size())
	t.check(WarLand.walked(Rect2(-10, -2, 4, 4)), "men trod beside the crossing")
	t.check(not WarLand.walked(Rect2(-33, 19, 15, 4)), "nobody trod where the village's houses will stand")
	t.check(not WarLand.walked(Rect2(60, 60, 4, 4)), "nobody trod off the map")


static func _rises(t) -> void:
	var high := true
	var level := true
	var smooth := 0.0
	for f in _fields():
		high = high and WarLand.rise(f, WarField.HILL.get_center()) > 0.6
		for g: Vector2 in [Vector2(-10.5, f.ford_y()), Vector2(-10.5, 0), Vector2(33, 0), WarField.CAMP.get_center()]:
			level = level and WarLand.rise(f, g) == 0.0
	var f0 := _fields()[0]
	for y in range(-24, 24):
		for x in range(-40, 39):
			smooth = maxf(smooth, absf(WarLand.rise(f0, Vector2(x + 1, y)) - WarLand.rise(f0, Vector2(x, y))))
	t.check(high, "the hill rises in every layout")
	t.check(level, "the crossing, the river, the camp and the gate's front lie level")
	t.check(smooth < 0.62, "no cliff: the steepest step in one ground unit is %.2f" % smooth)


static func _banks(t) -> void:
	var inside := true
	var jump := 0.0
	var wide := INF
	var full := true
	for f in _fields():
		var last := WarLand.banks(f, -32.25)
		for i in 257:
			var y := -32.0 + float(i) * 0.25
			var b := WarLand.banks(f, y)
			inside = inside and b.x >= WarField.STREAM_X + WarLand.EDGE_LEAST - 0.001 and b.y <= WarField.STREAM_X + WarField.STREAM_W - WarLand.EDGE_LEAST + 0.001
			jump = maxf(jump, maxf(absf(b.x - last.x), absf(b.y - last.y)))
			wide = minf(wide, b.y - b.x)
			if absf(y - f.ford_y()) <= WarLand.BRIDGE_REACH:
				full = full and b.y - b.x > WarField.STREAM_W - 2.0 * WarLand.EDGE_LEAST - 0.001
			last = b
	t.check(inside, "the water never leaves the stream's own bed")
	t.check(jump < 0.2, "the banks have no corner (%.2f a quarter unit)" % jump)
	t.check(wide > 1.0, "the river never closes (%.2f)" % wide)
	t.check(full, "under the bridge the bed is open to its full width")


## Reeds stand at the water's edge, and nothing else of the dressing is moved.
static func _reeds(t) -> void:
	var f := _fields()[0]
	var y := f.ford_y() + 9.0
	var b := WarLand.banks(f, y)
	var far := Iso.screen_to_ground(WarLand.foot(f, {"set": "reeds_a", "at": Vector2(WarField.STREAM_X + 0.2, y)}) - Vector2(0, WarLand.SINK))
	t.check(absf(far.x - b.x - 0.32) < 0.01, "the far reeds stand in the water under their bank")
	var at := Vector2(4, 4)
	t.check(WarLand.foot(f, {"set": "rock", "at": at}) == Iso.ground_to_screen(at), "a rock stays where it is")


## No loose piece lies in the river or on the deck.
static func _litter(t) -> void:
	var bad := 0
	for f in _fields():
		var floor_node := WarFieldFloor.new().setup(f, WarFieldArt.fires(f))
		var deck := Rect2(WarField.STREAM_X, f.ford_y() - 2.0, WarField.STREAM_W, 4.0)
		var lie: Array[Dictionary] = WarFieldDressing.low(f).duplicate()
		lie.append_array(WarFieldDressing.baked(f).filter(floor_node.keeps))
		for d in lie:
			if not String(d.set).begins_with("reeds_") and (WarLand.in_bed(f, d.at) or deck.has_point(d.at)):
				bad += 1
		floor_node.free()
	t.check(bad == 0, "no loose piece lies in the river or on the bridge (%d)" % bad)


static func _pictures(t) -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pixellab/warfield/bridge/bridge.json"))
	var ok := j.size() == 4
	for n: String in j:
		var size := Vector2(j[n].size[0], j[n].size[1])
		ok = ok and WarFieldAtlas.has("bridge_" + n) and WarFieldAtlas.rect("bridge_" + n).size == size \
			and WarFieldAtlas.anchor("bridge_" + n) == Vector2(j[n].anchor[0], j[n].anchor[1])
	t.check(ok, "the bridge's four pictures lie in the field's atlas with their anchors")


## The pictures stand where the crossing is: the deck covers it, the near parapet lies in the river's own blocker.
static func _place(t) -> void:
	var ok := true
	for f in _fields():
		var spot := WarStoneBridge.spot(f)
		ok = ok and spot.is_equal_approx(Vector2(-8.4, f.ford_y() + 2.2))
	t.check(ok, "the bridge stands at the crossing in every layout")


## Drawn in the right order: the deck under everyone, the near parapet before a man crossing behind it and behind a man on the bank.
static func _order(t) -> void:
	for crossing in 2:
		var f: WarField = null
		for g in _fields():
			if (g.ford_y() > 0.0) == (crossing == 1):
				f = g
		var art := WarFieldArt.new().setup(f, "")
		var br := art.bridge
		var deck: Node2D = br.get_node("Deck")
		var rail: Node2D = br.get_node("Rail")
		var on := Iso.ground_to_screen(Vector2(-10.0, f.ford_y() + 1.9)).y
		var beside := Iso.ground_to_screen(Vector2(-8.0, f.ford_y() + 2.6)).y
		t.check(deck.z_index < 0 and deck.z_index > WarFieldArt.FLAT_Z and deck.position.y == 0.0, "crossing %d: the deck lies on the ground, over the river" % crossing)
		t.check(deck.get_parent().get_index() < art.get_node("back").get_index(), "crossing %d: ... and under the field's low things" % crossing)
		t.check(rail.z_index == 0 and rail.position.y > on and rail.position.y < beside, "crossing %d: the near parapet hides feet on the deck, not beside it" % crossing)
		art.free()


## A pit on the crossing breaks it, a pit elsewhere does not, and it is whole again when the pit has closed.
static func _holes(t) -> void:
	var s: Dictionary = HM._stage(Vector2(-22.0, 8.0))
	var d: CrusadeDirector = s.d
	var f := d.field as WarField
	var br := WarStoneBridge.new().setup(f)
	br.watch(d)
	t.check(not br.is_broken(), "the bridge stands whole")
	var pit: SolarisPit = HM._pit(s, Vector2(6.0, f.ford_y()), 4.0)
	d.hazards.poll()
	br.look()
	t.check(not br.is_broken(), "a pit in the meadow leaves it whole")
	var on: SolarisPit = HM._pit(s, Vector2(-10.5, f.ford_y()), 4.0)
	d.hazards.poll()
	br.look()
	t.check(br.is_broken() and (br._deck as WarStoneBridge.Piece).set_name == "bridge_deck_broken" and br._rail.set_name == "bridge_rail_broken", "a pit on the crossing breaks it")
	on.queue_free()
	d.hazards.poll()
	br.look()
	t.check(not br.is_broken() and br._deck.set_name == "bridge_deck", "it is whole again when the pit has closed")
	HM._drop(s, [pit, on, br])


## The old terrain: no bridge, no river of ours, every piece kept.
static func _old(t) -> void:
	WarLand.forced_old = true
	var f := _fields()[0]
	var art := WarFieldArt.new().setup(f, "")
	t.check(art.bridge == null, "--terrain=old has no stone bridge")
	art.free()
	WarLand.forced_old = false

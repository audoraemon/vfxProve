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
	_wading(t)
	_litter(t)
	_pictures(t)
	_place(t)
	_order(t)
	_holes(t)
	_high_land(t)
	_falls(t)
	_country(t)
	_deep_wood(t)
	_town(t)
	_curtain(t)
	_village(t)
	_firelight(t)
	_clouds(t)
	_standing(t)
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
	for n: String in WarFieldScenery.REEDS:
		t.check(WarFieldAtlas.has(WarLand.picture(n)) and WarLand.picture(n) != n, "%s has its redrawn picture" % n)
	t.check(WarLand.picture("cart_broken") == "cart_broken", "a cart keeps its own")
	t.check(not WarLand.mirrored({"set": "rock_1", "flip": true}) and WarLand.mirrored({"set": "cart_broken", "flip": true}), "no redrawn picture is mirrored: its light comes from the left")
	t.check(WarLand.foot(f, {"set": "rock", "at": at}) == Iso.ground_to_screen(at), "a rock stays where it is")


## Who wades is drawn down in the water, on the screen only: not on the bridge, not on land, and nothing at all where no field is drawn.
static func _wading(t) -> void:
	var f := _fields()[0]
	var mid := Vector2(-10.5, f.ford_y() + 8.0)
	t.check(WarLand.here == null and WarLand.dip(mid) == 0.0 and not WarLand.wet(mid), "a headless run has no river to wade")
	WarLand.here = f
	t.check(WarLand.dip(mid) == WarLand.SINK and WarLand.wet(mid), "mid-river a man is drawn at the water's height")
	t.check(WarLand.dip(Vector2(-10.5, f.ford_y() + 1.9)) == 0.0 and not WarLand.wet(Vector2(-10.5, f.ford_y())), "on the bridge he is not")
	t.check(WarLand.dip(Vector2(-12.1, mid.y)) == 0.0 and WarLand.dip(Vector2(-8.9, mid.y)) == 0.0, "nor on either bank")
	var b := WarLand.banks(f, mid.y)
	var over := 0.0
	for i in 40:
		var g := Vector2(lerpf(b.x, b.y, float(i) / 39.0), mid.y)
		over = maxf(over, WarLand.dip(g) - 16.0 * (b.y - g.x))
	t.check(over <= 0.5, "he never comes out below the near bank's lip (%.1f px)" % over)
	WarLand.here = null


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
	var ok := j.size() == 5
	for n: String in j:
		var size := Vector2(j[n].size[0], j[n].size[1])
		ok = ok and WarFieldAtlas.has("bridge_" + n) and WarFieldAtlas.rect("bridge_" + n).size == size \
			and WarFieldAtlas.anchor("bridge_" + n) == Vector2(j[n].anchor[0], j[n].anchor[1])
	t.check(ok, "the bridge's four pictures and its fire basket lie in the field's atlas with their anchors")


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
		var post: Node2D = br.get_node("Post")
		var on := Iso.ground_to_screen(Vector2(-10.0, f.ford_y() + 1.9)).y
		var beside := Iso.ground_to_screen(Vector2(-8.0, f.ford_y() + 2.6)).y
		var west_on := Iso.ground_to_screen(Vector2(-12.2, f.ford_y() + 1.9)).y
		var west_beside := Iso.ground_to_screen(Vector2(-12.2, f.ford_y() + 2.6)).y
		t.check(deck.z_index == WarFieldArt.FLAT_Z and deck.position.y == 0.0 and br.get_index() == art._ground.get_index() + 1,
			"crossing %d: the deck lies right on the ground and the river, under all else" % crossing)
		t.check(rail.z_index == 0 and rail.position.y > on and rail.position.y < beside, "crossing %d: the near parapet hides feet on the deck, not beside it" % crossing)
		t.check(post.z_index == 0 and post.position.y > west_on and post.position.y < west_beside, "crossing %d: so does its west end" % crossing)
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
	var edge: SolarisPit = HM._pit(s, Vector2(-10.5, f.ford_y() + 3.9), 2.2)
	d.hazards.poll()
	br.look()
	t.check(br.is_broken() and br._rail.z_index < 0 and br._post.z_index < 0, "a pit that takes only its edge breaks it too, and is drawn over what is left")
	HM._drop(s, [pit, on, edge, br])


## The land past the north edge rises northwards in steps; the battlefield itself is level.
static func _high_land(t) -> void:
	var level := true
	var climbs := true
	var under := true
	var most := 0.0
	var bent := 0.0
	for k in 217:
		var x := -54.0 + float(k) * 0.5
		var last := 0.0
		for j in 100:
			var y := 24.0 - float(j) * 0.75
			var h := WarHighLand.high(Vector2(x, y))
			level = level and (h == 0.0 or y < WarField.MAP.position.y - 0.3)
			climbs = climbs and h >= last
			last = h
			most = maxf(most, h)
		for i in range(3, WarHighLand.STEPS):
			under = under and WarHighLand.front(i, x) < WarHighLand.front(i - 1, x) - 1.5
		bent = maxf(bent, absf(WarHighLand.front(2, x + 0.125) - WarHighLand.front(2, x)))
	t.check(level, "nothing on the battlefield is raised, nor right behind its north edge")
	t.check(climbs, "the land only climbs to the north")
	t.check(under, "each rock face stands well behind the one below it")
	t.check(most > 120.0 and most <= WarHighLand.MOST, "the ridge stands %d px high, and the shader looks far enough (%d)" % [most, WarHighLand.MOST])
	t.check(bent < 0.6, "the lowest face's line has no break (%.2f an eighth of a unit)" % bent)
	t.check(WarHighLand.texture().get_size() == Vector2(1089, WarHighLand.STEPS), "a point for each eighth of a unit, a row for each step")


static func _falls(t) -> void:
	var falls := WarHighLand.falls()
	t.check(falls.size() == 3, "the river falls three times")
	var joined := true
	var y := INF
	var water := -WarLand.SINK
	for d in falls:
		joined = joined and d.foot == water and d.top > d.foot + 20.0 and d.y < y
		water = d.top
		y = d.y
	t.check(joined, "each fall lands on the water the one below comes from")
	var straight := 0.0
	for i in range(2, WarHighLand.STEPS):
		for k in 13:
			straight = maxf(straight, absf(WarHighLand.front(i, WarField.STREAM_X + 0.25 * float(k)) - WarHighLand.front(i, WarField.STREAM_X + 1.5)))
	t.check(straight < 0.35, "each face runs straight across the river, as its fall does (%.2f)" % straight)
	var f := _fields()[0]
	var river := WarRiver.new().setup(f, null)
	t.check(river.stretches.size() == 4, "the river is drawn in four stretches")
	var meet := true
	for i in 3:
		var low: PackedVector2Array = river.stretches[i].quad
		var up: PackedVector2Array = river.stretches[i + 1].quad
		meet = meet and is_equal_approx(low[0].y - up[3].y, falls[i].top - falls[i].foot) and is_equal_approx(low[0].x, up[3].x)
	t.check(meet, "and stands as much higher above each fall as the fall is tall")
	river.free()


## What grows past the map's edges stands on ground of its own.
static func _country(t) -> void:
	var back := WarCountry.back()
	var front := WarCountry.front()
	t.check(back.size() > 300 and front.size() > 60, "woods stand north and west (%d pieces) and south (%d)" % [back.size(), front.size()])
	var known := true
	var out_of_map := true
	var dry := true
	var bare := true
	var firm := true
	var sorted := true
	var last := -INF
	for d in back:
		known = known and WarFieldAtlas.has(d.set)
		out_of_map = out_of_map and not WarField.MAP.grow(0.25).has_point(d.at)
		dry = dry and (d.at.x < WarField.STREAM_X - 1.0 or d.at.x > WarField.STREAM_X + WarField.STREAM_W + 1.0)
		bare = bare and (d.set in ["wild_scarecrow", "haystack"] or not WarCountry.ground(d.at) in [WarFieldTerrain.T_WHEAT, WarFieldTerrain.T_PLOW])
		firm = firm and WarHighLand.lip(d.at) > 0.25
		sorted = sorted and d.at.x + d.at.y >= last
		last = d.at.x + d.at.y
	for d in front:
		if d.set == "empty_watermill":  # (its wheel stands in the river)
			continue
		known = known and WarFieldAtlas.has(d.set)
		out_of_map = out_of_map and d.at.y > WarField.MAP.end.y and d.at.x <= WarFieldScenery.EAST_LIMIT
		dry = dry and (d.at.x < WarField.STREAM_X - 1.0 or d.at.x > WarField.STREAM_X + WarField.STREAM_W + 1.0)
	t.check(known, "every piece has its picture")
	t.check(out_of_map, "none of it stands on the battlefield, nor before the town's wall")
	t.check(dry, "none of it stands in the river")
	t.check(bare, "no tree stands in the wheat or on the plough land")
	t.check(firm, "none of it hangs over a step's edge")
	t.check(sorted, "it is drawn from the back to the front")
	t.check(WarCountry.back() == back and WarCountry.front() == front, "it is the same every night")
	t.check(WarHighLand.high(WarCountry.MILL) > 40.0, "the windmill stands on the lowest rock step")


## The wood hides no ground outside the wood that was open, and wide ranks pass through the grove.
static func _deep_wood(t) -> void:
	var known := true
	var inside := true
	var low := true
	var tall := 0
	for d in WarCountry.wood():
		known = known and WarFieldAtlas.has(d.set)
		inside = inside and WarField.WOOD.has_point(d.at) and d.at.x < WarCountry.DEEP_END + 2.5
		low = low and WarFieldAtlas.anchor(d.set).y <= maxf(WarCountry.tallest_at(d.at), 16.0)
		tall += int(WarFieldAtlas.anchor(d.set).y > 50.0)
	t.check(known and inside, "the deep wood stands in the wood")
	t.check(low, "its north and west rims are low")
	t.check(tall > 30, "behind them it is high (%d tall trees)" % tall)
	var open := INF
	var grove := WarCountry.grove()
	for i in grove.size():
		known = known and WarFieldAtlas.has(grove[i].set) and WarField.WOOD.has_point(grove[i].at)
		for k in i:
			open = minf(open, (grove[i].at as Vector2).distance_to(grove[k].at))
	t.check(known and open > 3.0, "the grove's trees stand %.1f units apart or more" % open)


## The atlas's pixels, for the tests that ask what a picture covers.
static func _pixels() -> Image:
	var img := WarFieldAtlas.texture().get_image()
	if img.is_compressed():
		img.decompress()
	return img


## Whether picture `set`, its foot at the screen point `foot`, covers the screen point `at`.
static func _covers(img: Image, set: String, foot: Vector2, at: Vector2) -> bool:
	var r := WarFieldAtlas.rect(set)
	var px := at - foot + WarFieldAtlas.anchor(set)
	return Rect2(Vector2.ZERO, r.size).has_point(px) and img.get_pixelv(Vector2i(r.position + px.floor())).a > 0.5


## The besieged town: it stands behind the wall, and covers nothing of the wall, its walk, its gate or the square of the reserve.
static func _town(t) -> void:
	var img := _pixels()
	var known := true
	var west := {}
	var clear := INF
	for d in WarTown.pieces():
		if not WarFieldAtlas.has(d.set):
			known = false
			print("no picture: ", d.set)
			continue
		if not west.has(d.set):  # the most westerly ground line any of its pixels lies on, from its foot
			var r := Rect2i(WarFieldAtlas.rect(d.set))
			var a := WarFieldAtlas.anchor(d.set)
			var least := INF
			for y in r.size.y:
				for x in r.size.x:
					if img.get_pixel(r.position.x + x, r.position.y + y).a > 0.5:
						least = minf(least, (float(y) - a.y + (float(x) - a.x) * 0.5) / 32.0)
			west[d.set] = least
		clear = minf(clear, d.at.x + float(west[d.set]) - WarTown.WALK_IN)
	t.check(known and WarTown.HOUSES.size() > 90, "every house of the town has its picture (%d houses)" % WarTown.HOUSES.size())
	t.check(clear > 0.0, "nothing of the town covers the wall, its walk or its gate (%.2f units clear)" % clear)
	var hidden := 0
	for d in WarTown.pieces():
		for i in 9:
			for j in 11:
				if _covers(img, d.set, Iso.ground_to_screen(d.at).round(), Iso.ground_to_screen(WarWallWalk.RESERVE + Vector2(-1.6 + 0.4 * float(i), -0.4 + 0.4 * float(j)))):
					hidden += 1
	t.check(hidden == 0, "the square where the reserve stands is open (%d points covered)" % hidden)
	t.check(WarTown.ground(WarWallWalk.RESERVE) == WarFieldTerrain.T_SQUARE and WarTown.ground(Vector2(46.0, 0.0)) == WarFieldTerrain.T_COBBLE and WarTown.ground(Vector2(34.0, 0.0)) == 0,
		"the square is flagged, the main street cobbled, the field is not the town's")
	var tips := WarTown.chimneys()
	t.check(tips.size() == WarTown.PLUMES, "smoke rises from %d chimneys" % tips.size())


## The wall's pictures join, carry both ranks of archers on their walk, and no tower hides one.
static func _curtain(t) -> void:
	var img := _pixels()
	var known := true
	var join := true
	var gaps := 0
	var last := Vector2.INF
	var towers: Array[Array] = []
	for p in WarCurtain.pieces():
		known = known and WarFieldAtlas.has(p[0])
		if p[0] in WarCurtain.RUNS:
			var step: Vector2 = (p[1] as Vector2) - last
			gaps += int(step == Vector2(-96.0, 48.0) * 4.0)
			join = join and (last == Vector2.INF or step == Vector2(-96.0, 48.0) or step == Vector2(-96.0, 48.0) * 4.0)
			last = p[1]
		elif String(p[0]).begins_with("curtain_tower"):
			towers.append(p)
	for d in WarCurtain.north():
		known = known and WarFieldAtlas.has(d.set)
	t.check(known and towers.size() == 4, "every piece of the wall has its picture")
	var by := WarCurtain.beside_gate()
	join = join and gaps == 1 and WarCurtain.gate_at() - by[0][1] == Vector2(-96.0, 48.0) and by[1][1] - WarCurtain.gate_at() == Vector2(-96.0, 48.0)
	t.check(join, "each run begins where the last ends, and the gate with a run on each side fills the one gap")
	var on := true
	var seen := true
	for g: Vector2 in WarWallWalk.slots():
		var under := g.x - (WarWallWalk.deck_h(g.y) - WarCurtain.WALK) / 32.0
		on = on and under > WarCurtain.FACE - WarCurtain.THICK + 0.15 and under < WarCurtain.FACE - 0.2
		var feet := Iso.ground_to_screen(g) - Vector2(0.0, WarWallWalk.deck_h(g.y))
		for up: float in [1.0, 8.0, 15.0]:
			for p in towers:
				seen = seen and not _covers(img, p[0], p[1], feet - Vector2(0.0, up))
	t.check(on, "both ranks of the walk's archers stand on the walk")
	t.check(seen, "no tower stands before an archer's place")
	t.check(WarCurtain.gate_picture(8) == "curtain_gate" and WarCurtain.gate_picture(4) == "curtain_gate_damaged" and WarCurtain.gate_picture(0) == "curtain_gate_ruins",
		"the gate shows whole, scarred, then ruined as the blows land")
	t.check(WarCurtain.flames().size() == 6 and WarCurtain.flames(4).size() == 5 and WarCurtain.flames(0).size() == 4, "the brackets beside the gate go down with it, one by one")


## The bridge's fires stand on its posts, whole or broken, and the water that shows them lies between the banks, clear of the deck.
static func _firelight(t) -> void:
	var img := _pixels()
	var held := true
	for tail: String in ["", "_broken"]:
		for i in WarStoneBridge.POSTS.size():
			held = held and _covers(img, ("bridge_deck" if i < 2 else "bridge_rail") + tail, Vector2.ZERO, WarStoneBridge.POSTS[i])
	t.check(held and WarFieldAtlas.has("bridge_basket"), "a fire basket stands on each of the bridge's four posts")
	var burns := true
	var open := true
	var shown := true
	for f in _fields():
		var at := WarStoneBridge.fires(f)
		var lamps := WarAir.lamps(f)
		burns = burns and lamps.size() == at.size()
		for i in at.size():
			burns = burns and Vector2(lamps[i].x, lamps[i].y) == at[i] and absf(WarStoneBridge.post_ground(f, i).y - f.ford_y()) < WarStoneBridge.ANCHOR.y + 0.3
		var strips := WarAir.waters(f)
		open = open and strips.size() == 2
		var images := 0
		for l in lamps:
			if Geometry2D.is_point_in_polygon(Vector2(l.x, l.y + 2.0 * l.z), strips[1]):
				images += 1
		shown = shown and images >= 1
		for k in 2:
			var side := -1.0 if k == 0 else 1.0
			for d: float in [3.2, 5.0, 8.0]:
				var y := f.ford_y() + side * d
				var b := WarLand.banks(f, y)
				open = open and Geometry2D.is_point_in_polygon(Iso.ground_to_screen(Vector2(lerpf(b.x, b.y, 0.75), y)), strips[k])
				open = open and not Geometry2D.is_point_in_polygon(Iso.ground_to_screen(Vector2(b.y + 0.3, y)), strips[k])
			open = open and not Geometry2D.is_point_in_polygon(Iso.ground_to_screen(f.ford().get_center()), strips[k])
	t.check(burns, "each fire over the river has its lamp, on the bridge's edge")
	t.check(shown, "at either crossing a fire's own image falls on open water")
	t.check(open, "the water the light map leaves dark lies between the banks and off the deck")


## The clouds' shadows drift over the field with the towns' wind; one town always has the same sky.
static func _clouds(t) -> void:
	var f := _fields()[0]
	var air := WarAir.new().setup(f, null, null, null, "Aldermere")
	var same := WarAir.new().setup(f, null, null, null, "Aldermere")
	t.check(not air.is_processing() and air.drift == same.drift, "without a grade there is no sky, and one town has one sky")
	air._grade = ShaderMaterial.new()
	air._grade.shader = preload("res://src/game/town/town_grade.gdshader")
	air._clouds = true
	var from := air.drift
	air._process(2.0)
	t.check(air.drift.is_equal_approx(from + TownAir.WIND * 2.0) and air._grade.get_shader_parameter("cloud_drift") == air.drift, "the clouds drift with the towns' wind")
	air.free()
	same.free()


## The village: its houses stand where nobody trod and nothing else stands, dark and empty; its lanes are free.
static func _village(t) -> void:
	var known := true
	var firm := true
	var free := true
	var solids := WarVillage.solids()
	for i in solids.size():
		var r := solids[i]
		known = known and WarFieldAtlas.has(WarVillage.HOUSES[i].set)
		firm = firm and WarVillage.SOLID_GROUND.encloses(r) and not WarLand.walked(r.grow(WarVillage.SPARE))
		for other in WarFarm.solids():
			free = free and not r.intersects(other)
		for f in _fields():
			for other in WarFieldDressing.solids(f):
				free = free and not r.intersects(other)
		for x in 5:
			for y in 5:
				free = free and not WarVillage.near_lane(r.position + r.size * Vector2(x, y) * 0.25)
	t.check(known and solids.size() == 6, "the village's houses have their pictures")
	t.check(firm, "each stands on ground nobody trod in 102 battles, with a unit and a half to spare")
	t.check(free, "none stands in another thing or on a lane")
	var past := true
	for d in WarVillage.south():
		past = past and WarFieldAtlas.has(d.set) and d.at.y > WarField.MAP.end.y
	for d in WarVillage.low():
		past = past and WarFieldAtlas.has(d.set)
	t.check(past, "the rest of it stands past the map's south edge, each with its picture")
	var img := _pixels()
	var lit := 0
	for n: String in ["empty_gpt_chapel", "empty_barn", "empty_watermill", "empty_cottage_blue"]:
		var r := Rect2i(WarFieldAtlas.rect(n))
		for y in r.size.y:
			for x in r.size.x:
				var c := img.get_pixel(r.position.x + x, r.position.y + y)
				lit += int(c.a > 0.5 and c.r > 0.85 and c.g > 0.58 and c.b < 0.36)
	t.check(lit < 6, "no window is lit (%d bright pixels)" % lit)
	var both := true
	for f in _fields():
		var city := WarFieldCity.new(f)
		var here := city.blockers()
		WarLand.forced_old = true
		both = both and city.blockers() == here
		WarLand.forced_old = false
		var ways := WarVillage.lanes(f.road())
		both = both and is_equal_approx((ways[0][0] as Vector2).y, WarFarm.road_y(f.road(), WarVillage.LANE_X))
	t.check(both, "the same ground is solid with the old look, and the lane leaves the camp road")


## The redrawn pictures are of the old ones' size, so no man is hidden who was seen.
static func _standing(t) -> void:
	for old: String in WarLand.REDRAWN:
		var new: String = WarLand.REDRAWN[old]
		var there := WarFieldAtlas.has(new) and WarFieldAtlas.has(old)
		t.check(there and WarFieldAtlas.anchor(new).y <= WarFieldAtlas.anchor(old).y + 8.0, "%s for %s: no taller by more than 8 px (%d, %d)"
			% [new, old, WarFieldAtlas.anchor(new).y if there else -1.0, WarFieldAtlas.anchor(old).y if there else -1.0])


## The old terrain: no bridge, no river of ours, every piece kept.
static func _old(t) -> void:
	WarLand.forced_old = true
	var f := _fields()[0]
	var art := WarFieldArt.new().setup(f, "")
	t.check(art.bridge == null, "--terrain=old has no stone bridge")
	t.check(WarLand.picture("forest_oak_1") == "forest_oak_1" and WarLand.mirrored({"set": "rock_1", "flip": true}), "its trees and stones are the old pictures, mirrored as they were")
	var grove := art.get_children().filter(func(n: Node) -> bool: return n is WarFieldArt.Bulk and n.kind == &"grove")
	t.check(grove.is_empty(), "it has no grove")
	var city := WarFieldCity.new()
	t.check(WarFieldFloor.area() == WarField.MAP.grow(8.0) and city.drawn() == WarField.MAP.grow(4.0), "its ground and what the camera shows of it reach as far as they did")
	TownLook.active = Town.Look.DAY
	t.check(city.look_grade().is_empty(), "by day it has the look's own grade")
	var floor_node := WarFieldFloor.new().setup(f, WarFieldArt.fires(f))
	var img := floor_node.zone_map()
	var woods := true
	for i in 200:
		var c := Vector2i((i * 53) % img.get_width(), (i * 7) % 24)  # 6 units deep, north of the map
		var x := WarFieldFloor.area().position.x + (float(c.x) + 0.5) * WarFieldFloor.CELL
		if x < WarFieldFloor.COBBLE_X and absf(x - WarField.STREAM_X - 1.5) > 2.0:
			woods = woods and roundi(img.get_pixelv(c).r * 255.0) == WarFieldTerrain.T_FOREST
	t.check(woods, "and woods all round it")
	floor_node.free()
	art.free()
	WarLand.forced_old = false

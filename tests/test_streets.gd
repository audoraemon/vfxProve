extends RefCounted
## Real streets and props in order (GroundSkin.streets()): every paved street is on the map, every door has its way to one, no way runs through a
## house, one lamp design stands in the whole town, and no bush grows on paving. (What it looks like needs a graphics card: tools/dev/real_light/shots.gd.)

const DAY := Town.Look.DAY


static func run(t) -> void:
	var was = TownLook.active
	for id: StringName in [&"aldermere", &"capital"]:
		City.use(id)
		TownLook.active = Town.Look.CURRENT
		t.check(not GroundSkin.streets() and GroundSkin.lamp_set() == "", "%s: the plain look keeps its ground and its lamps" % id)
		TownLook.active = DAY
		t.check(GroundSkin.streets(), "%s: by day it has real streets" % id)
		_streets(t, id)
		_doors(t, id)
		_shrubs(t, id)
		_lamps(t, id)
		_quick(t, id)
	TownLook.active = was
	City.use(&"aldermere")


static func _streets(t, id: StringName) -> void:
	var rects := GroundSkin.street_rects()
	var off := []
	for h: Rect2 in City.current().houses():
		for r in rects:
			if r.grow(-0.05).intersects(h):
				off.append(h)
	t.check(rects.size() >= 4 and off.is_empty(), "%s: %d stretches of street, none under a house: %s" % [id, rects.size(), off])


static func _doors(t, id: StringName) -> void:
	var houses: Array[Rect2] = City.current().houses()
	var out: Array = []
	var took := Time.get_ticks_msec()
	GroundSkin._paths_city = null
	var ways := GroundSkin.way_list()
	out.assign(ways.filter(func(w: Array) -> bool: return is_equal_approx(w[2], GroundSkin.PATH_WIDTH) and w[3] == GroundSkin.Way.FOOT))
	took = Time.get_ticks_msec() - took
	var without := []
	var painted := 0  # houses whose way begins at the door in their side wall, where it is painted
	var side := City.current().side_doors()
	for h in houses:
		var starts := func(door: Vector2) -> bool: return out.any(func(w: Array) -> bool: return (w[0] as Vector2).distance_to(door) < 0.02)
		if side.has(h) and starts.call(GroundSkin._before(h, true)):
			painted += 1
		elif not starts.call(GroundSkin._before(h, false)):
			without.append(h)
	print("  %s: %d of %d houses with a side door have the way at it" % [id, painted, side.size()])
	t.check(side.size() > 10 and painted > side.size() / 2, "%s: most houses with a side door have the way at it (%d of %d)" % [id, painted, side.size()])
	print("  %s: %d pieces of path, %d of road, worked out in %d ms" % [id, out.size(), GroundSkin.way_list().size(), took])
	t.check(GroundSkin.way_list().size() < 700, "%s: few enough pieces for the shader to look through (%d)" % [id, GroundSkin.way_list().size()])
	t.check(without.size() <= houses.size() / 20, "%s: %d of %d doors have no way to the street: %s" % [id, without.size(), houses.size(), without])
	var through := 0
	for w: Array in out:
		for h in houses:
			for k in 11:
				if h.grow(-0.04).has_point((w[0] as Vector2).lerp(w[1], k / 10.0)):
					through += 1
					break
	t.check(through == 0, "%s: no way to a door runs through a house (%d do)" % [id, through])


static func _shrubs(t, id: StringName) -> void:
	var spots := TownFloor.shrub_spots()
	var bad := 0
	for s: Dictionary in spots:
		for r in GroundSkin.street_rects():
			if r.has_point(s.at):
				bad += 1
	t.check(not spots.is_empty() and bad == 0, "%s: %d shrubs, none in a street" % [id, spots.size()])


static func _lamps(t, id: StringName) -> void:
	var want := "street_lamp_iron" if id == &"capital" else "street_lamp_wood"
	t.check(GroundSkin.lamp_set() == want and DecorSprites.name_for(Decor.Kind.LAMP, 3, Vector2.ZERO, Vector2.INF, true) == want, "%s: a yard lamp is the town's lamp" % id)
	t.check(DecorSprites.decor_set(want).has("glass") and SpriteArt.sprite(want).get("glass", Rect2()).has_area(),
		"%s: its lamp has a glass, as a prop and as a structure" % id)
	var set_ := DecorSprites.decor_set(want)
	var street := TownLookDecor.sprite_of(TownLookDecor.Prop.LAMP)
	t.check(street.drawn == set_.size and street.glass == set_.glass and street.anchor == set_.anchor, "%s: and so are the street's own lamps" % id)
	t.check(street.size.x <= TownLookDecor.DAY_SHIFT.x and street.size.y <= TownLookDecor.BAND_Y, "%s: the lamp fits its place in the atlas" % id)


## The list of props costs about the same by day as in the plain look, the best of two each. (On 2026-12-29 it laid the whole town out again for
## every prop: 20 times slower, and an Endless night took a minute to begin.)
static func _quick(t, id: StringName) -> void:
	var best := {}
	for look: Town.Look in [Town.Look.CURRENT, DAY, Town.Look.CURRENT, DAY]:
		TownLook.active = look
		var from := Time.get_ticks_usec()
		TownDecor.spots()
		best[look] = mini(best.get(look, 1 << 60), Time.get_ticks_usec() - from)
	t.check(best[DAY] < best[Town.Look.CURRENT] * 4, "%s: the props by day take %d ms, in the plain look %d ms" % [id, best[DAY] / 1000, best[Town.Look.CURRENT] / 1000])
	var mine := City.current().houses()
	mine.clear()
	t.check(not City.current().houses().is_empty(), "%s: whoever asks for the houses gets a list of their own" % id)

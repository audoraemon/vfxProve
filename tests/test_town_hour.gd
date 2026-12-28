extends RefCounted
## Evening and dawn (docs/superpowers/specs/2026-12-28-evening-and-dawn.md): a noon is the day as it was, an evening and a dawn change only what is
## seen, and the hour's roll moves no other. (What it looks like: tools/dev/real_light/shots.gd --hour=evening|dawn.)

const DAY := Town.Look.DAY


static func run(t) -> void:
	var look: int = TownLook.active
	var hour := TownHour.active
	var city := City.current().id()
	TownLook.sun_enabled = true
	TownHour.enabled = true
	City.use(&"aldermere")
	_looks(t)
	_shadows(t)
	_rolls(t)
	_mist(t)
	City.use(city)
	TownHour.enabled = true
	TownHour.active = hour
	TownLook.active = look


## Everything TownLook says of `look`.
static func _all(look: int) -> Array:
	return [TownLook.ground_tint(look), TownLook.light_tint(look), TownLook.shadow_colour(look), TownLook.tree_shadow_colour(look),
		TownLook.grade(look), TownLook.atmosphere(look), TownLook.sprite_params(look), TownLook.bloom(look), TownMist.mist_colour(look)]


static func _looks(t) -> void:
	TownLook.active = DAY
	TownHour.active = TownHour.NOON
	var noon := _all(DAY)
	var night := _all(Town.Look.NIGHT)
	var old := _all(Town.Look.CURRENT)
	for h: int in [TownHour.EVENING, TownHour.DAWN]:
		TownHour.active = h
		var now := _all(DAY)
		for i in now.size():
			t.check(now[i] != noon[i], "hour %d has its own %s" % [h, ["ground", "light", "shadow", "tree shadow", "grade", "atmosphere", "walls", "glow", "mist"][i]])
		for i: int in [4, 5, 6, 7]:
			for k: String in noon[i]:
				t.check((now[i] as Dictionary).has(k), "hour %d keeps %s" % [h, k])
		t.check(_all(Town.Look.NIGHT) == night and _all(Town.Look.CURRENT) == old, "hour %d leaves NIGHT and CURRENT alone" % h)
		t.check(HouseLife.day_window() > HouseLife.DAY_WINDOW, "hour %d: the windows show more" % h)
		TownHour.enabled = false
		t.check(_all(DAY) == noon, "--hours=off: hour %d is a noon" % h)
		TownHour.enabled = true
		TownLook.sun_enabled = false
		var plain := _all(DAY)
		TownHour.active = TownHour.NOON
		t.check(_all(DAY) == plain, "--sun=off has no hours")
		TownLook.sun_enabled = true
	# Every setting a table names is one its shader has (a misspelt name would change nothing, silently).
	var grade := FileAccess.get_file_as_string("res://src/game/town/town_grade.gdshader")
	var walls := FileAccess.get_file_as_string("res://src/environment/art/structure_sprite.gdshader")
	for h: int in TownHour.WAYS:
		for k: String in (TownHour.WAYS[h][&"grade"] as Dictionary).keys() + (TownHour.WAYS[h][&"atmosphere"] as Dictionary).keys():
			t.check(grade.contains(" %s = " % k), "the grade has %s" % k)
		for k: String in TownHour.WAYS[h][&"sprite"]:
			t.check(walls.contains(" %s = " % k), "the building shader has %s" % k)


static func _shadows(t) -> void:
	TownLook.active = DAY
	TownHour.active = TownHour.NOON
	t.check(TownHour.sun_fall() == TownShadows.SUN, "a noon's shadows fall as they did")
	var art := SpriteArt.sprite("town_tower")
	var still: Texture2D = art.stills[&"intact"]
	var noon := TownShadows.mask_for(still, art)
	TownHour.active = TownHour.EVENING
	var fall := TownHour.sun_fall()
	t.check(fall.x > TownShadows.SUN.x * 1.5 and fall.y > TownShadows.SUN.y * 1.5 and fall.x <= 1.0, "an evening's are long, and leave no gaps (%s)" % fall)
	var evening := TownShadows.mask_for(still, art)
	t.check((evening.size as Vector2).x > (noon.size as Vector2).x + 20.0, "each hour has its own masks")
	TownHour.active = TownHour.NOON
	t.check(TownShadows.mask_for(still, art) == noon, "a noon after an evening has its own back")
	_walls(t)
	TownLook.active = Town.Look.NIGHT
	TownHour.active = TownHour.EVENING
	t.check(TownHour.sun_fall() == TownShadows.SUN, "NIGHT's moon stands where it stood")
	TownLook.active = DAY


## A town wall's stretches share one shadow, each its own slanted piece of it. The run's beginning holds as much shadow as any place one
## period on (it was missing what the columns before it throw: a saw-toothed edge).
static func _walls(t) -> void:
	for h: int in [TownHour.NOON, TownHour.EVENING]:
		TownHour.active = h
		for mirror: bool in [false, true]:
			var art: Dictionary = SpriteArt.sprite("town_wall").duplicate()
			art.mirror = mirror
			var mask := TownShadows.mask_for(art.stills[&"intact"], art)
			var run: PackedVector2Array = mask.run
			var img := (mask.tex as Texture2D).get_image()
			var period := int(float(art.period) * 32.0)
			var x0 := int(run[0].x if mirror else run[1].x)
			var odd := 0
			var dark := 0
			for x in range(x0 + 1, x0 + 60):
				var drop := int(round(TownShadows.diamond_y(run, x + period, true, true) - TownShadows.diamond_y(run, x, true, true)))
				var y := int(TownShadows.diamond_y(run, x, true, true))
				for k in range(2, 18):
					if y + k + maxi(drop, 0) + 3 >= img.get_height() or y + k + mini(drop, 0) < 0:
						continue
					var here := img.get_pixel(x + 2, y + k + 2).a > 0.5
					dark += 1 if here else 0
					odd += 1 if here != (img.get_pixel(x + period + 2, y + k + drop + 2).a > 0.5) else 0
			t.check(odd <= 8, "hour %d, mirrored %s: the wall's shadow is whole from its run's start (%d odd pixels, %d dark)" % [h, mirror, odd, dark])
			if mirror:
				t.check(dark > 100, "and falls on the ground before it")
			var fall := TownHour.sun_fall()
			var parts := TownShadows.strip_quads(run, x0 + 10.0, x0 + 90.0, 60.0, fall)
			var next := TownShadows.strip_quads(run, x0 + 90.0, x0 + 170.0, 60.0, fall)
			t.check(parts[1][1].is_equal_approx(next[1][0]) and parts[1][2].is_equal_approx(next[1][3]), "neighbouring stretches share their edge")
			t.check((parts[1][2] - parts[1][1]).is_equal_approx(fall * 60.0), "which slants as the sun falls")


static func _rolls(t) -> void:
	t.check(TownHour.from_args(["--hour=evening"]) == TownHour.EVENING and TownHour.from_args(["--hour=dawn"]) == TownHour.DAWN
		and TownHour.from_args([]) == TownHour.NOON, "--hour= picks one")
	var slot := GodSlot.new()
	var seen := {TownHour.NOON: 0, TownHour.EVENING: 0, TownHour.DAWN: 0}
	var days := 0
	var steady := true
	var nights_noon := true
	for i in 1200:
		slot.seed = 1000 + i
		var h := GodNight.hour_for(slot, "warning")
		if GodNight.look_for(slot, "warning") != DAY:
			nights_noon = nights_noon and h == TownHour.NOON
			continue
		days += 1
		seen[h] += 1
		steady = steady and h == GodNight.hour_for(slot, "warning")
	t.check(nights_noon, "a night has no hour")
	t.check(steady, "the hour stays after a quit and a return")
	t.check(absf(float(seen[TownHour.EVENING]) / days - TownHour.EVENING_CHANCE) < 0.08, "evenings: %d of %d days" % [seen[TownHour.EVENING], days])
	t.check(absf(float(seen[TownHour.DAWN]) / days - TownHour.DAWN_CHANCE) < 0.08, "dawns: %d of %d days" % [seen[TownHour.DAWN], days])


static func _mist(t) -> void:
	TownLook.active = DAY
	for h: int in [TownHour.NOON, TownHour.EVENING, TownHour.DAWN]:
		TownHour.active = h
		var m := TownMist.new().setup(DAY)
		t.check((m.street_mist != null) == (h == TownHour.DAWN), "hour %d: mist in the streets only at dawn" % h)
		if m.street_mist != null:
			t.check(m.street_mist.z_index == 0 and m.street_mist.color.a > 0.0 and TownMist.zones().all(func(r: Rect2) -> bool:
				return not r.intersects(City.current().town())), "it lies on the ground under what stands; the other mist still keeps out of the town")
		m.free()

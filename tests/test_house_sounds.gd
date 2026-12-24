extends RefCounted
## House Life Task 6 (Track E) (docs/superpowers/plans/2026-12-01-kak-house-life.md; spec section 8): house sounds. The cues
## house_voices (a loop) and rubble_knock (three or more takes) are in the catalog and their files exist. The 3 voices go to the
## nearest lived-in houses (HALF or FULL) in reach, the empty and the few get none; a voice's level follows inside / capacity; a
## house in its fear dark (set by HouseLife) hushes its voice and gets it back; a knock sounds with each trapped-dust puff, never
## the same take twice running; and everything is silent in FLOW, --capture and headless runs (HouseSounds.on is off by default
## here, and this suite turns it on and restores it).

const Reg := preload("res://tests/test_house_registry.gd")
const Life := preload("res://tests/test_house_life.gd")
const DT := 0.05


static func run(t) -> void:
	var was_on := HouseSounds.on
	var was_life := HouseLife.on
	var was_moving := HouseLife.moving
	t.check(not was_on and not HouseSounds.default_on(), "a headless run is silent by default (as the music is)")
	HouseLife.on = true
	HouseLife.moving = true
	_catalog(t)
	_silent(t)
	_voices(t)
	await _knock(t)
	HouseSounds.on = was_on
	HouseLife.on = was_life
	HouseLife.moving = was_moving


static func _catalog(t) -> void:
	t.check(HouseSounds.VOICES == 3, "3 voices")
	var voices: Dictionary = Sfx.CATALOG.get(&"house_voices", {})
	t.check(not voices.is_empty() and voices.get("loop", false) == true, "house_voices is in the catalog and loops")
	var knock: Dictionary = Sfx.CATALOG.get(&"rubble_knock", {})
	t.check(not knock.is_empty() and int(knock.get("variants", 1)) >= 3, "rubble_knock is in the catalog with 3 or more takes")
	for cue: StringName in [&"house_voices", &"rubble_knock"]:
		for path in Sfx.paths_for(cue):
			t.check(ResourceLoader.exists(path), "%s: file exists (%s)" % [cue, path])
	var s := Sfx.load_stream(&"house_voices")
	t.check(s is AudioStreamWAV and (s as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD and s.get_length() >= 8.0,
		"the voices loop is a long loop (%.1f s)" % s.get_length())
	t.check(HouseSounds.voice_db(1.0) > HouseSounds.voice_db(0.5) and HouseSounds.voice_db(0.5) > HouseSounds.voice_db(1.0 / 3.0)
		and is_equal_approx(HouseSounds.voice_db(1.0), float(voices.get("db", 0.0))), "the level climbs with how full the house is")
	t.check(HouseSounds.has_voice(HouseRegistry.State.HALF) and HouseSounds.has_voice(HouseRegistry.State.FULL)
		and not HouseSounds.has_voice(HouseRegistry.State.EMPTY) and not HouseSounds.has_voice(HouseRegistry.State.FEW)
		and not HouseSounds.has_voice(HouseRegistry.State.DEAD) and not HouseSounds.has_voice(HouseRegistry.State.FLED),
		"only a half-full or full house has a voice")


## The screen point a house's voice plays from.
static func _at(s: Structure) -> Vector2:
	return Iso.ground_to_screen(s.center())


static func _sounds(w: Dictionary) -> HouseSounds:
	for n in (w.town as Town).look_nodes():
		if n is HouseSounds:
			return n
	return null


## Everyone in: every resident of every house indoors for the night.
static func _all_in(reg: HouseRegistry, inside: bool) -> void:
	for s in reg.houses():
		for p in reg.residents(s):
			p.night_indoors = inside


static func _silent(t) -> void:
	HouseSounds.on = false
	var w := Reg._world(Town.Look.NIGHT)
	var reg: HouseRegistry = (w.crowd as Crowd).houses
	var sounds := _sounds(w)
	t.check(sounds != null and reg != null, "NIGHT: the town has its HouseSounds")
	if sounds == null or reg == null:
		Reg._done(w)
		return
	_all_in(reg, true)
	var a := reg.houses()[0]
	sounds.assign(_at(a), 1.0e6)
	for i in 20:
		sounds.step(0.1)
	t.check(sounds._voices.is_empty() and sounds.following().is_empty(), "silent: no voice is made or follows a house")
	t.check(sounds.knock(a.center()) == null, "silent: no knock")
	Reg._done(w)


static func _voices(t) -> void:
	HouseSounds.on = true
	var w := Reg._world(Town.Look.NIGHT)
	var crowd: Crowd = w.crowd
	var town: Town = w.town
	var reg := crowd.houses
	var sounds := _sounds(w)
	var life := town.house_life
	if sounds == null or reg == null or life == null:
		t.check(false, "NIGHT: the registry, HouseLife and HouseSounds exist")
		Reg._done(w)
		return
	var a := Life._family_of_four(reg, crowd)
	t.check(a != null, "a family of four exists")
	if a == null:
		Reg._done(w)
		return
	var fam := reg.residents(a)
	a.house_slots = 4
	var far := 1.0e6  # every house is in reach: only the nearest 3 count

	# The volume follows inside / capacity; an empty house, and a few, get no voice.
	var levels := {}
	for n: int in [0, 1, 2, 4]:
		Life._put_in(fam, n)
		Life._run(life, 0.5)
		sounds.assign(_at(a), far)
		var follows := sounds.following().has(a)
		t.check(follows == (n >= 2), "%d of 4 in: %s" % [n, "a voice" if n >= 2 else "no voice"])
		if follows:
			levels[n] = sounds.level_of(a)
	t.check(levels.has(2) and levels.has(4) and levels[2] < levels[4]
		and is_equal_approx(levels[4], HouseSounds.voice_db(1.0)) and is_equal_approx(levels[2], HouseSounds.voice_db(0.5)),
		"the level follows inside / capacity: 2 of 4 is quieter than 4 of 4 (%s)" % [levels])
	t.check(sounds.following() == [a], "only the one lived-in house has a voice (%d)" % sounds.following().size())

	# The 3 voices go to the 3 nearest lived-in houses in reach.
	_all_in(reg, true)
	Life._run(life, 0.5)
	var lived: Array = []
	for s in reg.houses():
		if HouseSounds.has_voice(reg.state(s)):
			lived.append(s)
	var centre := _at(a)
	lived.sort_custom(func(x: Structure, y: Structure) -> bool: return (_at(x) - centre).length() < (_at(y) - centre).length())
	t.check(lived.size() > HouseSounds.VOICES, "more lived-in houses than voices (%d)" % lived.size())
	sounds.stop()
	sounds.assign(centre, far)
	var got := sounds.following()
	var want: Array = lived.slice(0, HouseSounds.VOICES)
	t.check(got.size() == HouseSounds.VOICES and want.all(func(s: Structure) -> bool: return got.has(s)),
		"the 3 voices go to the 3 nearest lived-in houses")
	# Out of reach: nobody near the centre, so nobody has a voice.
	sounds.assign(centre + Vector2(1.0e5, 1.0e5), 100.0)
	t.check(sounds._want.all(func(x: float) -> bool: return x == 0.0), "a house out of reach has no voice (the voices fade)")
	# Moving the centre moves the voices.
	var far_one: Structure = lived[lived.size() - 1]
	sounds.stop()
	sounds.assign(_at(far_one), far)
	t.check(sounds.following().has(far_one), "a voice follows the camera to the houses near it")

	# Fade: a voice rises toward its level and falls back when its house is hushed.
	_all_in(reg, false)
	Life._put_in(fam, 4)
	Life._run(life, 0.5)
	sounds.stop()
	sounds._tick = 99.0
	sounds.assign(_at(a), far)
	var i := sounds._on.find(a)
	sounds.step(0.4)
	t.check(i >= 0 and sounds._gain[i] > 0.4 and sounds._gain[i] < 1.0, "a new voice fades in, not at once (%.2f)" % sounds._gain[i])
	for k in 20:
		sounds.step(0.1)
	t.check(is_equal_approx(sounds._gain[i], 1.0), "and reaches its level")

	# Fear dark (HouseLife sets house_fear): the voice hushes, then returns with the windows.
	var door := reg.door_point(a)
	var pts: Array[Vector2] = [door + Vector2(0.0, 2.0)]
	crowd.danger_landed.emit("test", pts, 1.0)
	var hushed := false
	var fear_at := -1.0
	var tt := 0.0
	while tt < 8.0 and not hushed:
		life.step(DT)
		tt += DT
		if a.house_fear > 0.0:
			sounds.assign(_at(a), far)
			hushed = sounds.want_of(a) == 0.0
			fear_at = tt
	t.check(hushed and fear_at <= HouseLife.FEAR_DARK.y + 0.5, "in its fear dark the voice hushes (house_fear %.1f)" % a.house_fear)
	for k in 10:
		sounds.step(0.1)
	t.check(sounds._gain[i] < 1.0, "and its gain falls (%.2f)" % sounds._gain[i])
	var back := false
	tt = 0.0
	while tt < 12.0 and not back:
		life.step(DT)
		tt += DT
		if a.house_fear <= 0.0 and a.house_lit > 0:
			sounds.assign(_at(a), far)
			back = sounds.want_of(a) == 1.0
	t.check(back, "the voice comes back once the windows do")

	# A house that burned down, or whose family is dead, has no voice.
	a.destroy(a.center(), &"fire")
	Life._run(life, 0.5)
	sounds.assign(_at(a), far)
	t.check(not sounds.following().has(a) or sounds.want_of(a) == 0.0, "a fallen house has no voice")
	Reg._done(w)


static func _knock(t) -> void:
	HouseSounds.on = true
	var root := (Engine.get_main_loop() as SceneTree).root
	var sfx := Sfx.new()
	root.add_child(sfx)
	await t.process_frame
	t.check(sfx._pool.size() == Sfx.POOL_SIZE, "the Sfx pool is ready (%d players)" % sfx._pool.size())
	var w := Reg._world(Town.Look.NIGHT)
	var crowd: Crowd = w.crowd
	var town: Town = w.town
	town.sfx = sfx
	var reg := crowd.houses
	var sounds := _sounds(w)
	var life := town.house_life
	var ruin := Life._other(reg, [], 2) if reg != null else null
	if sounds == null or life == null or ruin == null:
		t.check(false, "NIGHT: HouseSounds, HouseLife and a lived-in dwelling exist")
		Reg._done(w)
		sfx.free()
		return
	var fam := reg.residents(ruin)
	Life._put_in(fam, 1)
	Life._run(life, 0.5)
	ruin.destroy(ruin.center(), &"fire")
	Life._run(life, 0.5)

	# A direct knock: faint, from the catalog's rubble_knock, a positional one-shot at the puff.
	var p := sounds.knock(ruin.center())
	t.check(p != null and p.stream != null and p.stream.resource_path.contains("rubble_knock")
		and absf(p.volume_db - HouseSounds.KNOCK_DB) <= Sfx.LEVEL_JITTER_DB + 0.01 and p.playing,
		"a knock is a faint rubble_knock take (%s, %.1f dB)" % [p.stream.resource_path if p != null else "none", p.volume_db if p != null else 0.0])

	# Each trapped-dust puff comes with a knock, never the same take twice running.
	Sfx._last_variant.erase(&"rubble_knock")
	sfx._rng.seed = 7  # (a fixed draw: by chance two of the three takes alternated through all ten puffs, about once in 250 runs)
	var takes: Array[int] = []
	var puffs := [0]
	var on_puff := func(s: Structure, _at_: Vector2) -> void:
		if s == ruin:
			puffs[0] += 1
			takes.append(int(Sfx._last_variant.get(&"rubble_knock", -1)))  # HouseSounds is connected first: its knock is done
	life.dust_puffed.connect(on_puff)
	var entry := {"p": fam[1], "left": 999.0, "site": ruin}
	crowd.rescue.trapped.append(entry)
	for i in int(20.0 / DT):
		life.step(DT)
	var distinct := {}
	var repeated := false
	for i in takes.size():
		distinct[takes[i]] = true
		repeated = repeated or (i > 0 and takes[i] == takes[i - 1])
	t.check(puffs[0] >= 8 and takes.size() == puffs[0] and not takes.has(-1), "every puff comes with a knock (%d puffs)" % puffs[0])
	t.check(not repeated and distinct.size() >= 3, "never the same take twice in a row, and all the takes are heard (%s)" % [takes])

	# Nobody trapped: no puff, no knock. Silent: puffs come, no knock.
	crowd.rescue.trapped.erase(entry)
	Life._run(life, 0.5)
	var before: int = puffs[0]
	Life._run(life, 5.0)
	t.check(puffs[0] == before, "nobody trapped: no puff, so no knock")
	HouseSounds.on = false
	Sfx._last_variant.erase(&"rubble_knock")
	crowd.rescue.trapped.append(entry)
	Life._run(life, 6.0)
	t.check(puffs[0] > before and not Sfx._last_variant.has(&"rubble_knock"), "silent: the dust puffs and nothing knocks")
	crowd.rescue.trapped.erase(entry)
	life.dust_puffed.disconnect(on_puff)
	Reg._done(w)
	sfx.free()

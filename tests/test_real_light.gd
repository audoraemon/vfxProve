extends RefCounted
## The lamps' light by the way each wall faces (TownRelief) and the rivers' living water (TownWater): every building set has its
## face map; NIGHT has the light, DAY and NIGHT the water, CURRENT neither; a lamp that goes out, a building that falls or is
## repaired and a boat carried off change only what they should; everything goes with the town.


static func run(t) -> void:
	_faces(t)
	for id: StringName in [&"aldermere", &"capital"]:
		City.use(id)
		_looks(t, id)
	City.use(&"aldermere")
	_lamps(t)
	_falls(t)
	_water_follows(t)
	_powers(t)
	_off(t)


static func _build(look: Town.Look) -> Array:
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	var ground := Node2D.new()
	var town := Town.new()
	town.look = look
	town.build(env, ground)
	return [town, env, ground]


static func _free(parts: Array) -> void:
	var town: Town = parts[0]
	var env: EnvironmentField = parts[1]
	var lights := env.lights
	town.teardown()
	town.free()
	env.clear()
	env.free()
	(parts[2] as Node).free()
	lights.free()


static func _pools(town: Town) -> TownPools:
	for n in town.look_nodes():
		if n is TownPools:
			return n
	return null


static func _faces(t) -> void:
	var missing := []
	var wrong := []
	var sets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pixellab/buildings/manifest.json"))
	for n: String in sets:
		var face := TownRelief.face_of(n)
		if face == null:
			missing.append(n)
		elif face.get_size() != Vector2(sets[n].size[0], sets[n].size[1]):
			wrong.append(n)
	t.check(sets.size() > 100 and missing.is_empty(), "every building set has a face map (tools/dev/face_maps.py makes one): %s" % [missing])
	t.check(wrong.is_empty(), "every face map is as big as its building's art: %s" % [wrong])


static func _looks(t, id: StringName) -> void:
	var parts := _build(Town.Look.NIGHT)
	var town: Town = parts[0]
	var pools := _pools(town)
	t.check(pools.relief != null and pools.relief.pieces.size() > 100, "%s: NIGHT's buildings take the lamps' light by their faces" % id)
	t.check(pools.relief.lamp_count() == pools.pool_count(), "%s: a lamp for every pool" % id)
	t.check(pools.relief.atlas.size.y <= 8192, "%s: the atlas fits (%s)" % [id, pools.relief.atlas.size])
	var lit := 0
	var flat_first := true
	var seen_tall := false
	for d in pools.relief.pieces:
		lit += 1 if not (d.near as PackedInt32Array).is_empty() else 0
		flat_first = flat_first and not (d.flat and seen_tall)
		seen_tall = seen_tall or not d.flat
	t.check(lit > 50, "%s: lamps reach many buildings (%d)" % [id, lit])
	t.check(flat_first, "%s: what lies flat is lit under what stands" % id)
	t.check(town.water != null and town.water.counts.get("buildings", 0) > 0 and town.water.counts.flat > 0, "%s: the banks show in the water: %s" % [id, town.water.counts])
	t.check(town.water.counts.get("lamps", 0) > 0, "%s: lamps streak the water" % id)
	_free(parts)
	parts = _build(Town.Look.DAY)
	t.check((parts[0] as Town).water != null and _pools(parts[0]) == null, "%s: DAY has the water and no lamplight" % id)
	_free(parts)
	parts = _build(Town.Look.CURRENT)
	t.check((parts[0] as Town).water == null, "%s: CURRENT keeps the floor's water" % id)
	_free(parts)


## A tower with a fire on it, and its pool.
static func _tower(town: Town, env: EnvironmentField) -> Structure:
	for s in env.structures():
		if not s.sprite.is_empty() and String(s.sprite.name).begins_with("town_tower"):
			return s
	return null


static func _lamps(t) -> void:
	var parts := _build(Town.Look.NIGHT)
	var town: Town = parts[0]
	var pools := _pools(town)
	var relief := pools.relief
	relief.flush()
	t.check(relief.rebakes == relief.pieces.size(), "the first bake is every piece")
	relief.rebakes = 0
	relief.flush()
	t.check(relief.rebakes == 0, "nothing changed: nothing is worked out again")
	# The lamp that reaches a building: put out by a dim laid over it.
	var i := -1
	for l in relief.lamp_count():
		if (relief._by_lamp.get(l, PackedInt32Array()) as PackedInt32Array).size() in range(1, 12):
			i = l
			break
	t.check(i >= 0, "a lamp that reaches a few buildings")
	var g: Vector2 = pools._pools[i].g
	pools._stale = 0
	relief.flush()
	t.check(pools._stale == 0, "nothing changed: the light map is not drawn again")
	TownPools.dim(77, g, 0.05, 1.0)
	pools._refresh(true)
	t.check(is_equal_approx(relief.share_of(i), 0.0), "a dimmed lamp gives its buildings no light (%.2f)" % relief.share_of(i))
	relief.flush()
	var few := relief.rebakes
	t.check(pools._stale > 0, "a building's light changed: the light map is drawn again")
	pools._stale = 0
	pools._paint(pools.canvas())
	t.check(pools._stale > 0, "a lamp changed: the light map is drawn again")
	t.check(few > 0 and few < relief.pieces.size() / 2, "only the buildings it reaches are worked out again (%d of %d)" % [few, relief.pieces.size()])
	TownPools.undim(77)
	pools._refresh(true)
	t.check(is_equal_approx(relief.share_of(i), 1.0), "the dim lifted, the lamp is back")
	_free(parts)


static func _falls(t) -> void:
	var parts := _build(Town.Look.NIGHT)
	var town: Town = parts[0]
	var env: EnvironmentField = parts[1]
	var pools := _pools(town)
	var relief := pools.relief
	var s := _tower(town, env)
	var d := relief.piece_of(s)
	t.check(not d.is_empty() and TownRelief.shows(d), "a standing tower has its light")
	var fires := []
	for p in pools._pools:
		if p.structure == s:
			fires.append(p.i)
	t.check(not fires.is_empty() and is_equal_approx(relief.share_of(fires[0]), 1.0), "the fire on the tower burns")
	s.damage(s.hp * 0.7, s.center(), &"impact")
	relief.flush()
	t.check(s.sprite_state() == &"damaged" and d.state == &"damaged" and d.art == s.sprite.stills[&"damaged"], "a cracked tower's light has its cracked edges (%s)" % [d.state])
	s.damage(1.0e6, s.center(), &"impact")
	t.check(s.destroyed and not TownRelief.shows(d), "a fallen tower has none")
	t.check(relief.share_of(fires[0]) == 0.0, "its fire is out")
	s.restore()
	t.check(TownRelief.shows(d) and is_equal_approx(relief.share_of(fires[0]), 1.0), "a rebuilt one has both again")
	env.remove(s, true, true)
	t.check(is_instance_valid(s) and not TownRelief.shows(d), "one taken away whole (The Swallowing Dark) leaves no light in its shape")
	_free(parts)


static func _water_follows(t) -> void:
	var parts := _build(Town.Look.DAY)
	var town: Town = parts[0]
	var env: EnvironmentField = parts[1]
	var q = null
	for p in town.water._pictures:
		if p.ref is Structure and p.ref.kind != Structure.Kind.BRIDGE:
			q = p
			break
	t.check(q != null and q.visible, "a building by the bank shows in the water")
	var s: Structure = q.ref
	s.damage(s.hp * 0.7, s.center(), &"impact")
	town.water.refresh()
	t.check(q.tex == s.sprite.stills[s.sprite_state()], "cracked, its image cracks too")
	s.damage(1.0e6, s.center(), &"impact")
	t.check(not q.visible, "fallen, its image goes")
	s.restore()
	t.check(q.visible, "rebuilt, it is back")
	var boat = null
	for p in town.water._pictures:
		if p.ref is Decor:
			boat = p
	if boat != null:
		env.remove_decor(boat.ref)
		t.check(not boat.visible, "a boat carried off leaves no image")
	t.check(town.water.wet(Iso.ground_to_screen(TownLayout.RIVER.get_center())) and not town.water.wet(Iso.ground_to_screen(Vector2.ZERO)),
		"the river is wet, the square is not")
	_free(parts)


## A power's light falls on the buildings round it, and is gone with it.
static func _powers(t) -> void:
	var parts := _build(Town.Look.NIGHT)
	var town: Town = parts[0]
	var env: EnvironmentField = parts[1]
	var power: TownPowerLight = null
	for n in town.look_nodes():
		if n is TownPowerLight:
			power = n
	t.check(power != null, "NIGHT has the powers' light")
	power.step()
	t.check(power.lit.is_empty(), "torches are not a power's light: nothing burns, nothing is lit")
	var s := _tower(town, env)
	s._sprite_view = s._new_view()  # a building outside the tree has drawn nothing yet
	var g := s.footprint.end + Vector2(0.4, -0.5)
	env.lights.pulse(g, 2.0, Color(1.0, 0.5, 0.2), 1.5, 1.0)
	power.step()
	t.check(power.lit.has(s.get_instance_id()) and s.sprite_views()[0].power_count > 0, "a burst beside the tower lights it")
	t.check(power.lit.size() < 30, "only what stands round it is lit (%d)" % power.lit.size())
	env.lights._process(2.0)
	power.step()
	t.check(power.lit.is_empty() and s.sprite_views()[0].power_count == 0, "the burst gone, the wall is dark again")
	var flame := PixelParticles.new()
	flame.emitting = true
	s._flames = [flame]
	for i in 10:
		power.step(0.1)
	t.check(power.lit.has(s.get_instance_id()) and _pools(town).fires.size() == 1, "a building in flames lights itself and the ground")
	flame.emitting = false
	for i in 10:
		power.step(0.1)
	t.check(power.lit.is_empty() and power.fires.is_empty() and _pools(town).fires.is_empty(), "put out, its light dies")
	s._flames = [flame]
	flame.emitting = true
	power.step(0.2)
	flame.free()
	for i in 10:
		power.step(0.1)
	t.check(power.fires.is_empty(), "flames that are gone burn no longer")
	_free(parts)


static func _off(t) -> void:
	TownRelief.enabled = false
	var parts := _build(Town.Look.NIGHT)
	var town: Town = parts[0]
	t.check(town.water == null and _pools(town).relief == null and not town.look_nodes().any(func(n): return n is TownPowerLight), "switched off, the town has its old light and water")
	_free(parts)
	TownRelief.enabled = true

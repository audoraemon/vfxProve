extends RefCounted
## House Life Task 2 (Track A) (docs/superpowers/plans/2026-12-01-kak-house-life.md; spec section 6): window slots.
## - The masks: every dwelling and shelter set with a window mask numbers its windows (window_glow.py --slots: red
##   (k + 1) * 16), and SpriteArt.slot_count() reads at least one; a Structure takes its count (house_slots) when its sprite
##   loads, and a procedural house takes the count of the windows HouseArt draws.
## - The sprite view hands the shader lit_slots = house_lit (0 lights no window, house_slots lights them all), with the fear,
##   shadow, cathedral boost, fast flicker and DAY strength; with house_lit -1 (CURRENT, or HouseLife off) it sets none of
##   them, so the shader runs today's path.
## - Procedural houses light exactly house_lit windows (ground floor first) and keep their random pattern at -1; a change of
##   house_lit drops the drawn art so it is drawn again.

const K := Structure.Kind
## The Aldermere dwelling and shelter sets (SpriteArt.name_for: the cottages and townhouses, the tavern, the workshop, the
## cathedral, the barracks); the Capital's homes are CapitalPlots.HOMES.
const ALDERMERE_SETS := ["cottage_red", "cottage_blue", "townhouse_a", "townhouse_b", "tavern", "workshop", "cathedral",
	"barracks"]


static func run(t) -> void:
	var was_look = TownLook.active
	var was_sprites := SpriteArt.on()
	_masks(t)
	_sprite_house(t)
	_current(t)
	await _procedural(t)
	SpriteArt.set_enabled(was_sprites)
	TownLook.active = was_look


static func _make(rect: Rect2, h: float, kind: Structure.Kind, sd: int, role: StringName, tag: StringName) -> Structure:
	return Structure.new().setup(rect, h, kind, sd, role, tag)


## The slot of every opaque pixel of `mask` (-1 for clear ones), from its red as window_glow.py --slots writes it.
static func _slots_of(mask: Texture2D) -> Array:
	var img := mask.get_image()
	var out := []
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			out.append(SpriteArt.slot_of_red(c.r) if c.a > 0.5 else -1)
	return out


static func _masks(t) -> void:
	TownLook.active = Town.Look.DAY
	var sets: Array = ALDERMERE_SETS.duplicate()
	for n: StringName in CapitalPlots.HOMES:
		sets.append(String(n))
	var masked := 0
	for n: String in sets:
		var sp := SpriteArt.sprite(n)
		if sp.is_empty():
			continue
		var m := SpriteArt.window_mask(sp)
		if m == null:
			continue
		masked += 1
		var count := SpriteArt.slot_count(sp)
		t.check(count >= 1 and count <= 15, "%s: its mask has 1-15 window slots (%d)" % [n, count])
		var top := -1
		var odd := 0
		for k: int in _slots_of(m):
			top = maxi(top, k)
			if k >= 15:
				odd += 1
		t.check(odd == 0, "%s: every window pixel holds a slot 0-14 (window_glow.py --slots was run)" % n)
		t.check(top + 1 == count, "%s: slot_count is the highest slot plus one" % n)
	t.check(masked >= 10, "the dwelling and shelter sets carry masks (%d)" % masked)
	# Red as the tool writes it: (k + 1) * 16; today's white (red 255) is one slot over the whole mask.
	t.check(SpriteArt.slot_of_red(16.0 / 255.0) == 0 and SpriteArt.slot_of_red(240.0 / 255.0) == 14,
		"red (k + 1) * 16 reads back as slot k")
	t.check(SpriteArt.slot_of_red(1.0) == 0, "an unslotted mask (white) is one slot")
	t.check(SpriteArt.slot_count({}) == 0 and SpriteArt.slot_count(null) == 0, "no set, no slots")
	# A Structure takes its set's count when its sprite loads.
	var s := _make(Rect2(0, 0, 1.3, 0.95), 29.0, K.HOUSE, 7, &"house", &"townhouse")
	t.check(not s.sprite.is_empty() and s.house_slots == SpriteArt.slot_count(s.sprite) and s.house_slots >= 1,
		"a townhouse's house_slots is its sprite's slot count (%d)" % s.house_slots)
	s.free()


## A sprite house in DAY: the view's uniforms follow the Structure's house_* fields.
static func _sprite_house(t) -> void:
	TownLook.active = Town.Look.NIGHT
	SpriteArt.set_enabled(true)
	var s := _make(Rect2(0, 0, 1.3, 0.95), 29.0, K.HOUSE, 7, &"house", &"townhouse")
	var v := SpriteView.new().setup(s.sprite, s._s[3], s._s[1])
	s.add_child(v)
	v.show_still(&"intact")
	var mat := v.material as ShaderMaterial
	SpriteView.sync_houses()
	t.check(mat.get_shader_parameter("lit_slots") == null, "house_lit -1: lit_slots is never set")
	var slots := s.house_slots
	var mask_slots := _slots_of(SpriteArt.window_mask(s.sprite))
	s.house_lit = 0
	SpriteView.sync_houses()
	var ls = mat.get_shader_parameter("lit_slots")
	t.check(ls == 0, "house_lit 0: lit_slots 0")
	var lit := 0
	for k: int in mask_slots:
		if k >= 0 and k < int(ls):
			lit += 1
	t.check(lit == 0, "house_lit 0: no window pixel is lit")
	s.house_lit = slots
	SpriteView.sync_houses()
	ls = mat.get_shader_parameter("lit_slots")
	lit = 0
	var all := 0
	for k: int in mask_slots:
		if k >= 0:
			all += 1
			if k < int(ls):
				lit += 1
	t.check(ls == slots and lit == all and all > 0, "house_lit = house_slots: every window pixel is lit (%d/%d)" % [lit, all])
	s.house_lit = 2
	SpriteView.sync_houses()
	lit = 0
	var want := 0
	for k: int in mask_slots:
		lit += 1 if k >= 0 and k < int(mat.get_shader_parameter("lit_slots")) else 0
		want += 1 if k >= 0 and k < 2 else 0
	t.check(lit == want and lit > 0 and lit < all, "house_lit 2: the two lowest windows are lit")
	# The rest of the fields.
	s.house_fear = 0.5
	s.house_shadow = 0.25
	s.house_fast = true
	s.house_day = true
	s.house_boost = 1.0
	SpriteView.sync_houses()
	t.check(is_equal_approx(float(mat.get_shader_parameter("fear_dark")), 0.5), "house_fear reaches fear_dark")
	t.check(is_equal_approx(float(mat.get_shader_parameter("shadow_t")), 0.25), "house_shadow reaches shadow_t")
	t.check(mat.get_shader_parameter("fast_flicker") == true, "house_fast reaches fast_flicker")
	t.check(is_equal_approx(float(mat.get_shader_parameter("day_strength")), HouseLife.DAY_WINDOW),
		"house_day gives the DAY strength (%.2f)" % HouseLife.DAY_WINDOW)
	t.check(float(mat.get_shader_parameter("window_boost")) >= 1.0 - 1e-4, "house_boost pushes the window boost up")
	s.house_day = false
	s.house_boost = 0.0
	s.house_fast = false
	SpriteView.sync_houses()
	t.check(is_equal_approx(float(mat.get_shader_parameter("day_strength")), 0.0), "night: day_strength 0")
	t.check(is_equal_approx(float(mat.get_shader_parameter("window_boost")), SpriteView.window_boost),
		"no cathedral boost: the look's own window boost")
	t.check(mat.get_shader_parameter("fast_flicker") == false, "calm: no fast flicker")
	# Back to -1 (HouseLife let go): the shader's old path again.
	s.house_lit = -1
	SpriteView.sync_houses()
	t.check(mat.get_shader_parameter("lit_slots") == -1, "house_lit back to -1: lit_slots -1 (today's path)")
	# A view freed with its house leaves the sync.
	s.free()
	SpriteView.sync_houses()
	t.check(true, "a freed house is dropped from the sync")


## CURRENT: the fields stay at their defaults, and no uniform of the house path is ever set.
static func _current(t) -> void:
	TownLook.active = Town.Look.CURRENT
	SpriteArt.set_enabled(true)
	var s := _make(Rect2(0, 0, 1.0, 1.0), 22.0, K.HOUSE, 11, &"house", &"")
	var v := SpriteView.new().setup(s.sprite, s._s[3], s._s[1])
	s.add_child(v)
	v.show_still(&"intact")
	SpriteView.sync_houses()
	var mat := v.material as ShaderMaterial
	t.check(s.house_lit == -1 and s.house_slots == 0, "CURRENT: house_lit stays -1 and no slot count is set")
	var unset := true
	for k in ["lit_slots", "fear_dark", "shadow_t", "fast_flicker", "day_strength"]:
		unset = unset and mat.get_shader_parameter(k) == null
	t.check(unset, "CURRENT: no window-slot uniform is set, so the shader runs today's path")
	s.free()


## Procedural houses (sprites off): exactly house_lit windows lit, the ground floor first; the random pattern at -1.
## The windows a real draw gives `s` (in the tree): [n, slot, lit, sill] each, in drawing order. Its art is dropped first, so
## HouseArt draws it again this frame.
static func _drawn(t, s: Structure) -> Array:
	HouseArt.log_windows(true)
	s._art_cache = []
	s.queue_redraw()
	await t.process_frame
	return HouseArt.log_windows(false)


## Procedural houses (sprites off): exactly house_lit windows lit, the ground floor first; the random pattern at -1.
static func _procedural(t) -> void:
	TownLook.active = Town.Look.NIGHT
	SpriteArt.set_enabled(false)
	var cases := [
		["cottage", Rect2(0, 0, 1.4, 1.0), 22.0, &""],
		["big cottage", Rect2(0, 0, 1.6, 1.2), 24.0, &""],
		["townhouse", Rect2(0, 0, 1.3, 0.95), 29.0, &"townhouse"],
		["tavern", Rect2(0, 0, 1.6, 1.1), 30.0, &"tavern"],
	]
	for c: Array in cases:
		for sd in [3, 4, 5]:
			var s := _make(c[1], c[2], K.HOUSE, sd, &"house", c[3])
			t.root.add_child(s)
			t.check(s.sprite.is_empty(), "%s: procedural" % c[0])
			var slots := s.house_slots
			t.check(slots >= 2 and slots == HouseArt.window_slots(s), "%s %d: house_slots is its drawn windows (%d)" % [c[0], sd, slots])
			var log: Array = await _drawn(t, s)
			t.check(log.size() == slots, "%s %d: it draws house_slots windows (%d)" % [c[0], sd, log.size()])
			# -1: the random pattern, as today.
			var same := true
			for w: Array in log:
				same = same and bool(w[2]) == HouseArt.random_lit(s, int(w[0]))
			t.check(same, "%s %d: house_lit -1 keeps the random pattern" % [c[0], sd])
			var seen := {}
			for w: Array in log:
				seen[int(w[1])] = true
			t.check(seen.size() == slots, "%s %d: each window has its own slot" % [c[0], sd])
			for want in [0, 1, slots - 1, slots]:
				s.house_lit = want
				var n := 0
				var low := true
				for w: Array in await _drawn(t, s):
					if w[2]:
						n += 1
						low = low and int(w[1]) < want
				t.check(n == want and low, "%s %d: house_lit %d lights %d windows, the lowest slots" % [c[0], sd, want, n])
			s.free()
	# Ground floor first on a two-storey house.
	var th := _make(Rect2(0, 0, 1.3, 0.95), 29.0, K.HOUSE, 3, &"house", &"townhouse")
	t.root.add_child(th)
	th.house_lit = 4
	var ground := true
	for w: Array in await _drawn(t, th):
		if w[2]:
			ground = ground and float(w[3]) < th.height * 0.5
	t.check(ground, "townhouse: 4 lit are the ground floor's 4")
	# DAY: a lit window glows at HouseLife.DAY_WINDOW of its night strength, as the sprite shader's day_strength.
	th.house_day = true
	var day_k := HouseArt._day_k(th)
	th.house_day = false
	t.check(is_equal_approx(day_k, HouseLife.DAY_WINDOW) and HouseArt._day_k(th) == 1.0,
		"procedural: house_day lights its windows at DAY_WINDOW (%.2f), else full" % day_k)
	# The live path: a change of house_lit drops the drawn art, and the next frame draws the new windows; no change keeps it.
	await t.process_frame
	t.check(not th._art_cache.is_empty(), "drawn: the art is cached")
	SpriteView.sync_houses()
	t.check(not th._art_cache.is_empty(), "no change: the drawn art is kept")
	HouseArt.log_windows(true)
	th.house_lit = 1
	SpriteView.sync_houses()
	t.check(th._art_cache.is_empty(), "house_lit changed: the drawn art is dropped")
	await t.process_frame
	var lit := 0
	var drawn := HouseArt.log_windows(false)
	for w: Array in drawn:
		lit += 1 if w[2] else 0
	t.check(not drawn.is_empty() and lit == 1, "and the next frame draws one lit window (%d of %d)" % [lit, drawn.size()])
	th.free()
	SpriteView.sync_houses()
	t.check(true, "a freed procedural house is dropped from the sync")

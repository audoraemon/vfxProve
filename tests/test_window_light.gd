extends RefCounted
## Dominion's sign, sunlight through a church window (WindowLight): docs/superpowers/specs/2026-12-31-power-visuals-dominion.md.
const Stage := preload("res://tests/fx_stage.gd")
const CELL := 384


static func run(t) -> void:
	_sheet(t)
	_costs_no_dice(t)
	_keeps_the_lights(t)
	_warmed_up(t)


## Every window of the sheet: enough glass to light the ground, enough lead to be a window, and panes that can light up one after another.
static func _sheet(t) -> void:
	var img := (WindowLight.PANES as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	t.check(img.get_size() == Vector2i(CELL * 4, CELL * 2), "eight windows, four in a row (%s)" % img.get_size())
	for kind: String in WindowLight.Kind:
		var n: int = WindowLight.Kind[kind]
		var lit := 0
		var seen := 0
		var numbers := {}
		var odd := 0
		for y in range(2, CELL, 4):
			for x in range(2, CELL, 4):
				var c := img.get_pixel(n % 4 * CELL + x, n / 4 * CELL + y)
				seen += 1
				if c.r > 0.5:
					lit += 1
					numbers[c.b8] = true
					if roundi(c.g * 6.375) > 5:
						odd += 1
		var share := float(lit) / seen
		t.check(share > 0.3 and share < 0.9, "%s: glass and lead (%d %% glass)" % [kind, roundi(share * 100.0)])
		t.check(numbers.size() >= 5 and odd == 0, "%s: its panes light up by turns, each in one of the six glasses (%d turns, %d odd)" % [kind, numbers.size(), odd])


## A look never draws from the god's dice, or every recorded mission with such a power in it would run another way.
static func _costs_no_dice(t) -> void:
	var bf := Stage.make(3)
	var fx := FxTimeline.new()
	fx.ctx = bf.ctx
	bf.add_child(fx)
	var was := bf.ctx.rng.state
	for kind: String in WindowLight.Kind:
		var w := WindowLight.fall(fx, Vector2(2, 1), Vector2(3, 3), WindowLight.Kind[kind])
		w.drive("reveal", 0.0, 1.0, 1.0)
		w.move(Vector2(1, 1))
		w.close(1.0, 2.0)
		t.check(is_equal_approx(w.ground.life, 3.05) and is_equal_approx(w.air.life, 3.05), "%s: it goes when the cloud has drawn over it (%.2f)" % [kind, w.ground.life])
	var low := WindowLight.fall(fx, Vector2.ZERO, Vector2(3, 2), WindowLight.Kind.HALL, WindowLight.GOLD, 0.0)
	low.drive("reveal", 0.0, 1.0, 1.0)
	t.check(low.air == null, "no height, no shafts")
	WindowLight.glow(fx, Vector2.ZERO, 4.0, Color.WHITE)
	WindowLight.rays(fx)
	t.check(bf.ctx.rng.state == was, "none of it draws from the god's dice")
	Stage.drop(bf)


## The crowd and the war ask where light reaches: a window adds none, and glow() is the one pulse the power had before, unseen.
static func _keeps_the_lights(t) -> void:
	var bf := Stage.make(3)
	var fx := FxTimeline.new()
	fx.ctx = bf.ctx
	bf.add_child(fx)
	var before := bf.ctx.lights._lights.size()
	WindowLight.fall(fx, Vector2(2, 1), Vector2(3, 3), WindowLight.Kind.ROSE)
	t.check(bf.ctx.lights._lights.size() == before, "a window is no light the crowd or the war asks about")
	DominionParts.pulse(fx, Vector2(2, 1), 5.0, Color.WHITE, 0.6, 1.0)
	WindowLight.glow(fx, Vector2(2, 1), 5.0, Color.WHITE, 0.6, 1.0)
	var lights: Array = bf.ctx.lights._lights
	t.check(lights.size() == before + 2, "the pulse is one light, and so is glow() (%d)" % (lights.size() - before))
	if lights.size() == before + 2:
		var pulse: Dictionary = lights[-2]
		var glow: Dictionary = lights[-1]
		t.check(glow.pos == pulse.pos and glow.radius == pulse.radius and glow.color == pulse.color, "both at one place, as wide, of one colour")
		var a := pulse.quad as QuadFx
		var b := glow.quad as QuadFx
		t.check(a.life == b.life and (a.material as ShaderMaterial).get_shader_parameter(&"intensity") == (b.material as ShaderMaterial).get_shader_parameter(&"intensity"), "both as strong and as long")
		t.check(a.visible and not b.visible, "but glow() lies unseen under the window's own light")
	Stage.drop(bf)


## Every shader these powers draw with is in the warm-up's list, or its first cast would stop the picture.
static func _warmed_up(t) -> void:
	var listed := FileAccess.get_file_as_string("res://src/fx/fx_parts.gd")
	for name: String in ["window_light", "window_shafts", "cursed_ground", "wisp"]:
		t.check(listed.contains("res://shaders/%s.gdshader" % name), "%s.gdshader is warmed up" % name)
